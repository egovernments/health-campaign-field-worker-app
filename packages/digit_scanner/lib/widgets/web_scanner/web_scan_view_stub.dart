import 'package:flutter/widgets.dart';

/// Placeholder: the camera scanner on phones is DetectorView (ML Kit).
class WebScanView extends StatelessWidget {
  final String title;
  final void Function(String value) onDetected;
  final VoidCallback? onBackButtonPressed;

  const WebScanView({
    super.key,
    required this.title,
    required this.onDetected,
    this.onBackButtonPressed,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
