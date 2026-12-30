import 'dart:convert';
import 'dart:io';

import 'package:digit_flow_builder/data/transformer_config_registry.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_campaign_field_worker_app/data/repositories/remote/mdms.dart';
import 'package:health_campaign_field_worker_app/utils/transformer_config_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Returns [records] for every search, or throws [error] when it is set.
class _FakeMdmsRepository extends MdmsRepository {
  _FakeMdmsRepository({this.records = const [], this.error}) : super(Dio());

  final List<dynamic> records;
  final Object? error;
  final List<Map<String, dynamic>> searches = [];

  @override
  Future<List<dynamic>> searchMDMS(
    String apiEndPoint, {
    required String tenantId,
    required String schemaCode,
    Map<String, dynamic>? filters,
    int limit = 5000,
  }) async {
    searches.add({
      'apiEndPoint': apiEndPoint,
      'tenantId': tenantId,
      'schemaCode': schemaCode,
      'filters': filters,
    });
    if (error != null) throw error!;
    return records;
  }
}

void main() {
  final store = TransformerConfigStore.instance;

  Map<String, dynamic> record(String name) => {
        'name': name,
        'fallbackModel': 'StockModel',
        'models': <String, dynamic>{
          'StockModel': <String, dynamic>{'mappings': <String, dynamic>{}},
        },
      };

  Future<void> download(_FakeMdmsRepository repository) =>
      store.download(repository, apiEndPoint: '/mdms', tenantId: 'qa');

  /// An app restart: memory is cleared, the phone's storage is not.
  Future<void> restart() {
    TransformerConfigRegistry.setConfig(const {});
    return store.loadSaved();
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TransformerConfigRegistry.setConfig(const {});
  });

  test('download asks MDMS for all records in one search', () async {
    final repository = _FakeMdmsRepository(records: [record('stock')]);
    await download(repository);
    expect(repository.searches, [
      {
        'apiEndPoint': '/mdms',
        'tenantId': 'qa',
        'schemaCode': 'HCM-ADMIN-CONSOLE.TransformerConfig',
        'filters': null,
      },
    ]);
  });

  test('all 39 configs, one record each, combine into the original map',
      () async {
    final configs = json.decode(
        File('lib/sampleJsonConfigs/mdms_jsons_files/transformer_config.json')
            .readAsStringSync())['configs'] as Map<String, dynamic>;
    final records = [
      for (final e in configs.entries) {'name': e.key, ...e.value as Map},
    ];
    expect(records, hasLength(39));

    await download(_FakeMdmsRepository(records: records));
    expect(TransformerConfigRegistry.configs, configs);

    await restart();
    expect(TransformerConfigRegistry.configs, configs);
  });

  test('a downloaded record is used now and after a restart', () async {
    expect(store.isLoaded, isFalse);
    await download(_FakeMdmsRepository(records: [record('stock')]));
    expect(store.isLoaded, isTrue);
    expect(TransformerConfigRegistry.getByName('stock'), isNotNull);

    await restart();
    expect(TransformerConfigRegistry.getByName('stock'), isNotNull);
  });

  test('a new download replaces the earlier records', () async {
    await download(_FakeMdmsRepository(records: [record('old')]));
    await download(_FakeMdmsRepository(records: [record('new')]));
    expect(TransformerConfigRegistry.configs.keys, ['new']);

    await restart();
    expect(TransformerConfigRegistry.configs.keys, ['new']);
  });

  test('a failed download throws and the saved copy is kept', () async {
    await download(_FakeMdmsRepository(records: [record('stock')]));
    await expectLater(
        download(_FakeMdmsRepository(error: Exception('no internet'))),
        throwsException);
    expect(TransformerConfigRegistry.getByName('stock'), isNotNull);

    await restart();
    expect(TransformerConfigRegistry.getByName('stock'), isNotNull);
  });

  final invalid = <String, List<dynamic>>{
    'no record': [],
    'a record without a name': [record('new'), record('new')..remove('name')],
    'a record without models': [record('new'), record('a')..remove('models')],
    'a model without mappings': [
      record('new'),
      record('a')..['models'] = <String, dynamic>{'M': <String, dynamic>{}},
    ],
  };
  invalid.forEach((name, records) {
    test('$name is rejected and the saved copy is kept', () async {
      await download(_FakeMdmsRepository(records: [record('stock')]));
      await expectLater(download(_FakeMdmsRepository(records: records)),
          throwsFormatException);
      expect(TransformerConfigRegistry.getByName('stock'), isNotNull);

      await restart();
      expect(TransformerConfigRegistry.getByName('stock'), isNotNull);
    });
  });

  test('a copy saved in the old one-record format is not loaded', () async {
    SharedPreferences.setMockInitialValues({
      'app_transformer_config': json.encode({
        'name': 'TRANSFORMER_CONFIG',
        'version': 1,
        'configs': {'stock': record('stock')},
      }),
    });
    await store.loadSaved();
    expect(store.isLoaded, isFalse);
  });

  test('a missing or damaged saved copy leaves nothing loaded', () async {
    await store.loadSaved();
    expect(store.isLoaded, isFalse);

    SharedPreferences.setMockInitialValues(
        {'app_transformer_config': '{broken'});
    await store.loadSaved();
    expect(store.isLoaded, isFalse);
  });
}
