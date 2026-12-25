#!/usr/bin/env bash
# AlphaUE5 — Variables de entorno verificadas para Unreal Engine 5.4 + Android (arm64-v8a)
# Uso: source AlphaUE5/ue5_android_env.sh

export ANDROID_HOME="/opt/android-sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"

export NDK_VERSION="25.1.8937393"
export NDKROOT="$ANDROID_HOME/ndk/$NDK_VERSION"
export ANDROID_NDK_ROOT="$NDKROOT"
export ANDROID_CMAKE_DIR="$ANDROID_HOME/cmake/3.22.1/bin"

export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
if [ -z "${UE5_ROOT:-}" ]; then
  if [ -d "/home/antigravity/UnrealEngine" ]; then
    export UE5_ROOT="/home/antigravity/UnrealEngine"
  else
    export UE5_ROOT="/opt/UnrealEngine"
  fi
fi

export PATH="$JAVA_HOME/bin:$ANDROID_CMAKE_DIR:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

echo "[AlphaUE5 Env]"
echo "  UE5_ROOT      = $UE5_ROOT ($([ -x "$UE5_ROOT/Engine/Binaries/Linux/UnrealEditor-Cmd" ] && echo OK || echo 'NO INSTALADO'))"
echo "  ANDROID_HOME  = $ANDROID_HOME ($([ -d "$ANDROID_HOME" ] && echo OK || echo FALTA))"
echo "  NDKROOT       = $NDKROOT ($([ -d "$NDKROOT" ] && echo OK || echo FALTA))"
echo "  CMAKE         = $ANDROID_CMAKE_DIR ($([ -x "$ANDROID_CMAKE_DIR/cmake" ] && echo OK || echo FALTA))"
echo "  JAVA_HOME     = $JAVA_HOME ($([ -x "$JAVA_HOME/bin/java" ] && "$JAVA_HOME/bin/java" -version 2>&1 | head -n 1 || echo FALTA))"
