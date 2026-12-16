/// Product telemetry for DIGIT apps behind one provider-independent API.
///
/// App code calls one class, [DigitTelemetry], from anywhere:
/// ```dart
/// // once, at app start
/// DigitTelemetry.initialize(PosthogProvider(host: host, apiKey: key));
/// DigitTelemetry.instance.appPolicy =
///     TrackingPolicy.forModule(TelemetryEvents.appModule, appJson);
/// await DigitTelemetry.instance.start(); // e.g. when a config switch is on
///
/// // router
/// navigatorObservers: () => [DigitTelemetry.instance.routeObserver(resolve)]
///
/// // when a module opens: its flow config's `analytics` block decides
/// DigitTelemetry.instance.moduleOpened('AEFI', moduleData);
///
/// // login / logout, taps, app events
/// DigitTelemetry.instance.identify(userUuid, properties: {'roles': roles});
/// DigitTelemetry.instance.actionTapped('syncButton', widgetType: 'button');
/// DigitTelemetry.instance.track(TelemetryEvents.appStarted, properties: {...});
/// ```
/// To change the telemetry tool, implement [TelemetryProvider] and pass it to
/// [DigitTelemetry.initialize]; no other code changes.
///
/// Inside the package (not exported): `TelemetrySender` sends, filters
/// personal data and remembers the user; `ScreenTracker` knows the current
/// module and screen and sends screen views, steps and taps.
library digit_telemetry_service;

export 'src/digit_telemetry.dart';
export 'src/providers/posthog_provider.dart';
export 'src/telemetry_events.dart';
export 'src/telemetry_provider.dart';
export 'src/telemetry_route_observer.dart'
    show TelemetryRoute, TelemetryRouteResolver;
export 'src/tracking_policy.dart';
