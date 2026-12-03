// The app's manual sync on home (pages/home.dart: the "Sync data" tile, the
// pending-records info card and DigitSyncDialog), for the preview.
import 'dart:async';

import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/spacers.dart';
import 'package:digit_ui_components/utils/component_utils.dart';
import 'package:digit_ui_components/widgets/atoms/digit_info_card.dart';
import 'package:flutter/material.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/panel_cards.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:digit_ui_components/widgets/atoms/digit_loader.dart';
import 'package:lottie/lottie.dart';

import '../browser_storage_stub.dart'
    if (dart.library.js_interop) '../browser_storage_web.dart' show isOnline;
import '../digit_account.dart';
import '../localization.dart';
import 'preview_sync.dart';

String _t(BuildContext context, String key) =>
    context.read<PreviewMessages>().translate(key);

/// Bumped after a sync so the pending count refreshes at once.
final syncChanges = ValueNotifier<int>(0);

/// Uploads pending records, with the app's progress and result dialogs.
Future<void> runManualSync(BuildContext context) async {
  final account = context.read<DigitAccount>();
  final userId = account.userUuid ?? '';
  // As the app's attemptSyncUp: no connection, no sync.
  if (!isOnline()) {
    showCustomPopup(
      context: context,
      builder: (ctx) => Popup(
        title: _t(context, 'CORE_COMMON_CONNECTION_LABEL'),
        description: _t(context, 'CORE_COMMON_CONNECTION_CONTENT'),
        actions: [
          DigitButton(
            label: _t(context, 'CORE_COMMON_OK'),
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            type: DigitButtonType.primary,
            size: DigitButtonSize.large,
          ),
        ],
      ),
    );
    return;
  }
  if (PreviewSync.pendingCount(userId) == 0) {
    await DigitSyncDialog.show(
      context,
      type: DialogType.complete,
      barrierDismissible: true,
      label: _t(context, 'SYNC_DIALOG_NO_DATA_TO_SYNC_TITLE'),
      primaryAction: DigitDialogActions(
        label: _t(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
        action: (ctx) => Navigator.pop(ctx),
      ),
    );
    return;
  }
  final navigator = Navigator.of(context);
  unawaited(DigitSyncDialog.show(
    context,
    type: DialogType.inProgress,
    label: _t(context, 'SYNC_DIALOG_SYNC_IN_PROGRESS_TITLE'),
  ));
  Object? error;
  try {
    await PreviewSync.run(context, account);
  } catch (e) {
    error = e;
    debugPrint('PreviewSync failed: $e');
  }
  navigator.pop();
  syncChanges.value++;
  if (!context.mounted) return;
  final left = PreviewSync.pendingCount(userId);
  await DigitSyncDialog.show(
    context,
    type: error == null && left == 0 ? DialogType.complete : DialogType.failed,
    barrierDismissible: true,
    label: error == null && left == 0
        ? _t(context, 'SYNC_DIALOG_DATA_SYNCED_TITLE')
        : '${_t(context, 'SYNC_DIALOG_SYNC_FAILED_TITLE')}\n'
            '${error ?? '$left records not synced: '
                '${OpLogManager.pendingSummary(userId).join(', ')}'}',
    primaryAction: DigitDialogActions(
      label: _t(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
      action: (ctx) => Navigator.pop(ctx),
    ),
  );
}

/// The app's beneficiary download after "Choose boundaries" (pages/
/// boundary_selection.dart with BeneficiaryDownSyncBloc and utils.dart
/// showDownloadDialog), for the boundaries the user picked:
/// pending records first → batch size from a bandwidth check → how many
/// records each boundary has → "Data found" (download or proceed without)
/// → progress → acknowledgement. [goHome] continues to home, as the app's
/// "Proceed without downloading" and the acknowledgement do.
Future<void> runBoundaryDownload(
  BuildContext context,
  List<BoundaryModel> boundaries, {
  required VoidCallback goHome,
}) async {
  final account = context.read<DigitAccount>();
  final root = Navigator.of(context, rootNavigator: true);
  void closePopups() => root.popUntil((route) => route is! PopupRoute);
  String t(String key) => _t(context, key);
  final theme = Theme.of(context);
  final localities = [
    for (final b in boundaries)
      if (b.code != null) b.code!
  ];

  DigitButton button(String label, VoidCallback onPressed,
          {bool primary = true}) =>
      DigitButton(
        label: label,
        capitalizeLetters: false,
        type: primary ? DigitButtonType.primary : DigitButtonType.secondary,
        size: DigitButtonSize.large,
        mainAxisSize: MainAxisSize.max,
        onPressed: onPressed,
      );

  // Records not yet uploaded: the app asks to sync first.
  if (PreviewSync.pendingCount(account.userUuid ?? '') > 0) {
    showCustomPopup(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Popup(
        title: t('PENDING_SYNC_LABEL'),
        titleIcon: Icon(Icons.info_outline_rounded,
            size: spacer8, color: theme.colorTheme.alert.error),
        titleIconAlignment: CrossAxisAlignment.center,
        description: t('PENDING_SYNC_CONTENT'),
        actions: [
          button(t('GO_TO_HOME_SCREEN'), () {
            closePopups();
            goHome();
          }),
        ],
      ),
    );
    return;
  }

  DigitLoaders.overlayLoader(
      context: context, label: t('CORE_COMMON_FETCHING_DATA'));
  int batchSize;
  Map<String, int> counts;
  try {
    batchSize = await PreviewSync.downsyncBatchSize(account);
    counts = await PreviewSync.downsyncCounts(account, localities);
  } catch (e) {
    debugPrint('Beneficiary download: could not check the server: $e');
    closePopups();
    if (!context.mounted) return;
    _showDownloadFailed(context, boundaries,
        goHome: goHome, button: button, closePopups: closePopups);
    return;
  }
  closePopups();
  if (!context.mounted) return;
  final total = counts.values.fold(0, (a, b) => a + b);

  if (total == 0) {
    showCustomPopup(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Popup(
        type: PopUpType.alert,
        title: t('NO_DATA_FOUND'),
        titleIcon: Icon(Icons.warning,
            size: spacer8, color: theme.colorTheme.alert.error),
        description: t('BENEFICIARY_NO_DATA_FOUND_DESC'),
        onCrossTap: closePopups,
        actions: [
          button(t('CONTINUE_WITHOUT_DOWNLOADING'), () {
            closePopups();
            goHome();
          }),
          button(t('CHANGE_BOUNDARIES'), closePopups, primary: false),
        ],
      ),
    );
    return;
  }

  showCustomPopup(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Popup(
      title: t('DATA_FOUND'),
      titleIcon: Icon(Icons.info_outline_rounded,
          size: spacer8, color: theme.colorTheme.alert.error),
      titleIconAlignment: CrossAxisAlignment.center,
      description: t('DATA_FOUND_CONTENT'),
      onCrossTap: closePopups,
      additionalWidgets: [
        InfoCard(
          type: InfoType.info,
          title: t('CORE_COMMON_INFO'),
          description: t('CORE_COMMON_INFO_DESC_INTERNET_CONNECTION'),
          capitalizedLetter: false,
        ),
      ],
      actions: [
        button(t('DOWNLOAD_BENEFICIARY_DATA'), () {
          closePopups();
          _download(context, boundaries, counts,
              batchSize: batchSize,
              goHome: goHome,
              button: button,
              closePopups: closePopups);
        }),
        button(t('CORE_COMMON_PROCEED_WITHOUT_DOWNLOAD'), () {
          closePopups();
          goHome();
        }, primary: false),
      ],
    ),
  );
}

Future<void> _download(
  BuildContext context,
  List<BoundaryModel> boundaries,
  Map<String, int> counts, {
  required int batchSize,
  required VoidCallback goHome,
  required DigitButton Function(String, VoidCallback, {bool primary}) button,
  required VoidCallback closePopups,
}) async {
  final account = context.read<DigitAccount>();
  final progress = ValueNotifier<(int, int)>((0, counts.values.first));
  showCustomPopup(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Popup(title: '', additionalWidgets: [
      ValueListenableBuilder<(int, int)>(
        valueListenable: progress,
        builder: (_, p, __) => _DownloadProgress(
          title: _t(context, 'DATA_DOWNLOAD_IN_PROGRESS'),
          done: p.$1,
          total: p.$2,
        ),
      ),
    ]),
  );
  try {
    await PreviewSync.downloadBoundaries(context, account, counts,
        batchSize: batchSize,
        onProgress: (index, locality, done, total) =>
            progress.value = (done, total));
    // As the app: hold the full bar a moment before the acknowledgement.
    await Future<void>.delayed(const Duration(milliseconds: 800));
  } catch (e) {
    debugPrint('Beneficiary download failed: $e');
    closePopups();
    if (context.mounted) {
      _showDownloadFailed(context, boundaries,
          goHome: goHome, button: button, closePopups: closePopups);
    }
    return;
  }
  closePopups();
  if (!context.mounted) return;
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final total = counts.values.fold(0, (a, b) => a + b);
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (ctx) => _DownloadAcknowledgement(
      rows: {
        _t(context, 'BOUNDARY'):
            counts.keys.map((c) => _t(context, c)).join(', '),
        _t(context, 'DOWNLOAD_TIME'):
            '${two(now.hour)}:${two(now.minute)} on '
                '${two(now.day)}/${two(now.month)}/${now.year}',
        _t(context, 'TOTAL_RECORD_DOWNLOAD'): '$total/$total',
      },
      onDone: () {
        Navigator.of(ctx).pop();
        goHome();
      },
    ),
  ));
}

