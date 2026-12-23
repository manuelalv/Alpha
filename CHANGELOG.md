# Historial de Versiones — Alpha

Todas las versiones compiladas del APK se publican en [GitHub Releases](https://github.com/manuelalv/Alpha/releases) y en la carpeta `downloads/`.

## [v0.2.0] — 2026-12-23 (*Ecos de Santa Clara*)
### Añadido
- **Historia narrativa coherente (*Sanatorio Santa Clara — Pabellón Alpha*):**
  - Prólogo interactivo omitible (`scenes/prologue.tscn`) que presenta a **Mateo Reyes**, la desaparición de su hermana **Clara (Expediente #407)** y la grabación en la frecuencia `88.7`.
  - **3 pistas/documentos narrativos** distribuidos con sentido: *Registro de Ingreso #407* (Recepción), *Informe del Dr. Valdés* (Archivos) y *Transmisión de Clara* (Radio de bolsillo en Aislamiento).
  - **Evento de sirena *Otherworld*:** al recoger la segunda llave, la sirena resuena, la niebla se torna rojiza-ceniza más densa y **El Vigía** aumenta su rango de persecución.
- **Pantallas de carga animadas estilo *Silent Hill* (`scenes/loading_screen.tscn` + `SceneLoader`):**
  - Emblema giratorio clínico/oculto, onda de estática en tiempo real, ceniza flotante, grano de película, citas psicológicas y carga asíncrona con `ResourceLoader.load_threaded_request`.
- **Plan de mejora de assets + texturas PBR (`tools/generate_textures.py` + `docs/ASSET_AND_STORY_PLAN.md`):**
  - **10 texturas PBR** (Albedo + Normal Maps) para paredes de azulejo/yeso descascarado, baldosas agrietadas, concreto húmedo, rejilla *Otherworld* y metal oxidado.
  - **8 modelos de Blender 4.0 rediseñados** con mayor detalle y texturas embebidas (casillero entreabierto, reja romboidal con alambre de púas y candado, radio transistor 80s, puerta con kickplate y ventanilla, *El Vigía* vendado con abrazadera metálica).
  - **4 nuevos props 3D de Blender 4.0:** `wheelchair.glb` (silla de ruedas), `hospital_gurney.glb` (camilla médica), `wooden_desk.glb` (escritorio con expedientes) y `wall_pipes.glb` (tuberías oxidadas).
### Mejorado
- **Joystick virtual desplazado hacia la derecha** (`offset_left = 104`) para una ergonomía mucho más cómoda en teléfonos panorámicos (20:9).

## [v0.1.0] — 2026-12-23 (*Niebla Inicial*)
### Añadido
- Proyecto base en **Godot 4.8** (`GL Compatibility`) en orientación **horizontal** para Android.
- **8 modelos 3D procedurales generados con Blender 4.0** (`.glb`) y **6 sonidos procedurales** (`.wav`).
- Nivel jugable **Sector 01 — Pasillo de Admisión**, controles táctiles, linterna, radio con estática y objetivo de 2 llaves.
