import 'dart:io';

import 'package:digit_crud_bloc/digit_crud_bloc.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late LocalSqlDataStore sql;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('similar_children');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
    sql = LocalSqlDataStore();
  });

  tearDown(() async {
    await sql.close();
    await folder.delete(recursive: true);
  });

  Future<void> child(
    String ref,
    String given, {
    String family = 'Vomekin',
    String born = '14/04/2024',
    Gender gender = Gender.female,
    String village = 'v1',
    String project = 'p1',
    String? home,
    bool head = false,
    bool merged = false,
  }) async {
    final extra = merged
        ? '{"schema":"X","version":1,"fields":[{"key":"mergedInto","value":"z"}]}'
        : null;
    final household = home ?? 'h-$ref';
    await sql.customStatement(
        'INSERT INTO address (related_client_reference_id, locality_boundary_code, audit_created_by) VALUES (?, ?, ?)',
        [household, village, 'u-$ref']);
    await sql.customStatement(
        'INSERT INTO household_member (client_reference_id, household_client_reference_id, individual_client_reference_id, is_head_of_household, audit_created_by, additional_fields) VALUES (?, ?, ?, ?, ?, ?)',
        ['m-$ref', household, ref, head ? 1 : 0, 'u', extra]);
    await sql.customStatement(
        'INSERT INTO individual (client_reference_id, date_of_birth, gender, audit_created_by) VALUES (?, ?, ?, ?)',
        [ref, born, gender.index, 'u']);
    await sql.customStatement(
        'INSERT INTO name (individual_client_reference_id, given_name, family_name, audit_created_by) VALUES (?, ?, ?, ?)',
        [ref, given, family, 'u']);
    await sql.customStatement(
        'INSERT INTO project_beneficiary (client_reference_id, beneficiary_client_reference_id, project_id, date_of_registration, audit_created_by, additional_fields) VALUES (?, ?, ?, ?, ?, ?)',
        ['b-$ref', ref, project, 1, 'u', extra]);
  }

  Future<List<SimilarChild>> find({
    String name = 'Talirra Vomekin',
    String? born = '16/04/2024',
    Gender? gender = Gender.female,
  }) =>
      findSimilarChildren(
        sql,
        projectId: 'p1',
        locality: 'v1',
        gender: gender,
        birthDate: born,
        name: name,
        today: DateTime.utc(2026, 12, 23),
      );

  test('finds a child with another spelling, and the head of the household',
      () async {
    await child('mother', 'Orlaina', born: '01/01/1995', home: 'h1', head: true);
    await child('a', 'Talira', home: 'h1');
    final found = await find();
    expect(found.map((c) => c.individualRef), ['a']);
    expect(found.single.householdRef, 'h1');
    expect(found.single.name, 'Talira Vomekin');
    expect(found.single.headName, 'Orlaina Vomekin');
  });

  test('reads the ISO date of a form', () async {
    await child('a', 'Talira');
    expect(await find(born: '2024-04-16T00:00:00.000'), hasLength(1));
  });

  test('does not show a child who is different in one of the values', () async {
    await child('sex', 'Talira', gender: Gender.male);
    await child('village', 'Talira', village: 'v2');
    await child('project', 'Talira', project: 'p2');
    await child('age', 'Talira', born: '14/04/2022');
    await child('name', 'Zorina', family: 'Palwick');
    await child('merged', 'Talira', merged: true);
    expect(await find(), isEmpty);
  });

  test('does not compare adults, or a child without a birth date', () async {
    await child('a', 'Talira', born: '01/01/1995');
    expect(await find(born: '01/01/1995'), isEmpty);
    await child('b', 'Talira');
    expect(await find(born: null), isEmpty);
    expect(await find(gender: null), isEmpty);
  });

  test('shows at most three children, best match first', () async {
    await child('d', 'Talirax');
    await child('c', 'Talira', born: '14/06/2024');
    await child('b', 'Talira');
    await child('a', 'Talira', born: '16/04/2024');
    expect((await find()).map((c) => c.individualRef), ['a', 'b', 'c']);
  });

  test('is fast with 5,000 children', () async {
    await sql.transaction(() async {
      for (var i = 0; i < 5000; i++) {
        await child('$i', 'Name$i', family: 'Family$i');
      }
      await child('a', 'Talira');
    });
    await find();
    final watch = Stopwatch()..start();
    expect(await find(), hasLength(1));
    // ignore: avoid_print
    print('5,000 children: ${watch.elapsedMilliseconds} ms');
    expect(watch.elapsedMilliseconds, lessThan(1500));
  });
}
