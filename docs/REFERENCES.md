# Referencias de Diseño — Estilo Silent Hill (Alpha)

Notas recopiladas mediante `/browser` para guiar la dirección artística, de sonido y de optimización en futuros commits de **Alpha**.

## 1. Paleta de color e iluminación
- **Mundo de niebla (Fog World):** bajo contraste, frío y desaturado. Niebla **gris-lila pálida / gris ceniza**, interiores gris-verdoso apagado, concreto húmedo.
- **Niebla de profundidad cercana:** la niebla arranca a pocos pasos del jugador para disolver pasillos y hacer que las amenazas emerjan gradualmente.
- **Contraste de linterna:** interiores muy oscuros recortados por un cono duro y funcional (`SpotLight3D`).
- **Otherworld y acentos:** óxido naranja, marrón oscuro descascarado, hierro corroído y abismo negro. Rojo profundo reservado para alertas/peligro.
- **Acabado mate + grano:** evitar superficies brillosas; añadir grano de película fino / *dithering* para evitar *banding* en la niebla en pantallas móviles.

## 2. Motivos ambientales icónicos
- Calles y pasillos abandonados con ceniza/polvo flotando en el aire.
- **Rejas de cadena (*chain-link fences*)**, tuberías oxidadas, pintura descascarada y pisos metálicos de rejilla.
- **Casilleros metálicos**, puertas de hospital con ventanilla, barriles corroídos y **luces fluorescentes parpadeantes**.
- **Audio:** drones industriales graves, sirenas distantes y **estática de radio de bolsillo**.

## 3. Mecánicas y UI survival horror
- **HUD minimalista:** pantalla lo más limpia posible durante la exploración.
- **Radio de bolsillo como radar de tensión:** estática blanca que escala al acercarse la entidad, incluso a través de paredes y niebla.
- **Notas y transmisión de radio:** paneles oscuros sobrios con tipografía limpia.
- **Ritmo tenso:** exploración lenta, llaves, candados y tensión psicológica por encima de *jumpscares* constantes.

## 4. Buenas prácticas en Godot 4 para Android
- Usar **Depth Fog** (`Environment.FOG_MODE_EXPONENTIAL`) en el renderizador **GL Compatibility** (evitar `VolumetricFog`, que es exclusivo de Forward+).
- Respetar el límite de luces móviles por malla (mantener pocas `OmniLight3D` y una `SpotLight3D` dedicada con sombra para la linterna).
- Usar `CPUParticles3D` para ceniza/polvo por máxima compatibilidad en GPUs Android.
- Combinar niebla densa con un shader ligero de **grano + viñeta** para eliminar el *banding* de color.
