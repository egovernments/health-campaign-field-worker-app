// The app's beneficiary download after boundary selection
// (ProjectBeneficiariesDownSyncBloc): download settings, bandwidth-based
// batch size, per-boundary counts and the batched, resumable download.
import 'package:collection/collection.dart';
import 'package:digit_data_model/data_model.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_form/survey_form.dart' show ServiceLocalRepository, ServiceOpLogManager;
import 'package:sync_service/sync_service_lib.dart';

import 'package:flow_preview/src/data/repositories.dart' show PreviewIsar;

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/sync/upload/preview_sync.dart';

class BeneficiaryDownsync {
  BeneficiaryDownsync._();

  /// The beneficiary repositories the download writes to (app:
  /// ProjectBeneficiariesDownSyncBloc).
  static List<LocalRepository> _beneficiaryRepositories(BuildContext context) => [
        ...PreviewSync.localRepositories(context).where((r) =>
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
      settings(DigitAccount account) async {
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
  static Future<int> batchSize(DigitAccount account) async {
    final s = await settings(account);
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

  /// The download sections the preview stores, by their response name
  /// (DataModels.getDataModelForEntityName, without its fallback).
  static const _sections = {
    'Households': DataModelType.household,
    'HouseholdMembers': DataModelType.householdMember,
    'Individuals': DataModelType.individual,
    'ProjectBeneficiaries': DataModelType.projectBeneficiary,
    'Tasks': DataModelType.task,
    'SideEffects': DataModelType.sideEffect,
    'Referrals': DataModelType.referral,
    'HFReferrals': DataModelType.hFReferral,
    'Services': DataModelType.service,
  };

  /// Largest batch the browser download writes at once (see [download]).
  static const _maxWebBatchSize = 50;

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
    final path = (await PreviewSync.actionMap(account))[DataModelType.downsync]
        ?[ApiOperation.search];
    if (path == null) {
      throw StateError('No downsync path in the service registry');
    }
    return path;
  }

  /// How many records each boundary has to download (new or changed since
  /// its last download), as the app's DownSyncAllBoundariesEvent: a call with
  /// limit 0 per boundary. Boundaries with nothing are left out.
  static Future<Map<String, int>> counts(
      DigitAccount account, List<String> localities) async {
    if (!account.signedIn || account.project == null) {
      throw StateError('Sign in and choose a project first');
    }
    PreviewSync.configure(tenantId: account.tenantId);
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
  static Future<void> download(
    BuildContext context,
    DigitAccount account,
    Map<String, int> counts, {
    required int batchSize,
    void Function(int index, String locality, int done, int total)?
        onProgress,
  }) async {
    // Read before any await: the page may close while the download runs.
    final locals = _beneficiaryRepositories(context);
    PreviewSync.configure(tenantId: account.tenantId);
    final path = await _downsyncPath(account);
    final types = locals.map((r) => r.type).toSet();
    final prefs = await SharedPreferences.getInstance();
    // SQLite runs on the page's own thread in the browser, so a large batch
    // freezes the page while it is written. Keep batches small.
    batchSize = batchSize.clamp(1, _maxWebBatchSize);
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
        // Write the sections the preview has a repository for. Any other
        // name (e.g. UserActions, FaceAuthEvents) must be left out: the
        // mapper sends unknown names to the household member repository.
        final writable = <String, dynamic>{};
        for (final s in res.entries) {
          if (s.key == 'DownsyncCriteria') continue;
          final type = _sections[s.key];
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
        // Let the page draw the progress and handle input between batches.
        await WidgetsBinding.instance.endOfFrame;
      }
      await prefs.setString(
          key, jsonEncode({'offset': 0, 'lastSyncedTime': startedAt}));
    }
  }
}
