// The app's manual sync on home (pages/home.dart: the "Sync data" tile, the
// pending-records info card and DigitSyncDialog), for the preview.
import 'dart:async';

import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/spacers.dart';
import 'package:digit_ui_components/utils/component_utils.dart';
import 'package:digit_ui_components/widgets/atoms/digit_info_card.dart';
import 'package:flutter/material.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/core/popups.dart';
import 'package:flow_preview/src/core/platform/browser.dart' show isOnline;
import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/sync/upload/preview_sync.dart';
import 'package:flow_preview/src/sync/upload/sync_error.dart';
import 'package:flow_preview/src/sync/beneficiary_ids/beneficiary_id_download.dart';

/// Bumped after a sync so the pending count refreshes at once.
final syncChanges = ValueNotifier<int>(0);

/// Uploads pending records, with the app's progress and result dialogs.
Future<void> runManualSync(BuildContext context) async {
  final account = context.read<DigitAccount>();
  final userId = account.userUuid ?? '';
  // As the app's attemptSyncUp: no connection, no sync.
  if (!isOnline()) {
    showPreviewPopup(
      context: context,
      builder: (ctx) => Popup(
        title: tr(context, 'CORE_COMMON_CONNECTION_LABEL'),
        description: tr(context, 'CORE_COMMON_CONNECTION_CONTENT'),
        actions: [
          DigitButton(
            label: tr(context, 'CORE_COMMON_OK'),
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
      label: tr(context, 'SYNC_DIALOG_NO_DATA_TO_SYNC_TITLE'),
      primaryAction: DigitDialogActions(
        label: tr(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
        action: (ctx) => Navigator.pop(ctx),
      ),
    );
    return;
  }
  final navigator = Navigator.of(context);
  unawaited(DigitSyncDialog.show(
    context,
    type: DialogType.inProgress,
    label: tr(context, 'SYNC_DIALOG_SYNC_IN_PROGRESS_TITLE'),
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
        ? tr(context, 'SYNC_DIALOG_DATA_SYNCED_TITLE')
        : '${tr(context, 'SYNC_DIALOG_SYNC_FAILED_TITLE')}\n'
            '${error != null ? syncErrorText(error) : '$left records not synced: '
                '${OpLogManager.pendingSummary(userId).join(', ')}'}',
    primaryAction: DigitDialogActions(
      label: tr(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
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
        label: '${tr(context, 'DOWNLOAD_BENEFICIARY_IDS')}\n$text',
      ),
    ),
  ));
  Object? error;
  var count = 0;
  try {
    count = await BeneficiaryIdDownload.download(context, account,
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
          ? '${tr(context, 'TOTAL_BENEFICIARY_IDS')}: $count'
          : '${tr(context, 'FAILED_BENEFICIARY_IDS')}\n${syncErrorText(error)}',
      primaryAction: DigitDialogActions(
        label: tr(context, 'SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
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
            title: tr(context, 'DATA_SYNC_INFO_LABEL'),
            description: tr(context, 'DATA_SYNC_INFO_CONTENT')
                .replaceAll('{}', '$count'),
          ),
        );
      },
    );
  }
}
