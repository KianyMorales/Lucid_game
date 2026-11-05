# Greybox del apartamento de LUCID (tareas 0.2 y 0.7): solo cajas, sin muebles ni texturas.
#
# Uso:  blender -b --python herramientas/blender_apartamento.py -- <carpeta para imagenes de prueba>
#
# Es el plano aprobado: un dúplex de dos pisos de 14 x 12 m, con el pasillo central
# norte-sur en el mismo lugar en los dos pisos y una escalera de caracol que sube
# desde la cocina. El mismo modelo será el hospital y el apartamento real; solo
# cambiarán los materiales.
#
#   Piso 1          Hospital                  Puzles / eventos
#   dormitorio      habitación de paciente    inicio del juego
#   pasillo         pasillo                   puzle 1 (puerta con código)
#   recibidor       recepción                 puerta de entrada, cartas, golpes en la puerta
#   sala-comedor    sala de día (sala grande) puzle 2, cierre del Acto I, los sentidos (Acto III)
#   cocina          sala de curaciones        puzle 3 (los platos); su candado abre la escalera
#   lavado          lavandería                el ducto de las voces pasa por detrás
#   escalera        escalera a otra planta    sube 3 m en 3/4 de vuelta
#   baño            baño del espejo           Compañero en el espejo
#   armario         insumos                   puerta que no se abre
#   estudio         consultorio               puerta que no se abre
#
#   Piso 2          Hospital                  Puzles / eventos
#   pasillo alto    pasillo de la planta      puzle 4 (cuadro, puertas iguales)
#   rellano         sala de espera            cierre del Acto II (ventana grande)
#   ático           depósito                  1.ª puerta a la izquierda
#   baño c/ bañera  sala de baños             2.ª puerta a la izquierda
#   TV y libros     sala de recreación        el celular; 3.ª puerta a la izquierda
#   huéspedes       otra habitación           puerta que no se abre
#   cuarto vacío    habitación vacía          puerta que no se abre
#
# Las medidas se escriben en metros sobre el PLANO: x de oeste a este (0 a 14) e
# y de sur a norte (0 a 12), con la puerta de entrada al sur. a_godot() las pasa a
# coordenadas de Godot (x derecha, y arriba, z hacia el sur), y blender_comun las
# pasa a Blender.
#
# Guarda blender/apartamento.blend y exporta modelos/apartamento.glb.
# Al importarlo en Godot, los objetos que terminan en "-col" reciben colisión y los
# que terminan en "-colonly" son SOLO colisión (no se ven): así es la rampa
# invisible de la escalera.

import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_comun import *   # materiales y piezas (coordenadas de Godot)

ALTO = 2.7            # alto de las paredes (de piso a techo)
LOSA = 0.3            # grosor de la losa entre los dos pisos
ALTO_PISO = ALTO + LOSA   # el piso 2 empieza a 3 m
GROSOR = 0.12         # grosor de las paredes
ANCHO_PUERTA = 0.9
ALTO_PUERTA = 2.1
CENTRO = (7.0, 6.0)   # el centro del plano queda en el origen de Godot

# escalera de caracol: centro en el plano, radios, y cuánto gira al subir
ESCALERA = (12.25, 6.5)
RADIO_COLUMNA = 0.15
RADIO_ESCALON = 1.35
VUELTA = 270.0        # grados: sube 3/4 de vuelta
ANGULO_INICIO = 270.0  # empieza al sur del centro y gira al revés de las agujas del reloj
ESCALONES = 17
SEGMENTOS_RAMPA = 48

# ------------------------------------------------------------------
# materiales (grises, solo para distinguir piso, paredes y techo)
# ------------------------------------------------------------------
material("gris_piso", (0.32, 0.32, 0.33), rugosidad=0.9)
material("gris_pared", (0.72, 0.72, 0.7), rugosidad=0.9)
material("gris_techo", (0.85, 0.85, 0.84), rugosidad=0.9)
material("gris_escalera", (0.55, 0.5, 0.45), rugosidad=0.9)

