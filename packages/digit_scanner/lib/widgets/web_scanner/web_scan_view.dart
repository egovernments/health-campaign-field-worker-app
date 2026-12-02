// The browser camera scanner (used on the web, where ML Kit is not
// available). On other platforms the stub is never shown.
export 'web_scan_view_stub.dart'
    if (dart.library.js_interop) 'web_scan_view_web.dart';
