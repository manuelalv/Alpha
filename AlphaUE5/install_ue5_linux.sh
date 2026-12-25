#!/usr/bin/env bash
# AlphaUE5 — Instalador/configurador de Unreal Engine 5.4 precompilado para Linux en /opt/UnrealEngine
# Uso:
#   ./AlphaUE5/install_ue5_linux.sh /ruta/a/Linux_Unreal_Engine_5.4.4.zip
#   ./AlphaUE5/install_ue5_linux.sh /ruta/a/Linux_Unreal_Engine_5.4.4.tar.gz
#   ./AlphaUE5/install_ue5_linux.sh --verify

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UE5_TARGET="${UE5_ROOT:-/opt/UnrealEngine}"

source "$SCRIPT_DIR/ue5_android_env.sh"

verify_install() {
  local ok=1
  for bin in \
    "$UE5_TARGET/Engine/Binaries/Linux/UnrealEditor-Cmd" \
    "$UE5_TARGET/Engine/Build/BatchFiles/RunUAT.sh" \
    "$UE5_TARGET/Engine/Extras/Android/SetupAndroid.sh"; do
    if [ -x "$bin" ]; then
      echo "  [OK] $bin"
    else
      echo "  [FALTA] $bin"
      ok=0
    fi
  done
  if [ "$ok" -eq 1 ]; then
    echo "[AlphaUE5] Unreal Engine 5 listo en $UE5_TARGET."
    return 0
  fi
  echo "[AlphaUE5] Unreal Engine 5 aún no está instalado en $UE5_TARGET."
  return 1
}

if [ "${1:-}" = "--verify" ] || [ $# -eq 0 ]; then
  echo "Uso: $0 <archivo_UE5_Linux.zip|.tar.gz>  |  $0 --verify"
  echo "Descarga oficial precompilada (requiere cuenta Epic Games):"
  echo "  https://www.unrealengine.com/en-US/linux"
  verify_install || true
  exit 0
fi

ARCHIVE="$1"
if [ ! -f "$ARCHIVE" ]; then
  echo "[Error] No existe el archivo: $ARCHIVE" >&2
  exit 1
fi

AVAIL_GB=$(df -BG --output=avail /opt | tail -n 1 | tr -dc '0-9')
echo "[AlphaUE5] Espacio disponible en /opt: ${AVAIL_GB} GB"
if [ "$AVAIL_GB" -lt 35 ]; then
  echo "[Error] Se recomiendan al menos 35 GB libres para extraer UE 5.4 Linux." >&2
  exit 1
fi

sudo mkdir -p "$UE5_TARGET"
sudo chown -R "$(id -u):$(id -g)" "$UE5_TARGET"

echo "[AlphaUE5] Extrayendo $ARCHIVE -> $UE5_TARGET ..."
case "$ARCHIVE" in
  *.zip)
    unzip -q "$ARCHIVE" -d "$UE5_TARGET"
    ;;
  *.tar.gz|*.tgz)
    tar -xzf "$ARCHIVE" -C "$UE5_TARGET"
    ;;
  *)
    echo "[Error] Formato no soportado (usa .zip o .tar.gz): $ARCHIVE" >&2
    exit 1
    ;;
esac

# Si el archivo extrajo una única subcarpeta (p. ej. Linux_Unreal_Engine_5.4.4/), aplanamos a $UE5_TARGET
if [ ! -d "$UE5_TARGET/Engine" ]; then
  SUBDIR=$(find "$UE5_TARGET" -maxdepth 2 -type d -name "Engine" | head -n 1 | xargs -r dirname)
  if [ -n "${SUBDIR:-}" ] && [ "$SUBDIR" != "$UE5_TARGET" ]; then
    echo "[AlphaUE5] Normalizando raíz desde $SUBDIR -> $UE5_TARGET"
    shopt -s dotglob
    mv "$SUBDIR"/* "$UE5_TARGET"/
    rmdir "$SUBDIR" || true
    shopt -u dotglob
  fi
fi

chmod +x "$UE5_TARGET/Engine/Binaries/Linux/UnrealEditor-Cmd" \
         "$UE5_TARGET/Engine/Build/BatchFiles/RunUAT.sh" \
         "$UE5_TARGET/Engine/Extras/Android/SetupAndroid.sh" 2>/dev/null || true

echo "[AlphaUE5] Ejecutando SetupAndroid.sh con NDK $NDK_VERSION y JDK 17..."
"$UE5_TARGET/Engine/Extras/Android/SetupAndroid.sh" || true

verify_install
echo "[AlphaUE5] Siguiente paso: ./AlphaUE5/Tools/build_android_apk.sh"