GRUPOS.update({"Piso-col": [], "Paredes-col": [], "Techo-col": [],
               "Escalera": [], "Rampa-colonly": [], "Cielo": []})


def a_godot(px, py, alto=0.0):
    """Punto del plano (metros) a coordenadas de Godot."""
    return Vector((px - CENTRO[0], alto, CENTRO[1] - py))


def losa(grupo, x0, y0, x1, y1, arriba, grosor, mat):
    """Losa horizontal sobre un rectángulo del plano; 'arriba' es la altura de su cara de arriba."""
    caja(grupo, a_godot((x0 + x1) / 2, (y0 + y1) / 2, arriba - grosor / 2), (x1 - x0, grosor, y1 - y0), mat)


# ------------------------------------------------------------------
# espacios: (nombre, x0, y0, x1, y1) en metros sobre el plano
# ------------------------------------------------------------------
ESPACIOS_PISO_1 = [
    ("sala", 0.0, 0.0, 6.0, 5.0),
    ("comedor", 0.0, 5.0, 3.0, 9.0),
    ("pasillo", 6.0, 0.0, 7.5, 12.0),
    ("cocina", 7.5, 0.0, 14.0, 5.0),
    ("lavado", 7.5, 5.0, 10.5, 8.0),
    ("escalera", 10.5, 5.0, 14.0, 8.0),
    ("bano", 3.0, 5.0, 6.0, 7.5),
    ("armario", 3.0, 7.5, 6.0, 9.0),
    ("estudio", 0.0, 9.0, 6.0, 12.0),
    ("dormitorio", 7.5, 8.0, 14.0, 12.0),
]
ESPACIOS_PISO_2 = [
    ("atico", 0.0, 0.0, 6.0, 5.0),
    ("atico_fondo", 0.0, 5.0, 3.0, 9.0),
    ("pasillo_alto", 6.0, 0.0, 7.5, 12.0),
    ("bano_banera", 3.0, 5.0, 6.0, 9.0),
    ("tv_libros", 0.0, 9.0, 6.0, 12.0),
    ("cuarto_vacio", 7.5, 0.0, 14.0, 5.0),
    ("rellano", 7.5, 5.0, 10.5, 8.0),
    ("huespedes", 7.5, 8.0, 14.0, 12.0),
]
# el hueco de la escalera en el piso 2 (sin losa); el descanso es donde termina la escalera
HUECO = (10.5, 5.0, 14.0, 8.0)
DESCANSO = (10.5, 5.0, 12.25, 6.5)

for nombre, x0, y0, x1, y1 in ESPACIOS_PISO_1:
    losa("Piso-col", x0, y0, x1, y1, 0.0, 0.1, "gris_piso")
for nombre, x0, y0, x1, y1 in ESPACIOS_PISO_2 + [("descanso",) + DESCANSO]:
    losa("Piso-col", x0, y0, x1, y1, ALTO_PISO, LOSA, "gris_piso")
    # cielo raso del piso 1: una lámina clara debajo de la losa (si no, el techo se ve del color del piso)
    losa("Cielo", x0, y0, x1, y1, ALTO - 0.005, 0.01, "gris_techo")
for nombre, x0, y0, x1, y1 in ESPACIOS_PISO_2 + [("hueco",) + HUECO]:
    losa("Techo-col", x0, y0, x1, y1, 2 * ALTO_PISO - LOSA + 0.1, 0.1, "gris_techo")


# ------------------------------------------------------------------
# los marcos de puertas y ventanas (escenarios, 05/11/2026): sin choque
# ------------------------------------------------------------------
# En cada hueco: un forro fino en los costados (y arriba y abajo), y del lado de
# cada cara de la pared, las molduras (los dos costados y el de arriba). Las
# ventanas tienen además un alféizar de cada lado, con su moldura debajo.
FORRO = 0.008      # el forro de adentro del hueco: no le quita lugar a la hoja de la puerta
MOLDURA = 0.07     # el ancho de las molduras
SALE = 0.015       # cuánto salen de la pared

