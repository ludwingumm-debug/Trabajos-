# Video cinematográfico vertical (45 s, 9:16)

`fe-y-luz_45s_9x16.mp4` — 1080 × 1920, 24 fps, H.264, 45 s, sin audio y sin texto.

`fe-y-luz_45s_9x16_versiculos.mp4` — el mismo video con un versículo por escena, que aparece y se desvanece suavemente:

| Escena | Versículo |
|---|---|
| Puerta | «He aquí, yo estoy a la puerta y llamo» — Apocalipsis 3:20 |
| Biblia | «Lámpara es a mis pies tu palabra» — Salmo 119:105 |
| Camino | «Yo soy el camino, la verdad y la vida» — Juan 14:6 |
| Vela | «Yo soy la luz del mundo» — Juan 8:12 |
| Oración | «Clama a mí, y yo te responderé» — Jeremías 33:3 |

Versiones con música (la canción «LOVER» desde el inicio, con volumen normalizado y fundido de salida junto al fundido a negro):

- `fe-y-luz_45s_9x16_versiculos_cancion.mp4` — con versículos y canción.
- `fe-y-luz_45s_9x16_cancion.mp4` — sin texto, con canción.

Cinco escenas conectadas con fundidos lentos de 2 s y el mismo estilo en todo el video: aspecto de película de 35 mm, gradación dorada cálida, grano de película, profundidad de campo reducida, movimiento lento, iluminación tenue y partículas doradas de polvo flotando. Sin texto, sin marcas de agua y sin rostros visibles.

| Tiempo | Escena |
|---|---|
| 0–5 s | Habitación oscura; una puerta rústica se abre sola y la luz dorada se derrama por el piso de madera. La cámara avanza hacia la puerta. |
| 5–15 s | Biblia de cuero abierta sobre una mesa; una mano pasa las páginas a la luz de una vela. |
| 15–30 s | Una persona camina de espaldas por un camino de tierra entre campos al atardecer, con destellos del sol y la hierba movida por el viento. |
| 30–40 s | Primer plano de una vela blanca encendida en la oscuridad, con bokeh dorado al fondo. |
| 40–45 s | Manos juntas en oración sobre la Biblia abierta, de perfil y a contraluz dorado desde arriba, con los antebrazos visibles, y fundido a negro. |

![Línea de tiempo](linea-de-tiempo.png)

## Cómo se generó

Todo es procedural: no hay material grabado ni imágenes de terceros. Cada escena es un shader GLSL (trazado de rayos y raymarching) que corre en Chromium sin interfaz (WebGL2 por software). Encima de cada escena se aplica la misma posproducción:

- profundidad de campo (bokeh);
- rayos de luz;
- bloom y halación;
- gradación cálida con tone mapping filmico;
- polvo dorado;
- viñeta;
- grano y vaivén de película.

Los fotogramas se codifican con ffmpeg.

- `fuente/shaders/` — `common.glsl` (utilidades), `scene1.glsl`…`scene5.glsl`, `book.glsl` (la Biblia) y `hand.glsl` (la mano anatómica: falanges, nudillos, uñas y piel), compartidos por las escenas 2 y 5, `dof.glsl`, `rays.glsl`, `down.glsl`, `blur.glsl`, `post.glsl`.
- `fuente/camera.js` — movimiento de cámara de cada escena.
- `fuente/page.js` — pipeline WebGL y fundidos entre escenas.
- `fuente/render.js` — `node render.js stills 0.5 1,6,20` para fotos de prueba; `node render.js video <f0> <f1> salida.mp4` para un tramo.
- `fuente/textos/` — versículos y tiempos (`versos.json`), las imágenes de texto en Cormorant Garamond (`render_textos.js`) y la composición del video con versículos (`conletras.sh`).
- `fuente/runall.sh` y `fuente/assemble.sh` — render completo en 12 bloques de 90 fotogramas, 4 en paralelo, y unión final.

Requisitos: Node con Playwright y Chromium, y ffmpeg con libx264. En este contenedor el render completo tardó unas 2 horas en CPU.
