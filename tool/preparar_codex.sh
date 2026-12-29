#!/usr/bin/env bash
# Prepara una máquina Linux vacía para trabajar en el juego. Es el script de
# instalación del entorno de Codex: `bash tool/preparar_codex.sh`.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=3.50.4 # la misma que .github/workflows/publicar.yml
SDK="$HOME/flutter"

[ -d "$SDK" ] || git -c advice.detachedHead=false clone -q --depth 1 \
  -b "$VERSION" https://github.com/flutter/flutter.git "$SDK"
export PATH="$SDK/bin:$PATH"
grep -qs 'flutter/bin' ~/.bashrc ||
  echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc

(cd app/packages/sim_engine && dart pub get)
cd app/manager_nba
flutter pub get
flutter precache --web
# La primera prueba descarga SQLite. Tiene que ser aquí: después Codex
# trabaja sin internet.
flutter test test/memoria_de_lecturas_test.dart
