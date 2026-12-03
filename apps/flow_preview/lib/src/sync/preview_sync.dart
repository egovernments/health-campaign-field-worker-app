// Manual sync for the preview, the same way the app syncs (utils/
// background_service.dart and sync_service's SyncService): read the oplog,
// sync down server ids for what was already uploaded, upload what is pending,
// repeat until nothing is left. Remote repositories use the paths in the
// server's HCM-SERVICE-REGISTRY, as the app does.
import 'package:collection/collection.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/household.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/household_member.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/hf_referral.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/project_beneficiary.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/referral.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/side_effect.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/stock.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/stock_reconciliation.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/task.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/pgr_service.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/unique_id_pool.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/hf_referral.dart';
import 'package:dio/dio.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hcm_sync/hcm_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_form/survey_form.dart' show ServiceLocalRepository, ServiceOpLogManager;
import 'package:sync_service/sync_service_lib.dart';

import '../repositories.dart' show PreviewIsar;

import '../digit_account.dart';
import '../session.dart' show syncDownRetryCount;

/// "ProjectFacility" -> "projectFacility", "un_register" -> "unRegister".
String _camel(String s) {
  final parts = s.split(RegExp(r'[_\s-]+')).where((p) => p.isNotEmpty);
  final out = StringBuffer();
  for (final (i, p) in parts.indexed) {
    out.write(i == 0
        ? p[0].toLowerCase() + p.substring(1)
        : p[0].toUpperCase() + p.substring(1));
  }
  return out.toString();
}

class PreviewSync {
  PreviewSync._();

  static Map<DataModelType, Map<ApiOperation, String>>? _actionMap;
  static bool _configured = false;

  /// Same settings as the app (utils/constants.dart).
  static void configure({String? tenantId}) {
    SyncServiceSingleton().setData(
      syncDownRetryCount: syncDownRetryCount,
      persistenceConfiguration: PersistenceConfiguration.offlineFirst,
      entityMapper: SyncServiceMapper(tenantId: tenantId),
    );
    if (!_configured) {
      SyncServiceSingleton().setRegistries(SyncServiceRegistry());
      SyncServiceSingleton().registries?.registerSyncRegistries(
          {DataModelType.complaints: (remote) => CustomSyncRegistry(remote)});
      _configured = true;
    }
  }

  /// HCM-SERVICE-REGISTRY from MDMS, as an action map (app:
  /// background_service.dart getActionMap).
  static Future<Map<DataModelType, Map<ApiOperation, String>>> actionMap(
      DigitAccount account) async {
    final cached = _actionMap;
    if (cached != null) return cached;
    final res = await account.api().post<dynamic>(
      '/egov-mdms-service/v1/_search',
      data: {
        'MdmsCriteria': {
          'tenantId': account.tenantId,
          'moduleDetails': [
            {
              'moduleName': 'HCM-SERVICE-REGISTRY',
              'masterDetails': [
                {'name': 'serviceRegistry'}
              ],
            }
          ],
        },
      },
    );
    final registry = (res.data?['MdmsRes']?['HCM-SERVICE-REGISTRY']
            ?['serviceRegistry'] as List?) ??
        const [];
    final map = <DataModelType, Map<ApiOperation, String>>{};
    for (final service in registry) {
      for (final a in (service['actions'] as List? ?? const [])) {
        final op = ApiOperation.values
            .firstWhereOrNull((o) => o.name == _camel('${a['action']}'));
        final type = DataModelType.values
            .firstWhereOrNull((t) => t.name == _camel('${a['entityName']}'));
        if (op == null || type == null || a['path'] == null) continue;
        (map[type] ??= {})[op] = '${a['path']}';
      }
    }
    if (map.isEmpty) throw StateError('No HCM-SERVICE-REGISTRY on the server');
    return _actionMap = map;
  }

