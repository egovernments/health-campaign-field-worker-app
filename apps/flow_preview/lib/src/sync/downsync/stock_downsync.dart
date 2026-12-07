// The app's stock download (blocs/stock_downsync/stock_downsync.dart,
// StockDownSyncBloc): stock entries received by the user's facilities (or by
// the user, for a distributor) and changed by others since the last download.
import 'package:digit_data_model/data/repositories/package_repository/remote/stock.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/user_action.dart';
import 'package:flutter/widgets.dart';
import 'package:hcm_custom_widgets/hcm_custom_widgets.dart'
    show generateBalanceKey, readableBalanceKey, legacyBalanceKey;
import 'package:transit_post/data/repositories/local/user_action.dart';
import 'package:transit_post/data/repositories/remote/user_action.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/sync/upload/preview_sync.dart';

/// What a stock download needs from the device, read once from the widget
/// tree before any await.
class StockDownsyncStores {
  final LocalRepository<StockModel, StockSearchModel> stock;
  final LocalRepository<ProjectFacilityModel, ProjectFacilitySearchModel>
      projectFacilities;
  final LocalRepository<ProjectResourceModel, ProjectResourceSearchModel>
      projectResources;
  final UserActionLocalRepository userActions;

  StockDownsyncStores.of(BuildContext context)
      : stock = context.read<LocalRepository<StockModel, StockSearchModel>>(),
        projectFacilities = context.read<
            LocalRepository<ProjectFacilityModel,
                ProjectFacilitySearchModel>>(),
        projectResources = context.read<
            LocalRepository<ProjectResourceModel,
                ProjectResourceSearchModel>>(),
        userActions = context.read<UserActionLocalRepository>();
}

class StockDownsync {
  StockDownsync._();

  static const _facilityRoles = {
    'HEALTH_FACILITY_SUPERVISOR',
    'WAREHOUSE_MANAGER',
  };
  static const _distributorRoles = {'DISTRIBUTOR', 'COMMUNITY_DISTRIBUTOR'};

  /// Whether the user has a role the app downloads stock for. Other roles
  /// get "no data", as in the app.
  static bool hasStockRole(DigitAccount account) => account.roles.any((r) =>
      _facilityRoles.contains(r['code']) ||
      _distributorRoles.contains(r['code']));

  static String _key(DigitAccount account) =>
      'preview.stockDownsync.${account.project?.id}';

  /// The app's _buildStockSearchModel: received by the first of the
  /// project's current facilities (supervisor, warehouse manager) or by the
  /// user (distributor), in this campaign. Null when there is no receiver.
  static Future<StockSearchModel?> _searchModel(
      DigitAccount account, StockDownsyncStores stores) async {
    final project = account.project!;
    final codes = account.roles.map((r) => r['code']).toSet();
    List<String> receiverIds = const [];
    if (codes.any(_facilityRoles.contains)) {
      final facilities = await stores.projectFacilities
          .search(ProjectFacilitySearchModel(projectId: [project.id]));
      receiverIds = [
        for (final pf in facilities)
          if (_isCurrent(pf)) pf.facilityId,
      ];
    } else if (codes.any(_distributorRoles.contains) &&
        account.userUuid != null) {
      receiverIds = [account.userUuid!];
    }
    if (receiverIds.isEmpty) return null;
    return StockSearchModel(
      receiverId: receiverIds.first,
      senderId: receiverIds.first,
      campaignNumber: project.referenceID,
    );
  }

  /// Facilities with no facilityLevel, or facilityLevel "current".
  static bool _isCurrent(ProjectFacilityModel pf) {
    final level = pf.additionalFields?.fields
        .where((f) => f.key == 'facilityLevel')
        .firstOrNull
        ?.value;
    return level == null || level == 'current';
  }

  static Future<StockRemoteRepository> _remote(DigitAccount account) async {
    PreviewSync.configure(tenantId: account.tenantId);
    final actions = (await PreviewSync.actionMap(account))[DataModelType.stock];
    if (actions == null) {
      throw StateError('No stock service in the service registry');
    }
    return StockRemoteRepository(account.api(), actionMap: actions);
  }

  static Future<int?> _lastSyncedTime(DigitAccount account) async =>
      (await SharedPreferences.getInstance()).getInt(_key(account));

  /// How many stock entries there are to download (the app's
  /// StockDownSyncCheckTotalCountEvent). 0 when the user has no receiver.
  static Future<int> count(
      DigitAccount account, StockDownsyncStores stores) async {
    if (!account.signedIn || account.project == null) {
      throw StateError('Sign in and choose a project first');
    }
    final query = await _searchModel(account, stores);
    if (query == null) return 0;
    final total = await (await _remote(account)).fetchTotalCount(
      query,
      offSet: 0,
      lastSyncedTime: await _lastSyncedTime(account),
      includeOnlyUpdatedByOthers: true,
    );
    // As the app: with no new stock the download never runs, so the
    // balances are refreshed here.
    if (total == 0) await downloadBalances(account, stores);
    return total;
  }

