# Alpha v0.7.0 (Unreal Engine 5.4.4 — Android arm64-v8a / Vulkan)

Registro oficial de compilación de la migración de **Alpha** desde Godot 4.8 a **Unreal Engine 5.4.4 (C++ / UMG / Blueprints)**.

## Hotfix v0.7.1-ue5 (Android 13/14/15 — Fix permiso `Storage`)
- **Archivo local:** `downloads/Alpha-v0.7.1-ue5.apk` (también en `AlphaUE5/Build/Android/AlphaUE5-arm64.apk`)
- **Descarga directa (Google Drive):** https://drive.google.com/file/d/11X3BF3vHbyRv7Ss5LkWPyANs235C4Ugx/view
- **Tamaño:** `167 MB` (`versionCode: 8`, `versionName: 0.7.1-ue5`)
- **SHA-256:** `349e9d602d461456075c43708d36bb06198c117650cea1cdc751fd53a6c245f6`
- **Corrección aplicada:** Se eliminó el permiso obsoleto `WRITE_EXTERNAL_STORAGE` (removido en Android 13+ / API 33+) y se limpió `com.epicgames.unreal.GameActivity.StartupPermissions` mediante `AlphaAndroid_UPL.xml` + `bUseExternalFilesDir=True`, evitando el bucle de *"Permission Required: Storage"* en `SplashActivity`.

## Artefacto APK anterior (v0.7.0-ue5)
- **Archivo local:** `downloads/Alpha-v0.7.0-ue5.apk`
- **Descarga directa (Google Drive):** https://drive.google.com/file/d/1pAYpN_s1Gcy0lIr6Rp3WxgCkJugCzGh-/view
- **Tamaño:** `167 MB` (`174,132,175 bytes`)
- **SHA-256:** `7f3e0b73fbdd1fdef976ef8a99b43b1cdafd0676849770c7cf3c97967988cc51`
- **Package ID:** `com.manuelalv.alpha`
- **ABI / Gráficos:** `arm64-v8a`, Vulkan Mobile HDR (`ASTC`), `SensorLandscape`, `minSdkVersion: 29`, `targetSdkVersion: 34`
- **Empaquetado autónomo:** `bPackageDataInsideApk=True` (`lib/arm64-v8a/libUnreal.so` + `assets/main.obb.png` de `37.7 MB` integrados dentro del `.apk`, sin OBB externo)

## Contenido compilado en v0.7.0
- **Motor:** Unreal Engine `5.4.4` compilado desde fuente en Linux (`UnrealPak`, `ShaderCompileWorker`, `UnrealEditor-Cmd`, binario nativo Android `arm64-v8a` con NDK `r25b / 25.1.8937393`, CMake `3.22.1`, OpenJDK `17`).
- **13 clases C++ (`AlphaUE5/Source/AlphaUE5/`):**
  - Jugador en primera persona (`AAlphaPlayerCharacter`) con `EnhancedInput`, linterna táctica de doble cono con sombras dinámicas reservadas y traza de interacción de `220 cm`.
  - Interfaz `IInteractableInterface`, puertas pivotadas (`AAlphaInteractiveDoor`), casilleros metálicos (`AAlphaInteractiveLocker`), objetos ocultos (`AAlphaHiddenPickup`), inventario en cuadrícula `7 × 4` con rotación `90°` (`UAlphaInventoryComponent`).
  - UI/UMG completa estilo *Resident Evil 4 Remake* (`AAlphaHUD`, `UAlphaTouchHUDWidget`, `UAlphaInventoryWidget`, `UAlphaBuildingMapWidget`, `UAlphaInspectModalWidget`, `AAlphaPreviewStage`).
- **91 assets importados/generados en modo headless (`AlphaUE5/Content/`):**
  - 19 mallas FBX (`SM_MateoReyes`, `SM_DoorFrame/Leaf`, `SM_LockerFrame/Door` con sockets `SOCKET_DoorHinge` y `SOCKET_HiddenItem`, mobiliario del sanatorio y objetos de inspección 360°).
  - 27 texturas PBR, 6 decals RGBA, 7 iconos 3D de inventario, 12 efectos de audio WAV (Mixkit), 3 materiales maestros (`M_SanatoriumPBR`, `M_SanatoriumDecal`, `M_TintedEmissive`) y 10 instancias.
  - Mapa `/Game/Maps/PabellonAlpha` (`PabellonAlpha.umap`) con las 5 salas del Sanatorio Santa Clara, 6 puertas interactivas + Reja Norte, 9 casilleros, llaves ocultas, documentos, iluminación fluorescente, niebla densa y exposición bloqueada.
  - Assets de UI `/Game/UI/`: `M_UI_FilmGrainVignette`, `RT_MateoPreview`, `WBP_TouchHUD`, `WBP_InventoryMenu`, `WBP_InspectModal`, `BP_MateoPreviewStage`.