/// The app's failed / check-failed download popup: retry or go on without.
void _showDownloadFailed(
  BuildContext context,
  List<BoundaryModel> boundaries, {
  required VoidCallback goHome,
  required DigitButton Function(String, VoidCallback, {bool primary}) button,
  required VoidCallback closePopups,
}) {
  final theme = Theme.of(context);
  showCustomPopup(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Popup(
      type: PopUpType.alert,
      title: _t(context, 'CORE_COMMON_FAILED_TO_CHECK_DATA'),
      titleIcon: Icon(Icons.warning,
          size: spacer8, color: theme.colorTheme.alert.error),
      description: _t(context, 'CORE_COMMON_FAILED_TO_CHECK_DATA_DESC'),
      onCrossTap: closePopups,
      actions: [
        button(_t(context, 'SYNC_DIALOG_RETRY_BUTTON_LABEL'), () {
          closePopups();
          runBoundaryDownload(context, boundaries, goHome: goHome);
        }),
        button(_t(context, 'CORE_COMMON_PROCEED_WITHOUT_DOWNLOAD'), () {
          closePopups();
          goHome();
        }, primary: false),
      ],
    ),
  );
}

/// The app's DownloadProgressContent.
class _DownloadProgress extends StatelessWidget {
  final String title;
  final int done, total;

