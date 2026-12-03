// The app's beneficiary download dialogs after "Choose boundaries"
// (pages/boundary_selection.dart, utils.dart showDownloadDialog).
import 'dart:async';

import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/spacers.dart';
import 'package:digit_ui_components/widgets/atoms/digit_info_card.dart';
import 'package:flutter/material.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/panel_cards.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:digit_ui_components/widgets/atoms/digit_loader.dart';
import 'package:lottie/lottie.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/sync/upload/preview_sync.dart';
import 'package:flow_preview/src/sync/downsync/beneficiary_downsync.dart';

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
  String t(String key) => tr(context, key);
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
    batchSize = await BeneficiaryDownsync.batchSize(account);
    counts = await BeneficiaryDownsync.counts(account, localities);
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
          title: tr(context, 'DATA_DOWNLOAD_IN_PROGRESS'),
          done: p.$1,
          total: p.$2,
        ),
      ),
    ]),
  );
  try {
    await BeneficiaryDownsync.download(context, account, counts,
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
        tr(context, 'BOUNDARY'):
            counts.keys.map((c) => tr(context, c)).join(', '),
        tr(context, 'DOWNLOAD_TIME'):
            '${two(now.hour)}:${two(now.minute)} on '
                '${two(now.day)}/${two(now.month)}/${now.year}',
        tr(context, 'TOTAL_RECORD_DOWNLOAD'): '$total/$total',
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
      title: tr(context, 'CORE_COMMON_FAILED_TO_CHECK_DATA'),
      titleIcon: Icon(Icons.warning,
          size: spacer8, color: theme.colorTheme.alert.error),
      description: tr(context, 'CORE_COMMON_FAILED_TO_CHECK_DATA_DESC'),
      onCrossTap: closePopups,
      actions: [
        button(tr(context, 'SYNC_DIALOG_RETRY_BUTTON_LABEL'), () {
          closePopups();
          runBoundaryDownload(context, boundaries, goHome: goHome);
        }),
        button(tr(context, 'CORE_COMMON_PROCEED_WITHOUT_DOWNLOAD'), () {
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
                tr(context,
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
          title: tr(context, 'DATA_DOWNLOADED_SUCCESS_LABEL'),
          description: tr(context, 'DATA_DOWNLOADED_SUCCESS_DESC'),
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
              label: tr(context, 'ACKNOWLEDGEMENT_SUCCESS_ACTION_LABEL_TEXT'),
              onPressed: onDone,
            ),
          ],
        ),
      ),
    );
  }
}
