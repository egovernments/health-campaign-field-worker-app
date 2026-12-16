import 'package:flutter/foundation.dart';

/// A tap on a flow-builder widget whose config switches tracking on.
@immutable
class FlowWidgetTap {
  const FlowWidgetTap({
    required this.format,
    required this.widget,
    this.actionTypes = const [],
    this.properties = const {},
  });

  /// The widget's format, e.g. `button`, `card`, `actionPopup`.
  final String format;

  /// The widget's name: `analytics.id`, else `fieldName`, else `label`,
  /// else `heading`. Labels are localization keys, so the name is the same
  /// in every language.
  final String widget;

  /// The action types the tap runs, in order, e.g. `[CLOSE_POPUP,
  /// NAVIGATION]`. Actions inside conditional blocks are included.
  final List<String> actionTypes;

  /// Fixed details from `analytics.properties` in the widget's config.
  final Map<String, Object?> properties;
}

/// Reports taps on flow-builder widgets, so the app can send them to
/// telemetry without this package depending on a telemetry library.
///
/// A widget is reported only when its config has
/// `"analytics": { "track": true }`:
/// ```json
/// { "format": "button", "fieldName": "registerBeneficiary",
///   "analytics": { "track": true } }
///
/// { "format": "button", "fieldName": "saveFilter",
///   "analytics": { "track": true, "id": "download_beneficiary_id",
///                  "properties": { "popup": "low_ids" } } }
/// ```
/// Without the block, or with `"track": false`, nothing is reported.
class FlowBuilderEvents {
  FlowBuilderEvents._();

  /// Receives each tracked tap. Null (the default) reports nothing.
  static void Function(FlowWidgetTap tap)? onWidgetTap;

  /// Called by a widget at the start of a tap, before its actions run.
  /// [format] is the widget's format, e.g. `button`. [config] is the
  /// widget's JSON (for a panel card, the tapped action's
  /// JSON). [actions] are the actions the tap runs; when null, the config's
  /// `onAction` is used.
  ///
  /// Never throws: a failing listener must not break the tap.
  static void widgetTapped({
    required String format,
    required Map<String, dynamic>? config,
    List<dynamic>? actions,
  }) {
    final onWidgetTapLocalCopy = onWidgetTap;
    if (onWidgetTapLocalCopy == null || config == null) return;

    try {
      final tap = getFlowWidgetTap(
        format: format,
        config: config,
        actions: actions,
      );
      if (tap != null) onWidgetTapLocalCopy(tap);
    } catch (e) {
      if (kDebugMode) debugPrint('FlowBuilderEvents: tap not reported: $e');
    }
  }

  /// The tap to report for [config], or null when the widget is not tracked
  /// or has no name.
  @visibleForTesting
  static FlowWidgetTap? getFlowWidgetTap({
    required String format,
    required Map<String, dynamic> config,
    List<dynamic>? actions,
  }) {
    // Check whether to track or not
    final analytics = config['analytics'];
    if (analytics is! Map || analytics['track'] != true) return null;

    // Decide, what to consider as the widget's name
    final widget = _firstText([
      analytics['id'],
      config['fieldName'],
      config['label'],
      config['heading'],
    ]);
    if (widget == null) return null;

    final properties = analytics['properties'];
    return FlowWidgetTap(
      format: format,
      widget: widget,
      actionTypes: _actionTypes(actions ?? config['onAction']),
      properties: properties is Map
          ? {
              for (final entry in properties.entries)
                if (entry.key is String) entry.key as String: entry.value,
            }
          : const {},
    );
  }

  // ------------------------- Private Methods -------------------------
  static String? _firstText(List<Object?> candidates) {
    for (final value in candidates) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  /// Action types in [actions], including those inside conditional blocks
  /// (`{ "condition": ..., "actions": [...] }`), each listed once.
  static List<String> _actionTypes(Object? actions) {
    final types = <String>[];
    void collect(Object? list) {
      if (list is! List) return;
      for (final action in list) {
        if (action is! Map) continue;
        final type = action['actionType'];
        if (type is String && type.isNotEmpty && !types.contains(type)) {
          types.add(type);
        }
        collect(action['actions']);
      }
    }

    collect(actions);
    return types;
  }
}