  const _DownloadProgress(
      {required this.title, required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = total == 0 ? 1.0 : (done / total).clamp(0.0, 1.0);
    final textStyle = TextStyle(fontSize: 15, color: theme.colorTheme.text.primary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Lottie.asset(
            progress >= 1.0
                ? 'assets/animated_json/download_success.json'
                : 'assets/animated_json/download_animation.json',
            repeat: progress < 1.0,
            height: MediaQuery.of(context).size.height * 0.1,
          ),
        ),
        Center(
          child: Text(
            title,
            style: theme.digitTextTheme(context).headingM.copyWith(
                  color: theme.colorTheme.primary.primary2,
                ),
          ),
        ),
        const SizedBox(height: spacer5),
        LinearProgressIndicator(
          value: progress,
          minHeight: spacer1,
          color: theme.colorTheme.alert.success,
          backgroundColor: theme.colorTheme.generic.background,
          borderRadius: const BorderRadius.all(Radius.circular(spacer2)),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
                _t(context,
                    progress >= 1.0 ? 'DOWNLOAD_COMPLETED' : 'CORE_COMMON_DOWNLOADING'),
                style: textStyle),
            Text('$done/$total',
                style: textStyle.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }
}

/// The app's AcknowledgementPage after a beneficiary download: "Data
/// downloaded" with the boundary, time and record count.
class _DownloadAcknowledgement extends StatelessWidget {
  final Map<String, String> rows;
  final VoidCallback onDone;

  const _DownloadAcknowledgement({required this.rows, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    return Scaffold(
      body: Padding(
        padding:
            const EdgeInsets.only(left: spacer4, right: spacer4, top: spacer4),
        child: PanelCard(
          type: PanelType.success,
          title: _t(context, 'DATA_DOWNLOADED_SUCCESS_LABEL'),
          description: _t(context, 'DATA_DOWNLOADED_SUCCESS_DESC'),
          additionWidgets: [
            for (final r in rows.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: spacer1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(r.key, style: textTheme.headingS)),
                    Expanded(child: Text(r.value, style: textTheme.bodyS)),
                  ],
                ),
              ),
          ],
          actions: [
            DigitButton(
              type: DigitButtonType.primary,
              size: DigitButtonSize.large,
              label: _t(context, 'ACKNOWLEDGEMENT_SUCCESS_ACTION_LABEL_TEXT'),
              onPressed: onDone,
            ),
          ],
        ),
      ),
    );
  }
}