  /// Remote repositories for the types the preview saves (app:
  /// Constants.getRemoteRepositories).
  static List<RemoteRepository> remoteRepositories(
    Dio dio,
    Map<DataModelType, Map<ApiOperation, String>> actionMap,
  ) {
    RemoteRepository? build(DataModelType type, Map<ApiOperation, String> a) {
      switch (type) {
        case DataModelType.individual:
          return IndividualRemoteRepository(dio, actionMap: a);
        case DataModelType.household:
          return HouseholdRemoteRepository(dio, actionMap: a);
        case DataModelType.householdMember:
          return HouseholdMemberRemoteRepository(dio, actionMap: a);
        case DataModelType.projectBeneficiary:
          return ProjectBeneficiaryRemoteRepository(dio, actionMap: a);
        case DataModelType.task:
          return TaskRemoteRepository(dio, actionMap: a);
        case DataModelType.sideEffect:
          return SideEffectRemoteRepository(dio, actionMap: a);
        case DataModelType.referral:
          return ReferralRemoteRepository(dio, actionMap: a);
        case DataModelType.hFReferral:
          return HFReferralRemoteRepository(dio, actionMap: a);
        case DataModelType.stock:
          return StockRemoteRepository(dio, actionMap: a);
        case DataModelType.stockReconciliation:
          return StockReconciliationRemoteRepository(dio, actionMap: a);
        case DataModelType.complaints:
          return PgrServiceRemoteRepository(dio, actionMap: a);
        default:
          return null;
      }
    }

    return [
      for (final e in actionMap.entries) build(e.key, e.value),
    ].whereNotNull().toList();
  }

  /// The local repositories the preview provides (PreviewRepositories).
  static List<LocalRepository> localRepositories(BuildContext context) => [
        context.read<LocalRepository<IndividualModel, IndividualSearchModel>>(),
        context.read<LocalRepository<HouseholdModel, HouseholdSearchModel>>(),
        context.read<
            LocalRepository<HouseholdMemberModel,
                HouseholdMemberSearchModel>>(),
        context.read<
            LocalRepository<ProjectBeneficiaryModel,
                ProjectBeneficiarySearchModel>>(),
        context.read<LocalRepository<TaskModel, TaskSearchModel>>(),
        context.read<LocalRepository<SideEffectModel, SideEffectSearchModel>>(),
        context.read<LocalRepository<ReferralModel, ReferralSearchModel>>(),
        context.read<LocalRepository<HFReferralModel, HFReferralSearchModel>>(),
        context.read<LocalRepository<StockModel, StockSearchModel>>(),
        context.read<
            LocalRepository<StockReconciliationModel,
                StockReconciliationSearchModel>>(),
        context.read<LocalRepository<PgrServiceModel, PgrServiceSearchModel>>(),
      ];

  /// Records waiting to be uploaded or confirmed (the app's sync count).
  static int pendingCount(String userId) {
    final mapper = SyncServiceSingleton().entityMapper;
    final pending = OpLogManager.webEntries
        .where((e) => e.createdBy == userId && !(e.syncedUp && e.syncedDown))
        .toList();
    return mapper?.getSyncCount(pending) ?? pending.length;
  }

  /// Uploads everything pending for the signed-in user. Same loop as
  /// SyncService.performSync, without the background-service lock.
  static Future<void> run(
    BuildContext context,
    DigitAccount account, {
    void Function(String message)? onProgress,
  }) async {
    final userId = account.userUuid;
    if (!account.signedIn || userId == null) {
      throw StateError('Sign in to sync');
    }
    configure(tenantId: account.tenantId);
    final locals = localRepositories(context);
    final remotes = remoteRepositories(account.api(), await actionMap(account));
    final bandwidth = BandwidthModel(userId: userId, batchSize: 50);
    final progress = SyncServiceSingleton()
        .progressStream
        .listen((p) => onProgress?.call('${p.operation}: ${p.entityType}'));
    final adopted = await OpLogManager.adoptUnsyncedCreates(userId);
    if (adopted > 0) debugPrint('PreviewSync: adopted $adopted unsynced creates');
    await _repairOrphanEdits(remotes, userId);
    final requeued = await OpLogManager.requeueMissingServerIds(userId);
    if (requeued > 0) {
      debugPrint('PreviewSync: re-checking server ids for $requeued records');
    }
    try {
      for (var i = 0; i < 10; i++) {
        // As SyncService: give the server time to save what was uploaded
        // before looking it up again.
        if (i > 0) await Future.delayed(const Duration(seconds: 3));
        final down = (await Future.wait(
                locals.map((e) => e.getItemsToBeSyncedDown(userId))))
            .expand((e) => e)
            .toList();
        final up = (await Future.wait(
                locals.map((e) => e.getItemsToBeSyncedUp(userId))))
            .expand((e) => e)
            .toList();
        debugPrint('PreviewSync: round $i, up=${up.length}, down=${down.length}');
        if (up.isEmpty && down.isEmpty) return;
        if (down.isNotEmpty) {
          onProgress?.call('Confirming ${down.length} uploaded records…');
          await PerformSyncDown.syncDown(
            bandwidthModel: bandwidth,
            localRepositories: locals,
            remoteRepositories: remotes,
            configuration: PersistenceConfiguration.offlineFirst,
          );
        }
        if (up.isNotEmpty) {
          onProgress?.call('Uploading ${up.length} records…');
          await PerformSyncUp.syncUp(
            bandwidthModel: bandwidth,
            localRepositories: locals,
            remoteRepositories: remotes,
          );
        }
      }
    } finally {
      await progress.cancel();
      for (final line in OpLogManager.debugPending(userId)) {
        debugPrint('PreviewSync: $line');
      }
    }
  }

