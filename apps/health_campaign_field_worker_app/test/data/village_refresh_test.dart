import 'package:digit_data_model/data_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_campaign_field_worker_app/data/village_refresh.dart';
import 'package:health_campaign_field_worker_app/models/downsync/downsync.dart';

void main() {
  late List<DownsyncSearchModel> queries;
  late List<Map<String, dynamic>> written;
  late List<DownsyncModel> saved;
  final now = DateTime.fromMillisecondsSinceEpoch(5000);

  Future<int> run({
    DownsyncModel? state,
    int total = 0,
    bool unsent = false,
    bool offline = false,
  }) =>
      VillageRefresh(
        download: (q) async {
          queries.add(q);
          return offline
              ? {}
              : {
                  'DownsyncCriteria': {'totalCount': total},
                  'Individuals': [],
                };
        },
        stateOf: (_) async => [if (state != null) state],
        saveState: (s) async => saved.add(s),
        writeRecords: (p) async => written.add(p),
        hasUnsentEdits: () async => unsent,
      ).run(
        villages: ['v1'],
        projectId: 'p',
        tenantId: 't',
        now: () => now,
      );

  final downloaded =
      DownsyncModel(locality: 'v1', offset: 0, lastSyncedTime: 1000);

  setUp(() {
    queries = [];
    written = [];
    saved = [];
    VillageRefresh.reset();
  });

  test('gets all pages since the last download', () async {
    expect(await run(state: downloaded, total: 120), 1);
    expect(queries.map((q) => q.offset), [0, 50, 100]);
    expect(queries.every((q) => q.lastSyncedTime == 1000), isTrue);
    expect(written, hasLength(3));
    expect(saved.single.lastSyncedTime, 5000);
    expect(VillageRefresh.isDue(now), isFalse);
    expect(VillageRefresh.isDue(now.add(VillageRefresh.minInterval)), isTrue);
  });

  test('without changes it writes no records', () async {
    expect(await run(state: downloaded), 1);
    expect(queries, hasLength(1));
    expect(written, isEmpty);
    expect(saved, hasLength(1));
  });

  test('does not start a first download, and does not touch a stopped one',
      () async {
    expect(await run(), 0);
    expect(
      await run(
        state: DownsyncModel(locality: 'v1', offset: 50, lastSyncedTime: 1000),
      ),
      0,
    );
    expect(queries, isEmpty);
  });

  test('with unsent edits it does not start', () async {
    expect(await run(state: downloaded, total: 10, unsent: true), 0);
    expect(queries, isEmpty);
  });

  test('an edit during the download stops it before a write', () async {
    var checks = 0;
    final refresh = VillageRefresh(
      download: (_) async => {
        'DownsyncCriteria': {'totalCount': 10},
      },
      stateOf: (_) async => [downloaded],
      saveState: (s) async => saved.add(s),
      writeRecords: (p) async => written.add(p),
      hasUnsentEdits: () async => checks++ > 0,
    );
    expect(
      await refresh.run(
        villages: ['v1'],
        projectId: 'p',
        tenantId: 't',
        now: () => now,
      ),
      0,
    );
    expect(written, isEmpty);
    expect(saved, isEmpty);
  });

  test('without network the next sync tries again', () async {
    expect(await run(state: downloaded, offline: true), 0);
    expect(saved, isEmpty);
    expect(VillageRefresh.isDue(now), isTrue);
  });

  group('list from an earlier cycle', () {
    ProjectCycle cycle(int id) =>
        ProjectCycle(id: id, startDate: 2000, endDate: 9000);
    bool old(ProjectCycle? c, List<int?> downloads) =>
        isListFromEarlierCycle(cycle: c, lastDownloads: downloads);

    test('is reported from cycle 2 on', () {
      expect(old(cycle(2), [1000]), isTrue);
      expect(old(cycle(2), [null]), isTrue);
      expect(old(cycle(2), [3000, 1000]), isTrue);
      expect(old(cycle(2), [3000]), isFalse);
      expect(old(cycle(1), [null]), isFalse);
      expect(old(null, [null]), isFalse);
    });
  });
}
