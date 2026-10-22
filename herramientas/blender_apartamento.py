# Greybox del apartamento de LUCID (tarea 0.7): solo cajas, sin muebles ni texturas.
#
# Uso:  blender -b --python herramientas/blender_apartamento.py -- <carpeta para imagenes de prueba>
#
# Es el plano aprobado en la tarea 0.2: un apartamento de 12 x 11 m con un pasillo
# central norte-sur. El mismo modelo será el hospital y el apartamento real; solo
# cambiarán los materiales.
#
#   Apartamento     Hospital              Puzles / eventos
#   dormitorio      habitación (inicio)   ventana gris
#   pasillo         pasillo               puzle 1 (puerta con código), puzle 4 (cuadro)
#   recibidor       pasillo (tramo sur)   puerta de entrada, cartas, golpes en la puerta
#   baño            cuarto del espejo     Compañero en el espejo
#   armario         una puerta más        segunda puerta a la izquierda (puzle 4)
#   estudio         habitación cerrada    puzle 2, cuarto del celular; tercera a la izquierda
#   cocina          sala de curaciones    puzle 3 (los platos), ducto de ventilación
#   sala-comedor    sala grande           cierre del Acto I, los cinco sentidos (Acto III)
#
# Las medidas se escriben en metros sobre el PLANO: x de oeste a este (0 a 12) e
# y de sur a norte (0 a 11), con la puerta de entrada al sur. a_godot() las pasa a
# coordenadas de Godot (x derecha, y arriba, z hacia el sur), y blender_comun las
# pasa a Blender.
#
# Guarda blender/apartamento.blend y exporta modelos/apartamento.glb.
# Los objetos que terminan en "-col" reciben colisión en Godot al importarlos.

import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_comun import *   # materiales y piezas (coordenadas de Godot)

ALTO = 2.7          # alto de las paredes
GROSOR = 0.12       # grosor de las paredes
ANCHO_PUERTA = 0.9
ALTO_PUERTA = 2.1
CENTRO = (6.0, 5.5)  # el centro del plano queda en el origen de Godot

# ------------------------------------------------------------------
# materiales (grises, solo para distinguir piso, paredes y techo)
# ------------------------------------------------------------------
material("gris_piso", (0.32, 0.32, 0.33), rugosidad=0.9)
material("gris_pared", (0.72, 0.72, 0.7), rugosidad=0.9)
material("gris_techo", (0.85, 0.85, 0.84), rugosidad=0.9)

GRUPOS.update({"Piso-col": [], "Paredes-col": [], "Techo-col": []})


def a_godot(px, py, alto=0.0):
    """Punto del plano (metros) a coordenadas de Godot."""
    return Vector((px - CENTRO[0], alto, CENTRO[1] - py))


# ------------------------------------------------------------------
# espacios: (nombre, x0, y0, x1, y1) en metros sobre el plano
# ------------------------------------------------------------------
ESPACIOS = [
    ("sala_comedor", 0.0, 0.0, 6.0, 4.0),
    ("pasillo", 6.0, 0.0, 7.5, 11.0),
    ("cocina", 7.5, 0.0, 12.0, 4.0),
    ("bano", 2.5, 4.0, 6.0, 6.5),
    ("armario", 4.0, 6.5, 6.0, 8.0),
    ("estudio", 2.5, 8.0, 6.0, 11.0),
    ("dormitorio", 7.5, 6.5, 12.0, 11.0),
]

for nombre, x0, y0, x1, y1 in ESPACIOS:
    centro = a_godot((x0 + x1) / 2, (y0 + y1) / 2)
    caja("Piso-col", centro + Vector((0, -0.05, 0)), (x1 - x0, 0.1, y1 - y0), "gris_piso")
    caja("Techo-col", centro + Vector((0, ALTO + 0.05, 0)), (x1 - x0, 0.1, y1 - y0), "gris_techo")

# ------------------------------------------------------------------
# paredes: cada una es un tramo recto con huecos (puertas y ventanas)
# ------------------------------------------------------------------
# hueco = (posición del centro a lo largo de la pared, ancho, alto de abajo, alto de arriba)
def puerta(pos, ancho=ANCHO_PUERTA):
    return (pos, ancho, 0.0, ALTO_PUERTA)

def ventana(pos, ancho, abajo=0.9, arriba=2.1):
    return (pos, ancho, abajo, arriba)

