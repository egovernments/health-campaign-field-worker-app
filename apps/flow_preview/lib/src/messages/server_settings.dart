// Server, tenant, hierarchy and locale the preview talks to.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flow_preview/src/core/platform/browser.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';

/// Defaults match the field worker app's environment file at the time of
/// writing; override at build time with --dart-define, e.g.
/// `--dart-define=PREVIEW_SERVER=https://unified-uat.digit.org/`.
const _defaultServer = String.fromEnvironment('PREVIEW_SERVER',
    defaultValue: 'https://unified-qa.digit.org/');
const _defaultTenant =
    String.fromEnvironment('PREVIEW_TENANT', defaultValue: 'qa');
const _defaultHierarchy =
    String.fromEnvironment('PREVIEW_HIERARCHY_TYPE', defaultValue: 'NIGERIA');
const _defaultLocale =
    String.fromEnvironment('PREVIEW_LOCALE', defaultValue: 'en_MZ');

/// Server settings: build-time defaults, then the last values used in this
/// browser.
class MessageServerSettings {
  final String host;
  final String tenant;
  final String locale;
  final String hierarchy;

  const MessageServerSettings(
      this.host, this.tenant, this.locale, this.hierarchy);

  /// Set in embed mode from the host page's session, so every request goes
  /// to the console's server, tenant and locale instead of saved settings.
  static MessageServerSettings? override;

  /// Defaults before anything is saved in this browser.
  ///
  /// Served from a DIGIT domain (next to the campaign console): that domain's
  /// own APIs, and the tenant and locale the console left in this origin's
  /// localStorage (`Employee.tenant-id`, `Employee.locale`), else the
  /// console's globalConfigs ([consoleConfig]). Other servers'
  /// APIs are not reachable from here (CORS). Served by tool/serve.py: the
  /// build-time defaults, through its proxy.
  /// The environment's state tenant and default locale from the campaign
  /// console's globalConfigs on this domain, for browsers where nobody has
  /// signed in to the console (e.g. the preview opened on a phone). Set once
  /// at start by [loadConsoleConfig].
  static Map<String, String> consoleConfig = const {};

  static Future<void> loadConsoleConfig() async {
    final served = Uri.base.isScheme('http') || Uri.base.isScheme('https');
    if (useDevProxy || !served) return;
    // Remembered: on a slow connection the lookup can time out, and the
    // wrong tenant would then load no messages.
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}
    final fresh = await readConsoleConfig()
        .timeout(const Duration(seconds: 5), onTimeout: () => const {});
    if (fresh.isNotEmpty) {
      consoleConfig = fresh;
      try {
        await prefs?.setString('preview.consoleConfig', jsonEncode(fresh));
      } catch (_) {}
    } else {
      try {
        final saved = prefs?.getString('preview.consoleConfig');
        if (saved != null) {
          consoleConfig = Map<String, String>.from(jsonDecode(saved) as Map);
        }
      } catch (_) {}
    }
  }

  static MessageServerSettings get pageDefaults {
    final served = Uri.base.isScheme('http') || Uri.base.isScheme('https');
    if (useDevProxy || !served) {
      return const MessageServerSettings(
          _defaultServer, _defaultTenant, _defaultLocale, _defaultHierarchy);
    }
    return MessageServerSettings(
      '${Uri.base.origin}/',
      readBrowserStorage('Employee.tenant-id') ??
          readBrowserStorage('tenant-id') ??
          consoleConfig['tenant'] ??
          _defaultTenant,
      readBrowserStorage('Employee.locale') ??
          readBrowserStorage('locale') ??
          consoleConfig['locale'] ??
          _defaultLocale,
      _defaultHierarchy,
    );
  }

  /// The signed-in user's tenant (set at sign-in and restore). Messages and
  /// MDMS are read for it, whatever the page defaults or saved settings say.
  static String? signedInTenant;

  static Future<MessageServerSettings> load() async {
    if (override != null) return override!;
    final d = pageDefaults;
    try {
      final prefs = await SharedPreferences.getInstance();
      return MessageServerSettings(
        prefs.getString('preview.server') ?? d.host,
        signedInTenant ?? prefs.getString('preview.tenant') ?? d.tenant,
        prefs.getString('preview.locale') ?? d.locale,
        prefs.getString('preview.hierarchy') ?? d.hierarchy,
      );
    } catch (_) {
      return d;
    }
  }
}
