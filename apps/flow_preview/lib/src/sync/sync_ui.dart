// The app's manual sync on home (pages/home.dart: the "Sync data" tile, the
// pending-records info card and DigitSyncDialog), for the preview.
import 'dart:async';

import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/spacers.dart';
import 'package:digit_ui_components/utils/component_utils.dart';
import 'package:digit_ui_components/widgets/atoms/digit_info_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

/// Downloads the boundary's beneficiaries, with a progress dialog.
Future<void> runBeneficiaryDownload(BuildContext context) async {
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
        label: '${_t(context, 'DOWNLOAD_BENEFICIARY_DATA')}\n$text',
      ),
    ),
  ));
  Object? error;
  var total = 0;
  try {
    total = await PreviewSync.downloadBeneficiaries(context, account,
        onProgress: (done, all) => progress.value = '$done / $all');
  } catch (e) {
    error = e;
    debugPrint('Beneficiary download failed: $e');
  }
  navigator.pop();
  if (!context.mounted) return;
  await DigitSyncDialog.show(
    context,
    type: error == null ? DialogType.complete : DialogType.failed,
    barrierDismissible: true,
    label: error == null
        ? '${_t(context, 'DOWNLOAD_BENEFICIARY_DATA')}: $total'
        : '${_t(context, 'SYNC_DIALOG_DOWN_SYNC_FAILED_TITLE')}\n$error',
    primaryAction: DigitDialogActions(
      label: _t(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
      action: (ctx) => Navigator.pop(ctx),
    ),
  );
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
        label: '${_t(context, 'BENEFICIARY_ID_DOWNLOAD_IN_PROGRESS')}\n$text',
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
          ? '${_t(context, 'BENEFICIARY_ID_DOWNLOAD_COMPLETED')}: $count'
          : '${_t(context, 'BENEFICIARY_ID_DOWNLOAD_FAILED')}\n$error',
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