material("marco_blanco", (0.92, 0.92, 0.9), rugosidad=0.4)
GRUPOS["Marcos"] = []


def marco(horizontal, fija, base, a, b, abajo, arriba):
    def poner(u, alto, w, t):
        # u: a lo largo de la pared; alto: el centro en altura; w: hacia un lado de la pared
        px, py = (u, fija + w) if horizontal else (fija + w, u)
        tam = (t[0], t[1], t[2]) if horizontal else (t[2], t[1], t[0])
        caja("Marcos", a_godot(px, py, base + alto), tam, "marco_blanco", bisel=0.002)

    hondo = GROSOR + 0.004
    ventana = abajo > 0.0
    poner(a + FORRO / 2, (abajo + arriba) / 2, 0.0, (FORRO, arriba - abajo, hondo))
    poner(b - FORRO / 2, (abajo + arriba) / 2, 0.0, (FORRO, arriba - abajo, hondo))
    poner((a + b) / 2, arriba - FORRO / 2, 0.0, (b - a, FORRO, hondo))
    if ventana:
        poner((a + b) / 2, abajo + FORRO / 2, 0.0, (b - a, FORRO, hondo))
    for lado in (-1, 1):
        w = lado * (GROSOR / 2 + SALE / 2)
        desde = abajo if ventana else 0.0
        hasta = arriba + MOLDURA
        for u in (a - MOLDURA / 2, b + MOLDURA / 2):
            poner(u, (desde + hasta) / 2, w, (MOLDURA, hasta - desde, SALE))
        poner((a + b) / 2, arriba + MOLDURA / 2, w, (b - a, MOLDURA, SALE))
        if ventana:   # el alféizar y la moldura de abajo
            poner((a + b) / 2, abajo - 0.015, lado * (GROSOR / 2 + 0.03), (b - a + 2 * MOLDURA + 0.04, 0.03, 0.06))
            poner((a + b) / 2, abajo - 0.03 - MOLDURA / 2, w, (b - a + 2 * MOLDURA, MOLDURA, SALE))
# ------------------------------------------------------------------
# paredes: cada una es un tramo recto con huecos (puertas y ventanas)
# ------------------------------------------------------------------
# hueco = (posición del centro a lo largo de la pared, ancho, alto de abajo, alto de arriba)
def puerta(pos, ancho=ANCHO_PUERTA):
    return (pos, ancho, 0.0, ALTO_PUERTA)

def ventana(pos, ancho, abajo=0.9, arriba=2.1):
    return (pos, ancho, abajo, arriba)

def abierto(pos, ancho):
    """Un paso sin puerta, de piso a techo."""
    return (pos, ancho, 0.0, ALTO)

def pared(desde, hasta, huecos=(), piso=1):
    """Pared recta del punto 'desde' al punto 'hasta' (en el plano, horizontal o vertical).
    Las del piso 1 suben por dentro de la losa hasta 1 cm debajo del piso 2: así no quedan
    rendijas, y su borde de arriba no se ve como una raya en el piso de arriba."""
    (xa, ya), (xb, yb) = desde, hasta
    horizontal = ya == yb
    inicio, fin = (xa, xb) if horizontal else (ya, yb)
    fija = ya if horizontal else xa
    base = 0.0 if piso == 1 else ALTO_PISO
    tope = ALTO_PISO - 0.01 if piso == 1 else ALTO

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
        caja("Paredes-col", a_godot(px, py, base + (abajo + arriba) / 2), t, "gris_pared")

    cursor = inicio
    for pos, ancho, abajo, arriba in sorted(huecos):
        a, b = pos - ancho / 2, pos + ancho / 2
        bloque(cursor, a, 0.0, tope)        # pared hasta el hueco
        bloque(a, b, 0.0, abajo)            # debajo (antepecho de la ventana)
        bloque(a, b, arriba, tope)          # encima (dintel)
        if arriba < ALTO - 0.01:            # los pasos abiertos, de piso a techo, no llevan marco
            marco(horizontal, fija, base, a, b, abajo, arriba)
        cursor = b
    bloque(cursor, fin, 0.0, tope)


