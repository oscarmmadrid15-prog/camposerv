#!/usr/bin/env bash
# Genera la carpeta android/ (no se versiona a mano) y la deja lista. Úsalo una vez, y en CI.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d android ] || flutter create --platforms=android --org mx.camposerv --project-name camposerv .
python3 tools/preparar_android.py
flutter pub get
