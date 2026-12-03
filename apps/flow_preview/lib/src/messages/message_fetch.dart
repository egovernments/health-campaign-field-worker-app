// Localisation messages: which modules the app loads, and fetching them.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flow_preview/src/flows/config_loader.dart';
import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/core/http.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';

/// Exceptions to the app's naming rule `hcm-<config name>-<project ref>`
/// (apps/health_campaign_field_worker_app/lib/pages/home.dart), keyed by the
/// config's `name`. `{ref}` is the project referenceID. Checked against
/// unified-qa (2026-11-11): HOUSEHOLDSTRATEGY, MISSEDCHILDREN, STOCK, LQA,
/// COMPLAINTS, INSIDEMONITORING, OUTSIDEHOUSEHOLD follow the rule.
const Map<String, String> _modulesByConfigName = {
  'REGISTRATION': 'hcm-registration-{ref},hcm-beneficiary',
  'CLOSEHOUSEHOLD': 'hcm-closehousehold-{ref}',
  'CLOSEDHOUSEHOLD': 'hcm-closehousehold-{ref}',
  'COMPLAINTS': 'hcm-complaints-{ref}',
  'HFREFERRAL': 'hcm-hfreferral-{ref}',
  'INVENTORY': 'hcm-inventory-{ref}',
  'STOCK': 'hcm-stock-{ref}',
  'STOCKRECONCILIATION': 'hcm-stockreconciliation-{ref}',
  'STOCKREPORTS': 'hcm-stockreports-{ref}',
  'LQA': 'hcm-lqa-{ref}',
  'INSIDEMONITORING': 'hcm-insidemonitoring-{ref}',
  'CHECKLIST': 'hcm-checklist-{ref}',
};

/// Modules the field worker app adds whenever it opens a flow module
/// (`triggerLocalization` in apps/health_campaign_field_worker_app/lib/pages/home.dart).
/// The app also adds `hcm-boundary-<hierarchy type>` (see [guessModules]).
const List<String> appFlowCommonModules = [
  'hcm-common',
  'hcm-login',
  'hcm-scanner',
  'hcm-checklist',
  'hcm-beneficiary',
];

/// Same modules the app requests for [module]; the user can edit them.
String guessModules(PreviewModule? module, {String hierarchyType = 'ADMIN'}) {
  final modules = <String>[];
  if (module != null) {
    final ref = module.project ?? '';
    final pattern = _modulesByConfigName[module.name.toUpperCase()] ??
        'hcm-${module.name.toLowerCase()}-{ref}';
    modules.addAll(pattern.replaceAll('{ref}', ref).split(','));
  }
  for (final m in [
    ...appFlowCommonModules,
    if (hierarchyType.trim().isNotEmpty)
      'hcm-boundary-${hierarchyType.trim().toLowerCase()}',
  ]) {
    if (!modules.contains(m)) modules.add(m);
  }
  return modules.join(',');
}

/// Reads messages from a localisation search response, or a bare list.
List<PreviewMessage> parseMessages(dynamic json) {
  if (json is String) json = jsonDecode(json);
  if (json is Map && json['messages'] is List) json = json['messages'];
  if (json is! List) {
    throw const FormatException('Expected a "messages" list.');
  }
  return [
    for (final m in json)
      if (m is Map && m['code'] != null && m['message'] != null)
        PreviewMessage(
          m['code'].toString(),
          m['message'].toString(),
          // The engines only use messages whose locale equals the screen
          // locale. The preview shows one language, so whatever locale the
          // server stored (en_MZ, fr_MZ, ...) is shown as the preview locale.
          previewLocaleCode,
        ),
  ];
}

/// Locales tried, in order, when the requested one has no messages. DIGIT
/// servers store messages under the campaign's locale (unified-qa: en_MZ).
const _fallbackLocales = ['en_MZ', 'en_IN', 'en_NG', 'pt_MZ', 'fr_MZ'];

/// Where the current messages came from, e.g. "unified-qa.digit.org, tenant
/// qa, en_MZ" (shown to the user).
String? lastMessagesSource;

/// Locale that actually returned messages in the last successful fetch.
String? lastMessagesLocale;