# ---- piso 1: exteriores ----
pared((0, 0), (14, 0), [ventana(3.0, 2.0),          # sala: ventana grande con lluvia (sentidos)
                        puerta(6.75, 1.0),          # puerta de entrada
                        ventana(10.75, 1.2)])       # cocina
pared((14, 0), (14, 12), [ventana(2.5, 1.2),        # cocina
                          ventana(6.5, 0.8),        # escalera
                          ventana(10.0, 1.4)])      # dormitorio: la ventana de luz gris
pared((0, 12), (14, 12), [ventana(3.0, 1.2)])       # estudio
pared((0, 0), (0, 12), [ventana(2.5, 1.4), ventana(7.0, 1.2), ventana(10.5, 1.0)])  # sala, comedor, estudio

# ---- piso 1: interiores ----
# norte de la sala, el pasillo y la cocina (la sala y el comedor quedan abiertos entre sí)
pared((3, 5), (14, 5), [puerta(6.75, 1.0),          # puzle 1: cruza el pasillo
                        puerta(9.0, 0.8),           # cocina -> lavado
                        puerta(11.25)])             # puzle 3: cocina -> escalera (candado)
# lado oeste del pasillo: sala (con vidrio para ver la llave del puzle 2), baño, armario, estudio
pared((6, 0), (6, 12), [puerta(2.5), ventana(3.8, 0.6, abajo=1.0, arriba=1.8),
                        puerta(6.25), puerta(8.25, 0.7), puerta(10.5)])
# lado este del pasillo: cocina y dormitorio (con vidrio para ver el pasillo desde la cama)
pared((7.5, 0), (7.5, 12), [puerta(2.5), puerta(9.5), ventana(10.7, 0.6, abajo=1.0, arriba=1.8)])
pared((3, 5), (3, 9))             # comedor / baño y armario
pared((3, 7.5), (6, 7.5))         # baño / armario
pared((0, 9), (6, 9))             # comedor y armario / estudio
pared((10.5, 5), (10.5, 8))       # lavado / escalera
pared((7.5, 8), (14, 8))          # lavado y escalera / dormitorio

# ---- piso 2: exteriores ----
pared((0, 0), (14, 0), [ventana(3.0, 1.2), ventana(10.75, 1.2)], piso=2)
pared((14, 0), (14, 12), [ventana(2.5, 1.2),
                          ventana(6.5, 2.0, abajo=0.6, arriba=2.3),   # rellano: la ventana grande
                          ventana(10.0, 1.4)], piso=2)
pared((0, 12), (14, 12), [ventana(3.0, 1.4), ventana(6.75, 1.0), ventana(10.75, 1.2)], piso=2)
pared((0, 0), (0, 12), [ventana(2.5, 1.0), ventana(10.5, 1.2)], piso=2)

# ---- piso 2: interiores ----
# lado oeste del pasillo alto: ático, baño con bañera, TV y libros (1.ª, 2.ª y 3.ª a la izquierda)
pared((6, 0), (6, 12), [puerta(2.5), puerta(7.0), puerta(10.5)], piso=2)
# lado este: cuarto vacío, paso abierto al rellano, huéspedes
pared((7.5, 0), (7.5, 12), [puerta(2.5), abierto(6.5, 2.0), puerta(10.0)], piso=2)
pared((3, 5), (6, 5), piso=2)     # ático / baño con bañera
pared((3, 5), (3, 9), piso=2)     # fondo del ático / baño con bañera
pared((0, 9), (6, 9), piso=2)     # ático y baño / TV y libros
pared((7.5, 5), (14, 5), piso=2)  # cuarto vacío / rellano
pared((7.5, 8), (14, 8), piso=2)  # rellano / huéspedes

