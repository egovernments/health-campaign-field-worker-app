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

  /// Downloads the households and beneficiaries of the selected boundary
  /// from the server, in batches, as the app's beneficiary download does.
  /// After the first full download, only changes since then are fetched.
  /// Returns the server's total.
  static Future<int> downloadBeneficiaries(
    BuildContext context,
    DigitAccount account, {
    int batchSize = 50,
    void Function(int done, int total)? onProgress,
  }) async {
    final project = account.project;
    final locality = account.boundary?.code;
    if (!account.signedIn || project == null || locality == null) {
      throw StateError('Sign in and choose a project and boundary first');
    }
    configure(tenantId: account.tenantId);
    final path = (await actionMap(account))[DataModelType.downsync]
        ?[ApiOperation.search];
    if (path == null) throw StateError('No downsync path in the service registry');
    final locals = _beneficiaryRepositories(context);
    final dio = account.api();
    final prefs = await SharedPreferences.getInstance();
    final key = 'preview.downsync.${project.id}.$locality';
    final lastSyncedTime = prefs.getInt(key);
    final startedAt = DateTime.now().millisecondsSinceEpoch;

    var offset = 0;
    var total = 1;
    while (offset < total) {
      final res = await dio.post<dynamic>(
        path,
        queryParameters: {
          'offset': offset,
          'limit': batchSize,
          'tenantId': account.tenantId,
          'includeDeleted': true,
        },
        data: {
          'DownsyncCriteria': {
            'locality': locality,
            'projectId': project.id,
            'offset': offset,
            'limit': batchSize,
            'tenantId': account.tenantId,
            'isDeleted': true,
            if (lastSyncedTime != null) 'lastSyncedTime': lastSyncedTime,
          },
        },
      );
      final downsync = res.data?['Downsync'];
      if (downsync is! Map<String, dynamic>) {
        throw StateError('Unexpected download response');
      }
      total = (downsync['DownsyncCriteria']?['totalCount'] as num?)?.toInt() ?? 0;
      // Write the sections the preview has a repository for; the mapper
      // throws on any other (e.g. UserActions, FaceAuthEvents).
      final types = locals.map((r) => r.type).toSet();
      final writable = <String, dynamic>{};
      for (final e in downsync.entries) {
        if (e.key == 'DownsyncCriteria') continue;
        DataModelType? type;
        try {
          type = DataModels.getDataModelForEntityName(e.key);
        } catch (_) {}
        if (type != null && types.contains(type)) {
          writable[e.key] = e.value;
        } else if (e.value is List && (e.value as List).isNotEmpty) {
          debugPrint('PreviewSync: skipped ${(e.value as List).length} ${e.key}');
        }
      }
      await SyncServiceSingleton().entityMapper?.writeToEntityDB(writable, locals);
      offset += batchSize;
      onProgress?.call(offset > total ? total : offset, total);
      debugPrint('PreviewSync: downloaded ${offset > total ? total : offset}/$total');
    }
    await prefs.setInt(key, startedAt);
    return total;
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
    final actions = (await actionMap(account))[DataModelType.uniqueId];
    if (actions == null) {
      throw StateError('No beneficiary ID service in the service registry');
    }
    final remote = UniqueIdPoolRemoteRepository(account.api(), actionMap: actions);
    final local = context
        .read<LocalRepository<UniqueIdPoolModel, UniqueIdPoolSearchModel>>();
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
