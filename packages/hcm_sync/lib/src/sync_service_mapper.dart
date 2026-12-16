import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/attendance_log.dart';
import 'package:digit_data_model/models/entities/face_auth_event.dart';
import 'package:digit_data_model/models/entities/hf_referral.dart';
import 'package:digit_data_model/models/entities/user_action.dart';
import 'package:digit_flow_builder/utils/utils.dart';
import 'package:survey_form/models/entities/service.dart';
import 'package:sync_service/data/repositories/sync/remote_type.dart';
import 'package:sync_service/data/sync_entity_mapper_listener.dart';
import 'package:sync_service/utils/utils.dart' as sync_utils;


class SyncServiceMapper extends SyncEntityMapperListener {
  /// Tenant for searches that need one (attendance logs). Defaults to the
  /// flow builder's tenant.
  final String? tenantId;

  SyncServiceMapper({this.tenantId});

  @override
  FutureOr<void> writeToEntityDB(
    Map<String, dynamic> response,
    List<LocalRepository> localRepositories,
  ) async {
    try {
      for (int i = 0; i <= response.keys.length - 1; i++) {
        if (response.keys.elementAt(i) != 'DownsyncCriteria') {
          final local = RepositoryType.getLocalForType(
            DataModels.getDataModelForEntityName(response.keys.elementAt(i)),
            localRepositories,
          );
          final List<dynamic> entityResponse =
              response[response.keys.elementAt(i)] ?? [];

          final entityList =
              entityResponse.whereType<Map<String, dynamic>>().toList();

          var key = response.keys.elementAt(i);
          // Awaited, so a caller (e.g. a batched download) knows the
          // records are stored before it saves its offset or fetches more.
          // A section that cannot be stored is logged and skipped, as it was
          // when these writes were not awaited: names with no repository of
          // their own (e.g. UserActions) map to the household member one.
          try {
            await createDbRecords(local, entityList, key);
          } catch (e, s) {
            debugPrint('SyncServiceMapper: could not save $key: $e\n$s');
          }
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> createDbRecords(LocalRepository<EntityModel, EntitySearchModel> local,
      List<Map<String, dynamic>> entityList, String key) async {
    switch (key) {
      case "Individuals":
        final entity = entityList
            .map((e) => IndividualModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "Households":
        final entity = entityList
            .map((e) => HouseholdModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "HouseholdMembers":
        final entity = entityList
            .map(
              (e) => HouseholdMemberModelMapper.fromJson(
                jsonEncode(e),
              ),
            )
            .toList();
        await local.bulkCreate(entity);
      case "ProjectBeneficiaries":
        final entity = entityList
            .map((e) => ProjectBeneficiaryModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "Tasks":
        final entity = entityList
            .map((e) => TaskModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "SideEffects":
        final entity = entityList
            .map((e) => SideEffectModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "Referrals":
        final entity = entityList
            .map((e) => ReferralModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "HFReferrals":
        final entity = entityList
            .map((e) => HFReferralModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "Services":
        final entity = entityList
            .map((e) => ServiceModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "UserActions":
        final entity = entityList
            .map((e) => UserActionModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "FaceAuthEvents":
        final entity = entityList
            .map((e) => FaceAuthEventModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      // Outside-household sites and their project links.
      case "Facilities":
        final entity = entityList
            .map((e) => FacilityModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      case "ProjectFacilities":
        final entity = entityList
            .map((e) => ProjectFacilityModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
      default:
        final entity = entityList
            .map((e) => EntityModelMapper.fromJson(jsonEncode(e)))
            .toList();
        await local.bulkCreate(entity);
    }
  }

  @override
  int getSyncCount(List<OpLog> opLogs) {
    int count = opLogs.where((element) {
      if (element.syncedDown == false && element.syncedUp == true) {
        switch (element.entityType) {
          case DataModelType.household:
          case DataModelType.individual:
          case DataModelType.householdMember:
          case DataModelType.projectBeneficiary:
          case DataModelType.task:
          case DataModelType.stock:
          case DataModelType.stockReconciliation:
          case DataModelType.sideEffect:
          case DataModelType.referral:
          case DataModelType.hFReferral:
          case DataModelType.attendance:
          case DataModelType.service:
          case DataModelType.faceAuthEvent:
          case DataModelType.facility:
          case DataModelType.projectFacility:
            // case DataModelType.userAction:
            return true;
          default:
            return false;
        }
      } else {
        switch (element.entityType) {
          case DataModelType.household:
          case DataModelType.individual:
          case DataModelType.householdMember:
          case DataModelType.projectBeneficiary:
          case DataModelType.task:
          case DataModelType.stock:
          case DataModelType.stockReconciliation:
          case DataModelType.service:
          case DataModelType.complaints:
          case DataModelType.sideEffect:
          case DataModelType.referral:
          case DataModelType.hFReferral:
          case DataModelType.attendance:
          case DataModelType.userLocation:
          case DataModelType.userAction:
          case DataModelType.faceAuthEvent:
          case DataModelType.facility:
          case DataModelType.projectFacility:
            return true;
          default:
            return false;
        }
      }
    }).length;

    return count;
  }

  @override
  Future<List<EntityModel>> syncDownEntityResponse(
      MapEntry<DataModelType, List<OpLogEntry<EntityModel>>> typeGroupedEntity,
      MapEntry<DataOperation, List<OpLogEntry<EntityModel>>>
          operationGroupedEntity,
      List<EntityModel> entities,
      RemoteRepository<EntityModel, EntitySearchModel> remote,
      LocalRepository<EntityModel, EntitySearchModel> local) async {
    List<EntityModel> responseEntities = [];
    const taskResourceIdKey = 'taskResourceId';
    const individualIdentifierIdKey = 'individualIdentifierId';
    const householdAddressIdKey = 'householdAddressId';
    const individualAddressIdKey = 'individualAddressId';
    const memberRelationshipIdKey = 'memberRelationshipId';
    const memberRelationshipSelfIdKey = 'memberRelationshipSelfId';
    const memberRelationshipRelativeIdKey = 'memberRelationshipRelativeId';
    const serviceAttributesIdKey = 'serviceAttributesId';

    // Report progress: searching for this entity type
    sync_utils.SyncServiceSingleton().reportProgress(sync_utils.SyncProgress(
      entityType: '${typeGroupedEntity.key.name} (${entities.length})',
      operation: 'syncDown',
    ));

    switch (typeGroupedEntity.key) {
      case DataModelType.individual:
        responseEntities = await remote.search(IndividualSearchModel(
          clientReferenceId: entities
              .whereType<IndividualModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as IndividualModel;
          final responseEntity =
              responseEntities.whereType<IndividualModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            final identifierAdditionalIds = responseEntity?.identifiers
                ?.map((e) {
                  final id = e.id;

                  if (id == null) return null;

                  return AdditionalId(
                    idType: individualIdentifierIdKey,
                    id: id,
                  );
                })
                .whereNotNull()
                .toList();

            final addressAdditionalIds = responseEntity?.address
                ?.map((e) {
                  final id = e.id;

                  if (id == null) return null;

                  return AdditionalId(
                    idType: individualAddressIdKey,
                    id: id,
                  );
                })
                .whereNotNull()
                .toList();

            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                nonRecoverableError: entity.nonRecoverableError,
                additionalIds: [
                  if (identifierAdditionalIds != null)
                    ...identifierAdditionalIds,
                  if (addressAdditionalIds != null) ...addressAdditionalIds,
                ],
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.household:
        responseEntities = await remote.search(HouseholdSearchModel(
          clientReferenceId: entities
              .whereType<HouseholdModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as HouseholdModel;
          final responseEntity =
              responseEntities.whereType<HouseholdModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            final addressAdditionalId = responseEntity?.address?.id == null
                ? null
                : AdditionalId(
                    idType: householdAddressIdKey,
                    id: responseEntity!.address!.id!,
                  );

            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                additionalIds: [
                  if (addressAdditionalId != null) addressAdditionalId,
                ],
                dataOperation: element.operation,
                rowVersion: rowVersion,
                nonRecoverableError: element.nonRecoverableError,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      // Outside-household sites: a facility created on the phone is pushed
      // in bulk when no single-create endpoint is configured, in which case
      // the server id has to be looked up by clientReferenceId here. The
      // link that refers to it is uploaded on the next pass, once
      // `applyServerGeneratedId` has pointed it at the server id.
      case DataModelType.facility:
        responseEntities = await remote.search(FacilitySearchModel(
          clientReferenceId: entities
              .whereType<FacilityModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as FacilityModel;
          final clientReferenceId = entity.clientReferenceId;
          if (clientReferenceId == null) continue;
          final responseEntity =
              responseEntities.whereType<FacilityModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
                nonRecoverableError: element.nonRecoverableError,
              ),
            );
            if (local is FacilityLocalRepository) {
              await local.applyServerGeneratedId(
                clientReferenceId: clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                rowVersion: rowVersion,
              );
            }
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(nonRecoverableError: true),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.projectFacility:
        // The oplog copy of a link still holds the facility placeholder, so
        // read the current rows to get the resolved facilityId.
        final queued = entities.whereType<ProjectFacilityModel>().toList();
        final clientReferenceIds =
            queued.map((e) => e.clientReferenceId).whereNotNull().toList();
        if (clientReferenceIds.isEmpty) break;
        final current = await local.search(ProjectFacilitySearchModel(
          clientReferenceId: clientReferenceIds,
        ));
        final currentLinks = current.whereType<ProjectFacilityModel>().toList();
        if (currentLinks.isEmpty) break;

        final linkQuery = ProjectFacilitySearchModel(
          projectId: currentLinks.map((e) => e.projectId).toSet().toList(),
          facilityId: currentLinks.map((e) => e.facilityId).toSet().toList(),
        );
        // Site links are only returned when asked for explicitly — the same
        // flag ProjectBloc._loadOutsideHouseholdSites sends.
        responseEntities = await (remote is ProjectFacilityRemoteRepository
            ? remote.search(linkQuery, onlyOutsideHouseholdSites: true)
            : remote.search(linkQuery));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as ProjectFacilityModel;
          final clientReferenceId = entity.clientReferenceId;
          if (clientReferenceId == null) continue;
          final link = currentLinks
              .firstWhereOrNull((e) => e.clientReferenceId == clientReferenceId);
          if (link == null) continue;
          final responseEntity = responseEntities
              .whereType<ProjectFacilityModel>()
              .firstWhereOrNull((e) =>
                  e.projectId == link.projectId &&
                  e.facilityId == link.facilityId);

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
                nonRecoverableError: element.nonRecoverableError,
              ),
            );
            if (local is ProjectFacilityLocalRepository) {
              await local.applyServerGeneratedId(
                clientReferenceId: clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                rowVersion: rowVersion,
              );
            }
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(nonRecoverableError: true),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.householdMember:
        responseEntities = await remote.search(HouseholdMemberSearchModel(
          clientReferenceId: entities
              .whereType<HouseholdMemberModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as HouseholdMemberModel;
          final responseEntity = responseEntities
              .whereType<HouseholdMemberModel>()
              .firstWhereOrNull(
                (e) => e.clientReferenceId == entity.clientReferenceId,
              );
          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            final memberRelationship =
                (responseEntity?.memberRelationships != null &&
                        responseEntity!.memberRelationships!.isNotEmpty)
                    ? responseEntity.memberRelationships!.first
                    : null;

            final relationshipAdditionalId = memberRelationship?.id == null
                ? null
                : AdditionalId(
                    idType: memberRelationshipIdKey,
                    id: memberRelationship!.id!,
                  );

            final relationshipSelfId = memberRelationship?.selfId == null
                ? null
                : AdditionalId(
                    idType: memberRelationshipSelfIdKey,
                    id: memberRelationship!.selfId!,
                  );

            final relationshipRelativeId =
                memberRelationship?.relativeId == null
                    ? null
                    : AdditionalId(
                        idType: memberRelationshipRelativeIdKey,
                        id: memberRelationship!.relativeId!,
                      );

            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                additionalIds: [
                  if (relationshipAdditionalId != null)
                    relationshipAdditionalId,
                  if (relationshipSelfId != null) relationshipSelfId,
                  if (relationshipRelativeId != null) relationshipRelativeId
                ],
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.sideEffect:
        responseEntities = await remote.search(SideEffectSearchModel(
          clientReferenceId: entities
              .whereType<SideEffectModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in typeGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as SideEffectModel;
          var responseEntity =
              responseEntities.whereType<SideEffectModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

      case DataModelType.referral:
        responseEntities = await remote.search(ReferralSearchModel(
          clientReferenceId: entities
              .whereType<ReferralModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in typeGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as ReferralModel;
          var responseEntity =
              responseEntities.whereType<ReferralModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

      case DataModelType.projectBeneficiary:
        responseEntities = await remote.search(ProjectBeneficiarySearchModel(
          clientReferenceId: entities
              .whereType<ProjectBeneficiaryModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as ProjectBeneficiaryModel;
          final responseEntity = responseEntities
              .whereType<ProjectBeneficiaryModel>()
              .firstWhereOrNull(
                (e) => e.clientReferenceId == entity.clientReferenceId,
              );
          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;
      case DataModelType.task:
        responseEntities = await remote.search(TaskSearchModel(
          clientReferenceId: entities
              .whereType<TaskModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
          isDeleted: true,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final taskModel = element.entity as TaskModel;
          var responseEntity =
              responseEntities.whereType<TaskModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == taskModel.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;

          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: taskModel.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                additionalIds: responseEntity?.resources
                    ?.map((e) {
                      final id = e.id;
                      if (id == null) return null;

                      return AdditionalId(
                        idType: taskResourceIdKey,
                        id: id,
                      );
                    })
                    .whereNotNull()
                    .toList(),
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(taskModel.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                taskModel.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;
      case DataModelType.hFReferral:
        responseEntities = await remote.search(
          HFReferralSearchModel(
            clientReferenceId: entities
                .whereType<HFReferralModel>()
                .map((e) => e.clientReferenceId)
                .whereNotNull()
                .toList(),
          ),
        );

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as HFReferralModel;
          final responseEntity =
              responseEntities.whereType<HFReferralModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                nonRecoverableError: entity.nonRecoverableError,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.attendance:
        responseEntities = await remote.search(AttendanceLogSearchModel(
          clientReferenceId: entities
              .whereType<AttendanceLogModel>()
              .map((e) => e.clientReferenceId!)
              .whereNotNull()
              .toList(),
          tenantId: tenantId ?? FlowBuilderSingleton().tenantId,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as AttendanceLogModel;
          final responseEntity =
              responseEntities.whereType<AttendanceLogModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId.toString(),
                serverGeneratedId: serverGeneratedId,
                nonRecoverableError: entity.nonRecoverableError,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable =
                await local.opLogManager.updateSyncDownRetry(
              entity.clientReferenceId.toString(),
            );

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.stock:
        responseEntities = await remote.search(
          StockSearchModel(
            clientReferenceId: entities
                .whereType<StockModel>()
                .map((e) => e.clientReferenceId)
                .whereNotNull()
                .toList(),
          ),
        );

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as StockModel;
          final responseEntity =
              responseEntities.whereType<StockModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;

          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.stockReconciliation:
        responseEntities = await remote.search(StockReconciliationSearchModel(
          clientReferenceId: entities
              .whereType<StockReconciliationModel>()
              .map((e) => e.clientReferenceId)
              .whereNotNull()
              .toList(),
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as StockReconciliationModel;
          final responseEntity = responseEntities
              .whereType<StockReconciliationModel>()
              .firstWhereOrNull(
                (e) => e.clientReferenceId == entity.clientReferenceId,
              );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;

          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.service:
        responseEntities = await remote.search(ServiceSearchModel(
          referenceIds: entities
              .whereType<ServiceModel>()
              .map((e) => e.referenceId)
              .whereNotNull()
              .toList(),
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as ServiceModel;
          final responseEntity =
              responseEntities.whereType<ServiceModel>().firstWhereOrNull(
                    (e) => e.referenceId == entity.referenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;

          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientId,
                serverGeneratedId: serverGeneratedId,
                additionalIds: responseEntity?.attributes
                    ?.map((e) {
                      final id = e.id;
                      if (id == null) return null;

                      return AdditionalId(
                        idType: serviceAttributesIdKey,
                        id: id,
                      );
                    })
                    .whereNotNull()
                    .toList(),
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable =
                await local.opLogManager.updateSyncDownRetry(entity.clientId);

            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(
                  nonRecoverableError: true,
                ),
                createOpLog: false,
              );
            }
          }
        }

        break;
      // Note: Uncomment the following code block to enable complaints sync down

      // case DataModelType.complaints:
      //   if (remote is! PgrServiceRemoteRepository) return responseEntities;
      //
      //   final futures = entities
      //       .whereType<PgrServiceModel>()
      //       .map((e) => e.serviceRequestId)
      //       .whereNotNull()
      //       .map(
      //     (e) {
      //       final future = remote.searchWithoutClientReferenceId(
      //         PgrServiceSearchModel(
      //           serviceRequestId: e,
      //         ),
      //       );
      //
      //       return Future.sync(() => future);
      //     },
      //   );
      //
      //   final resolvedFutures = await Future.wait(futures);
      //
      //   responseEntities = resolvedFutures
      //       .expand((element) => element)
      //       .whereType<PgrServiceResponseModel>()
      //       // We only need serviceRequestId and application status
      //       .map((e) => PgrServiceModel(
      //             clientReferenceId: '',
      //             tenantId: e.tenantId ?? '',
      //             serviceCode: e.serviceCode ?? '',
      //             description: e.description ?? '',
      //             serviceRequestId: e.serviceRequestId,
      //             applicationStatus: e.applicationStatus ??
      //                 PgrServiceApplicationStatus.pendingAssignment,
      //             user: PgrComplainantModel(
      //               clientReferenceId: '',
      //               tenantId: '',
      //               complaintClientReferenceId: e.serviceRequestId ?? '',
      //             ),
      //             address: PgrAddressModel(),
      //           ))
      //       .toList();
      //
      //   for (var element in operationGroupedEntity.value) {
      //     if (element.id == null) continue;
      //     final entity = element.entity as PgrServiceModel;
      //     final responseEntity =
      //         responseEntities.whereType<PgrServiceModel>().firstWhereOrNull(
      //               (e) => e.clientReferenceId == entity.clientReferenceId,
      //             );
      //
      //     final serverGeneratedId = responseEntity?.serviceRequestId;
      //     final rowVersion = responseEntity?.rowVersion;
      //
      //     if (serverGeneratedId != null) {
      //       await local.opLogManager.updateServerGeneratedIds(
      //         model: UpdateServerGeneratedIdModel(
      //           clientReferenceId: entity.clientReferenceId,
      //           serverGeneratedId: serverGeneratedId,
      //           dataOperation: element.operation,
      //           rowVersion: rowVersion,
      //         ),
      //       );
      //     }
      //   }
      //   break;

      case DataModelType.userAction:
        var projectId = FlowBuilderSingleton().projectId;
        if (projectId == null) return [];
        responseEntities = await remote.search(UserActionSearchModel(
          clientReferenceId: entities
              .whereType<UserActionModel>()
              .map((e) => e.clientReferenceId)
              .toList(),
          projectId: projectId,
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as UserActionModel;
          final responseEntity =
              responseEntities.whereType<UserActionModel>().firstWhereOrNull(
                    (e) => e.clientReferenceId == entity.clientReferenceId,
                  );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);
            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(nonRecoverableError: true),
                createOpLog: false,
              );
            }
          }
        }

        break;

      case DataModelType.faceAuthEvent:
        responseEntities = await remote.search(FaceAuthEventSearchModel(
          clientReferenceId: entities
              .whereType<FaceAuthEventModel>()
              .map((e) => e.clientReferenceId)
              .toList(),
        ));

        for (var element in operationGroupedEntity.value) {
          if (element.id == null) continue;
          final entity = element.entity as FaceAuthEventModel;
          final responseEntity = responseEntities
              .whereType<FaceAuthEventModel>()
              .firstWhereOrNull(
                (e) => e.clientReferenceId == entity.clientReferenceId,
              );

          final serverGeneratedId = responseEntity?.id;
          final rowVersion = responseEntity?.rowVersion;
          if (serverGeneratedId != null) {
            await local.opLogManager.updateServerGeneratedIds(
              model: UpdateServerGeneratedIdModel(
                clientReferenceId: entity.clientReferenceId,
                serverGeneratedId: serverGeneratedId,
                dataOperation: element.operation,
                rowVersion: rowVersion,
              ),
            );
          } else {
            final bool markAsNonRecoverable = await local.opLogManager
                .updateSyncDownRetry(entity.clientReferenceId);
            if (markAsNonRecoverable) {
              await local.update(
                entity.copyWith(nonRecoverableError: true),
                createOpLog: false,
              );
            }
          }
        }

        break;

      default:
        break;
    }

    return responseEntities;
  }

  @override
  EntityModel updatedEntity(EntityModel entity, OpLogEntry<EntityModel> e,
      String? serverGeneratedId) {
    var updatedEntity = entity;

    const taskResourceIdKey = 'taskResourceId';
    const individualIdentifierIdKey = 'individualIdentifierId';
    const householdAddressIdKey = 'householdAddressId';
    const individualAddressIdKey = 'individualAddressId';
    const memberRelationshipIdKey = 'memberRelationshipId';
    const memberRelationshipSelfIdKey = 'memberRelationshipSelfId';
    const memberRelationshipRelativeIdKey = 'memberRelationshipRelativeId';
    const serviceAttributesIdKey = 'serviceAttributesId';

    if (updatedEntity is HouseholdModel) {
      final addressId = e.additionalIds.firstWhereOrNull(
        (element) {
          return element.idType == householdAddressIdKey;
        },
      )?.id;

      updatedEntity = updatedEntity.copyWith(
        address: updatedEntity.address?.copyWith(
          id: updatedEntity.address?.id ?? addressId,
        ),
      );
    }

    if (updatedEntity is ServiceModel) {
      final attributeIds = e.additionalIds
          .where((element) => element.idType == serviceAttributesIdKey)
          .map((e) => e.id)
          .toList();

      updatedEntity = updatedEntity.copyWith(
        attributes: updatedEntity.attributes?.asMap().entries.map((entry) {
          final index = entry.key;
          final attribute = entry.value;

          final attributeId = (index < attributeIds.length)
              ? attributeIds[index]
              : serverGeneratedId;

          return attribute.copyWith(
            id: attribute.id ?? attributeId,
          );
        }).toList(),
      );
      return updatedEntity;
    }

    if (updatedEntity is IndividualModel) {
      final identifierId = e.additionalIds.firstWhereOrNull(
        (element) {
          return element.idType == individualIdentifierIdKey;
        },
      )?.id;

      final addressId = e.additionalIds.firstWhereOrNull(
        (element) {
          return element.idType == individualAddressIdKey;
        },
      )?.id;

      updatedEntity = updatedEntity.copyWith(
        identifiers: updatedEntity.identifiers?.map((e) {
          return e.copyWith(
            id: e.id ?? identifierId,
          );
        }).toList(),
        address: updatedEntity.address?.map((e) {
          return e.copyWith(
            id: e.id ?? addressId,
          );
        }).toList(),
      );
    }

    if (updatedEntity is TaskModel) {
      final resourceId = e.additionalIds
          .firstWhereOrNull(
            (element) => element.idType == taskResourceIdKey,
          )
          ?.id;

      updatedEntity = updatedEntity.copyWith(
        resources: updatedEntity.resources?.map((e) {
          if (resourceId != null) {
            return e.copyWith(
              taskId: serverGeneratedId,
              id: e.id ?? resourceId,
            );
          }

          return e.copyWith(taskId: serverGeneratedId);
        }).toList(),
      );
    }
    if (updatedEntity is HouseholdMemberModel) {
      final relationshipId = e.additionalIds
          .firstWhereOrNull(
            (element) => element.idType == memberRelationshipIdKey,
          )
          ?.id;
      final relativeId = e.additionalIds
          .firstWhereOrNull(
            (element) => element.idType == memberRelationshipRelativeIdKey,
          )
          ?.id;
      final selfId = e.additionalIds
          .firstWhereOrNull(
            (element) => element.idType == memberRelationshipSelfIdKey,
          )
          ?.id;

      updatedEntity = updatedEntity.copyWith(
        memberRelationships: updatedEntity.memberRelationships?.map((e) {
          if (relationshipId != null) {
            return e.copyWith(
              relativeId: relativeId,
              id: relationshipId,
              selfId: selfId,
            );
          }

          return e.copyWith(relativeId: serverGeneratedId);
        }).toList(),
      );
    }

    return updatedEntity;
  }
}