  /// The app's downSyncStockBalances: the STOCK_BALANCE UserAction rows of
  /// the user's facilities (or the distributor) for each of the project's
  /// products, under the current, readable and legacy keys. A local balance
  /// not yet uploaded keeps its value and takes the server's id and row
  /// version (so its upload updates); others are replaced by the server's.
  /// Nothing is queued for upload. (The app then also clamps balances older
  /// app versions overstated, uploading the fix; the preview does not
  /// change server data that way.) Failures are logged, as in the app.
  static Future<void> downloadBalances(
      DigitAccount account, StockDownsyncStores stores) async {
    try {
      final project = account.project!;
      final codes = account.roles.map((r) => r['code']).toSet();
      final isDistributor = codes.any(_distributorRoles.contains);
      final List<String> facilityIds;
      if (isDistributor) {
        facilityIds = [account.userUuid ?? ''];
      } else {
        final facilities = await stores.projectFacilities
            .search(ProjectFacilitySearchModel(projectId: [project.id]));
        facilityIds = {
          for (final pf in facilities)
            if (_isCurrent(pf)) pf.facilityId,
        }.toList();
      }
      final resources = await stores.projectResources
          .search(ProjectResourceSearchModel(projectId: [project.id]));
      final productVariantIds = {
        for (final r in resources) r.resource.productVariantId,
      }.toList();
      if (facilityIds.isEmpty ||
          facilityIds.first.isEmpty ||
          productVariantIds.isEmpty) {
        return;
      }
      final keys = <String>{
        for (final f in facilityIds)
          for (final p in productVariantIds) ...[
            generateBalanceKey(f, p, projectReferenceID: project.referenceID),
            readableBalanceKey(f, p, projectReferenceID: project.referenceID),
            legacyBalanceKey(f, p),
          ],
      };
      PreviewSync.configure(tenantId: account.tenantId);
      final actions =
          (await PreviewSync.actionMap(account))[DataModelType.userAction];
      if (actions == null) {
        debugPrint('StockDownsync: no user action service in the registry');
        return;
      }
      final remote =
          UserActionRemoteRepository(account.api(), actionMap: actions);
      final balances = await remote
          .search(UserActionSearchModel(clientReferenceId: keys.toList()));
      // One transaction: one storage write for every balance.
      await stores.userActions.sql.transaction(() async {
        for (final b in balances) {
          final existing = await stores.userActions.search(
              UserActionSearchModel(clientReferenceId: [b.clientReferenceId]));
          if (existing.isEmpty) {
            await stores.userActions.create(b, createOpLog: false);
            continue;
          }
          final local = existing.first;
          if (local.isSync != true) {
            if (local.id != b.id || local.rowVersion != b.rowVersion) {
              await stores.userActions.update(
                local.copyWith(id: b.id, rowVersion: b.rowVersion),
                createOpLog: false,
              );
            }
            continue;
          }
          await stores.userActions.update(b, createOpLog: false);
        }
      });
      debugPrint('StockDownsync: ${balances.length} stock balances');
    } catch (e) {
      debugPrint('StockDownsync: stock balance download failed: $e');
    }
  }

  /// Downloads the stock entries into the local stock table in batches (the
  /// app's StockDownSyncDownloadEvent), then records the start time so the
  /// next download fetches only changes. Returns how many were saved.
  static Future<int> download(
    DigitAccount account,
    StockDownsyncStores stores, {
    required int total,
    required int batchSize,
    void Function(int done, int total)? onProgress,
  }) async {
    final query = await _searchModel(account, stores);
    if (query == null) throw StateError('No stock receiver for this user');
    final remote = await _remote(account);
    final lastSyncedTime = await _lastSyncedTime(account);
    final startedAt = DateTime.now().millisecondsSinceEpoch;
    var done = 0;
    onProgress?.call(done, total);
    while (done < total) {
      // Pages by offset. (The app asks for offset 0 every time, which
      // returns the same first page again when there is more than a batch.)
      final entries = await remote.search(
        query,
        offSet: done,
        limit: batchSize,
        lastSyncedTime: lastSyncedTime,
        includeOnlyUpdatedByOthers: true,
      );
      if (entries.isEmpty) break;
      await stores.stock.bulkCreate(entries);
      done += entries.length;
      onProgress?.call(done > total ? total : done, total);
      debugPrint('StockDownsync: $done/$total');
      // Let the page draw the progress between batches (SQLite runs on the
      // page's own thread in the browser).
      await WidgetsBinding.instance.endOfFrame;
    }
    await (await SharedPreferences.getInstance())
        .setInt(_key(account), startedAt);
    // As the app: the balances after the stock.
    await downloadBalances(account, stores);
    return done;
  }
}
