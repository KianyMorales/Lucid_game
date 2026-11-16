# El servidor del Compañero (Cloudflare Workers)

El juego le escribe a este servidor, y el servidor le pregunta a Claude
(Claude Haiku 5.5). Corre en internet, en Cloudflare, así que **cualquiera que
tenga el juego** tiene el Compañero con IA, sin encender nada.

La clave de Claude vive **solo** en Cloudflare, como secreto: nunca en el
código del juego, ni en esta carpeta, ni en GitHub.

Sin el servidor (sin internet, o si algo falla), el juego funciona igual: el
Compañero habla con los diálogos escritos de siempre, con opciones.

## Qué hay aquí

- `companero.md`: las instrucciones del Compañero (quién es, cómo habla, qué no dice).
- `src/companero.js`: lo que hace con cada mensaje (la revisión, las pistas, el filtro…).
- `src/index.js`: el Worker: recibe al juego y lleva los límites (el Contador).
- `prueba/companero.test.js`: las pruebas, con un Claude de mentira (no gastan).
- `wrangler.jsonc` y `package.json`: la configuración para Cloudflare.

## Publicarlo (una sola vez)

No hay que instalar nada en la compu: todo se hace en el navegador.

1. **La clave de Claude.** En https://platform.claude.com, en «API Keys»,
   crea una clave solo para el juego (por ejemplo, «LUCID»). Cópiala y guárdala
   un momento: solo se ve una vez. En «Limits», pon un **límite de gasto**
   (por ejemplo, 5 dólares al mes). Esa es la protección de verdad.
2. **La cuenta de Cloudflare.** Crea una cuenta gratis en
   https://dash.cloudflare.com/sign-up.
3. **Conectar GitHub.** En Cloudflare: «Workers & Pages» → «Create» →
   «Import a repository» (o «Connect to Git») → GitHub. Dale permiso solo al
   repositorio `Lucid_game`. Después, en la configuración:
   - **Project name:** `lucid-game` (tiene que ser el mismo de `wrangler.jsonc`).
   - **Root directory** (o «Path»): `servidor`
   - **Build command:** `npm install && npm test`
   - **Deploy command:** `npx wrangler deploy`

   Toca «Deploy». Cloudflare instala lo necesario, corre las pruebas y, si
   pasan, publica. Si una prueba falla, no publica.
4. **La clave como secreto.** En el Worker `lucid-game`: «Settings» →
   «Runtime variables and secrets» (no la de «Build») → «Add variable». Key
   `ANTHROPIC_API_KEY`, marca **Secret** y en «Value» pega la clave del paso 1.
   Toca «Add variable and deploy».
5. **La dirección.** Arriba en el Worker aparece su dirección, algo como
   `https://lucid-game.tu-nombre.workers.dev`. Ábrela en el navegador
   agregando `/salud` al final: tiene que decir `{"ok":true}`.
6. **Pásale esa dirección a Claude Code** para ponerla en el juego
   (`scripts/companero_ia.gd`, `SERVIDOR`) y exportar un `.exe` nuevo.

Desde ahí, cada vez que se sube un cambio de esta carpeta a GitHub, Cloudflare
lo vuelve a publicar solo.

## Los límites (en `src/index.js`)

- 300 letras por mensaje.
- 10 mensajes por minuto por conexión.
- 150 mensajes por partida.
- 2000 mensajes al día para todo el juego (como mucho unos 0,80 dólares al día).

Al llegar a un límite, el Compañero vuelve a los diálogos de siempre, sin
mensajes de error.

## Qué guarda

Nada de lo que se escribe. El juego manda la conversación en cada mensaje y el
servidor la olvida al terminar de responder. El Contador solo guarda números:
cuántos mensajes lleva cada partida (con un número al azar) y cuántos van en el
día; lo de hace más de una semana se borra. La conexión se cuenta con un
resumen que no se puede volver atrás, solo un minuto y en memoria. En los
registros de Cloudflare solo se ve cuánto tardó cada respuesta, nunca el texto.

## Los 10 ejemplos de verdad

Con el servidor publicado, en la carpeta del juego:

```
godot --headless --path . --script res://herramientas/ejemplos_companero_ia.gd -- https://lucid-game.tu-nombre.workers.dev
```

Saca las respuestas de Claude para los ejemplos de `docs/companero_ia_ejemplos.md`
(gasta menos de un centavo de dólar).

## Probarlo en la compu (opcional, necesita Node.js)

```
cd servidor
npm install
npm test
```

Para encenderlo en la compu: crea `servidor/.dev.vars` (nunca se sube) con la
línea `ANTHROPIC_API_KEY=tu-clave` y corre `npx wrangler dev`.
