// The app's beneficiary ID screen (pages/beneficiary_id_downsync/
// beneficiary_id_downsync.dart): a gauge of IDs left, available and total
// counts, a low-IDs warning, and "Download beneficiary IDs", with the same
// fetching popup, acknowledgement and not-found popup. Minimum count and
// batch size come from MDMS HCM.BENEFICIARY_ID_CONFIG, as in the app.

import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/id_status.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/core/popups.dart';
import 'package:flow_preview/src/app/app.dart' show PreviewAppHeader;
import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/core/platform/browser.dart' show isOnline;
import 'package:flow_preview/src/messages/messages_loader.dart'
    show MessageServerSettings, fetchMessages, lastMessagesLocale;
import 'package:flow_preview/src/sync/beneficiary_ids/beneficiary_id_download.dart';
import 'package:flow_preview/src/sync/beneficiary_ids/beneficiary_id_widgets.dart';

class BeneficiaryIdPage extends StatefulWidget {
  const BeneficiaryIdPage({super.key});

  @override
  State<BeneficiaryIdPage> createState() => _BeneficiaryIdPageState();
}

class _BeneficiaryIdPageState extends State<BeneficiaryIdPage> {
  int _available = 0, _total = 0, _minCount = 0, _batchSize = 10;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _load();
  }

  /// This screen's labels are in hcm-beneficiary, which the preview
  /// otherwise loads only when a flow opens: load it here too, so the screen
  /// shows text and not codes the first time it is opened.
  Future<void> _loadMessages() async {
    final store = context.read<PreviewMessages>();
    final account = context.read<DigitAccount>();
    try {
      final s = await MessageServerSettings.load();
      store.addAll(await fetchMessages(
        host: s.host,
        tenantId: account.tenantId ?? s.tenant,
        locale: lastMessagesLocale ?? s.locale,
        modules: 'hcm-common,hcm-beneficiary',
      ));
    } catch (e) {
      debugPrint('Beneficiary IDs: could not load messages: $e');
    }
  }

  Future<void> _load() async {
    final config =
        await BeneficiaryIdDownload.config(context.read<DigitAccount>());
    _minCount = config.$1;
    _batchSize = config.$2;
    await _refreshCount();
  }

  /// The app's fetchIdCount: unassigned IDs and all IDs of the user.
  Future<void> _refreshCount() async {
    final userUuid = context.read<DigitAccount>().userUuid;
    final repo = context
        .read<LocalRepository<UniqueIdPoolModel, UniqueIdPoolSearchModel>>();
    final all =
        await repo.search(UniqueIdPoolSearchModel(userUuid: userUuid));
    if (!mounted) return;
    setState(() {
      _total = all.length;
      _available =
          all.where((e) => e.status == IdStatus.unAssigned.toValue()).length;
    });
  }

  Future<void> _download() async {
    // As the app's UniqueIdBloc noInternet state.
    if (!isOnline()) {
      final theme = Theme.of(context);
      showPreviewPopup(
        context: context,
        builder: (ctx) => Popup(
          type: PopUpType.alert,
          onCrossTap: () => Navigator.of(ctx).pop(),
          title: tr(context, 'CORE_COMMON_NO_INTERNET'),
          titleIcon: Icon(Icons.warning,
              color: theme.colorTheme.alert.error, size: spacer8),
          description: tr(context, 'NO_INTERNET_BENEFICIARY_IDS_TEXT'),
          actions: [
            DigitButton(
              capitalizeLetters: false,
              type: DigitButtonType.primary,
              size: DigitButtonSize.large,
              mainAxisSize: MainAxisSize.max,
              onPressed: () {
                Navigator.of(ctx).pop();
                _download();
              },
              label: tr(context, 'CORE_COMMON_DATA_SYNC_RETRY'),
            ),
            DigitButton(
              capitalizeLetters: false,
              type: DigitButtonType.secondary,
              size: DigitButtonSize.large,
              mainAxisSize: MainAxisSize.max,
              onPressed: () => Navigator.of(ctx).pop(),
              label: tr(context, 'CORE_COMMON_CLOSE'),
            ),
          ],
        ),
      );
      return;
    }
    final account = context.read<DigitAccount>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final progress = ValueNotifier<String?>(null);
    showPreviewPopup(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Popup(
        type: PopUpType.simple,
        title: '',
        additionalWidgets: [
          ValueListenableBuilder<String?>(
            valueListenable: progress,
            builder: (_, text, __) => IdDownloadSpinner(
                title: tr(context, 'FETCHING_BENEFICIARY_IDS'), subtitle: text),
          ),
        ],
      ),
    );
    Object? error;
    var count = 0;
    try {
      count = await BeneficiaryIdDownload.download(context, account,
          batchSize: _batchSize,
          onProgress: (done, all) => progress.value = '$done / $all');
    } catch (e) {
      error = e;
      debugPrint('Beneficiary ID download failed: $e');
    }
    navigator.popUntil((route) => route is! PopupRoute);
    if (!mounted) return;
    await _refreshCount();
    if (!mounted) return;
    if (error != null) {
      Toast.showToast(context,
          message: tr(context, 'FAILED_BENEFICIARY_IDS'),
          type: ToastType.error);
      return;
    }
    if (count > 0) {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => IdDownloadAcknowledgement(
          label: tr(context, 'DATA_FOUND_BENEFICIARY_IDS'),
          description: tr(context, 'DATA_FOUND_BENEFICIARY_IDS_CONTENT'),
        ),
      ));
      return;
    }
    final theme = Theme.of(context);
    showPreviewPopup(
      context: context,
      builder: (ctx) => Popup(
        type: PopUpType.alert,
        title: tr(context, 'DATA_NOT_FOUND_BENEFICIARY_IDS'),
        titleIcon: Icon(Icons.warning,
            color: theme.colorTheme.alert.error, size: spacer8),
        description: tr(context, 'DATA_NOT_FOUND_BENEFICIARY_IDS_CONTENT'),
        actions: [
          DigitButton(
            capitalizeLetters: false,
            type: DigitButtonType.primary,
            size: DigitButtonSize.large,
            mainAxisSize: MainAxisSize.max,
            onPressed: () {
              Navigator.of(ctx).pop();
              _download();
            },
            label: tr(context, 'RETRY'),
          ),
          DigitButton(
            capitalizeLetters: false,
            type: DigitButtonType.secondary,
            size: DigitButtonSize.large,
            mainAxisSize: MainAxisSize.max,
            onPressed: () {
              Navigator.of(ctx).pop();
              context.router.maybePop();
            },
            label: tr(context, 'CORE_COMMON_GO_BACK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilt when messages arrive (see [_loadMessages]).
    return ValueListenableBuilder<List<PreviewMessage>>(
      valueListenable: context.read<PreviewMessages>(),
      builder: (context, _, __) => _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      body: ScrollableContent(
        enableFixedDigitButton: true,
        header: const Column(children: [
          Padding(
            padding: EdgeInsets.only(top: 4),
            child: PreviewAppHeader(showBack: true, showLogout: false),
          ),
        ]),
        footer: DigitCard(
          margin: const EdgeInsets.only(top: spacer2),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(radius4),
            topRight: Radius.circular(radius4),
          ),
          children: [
            DigitButton(
              isDisabled: _available > _minCount,
              label: tr(context, 'DOWNLOAD_BENEFICIARY_IDS'),
              type: DigitButtonType.primary,
              size: DigitButtonSize.large,
              mainAxisSize: MainAxisSize.max,
              capitalizeLetters: false,
              onPressed: _download,
            ),
          ],
        ),
        children: [
          Center(
            child: BeneficiaryIdGauge(
              idCount: _available,
              totalCount: _total,
              minCount: _minCount,
            ),
          ),
        ],
      ),
    );
  }
}
