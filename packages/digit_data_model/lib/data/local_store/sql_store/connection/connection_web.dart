// Web database connection for [LocalSqlDataStore], used by browser builds
// such as the flow preview. There is no encryption and no sync on the web.
//
// SQLite (WebAssembly) runs in a web worker (drift's WasmDatabase.open), so
// large writes such as a beneficiary download do not freeze the page. Drift
// picks the best storage the browser has (OPFS, else IndexedDB) and keeps
// records across reloads. One worker is shared by the site's tabs where the
// browser allows it.
//
// The host app must serve, next to index.html:
// - `sqlite3.wasm`, from the sqlite3 package release matching pubspec.lock;
// - `drift_worker.js`, compiled from the drift version in pubspec.lock (see
//   apps/flow_preview/tool/build_drift_worker.sh).
// Without the worker (e.g. an older build), the database opens on the page
// itself, as before.
import 'dart:js_interop';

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

/// URL of the compiled drift worker, relative to the page.
const String driftWorkerPath = String.fromEnvironment(
  'DRIFT_WORKER_PATH',
  defaultValue: 'drift_worker.js',
);

/// IndexedDB database of the earlier, page-thread connection. Its file is
/// copied into the worker's database the first time that one is opened, and
/// it is still used when the worker cannot start.
const String indexedDbName = String.fromEnvironment(
  'SQLITE_INDEXEDDB_NAME',
  defaultValue: 'hcm_local_sql',
);

/// Name of the worker's database (in OPFS or IndexedDB). A new name, so the
/// earlier file is never opened in a format it was not written in.
const String workerDatabaseName = '${indexedDbName}_worker';

const String _legacyPath = '/database.sqlite';

@JS('document.baseURI')
external String get _documentBaseUri;

/// [path] against the page's <base href>, so the worker finds its files
/// whatever route the page is on.
Uri _resolve(String path) => Uri.parse(_documentBaseUri).resolve(path);

QueryExecutor openConnection({String? encryptionKey}) {
  return LazyDatabase(() async {
    try {
      final result = await WasmDatabase.open(
        databaseName: workerDatabaseName,
        sqlite3Uri: _resolve(sqliteWasmPath),
        driftWorkerUri: _resolve(driftWorkerPath),
        initializeDatabase: _legacyDatabaseFile,
      );
      debugPrint('SQLite web: ${result.chosenImplementation.name}'
          '${result.missingFeatures.isEmpty ? '' : ' (missing: ${result.missingFeatures.map((f) => f.name).join(', ')})'}');
      if (result.chosenImplementation != WasmStorageImplementation.inMemory) {
        return result.resolvedExecutor;
      }
      // No persistent storage through the worker: the page-thread database
      // below still keeps records in IndexedDB when it can.
      await result.resolvedExecutor.close();
    } catch (e) {
      debugPrint('SQLite web: worker unavailable ($e); '
          'using the database on the page.');
    }
    return _openOnPage();
  });
}

/// The earlier page-thread database file, if this browser has one, so its
/// records (and unsynced changes) carry over to the worker's database.
Future<Uint8List?> _legacyDatabaseFile() async {
  try {
    final fs = await IndexedDbFileSystem.open(dbName: indexedDbName);
    try {
      if (fs.xAccess(_legacyPath, 0) == 0) return null;
      final (file: file, outFlags: _) =
          fs.xOpen(Sqlite3Filename(_legacyPath), SqlFlag.SQLITE_OPEN_READONLY);
      try {
        final size = file.xFileSize();
        final bytes = Uint8List(size);
        file.xRead(bytes, 0);
        debugPrint('SQLite web: copied the earlier database ($size bytes).');
        return bytes;
      } finally {
        file.xClose();
      }
    } finally {
      await fs.close();
    }
  } catch (e) {
    debugPrint('SQLite web: earlier database not copied: $e');
    return null;
  }
}

/// SQLite on the page itself, kept in IndexedDB: the fallback when the
/// worker cannot start.
Future<QueryExecutor> _openOnPage() async {
  final sqlite3 =
      await WasmSqlite3.loadFromUrl(_resolve(sqliteWasmPath));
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
  // the stored file half-written.
  return WasmDatabase(sqlite3: sqlite3, path: _legacyPath, fileSystem: fs);
}

/// Nothing to migrate: the web database is unencrypted.
Future<DatabaseMigrationResult> migrateToEncrypted(String encryptionKey) async =>
    DatabaseMigrationResult.noMigrationNeeded;

/// Deletes the stored databases (the worker's and the earlier one). Close the
/// database first; takes effect for the next connection (page load).
Future<bool> deleteDatabase() async {
  var ok = true;
  try {
    final probe = await WasmDatabase.probe(
      sqlite3Uri: _resolve(sqliteWasmPath),
      driftWorkerUri: _resolve(driftWorkerPath),
      databaseName: workerDatabaseName,
    );
    for (final existing in probe.existingDatabases) {
      if (existing.$2 == workerDatabaseName) {
        await probe.deleteDatabase(existing);
      }
    }
  } catch (e) {
    debugPrint('SQLite web: could not delete $workerDatabaseName: $e');
    ok = false;
  }
  try {
    await IndexedDbFileSystem.deleteDatabase(indexedDbName);
  } catch (e) {
    debugPrint('SQLite web: could not delete $indexedDbName: $e');
    ok = false;
  }
  return ok;
}
