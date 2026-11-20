# Video de presentación de LUCID: guía de edición en CapCut

Para el domingo 22 (primer armado) y el martes 24 (edición fina). Va con el guion (`guion.md`), la lista de tomas (`tomas.md`), las tarjetas (`tarjetas/`) y los subtítulos (`subtitulos.srt`).

CapCut para computadora es gratis: https://www.capcut.com. Los nombres de los botones pueden cambiar un poco según la versión.

---

## 1. Antes de empezar

- Pasa las grabaciones de OBS a MP4 (en OBS: *Archivo → Convertir grabaciones*).
- Ordena una carpeta así (por ejemplo, en Drive):
  ```
  LUCID - Video/
  ├── 1_grabaciones_juego/
  ├── 2_camara/
  ├── 3_voz/
  ├── 4_musica_y_tarjetas/   ← las tarjetas de docs/video/tarjetas/
  └── 5_final/
  ```
- Ponles nombres que se entiendan: `toma05_companero_vidrio_b.mp4`, `voz_parte3_toma2.m4a`.

## 2. El proyecto

1. Crea un proyecto nuevo y, en la configuración del proyecto, elige **16:9, 1920×1080**.
2. Importa todo: las grabaciones, tus tomas a cámara, la voz y las tarjetas.

## 3. El primer armado (domingo)

La idea es tener **todo en orden y con el largo correcto**, aunque todavía no se vea bonito.

1. **Primero la voz.** Pon en la línea de tiempo tus tomas a cámara y, entre ellas, los bloques del narrador IA (`narrador_ia.md`), en el orden del guion. Corta los silencios largos y las tomas fallidas. Esto marca el ritmo de todo el video.
2. **Después las imágenes.** Sobre la voz en off, pon las tomas del juego que le corresponden (la columna «Para la parte» de `tomas.md`). Cada toma debe durar lo que dura la frase que acompaña: si sobra, recórtala.
3. **Las tarjetas** van en su lugar (ver la tabla del final de `guion.md`). Cada una dura **2 o 3 segundos**; la portada y el cierre, hasta 4.
4. **El nombre** (`02_nombre_transparente.png`) va en una pista encima de tu toma a cámara, unos 4 segundos, mientras dices «Soy…».
5. Mira el video completo de corrido. **Si pasa de 3 minutos**, recorta tomas del juego antes que tu voz.

Con eso ya tienes el **primer corte para el lunes**.

## 4. La edición fina (martes)

**Ritmo**
- Cada 20 o 30 segundos tiene que pasar algo nuevo: un cambio de acto, una tarjeta o una toma distinta.
- Corta las tomas del juego **justo antes** de que se vea una solución, como dice `tomas.md`.

**Transiciones**
- Entre las tomas del juego y las tarjetas, usa un **fundido suave** (corto, de medio segundo). Evita las transiciones llamativas (giros, zooms, brillos): no van con el tono del juego.
- Para entrar a cada acto, un fundido a negro corto funciona bien.

**Audio**
- Las partes 3, 4 y 5 las narra la **voz IA** de CapCut («Texto a voz»): el texto, en bloques, está en `narrador_ia.md`. Las partes 1, 2 y 6 van con tu voz.
- A tu voz, aplícale **reducción de ruido** (CapCut la tiene en las opciones de audio del clip).
- **Música:** suave, de piano o ambiente, sin letra. Usa música libre de derechos, por ejemplo de [Pixabay Music](https://pixabay.com/music/) (la misma licencia de los sonidos del juego) o de la biblioteca de CapCut.
- La música va **mucho más baja que la voz**: mientras hablas, que apenas se escuche; puede subir un poco en las tarjetas de los actos.
- El sonido del juego (los susurros, el celular) puede quedar de fondo, más bajo que la voz.

**Subtítulos**
- Opción recomendada: los **subtítulos automáticos** de CapCut, en español. Se ajustan solos a tu voz.
- Después revísalos con `subtitulos.srt`, que tiene el texto exacto del guion, y corrige lo que CapCut haya entendido mal (sobre todo «LUCID», «Godot», «Alexander Barquero» y «CTP»).
- Si tu versión de CapCut deja importar archivos `.srt`, también puedes importar `subtitulos.srt` directo. Los tiempos son aproximados: hay que acomodarlos a tu voz.
- **Estilo:** letra clara (sin serifa), blanca, con un borde o sombra oscura, en la parte de abajo. No muy grande. Que no tape lo importante de las tomas.

**Color**
- No hace falta tocar el color de las tomas del juego: ya tienen su estilo.
- Si tu toma a cámara sale muy amarilla o muy azul, ajusta un poco la temperatura para que se vea natural.

## 5. Exportar (miércoles)

- **Resolución:** 1080p · **Velocidad:** 30 fps (o 60 si grabaste a 60 y se ve fluido) · **Formato:** MP4.
- Nombre: `LUCID_presentacion_final.mp4`, en la carpeta `5_final/`.
- Antes de entregar, míralo **completo una vez** con audífonos y otra en los parlantes de la compu.

## Lista para revisar antes de entregar

- [ ] Dura 3 minutos o menos.
- [ ] Los primeros 3 segundos enganchan (tu frase y el Compañero).
- [ ] Se entiende de qué trata, cómo se juega y de dónde nació.
- [ ] No se ve ninguna solución de los puzles.
- [ ] Tu voz se escucha clara sobre la música.
- [ ] Los subtítulos no tienen errores.
- [ ] Tu nombre está escrito bien en la tarjeta.
- [ ] El final muestra las líneas de ayuda (9-1-1 y Línea Aquí Estoy 800-2737869).