  /// The beneficiary repositories the download writes to (app:
  /// ProjectBeneficiariesDownSyncBloc).
  static List<LocalRepository> _beneficiaryRepositories(BuildContext context) => [
        ...localRepositories(context).where((r) =>
            r is! LocalRepository<StockModel, StockSearchModel> &&
            r is! LocalRepository<StockReconciliationModel,
                StockReconciliationSearchModel> &&
            r is! LocalRepository<PgrServiceModel, PgrServiceSearchModel>),
        // Surveys (Services), which the app's download also writes.
        ServiceLocalRepository(
            context.read<LocalSqlDataStore>(), ServiceOpLogManager(PreviewIsar())),
      ];

  /// Per tenant: another login may be on another tenant.
  static final _downsyncSettings = <String?,
      ({int maxSelection, List<Map> batchSizes, String? bandwidthPath})>{};

  /// MDMS settings the app's boundary download uses: HCM.APP_CONFIG
  /// BOUNDARY_LAST_LEVEL_MAX_SELECTION (how many last-level boundaries can be
  /// picked; 1 when unset, as in the app), HCM.DOWNSYNC-BANDWIDTH_BATCH_SIZE
  /// and the BANDWIDTH-CHECK path from HCM-SERVICE-REGISTRY.
  static Future<({int maxSelection, List<Map> batchSizes, String? bandwidthPath})>
      downsyncSettings(DigitAccount account) async {
    final cached = _downsyncSettings[account.tenantId];
    if (cached != null) return cached;
    try {
      final res = await account.api().post<dynamic>(
        '/egov-mdms-service/v1/_search',
        data: {
          'MdmsCriteria': {
            'tenantId': account.tenantId,
            'moduleDetails': [
              {
                'moduleName': 'HCM',
                'masterDetails': [
                  {'name': 'APP_CONFIG'},
                  {'name': 'DOWNSYNC-BANDWIDTH_BATCH_SIZE'},
                ],
              },
              {
                'moduleName': 'HCM-SERVICE-REGISTRY',
                'masterDetails': [
                  {'name': 'serviceRegistry'}
                ],
              },
            ],
          },
        },
      );
      final mdms = res.data?['MdmsRes'] as Map? ?? const {};
      final appConfig = (mdms['HCM']?['APP_CONFIG'] as List?)?.firstOrNull;
      final registry =
          (mdms['HCM-SERVICE-REGISTRY']?['serviceRegistry'] as List?) ??
              const [];
      final bandwidth = registry
          .firstWhereOrNull((s) => s['service'] == 'BANDWIDTH-CHECK');
      return _downsyncSettings[account.tenantId] = (
        maxSelection:
            (appConfig?['BOUNDARY_LAST_LEVEL_MAX_SELECTION'] as num?)?.toInt() ??
                1,
        batchSizes: [
          for (final b in (mdms['HCM']?['DOWNSYNC-BANDWIDTH_BATCH_SIZE']
                  as List? ??
              const []))
            b as Map
        ],
        bandwidthPath:
            (bandwidth?['actions'] as List?)?.firstOrNull?['path'] as String?,
      );
    } catch (e) {
      debugPrint('PreviewSync: no download settings: $e');
      return (maxSelection: 1, batchSizes: const <Map>[], bandwidthPath: null);
    }
  }

