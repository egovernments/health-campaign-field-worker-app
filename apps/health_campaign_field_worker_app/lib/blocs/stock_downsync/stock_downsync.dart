import 'dart:async';

import 'package:digit_data_model/data/repositories/package_repository/remote/stock.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/user_action.dart';
import 'package:disk_space_update/disk_space_update.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:transit_post/data/repositories/local/user_action.dart';
import 'package:transit_post/data/repositories/remote/user_action.dart';

import '../../data/local_store/no_sql/schema/app_configuration.dart';
import '../../data/local_store/secure_store/secure_store.dart';
import '../../data/repositories/remote/bandwidth_check.dart';
import 'package:hcm_custom_widgets/hcm_custom_widgets.dart';
import '../../models/downsync/downsync.dart';
import '../../models/entities/roles_type.dart';
import '../../utils/background_service.dart';

part 'stock_downsync.freezed.dart';

typedef StockDownSyncEmitter = Emitter<StockDownSyncState>;

class StockDownSyncBloc extends Bloc<StockDownSyncEvent, StockDownSyncState> {
  final LocalSecureStore localSecureStore;

  final LocalRepository<ProjectFacilityModel, ProjectFacilitySearchModel>
      projectFacilityLocalRepository;

  final LocalRepository<FacilityModel, FacilitySearchModel>
      facilityLocalRepository;

  final RemoteRepository<StockModel, StockSearchModel> stockRemoteRepository;

  final LocalRepository<StockModel, StockSearchModel> stockLocalRepository;

  final LocalRepository<ProjectResourceModel, ProjectResourceSearchModel>
      projectResourceLocalRepository;

  final BandwidthCheckRepository bandwidthCheckRepository;

  final LocalRepository<DownsyncModel, DownsyncSearchModel>
      downSyncLocalRepository;

  final UserActionRemoteRepository userActionRemoteRepository;

  final UserActionLocalRepository userActionLocalRepository;

  static const String _rejectedStatus = 'REJECTED';
  static const String _dispatchedTransaction = 'DISPATCHED';

  StockDownSyncBloc({
    required this.localSecureStore,
    required this.projectFacilityLocalRepository,
    required this.facilityLocalRepository,
    required this.stockRemoteRepository,
    required this.stockLocalRepository,
    required this.projectResourceLocalRepository,
    required this.bandwidthCheckRepository,
    required this.downSyncLocalRepository,
    required this.userActionRemoteRepository,
    required this.userActionLocalRepository,
  }) : super(const StockDownSyncState._()) {
    on(_handleGetBatchSize);
    on(_handleCheckTotalCount);
    on(_handleDownSyncStock);
    on(_handleResetState);
  }

  /// Build the StockSearchModel based on user role
  Future<StockSearchModel?> _buildStockSearchModel(ProjectModel project) async {
    final userObject = await localSecureStore.userRequestModel;
    final userRoles = userObject!.roles.map((e) => e.code);

    final projectFacilities = await projectFacilityLocalRepository.search(
      ProjectFacilitySearchModel(projectId: [project.id]),
    );

    // Filter to only include facilities where facilityLevel is 'current'
    final currentFacilities = projectFacilities.where((pf) {
      final facilityLevel = pf.additionalFields?.fields
          .where((f) => f.key == 'facilityLevel')
          .firstOrNull
          ?.value;
      return facilityLevel == null || facilityLevel == 'current';
    }).toList();

    final projectResources = await projectResourceLocalRepository.search(
      ProjectResourceSearchModel(projectId: [project.id]),
    );
    final productVariantIds = projectResources
        .map((pr) => pr.resource.productVariantId)
        .whereType<String>()
        .toSet()
        .toList();

    List<String> receiverIds = [];

    if (userRoles.contains(RolesType.healthFacilitySupervisor.toValue())) {
      receiverIds = currentFacilities.map((e) => e.facilityId).toList();
    } else if (userRoles.contains(RolesType.warehouseManager.toValue())) {
      receiverIds = currentFacilities.map((e) => e.facilityId).toList();
    } else if (userRoles.contains(RolesType.communityDistributor.toValue()) ||
        userRoles.contains(RolesType.distributor.toValue())) {
      receiverIds = [userObject.uuid];
    }

    if (receiverIds.isEmpty) return null;

    return StockSearchModel(
      receiverId: receiverIds.first,
      senderId: receiverIds.first,
      campaignNumber: project.referenceID,
    );
  }

