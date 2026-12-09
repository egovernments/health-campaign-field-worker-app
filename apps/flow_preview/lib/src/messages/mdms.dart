// MDMS reads: FormConfig records, option lists for form fields.
import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:flow_preview/src/core/http.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';

/// `?config=mdms:<NAME>@<project referenceID>`: the live FormConfig record,
/// read the way the app reads it (HCM-ADMIN-CONSOLE.FormConfig filtered by
/// project), through the local proxy when served by tool/serve.py.
Future<String> fetchConfigFromMdms(String spec) async {
  final m = RegExp(r'^mdms:([^@]+)@(.+)$').firstMatch(spec);
  if (m == null) {
    throw Exception('Use mdms:<NAME>@<project referenceID>, e.g. '
        'mdms:MISSEDCHILDREN@CMP-2026-11-10-011593');
  }
  final name = m.group(1)!, project = m.group(2)!;
  final rows = await mdmsSearch('HCM-ADMIN-CONSOLE.FormConfig',
      filters: {'project': project, 'name': name}, limit: 10);
  final s = await MessageServerSettings.load();
  final match = rows.where((r) => r['name'] == name);
  if (match.isEmpty) {
    throw Exception(
        'No $name config for project $project on ${s.host} (tenant ${s.tenant}).');
  }
  return jsonEncode(match.first);
}

/// One MDMS v2 search through the local proxy (or directly when not served
/// by tool/serve.py). Returns the `data` of active rows, as the app does.
Future<List<Map<String, dynamic>>> mdmsSearch(
  String schemaCode, {
  Map<String, dynamic>? filters,
  int limit = 5000,
  String? tenantId,
}) async {
  final saved = await MessageServerSettings.load();
  // A signed-in tenant takes precedence over the saved setting.
  final s = tenantId == null
      ? saved
      : MessageServerSettings(
          saved.host, tenantId, saved.locale, saved.hierarchy);
  final base = s.host.endsWith('/') ? s.host : '${s.host}/';
  const path = 'egov-mdms-service/v2/_search';
  final local = useDevProxy;
  final res = await previewDio().post<dynamic>(
    local ? '/digit-proxy/$path' : '$base$path',
    data: {
      'MdmsCriteria': {
        'tenantId': s.tenant,
        'schemaCode': schemaCode,
        if (filters != null) 'filters': filters,
        'limit': limit,
        'isActive': true,
      },
    },
    options: Options(headers: local ? {'X-Digit-Upstream': base} : null),
  );
  final rows = (res.data is Map ? res.data['mdms'] : null) as List? ?? [];
  return [
    for (final r in rows)
      if (r is Map && r['isActive'] != false && r['data'] is Map)
        Map<String, dynamic>.from(r['data'] as Map),
  ];
}

/// Every "MODULE.MASTER" schemaCode in [node].
Set<String> _schemaCodes(dynamic node) {
  final codes = <String>{};
  void collect(dynamic n) {
    if (n is Map) {
      final code = n['schemaCode'];
      if (code is String && code.split('.').length == 2) codes.add(code);
      n.values.forEach(collect);
    } else if (n is List) {
      n.forEach(collect);
    }
  }

  collect(node);
  return codes;
}

/// Fetches the option lists every config of the project uses, once while
/// online, as the app loads them during project sync: the service worker
/// keeps the responses, so a module opened offline later still has its
/// options (a stock flow opened offline said "Could not load mdms options").
Future<void> prefetchMdmsOptions(List<Map<String, dynamic>> configs) async {
  for (final code in _schemaCodes(configs)) {
    try {
      await mdmsSearch(code);
    } catch (_) {
      // Offline or not on this server: the module says so when opened.
    }
  }
}

/// Same as the app's `enrichFormSchemasWithEnumsForForms`
/// (apps/health_campaign_field_worker_app/lib/blocs/project/project.dart):
/// every node with a two-part `schemaCode` ("MODULE.MASTER") gets its
/// `enums` replaced by the MDMS rows ({code, name ?? code}).
/// Returns the schema codes that were filled and those that failed.
Future<({List<String> filled, List<String> failed})> enrichWithMdmsOptions(
    List<Map<String, dynamic>> flows) async {
  final codes = _schemaCodes(flows);
  final byCode = <String, List<Map<String, dynamic>>>{};
  final failed = <String>[];
  for (final code in codes) {
    try {
      byCode[code] = await mdmsSearch(code);
    } catch (_) {
      failed.add(code);
    }
  }

  void apply(dynamic node) {
    if (node is Map) {
      final rows = byCode[node['schemaCode']];
      if (rows != null && rows.isNotEmpty) {
        node['enums'] = [
          for (final e in rows)
            {'code': e['code'], 'name': e['name'] ?? e['code']}
        ];
      }
      node.values.forEach(apply);
    } else if (node is List) {
      node.forEach(apply);
    }
  }

  apply(flows);
  return (
    filled: [
      for (final e in byCode.entries)
        if (e.value.isNotEmpty) e.key
    ],
    failed: failed,
  );
}

/// Every FormConfig record created for [projectReferenceId], read the way the
/// app reads them during project sync (HCM-ADMIN-CONSOLE.FormConfig filtered
/// by `project`). Sorted by the console's `order`.
Future<List<Map<String, dynamic>>> fetchProjectConfigs(
  String projectReferenceId, {
  String? tenantId,
}) async {
  final rows = await mdmsSearch('HCM-ADMIN-CONSOLE.FormConfig',
      filters: {'project': projectReferenceId}, limit: 200, tenantId: tenantId);
  num order(Map<String, dynamic> r) => (r['order'] as num?) ?? 9999;
  return rows..sort((a, b) => order(a).compareTo(order(b)));
}
