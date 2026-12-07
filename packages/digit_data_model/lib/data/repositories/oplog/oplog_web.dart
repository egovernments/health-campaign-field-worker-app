// Web version of oplog.dart, used by browser builds such as the flow preview.
//
// Same public API and the same sync rules as the native OpLogManager (the
// queries below mirror its Isar filters one for one), but entries live in a
// map in memory instead of Isar, which cannot run in the browser. A host can
// make them survive reloads by setting [OpLogManager.webStore]; every change
// is then written through to it, and [OpLogManager.loadWebEntries] reads them
// back at start-up.
// Selected by oplog_manager.dart. Keep the public API in sync with oplog.dart.
import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';

import '../../../data_model.dart';
import '../../local_store/no_sql/schema/oplog_schema.dart' as schema;
import 'oplog_web_store.dart';
import '../../../utils/app_exception.dart';

/// The oplog shared by every manager on the page.
final Map<int, OpLog> _webOpLogs = {};
int _nextWebOpLogId = 1;

Map<String, dynamic> _toJson(OpLog o) => {
      'id': o.id,
      'entityString': o.entityString,
      'entityType': o.entityType.name,
      'operation': o.operation.name,
      'serverGeneratedId': o.serverGeneratedId,
      'clientReferenceId': o.clientReferenceId,
      'syncedUpOn': o.syncedUpOn?.millisecondsSinceEpoch,
      'syncedDownOn': o.syncedDownOn?.millisecondsSinceEpoch,
      'createdBy': o.createdBy,
      'createdAt': o.createdAt.millisecondsSinceEpoch,
      'syncedUp': o.syncedUp,
      'syncedDown': o.syncedDown,
      'additionalIds': [
        for (final a in o.additionalIds) {'idType': a.idType, 'id': a.id}
      ],
      'rowVersion': o.rowVersion,
      'syncDownRetryCount': o.syncDownRetryCount,
      'nonRecoverableError': o.nonRecoverableError,
    };

DateTime? _date(dynamic ms) =>
    ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;

OpLog _fromJson(Map<String, dynamic> j) => OpLog()
  ..id = j['id'] as int
  ..entityString = j['entityString'] as String
  ..entityType = DataModelType.values.byName(j['entityType'] as String)
  ..operation = DataOperation.values.byName(j['operation'] as String)
  ..serverGeneratedId = j['serverGeneratedId'] as String?
  ..clientReferenceId = j['clientReferenceId'] as String?
  ..syncedUpOn = _date(j['syncedUpOn'])
  ..syncedDownOn = _date(j['syncedDownOn'])
  ..createdBy = j['createdBy'] as String
  ..createdAt = _date(j['createdAt']) ?? DateTime.now()
  ..syncedUp = j['syncedUp'] as bool? ?? false
  ..syncedDown = j['syncedDown'] as bool? ?? false
  ..additionalIds = [
    for (final a in (j['additionalIds'] as List? ?? const []))
      schema.AdditionalId()
        ..idType = '${a['idType']}'
        ..id = '${a['id']}'
  ]
  ..rowVersion = j['rowVersion'] as int? ?? 1
  ..syncDownRetryCount = j['syncDownRetryCount'] as int? ?? 0
  ..nonRecoverableError = j['nonRecoverableError'] as bool? ?? false;

/// Stores [oplog] in memory and in [OpLogManager.webStore].
void _store(OpLog oplog) {
  if (oplog.id == Isar.autoIncrement || oplog.id <= 0) {
    oplog.id = _nextWebOpLogId++;
  } else if (oplog.id >= _nextWebOpLogId) {
    _nextWebOpLogId = oplog.id + 1;
  }
  _webOpLogs[oplog.id] = oplog;
  if (OpLogManager.webStore != null) {
    _pendingSaves[oplog.id] = _toJson(oplog);
    _scheduleSave();
  }
}

/// Changes not yet written to [OpLogManager.webStore], by id (latest wins).
final Map<int, Map<String, dynamic>> _pendingSaves = {};
bool _saveScheduled = false;
Future<void> _saving = Future.value();

