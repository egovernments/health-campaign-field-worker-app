import 'dart:convert';

import 'package:digit_data_model/data_model.dart';

/// Keeps the browser oplog in the preview's SQLite database (which lives in
/// IndexedDB), so pending changes survive reloads until they are synced.
class SqlOpLogStore implements OpLogWebStore {
  final LocalSqlDataStore sql;

  SqlOpLogStore(this.sql);

  bool _ready = false;

  Future<void> _ensureTable() async {
    if (_ready) return;
    await sql.customStatement('CREATE TABLE IF NOT EXISTS preview_oplog '
        '(id INTEGER PRIMARY KEY, json TEXT NOT NULL)');
    _ready = true;
  }

  @override
  Future<List<Map<String, dynamic>>> loadAll() async {
    await _ensureTable();
    final rows = await sql
        .customSelect('SELECT json FROM preview_oplog ORDER BY id')
        .get();
    return [
      for (final row in rows)
        jsonDecode(row.read<String>('json')) as Map<String, dynamic>
    ];
  }

  @override
  Future<void> save(int id, Map<String, dynamic> json) async {
    await _ensureTable();
    await sql.customStatement(
      'INSERT OR REPLACE INTO preview_oplog (id, json) VALUES (?, ?)',
      [id, jsonEncode(json)],
    );
  }

  @override
  Future<void> saveAll(Map<int, Map<String, dynamic>> entries) async {
    if (entries.isEmpty) return;
    await _ensureTable();
    // One transaction: one IndexedDB write for the lot.
    await sql.transaction(() async {
      for (final e in entries.entries) {
        await sql.customStatement(
          'INSERT OR REPLACE INTO preview_oplog (id, json) VALUES (?, ?)',
          [e.key, jsonEncode(e.value)],
        );
      }
    });
  }

  @override
  Future<void> clear() async {
    await _ensureTable();
    await sql.customStatement('DELETE FROM preview_oplog');
  }
}
