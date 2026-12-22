import 'dart:io';

import 'package:digit_crud_bloc/digit_crud_bloc.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _NoOpLog extends Mock implements OpLogManager<EntityModel> {}

/// Every row becomes a small entity. The tests look only at the references.
class _Listener extends DynamicEntityModelListener {
  @override
  EntityModel? dynamicEntityModelFromMap(
    String modelName,
    Map<String, dynamic> map,
  ) =>
      HouseholdModel(clientReferenceId: map['clientReferenceId'] as String);
}

RelationshipMapping _link(String from, String key, String to, String foreign) =>
    RelationshipMapping(from: from, localKey: key, to: to, foreignKey: foreign);

SearchFilter _filter(String root, String field, String operator, Object value) =>
    SearchFilter(root: root, field: field, operator: operator, value: value);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late LocalSqlDataStore sql;
  late CrudService service;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('merged_search');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
    sql = LocalSqlDataStore();
    service = CrudService(
      relationshipMap: [
        _link('householdMember', 'householdClientReferenceId', 'household',
            'clientReferenceId'),
        _link('householdMember', 'individualClientReferenceId', 'individual',
            'clientReferenceId'),
        _link('name', 'individualClientReferenceId', 'individual',
            'clientReferenceId'),
        _link('identifier', 'individualClientReferenceId', 'individual',
            'clientReferenceId'),
        _link('projectBeneficiary', 'beneficiaryClientReferenceId',
            'individual', 'clientReferenceId'),
        _link('task', 'projectBeneficiaryClientReferenceId',
            'projectBeneficiary', 'clientReferenceId'),
      ],
      searchEntityRepository: SearchEntityRepository(sql, _NoOpLog()),
    )..init();
    CrudBlocSingleton.instance.setData(
      crudService: service,
      dynamicEntityModelListener: _Listener(),
    );
  });

  tearDown(() async {
    await sql.close();
    await folder.delete(recursive: true);
  });

  Future<void> child(
    String ref,
    String given,
    String family, {
    String? household,
    String? mergedInto,
  }) async {
    final extra = mergedInto == null
        ? '{"schema":"X","version":1,"fields":[]}'
        : '{"schema":"X","version":1,"fields":'
            '[{"key":"mergedInto","value":"$mergedInto"}]}';
    final home = household ?? 'h-$ref';
    await sql.customStatement(
        'INSERT OR IGNORE INTO household (client_reference_id, audit_created_by) VALUES (?, ?)',
        [home, 'u']);
    await sql.customStatement(
        'INSERT INTO household_member (client_reference_id, household_client_reference_id, individual_client_reference_id, is_head_of_household, audit_created_by, additional_fields) VALUES (?, ?, ?, ?, ?, ?)',
        ['m-$ref', home, ref, 1, 'u', extra]);
    await sql.customStatement(
        'INSERT INTO individual (client_reference_id, audit_created_by) VALUES (?, ?)',
        [ref, 'u']);
    await sql.customStatement(
        'INSERT INTO name (individual_client_reference_id, given_name, family_name, audit_created_by) VALUES (?, ?, ?, ?)',
        [ref, given, family, 'u']);
    await sql.customStatement(
        'INSERT INTO identifier (client_reference_id, individual_client_reference_id, identifier_type, identifier_id, audit_created_by) VALUES (?, ?, ?, ?, ?)',
        ['id-$ref', ref, 'UNIQUE_BENEFICIARY_ID', 'ID-$ref', 'u']);
    await sql.customStatement(
        'INSERT INTO project_beneficiary (client_reference_id, beneficiary_client_reference_id, project_id, tag, date_of_registration, audit_created_by, additional_fields) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['b-$ref', ref, 'p', 'card-$ref', 1, 'u', extra]);
  }

  Future<(List<String>, int, Map<String, List<String>>)> search(
    List<SearchFilter> filters, {
    String primary = 'household',
    PaginationParams? pagination,
  }) async {
    final (found, total) = await service.searchEntities(
      query: GlobalSearchParameters(
        filters: filters,
        primaryModel: primary,
        select: const [
          'household',
          'householdMember',
          'individual',
          'projectBeneficiary',
        ],
        pagination: pagination,
      ),
    );
    final refs = found.map((model, rows) => MapEntry(
        model, rows.map((r) => (r as HouseholdModel).clientReferenceId).toList()));
    return (refs[primary] ?? <String>[], total, refs);
  }

  group('a merged child', () {
    setUp(() async {
      await child('a', 'Amina', 'Testwood');
      await child('b', 'Aminna', 'Testwood', mergedInto: 'a');
      await child('mother', 'Bola', 'Testwood', household: 'h-shared');
      await child('c', 'Amina', 'Other', household: 'h-shared', mergedInto: 'a');
    });

    test('is not found by name, and its empty household is hidden', () async {
      final (homes, total, _) =
          await search([_filter('name', 'givenName', 'containsAll', 'min')]);
      expect(homes, ['h-a']);
      expect(total, 1);
    });

    test('is not in the list of households, but its family is', () async {
      final (homes, _, all) =
          await search([_filter('household', 'clientReferenceId', 'isNotNull', '')]);
      expect(homes, unorderedEquals(['h-a', 'h-shared']));
      expect(all['householdMember'], unorderedEquals(['m-a', 'm-mother']));
      expect(all['individual'], unorderedEquals(['a', 'mother']));
      expect(all['projectBeneficiary'], unorderedEquals(['b-a', 'b-mother']));
    });

    test('is not found as a person', () async {
      final (people, _, _) = await search(
        [_filter('name', 'familyName', 'containsAll', 'testwood')],
        primary: 'individual',
      );
      expect(people, unorderedEquals(['a', 'mother']));
    });

    test('opens the kept child from its card and its id, also after a chain',
        () async {
      await child('d', 'Aminah', 'Testwood', mergedInto: 'b');
      for (final ref in ['a', 'b', 'c', 'd']) {
        final (byCard, _, _) = await search([
          _filter('projectBeneficiary', 'tag', 'equals', 'card-$ref'),
          _filter('projectBeneficiary', 'projectId', 'equals', 'p'),
        ]);
        expect(byCard, ['h-a'], reason: 'card of $ref');
        final (byId, _, _) = await search([
          _filter('identifier', 'identifierId', 'containsAll', 'ID-$ref'),
          _filter('identifier', 'identifierType', 'equals',
              'UNIQUE_BENEFICIARY_ID'),
        ]);
        expect(byId, ['h-a'], reason: 'id of $ref');
      }
    });

    test('is visible again when the marker is gone', () async {
      for (final table in ['household_member', 'project_beneficiary']) {
        await sql.customStatement('UPDATE $table SET additional_fields = NULL');
      }
      final (homes, _, _) =
          await search([_filter('name', 'givenName', 'containsAll', 'aminna')]);
      expect(homes, ['h-b']);
    });
  });

  group('similar names', () {
    setUp(() async {
      await child('exact1', 'Amina', 'Testwood');
      await child('exact2', 'Amina', 'Other');
      await child('near', 'Aminna', 'Testwood');
      await child('nearer', 'Amena', '');
      await child('far', 'Bola', 'Testwood');
      await child('gone', 'Aminah', 'Testwood', mergedInto: 'exact1');
    });

    SearchFilter name(String value) =>
        _filter('name', 'givenName', containsAllOrSimilarOperator, value);

    test('come after the exact names', () async {
      final (homes, total, _) = await search([name('amina')]);
      expect(homes.take(2), unorderedEquals(['h-exact1', 'h-exact2']));
      expect(homes.skip(2), ['h-nearer', 'h-near']);
      expect(total, 4);
    });

    test('come only on the last page', () async {
      Future<(List<String>, int)> page(int offset, int limit) async {
        final (homes, total, _) = await search([name('amina')],
            pagination: PaginationParams(limit: limit, offset: offset));
        return (homes, total);
      }

      final (first, _) = await page(0, 1);
      final (second, total) = await page(1, 1);
      final (after, _) = await page(4, 1);
      expect(first.length, 1);
      expect(second.length, 3);
      expect({...first, ...second}.length, 4);
      expect(total, 4);
      expect(after, isEmpty);
    });

    test('are shown when there is no exact name, five at most', () async {
      for (var i = 0; i < 8; i++) {
        await child('many$i', 'Zubaidat', 'Number$i');
      }
      final (homes, total, _) = await search([name('zubeidat')],
          pagination: const PaginationParams(limit: 10, offset: 0));
      expect(homes.length, 5);
      expect(total, 5);
    });

    test('respect the other filters', () async {
      final (homes, _, _) = await search([
        name('amina'),
        _filter('household', 'clientReferenceId', 'notEqual', 'h-near'),
      ]);
      expect(homes, unorderedEquals(['h-exact1', 'h-exact2', 'h-nearer']));
    });

    test('do not come with the operator containsAll', () async {
      final (homes, _, _) =
          await search([_filter('name', 'givenName', 'containsAll', 'amina')]);
      expect(homes, unorderedEquals(['h-exact1', 'h-exact2']));
    });
  });
}
