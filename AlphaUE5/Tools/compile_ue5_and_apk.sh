#!/usr/bin/env bash
# AlphaUE5 — Compila los binarios headless mínimos de UE 5.4.4 desde código fuente
# cuidando RAM (15 GiB + 8 GiB swap) y disco (~48 GB libres), y luego construye el APK Android v0.7.0.

set -euo pipefail

UE5_DIR="/home/antigravity/UnrealEngine"
REPO_DIR="/home/antigravity/manuelalv/Alpha"
LOG_FILE="/home/antigravity/ue5_v070_pipeline.log"
MAX_JOBS="${MAX_JOBS:-3}"

source "$REPO_DIR/AlphaUE5/ue5_android_env.sh"

echo "=== [AlphaUE5 Source Build] Inicio: $(date -u) | MAX_JOBS=$MAX_JOBS ===" | tee -a "$LOG_FILE"
df -h / | tail -n 1 | tee -a "$LOG_FILE"

cd "$UE5_DIR"

echo "=== [Paso 1/4] UnrealPak (Linux Development) ===" | tee -a "$LOG_FILE"
./Engine/Build/BatchFiles/Linux/Build.sh UnrealPak Linux Development -DisableDebugInfo -MaxParallelActions="$MAX_JOBS" 2>&1 | tee -a "$LOG_FILE"
rm -rf Engine/Intermediate/Build/Linux/x64/UnrealPak/Development/*.o 2>/dev/null || true

echo "=== [Paso 2/4] ShaderCompileWorker (Linux Development) ===" | tee -a "$LOG_FILE"
./Engine/Build/BatchFiles/Linux/Build.sh ShaderCompileWorker Linux Development -DisableDebugInfo -MaxParallelActions="$MAX_JOBS" 2>&1 | tee -a "$LOG_FILE"
rm -rf Engine/Intermediate/Build/Linux/x64/ShaderCompileWorker/Development/*.o 2>/dev/null || true

echo "=== [Paso 3/4] UnrealEditor + UnrealEditor-Cmd (Linux Development) ===" | tee -a "$LOG_FILE"
./Engine/Build/BatchFiles/Linux/Build.sh UnrealEditor Linux Development -DisableDebugInfo -MaxParallelActions="$MAX_JOBS" 2>&1 | tee -a "$LOG_FILE"
find Engine/Intermediate/Build/Linux/x64/UnrealEditor/Development -name "*.o" -delete 2>/dev/null || true
df -h / | tail -n 1 | tee -a "$LOG_FILE"

echo "=== [Paso 4/4] Importar assets, construir PabellonAlpha + UI y empaquetar APK Android ===" | tee -a "$LOG_FILE"
"$REPO_DIR/AlphaUE5/Tools/build_android_apk.sh" 2>&1 | tee -a "$LOG_FILE"

APK_FOUND=$(find "$REPO_DIR/AlphaUE5/Build/Android" -maxdepth 3 -name "*.apk" | head -n 1 || true)
if [ -n "$APK_FOUND" ] && [ -f "$APK_FOUND" ]; then
  mkdir -p "$REPO_DIR/downloads"
  cp "$APK_FOUND" "$REPO_DIR/downloads/Alpha-v0.7.0-ue5.apk"
  echo "=== APK COPIADO A downloads/Alpha-v0.7.0-ue5.apk ===" | tee -a "$LOG_FILE"
  ls -lh "$REPO_DIR/downloads/Alpha-v0.7.0-ue5.apk" | tee -a "$LOG_FILE"
  sha256sum "$REPO_DIR/downloads/Alpha-v0.7.0-ue5.apk" | tee -a "$LOG_FILE"
fi

echo "=== [AlphaUE5 Source Build] FINALIZADO: $(date -u) ===" | tee -a "$LOG_FILE"
df -h / | tail -n 1 | tee -a "$LOG_FILE"
