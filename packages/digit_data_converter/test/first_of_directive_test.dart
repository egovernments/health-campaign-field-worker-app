import 'package:digit_data_converter/src/transformer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final mapper = FormEntityMapper(config: const {});
  const lat = '__firstOf:__context:householdLatLng[0]|DeliveryDetails.latLng[0]';
  const acc = '__firstOf:__context:householdLatLng[2]|DeliveryDetails.latLng[2]';
  final form = {
    'DeliveryDetails': {'latLng': '9.05, 7.49, 12.0'}
  };

  group('__firstOf', () {
    test('uses household location when the flow passes it (Polio)', () {
      final ctx = {'householdLatLng': '12.5,7.25,4.0'};
      expect(mapper.getValueFromMapping(lat, form, 'TaskModel', ctx), '12.5');
      expect(mapper.getValueFromMapping(acc, form, 'TaskModel', ctx), '4.0');
    });

    test('falls back to the form location when it is missing (SMC)', () {
      expect(
          mapper.getValueFromMapping(lat, form, 'TaskModel', {}), isNotNull);
      expect(
          mapper
              .getValueFromMapping(lat, form, 'TaskModel', {})
              .toString()
              .trim(),
          '9.05');
    });

    test('treats a blank household value as missing', () {
      final v =
          mapper.getValueFromMapping(lat, form, 'TaskModel', {'householdLatLng': ''});
      expect(v.toString().trim(), '9.05');
    });

    test('returns null when no source has a value', () {
      expect(mapper.getValueFromMapping(lat, {}, 'TaskModel', {}), isNull);
    });
  });
}