# la puerta de entrada siempre está cerrada: es fija (recuerdo.gd la esconde durante
# el recuerdo). Desde el 05/11/2026 es de madera, con tableros, la manija, la mirilla
# y una placa abajo; todo en el mismo grupo, así se esconde junta.
GRUPOS["Puerta_entrada-col"] = []
material("madera_puerta", tex=tex_vetas("puerta_entrada", (0.45, 0.33, 0.23)), escala=0.8, rugosidad=0.55)
material("metal_puerta", (0.62, 0.6, 0.55), rugosidad=0.35, metal=0.8)
caja("Puerta_entrada-col", a_godot(6.75, 0.0, ALTO_PUERTA / 2), (0.98, ALTO_PUERTA - 0.01, 0.05), "madera_puerta",
     bisel=0.004)
for lado in (-1, 1):   # los tableros, de los dos lados
    z = lado * 0.027
    for alto, tam in ((1.5, 0.75), (0.55, 0.65)):
        for x in (6.53, 6.97):
            caja("Puerta_entrada-col", a_godot(x, 0.0, alto) + Vector((0, 0, z)), (0.34, tam, 0.008), "madera_puerta",
                 bisel=0.006, seg=2)
    caja("Puerta_entrada-col", a_godot(6.75, 0.0, 0.08) + Vector((0, 0, lado * 0.028)), (0.94, 0.14, 0.004),
         "metal_puerta")
    cilindro("Puerta_entrada-col", a_godot(7.12, 0.0, 1.0) + Vector((0, 0, lado * 0.032)), 0.028, 0.012,
             "metal_puerta", eje="z", lados=16)                                                      # la roseta
    esfera("Puerta_entrada-col", a_godot(7.12, 0.0, 1.0) + Vector((0, 0, lado * 0.06)), 0.03, "metal_puerta", seg=14)
    cilindro("Puerta_entrada-col", a_godot(7.12, 0.0, 1.0) + Vector((0, 0, lado * 0.045)), 0.009, 0.03,
             "metal_puerta", eje="z", lados=10)
    cilindro("Puerta_entrada-col", a_godot(6.75, 0.0, 1.55) + Vector((0, 0, lado * 0.027)), 0.01, 0.006,
             "metal_puerta", eje="z", lados=12)                                                      # la mirilla

# ------------------------------------------------------------------
# escalera de caracol
# ------------------------------------------------------------------
# Se ve con escalones, pero el jugador camina sobre una rampa invisible que
# sigue la misma espiral: así no se traba en los bordes de los escalones.
def punto_espiral(grados, radio, alto):
    a = math.radians(grados)
    return a_godot(ESCALERA[0] + radio * math.cos(a), ESCALERA[1] + radio * math.sin(a), alto)

def alto_en(grados):
    """Altura de la escalera al girar 'grados' desde el inicio."""
    return ALTO_PISO * grados / VUELTA

# rampa invisible: una losa en espiral de 20 cm de grosor
verts, caras = [], []
for i in range(SEGMENTOS_RAMPA + 1):
    g = VUELTA * i / SEGMENTOS_RAMPA
    h = alto_en(g)
    for radio in (RADIO_COLUMNA, RADIO_ESCALON):
        verts.append(punto_espiral(ANGULO_INICIO + g, radio, h))
        verts.append(punto_espiral(ANGULO_INICIO + g, radio, h - 0.2))
