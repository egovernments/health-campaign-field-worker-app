import 'package:flutter/widgets.dart';

import 'screen_tracker.dart';

/// What the app says about a route, for telemetry.
@immutable
class TelemetryRoute {
  /// A screen with key [key], e.g. `AEFI_CREATE/aefiCaseDetails`.
  ///
  /// [isFlowScreen] is true for screens built from a module's flow config;
  /// they are only sent while that module is open. [params] are the
  /// screen's navigation params; the module's policy picks which of them are
  /// sent (`screenContext`).
  const TelemetryRoute.screen(
    this.key, {
    this.isFlowScreen = false,
    this.params = const {},
  }) : isHome = false;

  /// The home screen, named [key]: reaching it ends the current module.
  const TelemetryRoute.home(this.key)
      : isHome = true,
        isFlowScreen = false,
        params = const {};

  final String key;
  final bool isHome;
  final bool isFlowScreen;
  final Map<String, dynamic> params;
}

/// Names a route for telemetry, or returns null to ignore it (dialogs,
/// popups, routes the app does not want tracked). Supplied by the app, so
/// this package does not depend on the app's router.
typedef TelemetryRouteResolver = TelemetryRoute? Function(Route<dynamic> route);

/// Reports each route that comes to the top of a navigator to
/// [ScreenTracker].
///
/// Does: turn push, pop and replace into "screen shown" / "home shown".
/// Does not: name screens (the app's [TelemetryRouteResolver] does) or send
/// anything itself.
///
/// Get one from `DigitTelemetry.instance.routeObserver(resolve)` and add it
/// to the navigator's observers. Each navigator needs its own instance.
class TelemetryRouteObserver extends NavigatorObserver {
  TelemetryRouteObserver(this._resolve, {required ScreenTracker tracker})
      : _tracker = tracker {
    _tracker.listenToAppLifecycle();
  }

  final TelemetryRouteResolver _resolve;
  final ScreenTracker _tracker;

  @override
  void didPush(Route route, Route? previousRoute) =>
      _onTop(route, forward: true);

  @override
  void didPop(Route route, Route? previousRoute) =>
      _onTop(previousRoute, forward: false);

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) =>
      _onTop(newRoute, forward: true);

  void _onTop(Route? route, {required bool forward}) {
    if (route == null) return;
    final TelemetryRoute? resolved;
    try {
      resolved = _resolve(route);
    } catch (_) {
      return;
    }
    if (resolved == null) return;
    if (resolved.isHome) {
      _tracker.homeShown(resolved.key);
    } else {
      _tracker.screenShown(
        resolved.key,
        forward: forward,
        isFlowScreen: resolved.isFlowScreen,
        params: resolved.params,
      );
    }
  }
}
