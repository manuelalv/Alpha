#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT_DIR/VERSION")"
GODOT_BIN="${GODOT_BIN:-/home/antigravity/tools/godot/godot}"
OUT_DIR="$ROOT_DIR/build"
APK_PATH="$OUT_DIR/Alpha-v${VERSION}.apk"

export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"

mkdir -p "$OUT_DIR"

echo "[Alpha Build] Importando recursos y generando caché de Godot..."
"$GODOT_BIN" --headless --path "$ROOT_DIR" --import

echo "[Alpha Build] Exportando APK v${VERSION} -> $APK_PATH"
"$GODOT_BIN" --headless --path "$ROOT_DIR" --export-debug "Android" "$APK_PATH"

ls -lh "$APK_PATH"
sha256sum "$APK_PATH"
echo "[Alpha Build] Completado."
