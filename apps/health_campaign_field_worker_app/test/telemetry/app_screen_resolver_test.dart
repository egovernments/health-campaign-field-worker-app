import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_campaign_field_worker_app/telemetry/app_screen_resolver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('resolveTelemetryRoute: pages opened with Navigator.push', () {
    test('a named full page is a screen with that name', () {
      final route = MaterialPageRoute<void>(
        builder: (_) => const SizedBox(),
        settings: const RouteSettings(name: 'FaceVerificationRoute'),
      );
      final resolved = resolveTelemetryRoute(route);
      expect(resolved?.key, 'FaceVerificationRoute');
      expect(resolved?.isHome, isFalse);
      expect(resolved?.isFlowScreen, isFalse);
    });

    test('an unnamed full page is ignored', () {
      final route = MaterialPageRoute<void>(builder: (_) => const SizedBox());
      expect(resolveTelemetryRoute(route), isNull);
    });

    test('a full page with an empty name is ignored', () {
      final route = MaterialPageRoute<void>(
        builder: (_) => const SizedBox(),
        settings: const RouteSettings(name: ''),
      );
      expect(resolveTelemetryRoute(route), isNull);
    });

    test('a named dialog is ignored (popups are not screens)', () {
      final route = RawDialogRoute<void>(
        pageBuilder: (_, __, ___) => const SizedBox(),
        settings: const RouteSettings(name: 'someDialog'),
      );
      expect(resolveTelemetryRoute(route), isNull);
    });
  });
}
