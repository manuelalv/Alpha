# Alpha — Build UE5 Android `v0.8.1-ue5` (Hotfix Crash de Arranque + Shaders PBR Triplanares)

## Resumen de compilación
- **Versión:** `0.8.1-ue5` (`versionCode: 10`)
- **Motor:** Unreal Engine 5.4.4 (Vulkan Mobile HDR ES3.1, `arm64-v8a`, ASTC)
- **Package ID:** `com.manuelalv.alpha` (`compileSdkVersion: 34`)
- **APK:** `downloads/Alpha-v0.8.1-ue5.apk` (**166 MB**)
- **SHA-256:** `69122a656baa4df2b3cd64f6bfc3db8df8afd3da67bf9aef2a49d629bac3a797`
- **Google Drive:** https://drive.google.com/file/d/1rtIjxoEBOinLHlvPJHcgQScUB47kY5xy/view

## Correcciones críticas sobre `v0.8.0-ue5` (video `Errores.mp4`)
1. **Crash instantáneo tras el logo de Unreal Engine (resuelto):**
   - Se recompiló `libUnrealEditor-AlphaUE5.so` en Linux y se realizó un `Cook` limpio completo desde cero para que los esquemas serializados de IoStore/Zen (`WBP_TouchHUD`, `WBP_InventoryMenu`, `WBP_InspectModal`, `BP_MateoPreviewStage`, `PabellonAlpha.umap`) coincidan **1:1** con las clases y propiedades C++ de `libUnreal.so` en Android (`UAlphaMainMenuWidget`, `BtnSettings`, `MainMenuWidgetClass`).
   - En `AAlphaHUD::BeginPlay()` se difirió `OpenMainMenu(false)` al siguiente tick mediante `GetTimerManager().SetTimerForNextTick(...)` para completar antes la inicialización de `PlayerController` y `Pawn`.
   - Se cambió el modo de entrada del Menú Principal a `FInputModeGameAndUI` y se oculta automáticamente el joystick virtual (`SetVirtualJoystickVisibility(false)`) mientras el Menú Principal o el Inventario están abiertos.
2. **Compilación limpia de shaders PBR triplanares en Android (`M_SanatoriumPBR`):**
   - Se asignaron texturas base acordes (`T_wall_hospital_albedo/roughness/normal/ao`) y tipo de muestreo `SAMPLERTYPE_MASKS` en `RoughnessTex` y `AOTex` dentro de `Tools/import_ue5_assets.py`.
   - Verificado en cook: **0 errores y 0 advertencias de materiales** en `SF_VULKAN_ES31_ANDROID`.
3. **Permisos Android 13/14/15 verificados:**
   - Sin `WRITE_EXTERNAL_STORAGE` / `READ_EXTERNAL_STORAGE` y `StartupPermissions=""` mediante `AlphaAndroid_UPL.xml`.
