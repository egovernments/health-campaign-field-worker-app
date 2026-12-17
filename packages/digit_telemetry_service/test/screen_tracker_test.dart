import 'package:digit_telemetry_service/digit_telemetry_service.dart';
import 'package:digit_telemetry_service/src/screen_tracker.dart';
import 'package:digit_telemetry_service/src/telemetry_sender.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Event {
  _Event(this.name, this.properties);
  final String name;
  final TelemetryProperties properties;
}

/// Records what the tracker sends.
class _FakeTelemetry implements TelemetrySender {
  final events = <_Event>[];
  final screens = <String>[];
  final screenProperties = <TelemetryProperties>[];

  @override
  bool get isEnabled => true;
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> identify(String userId,
      {TelemetryProperties? properties}) async {}
  @override
  Future<void> reset() async {}
  @override
  Future<void> screen(String name, {TelemetryProperties? properties}) async {
    screens.add(name);
    screenProperties.add(properties ?? const {});
  }

  @override
  Future<void> track(String event, {TelemetryProperties? properties}) async =>
      events.add(_Event(event, properties ?? const {}));
  @override
  Future<void> setSuperProperties(TelemetryProperties properties) async {}

  List<String> steps() => [
        for (final e in events)
          '${e.properties['from']} → ${e.properties['to']} '
              '(${e.properties['direction']})',
      ];
}

TrackingPolicy _policy({
  String module = 'AEFI',
  bool enabled = true,
  List<String> screenContext = const [],
  List<String> track = const [
    'SCREENS',
    'NAVIGATION',
    'BACK_NAVIGATION',
    'TIME_ON_SCREEN',
  ],
}) =>
    TrackingPolicy.forModule(module, {
      'enabled': enabled,
      'track': track,
      'screenContext': screenContext,
    });

final _appPolicy = TrackingPolicy.forModule(ScreenTracker.appModule, {
  'enabled': true,
  'track': ['SCREENS'],
});

const _home = 'HomeRoute';

