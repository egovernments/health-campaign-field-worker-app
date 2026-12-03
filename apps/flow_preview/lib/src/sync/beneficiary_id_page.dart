// The app's beneficiary ID screen (pages/beneficiary_id_downsync/
// beneficiary_id_downsync.dart): a gauge of IDs left, available and total
// counts, a low-IDs warning, and "Download beneficiary IDs", with the same
// fetching popup, acknowledgement and not-found popup. Minimum count and
// batch size come from MDMS HCM.BENEFICIARY_ID_CONFIG, as in the app.
import 'dart:math';

import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/id_status.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:digit_ui_components/widgets/molecules/panel_cards.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';

import '../app_screens.dart' show PreviewAppHeader;
import '../digit_account.dart';
import '../localization.dart';
import '../browser_storage_stub.dart'
    if (dart.library.js_interop) '../browser_storage_web.dart' show isOnline;
import '../messages_loader.dart'
    show MessageServerSettings, fetchMessages, lastMessagesLocale;
import 'preview_sync.dart';

String _t(BuildContext context, String key) =>
    context.read<PreviewMessages>().translate(key);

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
        await PreviewSync.beneficiaryIdConfig(context.read<DigitAccount>());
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
      showCustomPopup(
        context: context,
        builder: (ctx) => Popup(
          type: PopUpType.alert,
          onCrossTap: () => Navigator.of(ctx).pop(),
          title: _t(context, 'CORE_COMMON_NO_INTERNET'),
          titleIcon: Icon(Icons.warning,
              color: theme.colorTheme.alert.error, size: spacer8),
          description: _t(context, 'NO_INTERNET_BENEFICIARY_IDS_TEXT'),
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
              label: _t(context, 'CORE_COMMON_DATA_SYNC_RETRY'),
            ),
            DigitButton(
              capitalizeLetters: false,
              type: DigitButtonType.secondary,
              size: DigitButtonSize.large,
              mainAxisSize: MainAxisSize.max,
              onPressed: () => Navigator.of(ctx).pop(),
              label: _t(context, 'CORE_COMMON_CLOSE'),
            ),
          ],
        ),
      );
      return;
    }
    final account = context.read<DigitAccount>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final progress = ValueNotifier<String?>(null);
    showCustomPopup(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Popup(
        type: PopUpType.simple,
        title: '',
        additionalWidgets: [
          ValueListenableBuilder<String?>(
            valueListenable: progress,
            builder: (_, text, __) => _DownloadSpinner(
                title: _t(context, 'FETCHING_BENEFICIARY_IDS'), subtitle: text),
          ),
        ],
      ),
    );
    Object? error;
    var count = 0;
    try {
      count = await PreviewSync.downloadBeneficiaryIds(context, account,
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
          message: _t(context, 'FAILED_BENEFICIARY_IDS'),
          type: ToastType.error);
      return;
    }
    if (count > 0) {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => _Acknowledgement(
          label: _t(context, 'DATA_FOUND_BENEFICIARY_IDS'),
          description: _t(context, 'DATA_FOUND_BENEFICIARY_IDS_CONTENT'),
        ),
      ));
      return;
    }
    final theme = Theme.of(context);
    showCustomPopup(
      context: context,
      builder: (ctx) => Popup(
        type: PopUpType.alert,
        title: _t(context, 'DATA_NOT_FOUND_BENEFICIARY_IDS'),
        titleIcon: Icon(Icons.warning,
            color: theme.colorTheme.alert.error, size: spacer8),
        description: _t(context, 'DATA_NOT_FOUND_BENEFICIARY_IDS_CONTENT'),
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
            label: _t(context, 'RETRY'),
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
            label: _t(context, 'CORE_COMMON_GO_BACK'),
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
              label: _t(context, 'DOWNLOAD_BENEFICIARY_IDS'),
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
            child: _BeneficiaryIdGauge(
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

/// The app's DownloadSpinnerContent.
class _DownloadSpinner extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _DownloadSpinner({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Lottie.asset(
            'assets/animated_json/download_animation.json',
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
        if (subtitle != null)
          Center(
            child: Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: theme.digitTextTheme(context).bodyS.copyWith(
                    color: theme.colorTheme.text.secondary,
                  ),
            ),
          ),
      ],
    );
  }
}

/// The app's AcknowledgementPage (success panel, back to the ID screen).
class _Acknowledgement extends StatelessWidget {
  final String label;
  final String description;

  const _Acknowledgement({required this.label, required this.description});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding:
            const EdgeInsets.only(left: spacer4, right: spacer4, top: spacer4),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius4),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF000000).withOpacity(.16),
                offset: const Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius4),
            child: PanelCard(
              type: PanelType.success,
              title: label,
              description: description,
              actions: [
                DigitButton(
                  type: DigitButtonType.primary,
                  size: DigitButtonSize.large,
                  label: _t(context, 'ACKNOWLEDGEMENT_SUCCESS_ACTION_LABEL_TEXT'),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The app's BeneficiaryIDGauge.
class _BeneficiaryIdGauge extends StatefulWidget {
  final int idCount, totalCount, minCount;

  const _BeneficiaryIdGauge(
      {required this.idCount, required this.totalCount, required this.minCount});

  @override
  State<_BeneficiaryIdGauge> createState() => _BeneficiaryIdGaugeState();
}

class _BeneficiaryIdGaugeState extends State<_BeneficiaryIdGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 1));
  late Animation<double> _animation =
      Tween<double>(begin: 0, end: widget.idCount.toDouble())
          .animate(_controller);

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _BeneficiaryIdGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.idCount != oldWidget.idCount) {
      _animation = Tween<double>(
              begin: _animation.value, end: widget.idCount.toDouble())
          .animate(_controller);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final gaugeSize = MediaQuery.of(context).size.width * 0.8;
    final low = widget.idCount <= widget.minCount;
    final color =
        low ? theme.colorTheme.alert.error : theme.colorTheme.primary.primary2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: spacer5, left: spacer4),
          child: Text(_t(context, 'BENEFICIARY_IDS_LABEL'),
              style: textTheme.headingXl
                  .copyWith(color: theme.colorTheme.primary.primary2)),
        ),
        DigitCard(
          margin: const EdgeInsets.only(
              top: spacer5, left: spacer4, right: spacer4),
          padding: const EdgeInsets.only(
              left: spacer4, right: spacer4, top: 60, bottom: spacer4),
          children: [
            Center(
              child: SizedBox(
                width: gaugeSize,
                height: gaugeSize * 0.6,
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) => CustomPaint(
                    painter: _GaugePainter(
                        currentValue: widget.idCount,
                        maxValue: widget.totalCount,
                        minValue: widget.minCount,
                        theme: theme),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: gaugeSize * 0.2),
                          Text(_animation.value.toInt().toString(),
                              style: textTheme.headingL
                                  .copyWith(fontSize: 50, color: color)),
                          Text(_t(context, 'NO_OF_BENEFICIARY_IDS_LEFT'),
                              style: textTheme.bodyS
                                  .copyWith(fontSize: 14, color: color)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (low)
              InfoCard(
                title: _t(context, 'LOW_BENEFICIARY_IDS_LABEL'),
                type: InfoType.error,
                capitalizedLetter: false,
                description: _t(context, 'LOW_BENEFICIARY_IDS_TEXT'),
              ),
            DigitCard(
              margin: const EdgeInsets.all(spacer1),
              cardType: CardType.secondary,
              padding: const EdgeInsets.all(spacer4),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_t(context, 'AVAILABLE_BENEFICIARY_IDS_TEXT'),
                        style: textTheme.bodyL
                            .copyWith(color: theme.colorTheme.text.primary)),
                    AnimatedBuilder(
                      animation: _animation,
                      builder: (context, child) => Text(
                          _animation.value.toInt().toString(),
                          style: textTheme.headingL.copyWith(
                              color: theme.colorTheme.primary.primary2)),
                    ),
                  ],
                ),
                Divider(color: theme.colorTheme.text.disabled),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_t(context, 'TOTAL_BENEFICIARY_IDS'),
                        style: textTheme.bodyL
                            .copyWith(color: theme.colorTheme.text.primary)),
                    Text(widget.totalCount.toString(),
                        style: textTheme.headingL
                            .copyWith(color: theme.colorTheme.primary.primary2)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// The app's GaugePainter.
class _GaugePainter extends CustomPainter {
  final int currentValue, maxValue, minValue;
  final ThemeData theme;

  _GaugePainter(
      {required this.currentValue,
      required this.maxValue,
      required this.minValue,
      required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 20.0;
    final radius = size.width / 2;
    final center = Offset(size.width / 2, size.height * 0.8);
    final low = currentValue <= minValue;
    final accent =
        low ? theme.colorTheme.alert.error : theme.colorTheme.alert.success;

    final background = Paint()
      ..color = theme.colorTheme.text.disabled
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final progress = Paint()
      ..color = accent
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const startAngle = pi;
    final sweepAngle = pi * (currentValue / (maxValue == 0 ? 100 : maxValue));
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, pi, false, background);
    canvas.drawArc(rect, startAngle, sweepAngle, false, progress);

    final knobAngle = startAngle + sweepAngle;
    final knob = Offset(center.dx + radius * cos(knobAngle),
        center.dy + radius * sin(knobAngle));
    canvas.drawCircle(knob, 10, Paint()..color = theme.colorTheme.paper.primary);
    canvas.drawCircle(
        knob,
        10,
        Paint()
          ..color = accent
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) =>
      oldDelegate.currentValue != currentValue ||
      oldDelegate.maxValue != maxValue;
}
