import 'package:flutter/widgets.dart';

import 'screen_tracker.dart';
import 'telemetry_provider.dart';
import 'telemetry_route_observer.dart';
import 'telemetry_sender.dart';
import 'tracking_policy.dart';

/// The front door to telemetry: the only class app code calls.
///
/// Reach it from anywhere, no `BuildContext` needed:
/// ```dart
/// DigitTelemetry.instance.moduleOpened('HOUSEHOLDSTRATEGY', moduleData);
/// DigitTelemetry.instance.actionTapped('syncButton', widgetType: 'button');
/// ```
///
/// Does: offer every telemetry call in one place, grouped as
/// - setup: [initialize], [start], [stop], [isEnabled], [setSuperProperties],
///   [appPolicy]
/// - user: [identify], [reset]
/// - where the user is: [moduleOpened], [routeObserver]
/// - events: [actionTapped], [track] (app-level events such as
///   `app_started`)
///
/// Does not: hold logic or state of its own. Each call is handed to the
/// class that owns it: [ScreenTracker] for anything tied to the current
/// module or screen, [TelemetrySender] for sending and the user. Neither is
/// exported, so they cannot be used around this class.
///
/// Never throws: telemetry must not break a user action.
class DigitTelemetry {
  DigitTelemetry._(this._sender, this._tracker);

  factory DigitTelemetry._create(TelemetryProvider provider) {
    final sender = TelemetrySender(provider);
    return DigitTelemetry._(sender, ScreenTracker(service: sender));
  }

  /// Set by [initialize]. Private, so no other code can replace it.
  static DigitTelemetry? _instance;

  /// Returned in release builds when [instance] is read before [initialize].
  static final DigitTelemetry _noop =
      DigitTelemetry._create(const NoopTelemetryProvider());

  /// The app's telemetry. Read-only; set once by [initialize].
  ///
  /// Reading it before [initialize] is a programming error: debug builds
  /// fail with an [AssertionError] so the mistake is caught early, and
  /// release builds get an instance that sends nothing, so telemetry can
  /// never crash the app.
  static DigitTelemetry get instance {
    final current = _instance;
    if (current != null) return current;
    assert(
      false,
      'DigitTelemetry.initialize() must be called before using '
      'DigitTelemetry.instance.',
    );
    return _noop;
  }

  /// Sets up [instance] with [provider], the telemetry tool (e.g.
  /// `PosthogProvider`). Call once at app start. Nothing is sent until
  /// [start].
  static DigitTelemetry initialize(TelemetryProvider provider) {
    final telemetry = DigitTelemetry._create(provider);
    _instance = telemetry;
    return telemetry;
  }

  /// Forgets the instance, so a test can check behaviour before
  /// [initialize]. Never call this from app code.
  @visibleForTesting
  static void resetForTesting() => _instance = null;

  final TelemetrySender _sender;
  final ScreenTracker _tracker;

  // ---- Setup ---------------------------------------------------------------

  /// Whether events are being sent right now: configured and started.
  bool get isEnabled => _sender.isEnabled;

  /// Starts sending events. Calling it again while started does nothing.
  Future<void> start() => _sender.start();

  /// Stops sending events.
  Future<void> stop() => _sender.stop();

  /// Adds [properties] to every later event, e.g. tenant and app version.
  /// Keys already set are overwritten; other keys are kept. Kept until
  /// [start] if set before it.
  ///
  /// They are kept after [reset] (logout) unless [clearOnReset] is true: use
  /// it for properties of the logged-in user's session, such as the campaign.
  Future<void> setSuperProperties(
    TelemetryProperties properties, {
    bool clearOnReset = false,
  }) =>
      _sender.setSuperProperties(properties, clearOnReset: clearOnReset);

  /// What may be sent for screens outside any module (login, home,
  /// profile, ...). Off until the app sets it.
  TrackingPolicy get appPolicy => _tracker.appPolicy;
  set appPolicy(TrackingPolicy policy) => _tracker.appPolicy = policy;

  // ---- User ----------------------------------------------------------------

  /// Ties the following events to the logged-in user. [userId] must be an
  /// opaque ID (the user UUID), never a name or phone number.
  Future<void> identify(String userId, {TelemetryProperties? properties}) =>
      _sender.identify(userId, properties: properties);

  /// Forgets the current user. Called on logout. Super properties are kept
  /// on later events, except those set with `clearOnReset`.
  Future<void> reset() => _sender.reset();

  // ---- Where the user is ---------------------------------------------------

  /// Tells telemetry that module [module] (e.g. `HOUSEHOLDSTRATEGY`) is
  /// opening. Call it just before pushing the module's first screen.
  ///
  /// [moduleData] is the module's flow config (the MDMS record's `data`, or
  /// the bundled sample). Its `analytics` block decides what is sent for the
  /// module; without one, the module is not tracked. So turning tracking on
  /// for a module is a config change only.
  void moduleOpened(String module, Object? moduleData) {
    try {
      final analytics = moduleData is Map ? moduleData['analytics'] : null;
      _tracker.moduleOpened(
        module,
        policy: TrackingPolicy.forModule(module, analytics),
      );
    } catch (_) {
      // Telemetry must never block opening a module.
    }
  }

  /// A new observer for a navigator; [resolve] names the app's routes. Each
  /// navigator needs its own instance (nested routers inherit it).
  NavigatorObserver routeObserver(TelemetryRouteResolver resolve) =>
      TelemetryRouteObserver(resolve, tracker: _tracker);

  // ---- Events --------------------------------------------------------------

  /// Records a user tap (button, card, popup button) as an `action` event,
  /// with the current screen and module. Call it first in the tap handler.
  /// Not for things that happen without a tap; use [track] for those.
  /// Sent only if the current module's `analytics` block is enabled (for
  /// APP screens: the APP rules track the screen).
  void actionTapped(
    String widget, {
    required String widgetType,
    List<String> actionTypes = const [],
    Map<String, Object?> properties = const {},
  }) {
    try {
      _tracker.actionTapped(
        widget,
        widgetType: widgetType,
        actionTypes: actionTypes,
        properties: properties,
      );
    } catch (_) {
      // Telemetry must never break a tap.
    }
  }

  /// Records something that happened without a tap at that moment (app
  /// started, network dropped, transfer finished) as its own event name.
  /// Sent whenever telemetry is on; adds no screen or module, so pass what's
  /// needed in [properties]. Use names from `TelemetryEvents`.
  Future<void> track(String event, {TelemetryProperties? properties}) =>
      _sender.track(event, properties: properties);
}
