# Plan de Mejora de Assets y Biblia Narrativa — Alpha (`v0.2.0`)

## 1. Historia: *Sanatorio Santa Clara — Pabellón Alpha*
- **Protagonista:** Mateo Reyes.
- **Detonante:** Tres años tras el cierre del Sanatorio Santa Clara, Mateo recibe un talón de ingreso manchado de ceniza correspondiente a su hermana desaparecida, **Clara Reyes (Expediente #407)**, junto a una grabación de radio entrecortada.
- **Capítulo 1 (*Pabellón de Admisión*):** Mateo queda atrapado tras entrar al pabellón. Debe reconstruir el paradero de Clara mediante notas clínicas y una transmisión de radio, reunir las **2 llaves maestras oxidadas** (*Archivos* y *Aislamiento Este*) y cruzar la **Reja Norte** hacia el *Patio de Ceniza* mientras evita a **El Vigía**.

## 2. Mejoras de Assets 3D (Blender 4.0 + Texturas PBR)
- **Rediseño con detalle y texturas PBR:** `rusty_locker`, `hospital_door`, `chainlink_fence`, `fluorescent_fixture`, `old_barrel`, `pocket_radio`, `key_item`, `stalker_entity`.
- **Nuevos props clínicos y arquitectónicos:** `wheelchair.glb`, `hospital_gurney.glb`, `wooden_desk.glb`, `wall_pipes.glb`.
- **Texturas PBR de arquitectura (`assets/textures/`):** azulejos hospitalarios sucios + yeso descascarado, baldosas agrietadas, concreto húmedo y rejilla oxidada *Otherworld*, cada una con *normal map* generado proceduralmente.

## 3. Controles y Pantallas de Carga
- Joystick desplazado a la derecha (`offset_left = 104`) para mayor comodidad en pantallas 20:9.
- Pantalla de carga animada estilo *Silent Hill* (`scenes/loading_screen.tscn`) con emblema giratorio, onda de estática, ceniza flotante, citas narrativas y carga asíncrona.
