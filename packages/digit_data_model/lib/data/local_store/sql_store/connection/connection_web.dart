// Web database connection for [LocalSqlDataStore], used by browser builds
// such as the flow preview. SQLite (WebAssembly) keeps its database file in
// the browser's IndexedDB, so records survive reloads on the same browser.
// Writes are awaited until stored, so the file is never left half-written.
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
    IndexedDbFileSystem? fs;
    try {
      fs = await IndexedDbFileSystem.open(dbName: indexedDbName);
    } catch (e) {
      // The stored file cannot be read (e.g. an earlier build did not wait
      // for its writes and the page was closed mid-write). Start a new,
      // still persistent, database rather than running in memory.
      debugPrint('SQLite web: stored database unreadable ($e); '
          'starting a new one.');
      try {
        await IndexedDbFileSystem.deleteDatabase(indexedDbName);
        fs = await IndexedDbFileSystem.open(dbName: indexedDbName);
      } catch (e2) {
        debugPrint('SQLite web: IndexedDB unavailable ($e2); using memory.');
      }
    }
    if (fs == null) {
      // IndexedDB unavailable (some private windows, blocked site data):
      // keep working for this page session only.
      sqlite3.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
      return WasmDatabase.inMemory(sqlite3);
    }
    sqlite3.registerVirtualFileSystem(fs, makeDefault: true);
    // With fileSystem, every write outside a transaction is written through
    // to IndexedDB before it completes, so a reload or close never leaves
    // the stored file half-written. Start-up batches its statements in a
    // transaction to keep this cheap (sql_store.dart beforeOpen).
    return WasmDatabase(sqlite3: sqlite3, path: _dbPath, fileSystem: fs);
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