  FutureOr<void> _handleResetState(
    StockDownSyncResetStateEvent event,
    StockDownSyncEmitter emit,
  ) async {
    emit(const StockDownSyncState.resetState());
  }

  FutureOr<void> _handleGetBatchSize(
    StockDownSyncGetBatchSizeEvent event,
    StockDownSyncEmitter emit,
  ) async {
    try {
      emit(const StockDownSyncState.resetState());
      emit(const StockDownSyncState.loading(false));

      final double speed = await bandwidthCheckRepository.pingBandwidthCheck(
        bandWidthCheckModel: null,
      );
      int configuredBatchSize = getBatchSizeToBandwidth(
        speed,
        event.appConfiguration,
        isDownSync: true,
      );
      emit(StockDownSyncState.getBatchSize(
        configuredBatchSize,
        event.projectModel,
      ));
    } catch (e) {
      emit(const StockDownSyncState.resetState());
      emit(const StockDownSyncState.totalCountCheckFailed());
    }
  }

  String _getLocalityKey(String projectId) => 'stock_$projectId';

  FutureOr<void> _handleCheckTotalCount(
    StockDownSyncCheckTotalCountEvent event,
    StockDownSyncEmitter emit,
  ) async {
    emit(const StockDownSyncState.loading(true));
    try {
      final stockSearchModel = await _buildStockSearchModel(event.projectModel);

      if (stockSearchModel == null) {
        emit(const StockDownSyncState.dataFound(0, 0, 0, null));
        return;
      }

      // Check existing downsync data for stock
      final existingDownSyncData =
          await downSyncLocalRepository.search(DownsyncSearchModel(
        locality: _getLocalityKey(event.projectModel.id),
      ));

      int? lastSyncedTime = existingDownSyncData.isEmpty
          ? null
          : existingDownSyncData.first.lastSyncedTime;

      // Always start from offset 0 for total count check since
      // lastChangedSince already scopes the query to new/modified records
      final totalCount = await (stockRemoteRepository as StockRemoteRepository)
          .fetchTotalCount(
        stockSearchModel,
        offSet: 0,
        lastSyncedTime: lastSyncedTime,
        includeOnlyUpdatedByOthers: true,
      );

      // No new stock rows to pull means the download handler (which owns
      // the balance downsync + overstatement heal) never runs — refresh and
      // heal the balance rows here so a plain "Sync Stock Data" tap still
      // corrects balances written by pre-fix app versions.
      if (totalCount == 0) {
        await downSyncStockBalances(
          event.projectModel.id,
          projectReferenceID: event.projectModel.referenceID,
        );
      }

      emit(StockDownSyncState.dataFound(
        totalCount,
        event.batchSize,
        0,
        lastSyncedTime,
      ));
    } catch (e) {
      emit(const StockDownSyncState.resetState());
      emit(const StockDownSyncState.totalCountCheckFailed());
    }
  }

