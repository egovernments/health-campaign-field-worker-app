import 'package:digit_forms_engine/forms_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => FormsEngineEvents.onTap = null);

  FormTap? tapOf(
    Map<String, dynamic>? analytics, {
    String? defaultName = 'householdLocation',
    String button = FormsEngineEvents.next,
    Map<String, Object?> details = const {},
  }) =>
      FormsEngineEvents.getFormTap(
        analytics: analytics,
        defaultName: defaultName,
        format: FormsEngineEvents.pageFormat,
        button: button,
        details: details,
      );

  group('getFormTap', () {
    test('only an analytics block with track == true is reported', () {
      expect(tapOf(null), isNull);
      expect(tapOf({'track': false}), isNull);
      expect(tapOf({'track': 'true'}), isNull); // must be a real true
      expect(tapOf({'track': true})?.widget, 'householdLocation');
    });

    test('buttons limits which buttons are reported', () {
      final analytics = {
        'track': true,
        'buttons': [FormsEngineEvents.next, FormsEngineEvents.alertPrimary],
      };
      expect(tapOf(analytics, button: FormsEngineEvents.next), isNotNull);
      expect(
          tapOf(analytics, button: FormsEngineEvents.alertPrimary), isNotNull);
      expect(tapOf(analytics, button: FormsEngineEvents.secondary), isNull);
    });

    // `analytics.id` is no longer read (2026-12-17).
    // test('the name is analytics.id, else the default name', () {
    //   expect(tapOf({'track': true, 'id': ' save_location '})?.widget,
    //       'save_location');
    //   expect(tapOf({'track': true, 'id': ''})?.widget, 'householdLocation');
    //   expect(tapOf({'track': true}, defaultName: null), isNull);
    // });

    test('the name is the default name; analytics.id is ignored', () {
      expect(tapOf({'track': true, 'id': 'save_location'})?.widget,
          'householdLocation');
      expect(tapOf({'track': true})?.widget, 'householdLocation');
      expect(tapOf({'track': true}, defaultName: null), isNull);
      expect(tapOf({'track': true, 'id': 'save_location'}, defaultName: null),
          isNull);
    });

    test('properties: fixed ones, then details, and button always wins', () {
      final tap = tapOf(
        {
          'track': true,
          'properties': {'flow': 'registration', 'button': 'ignored'},
        },
        button: FormsEngineEvents.tab,
        details: {'tab_index': 2},
      );
      expect(tap?.button, FormsEngineEvents.tab);
      expect(tap?.format, FormsEngineEvents.pageFormat);
      expect(tap?.properties, {
        'flow': 'registration',
        'tab_index': 2,
        'button': FormsEngineEvents.tab,
      });
    });
  });

  group('pageButtonTapped / fieldButtonTapped', () {
    test('does nothing without a listener', () {
      FormsEngineEvents.pageButtonTapped(
        analytics: {'track': true},
        page: 'householdLocation',
        button: FormsEngineEvents.next,
      );
    });

    test('reports tracked taps to the listener', () {
      final taps = <FormTap>[];
      FormsEngineEvents.onTap = taps.add;

      FormsEngineEvents.pageButtonTapped(
        analytics: {'track': true},
        page: 'householdLocation',
        button: FormsEngineEvents.submit,
      );
      FormsEngineEvents.fieldButtonTapped(
        analytics: {'track': true},
        field: 'latLng',
        page: 'householdLocation',
        button: FormsEngineEvents.gpsSave,
      );
      FormsEngineEvents.fieldButtonTapped(
        analytics: null,
        field: 'untracked',
        button: FormsEngineEvents.scan,
      );

      expect(taps, hasLength(2));
      expect(taps[0].widget, 'householdLocation');
      expect(taps[0].format, FormsEngineEvents.pageFormat);
      expect(taps[0].button, FormsEngineEvents.submit);
      expect(taps[1].widget, 'householdLocation.latLng');
      expect(taps[1].format, FormsEngineEvents.fieldFormat);
      expect(taps[1].button, FormsEngineEvents.gpsSave);
    });

    test('a field without a page is named by the field alone', () {
      final taps = <FormTap>[];
      FormsEngineEvents.onTap = taps.add;

      FormsEngineEvents.fieldButtonTapped(
        analytics: {'track': true},
        field: 'voucher',
        button: FormsEngineEvents.scan,
      );

      expect(taps.single.widget, 'voucher');
    });

    test('a failing listener does not break the tap', () {
      FormsEngineEvents.onTap = (_) => throw StateError('boom');
      expect(
        () => FormsEngineEvents.pageButtonTapped(
          analytics: {'track': true},
          page: 'householdLocation',
          button: FormsEngineEvents.next,
        ),
        returnsNormally,
      );
    });
  });
}