/// Downloads beneficiary IDs, with a progress dialog (the app's
/// BeneficiaryIdDownSyncPage).
Future<int> runIdDownload(BuildContext context) async {
  final account = context.read<DigitAccount>();
  final navigator = Navigator.of(context);
  final progress = ValueNotifier<String>('');
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => ValueListenableBuilder<String>(
      valueListenable: progress,
      builder: (ctx, text, _) => DigitSyncDialogContent(
        type: DialogType.inProgress,
        label: '${_t(context, 'DOWNLOAD_BENEFICIARY_IDS')}\n$text',
      ),
    ),
  ));
  Object? error;
  var count = 0;
  try {
    count = await PreviewSync.downloadBeneficiaryIds(context, account,
        onProgress: (done, all) => progress.value = '$done / $all');
  } catch (e) {
    error = e;
    debugPrint('Beneficiary ID download failed: $e');
  }
  navigator.pop();
  if (context.mounted) {
    await DigitSyncDialog.show(
      context,
      type: error == null ? DialogType.complete : DialogType.failed,
      barrierDismissible: true,
      label: error == null
          ? '${_t(context, 'TOTAL_BENEFICIARY_IDS')}: $count'
          : '${_t(context, 'FAILED_BENEFICIARY_IDS')}\n$error',
      primaryAction: DigitDialogActions(
        label: _t(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
        action: (ctx) => Navigator.pop(ctx),
      ),
    );
  }
  return count;
}

/// "N records to sync" on home, as in the app.
class PendingSyncCard extends StatefulWidget {
  const PendingSyncCard({super.key});

  @override
  State<PendingSyncCard> createState() => _PendingSyncCardState();
}

class _PendingSyncCardState extends State<PendingSyncCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Records are saved on other screens; recount every few seconds.
    _timer = Timer.periodic(
        const Duration(seconds: 3), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: syncChanges,
      builder: (context, _, __) {
        final count = PreviewSync.pendingCount(
            context.read<DigitAccount>().userUuid ?? '');
        if (count == 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.all(spacer2),
          child: InfoCard(
            type: InfoType.info,
            title: _t(context, 'DATA_SYNC_INFO_LABEL'),
            description: _t(context, 'DATA_SYNC_INFO_CONTENT')
                .replaceAll('{}', '$count'),
          ),
        );
      },
    );
  }
}