  FutureOr<void> _handleDownSyncStock(
    StockDownSyncDownloadEvent event,
    StockDownSyncEmitter emit,
  ) async {
    emit(const StockDownSyncState.loading(true));
    double? diskSpace = 0;
    diskSpace = await DiskSpace.getFreeDiskSpace;

    if ((diskSpace ?? 0) * 1000 < (event.initialServerCount * 150 * 2)) {
      emit(const StockDownSyncState.insufficientStorage());
    } else {
      try {
        final stockSearchModel =
            await _buildStockSearchModel(event.projectModel);

        if (stockSearchModel == null) {
          emit(const StockDownSyncState.failed());
          return;
        }

        final localityKey = _getLocalityKey(event.projectModel.id);

        // Check existing downsync data for stock
        final existingDownSyncData =
            await downSyncLocalRepository.search(DownsyncSearchModel(
          locality: localityKey,
        ));

        int? lastSyncedTime = existingDownSyncData.isEmpty
            ? null
            : existingDownSyncData.first.lastSyncedTime;

        // Create initial downsync record if not exists
        if (existingDownSyncData.isEmpty) {
          await downSyncLocalRepository.create(DownsyncModel(
            offset: 0,
            limit: event.batchSize,
            lastSyncedTime: lastSyncedTime,
            totalCount: 0,
            locality: localityKey,
          ));
        }

        int totalCount = event.initialServerCount;
        int syncedCount = 0;
        final downsyncedStocks = <String, StockModel>{};

        emit(StockDownSyncState.inProgress(syncedCount, totalCount));

        // Fetch stock entries in batches to allow progress updates
        while (syncedCount < totalCount) {
          final stockEntries = await stockRemoteRepository.search(
            stockSearchModel,
            offSet: 0,
            limit: event.batchSize,
            lastSyncedTime: lastSyncedTime,
            includeOnlyUpdatedByOthers:true,
          );

          if (stockEntries.isEmpty) break;

          await stockLocalRepository.bulkCreate(stockEntries);
          for (final stock in stockEntries) {
            downsyncedStocks[stock.clientReferenceId] = stock;
          }

          syncedCount += stockEntries.length;

          // Update downsync record, keep offset 0, update lastSyncedTime
          await downSyncLocalRepository.update(DownsyncModel(
            offset: 0,
            limit: event.batchSize,
            lastSyncedTime: DateTime.now().millisecondsSinceEpoch,
            totalCount: totalCount,
            locality: localityKey,
          ));

          emit(StockDownSyncState.inProgress(syncedCount, totalCount));
        }

        // After stock download, downsync stock balance user actions
        await downSyncStockBalances(
          event.projectModel.id,
          projectReferenceID: event.projectModel.referenceID,
        );
        await _reconcileRejectedOutgoingStocks(
          projectId: event.projectModel.id,
          projectReferenceID: event.projectModel.referenceID,
          stockEntries: downsyncedStocks.values.toList(),
        );

        emit(StockDownSyncState.success(syncedCount, totalCount));
      } catch (e) {
        emit(const StockDownSyncState.failed());
      }
    }
  }

