# Historial de Versiones — Alpha

Todas las versiones compiladas del APK se publican en [GitHub Releases](https://github.com/manuelalv/Alpha/releases) y en la carpeta `downloads/`.

## [v0.3.0] — 2026-12-23 (*Silencio en la Niebla*)
### Añadido
- **Cinemática inicial 3D en tiempo real (`scenes/intro_cinematic.tscn`):** Mateo despierta en su cama (parpadeo inicial), observa el silencio absoluto y la niebla cubriendo su ventana, revisa el reloj detenido a las `03:17` junto al sobre `#407` y cruza la puerta hacia el *Pabellón Alpha*.
- **Opciones completas de Gráficos (`GraphicsSettings` + `GraphicsMenuPanel`):** disponibles en el menú principal y en el menú de pausa en vivo:
  - Presets `BAJO` / `MEDIO` / `ALTO` / `ULTRA (PC)`, Escala de Resolución 3D (`70%–115%`), Sombras Dinámicas, `MSAA 2x / 4x`, `Bloom / Glow`, Post-Procesado, Densidad de Niebla/Ceniza y Contador de FPS.
- **Pulido gráfico nivel PC:**
  - Texturas PBR 1024 px de **4 mapas** (`Albedo + Normal + Roughness + AO`), incluyendo **charcos húmedos reflectantes** en las baldosas del hospital.
  - Linterna realista de **doble cono suave + haz volumétrico** en la niebla (elimina el borde circular duro).
  - **Tonemapping ACES**, **Bloom HDR**, **filtrado anisotrópico 16×**, **atlas de sombras 4096 px**, pilastras de concreto (`wall_pillar.glb`), vigas de techo (`ceiling_beam.glb`) y planos de niebla flotante (`fog_wisp.png`).
  - Nuevos modelos 3D de Blender 4.0 para el dormitorio (`bedroom_bed.glb`, `nightstand.glb`, `bedroom_window.glb`).
- **Narrativa psicológica profundizada (4 pistas):** arco de culpa/memoria reprimida estilo *Silent Hill 2* sobre Mateo y Clara Reyes (`#407`), con nuevos sonidos sutiles (`room_silence`, `distant_thud`, `water_drip`) e interferencia de radio en puntos de memoria.
### Eliminado / Modificado
- **Eliminado el monstruo inicial** del Capítulo 1 para priorizar una entrada de terror psicológico lento, opresivo y coherente.
- **Menú principal limpiado:** eliminado el subtítulo `"SECTOR 01 — SURVIVAL HORROR"` y añadido botón **`GRÁFICOS`**.

## [v0.2.0] — 2026-12-23 (*Ecos de Santa Clara*)
- Pantallas de carga animadas estilo *Silent Hill*, historia inicial, 12 modelos Blender 4.0, texturas PBR base y joystick desplazado a la derecha.

## [v0.1.0] — 2026-12-23 (*Niebla Inicial*)
- Lanzamiento inicial jugable en Godot 4.8 + Blender 4.0 para Android horizontal.
