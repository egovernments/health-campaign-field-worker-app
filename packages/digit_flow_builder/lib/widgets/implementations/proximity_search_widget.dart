import 'package:digit_formula_parser/digit_formula_parser.dart';
import 'package:digit_ui_components/services/location_bloc.dart';
import 'package:digit_ui_components/widgets/atoms/switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../action_handler/action_config.dart';
import '../../utils/flow_widget_state.dart';
import '../localization_context.dart';
import '../resolved_flow_widget.dart';

class ProximitySearchWidget extends ResolvedFlowWidget {
  @override
  String get format => 'proximitySearch';

  @override
  Widget buildResolved(
    Map<String, dynamic> json,
    BuildContext context,
    void Function(ActionConfig) onAction,
    ResolvedWidgetContext resolved,
  ) {
    return WidgetStateContext.reactive(context, (ctx, state) {
      final fieldKey = json['fieldName'] as String? ?? 'proximitySearch';
      return _ProximitySearchStateful(
        json: json,
        onAction: onAction,
        // Null means the worker never set it, so the config default applies;
        // false means they switched it off and that must stick.
        externalValue: state.widgetData[fieldKey] as bool?,
        onUpdateWidgetData: state.updateWidgetData,
      );
    });
  }
}

class _ProximitySearchStateful extends StatefulWidget {
  final Map<String, dynamic> json;
  final void Function(ActionConfig) onAction;
  final bool? externalValue;
  final void Function(String key, dynamic value) onUpdateWidgetData;

  const _ProximitySearchStateful({
    required this.json,
    required this.onAction,
    required this.externalValue,
    required this.onUpdateWidgetData,
  });

  @override
  State<_ProximitySearchStateful> createState() =>
      _ProximitySearchStatefulState();
}

class _ProximitySearchStatefulState extends State<_ProximitySearchStateful> {
  bool _value = false;

  /// Guards the one-shot dispatch for a switch that starts on.
  bool _autoApplied = false;

  String? _lat;
  String? _long;
  double? _accuracy;

  String get _fieldKey =>
      widget.json['fieldName'] as String? ?? 'proximitySearch';