  /// Fetches stock balance UserAction records from the server
  /// using balance keys (stock_balance_{facilityId}_{productVariantId})
  /// and creates or updates them locally.
  Future<void> downSyncStockBalances(
    String projectId, {
    String? projectReferenceID,
  }) async {
    try {
      final userObject = await localSecureStore.userRequestModel;
      final userRoles = userObject?.roles.map((e) => e.code) ?? [];
      final isDistributor =
          userRoles.contains(RolesType.distributor.toValue()) ||
              userRoles.contains(RolesType.communityDistributor.toValue());

      final projectFacilities = await projectFacilityLocalRepository.search(
        ProjectFacilitySearchModel(projectId: [projectId]),
      );

      final projectResources = await projectResourceLocalRepository.search(
        ProjectResourceSearchModel(projectId: [projectId]),
      );

      final currentFacilities = projectFacilities.where((pf) {
        final facilityLevel = pf.additionalFields?.fields
            .where((f) => f.key == 'facilityLevel')
            .firstOrNull
            ?.value;
        return facilityLevel == null || facilityLevel == 'current';
      }).toList();

      List<String> facilityIds;
      if (isDistributor) {
        facilityIds = [userObject?.uuid ?? ''];
      } else {
        facilityIds = currentFacilities
            .map((e) => e.facilityId)
            .whereType<String>()
            .toSet()
            .toList();
      }

      final productVariantIds = projectResources
          .map((pr) => pr.resource.productVariantId)
          .whereType<String>()
          .toSet()
          .toList();

      if (facilityIds.isEmpty ||
          productVariantIds.isEmpty ||
          facilityIds.first.isEmpty) return;

      // Build balance keys for all facility × product variant combinations.
      // Includes the active compact shape, the intermediate readable shape
      // (pre-compaction, post-suffix), and the legacy shape (pre-suffix) so
      // server rows written by any prior version are not missed during
      // downsync.
      // projectReferenceID is passed explicitly: this code path runs during
      // project bloc startup, before FlowBuilderSingleton().selectedProject
      // is populated, so the singleton fallback would yield an empty suffix
      // and silently degrade the new-shape key to the legacy shape.
      final balanceKeys = <String>{};
      for (final facilityId in facilityIds) {
        for (final productVariantId in productVariantIds) {
          balanceKeys.add(generateBalanceKey(
            facilityId,
            productVariantId,
            projectReferenceID: projectReferenceID,
          ));
          balanceKeys.add(readableBalanceKey(
            facilityId,
            productVariantId,
            projectReferenceID: projectReferenceID,
          ));
          balanceKeys
              .add(legacyBalanceKey(facilityId, productVariantId));
        }
      }

      // Fetch from server
      final remoteBalances = await userActionRemoteRepository.search(
        UserActionSearchModel(clientReferenceId: balanceKeys.toList()),
      );

      if (remoteBalances.isEmpty) {
        await _healOverstatedBalances(
          facilityIds: facilityIds,
          productVariantIds: productVariantIds,
          projectId: projectId,
          isDistributor: isDistributor,
          projectReferenceID: projectReferenceID,
        );
        return;
      }

      // For each fetched balance, create or update locally
      for (final remoteBalance in remoteBalances) {
        final existing = await userActionLocalRepository.search(
          UserActionSearchModel(
            clientReferenceId: [remoteBalance.clientReferenceId],
          ),
        );

        if (existing.isNotEmpty) {
          final localRow = existing.first;
          if (localRow.isSync != true) {
            // Local has a pending (unsynced) balance — usually a fresh
            // post-transaction value the user just produced. Two things must
            // happen:
            //  1. Do NOT overwrite the local balance — that would revert the
            //     user's transactions to the stale server value.
            //  2. Adopt the server's `id` and `rowVersion` so the queued
            //     upsync op becomes an UPDATE rather than a CREATE — without
            //     this, the upsync collides with the existing server row at
            //     the same clientReferenceId, the local change never reaches
            //     the server, and a permanent local/server drift remains.
            //
            // The local balance, timestamp, and isSync=false are preserved
            // so the upsync pipeline still picks up the row.
            if (localRow.id != remoteBalance.id ||
                localRow.rowVersion != remoteBalance.rowVersion) {
              await userActionLocalRepository.update(
                localRow.copyWith(
                  id: remoteBalance.id,
                  rowVersion: remoteBalance.rowVersion,
                ),
                createOpLog: false,
              );
            }
            continue;
          }

          await userActionLocalRepository.update(
            remoteBalance,
            createOpLog: false,
          );
        } else {
          await userActionLocalRepository.create(
            remoteBalance,
            createOpLog: false,
          );
        }
      }

      await _healOverstatedBalances(
        facilityIds: facilityIds,
        productVariantIds: productVariantIds,
        projectId: projectId,
        isDistributor: isDistributor,
        projectReferenceID: projectReferenceID,
      );
    } catch (e) {
      debugPrint('Stock balance downsync error: $e');
    }
  }

