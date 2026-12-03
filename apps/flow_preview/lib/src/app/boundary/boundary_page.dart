// The app's boundary selection (lib/pages/boundary_selection.dart).

import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';
import 'package:flow_preview/src/core/platform/browser.dart' show isOnline;
import 'package:flow_preview/src/shell/router.dart';
import 'package:flow_preview/src/sync/downsync/beneficiary_downsync.dart';
import 'package:flow_preview/src/sync/downsync/boundary_download_dialogs.dart';
import 'package:flow_preview/src/app/app.dart';

/// Same layout and rules as the app's BoundarySelectionPage: a card
/// "Choose boundaries" with one required dropdown per hierarchy level, each
/// listing the boundaries under the level above, labelled
/// `<HIERARCHY>_<level>`, names translated from their codes; Submit sets the
/// lowest choice as the working boundary. The last level takes up to
/// BOUNDARY_LAST_LEVEL_MAX_SELECTION boundaries (MDMS HCM.APP_CONFIG; 1 when
/// unset), as in the app. On Submit, a distributor downloads the
/// beneficiaries of the chosen boundaries, with the app's dialogs
/// (sync/sync_ui.dart runBoundaryDownload).
class AppBoundaryPage extends StatefulWidget {
  const AppBoundaryPage({super.key});

  @override
  State<AppBoundaryPage> createState() => _AppBoundaryPageState();
}

class _AppBoundaryPageState extends State<AppBoundaryPage> {
  final Map<String, BoundaryModel> _selected = {};
  /// The last level's choices when more than one can be picked.
  List<BoundaryModel> _lastSelected = [];
  int _maxSelection = 1;
  bool _submitted = false;

  DigitAccount get _account => context.read<DigitAccount>();

  String get _hierarchy =>
      (_account.project?.additionalDetails?.hierarchyType ??
              _account.hierarchyType ??
              'ADMIN')
          .toUpperCase();

  /// Hierarchy levels present under the project, top first.
  List<String> get _levels {
    final byLevel = <String, int>{};
    for (final b in _account.boundaryTree) {
      final label = b.label;
      if (label == null) continue;
      final depth = b.materializedPathList.length;
      byLevel[label] = byLevel.containsKey(label)
          ? (byLevel[label]! < depth ? byLevel[label]! : depth)
          : depth;
    }
    return byLevel.keys.toList()
      ..sort((a, b) => byLevel[a]!.compareTo(byLevel[b]!));
  }

