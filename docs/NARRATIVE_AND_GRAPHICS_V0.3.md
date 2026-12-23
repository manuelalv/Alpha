# Investigación Narrativa y Pulido Gráfico estilo PC — Alpha (`v0.3.0`)

## 1. Psicología y Ritmo Narrativo (*Silent Hill 2*)
El terror psicológico clásico de *Team Silent* no lanza un monstruo al segundo uno. Sus pilares aplicados a **Alpha `v0.3.0`** son:
- **Despertar liminal y silencio absoluto:** La cinemática 3D inicial (`scenes/intro_cinematic.tscn`) comienza con Mateo abriendo los ojos en su propia cama mientras el reloj está detenido a las `03:17`, la calle desapareció tras la niebla y no existe ningún sonido urbano. La puerta de su apartamento conduce de forma onírica directamente al *Pabellón Alpha*.
- **Cero monstruos apresurados en el arranque:** Se eliminó por completo la entidad inicial del pasillo. La tensión nace del silencio, goteras con eco, golpes metálicos lejanos detrás de puertas cerradas y la interferencia de la radio `88.7` en puntos cargados de memoria.
- **Culpa y memoria reprimida (arco de Mateo y Clara Reyes):** Las **4 pistas** del Capítulo 1 siembran un giro psicológico al estilo *Silent Hill 2*: las iniciales `M. R.` en la autorización de ingreso `#407`, la etiqueta rasgada en la silla de ruedas (*"Prometiste volver al amanecer"*), el informe confidencial del Dr. Valdés y la transmisión de Clara.

## 2. Técnicas de Pulido Gráfico estilo PC en Godot 4 (Android)
Para acercar la calidad visual de `GL Compatibility` en Android al acabado de PC sin sacrificar estabilidad:
1. **Materiales PBR de 4 mapas a 1024 px (`Albedo + Normal + Roughness + AO`):** El piso del hospital incluye **charcos húmedos reflectantes** (`roughness ~0.11`) junto a baldosas secas mates y oclusión ambiental en las juntas.
2. **Iluminación realista de linterna (doble cono + haz volumétrico):** Sustitución del círculo cortante por un foco central suave (`spot_angle = 24°`, atenuación `2.6`) combinado con un halo amplio (`48°`) y un cono aditivo tenue que atraviesa la niebla.
3. **Tonemapping ACES + HDR Bloom + Filtrado Anisotrópico 16× + Atlas de sombras 4096 px:** Negros profundos, reflejos naturales en los azulejos húmedos y resplandor realista en tubos fluorescentes y luces de emergencia.
4. **Relieve arquitectónico real y niebla por capas:** Pilastras de concreto (`wall_pillar.glb`), vigas estructurales (`ceiling_beam.glb`) y planos suaves de niebla flotante (`fog_wisp.png`) que aportan volumen.
5. **Menú completo de Gráficos (`GraphicsSettings`):** Permite elegir en vivo entre `BAJO`, `MEDIO`, `ALTO` y `ULTRA (PC)`, escala de resolución 3D (`70%–115%`), sombras dinámicas, `MSAA 2x/4x`, `Bloom`, post-procesado cinemático, densidad de niebla y contador de FPS.