for i in range(SEGMENTOS_RAMPA):
    a, b = 4 * i, 4 * (i + 1)
    # vértices de cada corte: 0 adentro arriba, 1 adentro abajo, 2 afuera arriba, 3 afuera abajo
    caras += [(a, a + 2, b + 2, b), (a + 1, b + 1, b + 3, a + 3),      # arriba y abajo
              (a, b, b + 1, a + 1), (a + 2, a + 3, b + 3, b + 2)]      # lado de adentro y de afuera
ultimo = 4 * SEGMENTOS_RAMPA
caras += [(0, 1, 3, 2), (ultimo, ultimo + 2, ultimo + 3, ultimo + 1)]  # tapas de las puntas
malla("Rampa-colonly", verts, caras, "gris_escalera")

# escalones que se ven (sin colisión)
paso = VUELTA / ESCALONES
for k in range(ESCALONES):
    g = paso * (k + 0.5)
    largo = RADIO_ESCALON - RADIO_COLUMNA
    ancho = 2 * RADIO_ESCALON * math.sin(math.radians(paso / 2)) + 0.05
    centro = punto_espiral(ANGULO_INICIO + g, RADIO_COLUMNA + largo / 2, alto_en(paso * (k + 1)) - 0.03)
    giro = Matrix.Rotation(math.radians(ANGULO_INICIO + g), 3, Vector((0, 1, 0)))
    caja("Escalera", centro, (largo, 0.06, ancho), "gris_escalera", rot=giro)

# columna del centro (con choque) y baranda de afuera. La baranda que se ve es de
# metal, con pasamanos, postes y barrotes (escenarios, 05/11/2026); la que choca
# es la de siempre, ahora invisible: no se cae por el borde.
GRUPOS["Columna-col"] = []
GRUPOS["Baranda-colonly"] = []
GRUPOS["Pasamanos"] = []
material("metal_baranda", (0.55, 0.57, 0.6), rugosidad=0.35, metal=0.7)
cilindro("Columna-col", a_godot(ESCALERA[0], ESCALERA[1], ALTO_PISO / 2 + 0.5), RADIO_COLUMNA,
         ALTO_PISO + 1.0, "gris_escalera", lados=12)
TRAMOS_BARANDA = 24
for i in range(TRAMOS_BARANDA):
    g0, g1 = VUELTA * i / TRAMOS_BARANDA, VUELTA * (i + 1) / TRAMOS_BARANDA
    p0 = punto_espiral(ANGULO_INICIO + g0, RADIO_ESCALON + 0.05, alto_en(g0))
    p1 = punto_espiral(ANGULO_INICIO + g1, RADIO_ESCALON + 0.05, alto_en(g1))
    medio = (p0 + p1) / 2
    largo = Vector((p1.x - p0.x, 0, p1.z - p0.z)).length
    giro = Matrix.Rotation(math.atan2(-(p1.z - p0.z), p1.x - p0.x), 3, Vector((0, 1, 0)))
    caja("Baranda-colonly", medio + Vector((0, 0.5, 0)), (largo + 0.02, 1.0, 0.05), "gris_escalera", rot=giro)


def tubo_entre(grupo, p0, p1, r, mat, lados=10):
    """Un tubo recto de p0 a p1 (en Godot)."""
    d = p1 - p0
    rot = Vector((0, 1, 0)).rotation_difference(d.normalized()).to_matrix()
    cilindro(grupo, (p0 + p1) / 2, r, d.length, mat, lados=lados, rot=rot)


ALTO_PASAMANOS = 0.95
RADIO_BARANDA = RADIO_ESCALON + 0.04
# el pasamanos: un tubo que sigue la espiral; sube un poco más allá de cada punta
PASOS_PASAMANOS = 48
anterior = None
for i in range(PASOS_PASAMANOS + 1):
    g = VUELTA * i / PASOS_PASAMANOS
    p = punto_espiral(ANGULO_INICIO + g, RADIO_BARANDA, alto_en(g) + ALTO_PASAMANOS)
    if anterior is not None:
        tubo_entre("Pasamanos", anterior, p, 0.022, "metal_baranda")
    esfera("Pasamanos", p, 0.0225, "metal_baranda", seg=10)   # las uniones, redondas
    anterior = p
