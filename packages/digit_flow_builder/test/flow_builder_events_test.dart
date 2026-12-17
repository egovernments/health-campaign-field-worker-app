import 'package:digit_flow_builder/telemetry/flow_builder_events.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => FlowBuilderEvents.onWidgetTap = null);

  group('tapFor', () {
    test('only widgets with analytics.track == true are reported', () {
      expect(
          FlowBuilderEvents.getFlowWidgetTap(
              format: 'button', config: {'fieldName': 'register'}),
          isNull);
      expect(
          FlowBuilderEvents.getFlowWidgetTap(format: 'button', config: {
            'fieldName': 'register',
            'analytics': {'track': false},
          }),
          isNull);
      expect(
          FlowBuilderEvents.getFlowWidgetTap(format: 'button', config: {
            'fieldName': 'register',
            'analytics': {'track': 'true'}, // must be a real true
          }),
          isNull);
      expect(
          FlowBuilderEvents.getFlowWidgetTap(format: 'button', config: {
            'fieldName': 'register',
            'analytics': {'track': true},
          })?.widget,
          'register');
    });

    // `analytics.id` is no longer read (2026-12-17).
    // test('the name falls back from id to fieldName, label, heading', () {
    test('the name falls back from fieldName to label, heading; id ignored',
        () {
      String? nameOf(Map<String, dynamic> config) =>
          FlowBuilderEvents.getFlowWidgetTap(
            format: 'button',
            config: {
              ...config,
              'analytics': {
                'track': true,
                if (config.containsKey('id')) 'id': config['id'],
              },
            },
          )?.widget;

      // expect(nameOf({'id': 'download_id', 'fieldName': 'saveFilter'}),
      //     'download_id');
      expect(nameOf({'id': 'download_id', 'fieldName': 'saveFilter'}),
          'saveFilter');
      expect(nameOf({'id': 'download_id'}), isNull);
      expect(nameOf({'fieldName': 'saveFilter', 'label': 'L'}), 'saveFilter');
      expect(nameOf({'label': 'HCM_SAVE', 'heading': 'H'}), 'HCM_SAVE');
      expect(nameOf({'heading': 'HCM_MENU'}), 'HCM_MENU');
      expect(nameOf({'fieldName': '  ', 'label': 'HCM_SAVE'}), 'HCM_SAVE');
      expect(nameOf({}), isNull); // nothing to name it by: not reported
    });

    test('action types include conditional blocks, each once, in order', () {
      final tap = FlowBuilderEvents.getFlowWidgetTap(format: 'button', config: {
        'fieldName': 'openMemberCard',
        'analytics': {'track': true},
        'onAction': [
          {'actionType': 'CLOSE_POPUP'},
          {
            'condition': {'expression': 'x == 1'},
            'actions': [
              {'actionType': 'NAVIGATION'},
            ],
          },
          {
            'condition': {'expression': 'DEFAULT'},
            'actions': [
              {'actionType': 'REVERSE_TRANSFORM'},
              {'actionType': 'NAVIGATION'},
            ],
          },
        ],
      });
      expect(
          tap?.actionTypes, ['CLOSE_POPUP', 'NAVIGATION', 'REVERSE_TRANSFORM']);
    });

    test('explicit actions win over onAction (panel card actions)', () {
      final tap = FlowBuilderEvents.getFlowWidgetTap(
        format: 'panelCard',
        config: {
          'label': 'HCM_VIEW',
          'analytics': {'track': true},
          'onAction': [
            {'actionType': 'SHOW_TOAST'},
          ],
        },
        actions: [
          {'actionType': 'NAVIGATION'},
        ],
      );
      expect(tap?.format, 'panelCard');
      expect(tap?.actionTypes, ['NAVIGATION']);
    });

    test('analytics.properties are passed on', () {
      final tap = FlowBuilderEvents.getFlowWidgetTap(format: 'button', config: {
        'fieldName': 'saveFilter2',
        'analytics': {
          'track': true,
          'properties': {'popup': 'low_ids', 'pool': 0},
        },
      });
      expect(tap?.properties, {'popup': 'low_ids', 'pool': 0});
    });
  });

  group('widgetTapped', () {
    final config = {
      'fieldName': 'registerBeneficiary',
      'analytics': {'track': true},
      'onAction': [
        {'actionType': 'NAVIGATION'},
      ],
    };

    test('does nothing without a listener', () {
      FlowBuilderEvents.widgetTapped(format: 'button', config: config);
    });

    test('reports a tracked tap to the listener', () {
      final taps = <FlowWidgetTap>[];
      FlowBuilderEvents.onWidgetTap = taps.add;

      FlowBuilderEvents.widgetTapped(format: 'button', config: config);
      FlowBuilderEvents.widgetTapped(
          format: 'button', config: {'fieldName': 'untracked'});
      FlowBuilderEvents.widgetTapped(format: 'button', config: null);

      expect(taps, hasLength(1));
      expect(taps.single.widget, 'registerBeneficiary');
      expect(taps.single.format, 'button');
      expect(taps.single.actionTypes, ['NAVIGATION']);
    });

    test('a failing listener does not break the tap', () {
      FlowBuilderEvents.onWidgetTap = (_) => throw StateError('boom');
      expect(
          () =>
              FlowBuilderEvents.widgetTapped(format: 'button', config: config),
          returnsNormally);
    });
  });
}
