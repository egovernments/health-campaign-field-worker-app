// Golden journey test: freezes what the telemetry code sends, so the
// architecture refactor (2026-12) can prove that only the structure changed.
//
// A scripted session goes through the public API and the route observer, and
// every call that reaches the provider (what PostHog would receive) is
// written as one line. The lines must match test/golden/journey_events.txt
// exactly. Only the "Wiring" block below may change during the refactor
// (class and method names); the script and the golden file must not.
//
// To rewrite the golden file on purpose (never during the refactor):
//   flutter test test/golden_journey_test.dart --dart-define=UPDATE_GOLDEN=true

import 'dart:convert';
import 'dart:io';

import 'package:digit_telemetry_service/digit_telemetry_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _goldenPath = 'test/golden/journey_events.txt';
const _update = bool.fromEnvironment('UPDATE_GOLDEN');

/// Writes every provider call as one line, properties in key order.
class _RecordingProvider implements TelemetryProvider {
  final lines = <String>[];

  void _record(String call, [Map<String, Object>? properties]) {
    if (properties == null) {
      lines.add(call);
      return;
    }
    final sorted = {
      for (final key in properties.keys.toList()..sort())
        key: key == 'seconds_on_screen' ? 'N' : properties[key],
    };
    lines.add('$call ${jsonEncode(sorted)}');
  }

  @override
  String get name => 'recording';
  @override
  bool get isConfigured => true;
  @override
  Future<void> start() async => _record('start');
  @override
  Future<void> stop() async => _record('stop');
  @override
  Future<void> identify(String userId, TelemetryProperties? properties) async =>
      _record('identify $userId', properties);
  @override
  Future<void> reset() async => _record('reset');
  @override
  Future<void> screen(String name, TelemetryProperties? properties) async =>
      _record('screen $name', properties);
  @override
  Future<void> capture(String event, TelemetryProperties? properties) async =>
      _record('capture $event', properties);
  @override
  Future<void> register(TelemetryProperties properties) async =>
      _record('register', properties);
}

/// Names routes the way the app's resolver does: name = screen key,
/// arguments = {'flow': true, 'params': {...}} for flow screens, no name =
/// dialog (ignored).
TelemetryRoute? _resolve(Route<dynamic> route) {
  final name = route.settings.name;
  if (name == null) return null;
  if (name == 'HomeRoute') return const TelemetryRoute.home('HomeRoute');
  final args = route.settings.arguments;
  if (args is Map && args['flow'] == true) {
    return TelemetryRoute.screen(
      name,
      isFlowScreen: true,
      params: Map<String, dynamic>.from(args['params'] as Map? ?? const {}),
    );
  }
  return TelemetryRoute.screen(name);
}

Route<void> _page(String? name,
        {Map<String, dynamic>? params, bool flow = false}) =>
    MaterialPageRoute<void>(
      builder: (_) => const SizedBox(),
      settings: RouteSettings(
        name: name,
        arguments: flow ? {'flow': true, 'params': params ?? const {}} : null,
      ),
    );

final _appPolicy = TrackingPolicy.forModule('APP', {
  'enabled': true,
  'track': ['SCREENS'],
});

const _enumerationAnalytics = {
  'enabled': true,
  'track': [
    'SCREENS',
    'NAVIGATION',
    'BACK_NAVIGATION',
    'TIME_ON_SCREEN',
  ],
  'screenContext': ['purpose'],
};

