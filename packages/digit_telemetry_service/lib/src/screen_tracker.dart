import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'telemetry_events.dart';
import 'telemetry_route_observer.dart';
import 'telemetry_sender.dart';
import 'tracking_policy.dart';

/// Knows where the user is, and sends the events that depend on it.
///
/// Does: keep the open module and its [TrackingPolicy], the screen on top and
/// its navigation params, and the time spent on it (paused while the app is
/// in the background); record each navigation as one step per frame; send,
/// after checking the policy:
/// - a screen view for every screen that comes to the top
/// - `navigated` for every step between two screens, with `from`, `to`,
///   `direction` (`forward` / `back`) and the seconds spent on `from`
/// - `action` for a tap on a tracked widget of the current screen
///   ([actionTapped])
///
/// Does not: talk to the telemetry tool, filter personal data or know about
/// login (that is [TelemetrySender]); get called by app code directly (the
/// app uses `DigitTelemetry.instance`, which owns the one tracker).
///
/// A module runs from [moduleOpened] until the home screen is back on top,
/// and is tracked as its own policy allows. Screens outside any module
/// (login, home, profile, ...) belong to module [appModule] and are tracked
/// as [appPolicy] allows. The step from an APP screen (e.g. home) into a
/// module's first screen is sent as [appModule], as [appPolicy] allows.
///
/// Route callbacks for one navigation (e.g. "pop back, then push") arrive one
/// by one in the same frame. They are recorded once at the end of the frame
/// as a single step, so screens the user never saw don't show up.
class ScreenTracker with WidgetsBindingObserver {
  ScreenTracker({required TelemetrySender service, TrackingPolicy? appPolicy})
      : _telemetry = service,
        appPolicy = appPolicy ?? TrackingPolicy.off;

  /// Sends what this tracker records.
  final TelemetrySender _telemetry;

  /// Module name for screens outside any module.
  static const appModule = TelemetryEvents.appModule;

  /// What may be sent for screens outside any module. Off until the app sets
  /// it; build it with `TrackingPolicy.forModule(ScreenTracker.appModule,
  /// json)`.
  TrackingPolicy appPolicy;

  /// Value of `to` when the user goes back to the home screen.
  static const home = TelemetryEvents.home;

  /// The open module, or null outside a module.
  String? _module;
  TrackingPolicy _modulePolicy = TrackingPolicy.off;

  String get _activeModule => _module ?? appModule;
  TrackingPolicy get _activePolicy =>
      _module == null ? appPolicy : _modulePolicy;

  /// Key of the screen the user currently sees.
  String? _current;

  /// Navigation params of [_current], for the `screenContext` sent with taps.
  Map<String, dynamic> _currentParams = const {};

  /// Time spent on [_current], paused while the app is in the background.
  final Stopwatch _onScreen = Stopwatch();

  /// The APP screen the user left when a module was opened, and the seconds
  /// spent on it. The step from it into the module is sent under the APP
  /// rules when the module's first screen appears.
  String? _entryFrom;
  double _entrySeconds = 0;

  /// The route on top at the end of this frame. Earlier routes in the same
  /// frame are overwritten, because the user never saw them.
  TelemetryRoute? _landedOn;

  /// Whether any route change in this frame went forward (push/replace).
  bool _movedForwardThisFrame = false;

  /// Whether [_commit] is already booked for the end of this frame.
  bool _commitScheduled = false;

  bool _listening = false;