  /// The batch size for this connection, as the app's
  /// DownSyncGetBatchSizeEvent: time a small request to the bandwidth check,
  /// then pick from DOWNSYNC-BANDWIDTH_BATCH_SIZE (getBatchSizeToBandwidth).
  /// 100 when there is no configuration, as in the app.
  static Future<int> downsyncBatchSize(DigitAccount account) async {
    final s = await downsyncSettings(account);
    if (s.batchSizes.isEmpty || s.bandwidthPath == null) return 100;
    final started = DateTime.now();
    await account.api().post<dynamic>(
      s.bandwidthPath!,
      queryParameters: {'tenantId': account.tenantId},
      data: {
        'data': [
          for (var i = 0; i < 10; i++)
            {'id': i, 'name': 'bandwidth check', 'value': 'x' * 160}
        ],
      },
    );
    final seconds =
        DateTime.now().difference(started).inMilliseconds / 1000;
    final speed = (800 / (seconds <= 0 ? 0.001 : seconds)) / 1000;
    int size(Map b) => (b['BATCH_SIZE'] as num).toInt();
    num min(Map b) => b['MIN_RANGE'] as num;
    num max(Map b) => b['MAX_RANGE'] as num;
    final match = s.batchSizes
        .firstWhereOrNull((b) => speed >= min(b) && speed <= max(b));
    if (match != null) return size(match);
    final sorted = [...s.batchSizes]..sort((a, b) => max(a).compareTo(max(b)));
    if (speed >= max(sorted.last)) return size(sorted.last);
    return size(sorted.first);
  }

  static String _downsyncKey(DigitAccount account, String locality) =>
      'preview.downsync.${account.project?.id}.$locality';

