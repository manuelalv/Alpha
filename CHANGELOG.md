# Historial de Versiones — Alpha

Todas las versiones compiladas del APK se publican en [GitHub Releases](https://github.com/manuelalv/Alpha/releases) y en la carpeta `downloads/`.

## [v0.5.0] — 2026-12-23 (*Puertas Adentro*)
### Añadido
- **Interiores explorables y puertas interactivas reales (`InteractiveDoor`):**
  - El *Pabellón Alpha* ahora cuenta con **5 salas reales** conectadas por puertas con bisagra animada y sonido de chirrido oxidado (`door_creak.wav`): **Pasillo Central**, **Enfermería (Este Sur)**, **Sala de Archivos (Oeste Centro)**, **Habitación 407 — Cuarto de Clara (Oeste Norte, cerrada con llave)** y **Ala de Aislamiento (Este Norte)**.
  - Las puertas bloqueadas o selladas (como *Habitación 407* sin su llave o el *Acceso Sur*) reproducen una **animación de forcejeo/traqueteo metálico** (`door_locked.wav`).
- **Casilleros abribles y casilleros atascados (`InteractiveLocker`):**
  - **9 casilleros metálicos interactivos** con puerta real pivotada. Los casilleros abiertos giran revelando sus estantes interiores y llaves escondidas; los casilleros oxidados ejecutan una **animación visible de tirón y rebote** cuando no logran abrirse.
- **Animación de "Inspeccionar 3D" estilo *Resident Evil* (`InspectModal`):**
  - Visor 3D a pantalla completa con animación de entrada (zoom + giro), rotación libre 360° en 2 ejes, botón `ACERCAR / ALEJAR` y **descubrimiento de detalles ocultos en el reverso** al girar objetos (se activa al recoger llaves y desde el botón `INSPECCIONAR 3D` del inventario).
- **Mateo Reyes esculpido orgánicamente (`tools/generate_mateo.py`):**
  - Rediseño completo en Blender 4.0 con **Subdivision Surface (nivel 2)**, sombreado suave, proporciones anatómicas naturales, rostro esculpido, cabello en mechones, solapas y pliegues de chaqueta.
### Corregido / Mejorado
- **Inventario 100% pantalla completa (*edge-to-edge*) estilo *Resident Evil 4 Remake*:** solucionado el recorte en pantallas 20:9; ahora ocupa todo el ancho/alto sin solapar ningún botón del HUD de juego.
- **Mapa arquitectónico actualizado 1:1:** ahora muestra las 5 salas reales, el estado de las puertas interactivas (verde/rojo) y todas las llaves halladas.

## [v0.4.0] — 2026-12-23 (*El Maletín y el Plano*)
- Inventario estilo RE4, plano arquitectónico Silent Hill 2, llaves ocultas y trazado de rayos simulado (POM + ReflectionProbes).

## [v0.3.0] — 2026-12-23 (*Silencio en la Niebla*)
- Cinemática 3D inicial en el dormitorio, menú principal limpio con opciones de gráficos, eliminación del monstruo inicial y PBR 1024 px.

## [v0.2.0] — 2026-12-23 (*Ecos de Santa Clara*)
- Pantallas de carga animadas, historia base, 12 modelos Blender 4.0 y joystick ergonómico.

## [v0.1.0] — 2026-12-23 (*Niebla Inicial*)
- Lanzamiento inicial jugable en Godot 4.8 + Blender 4.0 para Android horizontal.
