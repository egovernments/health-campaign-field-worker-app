// The app's beneficiary ID download (UniqueIdBloc) into the local ID pool.
import 'package:collection/collection.dart';
import 'package:digit_data_model/data/repositories/package_repository/remote/unique_id_pool.dart';
import 'package:digit_data_model/data_model.dart';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';


import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/sync/upload/preview_sync.dart';

class BeneficiaryIdDownload {
  BeneficiaryIdDownload._();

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
  static Future<int> download(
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
    final actions = (await PreviewSync.actionMap(account))[DataModelType.uniqueId];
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
      // Let the page draw the progress between batches (SQLite runs on the
      // page's own thread in the browser).
      await WidgetsBinding.instance.endOfFrame;
    }
    return total;
  }

  static (int, int)? _idConfig;

  /// MDMS HCM.BENEFICIARY_ID_CONFIG: (minimum count, batch size), as the
  /// app's AppConfiguration.beneficiaryIdConfig. Defaults (0, 10).
  static Future<(int, int)> config(DigitAccount account) async {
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
