import 'package:flutter_test/flutter_test.dart';
import 'package:health_campaign_field_worker_app/utils/device_id_service.dart';

void main() {
  test('returns the ANDROID_ID and reads it only once', () async {
    var reads = 0;
    final service = AndroidDeviceIdService(
      isAndroid: true,
      readAndroidId: () async {
        reads++;
        return 'a1b2c3d4e5f60718';
      },
    );

    expect(await service.getDeviceId(), 'a1b2c3d4e5f60718');
    expect(await service.getDeviceId(), 'a1b2c3d4e5f60718');
    expect(reads, 1);
  });

  test('returns null and does not throw when the read fails', () async {
    final service = AndroidDeviceIdService(
      isAndroid: true,
      readAndroidId: () async => throw Exception('platform error'),
    );

    expect(await service.getDeviceId(), isNull);
  });

  test('returns null for an empty or missing ID', () async {
    expect(
      await AndroidDeviceIdService(
          isAndroid: true, readAndroidId: () async => '').getDeviceId(),
      isNull,
    );
    expect(
      await AndroidDeviceIdService(
          isAndroid: true, readAndroidId: () async => null).getDeviceId(),
      isNull,
    );
  });

  test('returns null off Android without reading', () async {
    var reads = 0;
    final service = AndroidDeviceIdService(
      isAndroid: false,
      readAndroidId: () async {
        reads++;
        return 'a1b2c3d4e5f60718';
      },
    );

    expect(await service.getDeviceId(), isNull);
    expect(reads, 0);
  });
}
