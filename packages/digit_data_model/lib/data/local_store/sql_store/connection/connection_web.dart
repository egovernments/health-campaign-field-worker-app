// Web database connection for [LocalSqlDataStore], used by browser builds
// such as the flow preview. SQLite (WebAssembly) keeps its database file in
// the browser's IndexedDB, so records survive reloads on the same browser.
// There is no encryption and no sync on the web.
//
// The host app must serve `sqlite3.wasm` (from the sqlite3 package release
// matching pubspec.lock) next to index.html.
import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:flutter/foundation.dart';
import 'package:sqlite3/wasm.dart';

import '../sql_store.dart' show DatabaseMigrationResult;

/// URL of the SQLite WebAssembly binary, relative to the page.
const String sqliteWasmPath = String.fromEnvironment(
  'SQLITE_WASM_PATH',
  defaultValue: 'sqlite3.wasm',
);

/// IndexedDB database holding the SQLite file. One per site (origin).
const String indexedDbName = String.fromEnvironment(
  'SQLITE_INDEXEDDB_NAME',
  defaultValue: 'hcm_local_sql',
);

const String _dbPath = '/database.sqlite';

QueryExecutor openConnection({String? encryptionKey}) {
  return LazyDatabase(() async {
    final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse(sqliteWasmPath));
    try {
      final fs = await IndexedDbFileSystem.open(dbName: indexedDbName);
      sqlite3.registerVirtualFileSystem(fs, makeDefault: true);
      // The file system queues its writes to IndexedDB in the background.
      // Not passing it as `fileSystem` keeps drift from waiting for that
      // after every statement, which made the first open take ~11 s (index
      // creation and ANALYZE are many small writes).
      return WasmDatabase(sqlite3: sqlite3, path: _dbPath);
    } catch (e) {
      // IndexedDB can be unavailable (some private windows, blocked site
      // data). Keep working for this page session only.
      debugPrint('SQLite web: IndexedDB unavailable ($e); using memory.');
      sqlite3.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
      return WasmDatabase.inMemory(sqlite3);
    }
  });
}

/// Nothing to migrate: the web database is unencrypted.
Future<DatabaseMigrationResult> migrateToEncrypted(String encryptionKey) async =>
    DatabaseMigrationResult.noMigrationNeeded;

/// Deletes the stored database. Close the database first; takes effect for
/// the next connection (page load).
Future<bool> deleteDatabase() async {
  try {
    await IndexedDbFileSystem.deleteDatabase(indexedDbName);
    return true;
  } catch (e) {
    debugPrint('SQLite web: could not delete $indexedDbName: $e');
    return false;
  }
}
