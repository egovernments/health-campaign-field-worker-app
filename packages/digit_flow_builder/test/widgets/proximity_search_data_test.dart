import 'package:digit_flow_builder/widgets/implementations/proximity_search_widget.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildProximitySearchData', () {
    test('keeps the boundary filter next to the radius filter (SMC)', () {
      final data = buildProximitySearchData(
        [
          {"key": "", "value": 5, "operation": "within"},
          {
            "key": "localityBoundaryCode",
            "root": "address",
            "value": "{{singleton.boundary.code}}",
            "operation": "equals"
          },
        ],
        fieldName: 'proximitySearch',
        radius: 5,
        lat: 9.1,
        long: 7.4,
        accuracy: 10,
      );

      expect(data, hasLength(2));
      expect(data[0]['key'], 'proximitySearch');
      expect(data[0]['operation'], 'within');
      expect(data[0]['lat'], 9.1);
      expect(data[1], {
        "key": "localityBoundaryCode",
        "root": "address",
        "value": "{{singleton.boundary.code}}",
        "operation": "equals"
      });
    });

    test('keeps withinOrUnlocated and its root; passes project filter through',
        () {
      final data = buildProximitySearchData(
        [
          {
            "key": "",
            "root": "facility",
            "value": 5,
            "operation": "withinOrUnlocated"
          },
          {
            "key": "projectId",
            "root": "projectFacility",
            "value": "{{singleton.selectedProject.id}}",
            "operation": "equals"
          },
        ],
        fieldName: 'siteProximity',
        radius: 5,
        lat: 1,
        long: 2,
      );

      expect(data[0]['operation'], 'withinOrUnlocated');
      expect(data[0]['root'], 'facility');
      expect(data[1]['key'], 'projectId');
      expect(data[1]['operation'], 'equals');
    });

    test('treats a legacy item without operation as the radius item', () {
      final data = buildProximitySearchData(
        [
          {"key": "", "value": 5}
        ],
        fieldName: 'proximitySearch',
        radius: 3,
        lat: 1,
        long: 2,
      );
      expect(data.single['operation'], 'within');
      expect(data.single['value'], 3);
    });
  });
}
