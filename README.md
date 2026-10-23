# LUCID

Juego en primera persona sobre la soledad extrema y la salud mental, hecho en **Godot 4.7** con modelos de Blender. No es un juego de terror: es una experiencia de empatía y un instrumento de estudio.

> Este es el repositorio del **juego oficial**. Las pruebas de puzles, escenarios y del compañero están en el repositorio aparte [campo-de-pruebas](https://github.com/KianyMorales/campo-de-pruebas). Lo que funcione allá se trae aquí a mano, con un commit propio que diga de dónde viene.

## Contenido

- [Estado](#estado)
- [Cómo abrirlo](#cómo-abrirlo)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Cómo trabajamos](#cómo-trabajamos)
- [Bitácora](#bitácora)

---

## Estado

Semana 0 del plan. Ya se puede recorrer en primera persona (F5) el greybox del apartamento: un dúplex de dos pisos unidos por una escalera de caracol. También está el gestor de estado (lucidez y confianza). Todo tiene pruebas automáticas.

## Cómo abrirlo

1. Instala [Godot 4.7](https://godotengine.org/download).
2. Clona el repositorio:
   ```bash
   git clone https://github.com/KianyMorales/Lucid_game.git
   ```
3. En Godot, elige **Importar**, busca la carpeta `Lucid_game` y abre `project.godot`.
4. Presiona **F5** para correr la escena principal (`escenas/principal.tscn`).

Controles: **mouse** para mirar, **WASD** para caminar, **E** para usar lo que tienes enfrente y **Esc** para soltar el mouse (un clic lo vuelve a capturar).

## Estructura del proyecto

```
project.godot        configuración del proyecto
escenas/             escenas del juego (.tscn); principal.tscn es la que arranca
scripts/             código del juego (.gd)
modelos/             modelos 3D exportados para Godot (.glb)
texturas/            imágenes y texturas
sonidos/             efectos de sonido
musica/              música
ui/                  menús, fuentes e interfaz
herramientas/        scripts de apoyo (Blender, generar sonidos, capturas)
blender/             archivos de trabajo de Blender (.blend); Godot no los importa
docs/                diseño del juego y capturas para este README
```

## Cómo trabajamos

- **Nombres en español**, en minúsculas y con guion bajo: `puerta_sotano.tscn`, `linterna.gd`.
- **Un commit por cambio:** cada commit dice qué cambió y por qué. Si algo viene del campo de pruebas, el mensaje lo dice.
- **Rama `main`:** es la versión que funciona. Para cambios grandes se usa una rama aparte y se une cuando está probada.
- **Claves y contraseñas, nunca en el repositorio:** la clave de la API de Claude se usa desde la variable de entorno `ANTHROPIC_API_KEY`.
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
- Esc solo suelta el mouse; la pausa segura de verdad es la tarea 1.8.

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

---

Desarrollado por [@KianyMorales](https://github.com/KianyMorales) con ayuda de Claude Code.
