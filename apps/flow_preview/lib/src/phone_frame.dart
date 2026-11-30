import 'package:flutter/material.dart';

/// Shows the app at phone size on wide screens, so reviewers see the layout
/// field workers see. The frame wraps the router's Navigator, so dialogs,
/// popups and bottom sheets stay inside it. On narrow screens (a real phone)
/// it does nothing. Open the preview with `?frame=off` for full width.
class PhoneFrame extends StatelessWidget {
  /// Logical size of a common Android phone (e.g. Pixel 7: 412 x 915).
  static const Size phoneSize = Size(412, 915);

  final Widget child;

  const PhoneFrame({super.key, required this.child});

  static bool get enabled => Uri.base.queryParameters['frame'] != 'off';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (!enabled || constraints.maxWidth < phoneSize.width + 48) {
        return _PhoneShaped(child: child);
      }
      final height =
          (constraints.maxHeight - 32).clamp(480.0, phoneSize.height);
      final size = Size(phoneSize.width, height);
      final media = MediaQuery.of(context);
      return ColoredBox(
        color: const Color(0xFFE0E0E0),
        child: Center(
          child: Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF424242), width: 6),
              boxShadow: const [
                BoxShadow(blurRadius: 24, color: Color(0x33000000)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: MediaQuery(
                // Widgets size themselves from MediaQuery; report the phone.
                data: media.copyWith(
                  size: Size(size.width - 12, size.height - 12),
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                ),
                // A frame shorter than the phone (small laptop screens) is
                // still a phone: keep the phone layout.
                child: _PhoneShaped(child: child),
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// On a real phone's browser the page is shorter than the app's screen
/// (Safari and Chrome toolbars, the preview banner), so the visible area is
/// wider than 9:16. digit_ui_components picks its layout by aspect ratio
/// (AppView.isMobileView), and would switch to the tablet layout: labels
/// beside the fields and larger text. The installed app never sees that, as
/// it has the whole screen.
///
/// On phone-width screens, report a 9:16 height so the phone layout is used.
/// Only the height reported to widgets changes, by the height of the browser
/// toolbars at most; the page itself still fits the visible area.
class _PhoneShaped extends StatelessWidget {
  /// Narrower than this is a phone (Material's compact width).
  static const double maxPhoneWidth = 600;

  final Widget child;

  const _PhoneShaped({required this.child});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final phoneHeight = (size.width * 16 / 9).ceilToDouble();
    if (size.width >= maxPhoneWidth || size.height >= phoneHeight) {
      return child;
    }
    return MediaQuery(
      data: media.copyWith(size: Size(size.width, phoneHeight)),
      child: child,
    );
  }
}
