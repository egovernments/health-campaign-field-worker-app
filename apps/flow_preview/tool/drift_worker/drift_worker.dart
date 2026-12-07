// The drift web worker the preview's database runs in (see
// packages/digit_data_model/.../connection/connection_web.dart). Compiled to
// web/drift_worker.js by tool/build_drift_worker.sh; rebuild it whenever the
// drift version in pubspec.lock changes.
import 'package:drift/wasm.dart';

void main() => WasmDatabase.workerMainForOpen();
