import 'package:digit_telemetry_service/digit_telemetry_service.dart';

/// What is sent for screens outside any module (language, login, Home,
/// profile, ...), which telemetry calls module `APP`: screen views, forward
/// and back steps between these screens with the time spent on each, and the
/// step from one of them into a module's first screen. `connectivity` sends
/// `offline` and `online` when the network drops and comes back
/// (`TelemetrySetup`). Dart buttons that call
/// `DigitTelemetry.instance.actionTapped` (e.g. the village taps on
/// `CurrentBoundaryRoute`) send `action` on any screen these rules track; no
/// `track` value is needed for taps.
///
/// Every routed screen is tracked; add a screen key (route name, `*`
/// wildcards allowed) to `exclude` to stop sending it, taps included. Built
/// with `fromJson`, not `forModule`, because a module's `analytics` block has
/// no screen filter.
final appScreenPolicy = TrackingPolicy.fromJson(
  const {
    'enabled': true,
    'modules': [TelemetryEvents.appModule],
    'track': [
      'SCREENS',
      'NAVIGATION',
      'BACK_NAVIGATION',
      'TIME_ON_SCREEN',
      'CONNECTIVITY',
    ],
    'screens': {
      'include': ['*'],
      'exclude': <String>[],
    },
  },
);
