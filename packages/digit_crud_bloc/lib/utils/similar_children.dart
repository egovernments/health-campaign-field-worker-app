import 'package:digit_data_model/data_model.dart';
import 'package:drift/drift.dart';

import '../repositories/helpers/query_builder.dart';
import 'name_match.dart';

/// A child on this phone who can be the same as a child that a worker registers.
class SimilarChild {
  final String individualRef;
  final String householdRef;
  final String name;
  final DateTime birthDate;
  final String? headName;
  final double score;

  const SimilarChild({
    required this.individualRef,
    required this.householdRef,
    required this.name,
    required this.birthDate,
    required this.score,
    this.headName,
  });
}

/// The rule of the dedupe service, for the moment before a save: same project,
/// village and sex, birth dates at most one year apart, not older than 15
/// years, and a similar name. Best match first.
///
/// It reads only the data on the phone. An empty list also means that a value
/// for the comparison is missing.
Future<List<SimilarChild>> findSimilarChildren(
  LocalSqlDataStore sql, {
  required String projectId,
  required String locality,
  required Gender? gender,
  required String? birthDate,
  required String name,
  required DateTime today,
  int limit = 3,
}) async {
  final born = parseBirthDate(birthDate);
  final key = nameKey(name);
  if (born == null || gender == null || key.isEmpty) return const [];
  if (_isOlderThan15(born, today)) return const [];

  final rows = await sql.customSelect(
    '''
    SELECT DISTINCT i.client_reference_id AS ref, i.date_of_birth AS born,
           n.given_name AS given, n.family_name AS family,
           m.household_client_reference_id AS home
    FROM project_beneficiary b
    JOIN individual i ON i.client_reference_id = b.beneficiary_client_reference_id
    JOIN name n ON n.individual_client_reference_id = i.client_reference_id
    JOIN household_member m ON m.individual_client_reference_id = i.client_reference_id
    WHERE b.project_id = ? AND i.gender = ?
      AND m.household_client_reference_id IN (
        SELECT related_client_reference_id FROM address WHERE locality_boundary_code = ?)
      AND COALESCE(b.is_deleted, 0) = 0 AND COALESCE(i.is_deleted, 0) = 0
      AND COALESCE(m.is_deleted, 0) = 0
      AND COALESCE(b.additional_fields, '') NOT LIKE '%"${QueryBuilder.mergedIntoKey}"%'
      AND COALESCE(m.additional_fields, '') NOT LIKE '%"${QueryBuilder.mergedIntoKey}"%'
    ''',
    variables: [
      Variable(projectId),
      Variable(gender.index),
      Variable(locality),
    ],
  ).get();

  final found = <String, SimilarChild>{};
  for (final row in rows) {
    final other = parseBirthDate(row.read<String?>('born'));
    if (other == null ||
        _isOlderThan15(other, today) ||
        other.difference(born).inDays.abs() > _maxDaysApart) continue;
    final otherName = _join(row.read<String?>('given'), row.read<String?>('family'));
    final score = nameScore(key, nameKey(otherName));
    if (score < _minScore) continue;
    final ref = row.read<String>('ref');
    found[ref] = SimilarChild(
      individualRef: ref,
      householdRef: row.read<String>('home'),
      name: otherName,
      birthDate: other,
      score: score,
    );
  }

  final best = found.values.toList()
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      int days(SimilarChild c) => c.birthDate.difference(born).inDays.abs();
      final byAge = days(a).compareTo(days(b));
      return byAge != 0 ? byAge : a.individualRef.compareTo(b.individualRef);
    });
  return [
    for (final child in best.take(limit))
      SimilarChild(
        individualRef: child.individualRef,
        householdRef: child.householdRef,
        name: child.name,
        birthDate: child.birthDate,
        score: child.score,
        headName: await _headOf(sql, child),
      ),
  ];
}

const _maxDaysApart = 365;
const _minScore = 0.6;

/// Null when the child is the head.
Future<String?> _headOf(LocalSqlDataStore sql, SimilarChild child) async {
  final row = await sql.customSelect(
    '''
    SELECT n.given_name AS given, n.family_name AS family
    FROM household_member m
    JOIN name n ON n.individual_client_reference_id = m.individual_client_reference_id
    WHERE m.household_client_reference_id = ? AND m.is_head_of_household = 1
      AND m.individual_client_reference_id <> ? AND COALESCE(m.is_deleted, 0) = 0
    LIMIT 1
    ''',
    variables: [Variable(child.householdRef), Variable(child.individualRef)],
  ).getSingleOrNull();
  if (row == null) return null;
  final name = _join(row.read<String?>('given'), row.read<String?>('family'));
  return name.isEmpty ? null : name;
}

String _join(String? given, String? family) =>
    [given, family].nonNulls.map((n) => n.trim()).where((n) => n.isNotEmpty).join(' ');

bool _isOlderThan15(DateTime born, DateTime today) =>
    born.isBefore(DateTime.utc(today.year - 15, today.month, today.day));

/// HCM sends dd/MM/yyyy. A form can also give an ISO date.
DateTime? parseBirthDate(String? text) {
  if (text == null) return null;
  final parts = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(text.trim());
  if (parts != null) {
    return DateTime.utc(
        int.parse(parts[3]!), int.parse(parts[2]!), int.parse(parts[1]!));
  }
  final iso = DateTime.tryParse(text.trim());
  return iso == null ? null : DateTime.utc(iso.year, iso.month, iso.day);
}
