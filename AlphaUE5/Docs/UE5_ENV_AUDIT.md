# Auditoría de Entorno — Migración Alpha (Godot 4.8 → Unreal Engine 5)

**Fecha de auditoría:** 2026-12-25  
**Host:** Linux x86_64 (Ubuntu 24.04)  
**Recursos detectados:**
- **RAM:** 15 GiB total (~15 GiB disponibles) + 8.0 GiB Swap
- **CPU:** 4 núcleos
- **Disco:** 98 GB total / **83 GB libres** en `/`

---

## 1. Estado de Unreal Engine 5
- **Estado:** **NO INSTALADO** en esta máquina (`UnrealEditor-Cmd`, `UnrealEditor` y `RunUAT.sh` no existen en `/opt`, `/usr/local`, `/home/antigravity` ni en `$PATH`).
- **Requisitos para Fase 2 (importación headless + empaquetado Android):**
  - Instalar **Unreal Engine 5.4** (binario oficial precompilado para Linux, ~25–35 GB; compilar desde código fuente supera los 83 GB libres y 15 GiB de RAM).
  - Exportar `UE5_ROOT` apuntando a la raíz del motor (p. ej. `/opt/UnrealEngine`) para disponer de:
    - `$UE5_ROOT/Engine/Binaries/Linux/UnrealEditor-Cmd`
    - `$UE5_ROOT/Engine/Build/BatchFiles/RunUAT.sh`
    - `$UE5_ROOT/Engine/Extras/Android/SetupAndroid.sh`

## 2. Estado de Android SDK, NDK y Java (Actualizado en Fase 2)
| Componente | Estado actual | Ruta / Detalle | Acción requerida para UE 5.4 |
|---|---|---|---|
| `ANDROID_HOME` | **Instalado** | `/opt/android-sdk` (`platforms;android-34`, `35`, `36`; `build-tools;33.0.2`..`36.1.0`; `platform-tools` `37.0.1`) | Listo |
| `NDKROOT` | **Instalado** | `/opt/android-sdk/ndk/25.1.8937393` (`Android NDK 25.1.8937393`) | Listo |
| `CMake` | **Instalado** | `/opt/android-sdk/cmake/3.22.1/bin/cmake` (`3.22.1-g37088a8`) | Listo |
| `JAVA_HOME` | **Instalado (JDK 17)** | `/usr/lib/jvm/java-17-openjdk-amd64` (`openjdk 17.0.21.1`) | Listo |
| `Blender` | **Instalado** | Blender `4.0.2` + `/usr/bin/python3` `3.12.3` | Listo (19 FBX exportados) |
| `UE5_ROOT` | **Pendiente** | `/opt/UnrealEngine` (sin caché local; `81 GB` libres en `/`) | Ejecutar `./AlphaUE5/install_ue5_linux.sh <archivo_UE5_5.4.zip>` |

## 3. Comandos al instalar UE 5.4 Linux
```bash
# 1. Extraer y configurar UE 5.4 en /opt/UnrealEngine + SetupAndroid.sh
./AlphaUE5/install_ue5_linux.sh /ruta/a/Linux_Unreal_Engine_5.4.4.zip

# 2. Importar assets, construir /Game/Maps/PabellonAlpha y compilar APK Android
./AlphaUE5/Tools/build_android_apk.sh
```