  List<BoundaryModel> _itemsFor(int index, List<String> levels) {
    final label = levels[index];
    return _account.boundaryTree.where((b) {
      if (b.label != label) return false;
      if (index == 0) return true;
      final parent = _selected[levels[index - 1]];
      return parent != null && b.materializedPathList.contains(parent.code);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadBoundaryMessages();
    BeneficiaryDownsync.settings(_account).then((s) {
      if (!mounted) return;
      setState(() {
        _maxSelection = s.maxSelection;
        // A last-level choice made before the setting arrived carries over
        // to the multi-select instead of being lost.
        final levels = _levels;
        if (levels.isNotEmpty && _isMulti(levels.length - 1, levels)) {
          final chosen = _selected.remove(levels.last);
          if (chosen != null && _lastSelected.isEmpty) {
            _lastSelected = [chosen];
          }
        }
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSelect());
  }

  /// The last level is a multi-select when it offers more than one boundary
  /// and more than one may be picked.
  bool _isMulti(int index, List<String> levels) =>
      index == levels.length - 1 &&
      _maxSelection > 1 &&
      _itemsFor(index, levels).length > 1;

  /// Boundary names and level labels live in hcm-boundary-<hierarchy>, and
  /// the download dialogs' texts in hcm-common and hcm-beneficiary, which the
  /// app loads with every module.
  Future<void> _loadBoundaryMessages() async {
    final store = context.read<PreviewMessages>();
    try {
      final s = await MessageServerSettings.load();
      store.addAll(await fetchMessages(
        host: s.host,
        tenantId: _account.tenantId ?? s.tenant,
        locale: lastMessagesLocale ?? s.locale,
        modules: 'hcm-common,hcm-beneficiary,'
            'hcm-boundary-${_hierarchy.toLowerCase()}',
      ));
    } catch (_) {
      // Names fall back to codes.
    }
  }

  /// Levels with a single choice (always the top one) are picked for you.
  void _autoSelect() {
    final levels = _levels;
    setState(() {
      for (var i = 0; i < levels.length; i++) {
        if (_selected.containsKey(levels[i])) continue;
        final items = _itemsFor(i, levels);
        if (items.length == 1) {
          _selected[levels[i]] = items.first;
        } else {
          break;
        }
      }
    });
  }

  void _pick(int index, List<String> levels, BoundaryModel b) {
    if (_selected[levels[index]]?.code == b.code) return;
    setState(() {
      _selected[levels[index]] = b;
      for (var i = index + 1; i < levels.length; i++) {
        _selected.remove(levels[i]);
      }
      _lastSelected = [];
    });
    _autoSelect();
  }

  void _submit(List<String> levels) {
    setState(() => _submitted = true);
    final missing = [
      for (var i = 0; i < levels.length; i++)
        if (!(_isMulti(i, levels)
                ? _lastSelected.isNotEmpty
                : _selected.containsKey(levels[i])) &&
            _itemsFor(i, levels).isNotEmpty)
          levels[i]
    ];
    if (missing.isNotEmpty) {
      showPreviewToast(context, tr(context, 'CORE_COMMON_REQUIRED'));
      return;
    }
    final multi = levels.isNotEmpty && _isMulti(levels.length - 1, levels);
    BoundaryModel? lowest;
    for (final l in levels) {
      lowest = _selected[l] ?? lowest;
    }
    if (multi) lowest = _lastSelected.first;
    lowest ??= _account.boundary;
    if (lowest != null) _account.selectBoundary(lowest);
    final toDownload = multi ? _lastSelected : [if (lowest != null) lowest];
    // As the app: a distributor who is online downloads the chosen
    // boundaries' data; offline, or anyone else, goes straight on and works
    // with what is already on the device.
    final distributor =
        _account.roles.any((r) => r['code'] == 'DISTRIBUTOR');
    if (distributor && toDownload.isNotEmpty && isOnline()) {
      runBoundaryDownload(context, toDownload, goHome: _continue);
    } else {
      _continue();
    }
  }

  void _continue() {
    if (!mounted) return;
    // Opened from "Choose another boundary": go back to it. Otherwise this is
    // the step after project selection: go home.
    if (context.router.canPop()) {
      context.router.maybePop();
    } else {
      context.router.replace(const AppHomeRoute());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final levels = _levels;
    return Scaffold(
      body: ScrollableContent(
        header: const PreviewAppHeader(),
        footer: DigitCard(
          margin: const EdgeInsets.only(top: spacer2),
          children: [
            DigitButton(
              mainAxisSize: MainAxisSize.max,
              label: tr(context, 'CORE_COMMON_SUBMIT'),
              type: DigitButtonType.primary,
              size: DigitButtonSize.large,
              onPressed: () => _submit(levels),
            ),
          ],
        ),
        children: [
          DigitCard(
            margin: const EdgeInsets.all(spacer2),
            children: [
              Text(
                tr(context, 'CORE_COMMON_CHOOSE_BOUNDARIES'),
                style: textTheme.headingXl
                    .copyWith(color: theme.colorTheme.primary.primary2),
              ),
              if (levels.isEmpty)
                Text(
                  'No boundaries were found under this project\'s boundary '
                  '(${_account.project?.address?.boundary ?? '-'}). Submit to '
                  'continue with the project boundary.',
                  style: textTheme.bodyS,
                ),
              for (var i = 0; i < levels.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: spacer2),
                  child: _levelField(context, i, levels),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _levelField(BuildContext context, int i, List<String> levels) {
    final items = _itemsFor(i, levels);
    final selected = _selected[levels[i]];
    final disabled = i != 0 && _selected[levels[i - 1]] == null;
    String name(BoundaryModel b) => tr(context, b.code ?? '');
    if (_isMulti(i, levels)) {
      return LabeledField(
        capitalizedFirstLetter: false,
        label: tr(context, '${_hierarchy}_${levels[i]}'),
        isRequired: true,
        child: MultiSelectDropDown<int>(
          // A one-level hierarchy has no parent level.
          key: ValueKey(
              '${levels[i]}-${i > 0 ? _selected[levels[i - 1]]?.code : ''}'),
          sentenceCaseEnabled: false,
          maxItems: _maxSelection,
          maxItemWarningCallback: () => showPreviewToast(
              context, tr(context, 'CORE_COMMON_MAX_BOUNDARY_SELECTION_REACHED'),
              error: false),
          isDisabled: disabled,
          emptyItemText: tr(context, 'CORE_COMMON_NO_MATCH_FOUND'),
          errorMessage: _submitted && _lastSelected.isEmpty
              ? tr(context, 'CORE_COMMON_REQUIRED')
              : null,
          options: [
            for (final b in items)
              DropdownItem(name: name(b), code: b.code ?? ''),
          ],
          initialOptions: [
            for (final b in _lastSelected)
              DropdownItem(name: name(b), code: b.code ?? ''),
          ],
          onOptionSelected: (values) => setState(() => _lastSelected = [
                for (final v in values)
                  items.firstWhere((e) => e.code == v.code),
              ]),
        ),
      );
    }
    return LabeledField(
      capitalizedFirstLetter: false,
      label: tr(context, '${_hierarchy}_${levels[i]}'),
      isRequired: true,
      child: DigitDropdown<BoundaryModel>(
        key: ValueKey(
            '${levels[i]}-${_selected[i == 0 ? levels[0] : levels[i - 1]]?.code}'),
        onTap: () {},
        isDisabled: disabled,
        sentenceCaseEnabled: false,
        emptyItemText: tr(context, 'NO_OPTIONS_AVAILABLE'),
        errorMessage: _submitted && selected == null && items.isNotEmpty
            ? tr(context, 'CORE_COMMON_REQUIRED')
            : null,
        selectedOption: selected == null
            ? null
            : DropdownItem(name: name(selected), code: selected.code ?? ''),
        items: [
          for (final b in items)
            DropdownItem(name: name(b), code: b.code ?? ''),
        ],
        onSelect: (value) {
          final b = items.firstWhere((e) => e.code == value.code);
          _pick(i, levels, b);
        },
      ),
    );
  }
}