  @override
  void initState() {
    super.initState();

    /// Restore persisted widgetData value (e.g. popup reopened) so this
    /// behaves like the plain switch widget; fall back to config default.
    // Only an unset value falls back to the config default; an explicit
    // false (switched off, or a removed filter chip) keeps the switch off
    // when the popup is reopened instead of re-applying the filter.
    _value = widget.externalValue ?? widget.json['defaultValue'] == true;

    /// Fetch location immediately after mount (no dialog / no delay)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final locationBloc = context.read<LocationBloc>();
      locationBloc.add(const LoadLocationEvent());
      // A fix may already be cached, in which case the BlocConsumer listener
      // never fires (it only sees transitions) and a default-on switch would
      // sit there having applied nothing.
      _adoptLocation(locationBloc.state);
    });
  }

  /// Copies the first usable fix into local state, then applies it if the
  /// switch is already on.
  void _adoptLocation(LocationState state) {
    if (state.latitude == null || _lat != null) {
      _maybeAutoApply();
      return;
    }
    setState(() {
      _lat = state.latitude?.toString();
      _long = state.longitude?.toString();
      _accuracy = state.accuracy;
    });
    _maybeAutoApply();
  }

  /// Dispatches the configured search once GPS resolves for a switch that
  /// started on (`defaultValue: true`). Toggling is what normally dispatches,
  /// so without this a default-on switch renders as enabled while no
  /// proximity filter has ever been applied. Runs at most once; the user
  /// toggling afterwards goes through [DigitSwitch.onChanged] as usual.
  void _maybeAutoApply() {
    if (_autoApplied || !_value) return;
    if (_lat == null || _long == null) return;
    _autoApplied = true;
    widget.onUpdateWidgetData(_fieldKey, true);
    _triggerActions(true);
  }

  @override
  void didUpdateWidget(_ProximitySearchStateful oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Respond to external reset — e.g. Clear button cleared widgetData
    if (widget.externalValue != true &&
        oldWidget.externalValue == true &&
        _value) {
      setState(() => _value = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localization = LocalizationContext.maybeOf(context);

    return BlocConsumer<LocationBloc, LocationState>(
      listener: (context, state) => _adoptLocation(state),
      builder: (context, state) {
        // Headless mode: the proximity filter applies on its own once GPS
        // resolves, with no control on screen. Used where nearby is not a
        // worker-facing choice but a standing constraint on the list. The
        // widget still has to be built — `visible: false` would skip it
        // entirely and nothing would hold the LocationBloc subscription.
        if (widget.json['hideSwitch'] == true) {
          return const SizedBox.shrink();
        }

        final locationReady = _lat != null && _long != null;

        return DigitSwitch(
          label: localization?.translate(widget.json['label'] ?? ''),
          value: _value,
          disabled: !locationReady,
          onChanged: (newValue) {
            setState(() => _value = newValue);
            _autoApplied = true;
            widget.onUpdateWidgetData(_fieldKey, newValue);
            _triggerActions(newValue);
          },
        );
      },
    );
  }

  String resolveDynamicType(String expression, bool fieldValue) {
    // Replace field.value with actual value (true/false)
    final replaced =
        expression.replaceAll("field.value", fieldValue.toString());

    // Example expression after replacement:
    //   "true ? SEARCH_EVENT : CLEAR_EVENT"

    // Split only after parser evaluates the condition part
    // Extract condition and outcomes
    if (!replaced.contains("?") || !replaced.contains(":")) {
      return replaced; // No ternary expression -> return as-is
    }

    final condition = replaced.split("?")[0].trim();
    final outcomes = replaced.split("?")[1].split(":");

    final trueResult = outcomes[0].trim();
    final falseResult = outcomes[1].trim();

    /// ---- Evaluate using your formula parser ----
    final parser = FormulaParser(condition, {'dummy': {}});

    debugPrint("CONDITION_EVAL: parsed=${parser.parsedExpression}");

    final parsed = parser.parse;
    final isTrue = parsed["isSuccess"] && parsed["value"] == true;

    return isTrue ? trueResult : falseResult;
  }

  void _triggerActions(bool value) {
    final json = widget.json;
    final onActionList = json['onAction'] ?? [];
    final validations = json['validations'] ?? [];

    // Validation lookup
    final radiusValidation = validations.firstWhere(
      (v) => v['key'] == "proximityRadius",
      orElse: () => null,
    );
    final radius = radiusValidation?['value'];

    final bool isProximityDisabled = !value;

    for (var raw in onActionList) {
      // When proximity is disabled, remove only this filter (not the entire state)
      if (isProximityDisabled) {
        final searchName = raw['properties']?['name'] as String? ?? 'default';
        final filterKeys = <String>[];

        final rawData = raw['properties']?['filterKeys'] as List?;
        if (rawData != null) {
          for (final item in rawData) {
            final key = item?.toString();
            if (key != null && key.isNotEmpty) {
              filterKeys.add(key);
            }
          }
        }

        final fieldName = json['fieldName'] as String?;
        if (fieldName != null && fieldName.isNotEmpty) {
          filterKeys.add(fieldName);
        }

        if (filterKeys.isEmpty) {
          continue;
        }

        widget.onAction(ActionConfig.fromJson({
          'actionType': 'CLEAR_STATE',
          'properties': {
            'type': 'CLEAR_STATE',
            'name': searchName,
            'filterKeys': filterKeys.toSet().toList(),
            'triggerSearch': true,
          },
        }));

        // The targeted CLEAR_STATE above already removes the proximity-owned
        // filters. Falling through to the resolved-action path would also fire
        // the configured false-branch action (typically `CLEAR_STATE` with no
        // filterKeys), which hits ClearStateExecutor's "clear everything"
        // branch and wipes widgetData + sibling filters (e.g. the name search).
        continue;
      }

      final updated = Map<String, dynamic>.from(raw);
      updated['properties'] ??= {};

      // Evaluate actionType from config dynamically
      final rawType = raw['actionType'] ?? "";
      final resolvedActionType = resolveDynamicType(rawType, value);

      updated['actionType'] = resolvedActionType;
      updated['properties']['type'] = resolvedActionType;

      // Override proximity data only for enabled state.
      // For disabled state, let configured false-path action run as-is.
      if (value) {
        final existingData = raw['properties']?['data'] ?? [];
        updated['properties']['data'] = buildProximitySearchData(
          existingData is List ? existingData : const [],
          fieldName: json['fieldName'],
          radius: radius,
          lat: _lat,
          long: _long,
          accuracy: _accuracy,
        );
      }

      widget.onAction(ActionConfig.fromJson(updated));
    }
  }
}

/// Whether a configured search filter is the radius item that the proximity
/// toggle fills with the device location: an explicit `within` /
/// `withinOrUnlocated` operation, or a legacy item with an empty key or no
/// operation.
bool _isProximityItem(dynamic item) {
  if (item is! Map) return true;
  final operation = item['operation'];
  if (operation == 'within' || operation == 'withinOrUnlocated') return true;
  final key = item['key'];
  return operation == null || key == null || (key is String && key.isEmpty);
}

/// Builds the SEARCH_EVENT `data` for an enabled proximity toggle.
///
/// Radius items become a filter keyed by [fieldName] at the device location.
/// Every other item (e.g. `localityBoundaryCode equals
/// {{singleton.boundary.code}}`) is passed through unchanged, so a nearby
/// search stays inside the configured boundary or project. Earlier every
/// item was turned into a radius filter, which silently dropped those
/// scoping filters.
@visibleForTesting
List<Map<String, dynamic>> buildProximitySearchData(
  List<dynamic> items, {
  required dynamic fieldName,
  dynamic radius,
  dynamic lat,
  dynamic long,
  double? accuracy,
}) {
  return items.map<Map<String, dynamic>>((item) {
    if (!_isProximityItem(item)) {
      return Map<String, dynamic>.from(item as Map);
    }
    return {
      "key": fieldName,
      if (radius != null) "value": radius,
      // Carry through an explicit `root` so the filter lands on the
      // intended table. Without one the executor falls back to the
      // search name, which only happens to be right when that name
      // matches a table.
      if (item is Map && item['root'] != null) "root": item['root'],
      "lat": lat,
      "long": long,
      "accuracy": accuracy,
      // A config can ask for `withinOrUnlocated` to keep records that
      // have no location; anything else is a plain radius filter.
      "operation": item is Map && item['operation'] == 'withinOrUnlocated'
          ? 'withinOrUnlocated'
          : 'within'
    };
  }).toList();
}
