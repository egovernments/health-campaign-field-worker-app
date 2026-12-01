// The signed-in session, kept in the preview's SQLite database (IndexedDB),
// so a reload, online or offline, goes back to where the user was, as the
// installed app does after its first online login. Not used in the console
// embed, which takes its session from the console.
import 'dart:convert';

import 'package:digit_data_model/data_model.dart';

const _table = 'preview_kv';
const _key = 'session';

Future<void> _ensure(LocalSqlDataStore sql) => sql.customStatement(
    'CREATE TABLE IF NOT EXISTS $_table (k TEXT PRIMARY KEY, v TEXT NOT NULL)');

Future<Map<String, dynamic>?> loadSavedSession(LocalSqlDataStore sql) async {
  await _ensure(sql);
  final rows = await sql
      // _key is a constant, not user input.
      .customSelect("SELECT v FROM $_table WHERE k = '$_key'")
      .get();
  if (rows.isEmpty) return null;
  return jsonDecode(rows.first.read<String>('v')) as Map<String, dynamic>;
}

Future<void> saveSession(
    LocalSqlDataStore sql, Map<String, dynamic>? session) async {
  await _ensure(sql);
  if (session == null) {
    await sql.customStatement('DELETE FROM $_table WHERE k = ?', [_key]);
  } else {
    await sql.customStatement(
        'INSERT OR REPLACE INTO $_table (k, v) VALUES (?, ?)',
        [_key, jsonEncode(session)]);
  }
}
