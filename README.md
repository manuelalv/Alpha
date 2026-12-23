<p align="center">
  <img src="assets/images/banner.jpg" alt="Alpha — Banner" width="100%" />
</p>

<h1 align="center">ALPHA</h1>

<p align="center">
  <strong>Survival horror en primera persona estilo <em>Silent Hill</em> para Android</strong><br/>
  Desarrollado en <strong>Godot 4.8</strong> con modelos 3D generados en <strong>Blender 4.0</strong>.
</p>

<p align="center">
  <a href="https://github.com/manuelalv/Alpha/releases/latest">
    <img src="https://img.shields.io/badge/Descargar%20APK-v0.1.0-8b1e1b?style=for-the-badge&logo=android" alt="Descargar APK v0.1.0" />
  </a>
  <img src="https://img.shields.io/badge/Godot-4.8-478cbf?style=for-the-badge&logo=godotengine&logoColor=white" alt="Godot 4.8" />
  <img src="https://img.shields.io/badge/Blender-4.0-f5792a?style=for-the-badge&logo=blender&logoColor=white" alt="Blender 4.0" />
  <img src="https://img.shields.io/badge/Orientaci%C3%B3n-Horizontal-3a3f3b?style=for-the-badge" alt="Horizontal" />
</p>

---

## Descargar el APK

Puedes descargar la versión compilada más reciente directamente desde GitHub:

- **Descarga directa (sin redirección):** [`Alpha-v0.1.0.apk`](https://raw.githubusercontent.com/manuelalv/Alpha/main/downloads/Alpha-v0.1.0.apk) (34.06 MB, Android `arm64-v8a`, orientación horizontal).
- **Si tu navegador se congela al descargar:** abre la [página del archivo en GitHub](https://github.com/manuelalv/Alpha/blob/main/downloads/Alpha-v0.1.0.apk) y pulsa el icono de descarga (*Download raw file*), o ábrelo en **Chrome / Brave completo** (fuera de la pestaña integrada).
- Página del Release: [`v0.1.0`](https://github.com/manuelalv/Alpha/releases/tag/v0.1.0) · Historial completo en [CHANGELOG.md](CHANGELOG.md).

> **Instalación en Android:** Descarga `Alpha-v0.1.0.apk`, ábrelo y permite la instalación de orígenes desconocidos si el sistema lo solicita.

---

## Arte Conceptual y Atmósfera

| Pasillo de Admisión (Niebla + Linterna) | Alcoba *Otherworld* (Óxido + Radio) |
| :---: | :---: |
| ![Pasillo Alpha](assets/images/corridor.jpg) | ![Otherworld Alpha](assets/images/otherworld.jpg) |

*(Imágenes de dirección artística y presentación del proyecto. Los escenarios jugables actuales en `v0.1.0` utilizan modelos 3D ligeros generados con Blender y niebla exponencial optimizada para móviles).*

---

## Características de `v0.1.0`

- **Atmósfera *Silent Hill* en móvil:** niebla exponencial densa gris-ceniza, partículas de ceniza flotante, luces fluorescentes parpadeantes y shader de grano + viñeta.
- **Radio de bolsillo como alerta:** la estática y el pulso visual de peligro se intensifican conforme la entidad acechante se acerca entre la niebla.
- **Modelos 3D propios hechos en Blender (`tools/generate_assets.py`):** casilleros oxidados, rejas de cadena, barriles metálicos, radio de bolsillo, puertas de hospital, llaves, lámparas fluorescentes y la entidad acechante.
- **Audio procedural (`tools/generate_audio.py`):** dron industrial grave, estática de radio, clic mecánico de linterna, pasos húmedos y sirena distante.
- **Objetivo jugable del Sector 01:** explora la sala de archivos y el sector este (*Otherworld*), escucha la transmisión de la radio, recoge las **2 llaves oxidadas** y cruza la **Reja Norte**.

---

## Controles (Horizontal)

| Acción | Android (Táctil) | PC (Pruebas) |
| :--- | :--- | :--- |
| **Moverse** | Joystick virtual (izquierda) | `W` `A` `S` `D` |
| **Mirar** | Deslizar en la mitad derecha | Ratón |
| **Linterna** | Botón `LUZ` | `F` |
| **Correr** | Mantener `CORRER` | `Shift` |
| **Interactuar** | Botón contextual `USAR` | `E` |
| **Pausa** | Botón `❚❚` (arriba derecha) | `Esc` |

---

## Estructura del Proyecto

```text
Alpha/
├── assets/
│   ├── audio/        # Efectos y drones .wav procedurales
│   ├── icons/        # Iconos Android (192px, 512px)
│   ├── images/       # Banner y arte conceptual del proyecto
│   └── models/       # Modelos .glb exportados desde Blender 4.0
├── docs/
│   └── REFERENCES.md # Referencias de diseño Silent Hill y Godot móvil
├── scenes/           # Escenas de Godot (main_menu.tscn, world.tscn)
├── scripts/          # GDScript (player, stalker, world, joystick, version_info)
├── shaders/          # Shader de grano + viñeta + pulso de peligro
├── tools/            # Scripts para Blender, audio y compilación de APK
├── CHANGELOG.md
├── VERSION
├── export_presets.cfg
└── project.godot
```

---

## Compilar el APK localmente

```bash
# 1. (Opcional) Regenerar assets 3D en Blender y audio
blender --background --python tools/generate_assets.py
python3 tools/generate_audio.py

# 2. Exportar y firmar el APK usando Godot 4.8 headless
./tools/build_apk.sh
```

---

## Hoja de Ruta (Próximas Versiones)

- **`v0.2.0`:** Texturas PBR oxidadas y hormigón descascarado horneadas en Blender + mapa en papel del Sector 01.
- **`v0.3.0`:** Segundo nivel conectado (*Patio en la Niebla* exterior), nuevo enemigo y batería limitada de linterna.
- **`v0.4.0`:** Animaciones esqueléticas en Blender, sistema de notas coleccionables y guardado local.
