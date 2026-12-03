// The beneficiary ID screen's widgets, as the app's: the IDs-left gauge,
// the download spinner and the acknowledgement.
import 'dart:math';

import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:digit_ui_components/widgets/molecules/panel_cards.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'package:flow_preview/src/core/ui.dart';

/// The app's DownloadSpinnerContent.
class IdDownloadSpinner extends StatelessWidget {
  final String title;
  final String? subtitle;

  const IdDownloadSpinner({required this.title, this.subtitle});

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
class IdDownloadAcknowledgement extends StatelessWidget {
  final String label;
  final String description;

  const IdDownloadAcknowledgement({required this.label, required this.description});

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
                  label: tr(context, 'ACKNOWLEDGEMENT_SUCCESS_ACTION_LABEL_TEXT'),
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
class BeneficiaryIdGauge extends StatefulWidget {
  final int idCount, totalCount, minCount;

  const BeneficiaryIdGauge(
      {required this.idCount, required this.totalCount, required this.minCount});

  @override
  State<BeneficiaryIdGauge> createState() => BeneficiaryIdGaugeState();
}

class BeneficiaryIdGaugeState extends State<BeneficiaryIdGauge>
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
  void didUpdateWidget(covariant BeneficiaryIdGauge oldWidget) {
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
          child: Text(tr(context, 'BENEFICIARY_IDS_LABEL'),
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
                          Text(tr(context, 'NO_OF_BENEFICIARY_IDS_LEFT'),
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
                title: tr(context, 'LOW_BENEFICIARY_IDS_LABEL'),
                type: InfoType.error,
                capitalizedLetter: false,
                description: tr(context, 'LOW_BENEFICIARY_IDS_TEXT'),
              ),
            DigitCard(
              margin: const EdgeInsets.all(spacer1),
              cardType: CardType.secondary,
              padding: const EdgeInsets.all(spacer4),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr(context, 'AVAILABLE_BENEFICIARY_IDS_TEXT'),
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
                    Text(tr(context, 'TOTAL_BENEFICIARY_IDS'),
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
