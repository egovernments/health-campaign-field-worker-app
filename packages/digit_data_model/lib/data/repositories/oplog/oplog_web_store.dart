/// Where the browser oplog (oplog_web.dart) is persisted. Implemented by the
/// host app; the flow preview keeps it in its SQLite database. Not used on
/// native platforms, where the oplog lives in Isar.
abstract class OpLogWebStore {
  Future<List<Map<String, dynamic>>> loadAll();

  Future<void> save(int id, Map<String, dynamic> json);

  Future<void> clear();
}
