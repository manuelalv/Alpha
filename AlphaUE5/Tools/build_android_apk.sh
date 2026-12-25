#!/usr/bin/env bash
# AlphaUE5 — Pipeline headless completo:
#   1) Importar 19 FBX + texturas PBR/Decals/UI + audio WAV en UE5 (import_ue5_assets.py)
#   2) Construir proceduralmente /Game/Maps/PabellonAlpha (build_pabellon_alpha.py)
#   3) Generar UI/UMG (M_UI_FilmGrainVignette, WBP_*, RT_MateoPreview, BP_MateoPreviewStage) (build_ui_assets.py)
#   4) Compilar, cocinar y empaquetar APK Android arm64-v8a Vulkan -> AlphaUE5/Build/Android/

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
UPROJECT="$PROJECT_DIR/AlphaUE5.uproject"
ARCHIVE_DIR="$PROJECT_DIR/Build/Android"

source "$PROJECT_DIR/ue5_android_env.sh"

UE_CMD="$UE5_ROOT/Engine/Binaries/Linux/UnrealEditor-Cmd"
RUN_UAT="$UE5_ROOT/Engine/Build/BatchFiles/RunUAT.sh"

for req in "$UE_CMD" "$RUN_UAT"; do
  if [ ! -x "$req" ]; then
    echo "[Error] Falta ejecutable de Unreal Engine 5: $req" >&2
    echo "        Instala UE 5.4 con: ./AlphaUE5/install_ue5_linux.sh <archivo_UE5_Linux.zip>" >&2
    exit 1
  fi
done

if [ ! -d "$NDKROOT" ] || [ ! -x "$JAVA_HOME/bin/java" ]; then
  echo "[Error] Toolchain Android incompleto (NDKROOT=$NDKROOT, JAVA_HOME=$JAVA_HOME)." >&2
  exit 1
fi

mkdir -p "$ARCHIVE_DIR"

if [ ! -f "$PROJECT_DIR/Binaries/Linux/libUnrealEditor-AlphaUE5.so" ] || [ ! -f "$PROJECT_DIR/Binaries/Linux/UnrealEditor.modules" ]; then
  echo "=== [0/4] Compilando módulo C++ AlphaUE5Editor (Linux Development, -Module=AlphaUE5) ==="
  "$UE5_ROOT/Engine/Build/BatchFiles/Linux/Build.sh" AlphaUE5Editor Linux Development \
    -Project="$UPROJECT" -Module=AlphaUE5 -DisableDebugInfo -MaxParallelActions=3
else
  echo "=== [0/4] Módulo C++ AlphaUE5Editor ya compilado (Binaries/Linux/libUnrealEditor-AlphaUE5.so OK) ==="
fi

echo "=== [1/4] Importando FBX, texturas PBR/decals/UI, audio y materiales base ==="
"$UE_CMD" "$UPROJECT" \
  -run=pythonscript \
  -script="$SCRIPT_DIR/import_ue5_assets.py" \
  -nop4 -unattended -nosplash -NullRHI -stdout -FullStdOutLogOutput

echo "=== [2/4] Construyendo mapa /Game/Maps/PabellonAlpha ==="
"$UE_CMD" "$UPROJECT" \
  -run=pythonscript \
  -script="$SCRIPT_DIR/build_pabellon_alpha.py" \
  -nop4 -unattended -nosplash -NullRHI -stdout -FullStdOutLogOutput

echo "=== [3/4] Generando materiales UI, WidgetBlueprints y BP_MateoPreviewStage ==="
"$UE_CMD" "$UPROJECT" \
  -run=pythonscript \
  -script="$SCRIPT_DIR/build_ui_assets.py" \
  -nop4 -unattended -nosplash -NullRHI -stdout -FullStdOutLogOutput

echo "=== [4a/4] Compilando binario nativo AlphaUE5 para Android (arm64-v8a, NDK r25b) ==="
"$UE5_ROOT/Engine/Build/BatchFiles/Linux/Build.sh" AlphaUE5 Android Development \
  -Project="$UPROJECT" -DisableDebugInfo -MaxParallelActions=3

echo "=== [4b/4] Cocinando assets, empaquetando PAK y generando APK Android (Vulkan, ASTC) ==="
"$RUN_UAT" BuildCookRun \
  -project="$UPROJECT" \
  -noP4 \
  -platform=Android \
  -cookflavor=ASTC \
  -clientconfig=Development \
  -nobuild -skipbuildeditor -nocompileeditor \
  -cook -allmaps -stage -pak -package -archive \
  -archivedirectory="$ARCHIVE_DIR"

echo "=== APK generados en $ARCHIVE_DIR ==="
find "$ARCHIVE_DIR" -maxdepth 3 -name "*.apk" -exec ls -lh {} +
find "$ARCHIVE_DIR" -maxdepth 3 -name "*.apk" -exec sha256sum {} +
