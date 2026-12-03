import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// A value another app on this origin left in window.localStorage (for
/// example the campaign console's `Employee.tenant-id`), without the JSON
/// quotes some DIGIT UIs add. Null when missing or unreadable.
String? readBrowserStorage(String key) {
  try {
    final v = web.window.localStorage.getItem(key)?.trim();
    if (v == null || v.isEmpty) return null;
    return v.length > 1 && v.startsWith('"') && v.endsWith('"')
        ? v.substring(1, v.length - 1)
        : v;
  } catch (_) {
    return null;
  }
}

/// Console pages on a DIGIT domain; each loads the environment's
/// globalConfigs script (state tenant, locale).
const _consolePages = ['/workbench-ui/employee', '/digit-ui/employee'];

/// The environment's settings as the campaign console on this domain gets
/// them: its page names a globalConfigs script, which defines
/// window.globalConfigs.getConfig. Used when nobody has signed in to the
/// console in this browser. Returns `tenant` (STATE_LEVEL_TENANT_ID) and
/// `locale` (LOCALE_DEFAULT + LOCALE_REGION); empty when there is no
/// console here.
Future<Map<String, String>> readConsoleConfig() async {
  try {
    if (web.window.getProperty<JSAny?>('globalConfigs'.toJS) == null) {
      String? src;
      for (final page in _consolePages) {
        final res = await web.window.fetch(page.toJS).toDart;
        if (!res.ok) continue;
        final html = (await res.text().toDart).toDart;
        src = RegExp(r'''src=["']?([^"'\s>]*globalConfigs[^"'\s>]*)''')
            .firstMatch(html)
            ?.group(1);
        if (src != null) break;
      }
      if (src == null) return const {};
      final loaded = Completer<void>();
      final script = web.HTMLScriptElement()..src = src;
      script.onload = ((web.Event _) => loaded.complete()).toJS;
      script.onerror = ((web.Event _) => loaded.complete()).toJS;
      web.document.head!.append(script);
      await loaded.future;
    }
    final configs = web.window.getProperty<JSObject?>('globalConfigs'.toJS);
    if (configs == null) return const {};
    String? get(String key) => configs
        .callMethod<JSAny?>('getConfig'.toJS, key.toJS)
        ?.dartify()
        ?.toString();
    final tenant = get('STATE_LEVEL_TENANT_ID');
    final lang = get('LOCALE_DEFAULT');
    final region = get('LOCALE_REGION');
    return {
      if (tenant != null && tenant.isNotEmpty) 'tenant': tenant,
      if (lang != null && region != null) 'locale': '${lang}_$region',
    };
  } catch (_) {
    return const {};
  }
}

/// Whether the browser has a network connection (navigator.onLine), the
/// preview's version of the app's getIsConnected. False means certainly
/// offline; true can still mean a connection that fails, which callers
/// handle as an error.
bool isOnline() {
  try {
    return web.window.navigator.onLine;
  } catch (_) {
    return true;
  }
}
