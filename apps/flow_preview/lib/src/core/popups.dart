// The DIGIT UI popup and overlay loader (showCustomPopup,
// DigitLoaders.overlayLoader), without their full-screen blur.
//
// In the browser a BackdropFilter blur is redrawn on every frame while
// anything on screen animates (the loaders and download animations always
// do), and each open popup adds another one. On phones that stalls the page:
// it froze whenever one popup replaced another. Same look otherwise: the same
// overlay colour, scale-in and loader animation.
import 'package:digit_ui_components/constants/app_constants.dart';
import 'package:digit_ui_components/theme/colors.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/theme/spacers.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// showCustomPopup without the blur.
Future<dynamic> showPreviewPopup({
  required BuildContext context,
  required Widget Function(BuildContext) builder,
  bool barrierDismissible = true,
  Duration transitionDuration = const Duration(milliseconds: 300),
  Curve curve = Curves.easeInOut,
}) =>
    showGeneralDialog<dynamic>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: '',
      barrierColor: const DigitColors().overLayColor.withOpacity(.70),
      // Its own layer, so its animations do not repaint the page below.
      pageBuilder: (dialogContext, _, __) =>
          RepaintBoundary(child: builder(dialogContext)),
      transitionDuration: transitionDuration,
      transitionBuilder: (_, animation, __, child) => ScaleTransition(
        scale: Tween<double>(begin: 0.0, end: 1.0)
            .animate(CurvedAnimation(parent: animation, curve: curve)),
        child: child,
      ),
    );

/// DigitLoaders.overlayLoader without the blur.
Future<void> showPreviewLoader({
  required BuildContext context,
  String? label,
  bool barrierDismissible = false,
}) {
  final theme = Theme.of(context);
  final textTheme = theme.digitTextTheme(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (_) => RepaintBoundary(
      child: Container(
        color: theme.colorTheme.text.primary.withOpacity(.7),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.asset(
                Base.overlayLoaderAnimation,
                width: spacer5 * 5,
                height: spacer5 * 5,
              ),
              if (label != null) ...[
                const SizedBox(height: spacer1),
                Text(
                  label,
                  style: textTheme.headingS
                      .copyWith(color: theme.colorTheme.paper.primary),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