/// Embed mode with no `session.host`: the host page's origin serves the
/// DIGIT APIs (the console's domain, or its dev server's proxy), so requests
/// go there directly even on localhost.
bool useSameOriginApi = false;

/// Served by tool/serve.py on this machine: requests go through its
/// read-only /digit-proxy (DIGIT servers block other origins via CORS).
bool get useDevProxy =>
    !useSameOriginApi && {'127.0.0.1', 'localhost'}.contains(Uri.base.host);

/// Fetches messages; if [locale] has none, tries the usual campaign locales
/// and keeps the first that has messages.
Future<List<PreviewMessage>> fetchMessages({
  required String host,
  required String tenantId,
  required String locale,
  required String modules,
}) async {
  for (final l in [locale, ..._fallbackLocales.where((x) => x != locale)]) {
    final list = await _fetchOnce(
        host: host, tenantId: tenantId, locale: l, modules: modules);
    if (list.isNotEmpty) {
      lastMessagesLocale = l;
      lastMessagesSource =
          '${Uri.tryParse(host)?.host ?? host}, tenant $tenantId, $l';
      return list;
    }
  }
  return const [];
}

/// One call to the DIGIT localisation search, the same read-only endpoint the
/// field worker app uses (`localization/messages/v1/_search`). Fails with a
/// readable message if the server blocks browser requests.
Future<List<PreviewMessage>> _fetchOnce({
  required String host,
  required String tenantId,
  required String locale,
  required String modules,
}) async {
  final base = host.endsWith('/') ? host : '$host/';
  const path = 'localization/messages/v1/_search';
  final query = {'locale': locale, 'module': modules, 'tenantId': tenantId};
  final body = {'RequestInfo': <String, dynamic>{}};

  // Served by tool/serve.py: go through its read-only proxy, because DIGIT
  // servers do not allow pages on other origins to read responses (CORS).
  final local = useDevProxy;
  if (local) {
    try {
      final res = await previewDio().post<dynamic>(
        '/digit-proxy/$path',
        queryParameters: query,
        data: body,
        options: Options(headers: {'X-Digit-Upstream': base}),
      );
      return parseMessages(res.data);
    } on DioException catch (e) {
      // 404/405 = plain static server without the proxy; try directly below.
      final status = e.response?.statusCode;
      if (status != 404 && status != 405 && status != 501) {
        throw Exception('Proxy request failed (${status ?? e.type.name}): '
            '${e.response?.data ?? e.message}');
      }
    }
  }

  try {
    final res = await previewDio().post<dynamic>(
      '$base$path',
      queryParameters: query,
      data: body,
    );
    return parseMessages(res.data);
  } on DioException catch (e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.unknown) {
      throw Exception(
          'The browser could not read from $host: the server does not allow '
          'requests from this page (CORS). Locally, run the preview with '
          '`python3 tool/serve.py` so messages go through its proxy. '
          'Otherwise paste the messages.');
    }
    throw Exception('Server returned ${e.response?.statusCode}: ${e.message}');
  }
}

/// Modules the app loads before login (hcm-login, hcm-common), plus hcm-home
/// for the home screen labels.
const appShellModules = 'hcm-login,hcm-common,hcm-home';

/// Loads [appShellModules] into [store] with the current settings. Failures
/// leave labels showing their keys.
Future<void> loadShellMessagesInto(PreviewMessages store) async {
  try {
    final s = await MessageServerSettings.load();
    store.addAll(await fetchMessages(
      host: s.host,
      tenantId: s.tenant,
      locale: s.locale,
      modules: appShellModules,
    ));
  } catch (e) {
    debugPrint('Preview: could not load app messages: $e');
  }
}

/// `?messages=auto`: fetch the app's modules for [module] with the saved or
/// default server settings.
Future<List<PreviewMessage>> fetchMessagesFor(PreviewModule module) async {
  final s = await MessageServerSettings.load();
  final list = await fetchMessages(
    host: s.host,
    tenantId: s.tenant,
    locale: s.locale,
    modules: guessModules(module, hierarchyType: s.hierarchy),
  );
  if (list.isNotEmpty && lastMessagesLocale != s.locale) {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preview.locale', lastMessagesLocale!);
    } catch (_) {}
  }
  return list;
}