/// Writes the pending changes together, once the current work yields: a sync
/// changes many entries at once, and one write each (every one a separate
/// IndexedDB write on the page's own thread) freezes the page. Writes run one
/// after another, so an older one never overwrites a newer one.
void _scheduleSave() {
  if (_saveScheduled) return;
  _saveScheduled = true;
  Timer.run(() {
    _saveScheduled = false;
    final store = OpLogManager.webStore;
    if (store == null || _pendingSaves.isEmpty) return;
    final entries = Map.of(_pendingSaves);
    _pendingSaves.clear();
    _saving = _saving.then((_) => store.saveAll(entries)).catchError(
        (Object e) => debugPrint(
            '[oplog:web] could not save ${entries.length} entries: $e'));
  });
}

Iterable<OpLog> _all(bool Function(OpLog) test) => _webOpLogs.values.where(test);

abstract class OpLogManager<T extends EntityModel> {
  /// Kept for API compatibility with the native manager; not used on the web.
  final Isar isar;

  const OpLogManager(this.isar);

  /// Persists the oplog across page loads when set.
  static OpLogWebStore? webStore;

  /// Reads the persisted oplog into memory. Call once at start-up, after
  /// setting [webStore].
  static Future<void> loadWebEntries() async {
    final store = webStore;
    if (store == null) return;
    for (final json in await store.loadAll()) {
      try {
        final oplog = _fromJson(json);
        _webOpLogs[oplog.id] = oplog;
        if (oplog.id >= _nextWebOpLogId) _nextWebOpLogId = oplog.id + 1;
      } catch (e) {
        debugPrint('[oplog:web] skipped an unreadable entry: $e');
      }
    }
  }

  /// Every entry (oldest first).
  static List<OpLog> get webEntries =>
      _webOpLogs.values.sortedBy((e) => e.createdAt);

  /// Clears the oplog, in memory and in [webStore].
  static Future<void> clearWebEntries() async {
    _webOpLogs.clear();
    _pendingSaves.clear();
    await _saving;
    await webStore?.clear();
  }

  /// Entries by [createdBy] not yet synced up (SyncBloc's pending count).
  static Future<List<OpLog>> notSyncedUp(Isar isar, String createdBy) async =>
      _all((e) => e.createdBy == createdBy && !e.syncedUp).toList();

  /// Entries by [createdBy] synced up but not yet synced down.
  static Future<List<OpLog>> syncedUpNotDown(
          Isar isar, String createdBy) async =>
      _all((e) => e.createdBy == createdBy && e.syncedUp && !e.syncedDown)
          .toList();

  /// Edits and deletes wait for their record's server id, which sync-down
  /// fetches after the create is uploaded. If that lookup gave up (the
  /// server had not saved the record yet), the edits would wait forever.
  /// This re-queues the lookup for such creates. Returns how many.
  static Future<int> requeueMissingServerIds(String createdBy) async {
    var count = 0;
    final waiting = _all((e) =>
        e.createdBy == createdBy &&
        !e.syncedUp &&
        e.serverGeneratedId == null &&
        (e.operation == DataOperation.update ||
            e.operation == DataOperation.delete)).toList();
    for (final w in waiting) {
      final create = _all((e) =>
          e.clientReferenceId == w.clientReferenceId &&
          e.operation == DataOperation.create &&
          e.syncedUp &&
          e.serverGeneratedId == null).firstOrNull;
      if (create == null || (!create.syncedDown && !create.nonRecoverableError)) {
        continue;
      }
      create
        ..syncedDown = false
        ..syncedDownOn = null
        ..syncDownRetryCount = 0
        ..nonRecoverableError = false;
      _store(create);
      count++;
    }
    return count;
  }

  /// Edits and deletes by [createdBy] whose record has no create entry
  /// here (made before the oplog was kept, or downloaded without an id).
  /// Their server id has to be looked up on the server.
  static List<OpLog> orphanEdits(String createdBy) => _all((w) =>
      w.createdBy == createdBy &&
      !w.syncedUp &&
      w.serverGeneratedId == null &&
      (w.operation == DataOperation.update ||
          w.operation == DataOperation.delete) &&
      !_all((c) =>
              c.clientReferenceId == w.clientReferenceId &&
              (c.operation == DataOperation.create ||
                  c.operation == DataOperation.singleCreate))
          .isNotEmpty).toList();