void main() {
  testWidgets('AEFI report: screens, steps and a back press', (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake);

    tracker.moduleOpened('AEFI', policy: _policy());
    for (final (key, forward) in [
      ('aefiOverview', true),
      ('AEFI_CREATE/aefiLocation', true),
      ('AEFI_CREATE/childDetails', true),
      ('AEFI_CREATE/aefiCaseDetails', true),
      ('AEFI_CREATE/childDetails', false), // phone back button
      ('AEFI_CREATE/aefiCaseDetails', true),
      ('AEFI_CREATE/summary', true),
    ]) {
      tracker.screenShown(key, forward: forward);
      await tester.pump();
    }
    // Submit: the form pages close and the acknowledgement opens.
    tracker.screenShown('aefiOverview', forward: false);
    tracker.screenShown('aefiAcknowledgement', forward: true);
    await tester.pump();
    tracker.homeShown(_home);
    await tester.pump();

    expect(fake.screens, [
      'aefiOverview',
      'AEFI_CREATE/aefiLocation',
      'AEFI_CREATE/childDetails',
      'AEFI_CREATE/aefiCaseDetails',
      'AEFI_CREATE/childDetails',
      'AEFI_CREATE/aefiCaseDetails',
      'AEFI_CREATE/summary',
      'aefiAcknowledgement',
    ]);
    expect(fake.steps(), [
      'aefiOverview → AEFI_CREATE/aefiLocation (forward)',
      'AEFI_CREATE/aefiLocation → AEFI_CREATE/childDetails (forward)',
      'AEFI_CREATE/childDetails → AEFI_CREATE/aefiCaseDetails (forward)',
      'AEFI_CREATE/aefiCaseDetails → AEFI_CREATE/childDetails (back)',
      'AEFI_CREATE/childDetails → AEFI_CREATE/aefiCaseDetails (forward)',
      'AEFI_CREATE/aefiCaseDetails → AEFI_CREATE/summary (forward)',
      'AEFI_CREATE/summary → aefiAcknowledgement (forward)',
      'aefiAcknowledgement → HOME (back)',
    ]);
    expect(fake.events.every((e) => e.properties['module'] == 'AEFI'), isTrue);
    expect(fake.events.every((e) => e.properties['seconds_on_screen'] is num),
        isTrue);
  });

  testWidgets('time on screen stops while the app is in the background',
      (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake);

    tracker.moduleOpened('AEFI', policy: _policy());
    tracker.screenShown('aefiOverview', forward: true);
    await tester.pump();
    tracker.didChangeAppLifecycleState(AppLifecycleState.paused);
    // Real time passes while paused; it must not count.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
    tracker.screenShown('AEFI_CREATE/aefiLocation', forward: true);
    await tester.pump();

    final seconds = fake.events.single.properties['seconds_on_screen'] as num;
    expect(seconds, lessThan(0.3));
  });

  testWidgets(
      'other modules are not sent; a module has no per-screen filter',
      (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake);

    // No `analytics` block: the module is not tracked.
    tracker.moduleOpened('REGISTRATION');
    tracker.screenShown('searchBeneficiary', forward: true);
    await tester.pump();
    tracker.homeShown(_home);
    await tester.pump();
    expect(fake.screens, isEmpty);
    expect(fake.events, isEmpty);

    // A `screens` filter in a module block is ignored: the whole module is
    // tracked.
    tracker.moduleOpened('AEFI',
        policy: TrackingPolicy.forModule('AEFI', {
          'enabled': true,
          'track': ['SCREENS', 'NAVIGATION'],
          'screens': {
            'include': ['*'],
            'exclude': ['AEFI_CREATE/child*'],
          },
        }));
    tracker.screenShown('AEFI_CREATE/aefiLocation', forward: true);
    await tester.pump();
    tracker.screenShown('AEFI_CREATE/childDetails', forward: true);
    await tester.pump();

    expect(fake.screens,
        ['AEFI_CREATE/aefiLocation', 'AEFI_CREATE/childDetails']);
    expect(fake.steps(),
        ['AEFI_CREATE/aefiLocation → AEFI_CREATE/childDetails (forward)']);
  });

  testWidgets('APP rules keep their screen filter', (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(
      service: fake,
      appPolicy: TrackingPolicy.fromJson({
        'enabled': true,
        'modules': [ScreenTracker.appModule],
        'track': ['SCREENS', 'NAVIGATION'],
        'screens': {
          'include': ['*'],
          'exclude': ['Profile*'],
        },
      }),
    );

    tracker.homeShown(_home);
    await tester.pump();
    tracker.screenShown('ProfileRoute', forward: true);
    await tester.pump();
    tracker.actionTapped('editProfile', widgetType: 'button');

    expect(fake.screens, [_home]);
    // The step is still sent: its `from` screen is not excluded.
    expect(fake.steps(), ['$_home → ProfileRoute (forward)']);
    // No tap on an excluded screen.
    expect(fake.events.where((e) => e.name == 'action'), isEmpty);
  });

  testWidgets('nothing is sent with the default (off) policies',
      (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake);

    tracker.screenShown('LoginRoute', forward: true);
    await tester.pump();
    tracker.homeShown(_home);
    await tester.pump();
    tracker.moduleOpened('AEFI');
    tracker.screenShown('aefiOverview', forward: true, isFlowScreen: true);
    await tester.pump();
    tracker.screenShown('AEFI_CREATE/aefiLocation', forward: true);
    await tester.pump();

    expect(fake.screens, isEmpty);
    expect(fake.events, isEmpty);
  });

  testWidgets('screens outside a module are sent as APP, home ends the module',
      (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake, appPolicy: _appPolicy);

    for (final key in ['SelectLanguageRoute', 'LoginRoute']) {
      tracker.screenShown(key, forward: true);
      await tester.pump();
    }
    tracker.homeShown(_home);
    await tester.pump();
    // A popup on Home closes: Home comes back on top, but is not a new view.
    tracker.homeShown(_home);
    await tester.pump();

    tracker.moduleOpened('HOUSEHOLDSTRATEGY',
        policy: _policy(module: 'HOUSEHOLDSTRATEGY'));
    tracker.screenShown('searchBeneficiary', forward: true, isFlowScreen: true);
    await tester.pump();
    // A static screen opened inside the module belongs to the module.
    tracker.screenShown('DigitScannerRoute', forward: true);
    await tester.pump();
    tracker.homeShown(_home);
    await tester.pump();
    tracker.screenShown('ProfileRoute', forward: true);
    await tester.pump();

    expect(fake.screens, [
      'SelectLanguageRoute',
      'LoginRoute',
      _home,
      'searchBeneficiary',
      'DigitScannerRoute',
      _home,
      'ProfileRoute',
    ]);
    expect([
      for (final p in fake.screenProperties) p['module']
    ], [
      'APP',
      'APP',
      'APP',
      'HOUSEHOLDSTRATEGY',
      'HOUSEHOLDSTRATEGY',
      'APP',
      'APP',
    ]);
    // APP tracks screens only; the module's steps are sent.
    expect(fake.steps(), [
      'searchBeneficiary → DigitScannerRoute (forward)',
      'DigitScannerRoute → HOME (back)',
    ]);
  });

  testWidgets('a flow screen with no module open is not sent', (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake, appPolicy: _appPolicy);

    tracker.screenShown('searchBeneficiary', forward: true, isFlowScreen: true);
    await tester.pump();
    tracker.screenShown('ProfileRoute', forward: true);
    await tester.pump();

    expect(fake.screens, ['ProfileRoute']);
    expect(fake.events, isEmpty);
  });

  testWidgets('screenContext copies only the listed plain params',
      (tester) async {
    final fake = _FakeTelemetry();
    final tracker = ScreenTracker(service: fake);

    tracker.moduleOpened('HOUSEHOLDSTRATEGY',
        policy: _policy(
          module: 'HOUSEHOLDSTRATEGY',
          screenContext: ['purpose', 'members', 'module'],
        ));
    tracker.screenShown(
      'HOUSEHOLD/householdLocation',
      forward: true,
      isFlowScreen: true,
      params: {
        'purpose': 'register_household',
        'members': ['a', 'b'], // not a plain value: dropped
        'module': 'OTHER', // cannot replace the module
        'isEdit': 'false', // not listed: dropped
      },
    );
    await tester.pump();

    expect(fake.screenProperties.single, {
      'purpose': 'register_household',
      'module': 'HOUSEHOLDSTRATEGY',
      'screen': 'HOUSEHOLD/householdLocation',
    });
  });

  group('entering a module', () {
    final appWithSteps = TrackingPolicy.forModule(ScreenTracker.appModule, {
      'enabled': true,
      'track': ['SCREENS', 'NAVIGATION', 'TIME_ON_SCREEN'],
    });

    testWidgets('the step from an APP screen into the module is sent as APP',
        (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake, appPolicy: appWithSteps);

      tracker.homeShown(_home);
      await tester.pump();
      tracker.screenShown('CurrentBoundaryRoute', forward: true);
      await tester.pump();
      tracker.moduleOpened('HOUSEHOLDSTRATEGY',
          policy: _policy(module: 'HOUSEHOLDSTRATEGY'));
      tracker.screenShown('searchBeneficiary',
          forward: true, isFlowScreen: true);
      await tester.pump();

      expect(fake.steps(), [
        '$_home → CurrentBoundaryRoute (forward)',
        'CurrentBoundaryRoute → searchBeneficiary (forward)',
      ]);
      final entry = fake.events.last.properties;
      expect(entry['module'], 'APP');
      expect(entry['seconds_on_screen'], isA<double>());
      // The first screen itself belongs to the module.
      expect(fake.screenProperties.last['module'], 'HOUSEHOLDSTRATEGY');
    });

    testWidgets('not sent when the APP rules have no navigation',
        (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake, appPolicy: _appPolicy);

      tracker.homeShown(_home);
      await tester.pump();
      tracker.moduleOpened('HOUSEHOLDSTRATEGY',
          policy: _policy(module: 'HOUSEHOLDSTRATEGY'));
      tracker.screenShown('searchBeneficiary',
          forward: true, isFlowScreen: true);
      await tester.pump();

      expect(fake.events, isEmpty);
      expect(fake.screens, [_home, 'searchBeneficiary']);
    });

    testWidgets('no entry step when switching from another module',
        (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake, appPolicy: appWithSteps);

      tracker.moduleOpened('AEFI', policy: _policy());
      tracker.screenShown('aefiOverview', forward: true, isFlowScreen: true);
      await tester.pump();
      tracker.moduleOpened('HOUSEHOLDSTRATEGY',
          policy: _policy(module: 'HOUSEHOLDSTRATEGY'));
      tracker.screenShown('searchBeneficiary',
          forward: true, isFlowScreen: true);
      await tester.pump();

      expect(fake.events, isEmpty);
    });

    testWidgets('no step when home is back before any module screen',
        (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake, appPolicy: appWithSteps);

      tracker.homeShown(_home);
      await tester.pump();
      tracker.moduleOpened('HOUSEHOLDSTRATEGY',
          policy: _policy(module: 'HOUSEHOLDSTRATEGY'));
      tracker.homeShown(_home);
      await tester.pump();
      tracker.screenShown('ProfileRoute', forward: true);
      await tester.pump();

      expect(fake.steps(), ['$_home → ProfileRoute (forward)']);
    });
  });

  group('taps', () {
    const all = [
      'SCREENS',
      'NAVIGATION',
      'BACK_NAVIGATION',
      'TIME_ON_SCREEN',
    ];

    Future<(_FakeTelemetry, ScreenTracker)> onScreen(
      WidgetTester tester, {
      List<String> track = all,
      bool enabled = true,
    }) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake);
      tracker.moduleOpened('HOUSEHOLDSTRATEGY',
          policy: _policy(
            module: 'HOUSEHOLDSTRATEGY',
            enabled: enabled,
            track: track,
            screenContext: ['purpose'],
          ));
      tracker.screenShown(
        'householdOverview',
        forward: true,
        isFlowScreen: true,
        params: {'purpose': 'register_household', 'isEdit': 'false'},
      );
      await tester.pump();
      return (fake, tracker);
    }

    List<_Event> actions(_FakeTelemetry fake) =>
        fake.events.where((e) => e.name == 'action').toList();

    testWidgets('a tap is sent with the screen, its screenContext and details',
        (tester) async {
      final (fake, tracker) = await onScreen(tester);

      tracker.actionTapped(
        'download_beneficiary_id',
        widgetType: 'button',
        actionTypes: ['CLOSE_POPUP', 'NAVIGATE_TO_BENEFICIARY_ID_DOWN_SYNC'],
        properties: {
          'popup': 'low_ids',
          'items': ['a'], // not a plain value: dropped
          'screen': 'OTHER', // cannot replace the screen
        },
      );

      expect(actions(fake).single.properties, {
        'popup': 'low_ids',
        'purpose': 'register_household',
        'module': 'HOUSEHOLDSTRATEGY',
        'screen': 'householdOverview',
        'widget': 'download_beneficiary_id',
        'widget_type': 'button',
        'action_types': 'CLOSE_POPUP,NAVIGATE_TO_BENEFICIARY_ID_DOWN_SYNC',
      });
    });

    testWidgets('a tap needs nothing in the module track list',
        (tester) async {
      final (fake, tracker) = await onScreen(tester, track: []);
      tracker.actionTapped('registerBeneficiary', widgetType: 'button');
      expect(actions(fake).single.properties['widget'], 'registerBeneficiary');
    });

    testWidgets('no tap is sent when the module is not enabled',
        (tester) async {
      final (fake, tracker) = await onScreen(tester, enabled: false);
      tracker.actionTapped('registerBeneficiary', widgetType: 'button');
      expect(actions(fake), isEmpty);
    });

    testWidgets('no tap is sent in a module without an analytics block',
        (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake, appPolicy: _appPolicy);
      tracker.moduleOpened('REGISTRATION');
      tracker.screenShown('searchBeneficiary',
          forward: true, isFlowScreen: true);
      await tester.pump();
      tracker.actionTapped('registerBeneficiary', widgetType: 'button');
      expect(actions(fake), isEmpty);
    });

    testWidgets('no tap before any screen; APP taps follow the APP rules',
        (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake, appPolicy: _appPolicy);

      tracker.actionTapped('registerBeneficiary', widgetType: 'button');
      expect(actions(fake), isEmpty);

      tracker.homeShown(_home);
      await tester.pump();
      tracker.actionTapped('syncButton', widgetType: 'button');
      expect(actions(fake).single.properties['module'], 'APP');
      expect(actions(fake).single.properties['screen'], _home);
    });

    testWidgets('no APP tap when the APP rules are off', (tester) async {
      final fake = _FakeTelemetry();
      final tracker = ScreenTracker(service: fake);
      tracker.homeShown(_home);
      await tester.pump();
      tracker.actionTapped('syncButton', widgetType: 'button');
      expect(actions(fake), isEmpty);
    });

    testWidgets('a tap after opening a new module uses that module',
        (tester) async {
      final (fake, tracker) = await onScreen(tester);
      tracker.moduleOpened('AEFI', policy: _policy(track: ['SCREENS']));
      // No AEFI screen is on top yet: nothing to attach the tap to.
      tracker.actionTapped('saveButton', widgetType: 'button');
      tracker.screenShown('aefiOverview', forward: true, isFlowScreen: true);
      await tester.pump();
      tracker.actionTapped('saveButton', widgetType: 'button');

      expect(actions(fake).single.properties['module'], 'AEFI');
      expect(actions(fake).single.properties['screen'], 'aefiOverview');
      expect(actions(fake).single.properties.containsKey('purpose'), isFalse);
    });
  });

  test('wildcard patterns', () {
    expect(TrackingPolicy.matches('*', 'anything'), isTrue);
    expect(TrackingPolicy.matches('AEFI_CREATE/*', 'AEFI_CREATE/childDetails'),
        isTrue);
    expect(TrackingPolicy.matches('*/childDetails', 'AEFI_CREATE/childDetails'),
        isTrue);
    expect(TrackingPolicy.matches('aefi*', 'AEFI_CREATE'), isFalse);
    expect(TrackingPolicy.off.tracksModule('AEFI'), isFalse);
  });

  test('module policy from a flow config analytics block', () {
    final policy = TrackingPolicy.forModule('HOUSEHOLDSTRATEGY', {
      'enabled': true,
      // Lower case, `actions` and unknown values are ignored.
      'track': ['SCREENS', 'navigation', 'actions', 'unknownCapability'],
      'screens': {
        'include': ['nothing'],
        'exclude': ['*'],
      },
      'screenContext': ['purpose'],
    });
    expect(policy.tracksModule('HOUSEHOLDSTRATEGY'), isTrue);
    expect(policy.tracksModule('AEFI'), isFalse);
    expect(policy.capabilities, {TrackCapability.screens});
    // The `screens` filter is ignored for a module.
    expect(
        policy.tracksScreen(module: 'HOUSEHOLDSTRATEGY', screen: 'anyScreen'),
        isTrue);
    expect(policy.screenContext, ['purpose']);
    expect(
        TrackingPolicy.forModule('AEFI', null).tracksModule('AEFI'), isFalse);
    expect(
        TrackingPolicy.forModule('AEFI', {'enabled': false})
            .tracksModule('AEFI'),
        isFalse);
  });
}
