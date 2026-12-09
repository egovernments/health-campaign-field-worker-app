import 'package:digit_flow_builder/telemetry/flow_builder_events.dart';
import 'package:digit_forms_engine/telemetry/forms_engine_events.dart';
import 'package:digit_telemetry_service/digit_telemetry_service.dart';
import 'package:flutter/widgets.dart';

import '../data/local_store/no_sql/schema/app_configuration.dart';
import 'app_screen_policy.dart';
import 'app_screen_resolver.dart';

/// All of the app's telemetry wiring, in one place. Used only at app start:
/// created in `main.dart`, then given to the router and the app-config bloc.
///
/// Does:
/// - set up [DigitTelemetry] with PostHog and the common properties
///   ([initialize])
/// - set the rules for screens outside modules (`appScreenPolicy`)
/// - send tracked flow-builder and forms-engine taps as `action` (listens
///   to `FlowBuilderEvents` and `FormsEngineEvents`)
/// - give the router its observer, which names routes with
///   `resolveTelemetryRoute` ([routeObserver])
/// - turn telemetry on or off from the app config, and send `app_started`
///   once ([onConfigLoaded])
///
/// Does not: get called by screens, blocs or buttons. They call
/// `DigitTelemetry.instance` directly, e.g. `moduleOpened`, `identify`,
/// `actionTapped`.
///
/// Never throws: telemetry must not break app start.
class TelemetrySetup {
  /// Wires [telemetry] for this app. [startupTime] is the time from launch
  /// until the app was ready, sent with `app_started`.
  TelemetrySetup(DigitTelemetry telemetry, {required Duration startupTime})
      : _telemetry = telemetry,
        _startupSeconds = (startupTime.inMilliseconds / 1000).round() {
    _telemetry.appPolicy = appScreenPolicy;
    FlowBuilderEvents.onWidgetTap = _onWidgetTap;
    FormsEngineEvents.onTap = _onFormTap;
  }

  /// Sets up telemetry once at app start: PostHog with [host] and [apiKey]
  /// (from `.env`), and [commonProperties] on every event. This is the only
  /// place that names the telemetry tool. Nothing is sent until the app
  /// config turns it on ([onConfigLoaded]).
  static Future<TelemetrySetup> initialize({
    required String host,
    required String apiKey,
    required TelemetryProperties commonProperties,
    required Stopwatch startClock,
  }) async {
    final telemetry = DigitTelemetry.initialize(
      PosthogProvider(host: host, apiKey: apiKey),
    );
    await telemetry.setSuperProperties(commonProperties);
    return TelemetrySetup(telemetry, startupTime: startClock.elapsed);
  }

  final DigitTelemetry _telemetry;

  /// Seconds from launch until the app was ready, sent as `app_started`.
  final int _startupSeconds;
  bool _appStartedSent = false;

  /// A new observer for a navigator. Each router needs its own instance.
  NavigatorObserver routeObserver() =>
      _telemetry.routeObserver(resolveTelemetryRoute);

  /// Turns telemetry on or off from the app config (MDMS
  /// `HCM.APP_CONFIG.ENABLE_TELEMETRY`; missing = off). Called each time the
  /// app config is loaded; telemetry stays off until then.
  /// `FIREBASE_CONFIG.enableAnalytics` is not used for telemetry.
  ///
  /// `start()` does nothing when `.env` has no telemetry host or key, so
  /// both the config switch and `.env` must allow it.
  Future<void> onConfigLoaded(AppConfiguration config) async {
    try {
      if (config.enableTelemetry == true) {
        await _telemetry.start();
        if (!_appStartedSent && _telemetry.isEnabled) {
          _appStartedSent = true;
          await _telemetry.track(TelemetryEvents.appStarted, properties: {
            TelemetryEvents.seconds: _startupSeconds,
          });
        }
      } else {
        await _telemetry.stop();
      }
    } catch (_) {
      // Telemetry must never break app start.
    }
  }

  /// Sends a tracked flow-builder tap. The tracker adds the module, screen
  /// and `screenContext`, and drops it unless the module's `analytics.track`
  /// has `actions`.
  void _onWidgetTap(FlowWidgetTap tap) {
    _telemetry.actionTapped(
      tap.widget,
      widgetType: tap.format,
      actionTypes: tap.actionTypes,
      properties: tap.properties,
    );
  }

  /// Sends a tracked forms-engine button tap (form page or field button),
  /// the same way as a flow-builder tap. `button` is in its properties.
  void _onFormTap(FormTap tap) {
    _telemetry.actionTapped(
      tap.widget,
      widgetType: tap.format,
      properties: tap.properties,
    );
  }
}
