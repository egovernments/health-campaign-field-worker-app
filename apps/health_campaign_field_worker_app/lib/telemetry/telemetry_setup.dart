import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:digit_flow_builder/telemetry/flow_builder_events.dart';
import 'package:digit_forms_engine/telemetry/forms_engine_events.dart';
import 'package:digit_data_model/data_model.dart';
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
/// - send `offline` when the network drops and `online` when it is back,
///   and keep `connectivity` (online / offline) on every event, if the APP
///   rules have `connectivity`
///
/// - build the selected campaign's properties ([campaignProperties]), which
///   the project bloc sets on every event when the campaign changes
///
/// Does not: get called by screens, blocs or buttons. They call
/// `DigitTelemetry.instance` directly, e.g. `moduleOpened`, `identify`,
/// `actionTapped`.
///
/// Never throws: telemetry must not break app start.
class TelemetrySetup {
  /// Wires [telemetry] for this app. [startupTime] is the time from launch
  /// until the app was ready, sent with `app_started`.
  ///
  /// [initialConnectivity] is the network at app start, which sets the
  /// `connectivity` property on the first events; [connectivityChanges]
  /// reports later changes. Without them no `connectivity`, `offline` or
  /// `online` is sent. [now] is for tests.
  TelemetrySetup(
    DigitTelemetry telemetry, {
    required Duration startupTime,
    List<ConnectivityResult>? initialConnectivity,
    Stream<List<ConnectivityResult>>? connectivityChanges,
    DateTime Function()? now,
  })  : _telemetry = telemetry,
        _startupSeconds = (startupTime.inMilliseconds / 1000).round(),
        _now = now ?? DateTime.now {
    _telemetry.appPolicy = appScreenPolicy;
    FlowBuilderEvents.onWidgetTap = _onWidgetTap;
    FormsEngineEvents.onTap = _onFormTap;
    if (initialConnectivity != null) {
      _setConnectivity(_networkType(initialConnectivity) != null);
    }
    connectivityChanges?.listen(_onConnectivity, onError: (_) {});
  }

  /// How long app start waits for the first network check.
  static const _connectivityCheckLimit = Duration(seconds: 1);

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
    final connectivity = Connectivity();
    List<ConnectivityResult>? initial;
    try {
      initial = await connectivity
          .checkConnectivity()
          .timeout(_connectivityCheckLimit);
    } catch (_) {
      // Unknown at start: `connectivity` is set at the first change.
    }
    return TelemetrySetup(
      telemetry,
      startupTime: startClock.elapsed,
      initialConnectivity: initial,
      connectivityChanges: connectivity.onConnectivityChanged,
    );
  }

  final DigitTelemetry _telemetry;
  final DateTime Function() _now;

  /// When the network dropped and `offline` was sent; null while online.
  /// Kept in memory only, so a drop is forgotten if the app is closed.
  DateTime? _offlineSince;

  /// The `connectivity` value last set; null until known.
  bool? _connected;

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

  /// Online means Wi-Fi or mobile data, as for sync. The `connectivity`
  /// property is updated first, so the events below carry the new value.
  /// `offline` is sent at the drop; `online` only after an `offline`, with
  /// the network type and the seconds since the drop. Repeated reports of
  /// the same state send nothing.
  Future<void> _onConnectivity(List<ConnectivityResult> results) async {
    try {
      final type = _networkType(results);
      await _setConnectivity(type != null);
      if (type == null) {
        if (_offlineSince != null || !_tracksConnectivity) return;
        _offlineSince = _now();
        await _telemetry.track(TelemetryEvents.offline);
        return;
      }
      final since = _offlineSince;
      _offlineSince = null;
      if (since == null || !_tracksConnectivity) return;
      await _telemetry.track(TelemetryEvents.online, properties: {
        TelemetryEvents.networkType: type,
        TelemetryEvents.offlineSeconds: _now().difference(since).inSeconds,
      });
    } catch (_) {
      // Telemetry must never break the app.
    }
  }

  /// The campaign properties for [project], put on every event once it is
  /// the selected project: `campaign_number` (its `referenceID`) and
  /// `campaign_type` (its `projectType`, else `additionalDetails.projectType.code`).
  /// Empty values are left out.
  static TelemetryProperties campaignProperties(ProjectModel project) {
    String? present(String? value) =>
        value == null || value.trim().isEmpty ? null : value;
    final number = present(project.referenceID);
    final type = present(project.projectType) ??
        present(project.additionalDetails?.projectType?.code);
    return {
      if (number != null) TelemetryEvents.campaignNumber: number,
      if (type != null) TelemetryEvents.campaignType: type,
    };
  }

  /// [TelemetryEvents.wifi], [TelemetryEvents.mobile], or null when on
  /// neither (offline).
  static String? _networkType(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.wifi)
          ? TelemetryEvents.wifi
          : results.contains(ConnectivityResult.mobile)
              ? TelemetryEvents.mobile
              : null;

  /// Sets `connectivity` on every later event when it changes. Needs only
  /// the APP rule: the sender keeps it until telemetry starts.
  Future<void> _setConnectivity(bool connected) async {
    if (_connected == connected || !_connectivityRule) return;
    _connected = connected;
    await _telemetry.setSuperProperties({
      TelemetryEvents.connectivity: connected
          ? TelemetryEvents.connectionOnline
          : TelemetryEvents.connectionOffline,
    });
  }

  /// The APP rules have `connectivity`.
  bool get _connectivityRule =>
      _telemetry.appPolicy.tracksModule(TelemetryEvents.appModule) &&
      _telemetry.appPolicy.capabilities.contains(TrackCapability.connectivity);

  /// Telemetry is on and the APP rules have `connectivity`.
  bool get _tracksConnectivity => _telemetry.isEnabled && _connectivityRule;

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
