# Alpha — Build UE5 Android `v0.8.0-ue5`

## Resumen de compilación
- **Versión:** `0.8.0-ue5` (`versionCode: 9`)
- **Motor:** Unreal Engine 5.4.4 (Vulkan Mobile HDR, `arm64-v8a`, ASTC)
- **Package ID:** `com.manuelalv.alpha` (`compileSdkVersion: 34`)
- **APK:** `downloads/Alpha-v0.8.0-ue5.apk` (**166 MB**)
- **SHA-256:** `b4b8f0993a7ac8d0f2f6526c146052618d4016735058dd24bc72b7a04ee61e37`
- **Google Drive:** https://drive.google.com/file/d/1YrW8xGctH3v4uWzah3gUn-3uxC0SusZj/view

## Correcciones aplicadas respecto a `v0.7.1` (basadas en `Errores.mp4`)
1. **Iluminación y exposición calibradas (adiós pantalla blanca cegadora):**
   - `PointLight` del nivel cambiados a `ELightUnits::Lumens` (`165–280 lm` en lugar de `2400 Unitless`).
   - Linterna táctica calibrada (`750 lm` foco interno + `160 lm` halo exterior).
   - Estudio 3D de Mateo (`AAlphaPreviewStage`) calibrado (`320 / 150 / 65 lm`).
   - `r.DefaultFeature.AutoExposure.ExtendDefaultLuminanceRange=False` + `Bias=-0.35` + niebla densa oscura estilo *Silent Hill*.
2. **Texturas PBR reales y proyección triplanar:**
   - `M_SanatoriumPBR` actualizado a proyección triplanar en espacio de mundo (`WorldPosition / WorldTileSizeCm`) eliminando el estiramiento de muros y suelos.
   - 13 instancias PBR asignadas a `SM_MateoReyes` y materiales PBR reales a casilleros, puertas, mobiliario, llaves, camillas y lámparas.
3. **Menú Principal y Menú de Ajustes reales:**
   - Nueva clase `UAlphaMainMenuWidget`: arranca en pantalla de título oscura `ALPHA` con `JUGAR` (transición fade-in al despertar), `AJUSTES` (presets `BAJO / MEDIO / ALTO`, Sombras Linterna, Bloom HDR, Contador FPS, Sensibilidad de Cámara y Volumen Maestro) y `SALIR`.
   - Botón `AJUSTES` accesible también durante la partida en `UAlphaTouchHUDWidget`.
4. **Inventario RE4R y Mapa limpios:**
   - Fondo oscuro opaco (`SolidDarkBackdrop`) en `UAlphaInventoryWidget` y eliminación de rayas diagonales (moiré) en `M_UI_FilmGrainVignette`.
5. **Controles táctiles Android operativos:**
   - Enlace directo de `Gamepad_LeftX/Y` y `Gamepad_RightX/Y` al virtual joystick de UE5 + rotación táctil libre arrastrando la mitad derecha de la pantalla.
6. **Sin textos rojos de depuración ni bloqueo de permisos:**
   - `GAreScreenMessagesEnabled = false` en `AAlphaGameMode::BeginPlay()` y eliminación de los 3 `BoxReflectionCapture` sin compilar.
   - Parche permanente `AlphaAndroid_UPL.xml` verificado (`StartupPermissions=""`, sin `WRITE_EXTERNAL_STORAGE`).