  /// Records the server id of [clientReferenceId] on all its entries.
  static Future<void> attachServerId(
      String clientReferenceId, String serverGeneratedId, int rowVersion) async {
    for (final e
        in _all((e) => e.clientReferenceId == clientReferenceId).toList()) {
      e
        ..serverGeneratedId = serverGeneratedId
        ..rowVersion = rowVersion;
      _store(e);
    }
  }

  /// The server does not have the record: upload the edit as its create.
  static Future<void> turnIntoCreate(int id) async {
    final e = _webOpLogs[id];
    if (e == null) return;
    e.operation = DataOperation.create;
    _store(e);
  }

  /// Creates that never uploaded because they were recorded without (or
  /// under another) user, while [createdBy] has edits of the same record
  /// waiting on them: record them as [createdBy]'s so they upload first.
  static Future<int> adoptUnsyncedCreates(String createdBy) async {
    var count = 0;
    final refs = _all((e) =>
            e.createdBy == createdBy &&
            !e.syncedUp &&
            e.serverGeneratedId == null &&
            (e.operation == DataOperation.update ||
                e.operation == DataOperation.delete))
        .map((e) => e.clientReferenceId)
        .whereNotNull()
        .toSet();
    for (final c in _all((c) =>
        refs.contains(c.clientReferenceId) &&
        (c.operation == DataOperation.create ||
            c.operation == DataOperation.singleCreate) &&
        !c.syncedUp &&
        c.createdBy != createdBy).toList()) {
      c.createdBy = createdBy;
      _store(c);
      count++;
    }
    return count;
  }

  /// Pending entries of [createdBy] with every entry of the same record,
  /// for diagnosing records that do not sync.
  static List<String> debugPending(String createdBy) {
    final out = <String>[];
    for (final p in _all(
        (e) => e.createdBy == createdBy && !(e.syncedUp && e.syncedDown))) {
      out.add('pending ${p.entityType.name} ${p.clientReferenceId}:');
      for (final e in _all((e) => e.clientReferenceId == p.clientReferenceId)
          .sortedBy((e) => e.createdAt)) {
        out.add('  #${e.id} ${e.operation.name} up=${e.syncedUp} '
            'down=${e.syncedDown} id=${e.serverGeneratedId ?? '-'} '
            'nre=${e.nonRecoverableError} retry=${e.syncDownRetryCount} '
            'by=${e.createdBy == createdBy ? 'me' : (e.createdBy.isEmpty ? 'empty' : 'other')}');
      }
    }
    return out;
  }

  /// What is still pending for [createdBy], for messages ("household
  /// update", ...).
  static List<String> pendingSummary(String createdBy) => _all((e) =>
          e.createdBy == createdBy && !(e.syncedUp && e.syncedDown))
      .map((e) => '${e.entityType.name} ${e.operation.name}'
          '${e.serverGeneratedId == null ? '' : ' (synced id)'}'
          '${e.nonRecoverableError ? ' (error)' : ''}')
      .toList();

