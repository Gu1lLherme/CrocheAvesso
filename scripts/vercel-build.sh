#!/usr/bin/env bash
# Build da Vercel: instala o Flutter (cacheado entre builds), compila o app web e monta dist/.
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.4}"
FLUTTER_DIR="${FLUTTER_DIR:-$HOME/.cache/flutter-$FLUTTER_VERSION}"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
export PATH="$FLUTTER_DIR/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true CI=true

flutter config --no-analytics >/dev/null 2>&1 || true
flutter precache --web >/dev/null

(
  cd apps/app
  flutter pub get
  # base-href "/" + sem service worker do Flutter: o sw.js do site cobre a origem inteira.
  flutter build web --release --base-href / --pwa-strategy=none
)

node scripts/assemble-dist.mjs
