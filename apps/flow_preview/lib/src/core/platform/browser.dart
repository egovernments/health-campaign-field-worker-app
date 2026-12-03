/// Browser APIs (storage, console config, connectivity), with a stub off the
/// web so the code still compiles and tests run on the VM.
export 'browser_storage_stub.dart'
    if (dart.library.js_interop) 'browser_storage_web.dart';
