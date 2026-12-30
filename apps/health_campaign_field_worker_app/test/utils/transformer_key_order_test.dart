import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:digit_data_converter/src/reverse_transformer_service.dart';
import 'package:digit_data_converter/src/transformer_service.dart';
import 'package:digit_data_converter/utils/utils.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/data_model.init.dart' as data_model_mappers;
import 'package:digit_flow_builder/data/digit_data_converter.dart';
import 'package:flutter_test/flutter_test.dart';

/// MDMS returns the keys of a config sorted by length, then alphabetically,
/// not in the order they were written. Every config must save the same records
/// and prefill the same form in any key order.
void main() {
  final configs = json.decode(
      File('lib/sampleJsonConfigs/mdms_jsons_files/transformer_config.json')
          .readAsStringSync())['configs'] as Map<String, dynamic>;

  setUpAll(() {
    data_model_mappers.initializeMappers();
    DataConverterSingleton()
        .setData(dynamicEntityModelListener: EntityModelJsonMapper());
  });

  /// [node] with the keys of every map rearranged by [order].
  dynamic reorder(dynamic node, List<String> Function(List<String>) order) {
    if (node is List) return [for (final n in node) reorder(n, order)];
    if (node is! Map<String, dynamic>) return node;
    return <String, dynamic>{
      for (final key in order(node.keys.toList()))
        key: reorder(node[key], order),
    };
  }

  List<String> mdmsOrder(List<String> keys) => keys
    ..sort((a, b) =>
        a.length != b.length ? a.length.compareTo(b.length) : a.compareTo(b));
  List<String> reversed(List<String> keys) => keys.reversed.toList();

  // Fields that a plain '1' doesn't fit.
  const typedValues = <String, dynamic>{
    'bloodGroup': 'A+',
    'gender': 'MALE',
    // Not set here: the form sends no value for these.
    'fields': null,
    'additionalFields': null,
    'auditDetails': null,
    'clientAuditDetails': null,
    'audit': null,
    'clientAudit': null,
  };

  /// A form with a value for every field the config reads.
  Map<String, dynamic> formFor(dynamic models) {
    final form = <String, dynamic>{};
    void fill(dynamic node) {
      if (node is Map) node.values.forEach(fill);
      if (node is! String || node.contains(':') || !node.contains('.')) return;
      final path = node.trim().split('.');
      Map<String, dynamic> page = form;
      for (final key in path.take(path.length - 1)) {
        if (page[key] is! Map) page[key] = <String, dynamic>{};
        page = page[key];
      }
      final field = path.last.split('[').first;
      if (page[field] is Map) return;
      page[field] = typedValues.containsKey(field)
          ? typedValues[field]
          : path.last.contains('[')
              ? '1.5,2.5,3.5'
              : '1';
    }

    fill(models);
    // Resource cards are a list with one item per product.
    for (final page in form.values.whereType<Map<String, dynamic>>()) {
      if (page.containsKey('resourceCard')) {
        page['resourceCard'] = [
          for (final id in ['product-1', 'product-2'])
            <String, dynamic>{
              'resourceDelivered': <String, dynamic>{'productId': id},
              'quantityDistributed': '1',
            },
        ];
      }
    }
    return form;
  }

  final context = <String, dynamic>{
    'projectId': 'project-1',
    'tenantId': 'qa',
    'userUUID': 'user-1',
    'loggedInUserUuid': 'user-1',
    'selectedBoundaryCode': 'VILLAGE',
    'selectedBoundaryName': 'Village',
    'selectedBoundaryHierarchyCode': 'DISTRICT.VILLAGE',
    'parentBoundaryCode': 'DISTRICT',
    'hierarchyType': 'ADMIN',
    'householdType': 'FAMILY',
    'beneficiaryType': 'INDIVIDUAL',
    'stockEntryType': 'RETURNED',
    'latitude': 1.5,
    'longitude': 2.5,
    'locationAccuracy': 3.5,
    'householdLatLng': '1.5,2.5,3.5',
    'individuals': [
      {'clientReferenceId': 'individual-1'},
      {'clientReferenceId': 'individual-2'},
    ],
    'futureDoses': [
      {'id': 2},
      {'id': 3},
    ],
  };

  // The mappers print every lookup in debug mode.
  T quietly<T>(T Function() body) => runZoned(body,
      zoneSpecification: ZoneSpecification(print: (_, __, ___, ____) {}));

  List<EntityModel> save(Map<String, dynamic> config) =>
      quietly(() => FormEntityMapper(config: configs).mapFormToEntities(
            formValues: formFor(config['models']),
            modelsConfig: config['models'],
            context: context,
            fallbackFormDataString: config['fallbackModel'],
          ));

  /// The records without what differs on every save: a generated ID becomes
  /// the name of the record it belongs to, and the current time becomes NOW.
  List<String> comparable(List<EntityModel> entities) {
    final owners = <String, String>{};
    final counts = <String, int>{};
    for (final entity in entities) {
      final type = entity.runtimeType.toString();
      final id = entity.toMap()['clientReferenceId'];
      final index = counts.update(type, (n) => n + 1, ifAbsent: () => 0);
      if (id is String) owners[id] = 'ID of $type $index';
    }
    final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f-]{27}$');
    final now = DateTime.now().millisecondsSinceEpoch;

    dynamic clean(dynamic value) {
      if (value is Map) {
        final keys = value.keys.map((k) => '$k').toList()..sort();
        return {for (final key in keys) key: clean(value[key])};
      }
      if (value is List) {
        final items = value.map(clean).toList();
        // Additional fields are looked up by key, so their order is free.
        if (items.every((i) => i is Map && i.containsKey('key'))) {
          items.sort((a, b) => '${a['key']}'.compareTo('${b['key']}'));
        }
        return items;
      }
      if (value is num && (value - now).abs() < 60000) return 'NOW';
      if (value is String) {
        // A complaint keeps its additional details as the text of a map.
        if (value.startsWith('{') && value.endsWith('}')) {
          final parts = value.substring(1, value.length - 1).split(', ');
          return (parts..sort()).join(', ');
        }
        return owners[value] ?? (uuid.hasMatch(value) ? 'NEW ID' : value);
      }
      return value;
    }

    return [
      for (final entity in entities)
        '${entity.runtimeType} ${clean(entity.toMap())}'
    ]..sort();
  }

  test('the sample file has all 39 configs', () {
    expect(configs, hasLength(39));
  });

  for (final name in configs.keys) {
    final config = configs[name] as Map<String, dynamic>;

    group(name, () {
      for (final MapEntry(key: label, value: order)
          in {'MDMS': mdmsOrder, 'reversed': reversed}.entries) {
        test('saves the same records in $label order', () {
          final original = save(config);
          expect(original, isNotEmpty);
          expect(
              comparable(save(reorder(config, order))), comparable(original));
        });
      }

      test('prefills the same form in MDMS order', () {
        final entities = save(config);
        Map<String, dynamic> prefill(Map<String, dynamic> c) =>
            quietly(() => ReverseFormMapper(
                  formConfig: c,
                  modelInstances: entities,
                ).buildFormData());
        expect(prefill(reorder(config, mdmsOrder)), prefill(config));
      });
    });
  }

  test('references hold the ID of the record they point to', () {
    final entities =
        save(reorder(configs['closeHouseholdRegistration'], mdmsOrder));
    T only<T>() => entities.whereType<T>().single;
    final household = only<HouseholdModel>();
    final individual = only<IndividualModel>();
    final beneficiary = only<ProjectBeneficiaryModel>();
    final member = only<HouseholdMemberModel>();
    final task = only<TaskModel>();

    expect(household.address?.relatedClientReferenceId,
        household.clientReferenceId);
    expect(individual.name?.individualClientReferenceId,
        individual.clientReferenceId);
    expect(member.householdClientReferenceId, household.clientReferenceId);
    expect(member.individualClientReferenceId, individual.clientReferenceId);
    expect(
        beneficiary.beneficiaryClientReferenceId, individual.clientReferenceId);
    expect(task.projectBeneficiaryClientReferenceId,
        beneficiary.clientReferenceId);
  });

  test('each save with the same mapper gets new IDs', () {
    final config = reorder(configs['delivery'], mdmsOrder);
    final mapper = FormEntityMapper(config: configs);
    String? saveOnce() => quietly(() => mapper.mapFormToEntities(
          formValues: formFor(config['models']),
          modelsConfig: config['models'],
          context: context,
        )).whereType<TaskModel>().single.clientReferenceId;
    expect(saveOnce(), isNot(saveOnce()));
  });

  test('each item of a list gets its own ID', () {
    final tasks = save(reorder(configs['indirectBulkDelivery'], mdmsOrder))
        .whereType<TaskModel>()
        .toList();
    expect(tasks, hasLength(2));
    expect(tasks[0].clientReferenceId, isNot(tasks[1].clientReferenceId));
    for (final task in tasks) {
      expect(task.address?.relatedClientReferenceId, task.clientReferenceId);
    }
  });

  /// Made-up configs, to test what the 39 configs don't use yet. The mapped
  /// data is checked before it becomes a record, since the real models would
  /// drop made-up fields.
  group('any nesting', () {
    late _RawData raw;
    setUp(() => DataConverterSingleton()
        .setData(dynamicEntityModelListener: raw = _RawData()));
    tearDown(() => DataConverterSingleton()
        .setData(dynamicEntityModelListener: EntityModelJsonMapper()));

    const id = 'clientReferenceId';
    const uuid = '__generate:uuid';
    String ref(String name) => '__ref:$name.$id';

    /// The records of [models], by model name.
    Map<String, List<Map<String, dynamic>>> mapOnce(
        Map<String, dynamic> models) {
      raw.saved.clear();
      quietly(() => FormEntityMapper(config: const {}).mapFormToEntities(
            formValues: const {},
            modelsConfig: models,
            context: {
              'items': [<String, dynamic>{}, <String, dynamic>{}],
            },
          ));
      return raw.saved;
    }

    /// Runs [check] on the records of [models] in every key order.
    void inEveryOrder(Map<String, dynamic> models,
        void Function(Map<String, List<Map<String, dynamic>>>) check) {
      check(mapOnce(models));
      check(mapOnce(reorder(models, mdmsOrder)));
      check(mapOnce(reorder(models, reversed)));
    }

    test('4 levels: each block uses its own, its parents and the record ID',
        () {
      inEveryOrder({
        'A': {
          'mappings': {
            'l2': {
              'l3': {
                'l4': {
                  'own': ref('l4'),
                  'up1': ref('l3'),
                  'up2': ref('l2'),
                  'main': ref('A'),
                  id: uuid,
                },
                id: uuid,
              },
              id: uuid,
            },
            id: uuid,
          },
        },
      }, (data) {
        final a = data['A']!.single;
        final l4 = a['l2']['l3']['l4'];
        expect(l4['own'], l4[id]);
        expect(l4['up1'], a['l2']['l3'][id]);
        expect(l4['up2'], a['l2'][id]);
        expect(l4['main'], a[id]);
        expect({a[id], a['l2'][id], a['l2']['l3'][id], l4[id]}, hasLength(4));
      });
    });

    // Once for a single record, once for records that are made from a list.
    for (final source in [null, '__context:items']) {
      test('a list in an object in a list, record listSource: $source', () {
        inEveryOrder({
          'A': {
            if (source != null) 'listSource': source,
            'mappings': {'outers': 'list:Outer', id: uuid},
            'listMappings': {
              'Outer': {
                'listSource': '__context:items',
                'mappings': {
                  'own': ref('Outer'),
                  'object': {
                    'inners': 'list:Inner',
                    'Inner': {
                      'mappings': {
                        'deep': {
                          'up': ref('Inner'),
                          'outer': ref('Outer'),
                          'main': ref('A'),
                        },
                        'own': ref('Inner'),
                        id: uuid,
                      },
                    },
                  },
                  id: uuid,
                },
              },
            },
          },
        }, (data) {
          expect(data['A'], hasLength(source == null ? 1 : 2));
          final ids = <dynamic>{};
          for (final a in data['A']!) {
            ids.add(a[id]);
            expect(a['outers'], hasLength(2));
            for (final outer in a['outers']) {
              ids.add(outer[id]);
              expect(outer['own'], outer[id]);
              expect(outer['object'].keys, ['inners']);
              final inner = outer['object']['inners'].single;
              ids.add(inner[id]);
              expect(inner['own'], inner[id]);
              expect(inner['deep'],
                  {'up': inner[id], 'outer': outer[id], 'main': a[id]});
            }
          }
          expect(ids, hasLength(5 * data['A']!.length));
        });
      });
    }

    test('a block name used twice: the inner ID stays in the inner block', () {
      inEveryOrder({
        'A': {
          'mappings': {
            'x': {
              'y': {
                'x': {'own': ref('x'), id: uuid},
                'up': ref('x'),
              },
              'own': ref('x'),
              id: uuid,
            },
          },
        },
      }, (data) {
        final x = data['A']!.single['x'];
        expect(x['own'], x[id]);
        expect(x['y']['up'], x[id]);
        expect(x['y']['x']['own'], x['y']['x'][id]);
        expect(x['y']['x'][id], isNot(x[id]));
      });
    });

    test('records from the same list are paired by item', () {
      inEveryOrder({
        for (final (name, other) in [('A', 'B'), ('B', 'A')])
          name: {
            'listSource': '__context:items',
            'mappings': {'other': ref(other), id: uuid},
          },
      }, (data) {
        for (var i = 0; i < 2; i++) {
          expect(data['A']![i]['other'], data['B']![i][id]);
          expect(data['B']![i]['other'], data['A']![i][id]);
        }
      });
    });

    test('a nested or list item ID cannot be used outside its block', () {
      for (final target in ['object', 'Item']) {
        // The reference is mapped before the block, then after it.
        for (final order in [mdmsOrder, reversed]) {
          final models = reorder({
            'A': {
              'mappings': {
                'a': ref(target),
                'object': {id: uuid},
                'list': 'list:Item',
              },
              'listMappings': {
                'Item': {
                  'listSource': '__context:items',
                  'mappings': {id: uuid},
                },
              },
            },
          }, order);
          expect(() => mapOnce(models),
              throwsA(predicate((e) => '$e'.contains('Reference not found'))));
        }
      }
    });
  });

  test('editing keeps the IDs of the existing records', () {
    final config = configs['beneficiaryRegistration'];
    final saved = save(config);
    for (final order in [mdmsOrder, reversed]) {
      final models = reorder(config['models'], order) as Map<String, dynamic>;
      // The member is missing, so the edit creates it from the saved records.
      final edited = quietly(
          () => FormEntityMapper(config: configs).updateEntitiesFromForm(
                existingModels:
                    saved.where((e) => e is! HouseholdMemberModel).toList(),
                formValues: formFor(models),
                modelsConfig: models,
                context: context,
              ));
      final household = saved.whereType<HouseholdModel>().single;
      final individual = saved.whereType<IndividualModel>().single;
      final member = edited.whereType<HouseholdMemberModel>().single;
      expect(edited.whereType<HouseholdModel>().single.clientReferenceId,
          household.clientReferenceId);
      expect(member.householdClientReferenceId, household.clientReferenceId);
      expect(member.individualClientReferenceId, individual.clientReferenceId);
    }
  });
}

/// Keeps the mapped data instead of turning it into real records.
class _RawData extends DynamicEntityModelListener {
  final Map<String, List<Map<String, dynamic>>> saved = {};

  @override
  Map<String, ModelFactory> get modelFactoryRegistry => {
        for (final name in ['A', 'B'])
          name: (map) {
            saved.putIfAbsent(name, () => []).add(map);
            return AddressModel(relatedClientReferenceId: '');
          },
      };
}