void main() {
  testWidgets('golden journey: what reaches the provider', (tester) async {
    // ---- Wiring (the only part the refactor may change) -------------------
    final provider = _RecordingProvider();
    addTearDown(DigitTelemetry.resetForTesting);
    final telemetry = DigitTelemetry.initialize(provider);
    telemetry.appPolicy = _appPolicy;
    final observer = telemetry.routeObserver(_resolve);
    Future<void> setCommon(TelemetryProperties p) =>
        telemetry.setSuperProperties(p);
    Future<void> start() => telemetry.start();
    Future<void> stop() => telemetry.stop();
    Future<void> appEvent(String name, TelemetryProperties p) =>
        telemetry.track(name, properties: p);
    Future<void> login(String id, TelemetryProperties p) =>
        telemetry.identify(id, properties: p);
    Future<void> logout() => telemetry.reset();
    void openModule(String module, Object? analytics) =>
        telemetry.moduleOpened(module, {'analytics': analytics});
    void tap(String widget,
            {String widgetType = 'button',
            List<String> actionTypes = const [],
            Map<String, Object?> properties = const {}}) =>
        telemetry.actionTapped(widget,
            widgetType: widgetType,
            actionTypes: actionTypes,
            properties: properties);
    // ------------------------------------------------------------------------

    Future<void> frame() => tester.pump();
    Route<void>? top;
    Future<void> push(Route<void> route) async {
      observer.didPush(route, top);
      top = route;
      await frame();
    }

    // App start: common properties before start are kept and sent on start.
    await setCommon({
      'tenant_id': 'mz',
      'app_env': 'qa',
      'app_version': '1.0.0',
      'phone_number': '9999999999', // personal: never sent
    });
    tap('tooEarly'); // no screen yet: dropped
    await start();
    await appEvent('app_started', {'seconds': 3});

    // Before login: APP screens, screen views only.
    final language = _page('LanguageSelectionRoute');
    await push(language);
    final loginPage = _page('LoginRoute');
    await push(loginPage);
    await login('user-uuid-1', {
      'roles': 'DISTRIBUTOR, REGISTRAR',
      'mobile_number': '9999999999', // personal: never sent
    });
    final project = _page('ProjectSelectionRoute');
    observer.didReplace(newRoute: project, oldRoute: loginPage);
    top = project;
    await frame();
    final home = _page('HomeRoute');
    observer.didReplace(newRoute: home, oldRoute: project);
    top = home;
    await frame();
    tap('syncButton'); // APP rules on: sent (taps need no `track` value)
    await push(_page(null)); // a dialog: ignored
    observer.didPop(_page(null), home);
    top = home;
    await frame();

    // A flow screen with no module open is never sent.
    await push(_page('searchBeneficiary', flow: true));
    observer.didPop(top!, home);
    top = home;
    await frame();

    // Village selection, then the Enumeration module opens.
    final village = _page('CurrentBoundaryRoute');
    await push(village);
    openModule('HOUSEHOLDSTRATEGY', _enumerationAnalytics);
    final search = _page('searchBeneficiary', flow: true);
    await push(search);
    tap('registerBeneficiary',
        actionTypes: ['NAVIGATION'], properties: {'popup': 'none'});

    // Register: three form pages with purpose; unlisted params dropped.
    final location =
        _page('HOUSEHOLD/beneficiaryLocation', flow: true, params: {
      'purpose': 'register_household',
      'selectedIndividualName': 'Asha', // not in screenContext
    });
    await push(location);
    final details = _page('HOUSEHOLD/householdDetails',
        flow: true, params: {'purpose': 'register_household'});
    await push(details);
    // Phone back button, then forward again.
    observer.didPop(details, location);
    top = location;
    await frame();
    final details2 = _page('HOUSEHOLD/householdDetails',
        flow: true, params: {'purpose': 'register_household'});
    await push(details2);
    final head = _page('HOUSEHOLD/beneficiaryDetails',
        flow: true, params: {'purpose': 'register_household'});
    await push(head);

    // Save: pop the form pages and push Household Overview in one frame.
    observer.didPop(head, details2);
    observer.didPop(details2, location);
    observer.didPop(location, search);
    final overview = _page('householdOverview',
        flow: true, params: {'HouseholdClientReferenceId': 'hh-1'});
    observer.didPush(overview, search);
    top = overview;
    await frame();

    // A popup button: reports the page under the popup.
    tap('download_beneficiary_id', actionTypes: [
      'CLOSE_POPUP',
      'NAVIGATE_TO_BENEFICIARY_ID_DOWN_SYNC'
    ], properties: {
      'popup': 'low_ids',
      'list': ['not', 'plain'], // not a plain value: dropped
      'screen': 'OTHER', // cannot replace the screen
    });
    tap('untrackedButAllowed', widgetType: 'card');

    // Background and resume do not create events.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frame();

    // Add member, then back to Household Overview.
    final addMember = _page('ADD_MEMBER/beneficiaryDetails',
        flow: true, params: {'purpose': 'add_member'});
    await push(addMember);
    observer.didPop(addMember, overview);
    top = overview;
    await frame();

    // Back to Home in one go: ends the module.
    observer.didPop(overview, search);
    observer.didPop(search, village);
    observer.didPop(village, home);
    top = home;
    await frame();
    tap('afterModule'); // APP again: sent under the APP rules

    // Telemetry switched off: nothing is sent; switched on again.
    await stop();
    await push(_page('ProfileRoute'));
    await start();
    observer.didPop(top!, home);
    top = home;
    await frame();

    // Logout.
    await logout();
    final loginAgain = _page('LoginRoute');
    observer.didReplace(newRoute: loginAgain, oldRoute: home);
    top = loginAgain;
    await frame();

    final actual = provider.lines.join('\n');
    final file = File(_goldenPath);
    if (_update) {
      file
        ..createSync(recursive: true)
        ..writeAsStringSync('$actual\n');
    }
    expect(actual, file.readAsStringSync().trimRight());
  });
}