def pared(desde, hasta, huecos=()):
    """Pared recta del punto 'desde' al punto 'hasta' (en el plano, horizontal o vertical)."""
    (xa, ya), (xb, yb) = desde, hasta
    horizontal = ya == yb
    inicio, fin = (xa, xb) if horizontal else (ya, yb)
    fija = ya if horizontal else xa

    def bloque(a, b, abajo, arriba):
        if b - a < 0.001 or arriba - abajo < 0.001:
            return
        # en las puntas de la pared se alarga medio grosor para cerrar bien las esquinas
        if a == inicio:
            a -= GROSOR / 2
        if b == fin:
            b += GROSOR / 2
        medio, largo = (a + b) / 2, b - a
        px, py = (medio, fija) if horizontal else (fija, medio)
        t = (largo, arriba - abajo, GROSOR) if horizontal else (GROSOR, arriba - abajo, largo)
        caja("Paredes-col", a_godot(px, py, (abajo + arriba) / 2), t, "gris_pared")

    cursor = inicio
    for pos, ancho, abajo, arriba in sorted(huecos):
        a, b = pos - ancho / 2, pos + ancho / 2
        bloque(cursor, a, 0.0, ALTO)        # pared hasta el hueco
        bloque(a, b, 0.0, abajo)            # debajo (antepecho de la ventana)
        bloque(a, b, arriba, ALTO)          # encima (dintel)
        cursor = b
    bloque(cursor, fin, 0.0, ALTO)


# ---- exteriores ----
pared((0, 0), (12, 0), [ventana(3.0, 2.0),          # sala: ventana grande con lluvia (cinco sentidos)
                        puerta(6.75, 1.0),          # puerta de entrada
                        ventana(9.75, 1.2)])        # cocina
pared((12, 0), (12, 4), [ventana(2.0, 1.2)])        # cocina
pared((12, 4), (12, 11), [ventana(8.75, 1.4)])      # dormitorio: la ventana de luz gris
pared((2.5, 11), (12, 11), [ventana(4.25, 1.2)])    # estudio
pared((0, 0), (0, 4), [ventana(2.0, 1.4)])          # sala
pared((2.5, 4), (2.5, 11), [ventana(5.25, 0.6, abajo=1.5),   # baño: ventanita alta
                            ventana(9.5, 1.2)])              # estudio

# ---- interiores ----
# norte de la sala y la cocina; cruza el pasillo con la puerta del puzle 1
pared((0, 4), (12, 4), [puerta(6.75, 1.0)])
# lado oeste del pasillo: sala (con ventanita para ver la llave del puzle 2), baño, armario, estudio
pared((6, 0), (6, 11), [puerta(2.0), ventana(3.2, 0.6, abajo=1.0, arriba=1.8),
                        puerta(5.25), puerta(7.25, 0.7), puerta(9.25)])
# lado este del pasillo: cocina y dormitorio (con vidrio para ver el pasillo desde la cama)
pared((7.5, 0), (7.5, 11), [puerta(2.5), puerta(8.0), ventana(9.2, 0.6, abajo=1.0, arriba=1.8)])
pared((2.5, 6.5), (6, 6.5))       # baño / armario
pared((4, 6.5), (4, 8))           # costado del armario
pared((2.5, 8), (6, 8))           # armario / estudio
pared((7.5, 6.5), (12, 6.5))      # ducto / dormitorio

# la puerta de entrada siempre está cerrada: por ahora es una tabla fija.
# Más adelante será una puerta de verdad (la que abre el amigo al final).
GRUPOS["Puerta_entrada-col"] = []
caja("Puerta_entrada-col", a_godot(6.75, 0.0, ALTO_PUERTA / 2), (1.0, ALTO_PUERTA, 0.05), "gris_techo")

# ------------------------------------------------------------------
# unir las piezas por grupo y exportar
# ------------------------------------------------------------------
objetos = unir_grupos()
os.makedirs(os.path.join(RAIZ, "blender"), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RAIZ, "blender", "apartamento.blend"))
exportar(list(objetos.values()), os.path.join(RAIZ, "modelos", "apartamento.glb"))

# ------------------------------------------------------------------
# imagen de prueba: el plano visto desde arriba, sin techo
# ------------------------------------------------------------------
if VISTAS:
    os.makedirs(VISTAS, exist_ok=True)
    objetos["Techo-col"].hide_render = True
    escena.render.engine = "BLENDER_EEVEE"
    escena.render.resolution_x, escena.render.resolution_y = 1100, 1000
    mundo = bpy.data.worlds.new("Mundo")
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.9, 0.9, 0.9, 1)
    mundo.node_tree.nodes["Background"].inputs[1].default_value = 1.5
    escena.world = mundo
    camara = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
    camara.data.type = "ORTHO"
    camara.data.ortho_scale = 13.0
    camara.location = (0, 0, 20)
    COL.objects.link(camara)
    escena.camera = camara
    escena.render.filepath = os.path.join(VISTAS, "plano_arriba.png")
    bpy.ops.render.render(write_still=True)
    print("imagen", escena.render.filepath)
