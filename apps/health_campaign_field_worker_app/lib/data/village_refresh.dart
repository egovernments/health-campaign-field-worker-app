import 'package:digit_data_model/data_model.dart';
import 'package:flutter/foundation.dart';

import '../models/downsync/downsync.dart';

/// Gets the changes of villages that are already on the phone, without a screen.
/// A first download stays a decision of the worker, because it can be large.
class VillageRefresh {
  static const _pageSize = 50;

  /// A worker can sync after each child. One refresh in this time is enough.
  static const minInterval = Duration(minutes: 15);
  static DateTime? _lastRun;

  final Future<Map<String, dynamic>> Function(DownsyncSearchModel query)
      download;
  final Future<List<DownsyncModel>> Function(String village) stateOf;
  final Future<void> Function(DownsyncModel state) saveState;
  final Future<void> Function(Map<String, dynamic> page) writeRecords;

  /// True if the phone has edits that HCM does not have yet. A download could
  /// replace them on the phone.
  final Future<bool> Function() hasUnsentEdits;

  const VillageRefresh({
    required this.download,
    required this.stateOf,
    required this.saveState,
    required this.writeRecords,
    required this.hasUnsentEdits,
  });

  static bool isDue(DateTime now) =>
      _lastRun == null || now.difference(_lastRun!) >= minInterval;

  @visibleForTesting
  static void reset() => _lastRun = null;

  /// Returns the number of villages that are now current.
  Future<int> run({
    required List<String> villages,
    required String projectId,
    required String tenantId,
    required DateTime Function() now,
  }) async {
    if (await hasUnsentEdits()) return 0;
    var current = 0;
    for (final village in villages) {
      try {
        if (await _refresh(village, projectId, tenantId, now)) current++;
      } catch (e) {
        debugPrint('VillageRefresh: failed: ${e.runtimeType}');
      }
    }
    // Without network, the next sync tries again.
    if (current > 0) _lastRun = now();
    return current;
  }

  Future<bool> _refresh(
    String village,
    String projectId,
    String tenantId,
    DateTime Function() now,
  ) async {
    final state = (await stateOf(village)).firstOrNull;
    final since = state?.lastSyncedTime;
    // An offset above 0 is a download that stopped. The download screen
    // continues it.
    if (state == null || since == null || (state.offset ?? 0) > 0) return false;

    // The time before the first page: a change during the download comes again.
    final startedAt = now().millisecondsSinceEpoch;
    var offset = 0;
    while (true) {
      final page = await download(DownsyncSearchModel(
        locality: village,
        offset: offset,
        limit: _pageSize,
        isDeleted: true,
        lastSyncedTime: since,
        tenantId: tenantId,
        projectId: projectId,
      ));
      final total = (page['DownsyncCriteria'] as Map?)?['totalCount'] as int?;
      if (total == null || await hasUnsentEdits()) return false;
      if (total > 0) await writeRecords(page);
      offset += _pageSize;
      if (offset >= total) break;
    }
    await saveState(state.copyWith(offset: 0, lastSyncedTime: startedAt));
    return true;
  }
}

/// True if the worker must download before the work of this cycle. In the first
/// cycle there can be nothing to download.
bool isListFromEarlierCycle({
  required ProjectCycle? cycle,
  required Iterable<int?> lastDownloads,
}) =>
    cycle != null &&
    cycle.id > 1 &&
    lastDownloads.any((time) => time == null || time < cycle.startDate);
