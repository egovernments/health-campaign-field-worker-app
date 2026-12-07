// The app's "Stock sync data" home tile (pages/home.dart StockDownSyncBloc
// listener, utils/stock_downsync_utils.dart showStockDownloadDialog): spinner
// → batch size and count → "Stock data found" (download or go back) →
// progress → "Data downloaded"; nothing new → "No data to sync"; any failure
// → "Download failed" with retry.
import 'dart:async';

import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/utils/component_utils.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/core/popups.dart';
import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/sync/beneficiary_ids/beneficiary_id_widgets.dart'
    show IdDownloadSpinner;
import 'package:flow_preview/src/sync/downsync/beneficiary_downsync.dart';
import 'package:flow_preview/src/sync/downsync/boundary_download_dialogs.dart'
    show DownloadProgress;
import 'package:flow_preview/src/sync/downsync/stock_downsync.dart';

/// Runs the app's stock download from the home tile.
Future<void> runStockDownload(BuildContext context) async {
  final account = context.read<DigitAccount>();
  final stores = StockDownsyncStores.of(context);
  final root = Navigator.of(context, rootNavigator: true);
  void closePopups() => root.popUntil((route) => route is! PopupRoute);
  String t(String key) => tr(context, key);

  showPreviewPopup(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Popup(
      type: PopUpType.simple,
      title: '',
      additionalWidgets: [IdDownloadSpinner(title: t('SYNC_IN_PROGRESS'))],
    ),
  );
  int batchSize;
  int total;
  try {
    batchSize = await BeneficiaryDownsync.batchSize(account);
    total = await StockDownsync.count(account, stores);
  } catch (e) {
    debugPrint('Stock download: could not check the server: $e');
    closePopups();
    if (context.mounted) _showFailed(context);
    return;
  }
  closePopups();
  if (!context.mounted) return;

  if (total <= 0) {
    // Nothing new: the all-synced dialog, as the Sync data tile.
    DigitSyncDialog.show(
      context,
      type: DialogType.complete,
      label: t('SYNC_DIALOG_NO_DATA_TO_SYNC_TITLE'),
      description: t('SYNC_DIALOG_ALL_SYNCED_DESCRIPTION'),
      primaryAction: DigitDialogActions(
        label: t('SYNC_DIALOG_CLOSE_BUTTON_LABEL'),
        action: (ctx) => Navigator.pop(ctx),
      ),
      barrierDismissible: true,
    );
    return;
  }

  final theme = Theme.of(context);
  showPreviewPopup(
    context: context,
    builder: (ctx) => Popup(
      title: t('STOCK_DATA_FOUND'),
      titleIcon: Icon(Icons.info_outline_rounded,
          size: spacer8, color: theme.colorTheme.alert.error),
      titleIconAlignment: CrossAxisAlignment.center,
      description: t('STOCK_DATA_FOUND_CONTENT'),
      actions: [
        DigitButton(
          label: t('CORE_COMMON_DOWNLOAD'),
          type: DigitButtonType.primary,
          size: DigitButtonSize.medium,
          onPressed: () {
            closePopups();
            _download(context, account, stores,
                total: total, batchSize: batchSize, closePopups: closePopups);
          },
        ),
        DigitButton(
          label: t('CORE_COMMON_GO_BACK'),
          type: DigitButtonType.secondary,
          size: DigitButtonSize.medium,
          onPressed: closePopups,
        ),
      ],
    ),
  );
}

Future<void> _download(
  BuildContext context,
  DigitAccount account,
  StockDownsyncStores stores, {
  required int total,
  required int batchSize,
  required VoidCallback closePopups,
}) async {
  final progress = ValueNotifier<(int, int)>((0, total));
  showPreviewPopup(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Popup(title: '', additionalWidgets: [
      ValueListenableBuilder<(int, int)>(
        valueListenable: progress,
        builder: (_, p, __) => DownloadProgress(
          title: tr(context, 'DATA_DOWNLOAD_IN_PROGRESS'),
          done: p.$1,
          total: p.$2,
        ),
      ),
    ]),
  );
  try {
    await StockDownsync.download(account, stores,
        total: total,
        batchSize: batchSize,
        onProgress: (done, all) => progress.value = (done, all));
  } catch (e) {
    debugPrint('Stock download failed: $e');
    closePopups();
    if (context.mounted) _showFailed(context);
    return;
  }
  closePopups();
  if (!context.mounted) return;
  DigitSyncDialog.show(
    context,
    type: DialogType.complete,
    label: tr(context, 'DATA_DOWNLOADED_SUCCESS_LABEL'),
    description: tr(context, 'DATA_DOWNLOADED_SUCCESS_DESC'),
    primaryAction: DigitDialogActions(
      label: tr(context, 'GO_TO_HOME_SCREEN'),
      action: (ctx) => Navigator.pop(ctx),
    ),
    barrierDismissible: true,
  );
}

/// The app's "Download failed": retry, or go back.
void _showFailed(BuildContext context) {
  DigitSyncDialog.show(
    context,
    type: DialogType.failed,
    label: tr(context, 'CORE_COMMON_DOWNLOAD_FAILED'),
    primaryAction: DigitDialogActions(
      label: tr(context, 'SYNC_DIALOG_RETRY_BUTTON_LABEL'),
      action: (ctx) {
        Navigator.of(context, rootNavigator: true).pop();
        unawaited(runStockDownload(context));
      },
    ),
    secondaryAction: DigitDialogActions(
      label: tr(context, 'CORE_COMMON_GO_BACK'),
      action: (ctx) => Navigator.of(context, rootNavigator: true).pop(),
    ),
  );
}
