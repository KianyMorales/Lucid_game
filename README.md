# LUCID

Juego en primera persona sobre la soledad extrema y la salud mental, hecho en **Godot 4.7** con modelos de Blender. No es un juego de terror: es una experiencia de empatía y un instrumento de estudio.

> Este es el repositorio del **juego oficial**. Las pruebas de puzles, escenarios y del compañero están en el repositorio aparte [campo-de-pruebas](https://github.com/KianyMorales/campo-de-pruebas). Lo que funcione allá se trae aquí a mano, con un commit propio que diga de dónde viene.

## Contenido

- [Estado](#estado)
- [Video de presentación](#video-de-presentación)
- [Cómo abrirlo](#cómo-abrirlo)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Cómo trabajamos](#cómo-trabajamos)
- [Bitácora](#bitácora)

---

## Estado

Semana 5 del plan. El juego está completo: el menú de inicio, los tres actos con sus puzles, el final y el epílogo, y guardar y continuar la partida. Hay un ejecutable para Windows (ver abajo). Todo tiene pruebas automáticas (33 pruebas). LUCID es una experiencia de empatía: no es parte de un estudio.

## Video de presentación

**[▶ Ver el video de presentación de LUCID](https://youtu.be/UlXslKdvqac)** (YouTube, no listado: solo lo ve quien tiene el enlace).

De qué trata el juego, cómo se juega y de dónde nació, contado por su creadora. El guion, las tarjetas y las guías de edición están en `docs/video/`.

## Cómo abrirlo

1. Instala [Godot 4.7](https://godotengine.org/download).
2. Clona el repositorio:
   ```bash
   git clone https://github.com/KianyMorales/Lucid_game.git
   ```
3. En Godot, elige **Importar**, busca la carpeta `Lucid_game` y abre `project.godot`.
4. Presiona **F5**: abre el menú de inicio (`escenas/menu_inicio.tscn`), con "Empezar" o, si hay una partida guardada, "Continuar". Para ir directo a la casa sin guardar nada, abre `escenas/principal.tscn` y presiona **F6**.

### El juego exportado (Windows)

Para jugar sin abrir Godot: `exportaciones/LUCID.exe` (un solo archivo, con todo adentro). No se sube al repositorio; para armarlo de nuevo:

1. Instala las plantillas de exportación de Godot 4.7.2 (en Godot: *Editor → Administrar plantillas de exportación*).
2. En la carpeta del proyecto:
   ```bash
   godot --headless --export-release "Windows Desktop" exportaciones/LUCID.exe
   ```
   La configuración está en `export_presets.cfg` (deja fuera `herramientas/`, `docs/`, `blender/` y `servidor/`).

En el juego exportado la telemetría está apagada: solo se enciende si se abre con `--telemetria`. La partida y los ajustes se guardan en `%APPDATA%\Godot\app_userdata\LUCID\`.

Los controles también se ven dentro del juego: «Controles», en el menú de inicio o en la pausa. Controles: **mouse** para mirar, **WASD** para caminar, **E** para usar lo que tienes enfrente, **Q** para mirar la pulsera, **Tab** para el inventario y **Esc** para pausar o salir.

### El modo grabación (para el video)

Para grabar tomas del juego sin jugarlo entero cada vez, se abre con la opción `--grabacion`:

```bash
LUCID.exe -- --grabacion
```

Con Godot: `godot --path . -- --grabacion`. Teclas: **F1** el comienzo (despertar), **F2** puzle 1, **F3** puzle 2, **F4** puzle 3 (Acto II), **F5** puzle 4, **F6** puzle 5 (Acto III), **F7** puzle 6, y **F8** esconde o muestra la interfaz. En este modo no se guarda la partida. Sin la opción, el juego es el de siempre.

### El Compañero con IA

El Compañero responde con Claude a través de un servidor nuestro en Cloudflare Workers (`servidor/`; cómo publicarlo: `servidor/LEEME.md`). El juego solo necesita internet: no hay que encender nada. Sin internet o sin servidor, el Compañero habla con los diálogos escritos, con opciones.

## Estructura del proyecto

```
project.godot        configuración del proyecto
escenas/             escenas del juego (.tscn); menu_inicio.tscn es la que arranca y principal.tscn es la casa
scripts/             código del juego (.gd)
modelos/             modelos 3D exportados para Godot (.glb)
texturas/            imágenes y texturas
sonidos/             efectos de sonido
musica/              música
ui/                  menús, fuentes e interfaz
herramientas/        scripts de apoyo (Blender, generar sonidos, capturas)
blender/             archivos de trabajo de Blender (.blend); Godot no los importa
servidor/            el servidor del Compañero con IA (Cloudflare Workers, JavaScript); la clave es un secreto de Cloudflare
docs/                diseño del juego y capturas para este README
```

## Cómo trabajamos

- **Nombres en español**, en minúsculas y con guion bajo: `puerta_sotano.tscn`, `linterna.gd`.
- **Un commit por cambio:** cada commit dice qué cambió y por qué. Si algo viene del campo de pruebas, el mensaje lo dice.
- **Rama `main`:** es la versión que funciona. Para cambios grandes se usa una rama aparte y se une cuando está probada.
- **Claves y contraseñas, nunca en el repositorio:** la clave de la API de Claude la usa solo el servidor del Compañero (`servidor/`), como secreto `ANTHROPIC_API_KEY` guardado en Cloudflare (o en `servidor/.dev.vars` para probar en la compu, que nunca se sube). El juego no la conoce.
- **Archivos de Blender:** los `.blend` van en `blender/` y lo que usa Godot se exporta a `modelos/` como `.glb`.

## Bitácora

### 1. El comienzo
- Se creó el proyecto de Godot 4.7 con la estructura de carpetas de arriba, una escena principal vacía, `.gitignore` y `.gitattributes`.
- El prototipo anterior pasó a llamarse **campo-de-pruebas** para no confundirlo con el juego oficial.

### 2. Lucidez y confianza (tarea 0.8)
- `scripts/estado_juego.gd` es el gestor de estado. Godot lo carga solo al arrancar con el nombre **GameState**, y cualquier escena le puede preguntar en qué acto vamos, qué puzles se resolvieron y cuánta lucidez hay.
- **Lucidez** (oculta, de 0 a 100, solo sube): +10 al resolver un puzle con el Compañero, +5 con las voces que ayudan y 0 con las que confunden (el puzle vuelve a empezar). Al empezar el Acto II sube como mínimo a 30, al empezar el Acto III a 60, y al resolver el celular llega a 100. Los actos avanzan al resolver sus dos puzles, por cualquier camino.
- **Niebla**: seguir a cualquiera de las voces nubla el mundo unos 20 segundos. Mientras dura, el mundo muestra menos lucidez; la guardada no cambia.
- **Confianza** (solo para el estudio): cuenta cada vez que la persona sigue a cada camino en los puzles de los actos I y II, también los intentos fallidos. El índice suma +1 por el Compañero y −1 por las voces. No cambia nada del juego.
- Prueba automática: `herramientas/prueba_estado_juego.gd` revisa que la lucidez nunca baje (en las 81 combinaciones de caminos), que funcionen los pisos y la niebla, y que siguiendo siempre a las voces también se llegue al final. Se corre con:
  ```bash
  godot --headless --path . --script res://herramientas/prueba_estado_juego.gd
  ```
- Se corrigió la descripción del proyecto: LUCID no es un juego de terror.

### 3. Controlador en primera persona (tarea 0.6)
- Se trajeron de campo-de-pruebas `player.gd`, `player.tscn`, `interactuable.gd` y `blender_comun.py`, en un commit aparte que lo dice.
- `scripts/jugador.gd` y `escenas/jugador.tscn`: mirar con el mouse, caminar con WASD (despacio, sin correr ni saltar) y usar cosas con E. Se quitaron la energía, la linterna y el inventario del prototipo.
- **Interacción por raycast:** un rayo invisible de 2 m sale del centro de la pantalla. Si toca algo con `scripts/interactuable.gd`, aparece su texto ("[E] Abrir") y con E se usa.
- `bloqueado = true` congela al jugador (para cuando esté abierto el chat del Compañero).
- Esc solo suelta el mouse; la pausa segura de verdad es la tarea 1.8 (ver paso 9).

### 4. Greybox del apartamento (tareas 0.2 y 0.7)
- `herramientas/blender_apartamento.py` arma en Blender el plano aprobado (12 × 11 m, pasillo central, 6 espacios) solo con cajas grises, guarda `blender/apartamento.blend` y exporta `modelos/apartamento.glb`. Para volver a generarlo:
  ```bash
  blender -b --python herramientas/blender_apartamento.py
  ```
- Las paredes, el piso y el techo tienen colisión (sus nombres terminan en `-col`). Las puertas son huecos, salvo la de entrada, que por ahora es una tabla fija.
- `escenas/principal.tscn` junta el apartamento, una luz por espacio y el jugador, que aparece en el dormitorio mirando hacia la puerta.
- Prueba automática: `herramientas/prueba_jugador.gd` revisa que el jugador quede sobre el piso, que el rayo encuentre objetos y muestre la pista, que E los use una sola vez, que choque con las paredes, que cruce las puertas y que no se mueva cuando está bloqueado:
  ```bash
  godot --headless --path . --script res://herramientas/prueba_jugador.gd
  ```

### 5. Segundo piso y escalera de caracol (tareas 0.2 y 0.7, segunda versión)
- El apartamento pasó a ser un **dúplex de dos pisos de 14 × 12 m**, con 17 espacios. Cada uno es a la vez un cuarto del apartamento y uno del hospital:

  ![Plano de los dos pisos](docs/imagenes/plano_dos_pisos.png)

- **Piso 1:** dormitorio (inicio), pasillo y recibidor, sala-comedor, cocina, **cuarto de lavado** (nuevo), escalera, baño, armario y estudio. La entrada, la cocina y la sala siguen aquí, porque ahí pasan los golpes en la puerta y las cartas.
- **Piso 2:** pasillo alto (puzle 4), rellano (cierre del Acto II), **ático**, **baño con bañera** y **cuarto de TV y libros** (los tres nuevos), y dos cuartos que no se abren (huéspedes y cuarto vacío).
- **Escalera de caracol:** sube 3 m en tres cuartos de vuelta. Solo se llega desde la cocina, por la puerta del candado del puzle 3. Los escalones se ven, pero el jugador camina sobre una **rampa invisible** (`Rampa-colonly`) para no trabarse; tiene baranda afuera y en el hueco de arriba.
- El jugador ahora puede subir pendientes de hasta 50° (antes 45°): la rampa llega a unos 45° en el borde de adentro y el jugador la tomaba por una pared.
- `escenas/principal.tscn` tiene una luz por cada espacio, separadas en `luces/piso_1` y `luces/piso_2`. El jugador aparece en el dormitorio nuevo.
- La prueba `herramientas/prueba_jugador.gd` ahora revisa también que el jugador suba y baje toda la escalera, que cruce todas las puertas de los dos pisos, que la baranda no lo deje caer por el hueco y que haya techo y piso entre los dos pisos (38 comprobaciones).
- Para compensar el trabajo extra se recortaron el charco como superficie del Compañero, la expresión de alivio y dos de los cinco sentidos del puzle del celular.

### 6. Cierre de la Semana 0 (tareas 0.1, 0.3 y 0.4)
- La consulta con psicología (0.4) está hecha: no se pidieron cambios ni se sugirieron instrumentos.
- Borradores en Word de **0.1 (documento de diseño)** y **0.3 (instrumentos de medición)**. Están en `Documents\Lucid` junto a la historia y el plan, **fuera de este repositorio**. Son borradores: falta revisarlos y darlos por terminados.
- En el plan de trabajo se marcaron como hechas las tareas 0.4 a 0.8.

### 7. Focos e interruptores de luz
- Cada espacio tiene un **foco** (`escenas/foco.tscn`): la luz y un bombillo que se ve, colgando del techo. Todos empiezan encendidos (es el hospital blanco).
- Cada cuarto tiene un **interruptor** junto a la puerta (`escenas/interruptor.tscn`, traído de campo-de-pruebas). Al mirarlo aparece "[E] Apagar la luz" o "[E] Encender la luz". La sala-comedor y el ático tienen dos focos en un solo interruptor, y la escalera tiene un interruptor abajo y otro arriba para el mismo foco.
- Prueba automática: `herramientas/prueba_luces.gd` revisa que cada uno de los 18 interruptores se pueda alcanzar con la mirada, que apague y encienda solo los focos de su cuarto, que los dos de la escalera se pongan de acuerdo y que funcione con el jugador y la tecla E (28 comprobaciones).

### 8. Telemetría (tarea 1.1)
- `scripts/telemetria.gd` (autoload **Telemetria**) crea al empezar un **ID anónimo al azar** y guarda en un JSON local cada cosa que pasa, con los segundos desde el comienzo: el inicio y fin de la sesión, cada camino elegido en los puzles (también los intentos con las voces que confunden), los cambios de acto, el final y los interruptores de luz. Al final del archivo va el resumen de la confianza del GameState.
- No guarda nombres, correos, el usuario de la computadora ni el texto del chat.
- El archivo queda en `%APPDATA%\Godot\app_userdata\LUCID\telemetria\lucid_<id>.json`. Las pruebas automáticas no escriben ahí.
- Por ahora está siempre activa; cuando exista la pantalla de consentimiento (tarea 3.6) solo se activará si la persona acepta.
- El proyecto ahora tiene versión (0.1), que se anota en cada archivo.
- Prueba automática: `herramientas/prueba_telemetria.gd` (14 comprobaciones).

### 9. Pausa segura y líneas de ayuda (tarea 1.8)
- Con **Esc** el juego se detiene y aparece un menú con **Continuar**, **Volumen general** y **Salir del juego** (`escenas/pausa.tscn`). Al empezar, el aviso "Esc: pausa" se ve unos segundos.
- **Salir** no pide confirmación: muestra la **pantalla de recursos de ayuda** (`escenas/pantalla_recursos.tscn`) y desde ahí se cierra el juego. Si la persona cierra la ventana con la X, pasa lo mismo.
- **La persona no puede cambiar el volumen de los pensamientos**: es parte de la experiencia. El volumen general baja todo junto y se guarda entre partidas (`scripts/ajustes.gd`). Los pensamientos tienen su propio canal de sonido ("Pensamientos") que solo mueve el juego (lo usará la lucidez, tarea 1.6).
- **Líneas de ayuda** (`scripts/recursos_ayuda.gd`, verificadas el 23 de octubre de 2026): Emergencias **9-1-1** y Línea **Aquí Estoy** del Colegio de Profesionales en Psicología, **800-2737869**, con su horario. El 800-800-1010 que estaba en la historia no se pudo confirmar como línea de la CCSS y no se usa.
- La telemetría anota cuándo se abre y se cierra la pausa y en qué acto sale la persona.
- Prueba automática: `herramientas/prueba_pausa.gd` (25 comprobaciones), entre ellas que en todo el juego haya un solo control de volumen y que nunca toque el canal de los pensamientos.

### 10. Superficies y el Compañero (tarea 1.2)
- El Compañero aparece en **espejos, ventanas y pantallas** (`escenas/superficie.tscn`, traída de campo-de-pruebas sin el charco, que se recortó). Una superficie es un vidrio oscuro; cuando el Compañero está, muestra su imagen con un pequeño parpadeo, como una señal que falla.
- Hay **25 superficies**: **todas las ventanas** del apartamento tienen vidrio y son superficies (21, contando el vidrio entre el recibidor y la sala del puzle 2 y el del dormitorio), más 3 espejos (pasillo, baño y baño con bañera) y el televisor del cuarto de TV. Así el Compañero puede aparecer en una ventana de cada habitación. El lavado y el armario no tienen ninguna: el lavado está en el centro de la casa, sin paredes hacia afuera, y el armario no se abre.
- `scripts/companero.gd`: hay **un solo Compañero** y se ve en **una superficie a la vez**. En modo automático aparece en la superficie más cercana que la persona puede ver, y para cambiarse espera a que no lo estén mirando (como mucho 4 s). La historia lo puede mandar a una superficie (`ir_a()`) y limitar dónde aparece (`limitar()`; por ejemplo, solo ventanas grandes en el Acto II).
- **Tiempo mirando al Compañero** (métrica del estudio): un rayo desde el centro de la cámara mide cuánto lo mira la persona; cada mirada se anota en la telemetría, junto con cada vez que aparece en una superficie.
- La figura es **provisional** (cabeza y torso de luz con una estela) hasta el modelo de la tarea 2.5. Todavía no aparece "[E] Hablar": llega con el chat (tarea 2.1).
- Prueba automática: `herramientas/prueba_companero.gd` (42 comprobaciones), entre ellas que en cada habitación aparezca en la ventana o el espejo más cercano.

### 11. Pensamientos (tarea 1.3)
- `scripts/pensamientos.gd`: los pensamientos del personaje se oyen **y se leen**: cada frase aparece escrita en la pantalla del lado por donde suena (desde el 19/11/2026, entrada 79). Cada uno suena a un lado de la cabeza, a la izquierda o a la derecha, y pueden sonar varios a la vez; en el Acto III se encima un coro.
- Suenan por el canal "Pensamientos", que la persona no puede bajar. Cada acto suena más fuerte y más seguido que el anterior. En la pausa se detienen.
- Al empezar, en voz muy baja: "Todavía no es momento de salir."
- La historia (los puzles) puede pedir una frase con `decir()` o varias con `coro()`. Cada pensamiento que suena se anota en la telemetría.
- `scripts/pensamientos_frases.gd`: las 26 frases de la historia, sin cambios, por acto y por tipo (ambiente, voces que ayudan, voces que confunden, reacciones, coro), y 15 frases de ambiente nuevas (5 por acto) redactadas por Claude y aprobadas el 23 de octubre. Ninguna tiene género. Las frases nuevas que se propongan van primero a la lista BORRADOR, que el juego no usa.
- **Voz provisional:** mientras no haya grabaciones, cada frase suena como un susurro generado por código (ruido con ritmo de sílabas). Las grabaciones irán en `sonidos/pensamientos/<id>.ogg` y el juego las usa solas. Se evaluará generarlas con IA, susurradas, para que no tengan género.
- Prueba automática: `herramientas/prueba_pensamientos.gd` (24 comprobaciones).

### 12. Puzles 1 y 2: el Acto I (tareas 1.4 y 1.5)
- **Piezas nuevas que usarán todos los puzles:** puertas que se abren y se cierran con E y pueden estar cerradas con llave (`escenas/puerta.tscn`), objetos que se toman con E (`scripts/objeto_recogible.gd`), lo que lleva el personaje (en el GameState), y avisos cortos y la línea "Llevas: ..." en pantalla (`escenas/interfaz.tscn`). La puerta del dormitorio empieza cerrada pero se abre; la de la cocina queda **cerrada con llave hasta que se encuentre la llave de la cocina** en el Acto II (dónde está se decide con los puzles del Acto II).
- **La pulsera (tecla Q):** mientras se mantiene presionada, el personaje levanta la muñeca y se lee "PACIENTE / Nac.: 20/06", sin nombre.
- **Puzle 1, la puerta con código** (`scripts/puzle_1.gd`), entre el pasillo y el recibidor:
  - Camino del Compañero: cuatro números pintados en las paredes del pasillo, cada uno con un dibujo (sol 3, luna 8, hoja 1, gota 5), y un calendario detenido en septiembre con esos dibujos marcados el 4, 11, 19 y 26. En ese orden: **3158**. El Compañero, en el espejo del pasillo, mira hacia el calendario.
  - Camino de las voces que ayudan: al usar el teclado por primera vez suena "Siempre usas la misma clave. Tu cumpleaños." La pulsera dice 20/06: **2006**.
  - La puerta acepta las dos claves, y la que se usó dice qué camino siguió la persona.
- **Puzle 2, la habitación cerrada** (`scripts/puzle_2.gd`): la sala está cerrada y la llave se ve en el piso por el vidrio.
  - Camino del Compañero: aparece en ese vidrio y mira hacia abajo; debajo del mueble del recibidor está la copia de la llave.
  - Camino de las voces que ayudan: al intentar abrir suena "No necesitas a nadie. Hazlo tú."; con el gancho de ropa del baño se saca la llave por debajo de la puerta.
  - Cierre del Acto I: al entrar a la sala suena "Ya casi estás mejor. Mañana sales." y el Compañero aparece en la ventana grande. Empieza el Acto II.
- Cuando se siguen las voces, ellas felicitan: "¿Ves? Aquí estás bien."
- **Cambios en el Compañero:** hace gestos para dar pistas sin señalar (mirar hacia un lado o hacia abajo). En las ventanas solo se dibuja su figura y el resto del vidrio sigue transparente, así se ve lo que hay detrás (la llave del puzle 2). Se cambia a una superficie que esté al menos 0,5 m más cerca (antes 1 m), para que siempre sea la más cercana.
- La telemetría anota los códigos probados, los objetos tomados, cada vez que se mira la pulsera y el cierre del acto.
- Prueba automática: `herramientas/prueba_puzles.gd` juega el Acto I dos veces, una por cada camino (41 comprobaciones).
- Las pistas por chat del Compañero ("Mira lo que ya está frente a ti.") llegan con el chat (tarea 2.1).

### 13. Inventario y objeto en la mano
- **Tab** abre el inventario (`escenas/inventario.tscn`): una casilla por cada objeto que lleva el personaje, con un dibujo y su nombre. Con un clic se toma en la mano; otro clic, o "Guardar lo que tengo en la mano", lo vuelve a guardar. Mientras está abierto el personaje no se mueve; Esc o Tab lo cierran.
- **Los objetos no se pueden tirar**: así ningún puzle puede quedar sin solución.
- **El objeto elegido se ve en la mano** (abajo a la derecha) y abajo a la izquierda dice "En la mano: ...". Reemplaza la línea "Llevas: ..." del paso 12, que se veía cortada.
- **Las puertas solo funcionan con el objeto en la mano**: llevar la copia de la llave no alcanza, hay que elegirla en el inventario. Al mirar la puerta con la llave en la mano aparece "[E] Usar la copia de la llave". La llave se gasta al abrir.
- La primera vez que se toma un objeto aparece el aviso "Tab: inventario".
- `scripts/objetos.gd`: los nombres y los modelos de todos los objetos, en un solo lugar.
- La telemetría anota cuándo se abre el inventario y qué objeto se toma en la mano.
- Pruebas: `herramientas/prueba_inventario.gd` (19 comprobaciones, entre ellas que el texto de la mano se vea completo) y la de los puzles ahora elige los objetos en el inventario y saca la llave con el gancho como lo haría una persona (50 comprobaciones).

### 14. Acto I más largo: exploración, la cocina y el recuerdo
- **Arreglo del gancho:** con el gancho en la mano, al mirar la puerta de la sala (a cualquier altura) aparece "[E] Meter el gancho por debajo de la puerta"; la llave queda en la mano y con ella se abre. Antes había que apuntar a una franja de 20 cm al pie de la puerta.
- **Más exploración:** los números del puzle 1 están repartidos por el piso (sol en el dormitorio, luna en el baño, hoja en el estudio y gota en el pasillo) y el calendario detenido está en el estudio. En cada cuarto el Compañero mira hacia el número de ese cuarto. El baño, el armario y el estudio tienen puertas, y hay cosas para mirar con E (la cama, el escritorio con mensajes sin contestar, las batas del armario), que muestran una línea corta y hacen sonar un pensamiento (`scripts/acto_1_objetos.gd`, `scripts/examinable.gd`).
- **Puzle 2 con un solo camino para abrir la sala:** el gancho, que ahora está en el armario junto a las batas. La copia de la llave del mueble del recibidor (la pista del Compañero) **abre la cocina**. Para el estudio, el puzle cuenta como camino del Compañero si la persona siguió su pista (tomó la copia) antes de abrir la sala.
- **La cocina en el Acto I:** sobre la mesa está **el recibo de la última compra** ("Dice 26/09.", el mismo día de la última marca del calendario). Va al inventario y servirá en el Acto II (los platos).
- **El recuerdo** (`scripts/recuerdo.gd`): en el comedor hay una silla con un abrigo y bolsas de compras. Al mirarlas, durante unos segundos el lugar cambia alrededor: luz cálida de tarde, la puerta de entrada abierta con luz de afuera, bolsas en el recibidor y un abrigo en el perchero; los pensamientos callan y el Compañero no aparece. Al final se oye la puerta cerrarse y todo vuelve al blanco. No se explica nada: es la última vez que el personaje salió. Ocurre una sola vez, para todas las personas. El portazo es un sonido provisional generado por código.
- La telemetría anota lo que se mira y el recuerdo.
- La prueba `herramientas/prueba_puzles.gd` juega el Acto I completo por los dos caminos, con la exploración y el recuerdo (68 comprobaciones; 75 con la nota del paso 15).

### 15. Una nota para entender el puzle 1
- Entre las hojas y los libros del escritorio del estudio hay **una nota escrita a mano** (`scripts/nota.gd`). Con E se abre la hoja en pantalla; E, Esc o un clic la cierran, y mientras se lee el personaje no se mueve.
- Es un cuento pequeño que nombra los dibujos **en el orden de un día** (sol, hoja, gota, luna), sin decir ningún número: así se entiende en qué orden van los números de las paredes. El calendario detenido sigue igual y dice lo mismo.
- La letra es **Caveat** (`ui/fuentes/caveat.ttf`), de Google Fonts, con licencia libre SIL Open Font License; la licencia va junto a la fuente (`ui/fuentes/caveat_licencia_OFL.txt`).
- La telemetría anota cada vez que se lee la nota.
- La prueba del Acto I ahora también lee la nota (75 comprobaciones).

### 16. Cómo responde el mundo a la lucidez (tarea 1.6)
- `scripts/lucidez_mundo.gd` muestra la lucidez escondida. Todos los cambios llegan suaves, en unos segundos:
  - **El hospital:** con poca lucidez todo se ve más blanco, con colores lavados y una bruma blanca. Al subir la lucidez, la bruma baja y aparecen los colores.
  - **Los pensamientos:** su volumen depende de la lucidez ganada **dentro de cada acto**. Cada acto empieza a su volumen (el Acto III es el más fuerte) y baja hasta 10 dB al llegar al piso del acto siguiente. La persona nunca puede cambiar este volumen.
  - **El Compañero:** con más lucidez se ve más cerca dentro de su vidrio. También recibe una "estabilidad" que usará la tarea 1.7 (parpadeos del holograma).
  - **La niebla** (unos 20 s después de seguir a las voces): todo más blanco y cerrado, los pensamientos más fuertes y el Compañero más lejos. Después todo vuelve a la lucidez guardada, que nunca baja.
  - Durante el recuerdo del comedor todo se ve nítido y con color.
- **Detalles de casa** (`scripts/detalles_hogar.gd`): con la lucidez van apareciendo poco a poco una manta en la cama (5), una taza en la cocina (12), una planta (20), una alfombra (30) y un cuadro (40) en la sala. Solo decoran: no se tocan ni se miran con E, para no confundirse con los puzles. Con la niebla se borran un poco.
- **Frases del Compañero** (`scripts/companero_frases.gd`): lo que el Compañero recuerda de cada puzle resuelto, para el chat de la tarea 2.1. Hay una por puzle y camino. Están **aprobadas**; solo "Viste los números. Sabía que podías." viene de la historia.
- La variable `lucidez` (de 0 a 1) queda disponible para todos los shaders (`project.godot`, `[shader_globals]`), para la tarea 1.7 y los materiales.
- La telemetría anota cuándo empieza y termina la niebla.
- La prueba `herramientas/prueba_lucidez.gd` tiene 34 comprobaciones, y las otras 9 pruebas siguen pasando.
- **No se pudo probar:** cómo se oye de verdad el volumen de los pensamientos, porque las pruebas corren sin sonido. Los valores (bruma y 10 dB) son un primer ajuste y hay que probarlos jugando.

### 17. El holograma y sus fallas (tarea 1.7)
- **La figura es un holograma** (`scripts/holograma.gdshader`): el contorno brilla más que el centro, unas líneas finas suben despacio, el brillo "respira" lento y la estela se borra hacia la punta. Sirve igual para el modelo con cara de la tarea 2.5.
- **Las fallas (glitch)** van en el vidrio donde aparece (`scripts/superficie.gdshader`). A ratos unas franjas de la figura se corren hacia los lados, los colores se separan (rojo y azul) y la figura tiembla. Esto también disimula que el modelo es sencillo.
- **Cuándo falla más** (`companero.gd`, función `falla()`):
  - con poca lucidez falla mucho; con mucha lucidez casi nada;
  - con la niebla de las voces falla mucho;
  - cuando suena un pensamiento falla un momento, porque las voces interfieren (señal `pensamiento_dicho` de `pensamientos.gd`).
- **Cuidado con los parpadeos:** las fallas solo mueven la figura y nunca prenden ni apagan la pantalla.
- **"Reducir parpadeos"** está en la pausa y se guarda en `user://ajustes.cfg`. Con esta opción el holograma casi no falla, las fallas cambian más lento y la figura aparece con un fundido suave, sin líneas.
- La telemetría anota en la pausa si la opción está activa.
- La prueba `herramientas/prueba_holograma.gd` tiene 16 comprobaciones y usa su propio archivo de ajustes. Las otras 10 pruebas siguen pasando.
- **No se pudo probar** con una prueba automática cómo se ven las fallas, porque las pruebas corren sin pantalla. Se revisó con capturas.

### 18. La capa real del apartamento y la penumbra (tarea 1.9)
- **La sala, como dice la historia:** desde el principio tiene una taza de café vieja sobre una mesita, una planta marchita y una foto con varias personas a las que no se les distinguen las caras. Las tres se miran con E (`scripts/acto_1_objetos.gd`). La planta y la foto vuelven en el Acto III.
- **Los detalles que aparecen con la lucidez (cambio de la tarea 16):** ahora son una manta (5), una lámpara de pie (12), una alfombra (20) y unas cortinas (30). Se quitaron la planta verde y el paisaje, porque chocaban con la historia.
- **La capa real** (`scripts/capa_real.gd` y `scripts/apartamento.gdshader`): las paredes, el piso y el techo muestran el apartamento abandonado debajo del hospital blanco:
  - manchas de humedad que suben desde el piso;
  - papel tapiz con flores donde la pintura se descascara;
  - polvo en el piso;
  - manchas en el techo.

  Todo se dibuja con código hasta que haya texturas de un artista.
- **Cuándo se ve** (variable global `capa_real`, de 0 a 1):
  - Acto I: nada.
  - Acto II: empieza leve (0,25) y crece con la lucidez del acto, hasta 0,5.
  - Acto III: queda en 0,5, y el puzle de las dos capas la podrá mover con `forzar()` y `soltar()`.
  - Con la niebla de las voces se esconde, y en el recuerdo no se ve.
- **Platos y cartas:** con la capa real aparecen platos acumulados, tazas y una olla en la mesa de la cocina, y **8 cartas sin abrir** en el piso de la entrada, listas para el Acto III. Por ahora solo se ven.
- **Penumbra:** si el foco del cuarto donde está el personaje está apagado, la vista se oscurece a la mitad y la bruma alumbra menos. Se distingue el camino, pero nunca queda negro. El juego reconoce el cuarto buscando el foco más cercano del mismo piso que no tenga una pared en el medio. La luz general bajó de 0,35 a 0,2.
- La prueba `herramientas/prueba_capa_real.gd` tiene 23 comprobaciones, y se actualizó la de la lucidez con los detalles nuevos. Las 12 pruebas pasan.
- **No se pudo probar** con una prueba automática cómo se ven las manchas, el papel tapiz y la penumbra; se revisaron con capturas.
- Arreglo posterior: los platos quedaron derechos y dentro de la mesa, y el café está dentro de la taza vieja.

### 19. El chat con el Compañero (tarea 2.1)
- **Cómo se abre** (`scripts/chat.gd`): al mirar el vidrio donde está el Compañero aparece "[E] Hablar", y con E se abre el chat a la derecha de la pantalla, como en una app de mensajería. Solo el vidrio donde está el Compañero dice "[E] Hablar"; si se va, deja de decirlo.
- **Cómo funciona:**
  - Los mensajes del Compañero van a la izquierda y los de la persona a la derecha, en burbujas.
  - Enter envía y Esc cierra, sin abrir la pausa.
  - Cada mensaje puede tener hasta 200 letras, con un contador.
  - Mientras el Compañero contesta se ve «escribiendo…», con puntitos que cambian despacio. Tarda más cuanto más larga es la respuesta, hasta 4 segundos.
- **Mientras se chatea** el personaje no camina, pero el mundo sigue: los pensamientos pueden sonar y el holograma puede fallar.
- **Un solo hilo:** al cerrar y volver a abrir, la conversación sigue ahí.
- **Respuestas provisionales** (`scripts/companero_respuestas.gd`):
  - Si la persona resolvió un puzle, el Compañero dice primero la frase de recuerdo de ese puzle.
  - Si no, contesta con una frase cálida corta. Estas frases están aprobadas, pero son provisionales hasta la 2.2 y la 2.4.
  - La tarea 2.2 cambia solo `responder()` para preguntarle al modelo de lenguaje.
- **Telemetría sin el texto:** nunca se guarda lo que escribe la persona. Solo se guarda:
  - cuándo se abre y se cierra el chat;
  - cuántas letras tiene cada mensaje;
  - cuánto tardó la persona en escribir;
  - de dónde salió cada respuesta del Compañero.
- La prueba `herramientas/prueba_chat.gd` tiene 25 comprobaciones. También se ajustaron otras pruebas:
  - la del Compañero ahora espera "[E] Hablar";
  - las de la pausa y los pensamientos ya no cuentan las barras de desplazamiento del chat como controles de volumen.

  Las 13 pruebas pasan.
- **No se pudo probar** escribir con el teclado de verdad, porque la prueba manda el texto directo al campo. Se revisó con una captura.

### 20. Conversaciones con opciones, sin modelo de lenguaje (tareas 2.2 a 2.4)
- **Decisión:** el Compañero no usa un modelo de lenguaje. Así es gratis, funciona sin internet y lo que pasa en el chat nunca sale de la computadora.
- **Cómo se juega:** el Compañero escribe, con «escribiendo…». Después aparecen 2 o 3 respuestas escritas por el equipo, que se eligen con un clic o con las teclas 1, 2 y 3. La respuesta elegida aparece como mensaje del personaje y el Compañero sigue. Ya no hay campo para escribir.
- **Las conversaciones** (`scripts/companero_dialogos.gd`, aprobadas):
  - un saludo por acto; el del Acto I es el primer encuentro de la historia ("¿Puedes verme?");
  - conversaciones de cada acto;
  - una después de la niebla de las voces y otra después del recuerdo del comedor;
  - las frases de recuerdo de los puzles;
  - una despedida corta.

  Las frases que vienen de la historia están marcadas aparte.
- **Pistas:** con "¿Me ayudas?" el Compañero da la pista del puzle del acto que falta. En cuatro puzles usa las frases de la historia, como "Mira lo que ya está frente a ti.". Se ofrece una vez por acto y también en la despedida.
- **Qué conversación sale cada vez** (`scripts/companero_respuestas.gd`), en este orden:
  1. el recuerdo de un puzle resuelto;
  2. después del recuerdo del comedor;
  3. después de la niebla;
  4. el saludo del acto;
  5. la pista;
  6. las del acto, sin repetir;
  7. la despedida.
- **Telemetría:** se guarda qué conversación salió, qué opción se eligió, su **actitud** (se acerca, duda o se aleja) y cuánto tardó la persona en elegir. Son frases del equipo: no se guarda nada personal.
- Se actualizaron la historia, el plan de trabajo y el borrador 0.1: las tareas 2.2 a 2.4, la métrica del chat y la lista de recortes (respaldos en `Documents\Lucid\respaldos\`).
- La prueba `herramientas/prueba_chat.gd` ahora tiene 41 comprobaciones. También revisa todas las conversaciones: que ningún paso falte o quede suelto, que cada pregunta tenga 2 o 3 opciones, que ninguna frase marque género y que estén las frases de la historia. Las 13 pruebas pasan.

### 21. El modelo del Compañero (tarea 2.5)
- **El modelo** se arma con código en Blender: `herramientas/blender_companero.py` guarda `blender/companero.blend` y exporta `modelos/companero.glb`. Para volver a generarlo:
  ```
  blender -b --python herramientas/blender_companero.py
  ```
- **La figura**, con estilo de figura de juguete según la imagen de referencia aprobada:
  - cabeza grande y redonda, con orejas grandes;
  - pelo negro con flequillo de lado;
  - ojos negros con brillo, cejas gruesas, nariz pequeña y una sonrisa;
  - piel clara y camiseta blanca de manga corta, con brazos y manos.

  De la cintura para abajo, en lugar de piernas, tiene una estela de luz celeste que se adelgaza y se retuerce, como en la historia. No lleva la base de juguete de la imagen. Los colores van pintados en los vértices del modelo.
- **Las cuatro caras** (*shape keys*), bien marcadas para que se reconozcan:
  - **neutral:** sonrisa;
  - **preocupado:** cejas inclinadas hacia arriba por dentro, ojos un poco más abiertos y boca hacia abajo;
  - **llanto:** ojos cerrados, cejas tensas, boca temblorosa y lágrimas por los cachetes;
  - **boca:** la boca bien abierta, para que se mueva sin sonido.

  Cada cara se arma con la misma función y otros parámetros. Así, si se cambia algo de la figura, las caras siguen coincidiendo.
- **El esqueleto simple** tiene 12 huesos: cadera, pecho, cuello, cabeza, y hombros, brazos, antebrazos y manos de cada lado. Queda listo para tocar el vidrio (3.3) y extender la mano (Acto III).
- **En el juego** (`scripts/companero.gd`):
  - el modelo reemplaza la figura provisional y lleva el material de holograma;
  - `poner_cara("llanto")` cambia la cara de a poco y `quitar_cara()` vuelve a la automática: preocupado en el Acto II y con la niebla, y neutral en lo demás;
  - la cámara de su mundo ahora encuadra la cabeza y el pecho, y quedó un poco más cerca;
  - los gestos de las pistas siguen funcionando.
- **El holograma** (`scripts/holograma.gdshader`) ahora:
  - usa los colores del modelo, con un tinte celeste que no aclara lo oscuro;
  - tiene un borde de luz celeste, líneas finas y suaves y una sombra suave que da volumen a la cara;
  - se ve casi opaco, para que el pelo no deje ver sus piezas por dentro.

  Las fallas del vidrio siguen igual.
- La prueba `herramientas/prueba_modelo_companero.gd` tiene 15 comprobaciones, y se ajustó la del holograma. Las 14 pruebas pasan.
- Si un artista hace un modelo mejor, basta con reemplazar `modelos/companero.glb`, con los mismos nombres de caras y huesos.

### 22. Los materiales del hospital blanco (tarea 2.6)
- **Sobre el mismo modelo del apartamento** (`scripts/apartamento.gdshader`), dibujado con código:
  - **Paredes:** pintura blanca satinada, un zócalo gris claro abajo y una franja de protección celeste grisácea a la altura de la cadera, como en los pasillos de hospital.
  - **Piso:** vinilo en baldosas grandes gris claro (60 cm), con juntas finas, un moteado suave y un poco de brillo.
  - **Techo:** cielo raso de placas cuadradas blancas con puntitos y su marco. Por debajo de la losa entre los dos pisos también se ve como techo.
  - **Escalera:** gris claro, con una franja oscura en el borde de cada escalón. La columna del centro queda lisa.
- **Puertas** (`scripts/puerta.gd`): blancas y un poco brillantes, con una placa de metal para empujar, a los dos lados, sobre la manija.
- **La capa real sigue encima:** en el Acto II, la humedad, el papel tapiz y el polvo aparecen sobre el hospital, y todo se ve más opaco.
- La prueba de la capa real ahora revisa los cuatro materiales (paredes, piso, techo y escalera). Las 14 pruebas pasan.
- **No se pudo probar** con una prueba automática cómo se ve; se revisó con capturas del pasillo, el dormitorio, el techo, la escalera y el pasillo con la capa real.

### 23. La erosión visual del Acto II (tarea 3.1)
- **Ya estaba de la 1.9:** humedad, papel tapiz, polvo en el piso, platos y cartas. El calendario detenido está desde el Acto I.
- **Polvo sobre los muebles** (`scripts/polvo.gdshader`): una capa gris va encima del material de la cama, el escritorio, las mesas, los objetos de los puzles y los platos. Solo se pone en lo que mira hacia arriba, en manchas, y crece con la capa real. En el Acto I no se ve.
- **23 platos en distintos estados** (`scripts/capa_real.gd`): son los días desde la última vez que el personaje salió, y el puzle 3 se resuelve contándolos (3.7).
  - Van en filas sobre la mesa de la cocina, del `plato_01` al `plato_23`.
  - El más viejo tiene la loza amarillenta, restos secos y oscuros, y moho verde; el más nuevo está casi limpio.
  - Ninguno se sale de la mesa. La olla y las tazas quedan del otro lado.
- **El cuadro que cambia de lugar** (`scripts/cuadro_movil.gd`): es un paisaje de hospital (mar, cielo y una loma) en el pasillo del piso 2.
  - Desde el Acto II, cada vez que la persona sale del pasillo, el cuadro pasa a otra pared, sin puertas, entre 5 lugares. Nunca se mueve mientras se está en el pasillo.
  - La telemetría anota cada cambio y cuántas visitas hubo.
  - Es el cuadro del puzle 4: lo que hay debajo de la pintura y la pista en su vidrio llegan en la 3.8.
- **El Compañero, más fragmentado en el Acto II:** con la misma lucidez, su holograma falla más que en el Acto I. Con "Reducir parpadeos" sigue fallando poco.
- La prueba `herramientas/prueba_erosion.gd` tiene 15 comprobaciones. Las 15 pruebas pasan.

### 24. Los mensajes cortados (tarea 3.2)
- **Los cinco mensajes de la historia** (`scripts/mensajes_cortados.gd`), tal cual:
  1. "Ya _asi llego"
  2. "Sigo aquí, _spérame"
  3. "Mi_a la ventana"
  4. "Te bus_o desde hace días"
  5. "_quí estoy"

  En orden, las letras que faltan forman **CERCA**, la contraseña del celular del Acto III.
- **Cómo llegan:** solos durante el Acto II, el primero a los 40 segundos y después uno cada 90 segundos, aunque el chat esté cerrado. El tiempo no corre en la pausa ni durante el recuerdo.
  - Quedan en el hilo del chat, en orden, y si el chat está cerrado aparece el aviso "Nuevo mensaje del Compañero".
  - Antes de cada uno, el «escribiendo…» se corta y vuelve, como una señal que falla. La burbuja tiene un borde de estática, sin parpadear.
  - Si llegan con una conversación en curso, esperan su turno y no se mezclan.
- **Los pensamientos aprovechan:** después del primero suena "¿Ves? Se está cansando. Todo el mundo se cansa."
- **Todos llegan antes del Acto III:** si el Acto II termina antes, los que faltan llegan juntos al empezar el Acto III. El puzle del celular nunca queda sin solución.
- **Telemetría:** cuándo llega cada mensaje, si el chat estaba abierto y cuáles leyó la persona al abrirlo.
- La prueba `herramientas/prueba_mensajes_cortados.gd` tiene 19 comprobaciones. Las 16 pruebas pasan.

### 25. Puzle 3: los platos (tarea 3.7)
- **La puerta de la escalera** (cocina → cuarto de la escalera) tiene un **candado de dos números** (`scripts/puzle_3.gd`). Es el mismo teclado del puzle 1, que ahora acepta otro largo de código (`scripts/teclado.gd`). En el Acto I el candado no abre.
- **Con el Compañero:** se cuentan los 23 platos de la mesa, del más viejo al más nuevo, y la clave es **23**. La puerta se abre y el puzle cuenta como del Compañero.
  - En las ventanas de la cocina, el Compañero mira hacia la mesa.
  - En el chat, con "¿Me ayudas?", dice "Cuéntalos conmigo." (de la historia).
- **Las voces**, la primera vez que se usa el candado en el Acto II:
  - las que ayudan dicen "No mires eso. Hay otra salida.";
  - unos segundos después, las que confunden dicen "Fue solo ayer. Pon cero uno.".
- **Con las voces que confunden:** con **01** el candado no abre y suena "Ni eso te sale.". Cuenta como un intento y se puede volver a intentar. Cualquier otro número no abre ni cuenta.
- **Con las voces que ayudan:** en el lavado hay una **rejilla de ventilación suelta** junto al suelo ("[E] Mover la rejilla suelta").
  - Por el ducto se llega al cuarto de la escalera: la pantalla queda negra unos segundos ("largo y oscuro") y el personaje sale del otro lado.
  - El puzle cuenta como de las voces que ayudan y suena "¿Ves? Aquí estás bien.". El candado queda cerrado.
  - La rejilla del otro lado sirve para volver, sin contar otra vez.
- La telemetría anota los códigos probados y cada uso del ducto.
- La prueba `herramientas/prueba_puzle_3.gd` tiene 24 comprobaciones. Las 17 pruebas pasan.
- **No se pudo probar:** el sonido de arrastrarse por el ducto todavía no existe: por ahora es solo oscuridad. Queda para la tarea de sonidos.

### 26. Sin el recibo de la cocina
- Se quitó **el recibo de la última compra** de la mesa de la cocina (paso 14). Al jugar no tenía una utilidad clara: se tomaba, pero ningún puzle lo pedía. El puzle 3 se apoya solo en los platos y en el Compañero.
- La mesa sigue en la cocina, con los platos en el Acto II.
- **Reducir parpadeos** ahora tiene debajo una explicación corta de para qué sirve.
- Se ajustaron las pruebas de los puzles y de la erosión.

### 27. Puzle 4: el cuadro que cambia de lugar (tarea 3.8)
- **Cinco puertas iguales** en el pasillo del piso 2: el ático, el baño con bañera, el cuarto de la TV y los libros, el cuarto vacío y el de huéspedes.
  - Solo la **tercera a la izquierda** (la de la TV y los libros) lleva adelante. Las otras dicen "No abre.".
  - La tercera está cerrada hasta seguir un camino (`scripts/puzle_4.gd`).
- **Las voces**, la primera vez que se entra al pasillo en el Acto II:
  - las que ayudan dicen "No hace falta salir de aquí. Sigue la línea del piso.";
  - unos segundos después, las que confunden dicen "Sigue la línea roja.".
- **Con el Compañero:** cada vez que el cuadro cambia de lugar, donde estuvo la pintura blanca se descascara y aparece un **pedazo de papel tapiz** con parte de un dibujo.
  - El cuadro recorre primero paredes donde no estuvo (`scripts/cuadro_movil.gd`), así que los pedazos quedan en paredes distintas.
  - Después de cuatro cambios, los cuatro pedazos forman el **plano del piso 2**. El último tiene una cruz roja en la puerta correcta.
  - Con el plano completo, la puerta se abre y el puzle cuenta como del Compañero.
  - El cuadro ahora tiene **vidrio** (un tipo nuevo de superficie, `CUADRO`, casi invisible). El Compañero aparece ahí y **se da vuelta para mirar la pared de atrás**.
  - En el chat, con "¿Me ayudas?", dice "Mira lo que hay debajo." (de la historia).
- **Con las voces que ayudan:** una **línea azul** en el piso da una vuelta larga por el pasillo y el rellano y termina en la tercera puerta a la izquierda.
  - Al llegar al final, la puerta se abre, el puzle cuenta como de las voces que ayudan y suena "¿Ves? Aquí estás bien.".
  - Desde que se empieza a seguirla, la pared queda blanca: no aparecen más pedazos del plano.
- **Con las voces que confunden:** una **línea roja** da la vuelta y regresa al comienzo. Al llegar, cuenta el intento y el cuadro ya cambió de lugar otra vez. Se puede volver a intentar.
- **Con los puzles 3 y 4 resueltos empieza el Acto III.**
- La telemetría anota cada cambio del cuadro, cada pedazo del plano y cada línea seguida hasta el final.
- La prueba `herramientas/prueba_puzle_4.gd` tiene 27 comprobaciones, y la del Compañero ahora cuenta 26 superficies. Las 18 pruebas pasan.
- **Algo a tener en cuenta:** si alguien empieza a seguir la línea azul y la deja, la pared queda blanca igual, y el único camino que le queda es terminar la línea azul. Hay que jugarlo para ver si eso molesta.

### 28. Un Compañero que ayuda de verdad (chat y puzle 4)
- **Por qué:** al jugar, el puzle 4 no se entendía y el chat confundía más de lo que ayudaba. Las conversaciones eran de dos o tres frases y la ayuda se ofrecía una sola vez por acto.
- **El menú, que siempre está** (`scripts/chat.gd`, `scripts/companero_respuestas.gd`): al abrir el chat, y después de cada conversación ("¿Algo más?"), hay tres opciones:
  - **"¿Me ayudas?"**: la ayuda del puzle en el que está la persona;
  - **"¿Podemos hablar?"**: la próxima conversación del acto;
  - **"Nada, gracias."**: se despide sin insistir.

  Lo que tiene que decir sí o sí (el saludo del acto, un recuerdo, la niebla, el recuerdo del comedor) sale primero, aunque haya quedado el menú esperando.
- **Ayuda por niveles** (`scripts/companero_dialogos.gd`):
  - cada puzle tiene **4 niveles**, de la pista suave de la historia hasta casi la respuesta;
  - con "No entiendo." pasa al siguiente nivel y con "Gracias." vuelve al menú;
  - se puede pedir siempre, y la próxima vez retoma la última pista que vio.

  **La ayuda sabe dónde está la persona:** en el Acto II empieza diciendo dónde está el candado; en el puzle 2 sabe si ya tiene el gancho; en el puzle 4 cuenta cuántos pedazos lleva o si está siguiendo la línea azul. En el celular dice solo "Lee lo que no llegó.", como en la historia.
- **Conversaciones más largas y más conversaciones:** cada acto tiene un saludo y entre 4 y 7 conversaciones para "¿Podemos hablar?". Muchas tienen dos o tres intercambios, y el Compañero contesta con más de una frase.
- **Recuerda lo que se respondió:**
  - algunas conversaciones salen solo si antes pasó algo: si la persona le pidió que la dejara en paz, si dijo que tenía miedo o si ya llegaron los mensajes cortados;
  - el saludo del menú cambia si la persona se viene acercando ("Me alegra verte de nuevo.") o alejando ("No voy a insistir. Igual sigo aquí.").
- **Las mejoras del puzle 4** (`scripts/puzle_4.gd`):
  - cada pedazo se mira con E ("[E] Mirar el pedazo") y abre el plano con todo lo juntado; lo que falta se ve blanco y abajo dice "Pedazos: 2 de 4";
  - en el vidrio del cuadro, el Compañero mira hacia donde quedó el último pedazo; sin pedazos mira hacia abajo, a la pared;
  - con el plano completo, o al terminar la línea azul, la tercera puerta queda sin llave y la persona la abre con E.
- **Telemetría:** cada vez que la persona pide ayuda (el puzle y el nivel) y cada vez que mira el plano.
- **Pruebas:**
  - `herramientas/prueba_chat.gd` ahora tiene 49 comprobaciones; también revisa todos los textos (pasos, opciones, género, frases de la historia y los 4 niveles de ayuda);
  - `herramientas/prueba_puzle_4.gd` tiene 33.

  Las 18 pruebas pasan.
- Los textos nuevos se aprobaron el 27/10/2026.

### 29. Puzle 4 más explorativo y complicado
- **Los cuatro cuartos se abren:** el ático, el baño con bañera, el cuarto vacío y el de huéspedes ya no dicen "No abre.". Son cuartos sin salida: solo la tercera puerta a la izquierda lleva adelante.
- **El cuadro se esconde** (`scripts/cuadro_movil.gd`):
  - empieza en el pasillo;
  - cuando la persona lo encuentra (entra al cuarto donde está) y sale de ese cuarto, el cuadro se esconde en otro cuarto del piso 2, primero en los que todavía no visitó;
  - donde estuvo queda un pedazo del plano;
  - si no se lo encuentra, no se mueve.

  Para juntar los cuatro pedazos hay que encontrarlo cuatro veces.
- **Cuartos a oscuras:** en el Acto II, el ático y el cuarto vacío empiezan con la luz apagada. Hay que encontrar el interruptor.
- **Armar el plano con el mouse** (`scripts/puzle_4.gd`): al mirar un pedazo con E se abre el plano con cuatro huecos y los pedazos sueltos abajo.
  - Los pedazos se **arrastran con el mouse** a su hueco; si se arrastra uno puesto hacia abajo, vuelve a quedar suelto. También se puede hacer clic en un pedazo y después en el hueco.
  - Se **eligen con las flechas del teclado y se giran con R** (el elegido se ve amarillo). La rueda del mouse y el clic derecho también giran el pedazo que está debajo. Dos pedazos llegan girados.
- **El plano marca una llave, no la puerta.** Si marcara la puerta, no serviría: la única que no abre ya se ve sola.
  - El plano es **del piso 1**. Cuando los cuatro pedazos están en su hueco y derechos, aparece una **cruz roja sobre la planta marchita de la sala**.
  - Desde ese momento, la planta dice "[E] Buscar en la tierra". En la tierra seca hay **una llave pequeña** (`llave_tv`, en `scripts/objetos.gd`). Antes de armar el plano, la planta no tiene nada.
  - Al encontrar la llave, el puzle cuenta como del Compañero.
  - La tercera puerta a la izquierda solo abre **con esa llave en la mano** (Tab). Con la línea azul (las voces) sigue quedando sin llave: el camino largo, sin aprender nada.
- **La ayuda del Compañero cambió** para lo nuevo (aprobada el 27/10):
  - buscar en los cuartos ("El cuadro se esconde en los cuartos de este piso...");
  - cuántos pedazos lleva ("Llevas 2 de 4 pedazos. El cuadro ya está en otro cuarto.");
  - cómo armarlos ("Ya tienes los cuatro pedazos. Falta armarlos.");
  - y adónde ir con el plano armado ("La cruz del plano no está en este piso. Podrías bajar a mirar.").
- Las líneas azul y roja y las voces siguen igual.
- La telemetría anota en qué cuarto se encontró el cuadro, cada pedazo y cuándo se arma el plano.
- **El puntero no se esconde** mientras se arma el plano: un clic fuera de los pedazos ya no lo captura (`scripts/jugador.gd`, bloqueado no captura el mouse), y si algo lo esconde (por ejemplo, al volver de la pausa) vuelve a verse.
- **Los pedazos de abajo se crean una sola vez**: antes se borraban y se volvían a crear al girar, y el mouse perdía el pedazo que tenía debajo.
- **Pruebas:**
  - `herramientas/prueba_puzle_4.gd` ahora tiene 56 comprobaciones: busca el cuadro cuarto por cuarto, arma el plano (mouse, flechas y R), encuentra la llave y abre la puerta;
  - se ajustaron la de la erosión y la del chat.

  Las 18 pruebas pasan.

### 30. Guardar y continuar la partida (tarea 5.0)
- **Se guarda solo, en puntos de guardado** (`scripts/guardado.gd`, autoload "Guardado"):
  - al empezar la partida, al empezar cada acto y al resolver cada puzle;
  - no hay guardado manual y no se guarda al abrir la pausa. Si la persona sale a mitad de un puzle, al volver ese puzle empieza de nuevo;
  - en el Acto III solo se guarda al empezarlo: si la persona sale, vuelve al inicio del acto.
- **Qué se guarda:** el acto, los puzles resueltos con su camino, la lucidez, la confianza, las banderas, el inventario, dónde estaba la persona en el punto de guardado, qué puertas quedaron abiertas o sin llave, qué mensajes cortados llegaron, lo que el Compañero recuerda de las conversaciones y el ID anónimo de la telemetría.
- **Qué no se guarda:** la niebla, la conversación que se ve en el chat (los mensajes cortados sí vuelven, porque son pistas) y el avance a medias de un puzle.
- **Dónde queda:** `%APPDATA%\Godot\app_userdata\LUCID\partida.json`. Es un JSON con número de versión. Para borrarlo a mano, se borra ese archivo; los datos del estudio están aparte, en la carpeta `telemetria`.
- **Al continuar** (`GameState.restaurar()`):
  - GameState se restaura antes de armar la casa, así el mundo se ve como corresponde a ese acto y esa lucidez;
  - la lucidez nunca queda más baja que la guardada ni que el piso del acto;
  - cada puzle se reconstruye como quedó (`restaurar()` en los puzles 1 a 4); lo que ya se tomó no vuelve a aparecer.
- **Menú de inicio** (`escenas/menu_inicio.tscn`, ahora la escena que arranca): "Continuar" y "Empezar de nuevo", o solo "Empezar" (textos aprobados el 27/10):
  - "Continuar" dice cuándo se empezó la partida ("Si no la empezaste tú, elige «Empezar de nuevo»"), para que en una computadora compartida no se mezclen los datos de dos personas;
  - "Empezar de nuevo" pide confirmación;
  - si el archivo está dañado o es de otra versión, no se borra: queda aparte como `partida_danada.json` y el menú lo dice con calma.
- **El estudio** (`scripts/telemetria.gd`, formato 2):
  - al continuar sigue el mismo ID y el mismo archivo, con una sesión más;
  - el archivo dice `"partida_continuada": true`, la lista de sesiones con su fecha, y cada evento dice en qué sesión pasó;
  - "Empezar de nuevo" crea un ID nuevo.
- **Al terminar**, la partida queda marcada como terminada y el menú vuelve a "Empezar". Por ahora se marca al llegar al final; cuando existan el epílogo y el cuestionario (tarea 4.4), se marcará después.
- **El plan** cambió: la tarea 5.0 (1½ días, semana 5, antes de la prueba piloto, como excepción al congelamiento), y las tareas 3.6 y 5.1 y las consideraciones éticas dicen ahora qué pasa con la partida guardada.
- **Pruebas:** `herramientas/prueba_guardado.gd` (44 comprobaciones): guardar y cargar devuelve el mismo estado, la lucidez nunca baja, un archivo dañado no rompe el juego, "Empezar de nuevo" borra todo y el ID de la telemetría se conserva. Se ajustó la de la telemetría (formato 2).

  Las 19 pruebas pasan.

### 31. Los golpes en la puerta (tarea 3.3)
- **Cuándo** (`scripts/golpes.gd`, nodo `golpes` en la escena principal): una sola vez en el Acto II, después de resolver el puzle 3.
  - Suenan la primera vez que la persona está dentro de un cuarto (no en un pasillo, el recibidor, la escalera ni el rellano), pasados al menos 15 segundos.
  - Si en 60 segundos no entró a ninguno, suenan igual.
- **Los golpes:** tres golpes graves sobre madera, hechos con código como los susurros. Salen desde la puerta de entrada (sonido 3D): se oye de dónde vienen, también desde el piso 2. Enseguida: "Es para la puerta de al lado. No es para ti."
- **La puerta de entrada** sigue sin abrirse (el amigo no entra hasta que lo aceptan), pero ahora se puede mirar y, después de los golpes, tocar. Textos aprobados el 27/10:
  - "La puerta de entrada.";
  - "[E] Tocar la puerta";
  - después de tocarla: "Del otro lado, alguien espera."
- **Al tocarla:**
  - el Compañero aparece en la primera ventana que la persona alcanza a ver. Las ventanas de afuera más cercanas (la sala y la cocina) no se ven desde el recibidor, así que en la práctica aparece en el **vidrio entre el recibidor y la sala**;
  - pone la palma en el vidrio (gesto nuevo `mano_en_el_vidrio`: el brazo derecho sube con el esqueleto) y la cara pasa de preocupado a neutral: el alivio;
  - escribe en el chat "¿Me escuchaste? Estoy cerca. No te muevas mucho.", con el aviso si el chat está cerrado;
  - 4,5 segundos después, "No abras. Te va a ver así. Se irá. Todo el mundo se va." suena 6 dB más fuerte que lo normal, solo esa vez;
  - a los 25 segundos el Compañero baja el brazo y vuelve a lo de siempre.
- **El modelo del Compañero** (`herramientas/blender_companero.py`): los vértices de los brazos ahora solo siguen a los huesos de los brazos, y los del cuerpo solo a los del cuerpo. Antes, el costado del pantalón seguía a la mano al levantarla.
- **Para el estudio:** dónde estaba la persona al oír los golpes, si fue a la puerta y cuánto tardó, cuánto tardó en tocarla o si terminó el Acto II sin tocarla.
- **Guardado:** las banderas `escucho_golpes` y `toco_la_puerta` quedan en la partida. Si los golpes ya habían sonado, no se repiten al continuar.
- **Pruebas:** `herramientas/prueba_golpes.gd` (36 comprobaciones).

  Las 20 pruebas pasan.

### 32. El celular del Acto II (tarea 3.4)
- **Dónde y cuándo** (`scripts/celular.gd`, nodo `celular` en la escena principal):
  - en el cuarto vacío del piso 2, sobre una silla sola que mira a la puerta;
  - aparece después de los golpes en la puerta, cuando la persona no está en ese cuarto (no aparece de la nada frente a sus ojos);
  - el cuarto está a oscuras en el Acto II: la pantalla encendida da luz y se ve desde el pasillo.
- **La pantalla** (textos aprobados el 28/10): "+506 8•••-••12" (un contacto sin nombre), "23 llamadas perdidas" (una por cada día desde la última vez que salió el personaje) y "9 mensajes sin leer".
- **Cuesta acercarse, pero nunca bloquea:**
  - a 3 m suena "¿Y qué le vas a decir después de tanto tiempo?";
  - mientras está cerca, la persona camina a la mitad de la velocidad (`freno` nuevo en `scripts/jugador.gd`) y la vista se mece un poco;
  - pasa hasta tres veces (cuenta otra vez si se aleja más de 4 m y vuelve); después ya no.
- **Al tomarlo ("[E] Tomar el celular"):**
  - los pensamientos se aceleran: tres frases a la vez;
  - la pantalla se distorsiona 1,5 segundos (`scripts/distorsion.gdshader`); con "Reducir parpadeos" solo ondula despacio, sin saltos;
  - el celular desaparece y, 2 segundos después, suena "Mejor así. Hiciste bien en no contestar.";
  - el Compañero aparece en la superficie más cercana que la persona alcanza a ver (primero un espejo; en el cuarto vacío, su ventana) y escribe "Está bien. Lo encontrarás de nuevo.".
- **Si no lo toma**, al empezar el Acto III desaparece (el Acto III tiene su propio celular).
- **Para el estudio:** cuándo apareció, cada vez que la persona se acercó y se alejó, si lo tomó y cuánto tardó, o si terminó el Acto II sin tomarlo.
- **Guardado:** las banderas `celular_aparecio` y `toco_celular` quedan en la partida.
- **Pruebas:** `herramientas/prueba_celular.gd` (32 comprobaciones).

  Las 21 pruebas pasan.

### 33. El tono, el cable y el cuarto de TV: el cierre del Acto II (tareas 3.4 y 3.5)
- **El tono de llamada** (`scripts/celular.gd`): 3 segundos después de que aparece el celular (justo después de los golpes), suena desde el cuarto vacío.
  - Es un tono hecho con código, en sonido 3D, que suena unas cuatro veces (12 segundos). Nadie contesta.
  - Al terminar, la pantalla pasa de "23 llamadas perdidas" a "24 llamadas perdidas" (texto aprobado el 28/10): era el amigo, mientras golpeaba la puerta.
  - Para el estudio: cuándo sonó y cuánto tardó la persona en ir hacia el tono.
- **El cable del cargador:** un tubo blanco y fino sobre el piso, con curvas suaves (no es una línea pintada).
  - Sale del enchufe del cuarto de TV y libros, pasa por debajo de su puerta, va por el borde oeste del pasillo (no por el medio, donde están las líneas del puzle 4) y llega hasta el celular, subiendo por la pata de la silla.
  - Aparece con el celular y se queda aunque el celular se vaya: un cable que llega a una silla vacía. En el Acto III, el cable del cargador marca el camino real (puzle 5).
- **El puzle 4 termina al entrar al cuarto** (`scripts/puzle_4.gd`): sacar la llave de la maceta o abrir la puerta ya no resuelve nada. El puzle se resuelve al entrar, por el camino con el que se abrió la puerta (con la llave: el Compañero; por la línea azul: las voces que ayudan), y ahí empieza el Acto III.
- **El cuarto de TV y libros** (`scripts/cuarto_tv.gd`, textos aprobados el 28/10):
  - un sofá contra la pared norte, con una cobija arrugada y una almohada: "Una cobija y una almohada. Aquí se duerme hace días.";
  - la tele apagada con su marco, sobre un mueble bajo: "La tele apagada.". Mientras la puerta está abierta en el Acto II, el Compañero puede aparecer en su pantalla negra;
  - tres pilas de libros en el piso: "Libros sin abrir.";
  - el enchufe donde empieza el cable;
  - todo con polvo (`capa_real.gd`).
- **El cierre del Acto II, al entrar** (tarea 3.5):
  - el primer destello: durante un segundo la capa real se ve del todo (el apartamento con semanas de abandono) y después la imagen se recompone despacio. Con "Reducir parpadeos" entra con un fundido, sin salto;
  - los pensamientos suenan juntos por primera vez: "Abre la puerta.", "No te muevas.", "Llama a alguien.", "Nadie va a contestar.";
  - desde ahí el Compañero solo aparece en ventanas grandes (de 1,4 m² o más): deja la tele y pasa a la ventana del cuarto. Al continuar una partida en el Acto III, sigue igual.
  - Para el estudio: el cierre del acto y el destello.
- **Pruebas:**
  - `herramientas/prueba_cuarto_tv.gd` (20 comprobaciones);
  - la del celular ahora tiene 44 (el tono, las 24 llamadas y el cable);
  - la del puzle 4 tiene 59 (el puzle se resuelve al entrar al cuarto).

  Las 22 pruebas pasan.

### 34. Sin estudio: solo el aviso de contenido (tarea 3.6)
- **Decisión del 28/10/2026:** LUCID no se usará para un estudio psicológico. Queda solo como una experiencia para empatizar. Por eso no hay consentimiento, código de participante ni cuestionarios (se llegaron a hacer y se quitaron antes del commit).
- **El aviso de contenido sí queda** (`scripts/aviso_contenido.gd`): al tocar "Empezar" en el menú, antes de jugar, dice de qué trata el juego (la soledad, el aislamiento y la salud mental; voces que dicen cosas duras; sin violencia ni sustos), que se puede pausar y salir con Esc, y muestra los recursos de ayuda (9-1-1 y Línea Aquí Estoy, de `scripts/recursos_ayuda.gd`). Botones "Seguir" y "Salir". Al continuar una partida no se repite. Textos aprobados el 28/10.
- **La telemetría queda apagada** (`scripts/telemetria.gd`): el juego no anota nada de quien juega y no escribe ningún archivo.
  - Solo se enciende si el equipo abre el juego con la opción `--telemetria`, para las pruebas con personas de confianza (por ejemplo, para ver dónde se traban en un puzle):
    ```bash
    godot --path . -- --telemetria
    ```
  - El código que anota cada cosa sigue en los scripts; sin la opción no hace nada.
  - Sin telemetría, la partida guardada no lleva ID.
- **El menú de inicio** sigue avisando cuándo se empezó una partida guardada, para que en una computadora compartida nadie continúe la de otra persona.
- **Pruebas:**
  - la de la telemetría (18) comprueba que viene apagada, que se enciende solo con `--telemetria` y que nunca se enciende sola en las pruebas;
  - la del guardado (47) pasa por el aviso de contenido y revisa que no tenga consentimiento ni estudio.

  Las 22 pruebas pasan.

### 35. La superposición total del Acto III (tarea 4.1)
- **El apartamento real completo** (`scripts/apartamento.gdshader`), dibujado con código: donde la capa real pasa de la mitad, el hospital deja lugar al apartamento.
  - Paredes: todo papel tapiz, sin zócalo ni franja de hospital.
  - Piso: tablas de madera gastada, cada una con su tono y su veta. El polvo encima es un poco más fino que sobre el vinilo, para que se vea la madera.
  - Techo: yeso liso amarillento, en lugar de las placas.
  - Escalera: de madera.
  - La humedad y el polvo siguen encima. Con la capa al máximo (el destello del cuarto de TV) ya no queda nada del hospital.
- **Mezcla con ruido** (variable global nueva `capa_mezcla`, en `project.godot`): en el Acto III, unas zonas de cada pared, piso y techo muestran más el apartamento y otras siguen siendo hospital. Esas manchas se mueven despacio. En los actos I y II vale 0: no cambia nada.
- **Transparencia que oscila** (`scripts/capa_real.gd`): en el Acto III, cuánto se ve el apartamento sube y baja solo, de 0,16 a 0,84, con dos vaivenes de 11 y 17 segundos (así no se repite igual).
  - Nunca cambia de golpe: como mucho 0,17 por segundo.
  - Con "Reducir parpadeos" el vaivén es más chico y más lento.
  - `forzar()` detiene el vaivén y la mezcla (el destello y el puzle 5) y `soltar()` los devuelve.
- **El apartamento oscuro** (`scripts/lucidez_mundo.gd`): cuando la capa real pasa de la mitad, la imagen se apaga hasta un 30 %. El hospital es blanco y brillante; el apartamento, apagado. En el Acto II la capa nunca pasa de la mitad, así que no cambia.
- **Pruebas:** la de la capa real tiene 36 comprobaciones (13 nuevas): el vaivén, sus límites, que nunca cambie de golpe, "Reducir parpadeos", la mezcla, `forzar()` y `soltar()`, y que el apartamento oscurezca.

  Las 22 pruebas pasan.
- **No se pudo probar** con una prueba automática cómo se ve, porque las pruebas corren sin pantalla: se revisó con capturas del pasillo y la sala con el hospital dominando, a la mitad y con el apartamento dominando.

### 36. Muebles para la casa y el hospital (tarea 4.7)
- **28 muebles nuevos** (`scripts/muebles.gd`, nodo `muebles` en la escena principal), hechos con cajas y cilindros. Cada uno tiene **dos versiones en el mismo lugar**: la del hospital (metal, blanco, clínico) y la de la casa (madera, telas). La cama de hospital del dormitorio también tiene su versión de casa: una cama de madera con cabecera.
- **Qué hay en cada cuarto** (hospital → casa):
  - **Dormitorio:** mesita con ruedas, silla de plástico, portasuero y armario de metal → mesita de noche con lámpara, silla con ropa, perchero con abrigo y cómoda.
  - **Sala y comedor:** fila de sillas de plástico, estantería de metal, mesa plegable y sillas → sofá, estante con libros, mesa de comedor y sillas de madera. La mesa quedó junto a la silla del recuerdo.
  - **Cocina:** gabinetes blancos con pileta de acero, armario de medicamentos y carro de curaciones → mesada de madera con platos en la pileta, refrigerador y cocina con una olla.
  - **Lavado:** carro de ropa sucia y carro de sábanas → lavadora y tendedero con ropa.
  - **Baño:** lavamanos e inodoro con barras → lavamanos con mueble, toalla e inodoro.
  - **Estudio:** archivador, camilla de consultorio y taburete → librero, sillón con una mesita y silla de escritorio.
  - **Recibidor:** banca de espera con alcohol en gel → zapatero.
  - **Ático:** estantes de metal, sillas apiladas y cajas de insumos → cajas de mudanza, bicicleta, maleta y cajas.
  - **Baño con bañera:** bañera con barandas y silla de ducha, y lavamanos → bañera con cortina y lavamanos con mueble.
  - **Rellano:** una planta de plástico → una lámpara de pie.
  - **Huéspedes:** cama sin sábanas y mesita con ruedas → cama de huéspedes con una maleta encima y una maleta abierta.
  - El cuarto vacío, el cuarto de TV y el armario quedan como estaban.
- **Cuándo se ve cada versión:** según la capa real, igual que las paredes. En los actos I y II, solo el hospital (la capa nunca pasa de la mitad). En el Acto III se disuelven de una a la otra con el vaivén. En el destello del cuarto de TV, todo de casa.
- **Solo decoración:** no se miran con E. Tienen choque y llevan polvo en el Acto II.
- **No tapan nada:** ni las puertas, ni los interruptores, ni los números del puzle 1, ni el calendario, ni las paredes donde se esconde el cuadro, ni las líneas del puzle 4, ni el cable del cargador, ni las rejillas del ducto.
- **Arreglos al probar:**
  - la mesa del comedor cortaba el paso entre la sala y el comedor: se movió al norte, junto a la silla del recuerdo;
  - las sillas de espera del rellano cortaban el paso al pasillo alto: el rellano tiene solo una planta en un rincón, porque las líneas del puzle 4 lo recorren entero;
  - la silla del escritorio tapaba el escritorio (no se podía leer): quedó corrida al costado.
- **Pruebas:** `herramientas/prueba_muebles.gd` (25 comprobaciones): están todos con sus dos versiones, cambian con la capa real, no se encima uno con otro y ninguno queda sobre una puerta, un interruptor o una pista de un puzle (solo cuenta lo que está en el mismo cuarto). Las pruebas del jugador, las luces, el Compañero y los puzles revisan que se pueda recorrer todo.

  Las 23 pruebas pasan.

### 37. El Compañero en tamaño real y los tres momentos hacia el celular (tarea 4.2)
- **El celular del Acto III está en el dormitorio**, sobre la mesita de noche: el cuarto donde empezó todo, la "habitación de paciente". En el Acto III su puerta tendrá el candado de cuatro números (puzle 6, tarea 4.6). El celular se apoya sobre la mesita (la de hospital es más alta que la de casa) y vibra muy débil (sonido 3D hecho con código, en bucle, a −24 dB).
- **El Compañero en tamaño real** (`scripts/companero_real.gd`): por primera vez no está en un vidrio sino en el mundo. Es el mismo modelo con el holograma, del tamaño de una persona (la cabeza a 1,78 m), con la estela que sube desde el suelo. No tiene choque: se lo puede atravesar.
  - Llora: la cara de llanto, y la boca se abre y se cierra sin sonido.
  - Extiende el brazo hacia un lugar (con el esqueleto) y se gira despacio hacia la persona.
  - Aparece y se disuelve con un fundido.
- **La aparición** (`aparecer_en_tamano_real()` en `scripts/momentos.gd`): frente a la persona, llorando, señala hacia el dormitorio; vibra el celular y los pensamientos tapan todo. Mientras tanto no está en ningún vidrio. Se va si la persona se aleja o a los 14 segundos. La va a llamar el puzle 5 al terminar (tarea 4.5).
- **El carril** (`scripts/jugador.gd`): durante los tres momentos la persona solo puede avanzar por el camino de la puerta del dormitorio al celular. Puede mirar libre, pero no volver atrás ni salirse más de 30 cm a los costados.
- **Los tres momentos** (`empezar()`, lo va a llamar el candado del puzle 6):
  1. "No lo tomes, vas a molestar." El Compañero, en el camino, le extiende la mano a la persona: solo puede avanzar hacia su mano.
  2. Al llegar a él se disuelve y reaparece detrás, junto a la mesita, señalando el celular. "¿Ves? No está aquí de verdad. Nadie está." En el chat: "Estoy bien. Sigue."
  3. Frente al celular, el Compañero ya no aparece en ningún lado y los pensamientos suenan seis a la vez, más fuertes que nunca. Ahí sigue la contraseña del puzle 6 (señal `frente_al_celular`; `terminar()` suelta el carril).
  - Se anota cuánto tardó la persona en cada momento (solo si el equipo encendió la telemetría).
  - Las frases son de la historia, tal cual.
- **Al ajustar con capturas:** en el momento 1, si el Compañero señalaba el celular, el brazo quedaba de espaldas a la cámara (el celular está detrás de él). Por eso en el momento 1 le extiende la mano a la persona, y en el momento 2, ya al lado de la mesita, señala el celular.
- **Escena de prueba** (`herramientas/escena_momentos.tscn`, se abre y se juega con F6): mientras no existan los puzles 5 y 6, empieza en el Acto III en el pasillo con la aparición; al entrar al dormitorio empiezan los tres momentos. No guarda la partida.
- **Arreglo (muebles, tarea 4.7):** la cama de hospital del dormitorio no se veía al empezar el Acto I. Al separarla de su versión de casa, sus piezas se movían fuera de la casa (al doble de distancia del centro), porque se movían antes de que su nodo nuevo estuviera en la escena. Ahora quedan en su lugar, y `prueba_muebles` (26) comprueba que las piezas de las dos camas estén donde está la cama.
- **Pruebas:** `herramientas/prueba_momentos.gd` (31 comprobaciones).

  Las 24 pruebas pasan.

### 38. Puzle 5: las dos capas (tarea 4.5)

- **El camino real** (`scripts/puzle_5.gd`): empieza al salir del cuarto de TV en el Acto III. Va por el pasillo alto y el rellano, baja la escalera de caracol, cruza la cocina y llega al recibidor, a las cartas sin abrir de la entrada. Lo marca el cable blanco del cargador sobre el piso.
- **Las capas se turnan:** primero domina el apartamento unos 5 segundos y se ve el cable. Después vuelve el hospital unos 20 segundos y el cable ya no se ve: hay que recordar el camino. Así una y otra vez. Los cambios tardan algo más de un segundo, y con "Reducir parpadeos" unos tres.
- **Paredes del hospital** (5): blancas, de piso a techo. Se ven solo cuando domina el hospital y se atraviesan. Están justo sobre el camino real: al salir del cuarto de TV, en la entrada del rellano, en el rellano, en la cocina y delante de las cartas.
- **Cosas del apartamento:** cajas apiladas en el pasillo alto, un estante caído en el rellano y bolsas de basura dispersas por la cocina. Se ven solo cuando domina el apartamento, pero chocan. Están en los caminos que el hospital muestra libres.
- **Las voces:** al volver el hospital suenan "Por aquí." y "No, por allá." desde lados opuestos. A veces la primera viene del lado correcto y a veces no. También suenan cuando la persona choca con algo que no veía.
- **El Compañero** se queda en la ventana grande donde sigue el camino: la del rellano arriba y la de la cocina abajo. No señala.
- **No se puede perder:** si la persona se aleja más de 2,5 m del camino, el apartamento vuelve a dominar para que vea el cable otra vez.
- **Al llegar a las cartas** se resuelve con el Compañero y sube la lucidez. Las paredes y las cosas se disuelven, la capa vuelve a su vaivén y, dos segundos después, aparece el Compañero en tamaño real en el recibidor, hacia el pasillo (`aparecer_en_tamano_real()` ahora acepta el lugar).
- **El cable del Acto III** sigue después de las cartas por el pasillo, por debajo de la puerta del dormitorio, hasta la mesita del celular (puzle 6). Se ve durante todo el Acto III cuando domina el apartamento. El cable del Acto II (hasta el cuarto vacío) ya no está en el Acto III.
- **En el Acto III no se guarda a mitad** (regla del guardado, tarea 5.0): al continuar, el puzle empieza de nuevo.
- **Telemetría** (solo si el equipo la encendió): cuánto tardó, cuántas veces chocó con algo que no veía y cuántas veces se alejó del camino.
- **Al ajustar con la prueba de caminar:** en la escalera, el camino iba muy pegado a la baranda y la persona no cabía (ahora va a 1 m del centro). En la cocina, la hoja abierta de la puerta del candado tapaba el paso: el camino la rodea.
- **Escena de prueba** (`herramientas/escena_puzle_5.tscn`, se abre y se juega con F6): empieza en el Acto III dentro del cuarto de TV, con las puertas del camino abiertas. No guarda la partida.
- **El Compañero no se pisa:** el puzle lo manda a su ventana solo al cambiar de tramo. Así, si la historia lo lleva a otro lado, el puzle no lo vuelve a mover. La prueba y la escena de los momentos (tarea 4.2) ahora empiezan con el puzle 5 resuelto, como en el juego.
- **Las bolsas de la cocina,** después de probarlo: eran esferas negras y brillantes, y parecían bolas. Ahora son cinco bolsas sueltas, dispersas por la cocina (cada una choca por su cuenta), mates, aplastadas y torcidas (cada una distinta), con el cuello del nudo blanco y algo de ropa tirada al lado. Siguen lejos del camino real.
- **Arreglo, después de probarlo:** el tramo del cable que sigue de las cartas hasta el celular se veía desde antes, y en el recibidor parecía que el cable seguía hacia el dormitorio. La persona lo seguía sin pasar por las cartas, el puzle no se resolvía y el celular no se podía tomar. Ahora ese tramo aparece solo al resolver el puzle.
- **Pruebas:** `herramientas/prueba_puzle_5.gd` (39 comprobaciones). Entre otras cosas, una persona camina el camino entero, de punto en punto, hasta las cartas.

  Las 25 pruebas pasan (805 comprobaciones).

### 39. Puzle 6, el comienzo: el celular la rechaza (tarea 4.6, primera parte)

Al probar el puzle 5 se llegaba al celular y no pasaba nada. Ahora, al intentar tomarlo, el celular rechaza a la persona y la puerta del dormitorio se cierra con candado: así empieza el puzle 6.

- **Al intentar tomarlo** (`scripts/puzle_6.gd`): después del puzle 5, el celular de la mesita muestra "[E] Tomar el celular". Al usarlo:
  - la pantalla se distorsiona (como el celular del Acto II; con "Reducir parpadeos", suave);
  - suenan cuatro pensamientos a la vez;
  - la persona pierde el control y la empujan hacia atrás, mirando el celular, hasta el pasillo (unos 2 segundos);
  - al salir, la puerta del dormitorio se cierra de golpe (un portazo hecho con código) y aparece un candado de cuatro números en la pared del pasillo, junto a la puerta;
  - después suena un pensamiento nuevo, aprobado el 29/10/2026: "Eso no es para ti." El celular sigue vibrando del otro lado.
- **El candado** abre con 1203 (el día que se conocieron, de la historia). Al abrirlo, la puerta se abre y empiezan los tres momentos hacia el celular (tarea 4.2). La puerta no se abre con la mano: "Tiene un candado."
- **Cambio en la historia, aprobado:** el paso 1 del puzle 6 (la ventana, la planta y la lluvia) ya no sirve para descubrir dónde está el celular, porque la persona ya lo sabe. Ahora servirá para calmar los pensamientos, que quedan al máximo después del empujón, y poder volver a la puerta. El documento de la historia se actualiza en la 4.6.
- **Falta (tarea 4.6):** el paso 1, las cartas y la foto del paso 2, y el paso 3 (la contraseña CERCA).
- **Otros cambios:** `jugador.gd` tiene `empuje` (mientras no es cero, la persona se mueve sin control); `puerta.gd` puede cerrarse más rápido (`cerrar(segundos)`), para el portazo.
- **Bandera:** `celular_rechazado`. En el Acto III no se guarda a mitad: al continuar, vuelve a pasar.
- **Telemetría** (solo si el equipo la encendió): cuánto tardó desde el puzle 5 en intentar tomarlo, y cada número probado en el candado.
- **Escena de prueba** (`herramientas/escena_puzle_6.tscn`, con F6): empieza en el Acto III con el puzle 5 resuelto, en el pasillo frente al dormitorio. No guarda la partida.
- **Arreglo, después de probarlo:** el celular no se podía tomar cuando dominaba la casa. La mesita de casa es más baja y el celular baja con ella, pero lo que choca de la mesita sigue a la altura de la del hospital y lo tapaba. Ahora lo que se mira para tomarlo cubre toda la mesita y sube más arriba, y va en una capa de choque nueva, "solo para mirar" (`jugador.gd`): el rayo de la mirada lo ve, pero nadie choca con ello.
- **Pruebas:** `herramientas/prueba_puzle_6.gd` (36 comprobaciones; mira el celular con el rayo de verdad desde varios lugares, con el hospital y con la casa). `prueba_pensamientos` ahora cuenta 42 frases.

  Las 26 pruebas pasan (841 comprobaciones).

### 40. Puzle 6: el celular, de punta a punta (tarea 4.6)

Los tres pasos del mega puzle final, después del empujón (entrada 39). Textos aprobados el 30/10/2026.

- **Paso 1, volver al presente** (`scripts/puzle_6.gd`):
  - Después del empujón los pensamientos suenan 8 dB más fuerte (`lucidez_mundo.gd` lo suma al canal de los pensamientos). El candado no se puede usar ("Los pensamientos no dejan pensar.") y cerca de la puerta del dormitorio cuesta acercarse: camina más lento y la vista se mece, como con el celular del Acto II.
  - En la sala hay tres cosas, cada una se usa una vez y baja un tercio del ruido: "[E] Mirar por la ventana" en el alféizar de la ventana grande ("Una luz gris. Afuera es de día, aunque no se note."), "[E] Tocar la tierra" en la planta marchita ("La tierra está seca. Se deshace entre los dedos.") y "[E] Escuchar" en la ventana oeste, donde se oye la lluvia ("Llueve. Cada gota pega en el vidrio, una por una."). Después de cada una: "Esto no sirve de nada."
  - El Compañero se queda en la ventana grande de la sala y mira hacia la siguiente cosa, sin señalarla. El vidrio sigue siendo suyo ("[E] Hablar"): lo que se mira para la luz está en el alféizar, debajo.
  - La lluvia es un sonido hecho con código (un murmullo y gotas sueltas), en la ventana oeste.
  - Con las tres hay silencio: la puerta ya no cuesta y el Compañero vuelve a moverse solo.
- **Paso 2, las cartas y la foto:**
  - "[E] Mirar las cartas" en la entrada abre un panel (`scripts/cartas.gd`) con las ocho cartas, todas firmadas "A.". Cada una tiene la fecha del sello y una frase con una palabra subrayada; tres sellos están tapados por el polvo ("Limpiar el polvo"). La primera vez: "No las abras. Son cuentas."
  - Se eligen una por una, de la más vieja a la más nueva. Bien ordenadas, las palabras dicen "La clave es el día que nos conocimos."; si no, "Así no se lee nada." y se puede volver a empezar.
  - La foto de la sala: "[E] Dar vuelta la foto" → "Atrás, escrito a mano: 12 de marzo."
  - El candado abre con 1203 y empiezan los tres momentos (tarea 4.2).
- **Paso 3, lo que no llegó:** frente al celular, "[E] Desbloquear el celular" abre la pantalla de la contraseña: el mismo panel del teclado, con letras (`teclado.gd` ahora acepta letras). Con otra palabra, "No es esa."; con CERCA se resuelve el puzle (la lucidez llega a 100), terminan los tres momentos y se avisa que empieza el final (señal `desbloqueado`, para la tarea 4.3).
- **La ayuda del Compañero** cambia según el paso: las tres cosas de la sala, después las cartas y la foto, y en el paso 3 solo "Lee lo que no llegó." Al pasar de un paso a otro, la ayuda empieza otra vez por la menos clara.
- **Arreglo:** en el Acto III, `celular.gd` devolvía la velocidad normal a la persona en cada cuadro (aunque otra parte del juego la frenara). Ahora solo lo hace si fue él quien la frenó.
- **Arreglo, el celular no se veía:** con las dos capas mezcladas quedaba a media altura entre la mesita de hospital y la de casa, escondido dentro del cajón de la de hospital y pegado a la base de la lámpara. Ahora va encima de la mesita que más se ve y un poco al lado de la lámpara (`momentos.gd`).
- **Banderas:** `sentido_mirar`, `sentido_tocar`, `sentido_escuchar`, `cartas_ordenadas`, `vio_la_foto`, `candado_del_celular_abierto`. En el Acto III no se guarda a mitad.
- **Telemetría** (solo si el equipo la encendió): cada sentido, cuándo se calmaron los pensamientos, las cartas (mirarlas, limpiar el polvo, el orden), la foto, el candado y cada contraseña probada.
- **Escena de prueba** (`herramientas/escena_puzle_6.tscn`, con F6): ahora sirve para todo el puzle. Con `-- --paso2` o `-- --paso3` (en los argumentos de la escena) empieza en ese paso.
- **Pruebas:** `herramientas/prueba_puzle_6.gd` (86 comprobaciones; las tres cosas de la sala se miran con el rayo de verdad).

  Las 26 pruebas pasan (891 comprobaciones).

### 41. El final: la llamada y «...ayuda.» (tarea 4.3)

Empieza al escribir CERCA en el celular (puzle 6, paso 3). Los textos son los de la historia; "[E] Contestar" y el aviso de la barra se aprobaron el 02/11/2026.

- **La llamada** (`scripts/final.gd`, lo crea `puzle_6.gd`): la pantalla del celular titila y suena un timbre. Después aparece "[E] Contestar" sobre el celular.
- **Silencio:** al contestar, los pensamientos callan por primera vez en todo el juego y no vuelven. La persona ya no se mueve. Se oye la línea de la llamada y aparece «¿Estás ahí? ¿Puedes escucharme?» (no hay voz grabada: solo el texto).
- **La barra de silencio:** "Mantén presionada la barra espaciadora" (nueva acción `barra` en `project.godot`). Mientras se mantiene presionada se llena en unos 4 segundos. Si se suelta antes, se vacía despacio y no pasa nada; se puede intentar sin límite. Si se suelta llena: «...ayuda.».
- **Corte a negro:** pasos que suben la escalera, una llave en la cerradura y una puerta que se abre. Una luz blanca entra como una franja que se ensancha, con «Luz que entra.» en letras oscuras; después, en negro, «Manos que sostienen.».
- **Al terminar** se ve la pantalla de recursos de ayuda (`pausa.gd`, que ahora está en el grupo `pausa`). El epílogo será la tarea 4.4.
- Los pasos son una grabación (`sonidos/final/pasos.wav`): un audio de WhatsApp pasado a WAV con el conversor de Windows y recortado a los 4,4 segundos de pasos que vienen después del click, con una entrada y una salida suaves. El timbre, la línea, la llave y la puerta están hechos con código.
- Si se restaura la partida antes de terminar, el final vuelve a empezar desde cero.
- **La mesita del celular ya no cambia:** es siempre la de hospital, en los tres actos (`SIEMPRE_DE_HOSPITAL` en `muebles.gd`; no tiene versión de casa). Al cambiar entre la de hospital y la de casa, el celular cambiaba de altura y muchas veces no se podía tomar. Ahora el celular está siempre a la misma altura (`momentos.gd`), y el arreglo de la entrada 40 (ponerlo sobre la mesita que más se veía) ya no hace falta.
- **Bandera:** `final`. **Telemetría** (solo si el equipo la encendió): `final_llamada`, `final_contestada`, `final_barra_soltada_antes` (segundos y cuánto se llenó), `final_ayuda` (segundos de la barra y cuántas veces se soltó antes) y `final_terminado`.
- **Escena de prueba** (`herramientas/escena_final.tscn`, con F6): empieza frente al celular; E, CERCA y sigue el final.
- **Pruebas:** `herramientas/prueba_final.gd` (36 comprobaciones). `prueba_puzle_6.gd` comprueba que al restaurar el final no empezó y que la mesita del celular no cambia (87). `prueba_muebles.gd` (28) y `prueba_momentos.gd` ahora esperan la mesita fija.

  Las 27 pruebas pasan (930 comprobaciones).

### 42. Guardar todo lo que se hizo (cambio a la tarea 5.0)

Antes se guardaba solo al empezar cada acto y al resolver cada puzle, y en el Acto III nada a mitad: al salir se perdía lo hecho después. Desde el 02/11/2026 se guarda con cada avance, esté donde esté la persona (`scripts/guardado.gd`).

- **Cuándo se guarda:** al empezar cada acto, al resolver cada puzle, cada vez que se anota algo nuevo (una bandera: un sentido, las cartas, el candado, el rechazo del celular...; nueva señal `bandera_marcada` en `estado_juego.gd`), al tomar o dejar un objeto, cada 30 segundos (dónde está), al abrir la pausa y al salir (también con la X de la ventana, `pausa.gd`). También en el Acto III.
- **El empujón del celular:** si se guarda en pleno empujón, la persona queda guardada donde termina, en el pasillo con la puerta cerrada (`lugar_al_guardar()` en `puzle_6.gd`): nunca encerrada en el dormitorio.
- **Al continuar en el Acto III:** el celular sigue vibrando y, si el candado ya se abrió, los tres momentos vuelven a empezar desde la puerta (antes la contraseña no se habría podido escribir).
- **Después del final** no se guarda más: la partida queda como terminada.
- **Lo que todavía no se guarda:** el avance a medias dentro de un puzle que el juego no anota (las líneas del puzle 4, los pedazos del plano, las cartas elegidas sin terminar el orden...). Ese puzle empieza de nuevo.
- **Pruebas:** `herramientas/prueba_guardado.gd` (58 comprobaciones; ahora también el guardado con cada avance, cada 30 segundos, con la pausa, en el empujón y al continuar en el Acto III).

  Las 27 pruebas pasan (941 comprobaciones).

### 43. La barra de los pensamientos (puzle 6, paso 1)

En el paso 1 no se veía cuánto faltaba para calmar los pensamientos, y parecía que el candado seguía bloqueado aunque ya estuvieran calmados.

- Arriba de la pantalla, mientras los pensamientos no dejan pensar, aparece la barra «Los pensamientos» (`puzle_6.gd`). Cada sentido (mirar, tocar, escuchar) la llena un tercio.
- Llena: dice «Los pensamientos se callan.», los pensamientos que sonaban se callan y la barra se va. Desde ese momento el candado acepta el código.
- Textos aprobados el 02/11/2026: «Los pensamientos» y «Los pensamientos se callan.».
- **La taza de café, un cuarto sentido (oler):** la taza vieja de la sala dice "[E] Oler el café" en el paso 1 y, al usarla, «El café está frío. Ya no huele a nada.» (aprobado el 02/11/2026). Alcanza con **tres de los cuatro** sentidos para llenar la barra. Bandera `sentido_oler`. Cambia la historia y el plan, que hablaban de tres cosas.
- **Pruebas:** `prueba_puzle_6.gd` (96 comprobaciones: la barra aparece vacía, se llena un tercio por sentido, llena dice que se callan y después se va; la taza se mira con el rayo de verdad y, con mirar y escuchar hechos, oler el café llena la barra).

  Las 27 pruebas pasan (950 comprobaciones).

### 44. La puerta del final, grabada

- En el corte a negro del final, la puerta que se abre ahora es una grabación (`sonidos/final/puerta.wav`), como los pasos: un audio de WhatsApp pasado a WAV con el conversor de Windows y recortado a los 2 segundos de la puerta (de 1,5 a 3,5 s del original, sin el click del principio), con una entrada y una salida suaves. Termina justo cuando entra la luz.
- El timbre, la línea y la llave siguen hechos con código.
- **Pruebas:** `prueba_final.gd` (38 comprobaciones).

  Las 27 pruebas pasan (952 comprobaciones).

### 45. El epílogo (tarea 4.4)

- Cuando termina el final («Manos que sostienen.»), empieza el epílogo (`epilogo.gd`, que crea `final.gd`): texto blanco sobre negro, sin música, con una respiración tranquila de fondo (hecha con código, en bucle). Avanza solo, con fundidos suaves:
  - **Parte 1:** las cuatro frases de la historia, una tras otra («El hospital nunca existió.» … «Una sola palabra fue suficiente.»).
  - **Una pausa larga** (unos 5 segundos de negro).
  - **Parte 2:** las cifras de la OMS, con la fuente, y «El Compañero no se rindió. / Tú tampoco tienes que hacerlo.».
  - **El cierre:** las líneas de ayuda (las mismas de la pausa, de `recursos_ayuda.gd`), las dos frases del proyecto y el botón «Cerrar el juego». Se queda hasta que la persona lo cierra.
- Esc sigue abriendo la pausa en todo momento, y el epílogo se detiene mientras tanto. Ya no aparece la pantalla «Antes de irte» al terminar (sigue apareciendo al salir antes).
- **Las cifras, verificadas el 03/11/2026** en el [comunicado de la OMS del 30/06/2025](https://www.who.int/news/item/30-06-2025-social-connection-linked-to-improved-heath-and-reduced-risk-of-early-death): 1 de cada 6 personas en el mundo vive con soledad; la soledad se asocia con más de 871 000 muertes al año (cerca de 100 cada hora). La cifra de muertes es solo de la soledad, no del aislamiento social, y por eso la frase cambia respecto de la historia. Esa frase y la línea de la fuente se aprobaron el 03/11/2026.
- Telemetría: `epilogo_empezado`, `epilogo_cierre`.
- **Pruebas:** `prueba_final.gd` (52 comprobaciones: el epílogo empieza al terminar el final, con la respiración; las frases salen todas y en orden, las dos partes no se ven a la vez y hay una pausa larga entre ellas; se detiene con la pausa; el cierre tiene las líneas de ayuda, se queda y el botón cierra el juego).

  Las 27 pruebas pasan (966 comprobaciones).

### 46. Más muebles, para que no se vea vacío

- **El plano** (`docs/plano_muebles.html`): los dos pisos con todos los muebles, lo que ya había y lo que los puzles necesitan libre. Se puede ver con los nombres del hospital o de la casa.
- **18 muebles nuevos** en `MUEBLES` (`scripts/muebles.gd`), con choque y sus dos versiones (hospital → casa):
  - **Sala:** mesa baja con revistas → mesa de centro; silla de ruedas vacía → sillón con un cojín; dispensador de agua → lámpara de pie.
  - **Comedor:** carro con bandejas de comida → aparador con loza.
  - **Cocina:** un taburete en la mesa → una silla de madera. Una sola: come solo.
  - **Lavado:** estante con sábanas → estante con detergentes; bolsa de ropa sucia en su aro → canasto desbordado.
  - **Armario:** estante con cajas de guantes y gasas → cajas de zapatos y ropa de invierno.
  - **Estudio:** lámpara de exploración → lámpara de pie.
  - **Dormitorio:** sillón de acompañante, vacío → baúl de madera.
  - **Ático:** colchones apoyados en la pared → sillón tapado con una sábana; silla de ruedas vieja → caja de adornos de Navidad.
  - **Baño con bañera:** inodoro con barras → inodoro (antes no tenía); silla de ducha → cesto de ropa.
  - **TV y libros:** mesa con un dominó a medio jugar y dos taburetes → mesita con revistas; estante con juegos de mesa → canasto con mantas y lámpara.
  - **Huéspedes:** silla de visitas → tabla de planchar con ropa; biombo → máquina de coser.
- **12 detalles nuevos** en `DETALLES`, sin choque: en la pared, en el techo o planos en el piso.
  - Tubo fluorescente → lámpara de tela sobre la mesa del comedor; franja antideslizante → felpudo debajo de las cartas.
  - En la pared: alcohol en gel y cartel → ganchos con una bufanda (recibidor); pasamanos → dos paisajes (pasillo); gabinetes altos → repisa con frascos y ollas (cocina); toallas y guantes → repasadores (cocina); barra de apoyo → toallero (baño); negatoscopio → repisa con libros (estudio); panel de cabecera con la toma de oxígeno → repisa con una radio (dormitorio); cartel «Sala de espera» → ganchos con un paraguas (rellano).
  - Dos alfombras (baño y dormitorio) que solo existen en la casa.
- **Para no estorbar a los puzles:**
  - Nada sobre el cable del cargador, las líneas del piso ni donde aparecen las bolsas de la cocina.
  - Nada tapa ventanas, espejos ni la tele.
  - Ningún cuadro en el piso 2 (puzle 4).
  - En el piso 1, ni relojes, ni calendarios, ni dibujos de sol, luna, hoja o gota (puzle 1).
  - El panel del dormitorio no es una pantalla, para no confundirlo con las del Compañero.
  - El pasillo alto y el cuarto vacío siguen vacíos a propósito.
- **Pruebas:** `prueba_muebles.gd` (31 comprobaciones) ahora también revisa los detalles: que no tengan choque, que tengan sus dos versiones (menos las alfombras) y que los de la pared no tapen una puerta, un interruptor ni una pista.

  Las 27 pruebas pasan (969 comprobaciones).
- **No se pudo probar** con una prueba automática cómo se ven los muebles nuevos: falta revisarlos en el juego.

### 47. Los muebles en 3D: el primer piso

- Los muebles dejan de ser cajas y cilindros: se hacen en Blender, con código, como el apartamento y el Compañero. `herramientas/blender_muebles.py` guarda `blender/muebles.blend` y exporta `modelos/muebles.glb`, con un objeto por versión, con el mismo nombre que en `muebles.gd` ("sofa", "fila_sillas", ...). Para volver a generarlo:

  ```
  blender -b --python herramientas/blender_muebles.py
  ```

- `muebles.gd` usa el modelo de una versión si está en `muebles.glb`; si no, la sigue armando con cajas. Así se pueden ir cambiando de a poco. El lugar, el choque, el cambio de hospital a casa y el polvo no cambian.
- **Primero, una muestra** (aprobada el 03/11/2026): el sofá y la fila de sillas de espera, y la mesa del comedor y la mesa plegable.
- **Después, todo el primer piso:** los 30 muebles, cada uno en su versión de hospital y de casa (55 modelos), y la cama del dormitorio en la casa. Tienen bordes redondeados, almohadones y colchones blandos, patas que se afinan, tubos de metal, ruedas, manijas, vidrio y texturas de tela, madera, mimbre y cartón pintadas con código. Las medidas son las mismas de antes, para que sigan cabiendo en su choque.
- Los muebles del segundo piso y los detalles (en las paredes, el techo y el piso) siguen con cajas: son la parte que sigue.
- **Pruebas:** `prueba_muebles.gd` (35 comprobaciones: cada mueble del primer piso usa su modelo, en el hospital y en la casa; también la cama del dormitorio; los del segundo piso siguen con cajas; y los modelos también llevan polvo).

  Las 27 pruebas pasan (974 comprobaciones).

### 48. Los muebles en 3D: el segundo piso y los detalles

- Con esto, **todos** los muebles están en 3D (`herramientas/blender_muebles.py`): los 16 muebles del segundo piso (ático, baño con bañera, rellano, TV y libros, huéspedes), cada uno en su versión de hospital y de casa, y los 12 detalles de las paredes, el techo y el piso (22 versiones). En total, `modelos/muebles.glb` tiene 101 modelos.
- Algunos están armados con otros: las sillas apiladas del ático son cuatro sillas de plástico, la mesa de dominó lleva dos taburetes, el canasto de mantas tiene al lado la lámpara de pie, y la cama de huéspedes es la del dormitorio con una maleta encima.
- Los cuadros del pasillo siguen sin soles, lunas, hojas ni gotas (las pistas del puzle 1). En la repisa de la cocina, las ollas cuelgan más arriba que antes, para no atravesar los frascos.
- Las cajas de `muebles.gd` quedan como respaldo: si una versión no estuviera en el modelo, se arma con cajas.
- **Pruebas:** `prueba_muebles.gd` (35 comprobaciones: los 46 muebles de los dos pisos y los 12 detalles usan su modelo, en el hospital y en la casa).

  Las 27 pruebas pasan (973 comprobaciones; en la entrada 47 decía 974 por un error al sumar).

### 49. Los objetos en 3D: lo que se mira y lo que se toma

- Los objetos también se hacen en Blender, en el mismo script de los muebles (`herramientas/blender_muebles.py`), pero van a otro archivo: `modelos/objetos.glb`. Cada uno tiene el mismo origen y las mismas medidas que tenía con cajas.
- `scripts/modelos.gd` (`Modelos`) da el modelo de un objeto por su nombre. Lee las mallas del `.glb` una sola vez. Si un objeto no está en el modelo, su script lo sigue armando con cajas.
- **Esta parte:**
  - lo que se mira con E en el Acto I: la cama de hospital, el escritorio con las hojas y los libros, las batas, la taza vieja con su mesita, la planta marchita y la foto (sigue sin caras);
  - la taza es hueca: el café queda adentro, un poco más abajo del borde (con una taza cerrada, la tapa tapaba el café y se veía corrido), y el asa es un arco liso;
  - la mesa de la cocina, donde se juntan los platos;
  - las llaves y el gancho, que se ven en el mundo, en la mano y en el inventario;
  - el celular del Acto II con su silla, y el celular del Acto III.
- Solo cambia lo que se ve: el choque, la zona para mirar con E y los textos quedan iguales. La pantalla encendida del celular sigue siendo una pieza aparte, con su luz, porque el código la cambia.
- **Pruebas:** `prueba_muebles.gd` (42 comprobaciones: cada uno de estos objetos usa su modelo, la foto sigue en la pared, y la pantalla del celular sigue aparte). Las pruebas de los puzles siguen pasando: la planta y la taza siguen sirviendo para los sentidos, y el celular se sigue pudiendo tomar.

  Las 27 pruebas pasan (980 comprobaciones).

### 50. Puzle 4: los pedazos ya no se pierden

Se reportó que faltaban pedazos del plano. El armado con el mouse funcionaba (se probó arrastrando de verdad); el problema era cómo aparecían:

- **Al continuar una partida, el puzle 4 empezaba de cero** (el cuadro en el pasillo, sin pedazos). Ahora el guardado también anota el avance a medias del puzle 4 (`puzle_4.gd`: `datos_guardado()` y `poner_avance()`; `cuadro_movil.gd`: lo mismo para el cuadro): dónde está el cuadro y en qué cuartos ya estuvo, cuántos pedazos hay y en qué pared quedó cada uno, cómo está armado el plano (lo puesto y lo girado), si la llave ya está en la planta o ya se sacó, por dónde va en cada línea y con qué camino se abrió la puerta. Se guarda al aparecer un pedazo, al moverlo en el plano y al pasar por un punto de una línea.
- **La pared quedaba blanca sin querer.** Bastaban 3 puntos de la línea azul, y los dos primeros quedan casi donde empieza la roja: al seguir la roja y después ir al fondo del pasillo, ya no aparecían más pedazos. Ahora hacen falta 5 puntos (bajar por el pasillo hasta el fondo y volver por el otro lado), y al seguir la roja lo que llevaba de la azul no cuenta. Seguir la azul de verdad sigue dejando la pared blanca, como dice la historia.
- `_guardar_pronto` de `guardado.gd` pasa a llamarse `guardar_pronto`, porque ahora lo usa también el puzle 4.
- La partida que ya estaba guardada no tenía el avance del puzle 4: al continuarla, ese puzle empieza de cero una última vez.
- **Pruebas:** `prueba_guardado.gd` (63 comprobaciones: al aparecer un pedazo y al moverlo se guarda; al continuar, los pedazos, la pared, el cuadro, el plano y la línea azul siguen como estaban) y `prueba_puzle_4.gd` (64: bajar al fondo del pasillo no alcanza, y lo que se siguió de la azul no cuenta al seguir la roja; en los dos casos el cuadro sigue dejando pedazos).

  Las 27 pruebas pasan (990 comprobaciones).

### 51. Mejora visual, parte 1: la luz

La idea: que LUCID se vea más profesional, frío y misterioso, pero tranquilo, como un sueño; nunca de terror. El plan tiene tres partes: la luz, después el color y la neblina, y después los materiales.

- **`scripts/graficos.gd`** (autoload `Graficos`): se pone solo cuando el mundo entra al juego. No cambia `escenas/principal.tscn`: le agrega lo nuevo al WorldEnvironment "ambiente" y a los focos.
- **La luz de madrugada:** una luz azul grisácea (`DirectionalLight3D`) que entra por las ventanas desde el sur-sureste, con sombras de bordes suaves. El vidrio de las ventanas ya no hace sombra (`superficie.gd`): antes tapaba esa luz.
- **El cielo** que se ve por las ventanas es un gris azulado frío.
- **Los focos** (`foco.gd`, `foco.tscn`): una luz cálida pero suave, con sombras suaves.
- **La oclusión ambiental (SSAO):** asienta los muebles en el piso y oscurece un poco las esquinas.
- **La calidad gráfica** (`Ajustes.calidad`, se guarda en `ajustes.cfg`), medida en esta computadora (Intel UHD 770, ventana de 1600 x 900):
  - **baja** (~52 cuadros por segundo): sin sombras ni oclusión; la madrugada es más débil, porque sin sombra atravesaría las paredes;
  - **media** (~33, la de siempre): la sombra de la madrugada, oclusión liviana y sombra solo en el foco más cercano;
  - **alta** (~15): además, la luz que rebota (SDFGI y SSIL) y sombra en los tres focos más cercanos.
- La luz que rebota y las sombras de todos los focos juntos pesaban mucho en esta tarjeta de video (bajaban a 13 cuadros por segundo). Por eso solo los focos más cercanos tienen sombra, y la luz que rebota quedó solo en calidad alta.
- Todavía falta elegir la calidad en el menú de pausa (al final de las tres partes).
- **Pruebas:** `prueba_graficos.gd`, nueva (11 comprobaciones: la madrugada entra por las ventanas, solo el foco más cercano tiene sombra, los focos son cálidos, las tres calidades, y la calidad se guarda).

  Las 28 pruebas pasan (1001 comprobaciones).

### 52. Mejora visual, parte 2: el color y la neblina

- **El color** (`graficos.gd`): tonemapping AgX, una corrección de color fría (las sombras van hacia el azul verdoso; los focos siguen viéndose cálidos) y un poco de glow suave en las luces.
- **El hospital blanco, pero frío:** la bruma de la lucidez sigue siendo blanca, ahora con un tono frío. Cuánta bruma hay, la saturación, el brillo y la penumbra los sigue manejando `lucidez_mundo.gd`, como antes.
- **Neblina volumétrica** ligera en todo el aire, más espesa justo adentro de cada ventana y en la escalera: la luz de la madrugada se ve entrar.
- **Polvo** que flota cerca de cada ventana (partículas chiquitas y lentas).
- **Grano de película** muy suave (`scripts/grano.gdshader`), encima del mundo y debajo del chat y de la pausa. Con "Reducir parpadeos" queda quieto. Sin viñeta ni aberración cromática.
- **La calidad:** en baja no hay neblina volumétrica ni polvo. Con todo, en esta computadora: baja ~49 cuadros por segundo, media ~31, alta ~15.
- **Revisado con capturas:** la lucidez (con poca, todo blanco y lavado; con mucha, aparecen los colores), la penumbra de un cuarto apagado (se sigue viendo el camino) y la superposición del Acto III se siguen distinguiendo.
- **Pruebas:** `prueba_graficos.gd` (18 comprobaciones: además, AgX y glow, el color frío, la neblina en las ventanas y en la escalera, el polvo, el grano y que no haya rojos fuertes en las luces).

  Las 28 pruebas pasan (1008 comprobaciones).

### 53. Mejora visual, parte 3: el relieve y los reflejos

- **Sin texturas bajadas:** todo el relieve se hace con código, como el resto de las texturas. No hizo falta bajar nada de Poly Haven ni de ambientCG.
- **Paredes, piso y techo** (`apartamento.gdshader`): cada superficie tiene un relieve de pocos milímetros que cambia cómo le pega la luz. En el hospital: las juntas del vinilo hundidas, el poro de la pintura, el zócalo y la franja que salen un poco y las placas del techo hundidas en su marco, con sus agujeritos. En el apartamento real: las rendijas y la veta de las tablas, las flores del papel tapiz apenas en relieve, el borde de la pintura que se descascara y el yeso ondulado. El vinilo brilla menos donde más se pisa. El detalle fino se apaga de lejos para que no titile.
- **Muebles** (`blender_comun.py`): la madera, la tela, el cartón y el mimbre tienen mapa de normales, hecho de la misma textura (lo oscuro queda un poco hundido). Se volvieron a exportar `muebles.glb` y `objetos.glb`; los mapas se importan comprimidos, como las demás texturas.
- **Reflejos, solo en calidad alta** (`graficos.gd`): una sonda de reflejos por piso y reflejos de pantalla (SSR). El vinilo, los espejos y el metal reflejan el cuarto, suave. Las sondas se vuelven a tomar cuando cambia bastante la capa real, para que el piso del apartamento no refleje el hospital. En media costaban ~3 cuadros por segundo, por eso quedaron en alta.
- **La calidad:** con todo, en esta computadora: baja ~43 cuadros por segundo, media ~26, alta ~11. El relieve cuesta ~2 y el resto de la diferencia con la parte 2 parece ser la computadora: la misma medición varía de una vez a otra.
- **Revisado con capturas** (antes y después, de lejos y de cerca): de lejos el cambio es suave; de cerca se notan las rendijas del piso y el relieve del papel tapiz.
- **Arreglo en calidad alta:** desde la parte 1 el hospital se veía casi todo blanco en alta, porque la luz que rebota (SDFGI) en paredes tan blancas se sumaba demasiado. Ahora rebota menos (energía 0.4, SSIL 0.4) y se ve parecido a media, con la luz más suave. Queda un detalle: los muebles de metal delgados tienen un borde blanco brillante en alta (viene de la luz que rebota, no de los reflejos).
- **Pruebas:** `prueba_graficos.gd` (25 comprobaciones: además, el relieve de paredes y muebles, las sondas, que se vuelvan a tomar con la capa real y que los reflejos sean solo de la calidad alta).

  Las 28 pruebas pasan (1015 comprobaciones).

### 54. Mejora visual, parte 4: la calidad en la pausa

- **En el menú de pausa** (`pausa.gd`), debajo del volumen: "Calidad gráfica", con Baja, Media y Alta. El cambio se ve al instante detrás del menú y se guarda para la próxima vez (`Ajustes.cambiar_calidad`).
- **Textos nuevos (aprobados el 05/11/2026):** "Calidad gráfica", "Baja", "Media", "Alta" y la explicación "Si el juego va lento, elige una más baja. Con alta se ven la luz que rebota y los reflejos."
- La explicación de "Reducir parpadeos" ahora usa la misma función que la de la calidad (`_explicacion`); se ve igual que antes.
- **Pruebas:** `prueba_pausa.gd` (27 comprobaciones: además, que el menú tenga las tres calidades con la elegida marcada, y que elegir Baja la cambie y la guarde).

  Las 28 pruebas pasan (1017 comprobaciones).

### 55. Los objetos en 3D, parte 2: lo que quedaba con cajas

- **Modelos nuevos en `objetos.glb`** (`blender_muebles.py`, con el mismo origen y las mismas medidas que sus cajas; si un modelo falta, el script sigue armándolo con cajas):
  - **La cocina:** los 23 platos (hondos; la loza de los viejos sigue más amarillenta y los restos y el moho siguen igual), las dos tazas sucias y la olla con tapa.
  - **La entrada:** las cartas, con la solapa, el sello y la dirección.
  - **Los puzles:** el teclado de los códigos y candados (puzles 1, 3 y 6) y las dos rejillas del ducto (con un tornillo que falta: es la suelta).
  - **El cuarto de TV:** el sofá con una cobija arrugada que cae por el borde y la almohada, el mueble de la tele, el marco de la tele, los libros apilados (con sus hojas) y el enchufe.
  - **El recuerdo:** la silla con el abrigo colgado, las bolsas de compras (con pan, verduras y una botella) y el perchero con el abrigo.
  - **Los detalles del hogar:** la manta doblada, la lámpara de pie, la alfombra con flecos y las cortinas con pliegues y su barra.
  - **El cuadro que cambia de lugar:** con marco, filete dorado y el paisaje pintado (cielo, mar, loma y el sol en rombo, como antes); el vidrio del Compañero sigue adelante.
- **Cómo aparecen:** los platos, las cartas y los detalles del hogar se desvanecen como los muebles (con su propia transparencia): cuando se ven del todo quedan sólidos y con sombra, sin verse "fantasmas". Las ayudas nuevas están en `modelos.gd` (`copia_con_tono`) y `torno()` en Blender, para las piezas redondas.
- **Arreglo:** los reflejos de la calidad alta (entrada 53) intentaban moverse cuando el mundo ya se había ido (al cerrar una partida en las pruebas). Ahora se fijan antes (`graficos.gd`).
- **Revisado con capturas** de cada objeto. Al revisarlas se arreglaron la cobija (antes eran discos planos), la almohada y el cuadro (la pintura estaba al revés).
- **Pruebas:** `prueba_muebles.gd` (50 comprobaciones: además, que cada objeto nuevo use su modelo) y `prueba_erosion.gd` (lee el color de la loza del modelo).

  Las 28 pruebas pasan (1025 comprobaciones).

### 56. Los escenarios en 3D: puertas, ventanas, escalera e interruptores

- **Marcos de puertas y ventanas** (`blender_apartamento.py`, grupo `Marcos`, sin choque): en cada hueco, un forro fino adentro y molduras blancas de los dos lados de la pared. Las ventanas tienen además un alféizar de cada lado. Los pasos abiertos (de piso a techo) no llevan marco. El forro es tan fino que no le quita lugar a la hoja de las puertas.
- **La puerta de entrada:** de madera, con tableros, manija, mirilla y una placa abajo, en el mismo grupo de siempre (`Puerta_entrada-col`): el recuerdo la sigue escondiendo entera. Antes usaba el material del techo.
- **La escalera:** una baranda de metal con pasamanos que sigue la espiral, barrotes cada ~12 cm y un poste más grueso cada tanto; también en el hueco del piso 2. La baranda que choca es la misma de antes, ahora invisible (`Baranda-colonly`): no se cae por el borde. La columna del centro sigue viéndose y chocando (`Columna-col`).
- **Las puertas que se abren** (`puerta.gd`): la hoja en 3D (se estira al ancho y alto de cada puerta), con placa de metal abajo y dos tableros apenas marcados; la manija de palanca, la placa para empujar y la cerradura de los dos lados, y tres bisagras (sin estirarse). Si los modelos faltan, siguen las cajas.
- **Los interruptores de la luz** (`interruptor.gd`): la placa con sus tornillos y la tecla, en 3D. La tecla se sigue moviendo igual.
- **Cuadros por segundo:** iguales que antes (medido en la sala, el pasillo y la escalera: baja ~40, media ~26).
- **Revisado con capturas** en el hospital y en la casa: el pasillo, una ventana con cortinas, la escalera desde abajo y desde arriba y la puerta de entrada.
- **Pruebas:** `prueba_muebles.gd` (57 comprobaciones: además, los marcos, la baranda que se ve y la que choca, la columna, la puerta de entrada, las puertas con su modelo ajustado al ancho y los interruptores).

  Las 28 pruebas pasan (1032 comprobaciones).

### 57. Los enchufes de las paredes

- **15 enchufes** en las paredes de los dos pisos (`muebles.gd`, `ENCHUFES`), a 30 cm del piso, con el mismo modelo en 3D del enchufe del cuarto de TV. Solo se ven: no se usan ni cambian ningún puzle.
- **Dónde:** sala (2), comedor, cocina (2), lavado (el de la lavadora), armario, estudio (2), dormitorio (2), ático, rellano y huéspedes (2). Los lugares salieron de una búsqueda automática de tramos de pared libres (con pared detrás y sin muebles, objetos, puertas, ventanas, marcos ni baranda delante).
- **Dónde no:** en los pasillos (el puzle 1 y las líneas del puzle 4), en el cuarto vacío y en el de TV (para no confundirlos con el enchufe del cargador) ni en los baños.
- **Revisado con capturas** en el hospital (blancos, como en un hospital) y en la casa.
- **Pruebas:** `prueba_muebles.gd` (60 comprobaciones: además, que estén todos, que tengan la pared detrás y que ninguno quede tapado ni metido en un mueble).

  Las 28 pruebas pasan (1035 comprobaciones).

### 58. La foto de la sala

- **La imagen** (la eligió el equipo): cuatro amigos en un banco del parque, en otoño, riéndose. Es una foto vieja, con los bordes gastados. Es el día que se conocieron: atrás de la foto dice "12 de marzo" (puzle 6), y las cartas de A. hablan del "parque donde nos sentábamos".
- **Dos versiones** (1264 x 848, casi la misma forma que el hueco del marco):
  - `texturas/foto_sala_borrosa.jpg`, con las caras borrosas, para el hospital: se ven personas, pero no se distinguen las caras, como dice el texto del Acto I.
  - `texturas/foto_sala.jpg`, con las caras, para la casa.
- **En el juego** (`muebles.gd`): la foto cambia con la capa real, como los muebles. En los Actos I y II tiene las caras borrosas; en el Acto III, cuando domina la casa, se ven.
- **Pruebas:** `prueba_muebles.gd` (61 comprobaciones: además, que la foto esté borrosa en el hospital y nítida en la casa).
- **Revisada con capturas en el juego**, en el hospital y en la casa. Las figuras viejas del modelo del marco asomaban por delante: la imagen va un poco más adelante y una franja del color del paspartú tapa lo que asomaba abajo.

### 59. La cifra de muertes en la historia y la ayuda de la taza

- **La historia** (`LUCID_Historia_Soledad_v2.docx`, en el epílogo): la frase de las muertes ahora es la misma del juego, «La soledad se asocia con más de 871 000 muertes al año: cerca de 100 cada hora.», con la línea «Fuente: Comisión sobre Conexión Social de la OMS, 2025.» debajo. Antes decía «La soledad y el aislamiento social se asocian con unas 871 000 muertes al año».
- **El plan de trabajo** (`LUCID_Plan_de_Trabajo_Soledad_v2.docx`, «Pendientes por verificar»): las cifras de la OMS quedan como verificadas el 03/11/2026.
- Respaldos de los dos documentos en `respaldos/` (`..._antes_cifra_muertes_20261106_1128.docx`). Solo se cambió el texto de `word/document.xml`; los nombres internos siguen con «/».
- **La ayuda del Compañero** en el paso 1 del celular (`companero_dialogos.gd`) ahora nombra también la taza, el cuarto sentido (entrada 43): «Hay cosas en la sala que traen de vuelta: algo para mirar, algo para tocar, algo para escuchar y algo para oler.» y «La ventana, la tierra de la planta, la lluvia contra el vidrio y el café de la taza vieja.» (aprobados el 06/11/2026).
- **Pruebas:** `prueba_puzle_6.gd` (además, que la ayuda hable de oler y de la taza).

  Las 28 pruebas pasan (1037 comprobaciones).

### 60. Las puertas abiertas ya no rozan el marco

- **El problema:** la hoja (5 cm de grueso) giraba sobre una línea por el medio de su grosor. Abierta del todo, la mitad (unos 2,5 cm) se metía en la pared y en el marco del lado de las bisagras. Pasaba desde antes de los marcos; con ellos se notaba más.
- **El arreglo** (`puerta.gd`): el eje de giro va ahora en la esquina de la hoja del lado hacia donde abre, como las bisagras de verdad (constante `MEDIO_GROSOR`). Cerrada, la hoja queda exactamente en el mismo lugar que antes, así que los puzles con puertas (el gancho por debajo, las llaves) no cambian. Abierta, queda dentro del hueco.
- **Pruebas:** `prueba_muebles.gd` (además, que cerradas las hojas quedan en el centro del hueco y que abiertas ninguna se mete en la pared ni en el marco). Con el código viejo esta prueba falla en las 13 puertas.
- **Lo que no se probó:** abrir y cerrar las puertas caminando en el juego con el ratón; solo se revisaron capturas de una puerta abierta. Como la puerta abre 95°, la punta de la hoja (lejos de la pared) pasa un poco más allá del hueco; eso es normal y no toca nada.

  Las 28 pruebas pasan (1039 comprobaciones).

### 61. Sin prueba piloto: la revisión del juego completo (tarea 5.2)

- **El plan cambió** (10/11/2026): no hay quien juegue la prueba piloto, así que la 5.1 no se hace. La 5.2 pasa a ser una revisión del juego completo hecha con capturas automáticas. El plan de trabajo (`LUCID_Plan_de_Trabajo_Soledad_v2.docx`) ya lo dice; hay un respaldo en `respaldos/` (`..._antes_sin_piloto_20261110_0757.docx`).
- **La revisión:** el menú de inicio y los tres actos, mirando desde las 13 puertas hacia los dos lados (82 capturas), y los errores que imprime Godot.
- **Lo que se encontró y se arregló:** en los actos II y III, las manchas de papel tapiz y de humedad salían cortadas en rectángulos. La causa era la fórmula de azar de los shaders (`sin(...) * 43758`): en la Intel UHD 770 da números un poco distintos a cada lado del borde de una celda del ruido. `apartamento.gdshader` y `polvo.gdshader` usan ahora otra fórmula sin `sin` (de Dave Hoskins). Las manchas tienen otra forma, pero el mismo estilo.
- **Lo que no hace falta arreglar:** los avisos «Parameter "material" is null» salen solo en las pruebas sin ventana (el renderizador de mentira); con ventana no aparecen.
- **Pruebas:** `prueba_graficos.gd` (además, que el ruido de las paredes, el piso y el polvo no use la fórmula con `sin`).
- **Lo que no se pudo revisar sin una persona:** si los puzles se entienden, si alguien se pierde y cómo se siente jugarlo.

  Las 28 pruebas pasan (1040 comprobaciones).

### 62. El ejecutable para Windows (tarea 5.3)

- **Las plantillas de exportación** de Godot 4.7.2 se descargaron del GitHub oficial de Godot (la huella SHA-512 coincide con la publicada) y se instalaron solo las de Windows en `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
- **`export_presets.cfg`** (ahora sí va en el repositorio: no tiene claves): Windows de 64 bits, todo dentro del `.exe`, sin `herramientas/`, `docs/` ni `blender/`. Sale a `exportaciones/LUCID.exe` (126 MB), que no se sube.
- **La telemetría** queda apagada en el ejecutable sin cambiar nada: solo se enciende con `--telemetria`.
- **Revisado:** el `.exe` abre y se cierra solo, sin errores, en la Intel UHD 770. Con el paquete exportado se probó el menú de inicio, el aviso de «Antes de empezar» y la entrada al Acto I (captura del cuarto del hospital). La prueba guardó en un archivo aparte, así que la partida guardada que ya había no se tocó.
- **Lo que no se probó:** jugar el ejecutable entero con el ratón y el teclado, y abrirlo en otra computadora.
- **El README** cuenta cómo armar el ejecutable de nuevo, y el «Estado» ya dice que el juego está completo.

### 63. Los textos sin género, revisados y con prueba

- **La revisión** (pendiente del plan de trabajo: «revisar que todo el texto dentro del juego siga siendo neutro»): se leyeron los textos de `scripts/` y `escenas/`. Ninguno le da género al personaje ni al Compañero; las palabras con -o o -a se refieren a cosas («está cerrada», «llamadas perdidas», «la llave pequeña»). No se cambió ningún texto.
- **La prueba nueva** `prueba_textos.gd` lee los 3566 textos entre comillas y avisa si alguno tiene «él», «ella», «sola», o una frase que describe a alguien con -o o -a («estás cansado», «te sientes sola»). Sabe que «estoy cerca», «estás siguiendo» y «una sola palabra» no tienen género; si otro texto da un falso aviso, la palabra se agrega a `PALABRAS_SIN_GENERO`. Primero comprueba con ejemplos que sí reconoce el género.
- **Lo que no revisa:** la historia en Word ni los textos que se arman pegando pedazos.

  Las 29 pruebas pasan (1051 comprobaciones).

### 64. Un inventario más versátil y lindo, y los pedazos del plano se toman a mano

- **Puzle 4 (`puzle_4.gd`):** antes, cada pedazo del plano contaba como encontrado apenas aparecía en la pared, y con E se abría el plano. Ahora la pared dice «[E] Tomar el pedazo»: al tomarlo sale de la pared, queda en el inventario y aparece «Un pedazo del plano (2/4).». El plano se abre desde el inventario y solo tiene los pedazos tomados. Cada pedazo tomado es un objeto (`pedazo_plano_1` … `_4`), así que se guarda con la partida. Al resolver el puzle, los pedazos salen del inventario. En las partidas guardadas de antes, un pedazo que ya estaba puesto en el plano cuenta como tomado.
- **Objetos (`objetos.gd`):** cada objeto tiene ahora su frase (`DESCRIPCIONES`). Los que van juntos se declaran en `GRUPOS` con cuántos son en total, y los que abren algo en vez de tomarse en la mano, en `ABREN`. Un objeto nuevo se agrega con una línea en cada lista.
- **El inventario (`inventario.gd`):**
  - Los pedazos del plano van en **una sola casilla** con un contador que cambia con los que tiene el jugador (1/4, 2/4…). La casilla muestra un pedazo de verdad.
  - Un clic (o Enter) usa la casilla: las llaves y el gancho se toman en la mano; los pedazos abren el plano («Armar el plano»).
  - Abajo, el nombre y la frase del objeto elegido, y su botón. Con las flechas se elige una casilla; al abrir, ya hay una elegida.
  - Panel oscuro con esquinas redondeadas, como el menú de inicio. Las casillas se iluminan al pasar el mouse, y la que está en la mano tiene un borde dorado y dice «En la mano».
- **Textos nuevos** (aprobados el 10/11/2026): «[E] Tomar el pedazo», «Un pedazo del plano (%d/%d).», «Pedazos del plano», «Armar el plano», «Tomar en la mano», «Guardar en el inventario», la frase de cada objeto, y dos ayudas del Compañero que ahora dicen que los pedazos quedan en el inventario (Tab).
- Al abrir el plano se borra el aviso del pedazo, para que no se vea detrás.
- **Pruebas:** `prueba_puzle_4.gd` (tomar los pedazos, el contador, armar desde el inventario, las partidas de antes), `prueba_inventario.gd` (la casilla con contador, lo elegido abajo, Enter), `prueba_guardado.gd` y `prueba_chat.gd` (la ayuda cuenta los pedazos tomados, no los de la pared).
- **Lo que no se probó:** jugarlo con el ratón y el teclado de verdad; solo se revisaron capturas del inventario, del aviso y del plano.

  Las 29 pruebas pasan (1079 comprobaciones).

### 65. El cuadro se va apenas se lo encuentra en un cuarto

- **Antes:** el cuadro se iba recién cuando la persona salía del cuarto, así que el pedazo aparecía cuando ya se había ido y había que volver a entrar para tomarlo.
- **Ahora** (`cuadro_movil.gd`): en un cuarto, al entrar, el cuadro se ve un segundo (`SEGUNDOS_A_LA_VISTA`), se desvanece (0,7 s) y se esconde en otro cuarto. El pedazo queda ahí mismo, para tomarlo sin salir. Si la persona sale antes, se va igual. **En el pasillo no cambia:** ahí empieza, con el Compañero en el vidrio y las voces, y se va al salir del pasillo. La línea roja lo mueve como antes.
- **Textos** (aprobados el 10/11/2026): la ayuda del Compañero dice «Cuando encuentras el cuadro en un cuarto, se va. Donde estuvo, la pintura se cae y queda un pedazo de dibujo.».
- **La historia** (`LUCID_Historia_Soledad_v2.docx`): «Cuando el jugador lo encuentra en un cuarto, el cuadro se esconde en otro» y «El jugador toma cada pedazo y lo guarda en el inventario; desde ahí abre el plano y arma los pedazos que juntó» (esta última ya no era cierta desde la entrada 64). Respaldo en `respaldos/` (`..._antes_cuadro_al_entrar_20261110_1007.docx`).
- **Pruebas:** `prueba_puzle_4.gd` (al entrar todavía se ve, después se desvanece, el pedazo queda sin salir del cuarto, y si sale antes se va igual).
- **Visto en capturas:** mientras el paisaje se desvanece, el Compañero del vidrio se sigue viendo hasta el final y se va con el cuadro.

  Las 29 pruebas pasan (1085 comprobaciones).

### 66. La introducción: despertar en la cama, mareado

- **Qué pasa** (`introduccion.gd`, unos 14 segundos, solo al elegir «Empezar»; al continuar una partida, no): pantalla negra; el personaje abre los ojos acostado en la cama del hospital, mirando el techo, con dos parpadeos lentos y todo borroso. Se sienta y mira el cuarto con un vaivén suave de mareo y la vista un poco doble. Se levanta y queda de pie junto a la cama, donde siempre empezó el juego, mientras el mareo y lo borroso se apagan. Después el jugador toma el control.
- **Lo que piensa al despertar** se lee en pantalla, en primera persona y sin género (no son «las voces», que solo se oyen): «¿Dónde estoy?», «Me da vueltas la cabeza.» y «¿Cuánto tiempo dormí?» (aprobado el 10/11/2026: texto en pantalla).
- El primer susurro («Todavía no es momento de salir.») ahora suena 3 segundos después de la introducción (`pensamientos.gd`: `retrasar_primera_frase`).
- Mientras dura, el personaje no se mueve ni abre el inventario; Esc sí abre la pausa. Con «Reducir parpadeos» no hay vaivén ni vista doble: solo se aclara la imagen.
- `guardado.gd` la empieza al armar el mundo de una partida nueva. La escena `principal.tscn` no cambió.
- **Pruebas:** `prueba_introduccion.gd` (nueva, 22 comprobaciones): solo en partida nueva, ojos cerrados al empezar, acostado mirando el techo, las tres frases, borroso, vista doble y mareo, de pie al final con la cámara derecha, el susurro después, y sin vaivén con «Reducir parpadeos».
- **Lo que no se probó:** cómo se siente jugarlo (si el mareo es demasiado o muy poco); solo se revisaron capturas.

  Las 30 pruebas pasan (1107 comprobaciones).

### 67. La mano de la pulsera, de verdad

- **Antes:** al mirar la pulsera (Q) se veía una cápsula de piel sin mano, un cilindro de manga y un anillo blanco.
- **Ahora** (`blender_mano.py`, nuevo; lo usa `blender_muebles.py` y sale en `objetos.glb` como `mano_pulsera`): una mano derecha y el antebrazo de una sola pieza suave, hecha con metabolas (como arcilla), alisada y reducida a unas 6000 caras. La mano está abierta y relajada, con cuatro dedos (cada uno es un tubo que se afina y se dobla de a poco) y el pulgar. Es neutra, como el personaje: tamaño medio, sin uñas pintadas, anillos ni vello, y el mismo tono de piel que ya tenía el juego. La manga de la bata es un tubo que se angosta, con dos pliegues suaves, y la pulsera es una banda plana con su placa y su cierre.
- **En el juego** (`jugador.gd`): la muñeca usa el modelo con el dorso hacia la cámara (`GIRO_MANO` = 0, la pose elegida el 10/11/2026). El texto «PACIENTE / Nac.: 20/06» va sobre la placa, en el dorso de la muñeca (`PLACA_PULSERA`): se dibuja más grande y achicado para que las letras sean nítidas, y siempre encima de la pulsera, para que el borde de la banda no tape ninguna letra. Si el modelo no está, quedan las formas de antes. La animación de Q no cambia.
- **Pruebas:** `prueba_puzles.gd` (además, que la muñeca es el modelo con la manga y la pulsera, y que el texto queda sobre la muñeca, del lado que mira a la cámara).
- **Lo que no se probó:** cómo se ve moviéndose en el juego, con otras luces y otros cuartos; solo se revisaron capturas en el cuarto del hospital.

  Las 30 pruebas pasan (1110 comprobaciones).

### 68. Los sonidos de la introducción

- **Los sonidos** (`sonidos/introduccion/`, traídos por el equipo; ver Créditos): `cama_rechina.mp3` (2,2 s), `bostezo_1.mp3` (1,1 s) y `bostezo_2.mp3` (0,9 s).
- **Cuándo suenan** (`introduccion.gd`, `SONIDOS`): a los 3 s, al abrir los ojos, un bostezo; a los 5,2 s, al sentarse, la cama rechina; a los 9,3 s, al levantarse, la cama rechina otra vez, más baja y cortada a 1 s; a los 11,5 s, ya de pie, el otro bostezo. La cama suena en 3D, desde la cama; los bostezos, desde la cabeza.
- **Sin género:** los dos bostezos venían con voz de hombre, y el personaje no tiene género. Suenan más bajos (−12 y −15 dB), un poco más agudos (×1,12 y ×1,15) y apagados (un filtro que corta los agudos sobre 2600 Hz, en un bus que la introducción crea y quita al terminar). Lo eligió el equipo el 10/11/2026 («más suaves y neutros»).
- Si se pausa, los sonidos se pausan también.
- **Pruebas:** `prueba_introduccion.gd` (además, cada sonido en su momento, los bostezos más bajos, más agudos y con el filtro, y la cama dos veces). También se escuchó la introducción entera con ventana: los cuatro sonidos suenan en su segundo, sin errores.
- **Lo que no se probó:** cómo se oye de verdad (si los bostezos ya suenan neutros); eso hay que escucharlo.

  Las 30 pruebas pasan (1117 comprobaciones).

### 69. El final, sin el tintineo de la llave

- **Antes:** en la pantalla negra del final, después de los pasos, sonaba la llave en la cerradura (hecha con código: roces metálicos y un clic), que se oía como un tintineo.
- **Ahora** (`final.gd`): en negro suenan solo las dos grabaciones, los pasos (1,5 s) y la puerta (9 s), en los mismos segundos de antes; entre los dos queda un silencio. Se quitaron `sonido_de_llave()` y `LLAVE_EN`. El timbre y la línea de la llamada (antes del negro) siguen como estaban.
- **La historia** no cambia: el amigo sigue abriendo con la copia de la llave; solo que ya no se oye.
- **Pruebas:** `prueba_final.gd` (pasos y puerta, en ese orden, y ya no está la llave hecha con código).

  Las 30 pruebas pasan (1118 comprobaciones).

### 70. Los pensamientos con susurros grabados

- **Antes:** cada pensamiento sonaba con un susurro provisional hecho con código (ruido que subía y bajaba como sílabas).
- **Los audios** (traídos por el equipo; ver Créditos): «ghostly whispers» (18,8 s) y «whisper voices» (28,2 s). `herramientas/convertir_susurros.py` (con la biblioteca de audio de Blender) los pasó a WAV mono de 22 050 Hz: `sonidos/pensamientos/susurros_1.wav` y `susurros_2.wav`, importados sin comprimir para poder cortarlos.
- **Ahora** (`pensamientos.gd`, `pedazo_de_susurros`): cada frase suena con un pedazo de esas grabaciones, del mismo largo que antes (según lo larga que es la frase, de 0,8 a 4 s), siempre el mismo para la misma frase. Se busca una parte donde de verdad haya voz, y el pedazo entra y sale suave. La primera grabación sonaba unas 8 veces más baja que la segunda: se emparejan (`FUERZA_PAREJA`). Todo lo demás sigue igual: a un lado u otro de la cabeza, por el canal «Pensamientos» que el jugador no puede bajar, con el volumen de cada acto, y varias a la vez en el Acto III. Si una frase tiene su propia grabación (`<id>.ogg`), se usa esa; si faltan los susurros grabados, vuelve el de código.
- **Pruebas:** `prueba_pensamientos.gd` (además, que están las dos grabaciones, que cada frase usa un pedazo de ellas y no el de código, que ninguno es un silencio, que cada una de las 42 frases tiene el suyo y que empiezan y terminan suave). También se escucharon con ventana tres frases y el coro del Acto III: suenan y terminan sin errores.
- **Lo que no se probó:** cómo se oyen de verdad. Uno se llama «ghostly whispers» y el juego no debe dar miedo: hay que escucharlo; si suena muy de terror, se puede quitar de `SUSURROS_GRABADOS` y quedarse con el otro.

  Las 30 pruebas pasan (1123 comprobaciones).

### 71. Un Compañero que escribe en el momento justo

Sin inteligencia artificial (sin pagar ni conexión): con reglas. Antes, muchos mensajes llegaban tarde o en momentos innecesarios.

- **Cuándo la persona está libre** (`chat.gd`, `persona_libre`): sin el chat, el plano, el teclado, las cartas ni el inventario abiertos (todos bloquean al personaje), sin pausa, fuera del recuerdo y de la niebla de las voces. Y «del todo» libre, además, sin un pensamiento sonando ni otro aviso en pantalla.
- **Los mensajes cortados** (`mensajes_cortados.gd`): antes llegaban por reloj (a los 40 s y cada 90 s), aunque la persona estuviera armando el plano o con el chat abierto, y si el Acto II terminaba rápido llegaban todos juntos en el Acto III. Ahora llegan más seguido (a los 30 s y cada 60 s) y **solo cuando la persona está libre**; si tarda más de 20 s en estar libre del todo, alcanza con que no esté ocupada. Cada vez que avanza (resuelve un puzle o toma algo), el siguiente se adelanta (6 s). Los que faltaran al empezar el Acto III llegan de a uno, cada 8 s.
- **Lo que ya pasó no se dice** (`companero_respuestas.gd`): el recuerdo de un puzle solo sale si es el último resuelto y fue hace menos de 3 minutos; la charla de la niebla, si fue hace menos de 2; el saludo del acto, en los primeros 5 minutos del acto. Si ya pasó, queda como dicho y el chat va al menú. El tiempo no corre en la pausa.
- **Ayuda cuando lleva rato trabada** (nuevo): si la persona lleva 4 minutos sin avanzar (nada resuelto, tomado ni descubierto, ni pidió ayuda), y está libre, aparece el aviso «El Compañero quiere ayudarte. [E] Hablar» (aprobado el 10/11/2026). Solo avisa: no abre el chat ni da la pista. Después espera otros 4 minutos sin avanzar para repetirlo. Se anota en la telemetría (`ayuda_ofrecida`).
- **Pruebas:** `prueba_mensajes_cortados.gd` (esperan si está ocupada, si suena un pensamiento o con el chat abierto; se adelantan al avanzar; en el Acto III, de a uno) y `prueba_chat.gd` (lo vencido no sale, solo el último recuerdo, y el aviso de ayuda a los 4 minutos, que espera si está ocupada y no se repite).
- **Lo que no se probó:** jugarlo de punta a punta para ver si los tiempos se sienten bien; se pueden ajustar en las constantes (`SEGUNDOS_*`, `VENCE_*`, `SEGUNDOS_TRABADA`).

  Las 30 pruebas pasan (1140 comprobaciones).

### 72. La pantalla de los controles

- **Qué es** (`controles.gd`, nueva): una pantalla «Controles» con qué tecla hace qué, en tres grupos: *Moverse y mirar* (Mouse, W A S D, Esc), *Usar las cosas* (E, Q mantenida, Tab, 1, 2, 3 en el chat) y *En algunos momentos* (arrastrar con el mouse y Flechas y R en el plano, y la barra espaciadora mantenida «Cuando el juego lo pida», para no adelantar el final). Cada tecla en un recuadro claro, con el mismo estilo que el inventario. Se cierra con «Volver» o con Esc.
- **Las teclas salen de la configuración del juego** (`project.godot`, `Controles.tecla_de`): si alguna cambia, la pantalla cambia sola. Las que no son una acción (el mouse, el chat, el plano) van escritas.
- **Dónde se abre:** con «Controles» en el menú de inicio (entre «Empezar» y «Salir») y en la pausa (debajo de «Continuar»). Desde la pausa se abre encima, con el juego todavía detenido, y Esc cierra solo los controles.
- Los textos se aprobaron el 11/11/2026, sin la fila «Números o letras» (escribir un código).
- **Pruebas:** `prueba_controles.gd` (nueva, 17 comprobaciones): las teclas como en la configuración, los tres grupos, abrir desde los dos menús, Esc y «Volver».

  Las 31 pruebas pasan (1157 comprobaciones).

### 73. «Ver el chat» desde la contraseña del celular

- **El problema:** frente al celular (paso 3 del puzle 6) la persona va por un carril que solo deja avanzar y el Compañero ya no aparece en ningún vidrio, así que no había forma de volver a leer los mensajes cortados con las letras de la contraseña.
- **El arreglo:** la pantalla de la contraseña tiene un botón «Ver el chat» (`teclado.gd`, con `con_chat`; solo la del celular, `puzle_6.gd`). Abre el chat **solo para leer** (`chat.gd`, `abrir_para_leer()`): encima de todo, sin opciones y sin que el Compañero escriba nada nuevo, como dice la historia. Con «Volver» o con Esc se vuelve a la contraseña, con las letras que ya se habían escrito.
- Textos nuevos, aprobados el 11/11/2026: «Ver el chat», «Volver» y «Esc: volver».
- **Pruebas:** `prueba_puzle_6.gd` (+6 comprobaciones): el botón, el chat encima y solo para leer, los mensajes cortados a la vista, y volver con Esc y con «Volver».

  Las 31 pruebas pasan (1163 comprobaciones).

### 74. Las palabras subrayadas de las cartas, más notorias

- **El problema:** en las ocho cartas (`cartas.gd`) el subrayado era una línea fina, del color del texto y a medio color (Godot dibuja el subrayado con `underline_alpha` a la mitad). En palabras cortas («el», «es», «La») casi no se notaba.
- **El arreglo:** la palabra queda igual que el resto de la frase y la raya de abajo va negra y gruesa (2,5 píxeles). Godot no deja engrosar su subrayado sin poner la palabra en negrita, así que la raya se dibuja aparte (`_subrayar` y `raya_de`): busca en qué renglón quedó la palabra y dónde empieza, también si cae en el segundo renglón. Antes se probó la palabra en negrita, en rojo y en negro; se eligió solo la raya.
- No cambia ningún texto.
- **Pruebas:** `prueba_puzle_6.gd` (+1 comprobación): en las ocho frases la palabra va sin formato y la raya es gruesa, justo de su ancho y dentro de la frase.

  Las 31 pruebas pasan (1164 comprobaciones).

### 75. El Compañero habla con IA (Claude), a través de un servidor nuestro en Cloudflare

- **Qué cambia:** con internet, la persona le escribe libremente al Compañero (hasta 300 letras, Enter para enviar) y el Compañero responde con **Claude Haiku 5.5**, el modelo más económico. Las respuestas llegan en streaming: el «escribiendo…» dura lo que tarda de verdad y cada mensaje aparece apenas está completo.
- **El servidor** (`servidor/`, un Worker de Cloudflare en JavaScript, con la librería oficial de Claude): el juego **nunca** habla directo con Claude ni conoce la clave; le escribe al Worker por HTTPS (`companero_ia.gd`). La clave es un secreto guardado en Cloudflare: no está en el código ni en GitHub, y la carpeta no va dentro del `.exe`. Cloudflare se conecta al repositorio: en cada push corre las pruebas y, si pasan, publica. El Worker arma el pedido con las instrucciones del Compañero (`servidor/companero.md`, BORRADOR, en caché), la conversación y, **aparte**, el estado del juego como mensaje de sistema, para que lo que escribe la persona no lo pueda cambiar. Cómo publicarlo: `servidor/LEEME.md`.
- **Límites**, porque está en internet: 300 letras por mensaje, 10 mensajes por minuto por conexión, 150 por partida y 2000 al día para todo el juego (como mucho unos 0,80 dólares al día). Los lleva un contador de Cloudflare (un Durable Object, en el plan gratis). Más el límite de gasto de la cuenta de Claude.
- **Lo que sabe el Compañero en cada mensaje** (`companero_respuestas.gd`, `estado_para_ia()`): el acto, el cuarto, la lucidez, el puzle, lo resuelto y por qué camino, cuánto lleva sin avanzar, si hay niebla, lo último que pasó (golpes, celular, recuerdo…), las pistas del puzle y en qué nivel va, y lo que recuerda (las marcas).
- **Las pistas:** solo si la persona pide ayuda (lo decide una revisión corta y aparte). Va la del nivel que sigue, sin adelantar. Las frases de la historia («Mira lo que ya está frente a ti.», «Lee lo que no llegó.»…) van **tal cual**, sin pasar por Claude. Un filtro no deja salir soluciones (CERCA, 1203, 23…) ni las letras de los mensajes cortados.
- **Lo que tiene que decir «sí o sí»:** «¿Puedes verme?» y los recuerdos de los puzles van tal cual; lo de la niebla, el recuerdo del comedor y el saludo de los Actos II y III los dice la IA con sus palabras, con la idea de los diálogos escritos.
- **Si la persona real no está bien:** el Compañero responde con calma y aparece en el chat una tarjeta con el 9-1-1 y la Línea Aquí Estoy (`recursos_ayuda.gd`). Texto nuevo, BORRADOR: «Si estás pasando por un momento difícil, no tienes que pasarlo sin compañía:».
- **La fila de mensajes** (`chat.gd`): los mensajes que llegan solos (los cortados del Acto II, y los de los golpes, el celular y el momento 2) ya no interrumpen una conversación. Esperan a que se cierre el chat o a que pasen 20 segundos sin escribir, y llegan en orden, con 3 segundos entre uno y otro. Mismos textos y mismo momento de la historia.
- **Si algo falla:** sin internet, sin servidor o con un límite alcanzado, el Compañero sigue con los diálogos escritos de siempre, con opciones, sin mensajes de error. Si tarda más de 10 segundos: «Dame un momento...» y lo intenta una vez más.
- **Privacidad:** lo que escribe la persona no va a la telemetría (solo cuántas letras) y el servidor no lo guarda: la conversación la manda el juego en cada mensaje. El contador solo guarda números (con un número de partida al azar) y la conexión se cuenta con un resumen que no se puede volver atrás, un minuto y en memoria. Los registros no tienen texto.
- **Costo:** unos 0,04 centavos de dólar por mensaje; una partida completa, entre 3 y 7 centavos.
- **La historia** (`LUCID_Historia_Soledad_v2.docx`): «el jugador responde eligiendo entre dos o tres respuestas» ahora dice «el jugador le responde escribiendo libremente, como en cualquier chat». Respaldo en `respaldos/` (`..._antes_companero_ia_20261116_0851.docx`).
- **Diez ejemplos** de cómo tiene que hablar, para revisar: `docs/companero_ia_ejemplos.md` (BORRADOR). Con el servidor publicado, `herramientas/ejemplos_companero_ia.gd` saca los de verdad.
- **Pruebas:** `prueba_companero_ia.gd` (nueva, 44 comprobaciones, con un servidor de mentira): el estado llega completo y aparte, las pistas, la tarjeta de ayuda, nada escrito en la telemetría, la fila, «Dame un momento...», volver a los diálogos sin servidor o con un límite, la dirección por HTTPS y que la clave no está en ningún archivo del juego. `prueba_mensajes_cortados.gd`: con el chat abierto, el mensaje espera en la fila. `servidor/prueba/companero.test.js` (20 pruebas, con un Claude de mentira: no gastan); las corre Cloudflare antes de publicar. En esta compu no hay Node.js: se corrieron en el navegador (19 de 20 pasan; la que revisa las carpetas no se puede correr ahí), y el Worker se probó igual ahí con piezas de mentira (`/salud`, `/hablar` y los tres límites).
- **No se probó con Claude de verdad ni en Cloudflare:** falta publicar el servidor (ver `servidor/LEEME.md`) y poner su dirección en `companero_ia.gd` (`SERVIDOR`). Hasta entonces, el juego usa los diálogos escritos.

  Las 32 pruebas pasan (1208 comprobaciones).

### 76. El servidor del Compañero, publicado en Cloudflare

- **Publicado:** el Worker está en `https://lucid-game.kianymorales13.workers.dev`, conectado al repositorio. En cada push, Cloudflare corre las pruebas del servidor y, si pasan, lo publica (ya pasaron allá). La clave de Claude está guardada solo en Cloudflare, como secreto. `/salud` responde `{"ok":true}`.
- **El juego ya lo usa:** la dirección quedó en `companero_ia.gd` (`SERVIDOR`). Sin internet, el Compañero sigue con los diálogos escritos, igual que antes.
- **Las pruebas no gastan:** en las pruebas automáticas el juego empieza sin servidor. Solo `prueba_companero_ia.gd` pone uno de mentira, en esta misma compu.
- **El nombre:** Cloudflare llamó al proyecto `lucid-game`, así que `servidor/wrangler.jsonc` ahora usa ese nombre (antes `lucid-companero`, y Cloudflare avisaba que no coincidían). `servidor/LEEME.md` quedó con los nombres de hoy de Cloudflare: la clave va en «Runtime variables and secrets» (no en la de «Build»).
- **Los 10 ejemplos, ahora de verdad** (`herramientas/ejemplos_companero_ia.gd`, menos de un centavo): las pistas exactas, la contraseña que no se da, la pregunta en serio por una persona real y la tarjeta de ayuda salieron bien. Hubo tres cosas para corregir: adelantó lo que venía («ahora queda la habitación cerrada»), dio una pista que nadie pidió (después de una broma) y usó «juntos», que tiene género.
- **Las instrucciones** (`servidor/companero.md`, BORRADOR) tienen ahora tres reglas nuevas: sin plurales con género («juntos», «todos», «nosotros»); sin pistas ni sugerencias si la persona no pide ayuda, tampoco al final de otra respuesta; y no nombrar lo que viene, ni agregar detalles a una pista.
- **No se probó:** escribirle al Compañero jugando, con el juego abierto (solo con el script de ejemplos), ni las reglas nuevas con Claude de verdad: le llegan al servidor con el push.
- **`LUCID.exe`** exportado de nuevo, con la dirección del servidor.

  Las 32 pruebas pasan (1208 comprobaciones).

### 77. El Compañero, más cuidadoso con el género y con las pistas

- **Con las reglas de la entrada 76**, los ejemplos 2, 3, 5 y 7 salieron bien. Pero en el 8 dio una pista que nadie pidió (y se inventó una ventana), y en el 9 y el 10 dijo «pasarlo solo» y «resolverlo solo».
- **Las instrucciones** (`servidor/companero.md`, BORRADOR) ahora traen ejemplos de bien y mal: si la persona no pidió ayuda, la respuesta termina en ella o en el Compañero, nunca en una sugerencia; no se inventa lugares ni cosas; en los momentos delicados se dice «no tienes que pasarlo sin compañía»; y aunque diga que no es una persona, no nombra «el juego».
- **El servidor también lo corrige** (`sinGenero()` en `src/companero.js`), por si a Claude se le escapa: «sola» se cambia siempre por «sin compañía», y «solo» solo cuando va después de verbos como «estás», «pasarlo» o «resolverlo» («yo solo estuve cerca» y «Solo sigue caminando» quedan igual).
- **Pruebas:** una nueva en `servidor/prueba/companero.test.js`, con los dos casos (lo que cambia y lo que no). Corridas en el navegador: 20 de 21 pasan; la que revisa las carpetas no se puede correr ahí, la corre Cloudflare antes de publicar.
- **No se probó todavía** con Claude de verdad: le llega al servidor con el push.
- **Después del push:** los 10 ejemplos de verdad salieron bien. El 8 ya no da pistas, y el 9 y el 10 dicen «no tienes que pasarlo sin compañía».

### 78. El apartamento, de vuelta en su lugar

- **Qué pasaba:** había cosas flotando. En el editor de Godot, el apartamento entero (`escenas/principal.tscn`) se había movido sin querer: 13 cm hacia abajo y unos centímetros hacia los lados. Los muebles, las cartas y los puzles se quedaron donde estaban, así que parecían flotar.
- **Arreglo:** se borró ese movimiento y el apartamento volvió a su lugar de siempre (0, 0, 0). Los otros cambios de ese archivo (los `uid` que Godot agrega solo) no mueven nada y quedaron igual.
- **Revisado** con capturas desde donde empieza la persona, mirando a los cuatro lados: la cama, la mesita, el armario, el sillón y la lámpara están apoyados en el piso. No se recorrieron los demás cuartos.

  Las 32 pruebas pasan (1208 comprobaciones).

### 79. Sin líneas en el piso: guían las voces, y los susurros se leen

- **Por qué:** las líneas azul y roja del piso del puzle 4 ya no tenían mucho sentido. Y los susurros grabados (de Pixabay) no dicen las palabras de verdad, así que no se entendía qué decían los pensamientos.
- **Puzle 4 sin líneas** (`puzle_4.gd`): se quitaron las dos líneas pintadas. Los caminos siguen siendo los mismos puntos, pero ahora son invisibles y **los guía una voz**. Cada voz susurra cada 4 segundos desde el próximo punto de su camino, y se adelanta cuando la persona llega. Callan si la persona está lejos (más de 14 m) o cuando la puerta ya se abrió.
  - Las voces que ayudan: «No hace falta salir de aquí. Sigue mi voz.» y después, guiando, «Por aquí...». El camino largo termina en la tercera puerta a la izquierda, que queda sin llave, como antes.
  - Las voces que confunden: «No, por aquí. Ven conmigo.» y después «Es por acá...». Dan la vuelta y regresan al comienzo, y el cuadro cambia de lugar, como antes.
  - Las cuatro frases son nuevas y están en BORRADOR (`pensamientos_frases.gd`). Reemplazan a «Sigue la línea del piso.» y «Sigue la línea roja.».
  - Los susurros que guían no hacen fallar al Compañero ni se anotan en la telemetría cada vez (se anota igual cada camino seguido hasta el final). El avance guardado no cambia.
- **Los susurros se leen** (`pensamientos.gd`): cada frase que suena aparece escrita en la pantalla, con sus palabras, **del lado por donde suena** (izquierda o derecha, a una altura al azar). La voz que guía se escribe donde está en el pasillo, o al costado si queda detrás. El texto aparece suave y se desvanece al terminar el sonido. Con más lucidez el canal suena más bajo y el texto se ve **más transparente**. En el coro del Acto III se encima. Va debajo de la interfaz, el chat y la pausa.
- **La historia** (`LUCID_Historia_Soledad_v2.docx`): «Una línea azul pintada en el piso…» ahora dice «Un susurro va unos pasos por delante ("Por aquí...")…», y lo mismo con la línea roja. Respaldo en `respaldos/` (`..._antes_voces_guian_20261119_0804.docx`).
- **Pruebas:** `prueba_puzle_4.gd` (92 comprobaciones): ya no hay líneas; cada voz susurra desde el próximo punto de su camino y se adelanta al seguirla; se ve escrito; con la puerta abierta dejan de guiar. `prueba_pensamientos.gd` (37): cada frase se escribe con sus palabras y de su lado, la lucidez la vuelve más transparente, al callar se desvanece y el coro muestra las cuatro.
- **Revisado** con capturas del pasillo del piso 2: sin líneas, con «Sigue mi voz.» a la derecha, «Por aquí...» al fondo del pasillo y «Ven conmigo.» a la izquierda. Sobre paredes blancas, el texto claro con borde oscuro se lee, aunque algo suave.
- **No se probó:** jugarlo entero siguiendo las voces de oído, ni con audífonos.

  Las 32 pruebas pasan (1221 comprobaciones).

### 80. Los objetos solo sirven en la mano: la pantalla lo dice

- **Por qué:** para usar una llave o el gancho hay que abrir el inventario y tomarlos en la mano, pero el juego solo decía «Tab: inventario» la primera vez. En una puerta cerrada, con la llave guardada, solo se veía «Está cerrada con llave.» y no se sabía qué faltaba.
- **Al tomar un objeto** (`objeto_recogible.gd`, `puzle_4.gd`): cada vez, el aviso dice cómo usarlo. Con la copia de la llave, el gancho o la llave de la planta: «Para usar un objeto, abre el inventario (Tab) y elige «Tomar en la mano».». Con un pedazo del plano: «Abre el inventario (Tab) y elige «Armar el plano».». Estos avisos quedan 5 segundos en pantalla en vez de 2,5.
- **En una puerta cerrada con llave** (`puerta.gd`): si la abre un objeto, la mano está vacía y se lleva algo que se toma en la mano, al «Está cerrada con llave.» se le suma la misma frase. No dice cuál objeto, para no regalar la solución. No sale en la puerta del teclado ni en la del candado, ni si ya hay algo en la mano.
- Los textos están en `objetos.gd` (`AVISO_TOMAR_EN_LA_MANO`, `AVISO_ABRIR`) y están en BORRADOR. El aviso de la interfaz (`interfaz.gd`) ahora puede ocupar dos líneas.
- **Pruebas:** `prueba_inventario.gd` (37 comprobaciones): el aviso al tomar el gancho, que cabe en la pantalla, el de los pedazos, el de la puerta con la mano vacía, y que no sale en el teclado, el candado, con algo en la mano o sin nada que llevar. `prueba_puzle_4.gd` (92) ahora espera el aviso nuevo de los pedazos.
- **No se probó:** jugarlo de verdad y ver si 5 segundos alcanzan para leerlo.

  Las 32 pruebas pasan (1229 comprobaciones).

### 81. Una clave nueva para el Compañero

- **Qué pasaba:** la clave de la API de Claude se bloqueó, y el Compañero dejó de responder con IA. El juego siguió funcionando con los diálogos escritos, con opciones, como estaba previsto.
- **Arreglo:** se puso una clave nueva en el secreto `ANTHROPIC_API_KEY` del Worker `lucid-game`, en Cloudflare («Variables and Secrets» → «Rotar» → «Desplegar»). La clave sigue guardada solo en Cloudflare: no se cambió el código del juego ni el del servidor, y no hizo falta exportar un `.exe` nuevo.
- **Revisado:** con `LUCID.exe` (v1.1), el Compañero vuelve a responder con IA.

### 82. El video de presentación: el guion y el modo grabación

- **El guion** del video de presentación (máximo 3 minutos, horizontal) quedó en `docs/video/guion.md`: el gancho a cámara, de dónde nació LUCID (la práctica en la UCR), de qué trata, cómo se juega (los tres actos, con los puzles cortados antes de la solución), por qué importa y el cierre con las líneas de ayuda. Avances el lunes 23 y entrega el miércoles 25 de noviembre.
- **El modo grabación** (`scripts/modo_grabacion.gd`, autoload `ModoGrabacion`): solo se enciende abriendo el juego con `--grabacion` (nunca en las pruebas automáticas). Con **F1 a F7** se salta al comienzo o a cada puzle, con lo anterior resuelto por el camino del Compañero, las puertas de esos puzles sin llave y el personaje cerca del puzle, mirando hacia él. La puerta del puzle que toca sigue cerrada. **F8** esconde la mira, «[E] …», los avisos y lo que se lleva en la mano; el chat y lo demás se siguen viendo. Un cartel arriba dice a dónde se saltó y se va solo en 3 segundos. En este modo no se guarda la partida: la de verdad queda como estaba.
- **Los puntos:** F1 despertar en la cama; F2 frente a la puerta con código; F3 frente a la puerta de la sala, con el Compañero en el vidrio; F4 en la cocina, frente a la mesa de los platos; F5 en el pasillo alto, donde las voces empiezan a guiar; F6 dentro del cuarto de TV y libros (Acto III); F7 en el pasillo, frente al dormitorio, con el celular vibrando.
- **Revisado** con capturas de los siete puntos (`herramientas/capturas_grabacion.gd`, necesita pantalla).
- **Pruebas:** `prueba_modo_grabacion.gd` (nueva, 103 comprobaciones): cuándo se enciende, que cada punto sea el acto y la lucidez que dice, con lo anterior resuelto, sus puertas sin llave y la del puzle todavía cerrada, el personaje en su lugar y su piso, el celular vibrando en F7, que no se guarde la partida y que F8 esconda y vuelva a mostrar la interfaz.
- **`LUCID.exe`** exportado de nuevo, con el modo grabación.

  Las 33 pruebas pasan (1332 comprobaciones), con lo de la entrada 80.

### 83. El video de presentación, terminado

- **El video final** está en YouTube como «no listado»: https://youtu.be/UlXslKdvqac. Se editó en CapCut a partir del primer corte (las tomas grabadas con `herramientas/grabar_tomas.gd` y las tarjetas de `docs/video/tarjetas/`), con las partes a cámara de la creadora, la voz «Narradora Apacible» de CapCut para las partes del juego y música de fondo.
- **El enlace** quedó arriba, en la sección «Video de presentación». El archivo del video no se sube al repositorio (pesa mucho).

## Créditos

- Letra de la nota: **Caveat**, de The Caveat Project Authors, con licencia SIL Open Font License 1.1 (`ui/fuentes/caveat_licencia_OFL.txt`).
- Sonidos de la introducción, de [Pixabay](https://pixabay.com), con la Licencia de Contenido de Pixabay (uso gratis, sin pedir crédito): la cama que rechina («25 cama rechinando - bed creaking») y un bostezo («yawn male»), de **freesound_community**; el otro bostezo («male yawning»), de **Dragon Studio**.
- Susurros de los pensamientos, de [Pixabay](https://pixabay.com), con la misma licencia: «ghostly whispers», de **freesound_community**, y «whisper voices 1», de **helamangile**.

---

Desarrollado por [@KianyMorales](https://github.com/KianyMorales) con ayuda de Claude Code.
