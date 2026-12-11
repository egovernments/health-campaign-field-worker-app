import 'package:digit_telemetry_service/digit_telemetry_service.dart';

/// What is sent for screens outside any module (language, login, Home,
/// profile, ...), which telemetry calls module `APP`: screen views, forward
/// and back steps between these screens with the time spent on each, and the
/// step from one of them into a module's first screen. `connectivity` sends
/// `offline` and `online` when the network drops and comes back
/// (`TelemetrySetup`). `actions` sends `action` for Dart buttons that call
/// `DigitTelemetry.instance.actionTapped` (e.g. the village taps on
/// `CurrentBoundaryRoute`).
///
/// Every routed screen is tracked; add a screen key (route name, `*`
/// wildcards allowed) to `exclude` to stop sending it.
final appScreenPolicy = TrackingPolicy.forModule(
  TelemetryEvents.appModule,
  const {
    'enabled': true,
    'track': [
      'screens',
      'navigation',
      'backNavigation',
      'timeOnScreen',
      'connectivity',
      'actions',
    ],
    'screens': {
      'include': ['*'],
      'exclude': <String>[],
    },
  },
);
