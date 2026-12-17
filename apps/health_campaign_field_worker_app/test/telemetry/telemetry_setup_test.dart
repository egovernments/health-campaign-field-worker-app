import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_flow_builder/telemetry/flow_builder_events.dart';
import 'package:digit_telemetry_service/digit_telemetry_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_campaign_field_worker_app/data/local_store/no_sql/schema/app_configuration.dart';
import 'package:health_campaign_field_worker_app/telemetry/telemetry_setup.dart';

/// Records what TelemetrySetup asks of telemetry, and what reaches the tool.
///
/// Switching (start, stop, track) is recorded as called; screens and taps go
/// through a real [DigitTelemetry], so the module rules are really applied.
class _FakeTelemetry implements DigitTelemetry {
  _FakeTelemetry() {
    _real = DigitTelemetry.initialize(_SinkProvider(this));
  }

  late final DigitTelemetry _real;
  final calls = <String>[];
  final screens = <String>[];
  final registered = <String, Object>{};
  bool _enabled = false;

  /// Lets screens and taps through the real instance.
  Future<void> openTheTap() => _real.start();

  @override
  bool get isEnabled => _enabled;
  @override
  Future<void> start() async {
    calls.add('start');
    _enabled = true;
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    _enabled = false;
  }

  /// Every app-level event with its properties.
  final tracked = <(String, TelemetryProperties?)>[];

  /// Events and `connectivity` updates in the order they happened, e.g.
  /// `connectivity=offline`, `event:offline`.
  final log = <String>[];

  @override
  Future<void> track(String event, {TelemetryProperties? properties}) async {
    calls.add('track:$event:${properties?['seconds']}');
    tracked.add((event, properties));
    log.add('event:$event');
  }
  @override
  Future<void> identify(String userId,
      {TelemetryProperties? properties}) async {}
  @override
  Future<void> reset() async {}
  @override
  Future<void> setSuperProperties(TelemetryProperties properties) async {
    final value = properties[TelemetryEvents.connectivity];
    if (value != null) log.add('connectivity=$value');
  }
  @override
  TrackingPolicy get appPolicy => _real.appPolicy;
  @override
  set appPolicy(TrackingPolicy policy) => _real.appPolicy = policy;
  @override
  void moduleOpened(String module, Object? moduleData) =>
      _real.moduleOpened(module, moduleData);
  @override
  NavigatorObserver routeObserver(TelemetryRouteResolver resolve) =>
      _real.routeObserver(resolve);
  @override
  void actionTapped(String widget,
          {required String widgetType,
          List<String> actionTypes = const [],
          Map<String, Object?> properties = const {}}) =>
      _real.actionTapped(widget,
          widgetType: widgetType,
          actionTypes: actionTypes,
          properties: properties);
}

/// What reaches the tool from the real instance.
class _SinkProvider implements TelemetryProvider {
  _SinkProvider(this._fake);
  final _FakeTelemetry _fake;

  @override
  String get name => 'sink';
  @override
  bool get isConfigured => true;
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> identify(String userId, TelemetryProperties? properties) async {}
  @override
  Future<void> reset() async {}
  @override
  Future<void> screen(String name, TelemetryProperties? properties) async =>
      _fake.screens.add(name);
  @override
  Future<void> capture(String event, TelemetryProperties? properties) async =>
      _fake.calls.add('track:$event:${properties?['seconds']}');
  @override
  Future<void> register(TelemetryProperties properties) async =>
      _fake.registered.addAll(properties);
}

AppConfiguration _config({bool? enableTelemetry}) =>
    AppConfiguration()..enableTelemetry = enableTelemetry;

Route<void> _flowPage(String name) => PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => const SizedBox(),
      settings: RouteSettings(name: name),
    );

TelemetryRoute? _resolve(Route<dynamic> route) =>
    TelemetryRoute.screen(route.settings.name!, isFlowScreen: true);

