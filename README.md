# LUCID

Juego de terror en primera persona hecho en **Godot 4.7**.

> Este es el repositorio del **juego oficial**. Las pruebas de puzles, escenarios y del compañero están en el repositorio aparte [campo-de-pruebas](https://github.com/KianyMorales/campo-de-pruebas). Lo que funcione allá se trae aquí a mano, con un commit propio que diga de dónde viene.

## Contenido

- [Estado](#estado)
- [Cómo abrirlo](#cómo-abrirlo)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Cómo trabajamos](#cómo-trabajamos)
- [Bitácora](#bitácora)

---

## Estado

Recién empezado: el proyecto de Godot está creado, con su estructura de carpetas y una escena principal vacía.

## Cómo abrirlo

1. Instala [Godot 4.7](https://godotengine.org/download).
2. Clona el repositorio:
   ```bash
   git clone https://github.com/KianyMorales/Lucid_game.git
   ```
3. En Godot, elige **Importar**, busca la carpeta `Lucid_game` y abre `project.godot`.
4. Presiona **F5** para correr la escena principal (`escenas/principal.tscn`).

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

---

Desarrollado por [@KianyMorales](https://github.com/KianyMorales) con ayuda de Claude Code.