  Future<List<OpLogEntry<T>>> getPendingUpSync(
    DataModelType type, {
    required String createdBy,
  }) async {
    bool pending(OpLog e) =>
        e.entityType == type &&
        !e.syncedUp &&
        !e.syncedDown &&
        e.createdBy == createdBy;

    final createOpLogs = _all((e) =>
        pending(e) &&
        e.operation == DataOperation.create &&
        e.serverGeneratedId == null);
    final singleCreateOpLogs = _all((e) =>
        pending(e) &&
        e.operation == DataOperation.singleCreate &&
        e.serverGeneratedId == null);
    final singleUpdateOpLogs = _all((e) =>
        pending(e) &&
        e.operation == DataOperation.singleUpdate &&
        e.serverGeneratedId != null);

    // Updates made before their create synced: copy the server id over.
    for (final update in _all((e) =>
        pending(e) &&
        e.operation == DataOperation.update &&
        e.serverGeneratedId == null &&
        !e.nonRecoverableError).toList()) {
      final create = _all((e) =>
          e.clientReferenceId == update.clientReferenceId &&
          e.operation == DataOperation.create &&
          e.serverGeneratedId != null).firstOrNull;
      if (create != null) {
        _store(OpLogEntry.fromOpLog<T>(update)
            .copyWith(
              serverGeneratedId: create.serverGeneratedId,
              rowVersion: create.rowVersion,
            )
            .oplog);
      }
    }

    final updateOpLogs = _all((e) =>
        pending(e) &&
        e.operation == DataOperation.update &&
        e.serverGeneratedId != null &&
        !e.nonRecoverableError);
    final errorOpLogs = _all((e) =>
        e.entityType == type &&
        !e.syncedDown &&
        e.nonRecoverableError &&
        e.createdBy == createdBy);
    final deleteOpLogs = _all((e) =>
        pending(e) &&
        e.operation == DataOperation.delete &&
        e.serverGeneratedId != null);
    final nonRecoverableOpLogs = _all((e) =>
        e.entityType == type &&
        e.syncedUp &&
        !e.syncedDown &&
        !e.nonRecoverableError &&
        e.syncDownRetryCount > DigitDataModelSingleton().syncDownRetryCount - 1 &&
        e.createdBy == createdBy);

    final entries = [
      ...createOpLogs,
      ...updateOpLogs,
      ...deleteOpLogs,
      ...singleCreateOpLogs,
      ...singleUpdateOpLogs,
      ...errorOpLogs,
      ...nonRecoverableOpLogs,
    ].sortedBy((e) => e.createdAt);

    // One entry per record, the oldest first (as the native manager).
    final entriesForUpSync = entries
        .groupListsBy((e) => e.clientReferenceId)
        .entries
        .where((g) => g.key != null && g.value.isNotEmpty)
        .map((g) => g.value.first);

    return entriesForUpSync.map((e) => OpLogEntry.fromOpLog<T>(e)).toList();
  }

  Future<List<OpLogEntry<T>>> getPendingDownSync(
    DataModelType type, {
    required String createdBy,
  }) async {
    final oplogs = _all((e) =>
            e.syncedUp &&
            e.syncDownRetryCount < DigitDataModelSingleton().syncDownRetryCount &&
            !e.syncedDown &&
            e.entityType == type)
        .sortedBy((e) => e.createdAt)
        .where((e) =>
            e.entityType != DataModelType.userLocation &&
            e.entityType != DataModelType.complaints);
    return oplogs.map((e) => OpLogEntry.fromOpLog<T>(e)).toList();
  }

  Future<void> put(OpLogEntry<dynamic> entry) async {
    final oplog = entry
        .copyWith(
          clientReferenceId: getClientReferenceId(entry.entity),
          serverGeneratedId: getServerGeneratedId(entry.entity),
          rowVersion: getRowVersion(entry.entity),
          nonRecoverableError: getNonRecoverableError(entry.entity),
        )
        .oplog;
    _store(oplog);
    if (kDebugMode) {
      debugPrint('[oplog:web] ${oplog.operation.name} ${oplog.entityType.name} '
          '${oplog.clientReferenceId}');
    }
  }

  Future<void> markSyncUp({
    OpLogEntry<T>? entry,
    int? id,
    String? clientReferenceId,
    bool? nonRecoverableError,
  }) async {
    final now = DateTime.now();
    OpLog? oplog;
    if (nonRecoverableError == true && id != null && entry != null) {
      oplog = _webOpLogs[id];
      if (oplog == null) return;
      oplog
        ..syncedUp = true
        ..syncedDown = true
        ..syncedDownOn = now
        ..syncedUpOn = now;
      _store(oplog);
      return;
    }
    if (entry != null) {
      if (entry.id == null) return;
      oplog = _webOpLogs[entry.id!];
    } else if (id != null) {
      oplog = _webOpLogs[id];
    } else if (clientReferenceId != null) {
      oplog = _all((e) => e.clientReferenceId == clientReferenceId).firstOrNull;
    } else {
      throw AppException('Invalid arguments');
    }
    if (oplog == null) return;
    oplog
      ..syncedUp = true
      ..syncedUpOn = now;
    _store(oplog);
  }