  /// What the app keeps per boundary in its Downsync table: where an
  /// unfinished download stopped (offset) and when the last full download
  /// finished (lastSyncedTime), so the next one fetches only changes.
  static Future<({int offset, int? lastSyncedTime, int? startedAt})>
      _downsyncState(
      SharedPreferences prefs, String key) async {
    final raw = prefs.get(key);
    // Older previews kept only the time.
    if (raw is int) return (offset: 0, lastSyncedTime: raw, startedAt: null);
    if (raw is String) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        return (
          offset: (m['offset'] as num?)?.toInt() ?? 0,
          lastSyncedTime: (m['lastSyncedTime'] as num?)?.toInt(),
          startedAt: (m['startedAt'] as num?)?.toInt(),
        );
      } catch (_) {}
    }
    return (offset: 0, lastSyncedTime: null, startedAt: null);
  }

  static Future<Map<String, dynamic>> _downsyncCall(
    DigitAccount account,
    String path, {
    required String locality,
    required int offset,
    required int limit,
    int? lastSyncedTime,
    int? totalCount,
  }) async {
    final res = await account.api().post<dynamic>(
      path,
      queryParameters: {
        'offset': offset,
        'limit': limit,
        'tenantId': account.tenantId,
        'includeDeleted': true,
      },
      data: {
        'DownsyncCriteria': {
          'locality': locality,
          'projectId': account.project!.id,
          'offset': offset,
          'limit': limit,
          'tenantId': account.tenantId,
          'isDeleted': true,
          if (totalCount != null) 'totalCount': totalCount,
          if (lastSyncedTime != null) 'lastSyncedTime': lastSyncedTime,
        },
      },
    );
    final downsync = res.data?['Downsync'];
    if (downsync is! Map<String, dynamic>) {
      throw StateError('Unexpected download response');
    }
    return downsync;
  }

  static Future<String> _downsyncPath(DigitAccount account) async {
    final path = (await actionMap(account))[DataModelType.downsync]
        ?[ApiOperation.search];
    if (path == null) {
      throw StateError('No downsync path in the service registry');
    }
    return path;
  }

  /// How many records each boundary has to download (new or changed since
  /// its last download), as the app's DownSyncAllBoundariesEvent: a call with
  /// limit 0 per boundary. Boundaries with nothing are left out.
  static Future<Map<String, int>> downsyncCounts(
      DigitAccount account, List<String> localities) async {
    if (!account.signedIn || account.project == null) {
      throw StateError('Sign in and choose a project first');
    }
    configure(tenantId: account.tenantId);
    final path = await _downsyncPath(account);
    final prefs = await SharedPreferences.getInstance();
    final counts = <String, int>{};
    for (final locality in localities) {
      final state = await _downsyncState(prefs, _downsyncKey(account, locality));
      final res = await _downsyncCall(account, path,
          locality: locality,
          offset: state.offset,
          limit: 0,
          lastSyncedTime: state.lastSyncedTime);
      final count =
          (res['DownsyncCriteria']?['totalCount'] as num?)?.toInt() ?? 0;
      if (count > 0) counts[locality] = count;
    }
    return counts;
  }

  /// Downloads the households, members, beneficiaries, tasks, referrals and
  /// surveys of each boundary in [counts], in batches, into the browser's
  /// database, as the app's DownSyncDownloadAllEvent. An interrupted download
  /// continues where it stopped; a finished one records the time so the next
  /// download fetches only changes. [onProgress] gets the boundary index,
  /// its code, and records done / total for that boundary.
  static Future<void> downloadBoundaries(
    BuildContext context,
    DigitAccount account,
    Map<String, int> counts, {
    required int batchSize,
    void Function(int index, String locality, int done, int total)?
        onProgress,
  }) async {
    // Read before any await: the page may close while the download runs.
    final locals = _beneficiaryRepositories(context);
    configure(tenantId: account.tenantId);
    final path = await _downsyncPath(account);
    final types = locals.map((r) => r.type).toSet();
    final prefs = await SharedPreferences.getInstance();
    for (final (index, e) in counts.entries.indexed) {
      final locality = e.key;
      var total = e.value;
      final key = _downsyncKey(account, locality);
      final state = await _downsyncState(prefs, key);
      var offset = state.offset;
      // A resumed download keeps its first start time, so changes made
      // while it was interrupted are fetched next time.
      final startedAt = (offset > 0 ? state.startedAt : null) ??
          DateTime.now().millisecondsSinceEpoch;
      onProgress?.call(index, locality, offset > total ? total : offset, total);
      while (offset < total) {
        final res = await _downsyncCall(account, path,
            locality: locality,
            offset: offset,
            limit: batchSize,
            totalCount: total,
            lastSyncedTime: state.lastSyncedTime);
        total =
            (res['DownsyncCriteria']?['totalCount'] as num?)?.toInt() ?? total;
        // Write the sections the preview has a repository for; the mapper
        // throws on any other (e.g. UserActions, FaceAuthEvents).
        final writable = <String, dynamic>{};
        for (final s in res.entries) {
          if (s.key == 'DownsyncCriteria') continue;
          DataModelType? type;
          try {
            type = DataModels.getDataModelForEntityName(s.key);
          } catch (_) {}
          if (type != null && types.contains(type)) {
            writable[s.key] = s.value;
          } else if (s.value is List && (s.value as List).isNotEmpty) {
            debugPrint(
                'PreviewSync: skipped ${(s.value as List).length} ${s.key}');
          }
        }
        await SyncServiceSingleton()
            .entityMapper
            ?.writeToEntityDB(writable, locals);
        offset += batchSize;
        await prefs.setString(
            key,
            jsonEncode({
              'offset': offset,
              'lastSyncedTime': state.lastSyncedTime,
              'startedAt': startedAt,
            }));
        onProgress?.call(index, locality, offset > total ? total : offset, total);
        debugPrint('PreviewSync: $locality ${offset > total ? total : offset}/$total');
      }
      await prefs.setString(
          key, jsonEncode({'offset': 0, 'lastSyncedTime': startedAt}));
    }
  }

  /// A stable id for this browser, sent as the device to the ID service.
  static Future<String> _deviceUuid() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('preview.deviceUuid');
    if (id == null) {
      final r = Random.secure();
      String hex(int n) =>
          List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
      id = '${hex(8)}-${hex(4)}-4${hex(3)}-${hex(4)}-${hex(12)}';
      await prefs.setString('preview.deviceUuid', id);
    }
    return id;
  }

  /// Downloads unique beneficiary IDs for the signed-in user into the local
  /// ID pool, as the app's UniqueIdBloc does. Returns how many were saved.
  static Future<int> downloadBeneficiaryIds(
    BuildContext context,
    DigitAccount account, {
    int batchSize = 10,
    void Function(int done, int total)? onProgress,
  }) async {
    final userId = account.userUuid;
    if (!account.signedIn || userId == null) {
      throw StateError('Sign in to download beneficiary IDs');
    }
    final local = context
        .read<LocalRepository<UniqueIdPoolModel, UniqueIdPoolSearchModel>>();
    final actions = (await actionMap(account))[DataModelType.uniqueId];
    if (actions == null) {
      throw StateError('No beneficiary ID service in the service registry');
    }
    final remote = UniqueIdPoolRemoteRepository(account.api(), actionMap: actions);
    final deviceUuid = await _deviceUuid();
    var offset = 0;
    var total = 0;
    // As the app's UniqueIdBloc, with a cap so a server that keeps answering
    // can never keep the download going forever.
    for (var round = 0; round < 200; round++) {
      final response = await remote.searchWithMetadata(
        UniqueIdPoolSearchModel(
          deviceInfo: 'flow-preview browser',
          userUuid: userId,
          deviceUuid: deviceUuid,
          tenantId: account.tenantId,
          count: batchSize,
          fetchAllocatedIds: false,
        ),
        limit: batchSize,
        offSet: offset,
      );
      final batch = response.models;
      await local.bulkCreate(batch);
      offset += batch.length;
      final limit = response.totalLimit;
      onProgress?.call(offset, limit > 0 ? limit : offset);
      debugPrint('PreviewSync: beneficiary IDs $offset/$limit');
      total = offset;
      if (batch.isEmpty || response.fetchLimit == 0 || offset >= limit) break;
    }
    return total;
  }

  /// Edits whose record has no create entry in this browser: find the record
  /// on the server by client reference id and attach its id, or, if the
  /// server does not have it, upload the edit as a create.
  static Future<void> _repairOrphanEdits(
      List<RemoteRepository> remotes, String userId) async {
    final orphans = OpLogManager.orphanEdits(userId);
    if (orphans.isEmpty) return;
    final byType = orphans.groupListsBy((e) => e.entityType);
    for (final group in byType.entries) {
      final refs = group.value
          .map((e) => e.clientReferenceId)
          .whereNotNull()
          .toSet()
          .toList();
      final remote = remotes.firstWhereOrNull((r) => r.type == group.key);
      final EntitySearchModel? query = switch (group.key) {
        DataModelType.individual => IndividualSearchModel(clientReferenceId: refs),
        DataModelType.household => HouseholdSearchModel(clientReferenceId: refs),
        DataModelType.householdMember =>
          HouseholdMemberSearchModel(clientReferenceId: refs),
        DataModelType.projectBeneficiary =>
          ProjectBeneficiarySearchModel(clientReferenceId: refs),
        DataModelType.task => TaskSearchModel(clientReferenceId: refs),
        DataModelType.sideEffect => SideEffectSearchModel(clientReferenceId: refs),
        DataModelType.referral => ReferralSearchModel(clientReferenceId: refs),
        _ => null,
      };
      if (remote == null || query == null) continue;
      List<EntityModel> found;
      try {
        found = (await remote.search(query)).cast<EntityModel>();
      } catch (e) {
        debugPrint('PreviewSync: could not look up ${group.key.name}: $e');
        continue;
      }
      final ids = <String, (String, int)>{};
      for (final m in found) {
        final map = m.toMap();
        final ref = map['clientReferenceId'] as String?;
        final id = map['id'] as String?;
        if (ref != null && id != null) {
          ids[ref] = (id, (map['rowVersion'] as num?)?.toInt() ?? 1);
        }
      }
      for (final e in group.value) {
        final hit = ids[e.clientReferenceId];
        if (hit != null) {
          await OpLogManager.attachServerId(e.clientReferenceId!, hit.$1, hit.$2);
        } else if (e.operation == DataOperation.update) {
          await OpLogManager.turnIntoCreate(e.id);
        }
      }
      debugPrint('PreviewSync: ${group.key.name}: ${ids.length} found on the '
          'server, ${group.value.length - ids.length} to create');
    }
  }

  static (int, int)? _idConfig;

  /// MDMS HCM.BENEFICIARY_ID_CONFIG: (minimum count, batch size), as the
  /// app's AppConfiguration.beneficiaryIdConfig. Defaults (0, 10).
  static Future<(int, int)> beneficiaryIdConfig(DigitAccount account) async {
    final cached = _idConfig;
    if (cached != null) return cached;
    try {
      final res = await account.api().post<dynamic>(
        '/egov-mdms-service/v1/_search',
        data: {
          'MdmsCriteria': {
            'tenantId': account.tenantId,
            'moduleDetails': [
              {
                'moduleName': 'HCM',
                'masterDetails': [
                  {'name': 'BENEFICIARY_ID_CONFIG'}
                ],
              }
            ],
          },
        },
      );
      final list =
          res.data?['MdmsRes']?['HCM']?['BENEFICIARY_ID_CONFIG'] as List?;
      final first = list?.firstOrNull as Map?;
      if (first != null) {
        return _idConfig = (
          (first['MIN_COUNT'] as num?)?.toInt() ?? 0,
          (first['BATCH_SIZE'] as num?)?.toInt() ?? 10,
        );
      }
    } catch (e) {
      debugPrint('PreviewSync: no BENEFICIARY_ID_CONFIG: $e');
    }
    return (0, 10);
  }
}