# los barrotes, uno cada ~12 cm, y un poste más grueso cada tanto
largo_espiral = math.radians(VUELTA) * RADIO_BARANDA
barrotes = int(largo_espiral / 0.12)
for i in range(barrotes + 1):
    g = VUELTA * i / barrotes
    abajo = punto_espiral(ANGULO_INICIO + g, RADIO_BARANDA, alto_en(g))
    arriba = punto_espiral(ANGULO_INICIO + g, RADIO_BARANDA, alto_en(g) + ALTO_PASAMANOS)
    poste = i % 8 == 0
    tubo_entre("Pasamanos", abajo, arriba, 0.02 if poste else 0.008, "metal_baranda", lados=10 if poste else 6)

# baranda del hueco en el piso 2: deja pasar del rellano al descanso y nada más
for desde, hasta in [((10.5, 6.5), (10.5, 8.0)),       # rellano / hueco
                     ((10.5, 6.5), (10.9, 6.5)),       # borde norte del descanso, junto al último escalón
                     ((12.25, 5.0), (12.25, 6.3))]:    # borde este del descanso
    (xa, ya), (xb, yb) = desde, hasta
    t = (max(abs(xb - xa), 0.05), 1.0, max(abs(yb - ya), 0.05))
    caja("Baranda-colonly", a_godot((xa + xb) / 2, (ya + yb) / 2, ALTO_PISO + 0.5), t, "gris_escalera")
    a = a_godot(xa, ya, ALTO_PISO)
    b = a_godot(xb, yb, ALTO_PISO)
    alto = Vector((0, ALTO_PASAMANOS, 0))
    tubo_entre("Pasamanos", a + alto, b + alto, 0.022, "metal_baranda")
    largo = (b - a).length
    n = max(1, int(largo / 0.12))
    for k in range(n + 1):
        p = a + (b - a) * (k / n)
        poste = k == 0 or k == n
        tubo_entre("Pasamanos", p, p + alto, 0.02 if poste else 0.008, "metal_baranda", lados=10 if poste else 6)

# ------------------------------------------------------------------
# unir las piezas por grupo y exportar
# ------------------------------------------------------------------
objetos = unir_grupos()
os.makedirs(os.path.join(RAIZ, "blender"), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RAIZ, "blender", "apartamento.blend"))
exportar(list(objetos.values()), os.path.join(RAIZ, "modelos", "apartamento.glb"))

# ------------------------------------------------------------------
# imágenes de prueba: cada piso visto desde arriba, sin lo que tiene encima
# ------------------------------------------------------------------
if VISTAS:
    os.makedirs(VISTAS, exist_ok=True)
    escena.render.engine = "BLENDER_EEVEE"
    escena.render.resolution_x, escena.render.resolution_y = 1100, 950
    mundo = bpy.data.worlds.new("Mundo")
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.9, 0.9, 0.9, 1)
    mundo.node_tree.nodes["Background"].inputs[1].default_value = 1.5
    escena.world = mundo
    objetos["Rampa-colonly"].hide_render = True
    objetos["Techo-col"].hide_render = True
    camara = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
    camara.data.type = "ORTHO"
    camara.data.ortho_scale = 15.0
    COL.objects.link(camara)
    escena.camera = camara
    # el corte de la cámara deja ver solo lo que está debajo de cierta altura
    for nombre, corte in [("piso_2", 2 * ALTO_PISO - 0.2), ("piso_1", ALTO_PISO - 0.4)]:
        camara.location = (0, 0, corte)
        camara.data.clip_start = 0.01
        camara.data.clip_end = 50
        escena.render.filepath = os.path.join(VISTAS, "plano_" + nombre + ".png")
        bpy.ops.render.render(write_still=True)
        print("imagen", escena.render.filepath)
