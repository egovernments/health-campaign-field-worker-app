#!/usr/bin/env bash
# Compiles the drift web worker to web/drift_worker.js, with the drift version
# pubspec.lock pins. Run from anywhere; commit the result (as web/sqlite3.wasm
# is), and rerun whenever drift changes in pubspec.lock.
set -euo pipefail
cd "$(dirname "$0")/.."
dart compile js -O4 -o web/drift_worker.js tool/drift_worker/drift_worker.dart
rm -f web/drift_worker.js.deps web/drift_worker.js.map
echo "Built web/drift_worker.js"