  Future<void> updateServerGeneratedIds({
    required UpdateServerGeneratedIdModel model,
  }) async {
    for (final oplog
        in _all((e) => e.clientReferenceId == model.clientReferenceId)
            .toList()) {
      final entry = OpLogEntry.fromOpLog<T>(oplog);
      var updated = entry.copyWith(
        serverGeneratedId: model.serverGeneratedId,
        additionalIds: model.additionalIds,
        rowVersion: model.rowVersion,
        nonRecoverableError: model.nonRecoverableError,
      );
      if (entry.syncedUp) {
        updated = updated.copyWith(
          syncedDown: true,
          syncedDownOn: DateTime.now(),
        );
      }
      _store(updated.oplog);
    }
  }

  Future<List<OpLogEntry<T>>> getEntries(
    String clientReferenceId,
    DataOperation operation,
  ) async {
    final oplogs = _all((e) =>
            e.operation == operation &&
            e.clientReferenceId == clientReferenceId)
        .toList();
    if (oplogs.isEmpty) {
      throw AppException('OpLog not found for id: $clientReferenceId');
    }
    return oplogs.map((e) => OpLogEntry.fromOpLog<T>(e)).toList();
  }

  Future<List<OpLog>> getSyncDownRetryList(
    String clientReferenceId,
  ) async =>
      _all((e) => e.clientReferenceId == clientReferenceId).toList();

  Future<bool> updateSyncDownRetry(
    String clientReferenceId,
  ) async {
    final oplogs =
        _all((e) => e.clientReferenceId == clientReferenceId).toList();
    if (oplogs.isEmpty) {
      throw AppException('OpLog not found for id: $clientReferenceId');
    }
    var markAsNonRecoverable = false;
    for (final oplog in oplogs) {
      final entry = OpLogEntry.fromOpLog<T>(oplog);
      final count = entry.syncDownRetryCount < 0 ? 0 : entry.syncDownRetryCount;
      var updated = entry.copyWith(syncDownRetryCount: count + 1);
      if (updated.syncDownRetryCount >=
          DigitDataModelSingleton().syncDownRetryCount) {
        markAsNonRecoverable = true;
        updated = updated.copyWith(nonRecoverableError: true);
      }
      _store(updated.oplog);
    }

    final first = oplogs.first.syncDownRetryCount;
    final newRetryCount = (first < 0 ? 0 : first) + 1;
    if (newRetryCount <= 1) {
      await Future.delayed(const Duration(seconds: 1));
    } else {
      await Future.delayed(Duration(
        seconds: DigitDataModelSingleton().retryTimeInterval * newRetryCount,
      ));
    }
    return markAsNonRecoverable;
  }

  /// Create entries of [type] by [createdBy] that have not been synced up,
  /// oldest first. Used by managers that sync creates only (e.g. complaints).
  @protected
  Future<List<OpLog>> pendingCreateOpLogs(
    DataModelType type, {
    required String createdBy,
  }) async =>
      _all((e) =>
              e.entityType == type &&
              e.operation == DataOperation.create &&
              e.serverGeneratedId == null &&
              !e.syncedUp &&
              !e.syncedDown &&
              e.createdBy == createdBy)
          .sortedBy((e) => e.createdAt);

  String? getServerGeneratedId(T entity);

  int? getRowVersion(T entity);

  String getClientReferenceId(T entity);

  bool? getNonRecoverableError(T entity);

  T applyServerGeneratedIdToEntity(
    T entity,
    String serverGeneratedId,
    int rowVersion,
  );
}

class UpdateServerGeneratedIdModel {
  final String clientReferenceId;
  final String serverGeneratedId;
  final DataOperation dataOperation;
  final List<AdditionalId>? additionalIds;
  final OpLogEntry? entry;
  final int? rowVersion;
  final bool? nonRecoverableError;

  const UpdateServerGeneratedIdModel({
    required this.clientReferenceId,
    required this.serverGeneratedId,
    required this.dataOperation,
    this.additionalIds,
    this.entry,
    this.rowVersion,
    this.nonRecoverableError,
  });
}
