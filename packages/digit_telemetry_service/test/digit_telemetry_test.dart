import 'package:digit_telemetry_service/digit_telemetry_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what reaches the telemetry tool.
class _RecordingProvider implements TelemetryProvider {
  final calls = <String>[];

  @override
  String get name => 'recording';
  @override
  bool get isConfigured => true;
  @override
  Future<void> start() async => calls.add('start');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Future<void> identify(String userId, TelemetryProperties? properties) async =>
      calls.add('identify:$userId');
  @override
  Future<void> reset() async => calls.add('reset');
  @override
  Future<void> screen(String name, TelemetryProperties? properties) async =>
      calls.add('screen:$name');
  @override
  Future<void> capture(String event, TelemetryProperties? properties) async =>
      calls.add('capture:$event');
  @override
  Future<void> register(TelemetryProperties properties) async =>
      calls.add('register');
}

Route<void> _flowPage(String name) => PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => const SizedBox(),
      settings: RouteSettings(name: name),
    );

TelemetryRoute? _resolve(Route<dynamic> route) =>
    TelemetryRoute.screen(route.settings.name!, isFlowScreen: true);

void main() {
  tearDown(DigitTelemetry.resetForTesting);

  group('DigitTelemetry.instance', () {
    test('reading it before initialize() fails in debug builds', () {
      DigitTelemetry.resetForTesting();
      expect(() => DigitTelemetry.instance, throwsA(isA<AssertionError>()));
    });

    test('returns the instance created by initialize()', () {
      final created = DigitTelemetry.initialize(const NoopTelemetryProvider());
      expect(identical(DigitTelemetry.instance, created), isTrue);
    });
  });

  test('setup, user and app events reach the provider', () async {
    final provider = _RecordingProvider();
    final telemetry = DigitTelemetry.initialize(provider);

    await telemetry.setSuperProperties({'tenant_id': 'qa'});
    await telemetry.start();
    expect(telemetry.isEnabled, isTrue);
    await telemetry.identify('user-1', properties: {'roles': 'DISTRIBUTOR'});
    await telemetry.track(TelemetryEvents.appStarted);
    await telemetry.reset();
    await telemetry.stop();

    expect(provider.calls, [
      'start',
      'register',
      'identify:user-1',
      'capture:app_started',
      'reset',
      'register',
      'stop',
    ]);
  });

  testWidgets('a module is tracked only when its config has analytics',
      (tester) async {
    final provider = _RecordingProvider();
    final telemetry = DigitTelemetry.initialize(provider);
    await telemetry.start();
    final observer = telemetry.routeObserver(_resolve);

    telemetry.moduleOpened('REGISTRATION', {'initialPage': 'search'});
    observer.didPush(_flowPage('searchBeneficiary'), null);
    await tester.pump();
    expect(provider.calls.where((c) => c.startsWith('screen:')), isEmpty);

    telemetry.moduleOpened('HOUSEHOLDSTRATEGY', {
      'analytics': {
        'enabled': true,
        'track': ['SCREENS'],
      },
    });
    observer.didPush(_flowPage('householdOverview'), null);
    await tester.pump();
    telemetry.actionTapped('addMemberButton', widgetType: 'button');

    expect(provider.calls.skip(1), [
      'screen:householdOverview',
      'capture:action',
    ]);
  });

  test('bad module data never throws', () {
    final telemetry = DigitTelemetry.initialize(_RecordingProvider());
    expect(() => telemetry.moduleOpened('X', 'not a map'), returnsNormally);
    expect(() => telemetry.moduleOpened('X', null), returnsNormally);
    expect(() => telemetry.moduleOpened('X', {'analytics': 'not a map'}),
        returnsNormally);
  });
}