  /// Clamps stored STOCK_BALANCE rows that exceed the stock-derived ceiling.
  ///
  /// A stored balance can only sit at or below the stock-in-hand computed
  /// from the local StockModel rows: deliveries and partial use subtract from
  /// it, and nothing raises it outside a stock transaction (which itself
  /// lands as a StockModel row first). A stored value above that ceiling is
  /// therefore an artifact of the historical double-count — an inbound
  /// `DISPATCHED + status=ACCEPTED` row summed next to its own RECEIVED row —
  /// written by app versions that predate
  /// [StockCalculationUtils.claimedInboundDispatchRefs]. Rewrite it to the
  /// ceiling with an op-log entry so the correction also reaches the server
  /// on the next upsync.
  Future<void> _healOverstatedBalances({
    required List<String> facilityIds,
    required List<String> productVariantIds,
    required String projectId,
    required bool isDistributor,
    String? projectReferenceID,
  }) async {
    for (final facilityId in facilityIds) {
      final received = await stockLocalRepository.search(
        StockSearchModel(receiverId: facilityId, referenceId: projectId),
      );
      final sent = await stockLocalRepository.search(
        StockSearchModel(senderId: facilityId, referenceId: projectId),
      );
      final byRef = <String, StockModel>{};
      for (final s in received) {
        byRef[s.clientReferenceId] = s;
      }
      for (final s in sent) {
        byRef[s.clientReferenceId] = s;
      }
      final stocks = byRef.values.toList();
      if (stocks.isEmpty) continue;

      for (final productVariantId in productVariantIds) {
        final key = generateBalanceKey(
          facilityId,
          productVariantId,
          projectReferenceID: projectReferenceID,
        );
        final rows = await userActionLocalRepository.search(
          UserActionSearchModel(clientReferenceId: [key]),
        );
        if (rows.isEmpty) continue;
        final row = rows.first;

        final fields = row.additionalFields?.fields;
        if (fields == null) continue;
        String? storedStr;
        for (final f in fields) {
          if (f.key == 'balance') {
            storedStr = f.value?.toString();
            break;
          }
        }
        final stored = double.tryParse(storedStr ?? '');
        if (stored == null) continue;

        final ceiling = StockCalculationUtils.getStockBalance(
          stockList: stocks,
          facilityId: facilityId,
          productId: productVariantId,
          isDistributor: isDistributor,
        );
        if (stored <= ceiling) continue;

        final updatedFields = [
          for (final f in fields)
            if (f.key == 'balance')
              AdditionalField('balance', ceiling.toString())
            else
              f,
        ];
        await userActionLocalRepository.update(
          row.copyWith(
            isSync: false,
            additionalFields: UserActionAdditionalFields(
              version: row.additionalFields?.version ?? 1,
              fields: updatedFields,
            ),
          ),
        );
        debugPrint(
          'STOCK_BALANCE heal: $key clamped $stored -> $ceiling',
        );
      }
    }
  }

  Future<void> _reconcileRejectedOutgoingStocks({
    required String projectId,
    required List<StockModel> stockEntries,
    String? projectReferenceID,
  }) async {
    if (stockEntries.isEmpty) return;

    try {
      final userObject = await localSecureStore.userRequestModel;
      final userRoles = userObject?.roles.map((e) => e.code) ?? [];
      final isDistributor =
          userRoles.contains(RolesType.distributor.toValue()) ||
              userRoles.contains(RolesType.communityDistributor.toValue());

      final projectFacilities = await projectFacilityLocalRepository.search(
        ProjectFacilitySearchModel(projectId: [projectId]),
      );

      final currentFacilities = projectFacilities.where((pf) {
        final facilityLevel = pf.additionalFields?.fields
            .where((f) => f.key == 'facilityLevel')
            .firstOrNull
            ?.value;
        return facilityLevel == null || facilityLevel == 'current';
      }).toList();

      final facilityIds = isDistributor
          ? {userObject?.uuid ?? ''}
          : currentFacilities
              .map((e) => e.facilityId)
              .whereType<String>()
              .toSet();

      facilityIds.removeWhere((element) => element.isEmpty);
      if (facilityIds.isEmpty) return;

      // Accumulator keyed by "<senderId>|<productVariantId>" so the increase
      // path can look up both the new and legacy balance row shapes from the
      // same (facility, productVariant) pair. The `|` separator is safe
      // because neither id contains it.
      final rejectedDeltas = <String, double>{};

      for (final stock in stockEntries) {
        final senderId = stock.senderId;
        final productVariantId = stock.productVariantId;
        final status = _getAdditionalFieldValue(stock, 'status');
        final transactionType = stock.transactionType?.toUpperCase() ?? '';

        if (senderId == null ||
            productVariantId == null ||
            !facilityIds.contains(senderId) ||
            transactionType != _dispatchedTransaction ||
            status != _rejectedStatus) {
          continue;
        }

        final quantity = double.tryParse(stock.quantity ?? '0') ?? 0;
        if (quantity <= 0) continue;

        final pairKey = '$senderId|$productVariantId';
        rejectedDeltas[pairKey] = (rejectedDeltas[pairKey] ?? 0) + quantity;
      }

      for (final entry in rejectedDeltas.entries) {
        final parts = entry.key.split('|');
        await _increaseBalance(
          parts[0],
          parts[1],
          entry.value,
          projectReferenceID: projectReferenceID,
        );
      }
    } catch (e) {
      debugPrint('Rejected stock balance reconciliation error: $e');
    }
  }

