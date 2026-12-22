import 'dart:io';

import 'package:digit_crud_bloc/utils/name_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gives the same results as the dedupe service', () {
    final rows = File('test/name-rule-cases.csv').readAsLinesSync().skip(1);
    expect(rows.length, greaterThan(10));
    for (final row in rows) {
      final cells = row.split(',');
      final expected = double.parse(cells[2]);
      final a = nameKey(cells[0]);
      final b = nameKey(cells[1]);
      expect(nameScore(a, b), closeTo(expected, 0.0006), reason: row);
      expect(nameScore(b, a), closeTo(expected, 0.0006), reason: row);
    }
  });

  test('cleans a name', () {
    expect(nameKey("  Zé-Marie   O'Neil "), 'ze marie oneil');
    expect(nameKey('Hassann Ɗan'), nameKey('hasan dan'));
    expect(nameKey(' ... '), '');
    expect(nameKey(null), '');
  });
}
