// The project data the field worker app downloads when a project is chosen
// (lib/blocs/project/project.dart: _loadProjectFacilities and
// _loadProductVariants), saved to the preview's local database so the custom
// components (stock and referral facility pickers, product selection,
// resource card) have facilities and products to show.
import 'package:digit_data_model/data_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:flow_preview/src/data/repositories.dart' show PreviewIsar;

/// Search paths from HCM-SERVICE-REGISTRY (same on DIGIT HCM environments).
const _projectFacilitySearch = '/health-project/facility/v1/_search';
const _facilitySearch = '/facility/v1/_search';
const _projectResourceSearch = '/health-project/resource/v1/_search';
const _productVariantSearch = '/product/variant/v1/_search';

Future<void> downloadProjectMasterData(
  Dio dio,
  LocalSqlDataStore sql,
  ProjectModel project, {
  String? tenantId,
}) async {
  final isar = PreviewIsar();
  try {
    final projectFacilities = await ProjectFacilityRemoteRepository(dio,
            actionMap: {ApiOperation.search: _projectFacilitySearch})
        .search(ProjectFacilitySearchModel(projectId: [project.id]));
    await ProjectFacilityLocalRepository(
            sql, ProjectFacilityOpLogManager(isar))
        .bulkCreate(projectFacilities);

    final facilityIds = projectFacilities
        .map((pf) => pf.facilityId)
        .whereType<String>()
        .toSet()
        .toList();
    final facilityRemote = FacilityRemoteRepository(dio,
        actionMap: {ApiOperation.search: _facilitySearch});
    final facilityLocal =
        FacilityLocalRepository(sql, FacilityOpLogManager(isar));
    for (var i = 0; i < facilityIds.length; i += 100) {
      final chunk = facilityIds.sublist(
          i, i + 100 < facilityIds.length ? i + 100 : facilityIds.length);
      await facilityLocal.bulkCreate(await facilityRemote
          .search(FacilitySearchModel(tenantId: tenantId, id: chunk)));
    }
    debugPrint('Preview: saved ${projectFacilities.length} project '
        'facilities, ${facilityIds.length} facilities');
  } catch (e) {
    debugPrint('Preview: could not download facilities: $e');
  }

  try {
    final resources = await ProjectResourceRemoteRepository(dio,
            actionMap: {ApiOperation.search: _projectResourceSearch})
        .search(ProjectResourceSearchModel(projectId: [project.id]));
    final resourceLocal = ProjectResourceLocalRepository(
        sql, ProjectResourceOpLogManager(isar));
    final variantRemote = ProductVariantRemoteRepository(dio,
        actionMap: {ApiOperation.search: _productVariantSearch});
    final variantLocal =
        ProductVariantLocalRepository(sql, ProductVariantOpLogManager(isar));
    // Fetch first, then save everything in one transaction: one IndexedDB
    // write instead of one per row, so other saves (e.g. beneficiary IDs)
    // are not queued behind this.
    final variantList = <ProductVariantModel>[];
    for (final resource in resources) {
      variantList.addAll(await variantRemote.search(ProductVariantSearchModel(
          id: [resource.resource.productVariantId])));
    }
    await sql.transaction(() async {
      for (final resource in resources) {
        await resourceLocal.create(resource, createOpLog: false);
      }
      for (final variant in variantList) {
        await variantLocal.create(variant, createOpLog: false);
      }
    });
    final variants = variantList.length;
    debugPrint('Preview: saved ${resources.length} project resources, '
        '$variants product variants');
  } catch (e) {
    debugPrint('Preview: could not download products: $e');
  }
}