  /// Applies a positive delta to the (facility, productVariant) balance row.
  /// Looks up the new campaign-suffixed key first; if no row exists, falls
  /// back to the legacy key shape so a downsync that lands before the user
  /// has triggered the copy-on-first-touch migration still updates the
  /// correct row.
  Future<void> _increaseBalance(
    String facilityId,
    String productVariantId,
    double quantity, {
    String? projectReferenceID,
  }) async {
    if (quantity <= 0) return;

    final newKey = generateBalanceKey(
      facilityId,
      productVariantId,
      projectReferenceID: projectReferenceID,
    );
    var existing = await userActionLocalRepository.search(
      UserActionSearchModel(clientReferenceId: [newKey]),
    );

    if (existing.isEmpty) {
      final oldKey = legacyBalanceKey(facilityId, productVariantId);
      if (oldKey != newKey) {
        existing = await userActionLocalRepository.search(
          UserActionSearchModel(clientReferenceId: [oldKey]),
        );
      }
    }

    if (existing.isEmpty) return;

    final balanceAction = existing.first;
    final balanceFieldIndex = balanceAction.additionalFields?.fields
            ?.indexWhere((field) => field.key == 'balance') ??
        -1;

    if (balanceFieldIndex < 0) return;

    final currentBalance = double.tryParse(
          balanceAction.additionalFields?.fields?[balanceFieldIndex].value ??
              '0',
        ) ??
        0;

    final updatedFields = List<AdditionalField>.from(
        balanceAction.additionalFields?.fields ?? []);
    updatedFields[balanceFieldIndex] = AdditionalField(
      'balance',
      (currentBalance + quantity).toString(),
    );

    await userActionLocalRepository.update(
      balanceAction.copyWith(
        timestamp: DateTime.now().millisecondsSinceEpoch,
        additionalFields: UserActionAdditionalFields(
          version: balanceAction.additionalFields?.version ?? 1,
          fields: updatedFields,
        ),
      ),
      createOpLog: false,
    );
  }

  String _getAdditionalFieldValue(StockModel stock, String key) {
    final fields = stock.additionalFields?.fields;
    if (fields == null) return '';
    for (final field in fields) {
      if (field.key == key) {
        return field.value?.toString().toUpperCase() ?? '';
      }
    }
    return '';
  }
}

@freezed
class StockDownSyncEvent with _$StockDownSyncEvent {
  const factory StockDownSyncEvent.getBatchSize({
    required List<AppConfiguration> appConfiguration,
    required ProjectModel projectModel,
  }) = StockDownSyncGetBatchSizeEvent;

  const factory StockDownSyncEvent.checkTotalCount({
    required ProjectModel projectModel,
    required int batchSize,
  }) = StockDownSyncCheckTotalCountEvent;

  const factory StockDownSyncEvent.downloadStock({
    required ProjectModel projectModel,
    required int batchSize,
    required int initialServerCount,
  }) = StockDownSyncDownloadEvent;

  const factory StockDownSyncEvent.resetState() = StockDownSyncResetStateEvent;
}

@freezed
class StockDownSyncState with _$StockDownSyncState {
  const StockDownSyncState._();

  const factory StockDownSyncState.loading(bool isPop) =
      _StockDownSyncLoadingState;

  const factory StockDownSyncState.getBatchSize(
    int batchSize,
    ProjectModel projectModel,
  ) = _StockDownSyncGetBatchSizeState;

  const factory StockDownSyncState.dataFound(
    int initialServerCount,
    int batchSize,
    int offset,
    int? lastSyncedTime,
  ) = _StockDownSyncDataFoundState;

  const factory StockDownSyncState.inProgress(
    int syncedCount,
    int totalCount,
  ) = _StockDownSyncInProgressState;

  const factory StockDownSyncState.success(
    int syncedCount,
    int totalCount,
  ) = _StockDownSyncSuccessState;

  const factory StockDownSyncState.failed() = _StockDownSyncFailureState;

  const factory StockDownSyncState.insufficientStorage() =
      _StockDownSyncInsufficientStorageState;

  const factory StockDownSyncState.totalCountCheckFailed() =
      _StockDownSyncCountCheckFailedState;

  const factory StockDownSyncState.resetState() = _StockDownSyncResetState;
}