void main() {
  late _FakeTelemetry fake;
  late TelemetrySetup telemetrySetup;

  setUp(() async {
    fake = _FakeTelemetry();
    await fake.openTheTap();
    telemetrySetup = TelemetrySetup(
      fake,
      startupTime: const Duration(milliseconds: 2600),
    );
  });

  tearDown(DigitTelemetry.resetForTesting);

  test('switch on starts telemetry and sends app_started once', () async {
    await telemetrySetup.onConfigLoaded(_config(enableTelemetry: true));
    await telemetrySetup.onConfigLoaded(_config(enableTelemetry: true));

    expect(fake.calls, ['start', 'track:app_started:3', 'start']);
  });

  test('switch off or missing stops telemetry', () async {
    await telemetrySetup.onConfigLoaded(_config(enableTelemetry: false));
    await telemetrySetup.onConfigLoaded(AppConfiguration());

    expect(fake.calls, ['stop', 'stop']);
  });

  test('old FIREBASE_CONFIG.enableAnalytics alone does not start telemetry',
      () async {
    await telemetrySetup.onConfigLoaded(AppConfiguration()
      ..firebaseConfig = (FirebaseConfig()..enableAnalytics = true));

    expect(fake.calls, ['stop']);
  });

  test('device_id common property reaches the tool', () async {
    await DigitTelemetry.instance.setSuperProperties({
      'tenant_id': 'qa',
      'device_id': 'a1b2c3d4e5f60718',
    });

    expect(fake.registered['device_id'], 'a1b2c3d4e5f60718');
  });

  test('sets the APP screen rules on the tracker', () {
    expect(fake.appPolicy.tracksModule(TelemetryEvents.appModule), isTrue);
    // Steps between APP screens and the time on each are sent too.
    for (final capability in [
      TrackCapability.navigation,
      TrackCapability.backNavigation,
      TrackCapability.timeOnScreen,
    ]) {
      expect(
        fake.appPolicy.allows(capability,
            module: TelemetryEvents.appModule, screen: 'HomeRoute'),
        isTrue,
        reason: '$capability',
      );
    }
  });

  testWidgets('a module is tracked only when its config has analytics',
      (tester) async {
    final observer = DigitTelemetry.instance.routeObserver(_resolve);

    DigitTelemetry.instance
        .moduleOpened('REGISTRATION', {'initialPage': 'search'});
    observer.didPush(_flowPage('searchBeneficiary'), null);
    await tester.pump();
    expect(fake.screens, isEmpty);

    DigitTelemetry.instance.moduleOpened('HOUSEHOLDSTRATEGY', {
      'initialPage': 'searchBeneficiary',
      'analytics': {
        'enabled': true,
        'track': ['SCREENS'],
      },
    });
    observer.didPush(_flowPage('searchBeneficiary'), null);
    await tester.pump();
    expect(fake.screens, ['searchBeneficiary']);
  });

  testWidgets('tracked flow-builder taps are sent as action', (tester) async {
    final observer = DigitTelemetry.instance.routeObserver(_resolve);
    // Taps need no `track` value; the module only has to be enabled.
    DigitTelemetry.instance.moduleOpened('HOUSEHOLDSTRATEGY', {
      'analytics': {
        'enabled': true,
        'track': ['SCREENS'],
      },
    });
    observer.didPush(_flowPage('searchBeneficiary'), null);
    await tester.pump();

    FlowBuilderEvents.widgetTapped(format: 'button', config: {
      'fieldName': 'registerBeneficiary',
      'analytics': {'track': true},
      'onAction': [
        {'actionType': 'NAVIGATION'},
      ],
    });
    FlowBuilderEvents.widgetTapped(
        format: 'button', config: {'fieldName': 'untracked'});

    expect(fake.calls, ['track:action:null']);
  });

  testWidgets('Dart button taps on APP screens are sent under the APP rules',
      (tester) async {
    // No module is open: the village list before a registration module.
    final observer = DigitTelemetry.instance.routeObserver(
        (route) => TelemetryRoute.screen(route.settings.name!));
    observer.didPush(_flowPage('CurrentBoundaryRoute'), null);
    await tester.pump();

    DigitTelemetry.instance
        .actionTapped('select_boundary', widgetType: 'card');
    expect(fake.calls, ['track:action:null']);

    // APP rules switched off: no tap is sent.
    fake.appPolicy = TrackingPolicy.forModule(TelemetryEvents.appModule, {
      'enabled': false,
      'track': ['SCREENS'],
    });
    DigitTelemetry.instance
        .actionTapped('choose_another_boundary', widgetType: 'button');
    expect(fake.calls, ['track:action:null']);
  });

  group('offline / online', () {
    late StreamController<List<ConnectivityResult>> network;
    late DateTime clock;

    const none = [ConnectivityResult.none];
    const wifi = [ConnectivityResult.wifi];
    const mobile = [ConnectivityResult.mobile];

    TelemetrySetup wire() => TelemetrySetup(
          fake,
          startupTime: Duration.zero,
          connectivityChanges: network.stream,
          now: () => clock,
        );

    setUp(() async {
      network = StreamController<List<ConnectivityResult>>();
      clock = DateTime(2026, 12, 10, 10);
      await fake.start();
    });

    tearDown(() => network.close());

    /// Moves the clock on by [after], then reports [r].
    Future<void> report(List<ConnectivityResult> r,
        {Duration after = Duration.zero}) async {
      clock = clock.add(after);
      network.add(r);
      await pumpEventQueue();
    }

    test('a drop sends offline at once, return sends online with type and time',
        () async {
      wire();
      await report(wifi);
      await report(none, after: const Duration(seconds: 5));
      expect(fake.tracked.map((e) => e.$1), ['offline']);

      await report(mobile, after: const Duration(seconds: 35));
      expect(fake.tracked.map((e) => e.$1), ['offline', 'online']);
      expect(fake.tracked.last.$2, {
        TelemetryEvents.networkType: TelemetryEvents.mobile,
        TelemetryEvents.offlineSeconds: 35,
      });
    });

    test('a short drop is sent too, with its seconds', () async {
      wire();
      await report(none);
      await report(wifi, after: const Duration(seconds: 2));
      expect(fake.tracked.map((e) => e.$1), ['offline', 'online']);
      expect(fake.tracked.last.$2, {
        TelemetryEvents.networkType: TelemetryEvents.wifi,
        TelemetryEvents.offlineSeconds: 2,
      });
    });

    test('online with no drop, and repeated reports, send nothing extra',
        () async {
      wire();
      await report(wifi);
      await report([ConnectivityResult.wifi, ConnectivityResult.mobile]);
      await report(none);
      await report(none, after: const Duration(seconds: 3));
      await report(wifi, after: const Duration(seconds: 3));
      await report(mobile);
      expect(fake.tracked.map((e) => e.$1), ['offline', 'online']);
      expect(fake.tracked.last.$2?[TelemetryEvents.offlineSeconds], 6);
    });

    test('nothing is sent while telemetry is off', () async {
      await fake.stop();
      wire();
      await report(none);
      await report(wifi, after: const Duration(seconds: 5));
      expect(fake.tracked, isEmpty);
    });

    test('without connectivity in the APP rules nothing is sent', () async {
      wire();
      fake.appPolicy = TrackingPolicy.forModule(TelemetryEvents.appModule, {
        'enabled': true,
        'track': ['SCREENS'],
      });
      await report(none);
      await report(wifi, after: const Duration(seconds: 5));
      expect(fake.tracked, isEmpty);
    });
  });

  group('connectivity on every event', () {
    late StreamController<List<ConnectivityResult>> network;

    setUp(() {
      network = StreamController<List<ConnectivityResult>>();
    });

    tearDown(() => network.close());

    TelemetrySetup wire(List<ConnectivityResult>? initial) => TelemetrySetup(
          fake,
          startupTime: Duration.zero,
          initialConnectivity: initial,
          connectivityChanges: network.stream,
        );

    test('online at start sets it to online', () async {
      wire([ConnectivityResult.mobile]);
      await pumpEventQueue();
      expect(fake.log, ['connectivity=online']);
    });

    test('offline at start sets it to offline, with no event', () async {
      await fake.start();
      wire([ConnectivityResult.none]);
      await pumpEventQueue();
      expect(fake.log, ['connectivity=offline']);
    });

    test('a drop and a return update it before their events', () async {
      await fake.start();
      wire([ConnectivityResult.wifi]);
      network.add([ConnectivityResult.none]);
      await pumpEventQueue();
      network.add([ConnectivityResult.wifi]);
      await pumpEventQueue();
      expect(fake.log, [
        'connectivity=online',
        'connectivity=offline',
        'event:offline',
        'connectivity=online',
        'event:online',
      ]);
    });

    test('it is set while telemetry is off, but no events are sent',
        () async {
      wire(null);
      network.add([ConnectivityResult.none]);
      await pumpEventQueue();
      expect(fake.log, ['connectivity=offline']);
    });

    test('repeated reports of the same state do not set it again', () async {
      wire([ConnectivityResult.wifi]);
      network
        ..add([ConnectivityResult.wifi])
        ..add([ConnectivityResult.mobile])
        ..add([ConnectivityResult.wifi, ConnectivityResult.mobile]);
      await pumpEventQueue();
      expect(fake.log, ['connectivity=online']);
    });

    test('without connectivity in the APP rules it is never set', () async {
      await fake.start();
      wire(null);
      fake.appPolicy = TrackingPolicy.forModule(TelemetryEvents.appModule, {
        'enabled': true,
        'track': ['SCREENS'],
      });
      network.add([ConnectivityResult.none]);
      await pumpEventQueue();
      network.add([ConnectivityResult.wifi]);
      await pumpEventQueue();
      expect(fake.log, isEmpty);
    });
  });

  test('APP rules have connectivity', () {
    expect(fake.appPolicy.capabilities, contains(TrackCapability.connectivity));
  });

  test('bad module data never throws', () {
    expect(() => DigitTelemetry.instance.moduleOpened('X', 'not a map'),
        returnsNormally);
    expect(
        () => DigitTelemetry.instance.moduleOpened('X', null), returnsNormally);
  });

  group('campaign properties', () {
    test('sends the campaign number and type', () {
      final project = ProjectModel(
        id: 'p1',
        name: 'Campaign',
        referenceID: 'CMP-2026-12-01-000123',
        projectType: 'polio',
      );
      expect(TelemetrySetup.campaignProperties(project), {
        TelemetryEvents.campaignNumber: 'CMP-2026-12-01-000123',
        TelemetryEvents.campaignType: 'polio',
      });
    });

    test('takes the type from additionalDetails when projectType is empty',
        () {
      final project = ProjectModel(
        id: 'p1',
        name: 'Campaign',
        referenceID: 'CMP-1',
        projectType: ' ',
        additionalDetails: ProjectAdditionalDetails(
          projectType: ProjectTypeModel(code: 'MR-DN'),
        ),
      );
      expect(TelemetrySetup.campaignProperties(project), {
        TelemetryEvents.campaignNumber: 'CMP-1',
        TelemetryEvents.campaignType: 'MR-DN',
      });
    });

    test('leaves out empty values', () {
      final project = ProjectModel(id: 'p1', name: 'Campaign', referenceID: '');
      expect(TelemetrySetup.campaignProperties(project), isEmpty);
    });
  });
}
