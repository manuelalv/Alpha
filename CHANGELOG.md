# Historial de Versiones — Alpha

Todas las versiones compiladas del APK se publican en [GitHub Releases](https://github.com/manuelalv/Alpha/releases) y en la carpeta `downloads/`.

## [v0.4.0] — 2026-12-23 (*El Maletín y el Plano*)
### Añadido
- **Pausa directa al Inventario estilo *Resident Evil 4* (`scripts/inventory_menu.gd`):**
  - **Modelo 3D en vivo de Mateo Reyes (`assets/models/mateo_character.glb`)** generado en Blender 4.0 dentro de un `SubViewport` giratorio 360° con iluminación de 3 puntos, chaqueta verde oliva de supervivencia, correa táctica, linterna en el hombro y radio en el cinturón.
  - **Monitor ECG animado** (estado `ESTABLE` / `ALERTA`) y **Maletín Táctico 6×4** con iconos propios de cada objeto (`Linterna Táctica`, `Radio 88.7`, `Talón #407`, `Plano del Pabellón`, `Llave de Archivos`, `Llave de Aislamiento`) e inspector interactivo.
  - **Pestañas integradas:** `MALETÍN`, `MAPA`, `DOCUMENTOS` (archivo de pistas leídas) y `GRÁFICOS` en vivo.
- **Plano Arquitectónico del Edificio estilo *Silent Hill 2* (`scripts/building_map_canvas.gd`):**
  - Mapa 1:1 del **Sanatorio Santa Clara — Pabellón Alpha (Planta 1)** con muros, salas visitadas/sin explorar, anexos sellados, anotaciones en bolígrafo rojo/verde, rosa de los vientos y **flecha + cono de visión en vivo** de la ubicación actual de Mateo.
- **Trazado de Rayos simulado + Relieve POM (`GraphicsSettings.ray_tracing_level`):**
  - **Parallax Occlusion Mapping (ray-marching por píxel)** con nuevos mapas de altura (`*_height.png`) para dar profundidad 3D real a juntas de azulejos, yeso descascarado y rejillas oxidadas.
  - **Sondas de reflejo (`ReflectionProbe` con proyección de caja)** + luces de rebote indirecto (GI simulado) en pasillo, Archivos y Aislamiento.
- **Llaves escondidas en el entorno estilo *Silent Hill*:** eliminadas las llaves flotantes a la vista.
  - **Llave de Archivos:** oculta en el **fondo falso del Casillero #02** (pistas en el Informe del Dr. Valdés y en el Casillero #03).
  - **Llave de Aislamiento:** escondida **bajo el colchón rasgado de la camilla** del Ala Este (pista en la transmisión de radio de Clara).
### Corregido
- Eliminado el cono translúcido gris de la linterna que cruzaba la esquina inferior derecha; haz físico mucho más limpio y definido.
- Corregido el texto de interacción inferior que se quedaba pegado al alejarse de un objeto.

## [v0.3.0] — 2026-12-23 (*Silencio en la Niebla*)
- Cinemática 3D inicial en el dormitorio, menú principal limpio con opciones completas de gráficos, eliminación del monstruo inicial y PBR 1024 px.

## [v0.2.0] — 2026-12-23 (*Ecos de Santa Clara*)
- Pantallas de carga animadas estilo *Silent Hill*, 12 modelos Blender 4.0, texturas PBR base y joystick ergonómico.

## [v0.1.0] — 2026-12-23 (*Niebla Inicial*)
- Lanzamiento inicial jugable en Godot 4.8 + Blender 4.0 para Android horizontal.