  /// Starts pausing the screen timer while the app is in the background.
  void listenToAppLifecycle() {
    if (_listening) return;
    _listening = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_current != null) _onScreen.start();
    } else {
      _onScreen.stop();
    }
  }

  /// Called when module [module] (e.g. `AEFI`) is opened. [policy] says what
  /// may be sent for it; without one, nothing is sent until home.
  void moduleOpened(String module, {TrackingPolicy? policy}) {
    // Leaving an APP screen (e.g. home) for a module: remember it for the
    // entry step. Not when switching from another module.
    _entryFrom = _module == null ? _current : null;
    _entrySeconds = _secondsOnScreen();
    _module = module;
    _modulePolicy = policy ?? TrackingPolicy.off;
    _current = null;
    _currentParams = const {};
    _onScreen
      ..stop()
      ..reset();
  }

  /// Called when the screen with [key] comes to the top. [forward] is true
  /// when it was opened and false when the user came back to it.
  void screenShown(
    String key, {
    required bool forward,
    bool isFlowScreen = false,
    Map<String, dynamic> params = const {},
  }) {
    _landedOn = TelemetryRoute.screen(
      key,
      isFlowScreen: isFlowScreen,
      params: params,
    );
    _movedForwardThisFrame = _movedForwardThisFrame || forward;
    _schedule();
  }

  /// Called when the home screen, named [key], is back on top, which ends
  /// the module.
  void homeShown(String key) {
    _landedOn = TelemetryRoute.home(key);
    _schedule();
  }

  void _schedule() {
    if (_commitScheduled) return;
    _commitScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _commit());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Records the navigation collected during this frame as one step.
  void _commit() {
    _commitScheduled = false;

    final landed = _landedOn;
    final forward = _movedForwardThisFrame;

    _landedOn = null;
    _movedForwardThisFrame = false;

    if (landed == null) return;
    final screen = landed.key;

    if (landed.isHome) {
      _entryFrom = null; // module left before any of its screens appeared
      if (_module == null && _current == screen) return;
      if (_current != null) _recordStep(home, forward: false);
      _module = null;
      _modulePolicy = TrackingPolicy.off;
      _show(screen, const {});
      return;
    }
    if (screen == _current) return;

    if (landed.isFlowScreen && _module == null) {
      // A flow screen must belong to a module. Reaching here means a module
      // entry point does not report the module; nothing is sent for it.
      if (kDebugMode) {
        debugPrint('ScreenTracker: flow screen "$screen" shown with no '
            'module open; not sent. Report the module when it is opened.');
      }
      _current = screen;
      _currentParams = const {};
      _onScreen
        ..reset()
        ..start();
      return;
    }

    final entryFrom = _entryFrom;
    _entryFrom = null;
    if (entryFrom != null) {
      // First screen of a module opened from an APP screen: the step belongs
      // to APP and follows the APP rules.
      _sendStep(entryFrom, screen,
          forward: true,
          module: appModule,
          policy: appPolicy,
          seconds: _entrySeconds);
    } else if (_current != null) {
      _recordStep(screen, forward: forward);
    }
    _show(screen, landed.params);
  }

  /// Sends a screen view for [screen], if the active policy allows it, and
  /// starts timing it.
  void _show(String screen, Map<String, dynamic> params) {
    final module = _activeModule;
    final policy = _activePolicy;
    if (policy.allows(TrackCapability.screens,
        module: module, screen: screen)) {
      final props = <String, Object>{
        for (final key in policy.screenContext)
          if (_isPlainValue(params[key])) key: params[key] as Object,
        TelemetryEvents.module: module,
        TelemetryEvents.screen: screen,
      };
      _telemetry.screen(screen, properties: props);
    }
    _current = screen;
    _currentParams = params;
    _onScreen
      ..reset()
      ..start();
  }

  /// Called when a widget with tracking switched on is tapped on the current
  /// screen (a popup's buttons belong to the page under the popup). Sends
  /// `action` if the active policy tracks the current screen: the module's
  /// `analytics` block is enabled (for APP: the screen is not excluded). The
  /// widget's own config decides whether it is tracked; no capability in the
  /// `track` list is needed.
  ///
  /// [widget] names the widget (e.g. `registerBeneficiary`), [widgetType] is
  /// its kind (e.g. `button`) and [actionTypes] lists what the tap runs (e.g.
  /// `NAVIGATION`). [properties] are fixed details from the widget's config;
  /// only text, number and true/false values are sent, and they never
  /// replace the standard properties. The screen's `screenContext` values
  /// are added, as on its screen view.
  void actionTapped(
    String widget, {
    required String widgetType,
    List<String> actionTypes = const [],
    Map<String, Object?> properties = const {},
  }) {
    final screen = _current;
    if (screen == null) return;
    final module = _activeModule;
    final policy = _activePolicy;

    if (!policy.tracksScreen(module: module, screen: screen)) return;

    final props = <String, Object>{
      for (final entry in properties.entries)
        if (_isPlainValue(entry.value)) entry.key: entry.value as Object,
      for (final key in policy.screenContext)
        if (_isPlainValue(_currentParams[key]))
          key: _currentParams[key] as Object,
      TelemetryEvents.module: module,
      TelemetryEvents.screen: screen,
      TelemetryEvents.widget: widget,
      TelemetryEvents.widgetType: widgetType,
      if (actionTypes.isNotEmpty)
        TelemetryEvents.actionTypes: actionTypes.join(','),
    };
    _telemetry.track(TelemetryEvents.action, properties: props);
  }

  static bool _isPlainValue(Object? value) =>
      value is String || value is num || value is bool;

  /// Sends `navigated` from [_current] to [to] for the active module, if its
  /// policy allows it for either screen.
  void _recordStep(String to, {required bool forward}) => _sendStep(
        _current!,
        to,
        forward: forward,
        module: _activeModule,
        policy: _activePolicy,
        seconds: _secondsOnScreen(),
      );

  /// Seconds spent on [_current] so far, to one decimal.
  double _secondsOnScreen() =>
      (_onScreen.elapsedMilliseconds / 100).round() / 10;

  /// Sends `navigated` from [from] to [to] as [module], if [policy] allows it
  /// for either screen. [seconds] is the time spent on [from].
  void _sendStep(
    String from,
    String to, {
    required bool forward,
    required String module,
    required TrackingPolicy policy,
    required double seconds,
  }) {
    final capability =
        forward ? TrackCapability.navigation : TrackCapability.backNavigation;
    bool allowed(TrackCapability c) =>
        policy.allows(c, module: module, screen: from) ||
        policy.allows(c, module: module, screen: to);
    if (!allowed(capability)) return;

    final props = <String, Object>{
      TelemetryEvents.module: module,
      TelemetryEvents.from: from,
      TelemetryEvents.to: to,
      TelemetryEvents.direction:
          forward ? TelemetryEvents.forward : TelemetryEvents.back,
      if (policy.allows(TrackCapability.timeOnScreen,
          module: module, screen: from))
        TelemetryEvents.secondsOnScreen: seconds,
    };
    _telemetry.track(TelemetryEvents.navigated, properties: props);
  }
}
