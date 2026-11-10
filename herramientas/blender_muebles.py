# Los muebles y los objetos de LUCID en 3D (antes eran cajas y cilindros).
#
# Uso:  blender -b --python herramientas/blender_muebles.py
#
# Cada mueble es un objeto con el nombre de su versión en muebles.gd ("sofa",
# "fila_sillas", ...). muebles.gd usa el modelo si existe en modelos/muebles.glb;
# si no, sigue armando esa versión con cajas. Así se pueden ir cambiando de a poco.
#
# Cada mueble se arma en su propio lugar: el origen en el piso, en el centro, con
# el frente hacia +z (como en muebles.gd) y las medidas en metros. Las medidas
# son las de muebles.gd, para que cada mueble siga cabiendo en su choque.
# Coordenadas de Godot (x derecha, y arriba, z hacia el frente); blender_comun
# las pasa a Blender.
#
# También los objetos que se miran con E y los que se toman (OBJETOS), con el
# mismo origen y las mismas medidas que tenían con cajas en su script.
#
# Guarda blender/muebles.blend y exporta modelos/muebles.glb y modelos/objetos.glb.

import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_comun import *   # materiales y piezas (coordenadas de Godot)

# ------------------------------------------------------------------
# materiales (los mismos colores que muebles.gd)
# ------------------------------------------------------------------

BLANCO = (0.9, 0.91, 0.92)
METAL = (0.68, 0.7, 0.72)
METAL_OSCURO = (0.42, 0.44, 0.47)
CELESTE = (0.6, 0.71, 0.77)
PLASTICO = (0.55, 0.66, 0.74)
COLCHON = (0.78, 0.84, 0.88)
MADERA = (0.5, 0.38, 0.27)
MADERA_CLARA = (0.62, 0.5, 0.36)
TELA = (0.43, 0.42, 0.38)
TELA_VERDE = (0.38, 0.45, 0.4)
ROPA = (0.35, 0.38, 0.48)
CARTON = (0.6, 0.47, 0.32)
LOZA = (0.93, 0.93, 0.9)

material("blanco", BLANCO, rugosidad=0.5)
material("metal", METAL, rugosidad=0.35, metal=0.8)
material("metal_oscuro", METAL_OSCURO, rugosidad=0.4, metal=0.7)
material("metal_pintado", (0.82, 0.85, 0.86), rugosidad=0.45, metal=0.3)
material("celeste", CELESTE, rugosidad=0.6)
material("plastico", PLASTICO, rugosidad=0.45)
material("loza", LOZA, rugosidad=0.2)
material("vidrio", (0.7, 0.8, 0.85), rugosidad=0.1, alfa=0.45)
material("madera", tex=tex_vetas("mueble_madera", MADERA), escala=0.8, rugosidad=0.6)
material("madera_clara", tex=tex_vetas("mueble_madera_clara", MADERA_CLARA), escala=0.8, rugosidad=0.6)
material("madera_oscura", tuple(v * 0.6 for v in MADERA), rugosidad=0.6)
material("tela", tex=tex_tela("mueble_tela", TELA), escala=1.0, rugosidad=0.95)
material("tela_verde", tex=tex_tela("mueble_tela_verde", TELA_VERDE), escala=1.2, rugosidad=0.95)
material("tela_cojin", tex=tex_tela("mueble_tela_cojin", (0.62, 0.48, 0.38)), escala=0.8, rugosidad=0.95)
material("ropa", tex=tex_tela("mueble_ropa", ROPA), escala=0.6, rugosidad=0.95)
material("carton", tex=tex_tela("mueble_carton", CARTON, trama=30, fuerza=0.05), escala=0.8, rugosidad=0.9)
material("mimbre", tex=tex_tela("mueble_mimbre", MADERA_CLARA, trama=40, fuerza=0.35), escala=0.5, rugosidad=0.9)


def col(c, rugosidad=0.75, metal=0.0):
    """Un material de un solo color (se crea la primera vez que se pide)."""
    nombre = "c_%02x%02x%02x" % tuple(int(round(v * 255)) for v in c[:3])
    if nombre not in MATS:
        material(nombre, c, rugosidad=rugosidad, metal=metal)
    return nombre


def oscuro(c, f):
    return tuple(min(1.0, v * f) for v in c)


def inclinar_x(angulo):
    """Gira una pieza sobre el eje x: con un ángulo negativo, la parte de arriba va hacia atrás."""
    return Matrix.Rotation(angulo, 3, "X")


def girar_y(angulo):
    return Matrix.Rotation(angulo, 3, "Y")


def girar_z(angulo):
    return Matrix.Rotation(angulo, 3, "Z")


def tubo(g, c, largo, mat, eje="y", r=0.012, rot=None, m=None):
    return cilindro(g, c, r, largo, mat, eje=eje, lados=10, rot=rot, m=m)


def patas(g, xs, zs, alto, mat, r=0.02, r2=None, y=0.0):
    for x in xs:
        for z in zs:
            cilindro(g, (x, y + alto / 2, z), r, alto, mat, r2=r2, lados=12)


def rueda(g, c, r=0.03):
    esfera(g, c, r, "metal_oscuro", seg=12)


def otro(g, armar, en=(0, 0, 0), giro=0.0):
    """Arma otro mueble dentro de este, movido y girado (grados, sobre el eje y)."""
    desde = len(GRUPOS[g])
    armar(g)
    t = Matrix.Translation(a_blender(Vector(en))) @ Matrix.Rotation(math.radians(giro), 4, "Z")
    for ob in GRUPOS[g][desde:]:
        ob.data.transform(t)


# ------------------------------------------------------------------
# dormitorio (habitación de paciente)
# ------------------------------------------------------------------

def mesita_ruedas(g):
    caja(g, (0, 0.75, 0), (0.45, 0.03, 0.4), "blanco", bisel=0.008)
    caja(g, (0, 0.62, 0), (0.4, 0.2, 0.36), "blanco", bisel=0.012)
    caja(g, (0, 0.62, 0.181), (0.34, 0.006, 0.004), "metal_oscuro")
    cilindro(g, (0, 0.6, 0.185), 0.012, 0.12, "metal", eje="x", lados=8)          # la manija
    cilindro(g, (0, 0.3, -0.12), 0.025, 0.46, "metal", lados=12)
    caja(g, (0, 0.07, 0), (0.4, 0.03, 0.36), "metal", bisel=0.008)
    for x in (-0.17, 0.17):
        for z in (-0.15, 0.15):
            rueda(g, (x, 0.03, z))


def mesita_noche(g):
    caja(g, (0, 0.3, 0), (0.45, 0.5, 0.38), "madera", bisel=0.01)
    caja(g, (0, 0.565, 0), (0.47, 0.025, 0.4), "madera", bisel=0.006)
    for y in (0.27, 0.45):
        caja(g, (0, y, 0.19), (0.41, 0.15, 0.014), "madera", bisel=0.004)
        esfera(g, (0, y, 0.205), 0.014, "metal")
    for x in (-0.19, 0.19):
        for z in (-0.15, 0.15):
            cilindro(g, (x, 0.025, z), 0.018, 0.05, "madera_oscura", r2=0.024, lados=10)
    cilindro(g, (0.08, 0.6, -0.05), 0.06, 0.04, "metal_oscuro", r2=0.04, lados=16)   # la lámpara
    cilindro(g, (0.08, 0.7, -0.05), 0.008, 0.18, "metal_oscuro", lados=8)
    cilindro(g, (0.08, 0.83, -0.05), 0.1, 0.13, col((0.9, 0.85, 0.72)), r2=0.075, lados=20)


def silla_plastico(g):
    caja(g, (0, 0.45, 0), (0.44, 0.035, 0.42), "plastico", bisel=0.015, seg=3)
    cilindro(g, (0, 0.445, 0.205), 0.018, 0.44, "plastico", eje="x", lados=10)
    caja(g, (0, 0.69, -0.2), (0.44, 0.32, 0.03), "plastico", bisel=0.014, seg=3, rot=inclinar_x(-0.1))
    for x in (-0.19, 0.19):
        for z in (-0.18, 0.18):
            tubo(g, (x, 0.22, z), 0.44, "metal")
        tubo(g, (x, 0.58, -0.205), 0.26, "metal", r=0.011)
        tubo(g, (x, 0.05, 0), 0.36, "metal", eje="z", r=0.009)


def silla_madera(g):
    caja(g, (0, 0.46, 0), (0.42, 0.035, 0.42), "madera_clara", bisel=0.008)
    for x in (-0.18, 0.18):
        cilindro(g, (x, 0.43, -0.19), 0.018, 0.86, "madera_clara", lados=10)
        cilindro(g, (x, 0.225, 0.18), 0.016, 0.45, "madera_clara", r2=0.02, lados=10)
    for y in (0.62, 0.78):
        caja(g, (0, y, -0.19), (0.36, 0.06, 0.02), "madera_clara", bisel=0.006)
    for z in (-0.18, 0.18):
        tubo(g, (0, 0.14, z), 0.36, "madera_clara", eje="x", r=0.01)


def silla_ropa(g):
    silla_madera(g)
    caja(g, (0.02, 0.52, 0.03), (0.4, 0.08, 0.36), "ropa", bisel=0.03, seg=3, rot=girar_y(0.2))
    caja(g, (0, 0.68, -0.165), (0.36, 0.32, 0.03), col(oscuro(ROPA, 1.15)), bisel=0.012, rot=inclinar_x(-0.05))


def portasuero(g):
    cilindro(g, (0, 0.93, 0), 0.013, 1.76, "metal", lados=10)
    for i in range(5):
        caja(g, (0.15, 0.05, 0), (0.3, 0.02, 0.03), "metal", bisel=0.006, m=marco((0, 0, 0), i * 72))
        rueda(g, colocar((0.29, 0.03, 0), marco((0, 0, 0), i * 72)), 0.028)
    tubo(g, (0, 1.79, 0), 0.32, "metal", eje="x", r=0.008)
    for x in (-0.15, 0.15):
        esfera(g, (x, 1.79, 0), 0.012, "metal")
    esfera(g, (0.12, 1.6, 0), 0.06, "vidrio", escala=(0.85, 1.3, 0.35))                   # la bolsa
    tubo(g, (0.12, 1.3, 0), 0.5, "vidrio", r=0.004)


def perchero(g):
    cilindro(g, (0, 0.86, 0), 0.018, 1.66, "madera", r2=0.014, lados=12)
    cilindro(g, (0, 0.02, 0), 0.16, 0.035, "madera", r2=0.14, lados=24)
    esfera(g, (0, 1.71, 0), 0.03, "madera")
    for i in range(4):
        caja(g, (0.08, 1.62, 0), (0.14, 0.018, 0.018), "madera", bisel=0.005,
             m=marco((0, 0, 0), 45 + i * 90, girar_z(0.35)))
    caja(g, (0.0, 1.2, 0.08), (0.36, 0.8, 0.12), col((0.4, 0.33, 0.28), 0.95), bisel=0.05, seg=4)   # un abrigo
    caja(g, (0.0, 1.56, 0.06), (0.22, 0.08, 0.1), col((0.4, 0.33, 0.28), 0.95), bisel=0.03)


def armario_metal(g):
    caja(g, (0, 0.82, 0), (0.78, 1.56, 0.48), "metal_pintado", bisel=0.01)
    caja(g, (0, 0.8, 0.241), (0.004, 1.48, 0.004), "metal_oscuro")
    for x in (-0.06, 0.06):
        tubo(g, (x, 0.95, 0.255), 0.14, "metal", r=0.008)
    for x in (-0.2, 0.2):
        for y in (1.38, 1.41, 1.44, 1.47):
            caja(g, (x, y, 0.241), (0.18, 0.008, 0.006), "metal_oscuro")
    for x in (-0.35, 0.35):
        for z in (-0.2, 0.2):
            cilindro(g, (x, 0.02, z), 0.02, 0.04, "metal_oscuro", lados=8)


def comoda(g):
    caja(g, (0, 0.45, 0), (0.78, 0.82, 0.46), "madera", bisel=0.01)
    caja(g, (0, 0.875, 0), (0.8, 0.03, 0.48), "madera", bisel=0.008)
    for y in (0.2, 0.46, 0.72):
        caja(g, (0, y, 0.232), (0.72, 0.22, 0.014), "madera", bisel=0.005)
        for x in (-0.18, 0.18):
            esfera(g, (x, y, 0.245), 0.014, "metal")
    for x in (-0.36, 0.36):
        for z in (-0.2, 0.2):
            cilindro(g, (x, 0.02, z), 0.022, 0.04, "madera_oscura", lados=10)
    caja(g, (0.15, 1.0, -0.15), (0.24, 0.2, 0.02), "madera_oscura", bisel=0.004, rot=inclinar_x(-0.2))   # un portarretratos


def cama_casa(g):
    # la cama del dormitorio: 2 m de largo a lo largo de x, la cabecera al oeste
    caja(g, (0, 0.21, 0), (2.0, 0.24, 0.95), "madera", bisel=0.012)
    caja(g, (0.02, 0.42, 0), (1.94, 0.18, 0.9), "loza", bisel=0.05, seg=4)                  # el colchón
    caja(g, (0.32, 0.5, 0), (1.32, 0.12, 0.96), col((0.55, 0.42, 0.42), 0.95), bisel=0.04, seg=4,
         rot=girar_y(0.03))                                                                  # el cobertor, arrugado
    caja(g, (0.62, 0.565, 0.1), (0.4, 0.05, 0.5), col((0.55, 0.42, 0.42), 0.95), bisel=0.02,
         rot=girar_y(0.4))
    caja(g, (-0.76, 0.56, 0), (0.34, 0.1, 0.62), "loza", bisel=0.045, seg=4, rot=girar_z(0.12))   # la almohada
    caja(g, (-1.0, 0.52, 0), (0.06, 0.96, 0.98), "madera", bisel=0.015)                     # la cabecera
    cilindro(g, (-1.0, 1.0, 0), 0.04, 1.0, "madera", eje="z", lados=16)
    for x in (-0.95, 0.95):
        for z in (-0.43, 0.43):
            cilindro(g, (x, 0.05, z), 0.03, 0.1, "madera_oscura", lados=10)


def sillon_acompanante(g):
    vinilo = col((0.5, 0.62, 0.68), 0.4)
    caja(g, (0, 0.44, 0.04), (0.66, 0.12, 0.6), vinilo, bisel=0.04, seg=4)
    caja(g, (0, 0.8, -0.24), (0.62, 0.6, 0.12), vinilo, bisel=0.045, seg=4, rot=inclinar_x(-0.2))
    for x in (-0.36, 0.36):
        caja(g, (x, 0.62, 0.02), (0.06, 0.05, 0.6), "metal_oscuro", bisel=0.02)
        tubo(g, (x, 0.3, 0.25), 0.6, "metal", r=0.016)
        tubo(g, (x, 0.3, -0.25), 0.6, "metal", r=0.016)
        tubo(g, (x, 0.04, 0), 0.54, "metal", eje="z", r=0.016)
    caja(g, (0, 0.25, 0.38), (0.5, 0.1, 0.26), vinilo, bisel=0.03)                          # el apoyapiés plegado


def baul(g):
    caja(g, (0, 0.225, 0), (0.76, 0.43, 0.44), "madera", bisel=0.01)
    caja(g, (0, 0.475, 0), (0.78, 0.07, 0.46), "madera", bisel=0.02)
    for x in (-0.3, 0.3):
        caja(g, (x, 0.25, 0), (0.04, 0.5, 0.47), "metal_oscuro", bisel=0.005)
    caja(g, (0, 0.42, 0.232), (0.08, 0.08, 0.012), "metal", bisel=0.003)
    caja(g, (0.1, 0.54, 0), (0.4, 0.06, 0.3), col((0.55, 0.42, 0.42), 0.95), bisel=0.025)   # una manta doblada


# ------------------------------------------------------------------
# sala y comedor (sala de día)
# ------------------------------------------------------------------

def sofa(g):
    # 2 m de ancho y 0.85 de fondo: un sofá de tela verde, con almohadones blandos
    caja(g, (0, 0.2, 0.01), (1.96, 0.24, 0.82), "tela_verde", bisel=0.03, seg=3)              # la base
    caja(g, (0, 0.6, -0.36), (1.96, 0.56, 0.12), "tela_verde", bisel=0.04, seg=3)             # el respaldo
    for x in (-0.92, 0.92):
        caja(g, (x, 0.5, 0.01), (0.16, 0.36, 0.82), "tela_verde", bisel=0.05, seg=4)          # los brazos
        cilindro(g, (x, 0.68, 0.01), 0.085, 0.82, "tela_verde", eje="z", lados=20)
    for x in (-0.43, 0.43):
        caja(g, (x, 0.4, 0.06), (0.84, 0.16, 0.68), "tela_verde", bisel=0.06, seg=5)          # almohadones del asiento
        caja(g, (x, 0.66, -0.24), (0.84, 0.4, 0.18), "tela_verde", bisel=0.07, seg=5,
             rot=inclinar_x(-0.14))                                                           # y del respaldo
    for x in (-0.88, 0.88):
        for z in (-0.34, 0.36):
            cilindro(g, (x, 0.04, z), 0.018, 0.08, "madera_oscura", r2=0.026, lados=12)       # las patas
    caja(g, (-0.6, 0.63, -0.1), (0.36, 0.34, 0.12), "tela_cojin", bisel=0.05, seg=5,
         rot=girar_z(0.2) @ inclinar_x(-0.25))                                                # un cojín


def fila_sillas(g):
    # tres asientos de plástico sobre una barra de metal, como en una sala de espera
    caja(g, (0, 0.38, -0.05), (1.9, 0.05, 0.06), "metal", bisel=0.012)
    for x in (-0.8, 0.8):
        for z in (-0.18, 0.18):
            cilindro(g, (x, 0.2, z), 0.016, 0.38, "metal", lados=10)                         # las patas
        cilindro(g, (x, 0.02, 0), 0.018, 0.46, "metal", eje="z", lados=10)                   # el pie
        cilindro(g, (x, 0.37, 0), 0.014, 0.38, "metal", eje="z", lados=10)
    for x in (-0.6, 0.0, 0.6):
        caja(g, (x, 0.445, 0.02), (0.48, 0.035, 0.42), "plastico", bisel=0.015, seg=3)        # el asiento
        cilindro(g, (x, 0.44, 0.23), 0.02, 0.48, "plastico", eje="x", lados=12)              # el borde redondeado
        caja(g, (x, 0.68, -0.2), (0.46, 0.36, 0.03), "plastico", bisel=0.014, seg=3,
             rot=inclinar_x(-0.12))                                                           # el respaldo
        cilindro(g, (x, 0.5, -0.19), 0.012, 0.22, "metal", lados=8)                          # lo que lo sostiene


def estanteria_metal(g):
    for x in (-0.38, 0.38):
        for z in (-0.13, 0.13):
            caja(g, (x, 0.8, z), (0.03, 1.6, 0.03), "metal", bisel=0.004)
    for y in (0.06, 0.55, 1.05, 1.56):
        caja(g, (0, y, 0), (0.78, 0.02, 0.3), "metal", bisel=0.004)
        caja(g, (0, y + 0.015, 0.145), (0.78, 0.03, 0.01), "metal")                          # el borde
    caja(g, (-0.18, 0.16, 0), (0.3, 0.18, 0.22), "blanco", bisel=0.008)                      # cajas de insumos
    caja(g, (0.2, 0.635, 0), (0.25, 0.14, 0.2), "celeste", bisel=0.008)
    caja(g, (-0.15, 1.12, 0), (0.22, 0.1, 0.2), "blanco", bisel=0.006, rot=girar_y(0.1))


LIBROS = [(0.55, 0.3, 0.28), (0.3, 0.38, 0.5), (0.62, 0.55, 0.38), (0.35, 0.45, 0.36)]


def libros(g, desde_x, hasta_x, y, z, semilla, alto_max=0.32):
    x = desde_x
    i = semilla
    while x < hasta_x:
        ancho = 0.035 + 0.02 * ((i * 7) % 3)
        alto = alto_max - 0.05 * ((i * 5) % 3)
        inclina = girar_z(0.18) if i % 9 == 4 else None
        caja(g, (x + ancho / 2, y + alto / 2, z), (ancho, alto, 0.2), col(LIBROS[i % 4], 0.8), bisel=0.004, rot=inclina)
        x += ancho + 0.005 + (0.03 if inclina else 0)
        i += 1


def estante_libros(g):
    caja(g, (0, 0.8, -0.135), (0.8, 1.6, 0.03), "madera", bisel=0.004)
    for x in (-0.385, 0.385):
        caja(g, (x, 0.8, 0), (0.03, 1.6, 0.3), "madera", bisel=0.005)
    for y in (0.03, 0.55, 1.05, 1.585):
        caja(g, (0, y, 0), (0.77, 0.03, 0.3), "madera", bisel=0.004)
    for estante in range(3):
        libros(g, -0.34, 0.3, 0.045 + estante * 0.51, 0.02, estante)


def mesa_plegable(g):
    # una mesa blanca de patas plegables, de las que se guardan apiladas
    caja(g, (0, 0.73, 0), (1.2, 0.028, 0.75), "blanco", bisel=0.008)
    caja(g, (0, 0.711, 0), (1.2, 0.012, 0.75), "metal_oscuro", bisel=0.004)                  # el canto
    for x in (-0.5, 0.5):
        for z in (-0.3, 0.3):
            cilindro(g, (x, 0.355, z), 0.014, 0.71, "metal", lados=10)
        cilindro(g, (x, 0.025, 0), 0.016, 0.64, "metal", eje="z", lados=10)                   # el pie
        cilindro(g, (x, 0.3, 0), 0.01, 0.6, "metal", eje="z", lados=8)
        cilindro(g, (x * 0.75, 0.55, 0.0), 0.009, 0.36, "metal", eje="x", lados=8,
                 rot=girar_z(0.55 if x > 0 else -0.55))                                       # la bisagra plegable
    caja(g, (0.2, 0.75, 0.1), (0.25, 0.012, 0.18), "celeste", rot=girar_y(0.15))             # unas revistas
    caja(g, (0.24, 0.758, 0.08), (0.22, 0.006, 0.16), "blanco", rot=girar_y(-0.1))


def mesa_comedor(g):
    # una mesa de madera, con patas que se afinan hacia abajo, y un plato solo
    caja(g, (0, 0.735, 0), (1.2, 0.04, 0.8), "madera", bisel=0.012, seg=3)
    caja(g, (0, 0.665, 0), (1.04, 0.09, 0.64), "madera_oscura", bisel=0.005)                 # el marco de abajo
    for x in (-0.52, 0.52):
        for z in (-0.32, 0.32):
            cilindro(g, (x, 0.355, z), 0.02, 0.71, "madera", r2=0.032, lados=12)
    cilindro(g, (0.15, 0.762, 0.12), 0.07, 0.016, "loza", r2=0.11, lados=24)
    cilindro(g, (0.15, 0.771, 0.12), 0.06, 0.003, "loza", lados=24)                          # el centro del plato


def mesa_revistas(g):
    caja(g, (0, 0.45, 0), (0.9, 0.03, 0.5), "blanco", bisel=0.008)
    patas(g, (-0.42, 0.42), (-0.22, 0.22), 0.44, "metal", r=0.013)
    caja(g, (0, 0.12, 0), (0.84, 0.012, 0.44), "metal_oscuro")                              # la parrilla de abajo
    caja(g, (-0.18, 0.472, 0.02), (0.22, 0.012, 0.3), "celeste", rot=girar_y(0.3))
    caja(g, (0.15, 0.472, -0.05), (0.22, 0.012, 0.3), col((0.82, 0.78, 0.7)))


def mesa_centro(g):
    caja(g, (0, 0.42, 0), (0.9, 0.04, 0.5), "madera", bisel=0.01)
    caja(g, (0, 0.37, 0), (0.8, 0.06, 0.4), "madera_oscura", bisel=0.004)
    patas(g, (-0.4, 0.4), (-0.2, 0.2), 0.4, "madera", r=0.018, r2=0.025)
    caja(g, (0.2, 0.45, 0.05), (0.05, 0.02, 0.17), col((0.15, 0.15, 0.16), 0.5), bisel=0.008, rot=girar_y(-0.4))   # el control
    cilindro(g, (-0.25, 0.485, -0.08), 0.04, 0.09, "loza", lados=16)                         # otra taza


def silla_ruedas(g):
    asiento = col((0.22, 0.24, 0.27), 0.6)
    caja(g, (0, 0.5, 0), (0.44, 0.04, 0.42), asiento, bisel=0.012)
    caja(g, (0, 0.76, -0.22), (0.44, 0.4, 0.025), asiento, bisel=0.008)
    for x in (-0.29, 0.29):
        cilindro(g, (x, 0.3, -0.05), 0.29, 0.025, "metal_oscuro", eje="x", lados=32)       # las ruedas grandes
        cilindro(g, (x * 1.06, 0.3, -0.05), 0.26, 0.01, "metal", eje="x", lados=32)       # el aro para empujar
        cilindro(g, (x * 0.8, 0.06, 0.25), 0.06, 0.035, col((0.15, 0.15, 0.16)), eje="x", lados=16)   # las ruedas chicas
        tubo(g, (x * 0.85, 0.7, 0.0), 0.45, "metal", eje="z", r=0.013)                     # el apoyabrazos
        tubo(g, (x * 0.85, 0.72, -0.24), 0.55, "metal", r=0.013)
        tubo(g, (x * 0.85, 0.5, 0.12), 0.4, "metal", r=0.012, rot=inclinar_x(0.4))
        caja(g, (x * 0.85, 0.99, -0.3), (0.035, 0.035, 0.12), col((0.15, 0.15, 0.16), 0.6), bisel=0.012)   # las manijas
    caja(g, (0, 0.12, 0.3), (0.4, 0.02, 0.14), "metal", bisel=0.005)                       # el apoyapiés


def sillon_cojin(g):
    caja(g, (0, 0.22, 0.02), (0.7, 0.36, 0.66), "tela", bisel=0.04, seg=3)
    caja(g, (0, 0.44, 0.06), (0.52, 0.1, 0.56), "tela", bisel=0.045, seg=4)                # el almohadón
    caja(g, (0, 0.66, -0.27), (0.7, 0.56, 0.16), "tela", bisel=0.06, seg=4)
    for x in (-0.31, 0.31):
        caja(g, (x, 0.5, 0.02), (0.1, 0.24, 0.66), "tela", bisel=0.045, seg=4)
    caja(g, (0.12, 0.6, -0.15), (0.32, 0.28, 0.1), "tela_cojin", bisel=0.045, seg=4, rot=girar_z(-0.25))


def dispensador_agua(g):
    caja(g, (0, 0.5, 0), (0.3, 1.0, 0.3), "blanco", bisel=0.02)
    cilindro(g, (0, 1.2, 0), 0.13, 0.32, "vidrio", lados=24)                                 # el garrafón
    cilindro(g, (0, 1.39, 0), 0.06, 0.06, "vidrio", r2=0.04, lados=16)
    for x, c in ((-0.06, CELESTE), (0.06, (0.8, 0.4, 0.35))):
        cilindro(g, (x, 0.82, 0.16), 0.015, 0.04, col(c, 0.4), eje="z", lados=10)
    caja(g, (0, 0.62, 0.15), (0.2, 0.02, 0.08), "metal_oscuro", bisel=0.004)                # la rejilla del vaso
    caja(g, (0, 0.78, 0.151), (0.24, 0.16, 0.002), "metal_oscuro")


def carro_bandejas(g):
    for x in (-0.55, 0.55):
        for z in (-0.19, 0.19):
            tubo(g, (x, 0.5, z), 0.9, "metal", r=0.013)
            rueda(g, (x, 0.03, z))
    for i in range(5):
        y = 0.2 + i * 0.16
        caja(g, (0, y, 0), (1.08, 0.015, 0.4), "metal", bisel=0.004)
        caja(g, (-0.27 + (i % 2) * 0.05, y + 0.02, 0), (0.45, 0.02, 0.32), "blanco", bisel=0.006)   # las bandejas
        caja(g, (0.27, y + 0.02, 0), (0.45, 0.02, 0.32), "celeste" if i % 2 == 0 else "blanco", bisel=0.006)
    cilindro(g, (0.3, 0.94, 0.05), 0.04, 0.1, "vidrio", r2=0.05, lados=16)                  # un vaso olvidado


def aparador(g):
    caja(g, (0, 0.46, 0), (1.2, 0.82, 0.42), "madera", bisel=0.01)
    caja(g, (0, 0.885, 0), (1.22, 0.03, 0.44), "madera", bisel=0.008)
    for x in (-0.395, 0.0, 0.395):
        caja(g, (x, 0.46, 0.212), (0.38, 0.7, 0.012), "madera", bisel=0.004)
    for x in (-0.17, 0.17):
        tubo(g, (x, 0.55, 0.226), 0.08, "metal", r=0.006)
    for x in (-0.58, 0.58):
        for z in (-0.18, 0.18):
            cilindro(g, (x, 0.025, z), 0.025, 0.05, "madera_oscura", r2=0.03, lados=10)
    for i in range(4):
        cilindro(g, (-0.3, 0.908 + i * 0.016, 0), 0.08, 0.014, "loza", r2=0.11, lados=24)   # platos apilados
    cilindro(g, (0.3, 1.0, 0), 0.06, 0.2, col((0.74, 0.62, 0.48), 0.3), r2=0.045, lados=16)   # una jarra


# ------------------------------------------------------------------
# cocina (sala de curaciones)
# ------------------------------------------------------------------

def gabinetes_blancos(g):
    caja(g, (0, 0.44, 0), (2.0, 0.84, 0.58), "blanco", bisel=0.008)
    caja(g, (0, 0.875, 0), (2.0, 0.03, 0.6), "metal", bisel=0.005)                         # mesada de acero
    for i, x in enumerate((-0.83, -0.5, -0.17, 0.17, 0.5, 0.83)):
        caja(g, (x, 0.45, 0.292), (0.32, 0.74, 0.01), "blanco", bisel=0.004)
        tubo(g, (x + (0.12 if i % 2 == 0 else -0.12), 0.72, 0.305), 0.1, "metal", r=0.006)
    caja(g, (0.5, 0.875, 0), (0.5, 0.034, 0.38), "metal_oscuro", bisel=0.02)              # la pileta
    tubo(g, (0.5, 1.0, -0.22), 0.24, "metal", r=0.013)
    tubo(g, (0.5, 1.11, -0.16), 0.13, "metal", eje="z", r=0.011)
    caja(g, (-0.6, 1.3, -0.26), (0.18, 0.25, 0.08), "blanco", bisel=0.015)                # dispensador de jabón
    caja(g, (-0.6, 1.16, -0.23), (0.04, 0.02, 0.04), "metal")


def mesada(g):
    caja(g, (0, 0.43, 0), (2.0, 0.82, 0.58), "madera", bisel=0.008)
    caja(g, (0, 0.86, 0), (2.02, 0.04, 0.62), col((0.75, 0.72, 0.66), 0.4), bisel=0.008)
    for x in (-0.83, -0.5, -0.17, 0.17, 0.5, 0.83):
        caja(g, (x, 0.44, 0.292), (0.32, 0.72, 0.012), "madera", bisel=0.004)
        esfera(g, (x, 0.72, 0.305), 0.012, "metal")
    caja(g, (0.5, 0.866, 0), (0.5, 0.036, 0.38), "metal", bisel=0.02)
    tubo(g, (0.5, 1.0, -0.22), 0.24, "metal", r=0.013)
    tubo(g, (0.5, 1.11, -0.16), 0.13, "metal", eje="z", r=0.011)
    for i in range(3):
        cilindro(g, (0.48 + i * 0.01, 0.89 + i * 0.016, 0.02), 0.07, 0.014, "loza", r2=0.1, lados=24,
                 rot=girar_z(0.1 * i))                                                       # platos en la pileta
    cilindro(g, (-0.6, 0.94, -0.1), 0.04, 0.12, "metal", lados=16)                           # una lata


def armario_medicamentos(g):
    caja(g, (0, 0.9, 0), (0.6, 1.8, 0.55), "blanco", bisel=0.01)
    caja(g, (0, 1.3, 0.276), (0.52, 0.8, 0.008), "vidrio")                                   # la puerta de vidrio
    caja(g, (0, 1.3, 0.27), (0.56, 0.84, 0.01), "metal_oscuro", bisel=0.003)
    for y in (1.05, 1.3, 1.55):
        caja(g, (0, y, 0), (0.5, 0.01, 0.4), "metal")
        for k in range(3):
            cilindro(g, (-0.16 + k * 0.12, y + 0.05, 0.05 * (k % 2)), 0.03, 0.09, col([CELESTE, BLANCO, (0.85, 0.7, 0.4)][k], 0.4), lados=12)
    caja(g, (0, 0.45, 0.276), (0.004, 0.72, 0.006), "metal_oscuro")
    for x in (-0.04, 0.04):
        tubo(g, (x, 0.55, 0.29), 0.1, "metal", r=0.006)


def refrigerador(g):
    caja(g, (0, 0.92, 0), (0.6, 1.76, 0.62), col((0.88, 0.86, 0.8), 0.35), bisel=0.035, seg=3)
    caja(g, (0, 1.25, 0.31), (0.58, 0.008, 0.01), "metal_oscuro")
    for y in (0.8, 1.5):
        tubo(g, (0.24, y, 0.335), 0.3, "metal", r=0.01)
    caja(g, (-0.1, 1.45, 0.312), (0.1, 0.1, 0.004), col((0.85, 0.82, 0.72)), rot=girar_z(0.08))   # una nota con un imán
    esfera(g, (-0.1, 1.5, 0.315), 0.012, col((0.8, 0.6, 0.3)))
    for x in (-0.26, 0.26):
        cilindro(g, (x, 0.02, 0.26), 0.015, 0.04, "metal_oscuro", lados=8)


def carro_curaciones(g):
    for y in (0.1, 0.5, 0.88):
        caja(g, (0, y, 0), (0.58, 0.02, 0.45), "metal", bisel=0.004)
        caja(g, (0, y + 0.02, 0.22), (0.58, 0.03, 0.008), "metal")
    for x in (-0.27, 0.27):
        for z in (-0.2, 0.2):
            tubo(g, (x, 0.47, z), 0.84, "metal", r=0.012)
            rueda(g, (x, 0.03, z), 0.025)
    caja(g, (-0.1, 0.92, 0), (0.2, 0.06, 0.15), "blanco", bisel=0.015)                      # gasas
    cilindro(g, (0.15, 0.94, 0.05), 0.035, 0.1, "celeste", lados=12)
    caja(g, (0.05, 0.53, 0), (0.3, 0.05, 0.25), "blanco", bisel=0.01)


def estufa(g):
    caja(g, (0, 0.44, 0), (0.6, 0.84, 0.58), col((0.86, 0.85, 0.82), 0.35), bisel=0.012)
    caja(g, (0, 0.35, 0.292), (0.5, 0.3, 0.01), "vidrio")                                    # el horno
    caja(g, (0, 0.35, 0.288), (0.54, 0.34, 0.006), "metal_oscuro")
    tubo(g, (0, 0.55, 0.315), 0.4, "metal", eje="x", r=0.01)
    caja(g, (0, 0.868, 0), (0.6, 0.012, 0.58), "metal_oscuro", bisel=0.004)
    for x in (-0.14, 0.14):
        for z in (-0.12, 0.12):
            cilindro(g, (x, 0.88, z), 0.07, 0.012, col((0.15, 0.15, 0.16), 0.5), lados=20)
    for x in (-0.2, -0.07, 0.07, 0.2):
        cilindro(g, (x, 0.75, 0.3), 0.018, 0.02, col((0.15, 0.15, 0.16)), eje="z", lados=12)   # las perillas
    cilindro(g, (0.14, 0.95, 0.12), 0.11, 0.12, "metal", lados=24)                           # una olla
    tubo(g, (0.27, 0.99, 0.12), 0.06, "metal_oscuro", eje="x", r=0.008)


def taburete(g):
    cilindro(g, (0, 0.55, 0), 0.18, 0.06, col((0.42, 0.44, 0.47), 0.5), lados=24)
    cilindro(g, (0, 0.28, 0), 0.025, 0.5, "metal", lados=12)
    for i in range(5):
        caja(g, (0.12, 0.045, 0), (0.24, 0.025, 0.03), "metal", bisel=0.006, m=marco((0, 0, 0), i * 72))
        rueda(g, colocar((0.23, 0.025, 0), marco((0, 0, 0), i * 72)), 0.025)


def lampara_pie(g):
    cilindro(g, (0, 0.72, 0), 0.012, 1.38, "metal_oscuro", lados=10)
    cilindro(g, (0, 0.015, 0), 0.13, 0.03, "metal_oscuro", r2=0.11, lados=24)
    cilindro(g, (0, 1.42, 0), 0.03, 0.05, "metal_oscuro", lados=12)
    cilindro(g, (0, 1.45, 0), 0.17, 0.22, col((0.9, 0.85, 0.72), 0.9), r2=0.12, lados=24)   # la pantalla


# ------------------------------------------------------------------
# lavado (lavandería)
# ------------------------------------------------------------------

def carro_ropa(g):
    for x in (-0.27, 0.27):
        for z in (-0.25, 0.25):
            tubo(g, (x, 0.45, z), 0.82, "metal", r=0.012)
            rueda(g, (x, 0.03, z), 0.028)
    for z in (-0.25, 0.25):
        tubo(g, (0, 0.86, z), 0.54, "metal", eje="x", r=0.012)
    caja(g, (0, 0.52, 0), (0.52, 0.6, 0.48), col((0.72, 0.76, 0.8), 0.95), bisel=0.05, seg=4)   # la bolsa de tela
    caja(g, (0, 0.84, 0), (0.45, 0.08, 0.4), "blanco", bisel=0.035, seg=3, rot=girar_y(0.2))    # sábanas sucias


def lavadora(g):
    caja(g, (0, 0.425, 0), (0.6, 0.85, 0.6), col((0.9, 0.9, 0.88), 0.35), bisel=0.025, seg=3)
    cilindro(g, (0, 0.42, 0.3), 0.19, 0.03, "metal_oscuro", eje="z", lados=32)
    cilindro(g, (0, 0.42, 0.31), 0.15, 0.03, "vidrio", eje="z", lados=32)
    caja(g, (0, 0.78, 0.301), (0.52, 0.09, 0.006), col((0.8, 0.8, 0.78)))
    cilindro(g, (0.18, 0.78, 0.305), 0.025, 0.02, "metal", eje="z", lados=16)
    caja(g, (-0.15, 0.78, 0.305), (0.12, 0.05, 0.004), col((0.3, 0.45, 0.5), 0.3))


def carro_sabanas(g):
    for y in (0.1, 0.55, 1.0):
        caja(g, (0, y, 0), (0.88, 0.02, 0.42), "metal", bisel=0.004)
        caja(g, (0, y + 0.07, 0), (0.75, 0.12, 0.35), "blanco", bisel=0.025, seg=3)
        caja(g, (0, y + 0.07, 0.17), (0.7, 0.002, 0.006), col((0.8, 0.82, 0.84)))
    for x in (-0.43, 0.43):
        for z in (-0.19, 0.19):
            tubo(g, (x, 0.52, z), 1.05, "metal", r=0.012)
            rueda(g, (x, 0.025, z), 0.025)


def tendedero(g):
    for x in (-0.43, 0.43):
        for a in (0.25, -0.25):
            tubo(g, (x, 0.55, 0), 1.1, "metal", r=0.01, rot=inclinar_x(a))
    for z in (-0.12, 0.0, 0.12):
        tubo(g, (0, 1.0, z), 0.86, "metal", eje="x", r=0.006)
    colores = ["ropa", col((0.8, 0.78, 0.72), 0.95), "tela_verde"]
    for i in range(3):
        caja(g, (-0.25 + i * 0.25, 0.83, -0.12 + i * 0.12), (0.22, 0.34, 0.012), colores[i], bisel=0.004,
             rot=girar_y(0.08 * (i - 1)))


def estante_sabanas(g):
    for x in (-0.44, 0.44):
        for z in (-0.17, 0.17):
            caja(g, (x, 0.8, z), (0.03, 1.6, 0.03), "metal", bisel=0.004)
    for i in range(4):
        y = 0.05 + i * 0.5
        caja(g, (0, y, 0), (0.88, 0.02, 0.38), "metal", bisel=0.004)
        if i < 3:
            for k in range(2):
                alto = 0.14 + 0.04 * ((i + k) % 2)
                caja(g, (-0.2 + k * 0.4, y + 0.01 + alto / 2, 0), (0.36, alto, 0.3), ["blanco", "celeste"][(i + k) % 2],
                     bisel=0.03, seg=3)


def estante_detergentes(g):
    for x in (-0.44, 0.44):
        caja(g, (x, 0.8, 0), (0.03, 1.6, 0.38), "madera_clara", bisel=0.004)
    colores = [(0.3, 0.5, 0.72), (0.85, 0.82, 0.3), (0.75, 0.35, 0.3), LOZA]
    for i in range(4):
        y = 0.05 + i * 0.5
        caja(g, (0, y, 0), (0.88, 0.025, 0.38), "madera_clara", bisel=0.004)
        if i in (1, 2):
            for k in range(4):
                c = colores[(i + k) % 4]
                cilindro(g, (-0.3 + k * 0.2, y + 0.11, 0.02), 0.05, 0.2, col(c, 0.4), r2=0.045, lados=16)   # los frascos
                cilindro(g, (-0.3 + k * 0.2, y + 0.23, 0.02), 0.02, 0.04, col(oscuro(c, 0.8), 0.4), lados=10)
    caja(g, (0, 0.15, 0), (0.7, 0.16, 0.32), "ropa", bisel=0.03, seg=3)                       # ropa doblada abajo


def bolsa_ropa(g):
    for x in (-0.2, 0.2):
        for z in (-0.2, 0.2):
            tubo(g, (x, 0.38, z), 0.75, "metal", r=0.01)
    for z in (-0.2, 0.2):
        tubo(g, (0, 0.76, z), 0.42, "metal", eje="x", r=0.011)
    for x in (-0.2, 0.2):
        tubo(g, (x, 0.76, 0), 0.42, "metal", eje="z", r=0.011)
    caja(g, (0, 0.48, 0), (0.4, 0.55, 0.4), col((0.72, 0.76, 0.8), 0.95), bisel=0.06, seg=4)
    caja(g, (0.03, 0.78, 0.02), (0.3, 0.08, 0.3), "blanco", bisel=0.03, seg=3, rot=girar_y(0.3))   # sábanas que asoman


def canasto_ropa(g):
    cilindro(g, (0, 0.25, 0), 0.22, 0.5, "mimbre", r2=0.24, lados=24)
    cilindro(g, (0, 0.5, 0), 0.245, 0.03, "madera_clara", lados=24)
    caja(g, (0, 0.53, 0), (0.36, 0.12, 0.34), "ropa", bisel=0.04, seg=3, rot=girar_y(0.4))
    caja(g, (0.2, 0.36, 0.15), (0.3, 0.04, 0.4), col((0.8, 0.78, 0.72), 0.95), bisel=0.015,
         rot=girar_y(-0.3) @ girar_z(-1.0))                                                  # una camisa que cuelga


# ------------------------------------------------------------------
# baño
# ------------------------------------------------------------------

def lavamanos_hospital(g):
    caja(g, (0, 0.8, 0.02), (0.55, 0.15, 0.42), "loza", bisel=0.04, seg=3)
    caja(g, (0, 0.865, 0.04), (0.42, 0.03, 0.28), col((0.82, 0.83, 0.82), 0.2), bisel=0.012)   # la taza
    cilindro(g, (0, 0.37, -0.12), 0.05, 0.7, "loza", r2=0.07, lados=20)
    tubo(g, (0, 0.95, -0.15), 0.18, "metal", r=0.013)
    tubo(g, (0, 1.03, -0.1), 0.1, "metal", eje="z", r=0.011)
    caja(g, (0, 1.04, -0.15), (0.18, 0.02, 0.03), "metal", bisel=0.006)                     # la palanca para el codo
    tubo(g, (0, 0.62, 0.25), 0.5, "metal", eje="x", r=0.016)                                # la barra de apoyo
    for x in (-0.25, 0.25):
        tubo(g, (x, 0.62, 0.12), 0.26, "metal", eje="z", r=0.014)


def lavamanos_casa(g):
    caja(g, (0, 0.39, 0.02), (0.55, 0.76, 0.42), "madera_clara", bisel=0.008)
    for x in (-0.135, 0.135):
        caja(g, (x, 0.38, 0.232), (0.25, 0.62, 0.01), "madera_clara", bisel=0.004)
        esfera(g, (x * 0.25, 0.55, 0.24), 0.012, "metal")
    caja(g, (0, 0.795, 0.02), (0.57, 0.05, 0.45), "loza", bisel=0.015)
    caja(g, (0, 0.815, 0.04), (0.38, 0.012, 0.26), col((0.82, 0.83, 0.82), 0.2), bisel=0.01)
    tubo(g, (0, 0.9, -0.15), 0.14, "metal", r=0.012)
    tubo(g, (0, 0.96, -0.11), 0.09, "metal", eje="z", r=0.01)
    caja(g, (0.38, 0.6, -0.15), (0.3, 0.4, 0.03), col((0.5, 0.62, 0.66), 0.95), bisel=0.01)    # una toalla colgada
    cilindro(g, (-0.18, 0.87, -0.12), 0.025, 0.1, "vidrio", r2=0.03, lados=14)                   # un vaso
    tubo(g, (-0.18, 0.92, -0.12), 0.16, col((0.4, 0.6, 0.75)), r=0.004, rot=girar_z(0.2))       # un cepillo


def inodoro(g):
    cilindro(g, (0, 0.18, 0.08), 0.14, 0.36, "loza", r2=0.18, lados=24)
    caja(g, (0, 0.39, 0.1), (0.38, 0.04, 0.44), "loza", bisel=0.018)                          # el asiento
    caja(g, (0, 0.41, 0.1), (0.36, 0.012, 0.42), col((0.88, 0.88, 0.86), 0.3), bisel=0.005)
    caja(g, (0, 0.62, -0.22), (0.38, 0.38, 0.16), "loza", bisel=0.025, seg=3)                # el tanque
    caja(g, (0, 0.82, -0.22), (0.4, 0.03, 0.18), "loza", bisel=0.01)
    cilindro(g, (0.12, 0.78, -0.13), 0.015, 0.02, "metal", eje="z", lados=10)               # la palanca


def inodoro_barras(g):
    inodoro(g)
    for x in (-0.32, 0.32):
        tubo(g, (x, 0.7, 0.05), 0.55, "metal", eje="z", r=0.016)
        tubo(g, (x, 0.35, 0.3), 0.7, "metal", r=0.016)
        tubo(g, (x, 0.7, -0.22), 0.06, "metal", r=0.02)


# ------------------------------------------------------------------
# estudio (consultorio)
# ------------------------------------------------------------------

def archivador(g):
    for x in (-0.25, 0.25):
        caja(g, (x, 0.65, 0), (0.48, 1.3, 0.33), col((0.62, 0.66, 0.68), 0.45, 0.3), bisel=0.008)
        for y in (0.2, 0.52, 0.84, 1.16):
            caja(g, (x, y, 0.166), (0.44, 0.3, 0.008), col((0.6, 0.64, 0.66), 0.45, 0.3), bisel=0.003)
            tubo(g, (x, y + 0.08, 0.18), 0.1, "metal", eje="x", r=0.007)
            caja(g, (x, y + 0.03, 0.171), (0.08, 0.03, 0.002), col((0.9, 0.88, 0.8)))       # la etiqueta
    caja(g, (0.2, 1.43, 0), (0.35, 0.25, 0.25), "blanco", bisel=0.008)                      # una caja de expedientes


def librero(g):
    estante_libros(g)
    caja(g, (0.2, 1.66, 0), (0.1, 0.12, 0.2), col((0.8, 0.78, 0.72)), bisel=0.004)          # un cuaderno parado
    for i in range(2):
        caja(g, (-0.25 + i * 0.5, 1.75, 0), (0.22, 0.3, 0.22), "carton", bisel=0.006)


def camilla(g):
    caja(g, (0.12, 0.66, 0), (1.6, 0.08, 0.65), "celeste", bisel=0.03, seg=3)
    caja(g, (0.12, 0.703, 0), (1.55, 0.004, 0.45), "blanco")                               # el papel
    caja(g, (-0.78, 0.78, 0), (0.5, 0.07, 0.65), "celeste", bisel=0.03, seg=3, rot=girar_z(-0.4))
    caja(g, (0, 0.36, 0), (1.7, 0.5, 0.52), "metal_pintado", bisel=0.012)
    for x in (-0.42, 0.42):
        caja(g, (x, 0.42, 0.262), (0.78, 0.3, 0.008), "metal_pintado", bisel=0.003)
        tubo(g, (x, 0.52, 0.275), 0.2, "metal", eje="x", r=0.006)
    cilindro(g, (0.95, 0.72, 0), 0.06, 0.62, "blanco", eje="z", lados=16)                   # el rollo de papel
    for x in (-0.8, 0.8):
        for z in (-0.22, 0.22):
            cilindro(g, (x, 0.05, z), 0.025, 0.1, "metal_oscuro", lados=10)
    caja(g, (0.3, 0.2, 0.32), (0.3, 0.04, 0.14), "metal", bisel=0.008)                     # el escalón


def sillon(g):
    caja(g, (0.4, 0.21, 0.05), (0.88, 0.34, 0.78), "tela", bisel=0.04, seg=3)
    caja(g, (0.4, 0.42, 0.1), (0.66, 0.1, 0.66), "tela", bisel=0.045, seg=4)
    caja(g, (0.4, 0.64, -0.27), (0.88, 0.5, 0.18), "tela", bisel=0.06, seg=4)
    for x in (0.0, 0.8):
        caja(g, (x, 0.5, 0.05), (0.12, 0.24, 0.78), "tela", bisel=0.05, seg=4)
    caja(g, (-0.5, 0.45, 0.0), (0.45, 0.035, 0.4), "madera", bisel=0.008)                  # una mesita con una taza
    cilindro(g, (-0.5, 0.22, 0.0), 0.02, 0.43, "madera", lados=10)
    cilindro(g, (-0.5, 0.015, 0.0), 0.12, 0.03, "madera", lados=20)
    cilindro(g, (-0.45, 0.51, 0.05), 0.035, 0.08, "loza", lados=16)


def silla_escritorio(g):
    negro = col((0.25, 0.26, 0.28), 0.8)
    caja(g, (0, 0.48, 0), (0.46, 0.08, 0.44), negro, bisel=0.03, seg=3)
    caja(g, (0, 0.82, -0.2), (0.44, 0.48, 0.06), negro, bisel=0.03, seg=3, rot=inclinar_x(-0.08))
    caja(g, (0, 0.6, -0.22), (0.05, 0.25, 0.02), "metal_oscuro", bisel=0.006)
    cilindro(g, (0, 0.28, 0), 0.025, 0.4, "metal", lados=12)
    for i in range(5):
        caja(g, (0.13, 0.05, 0), (0.26, 0.025, 0.03), "metal_oscuro", bisel=0.006, m=marco((0, 0, 0), i * 72))
        rueda(g, colocar((0.25, 0.025, 0), marco((0, 0, 0), i * 72)), 0.025)


def lampara_exploracion(g):
    for i in range(5):
        caja(g, (0.16, 0.045, 0), (0.32, 0.025, 0.03), "metal", bisel=0.006, m=marco((0, 0, 0), i * 72))
        rueda(g, colocar((0.31, 0.025, 0), marco((0, 0, 0), i * 72)), 0.022)
    cilindro(g, (0, 0.65, 0), 0.015, 1.2, "metal", lados=10)
    tubo(g, (0, 1.3, 0.14), 0.4, "metal", eje="z", r=0.012, rot=inclinar_x(-0.5))
    esfera(g, (0, 1.25, 0.0), 0.022, "metal_oscuro")
    cilindro(g, (0, 1.38, 0.32), 0.1, 0.07, "blanco", r2=0.06, lados=24, rot=inclinar_x(0.6))   # el foco
    cilindro(g, (0, 1.36, 0.35), 0.08, 0.01, col((0.98, 0.98, 0.94), 0.2), lados=24, rot=inclinar_x(0.6))


# ------------------------------------------------------------------
# recibidor (recepción)
# ------------------------------------------------------------------

def banca_espera(g):
    caja(g, (0, 0.445, 0), (0.8, 0.04, 0.28), "plastico", bisel=0.014, seg=3)
    for x in (-0.35, 0.35):
        caja(g, (x, 0.22, 0), (0.04, 0.44, 0.24), "metal", bisel=0.008)
    tubo(g, (0, 0.1, 0), 0.7, "metal", eje="x", r=0.012)
    caja(g, (0.0, 1.25, -0.11), (0.1, 0.22, 0.08), "blanco", bisel=0.015)                   # alcohol en gel, en la pared
    caja(g, (0.0, 1.12, -0.09), (0.04, 0.02, 0.04), "metal")


def zapatero(g):
    caja(g, (0, 0.225, 0), (0.8, 0.45, 0.28), "madera", bisel=0.008)
    for x in (-0.2, 0.2):
        caja(g, (x, 0.225, 0.142), (0.38, 0.41, 0.01), "madera", bisel=0.004)
        tubo(g, (x * 0.15, 0.36, 0.152), 0.08, "metal", r=0.006)
    zapato = col((0.22, 0.2, 0.2), 0.5)
    for x, giro in ((-0.18, 0.1), (-0.06, -0.05), (0.14, 0.2)):
        caja(g, (x, 0.49, 0.0), (0.09, 0.07, 0.25), zapato, bisel=0.03, seg=3, rot=girar_y(giro))   # zapatos


# ------------------------------------------------------------------
# armario (insumos)
# ------------------------------------------------------------------

def estante_insumos(g):
    for x in (-0.59, 0.59):
        for z in (-0.17, 0.17):
            caja(g, (x, 0.9, z), (0.03, 1.8, 0.03), "metal", bisel=0.004)
    for i in range(4):
        y = 0.05 + i * 0.55
        caja(g, (0, y, 0), (1.18, 0.02, 0.38), "metal", bisel=0.004)
        if i < 3:
            for k in range(4):
                caja(g, (-0.42 + k * 0.28, y + 0.07, 0), (0.22, 0.12, 0.28),
                     ["blanco", "celeste", col((0.74, 0.82, 0.7))][(i + k) % 3], bisel=0.008)


def cajas_ropa(g):
    for x in (-0.59, 0.59):
        caja(g, (x, 0.9, 0), (0.03, 1.8, 0.38), "madera", bisel=0.004)
    for i in range(4):
        caja(g, (0, 0.05 + i * 0.55, 0), (1.18, 0.025, 0.38), "madera", bisel=0.004)
    for k in range(3):
        caja(g, (-0.38 + k * 0.38, 0.13, 0), (0.32, 0.13, 0.24), "carton", bisel=0.005)     # cajas de zapatos
        caja(g, (-0.38 + k * 0.38, 0.26, 0), (0.32, 0.13, 0.24), "carton", bisel=0.005, rot=girar_y(0.04 * (k - 1)))
    caja(g, (0, 0.71, 0), (0.9, 0.2, 0.32), col((0.42, 0.36, 0.34), 0.95), bisel=0.04, seg=3)   # ropa de invierno
    caja(g, (-0.2, 1.24, 0), (0.5, 0.15, 0.3), "ropa", bisel=0.035, seg=3)



# ------------------------------------------------------------------
# ático (depósito)
# ------------------------------------------------------------------

def estantes_metal(g):
    for x in (-0.58, 0.58):
        for z in (-0.19, 0.19):
            caja(g, (x, 0.9, z), (0.03, 1.8, 0.03), "metal", bisel=0.004)
    for y in (0.05, 0.6, 1.15, 1.7):
        caja(g, (0, y, 0), (1.18, 0.02, 0.42), "metal", bisel=0.004)
        caja(g, (0, y + 0.015, 0.205), (1.18, 0.03, 0.01), "metal")
    for estante in range(3):
        for i in range(2):
            caja(g, (-0.28 + i * 0.55, 0.22 + estante * 0.55, 0), (0.4, 0.3, 0.32),
                 ["blanco", "celeste"][(i + estante) % 2], bisel=0.01, rot=girar_y(0.04 * (i - estante)))
            caja(g, (-0.28 + i * 0.55, 0.3 + estante * 0.55, 0.161), (0.16, 0.06, 0.002), col((0.95, 0.95, 0.92)))   # la etiqueta


def cajas_mudanza(g):
    lugares = [(-0.35, 0.2, 0.0), (0.3, 0.2, 0.02), (-0.3, 0.6, 0.0), (0.0, 0.95, 0.0)]
    for i, lugar in enumerate(lugares):
        giro = girar_y(0.12 * (i % 2) - 0.05)
        caja(g, lugar, (0.48, 0.4, 0.4), "carton", bisel=0.008, rot=giro)
        caja(g, (lugar[0], lugar[1] + 0.2, lugar[2]), (0.48, 0.006, 0.06), col((0.75, 0.7, 0.55), 0.4), rot=giro)   # la cinta
        caja(g, (lugar[0], lugar[1] + 0.05, lugar[2]), (0.2, 0.08, 0.402), col((0.25, 0.25, 0.28)), rot=giro)        # lo escrito


def sillas_apiladas(g):
    for i in range(4):
        otro(g, silla_plastico, en=(-0.35, i * 0.08, 0.0))
    caja(g, (0.4, 0.3, 0), (0.5, 0.6, 0.4), col((0.72, 0.76, 0.8), 0.95), bisel=0.05, seg=4)   # una bolsa de sábanas


def bicicleta(g):
    rojo = col((0.55, 0.2, 0.18), 0.35, 0.3)
    negro = col((0.12, 0.12, 0.13), 0.7)
    for x in (-0.5, 0.5):
        cilindro(g, (x, 0.33, 0), 0.32, 0.03, negro, eje="z", lados=40)                       # la llanta
        cilindro(g, (x, 0.33, 0), 0.28, 0.036, "metal", eje="z", lados=40)                    # el aro
        cilindro(g, (x, 0.33, 0), 0.03, 0.06, "metal_oscuro", eje="z", lados=12)
        for k in range(6):
            tubo(g, (x, 0.33, 0), 0.56, "metal", eje="x", r=0.002, rot=girar_z(k * math.pi / 6))   # los rayos
    tubo(g, (0.05, 0.6, 0), 0.75, rojo, eje="x", r=0.02, rot=girar_z(0.08))                 # el cuadro
    tubo(g, (-0.05, 0.47, 0), 0.62, rojo, eje="x", r=0.02, rot=girar_z(-0.42))
    tubo(g, (-0.16, 0.46, 0), 0.32, rojo, r=0.02, rot=girar_z(0.25))
    tubo(g, (-0.33, 0.35, 0), 0.36, rojo, eje="x", r=0.014)
    tubo(g, (0.47, 0.5, 0), 0.36, rojo, r=0.018, rot=girar_z(0.25))                         # la horquilla
    caja(g, (-0.2, 0.68, 0), (0.22, 0.04, 0.09), negro, bisel=0.02)                          # el asiento
    tubo(g, (0.43, 0.78, 0), 0.44, "metal", eje="z", r=0.012)                                # el manubrio
    for z in (-0.2, 0.2):
        cilindro(g, (0.43, 0.78, z), 0.018, 0.08, negro, eje="z", lados=10)
    cilindro(g, (-0.1, 0.25, 0.05), 0.08, 0.02, "metal_oscuro", eje="z", lados=20)          # el plato


def cajas_insumos(g):
    for i in range(3):
        caja(g, (-0.32 + i * 0.32, 0.125, 0), (0.3, 0.25, 0.4), ["blanco", "celeste", "blanco"][i], bisel=0.008)
        caja(g, (-0.32 + i * 0.32, 0.16, 0.201), (0.14, 0.05, 0.002), col((0.75, 0.35, 0.3)))   # el rótulo
    caja(g, (-0.16, 0.375, 0), (0.3, 0.25, 0.4), "blanco", bisel=0.008, rot=girar_y(0.08))


def maleta_cajas(g):
    maleta = col((0.24, 0.27, 0.32), 0.55)
    caja(g, (-0.2, 0.34, 0.05), (0.48, 0.62, 0.22), maleta, bisel=0.04, seg=3)                # una maleta parada
    tubo(g, (-0.2, 0.71, 0.05), 0.14, "metal_oscuro", eje="x", r=0.012)
    for x in (-0.38, -0.02):
        rueda(g, (x, 0.025, 0.12), 0.025)
    caja(g, (0.28, 0.2, 0.0), (0.45, 0.4, 0.45), "carton", bisel=0.008)
    caja(g, (0.28, 0.4, 0.0), (0.45, 0.006, 0.07), col((0.75, 0.7, 0.55), 0.4))


def colchones(g):
    for i in range(3):
        caja(g, (-0.03 * i, 0.78, -0.3 + i * 0.13), (0.9, 1.55, 0.12), col(oscuro(COLCHON, 1.0 - 0.06 * i), 0.9),
             bisel=0.045, seg=4, rot=inclinar_x(-0.12))
        caja(g, (-0.03 * i, 0.78, -0.3 + i * 0.13), (0.92, 1.4, 0.004), col(oscuro(COLCHON, 0.9 - 0.06 * i), 0.9),
             rot=inclinar_x(-0.12))                                                             # la costura del borde


def sillon_tapado(g):
    sabana = col((0.86, 0.86, 0.82), 0.95)
    caja(g, (0, 0.24, 0), (0.95, 0.44, 0.72), sabana, bisel=0.06, seg=4)
    caja(g, (0, 0.7, -0.26), (0.95, 0.5, 0.2), sabana, bisel=0.08, seg=4)
    for x in (-0.42, 0.42):
        caja(g, (x, 0.56, 0), (0.15, 0.24, 0.72), sabana, bisel=0.06, seg=4)
    caja(g, (0, 0.13, 0.355), (0.98, 0.26, 0.03), sabana, bisel=0.012, rot=inclinar_x(0.08))   # la sábana que cae
    caja(g, (0.48, 0.15, 0.1), (0.03, 0.3, 0.6), sabana, bisel=0.012, rot=girar_z(-0.06))


def cajas_navidad(g):
    verde = col((0.25, 0.42, 0.3), 0.9)
    caja(g, (-0.05, 0.175, 0.1), (0.55, 0.35, 0.4), "carton", bisel=0.008)
    caja(g, (0.0, 0.47, 0.1), (0.4, 0.25, 0.3), col((0.62, 0.22, 0.2), 0.6), bisel=0.008)
    caja(g, (0.0, 0.47, 0.1), (0.405, 0.25, 0.04), col((0.85, 0.75, 0.3), 0.4))              # la cinta
    for k, (alto, r) in enumerate(((0.3, 0.16), (0.55, 0.12), (0.78, 0.08))):                # el árbol desarmado
        cilindro(g, (0.18, alto, -0.22), r, 0.26, verde, r2=r * 0.4, lados=10, rot=girar_z(0.15))
    tubo(g, (0.16, 0.12, -0.22), 0.24, "madera_oscura", r=0.015)
    esfera(g, (-0.15, 0.63, 0.1), 0.04, col((0.85, 0.75, 0.3), 0.2, 0.6))                    # una bola dorada


# ------------------------------------------------------------------
# baño con bañera (sala de baños)
# ------------------------------------------------------------------

def banera(g):
    caja(g, (0, 0.275, 0), (1.6, 0.55, 0.75), "loza", bisel=0.05, seg=3)
    caja(g, (0, 0.53, 0), (1.42, 0.06, 0.57), col((0.82, 0.84, 0.84), 0.15), bisel=0.08, seg=4)   # el fondo, adentro
    tubo(g, (0.7, 0.68, -0.33), 0.12, "metal", eje="z", r=0.014)                            # la canilla
    tubo(g, (0.7, 0.62, -0.36), 0.14, "metal", r=0.014)


def banera_barandas(g):
    banera(g)
    for x in (-0.5, 0.5):
        tubo(g, (x, 0.72, 0.36), 0.35, "metal", r=0.016)
    tubo(g, (0, 0.9, 0.36), 1.03, "metal", eje="x", r=0.016)
    otro(g, silla_ducha_chica, en=(-0.4, 0, 0))


def silla_ducha_chica(g):
    caja(g, (0, 0.42, 0), (0.4, 0.04, 0.35), "plastico", bisel=0.015)
    for x in (-0.15, 0.15):
        tubo(g, (x, 0.2, 0), 0.4, "metal", r=0.012)


def banera_cortina(g):
    banera(g)
    tubo(g, (0, 1.95, 0.36), 1.6, "metal", eje="x", r=0.012)
    for i in range(6):
        caja(g, (-0.68 + i * 0.13, 1.25, 0.37 + 0.03 * (i % 2)), (0.22, 1.35, 0.012), col((0.72, 0.62, 0.55), 0.95),
             bisel=0.004, rot=girar_y(0.35 * (1 if i % 2 == 0 else -1)))
        cilindro(g, (-0.68 + i * 0.13, 1.93, 0.36), 0.018, 0.006, "metal", eje="x", lados=12)   # las argollas


def silla_ducha(g):
    caja(g, (0, 0.46, 0), (0.4, 0.04, 0.38), "plastico", bisel=0.015, seg=3)
    caja(g, (0, 0.63, -0.18), (0.4, 0.16, 0.03), "plastico", bisel=0.012, seg=3)
    for x in (-0.17, 0.17):
        for z in (-0.15, 0.15):
            tubo(g, (x, 0.23, z), 0.46, "metal", r=0.012)
            cilindro(g, (x, 0.012, z), 0.02, 0.024, col((0.3, 0.3, 0.32)), lados=10)        # las gomas
        tubo(g, (x, 0.55, -0.17), 0.18, "metal", r=0.01)


def cesto_ropa(g):
    cilindro(g, (0, 0.27, 0), 0.19, 0.54, "mimbre", r2=0.2, lados=24)
    cilindro(g, (0, 0.555, 0), 0.21, 0.03, "madera_clara", lados=24)                         # la tapa
    esfera(g, (0, 0.58, 0), 0.02, "madera_clara")
    caja(g, (0.15, 0.45, 0.17), (0.25, 0.3, 0.02), col((0.5, 0.62, 0.66), 0.95), bisel=0.008, rot=girar_y(0.6))


# ------------------------------------------------------------------
# rellano (sala de espera)
# ------------------------------------------------------------------

def planta_plastico(g):
    cilindro(g, (0, 0.15, 0), 0.12, 0.3, "blanco", r2=0.14, lados=20)
    cilindro(g, (0, 0.29, 0), 0.13, 0.02, col((0.3, 0.24, 0.18), 0.95), lados=20)            # la tierra
    verde = col((0.42, 0.6, 0.45), 0.5)
    for i in range(7):
        for nivel, (y, largo) in enumerate(((0.5, 0.5), (0.65, 0.38))):
            caja(g, (0, y, 0.08), (0.08, 0.012, largo), verde, bisel=0.004,
                 m=marco((0, 0, 0), i * 360 / 7 + nivel * 25), rot=inclinar_x(-0.6 - 0.25 * nivel))
    tubo(g, (0, 0.42, 0), 0.26, col((0.35, 0.5, 0.36), 0.5), r=0.01)


# ------------------------------------------------------------------
# TV y libros (sala de recreación)
# ------------------------------------------------------------------

def mesa_domino(g):
    caja(g, (0, 0.73, 0), (0.8, 0.03, 0.8), "blanco", bisel=0.008)
    patas(g, (-0.34, 0.34), (-0.34, 0.34), 0.72, "metal", r=0.013)
    for i in range(9):   # las fichas, a medio jugar
        ficha = (-0.2 + (i % 5) * 0.06, 0.751, -0.06 + (i // 5) * 0.14)
        caja(g, ficha, (0.025, 0.012, 0.05), "loza", bisel=0.003, rot=None if i % 3 else girar_y(math.pi / 2))
        esfera(g, (ficha[0], 0.758, ficha[2]), 0.004, col((0.15, 0.15, 0.16)))
    for x in (-0.5, 0.5):
        otro(g, taburete, en=(x, 0, 0.1 * (1 if x > 0 else -1)))


def mesita_revistas(g):
    caja(g, (0, 0.45, 0), (0.7, 0.04, 0.5), "madera", bisel=0.01)
    patas(g, (-0.3, 0.3), (-0.2, 0.2), 0.43, "madera", r=0.016, r2=0.022)
    colores = ["celeste", col((0.75, 0.42, 0.35)), "loza"]
    for i in range(3):
        caja(g, (-0.1 + i * 0.04, 0.477 + i * 0.012, 0.0), (0.22, 0.012, 0.3), colores[i], rot=girar_y(0.25 * i))
    caja(g, (0.45, 0.06, 0.2), (0.4, 0.12, 0.4), "tela_verde", bisel=0.05, seg=4)            # un cojín en el piso


def estante_juegos(g):
    caja(g, (0, 0.45, -0.16), (0.8, 0.9, 0.03), "blanco", bisel=0.004)
    for x in (-0.385, 0.385):
        caja(g, (x, 0.45, 0), (0.03, 0.9, 0.34), "blanco", bisel=0.005)
    for y in (0.02, 0.45, 0.88):
        caja(g, (0, y, 0), (0.77, 0.025, 0.34), "blanco", bisel=0.004)
    colores = [(0.75, 0.42, 0.35), CELESTE, (0.85, 0.75, 0.35), (0.45, 0.6, 0.45)]
    for i in range(4):   # cajas de rompecabezas y juegos de mesa
        caja(g, (-0.17, 0.065 + i * 0.065, 0.02), (0.32, 0.06, 0.26), col(colores[i], 0.6), bisel=0.004,
             rot=girar_y(0.05 * ((i % 3) - 1)))
        caja(g, (0.18, 0.5 + i * 0.055, 0.02), (0.3, 0.05, 0.24), col(colores[(i + 2) % 4], 0.6), bisel=0.004,
             rot=girar_y(0.05 * ((i % 2) - 0.5)))


def canasto_mantas(g):
    cilindro(g, (-0.15, 0.225, 0.0), 0.2, 0.45, "mimbre", r2=0.22, lados=24)
    caja(g, (-0.15, 0.48, 0.0), (0.36, 0.12, 0.32), col((0.55, 0.42, 0.42), 0.95), bisel=0.045, seg=4, rot=girar_y(0.5))
    caja(g, (-0.02, 0.35, 0.12), (0.3, 0.35, 0.04), "tela_verde", bisel=0.015, rot=girar_z(0.6))
    otro(g, lampara_pie, en=(0.25, 0, -0.02))


# ------------------------------------------------------------------
# huéspedes (otra habitación)
# ------------------------------------------------------------------

def cama_sin_sabanas(g):
    caja(g, (0, 0.45, 0), (1.95, 0.05, 0.9), "metal", bisel=0.008)
    caja(g, (0, 0.55, 0), (1.9, 0.14, 0.86), col((0.66, 0.72, 0.76), 0.9), bisel=0.05, seg=4)   # el colchón pelado
    for k in range(5):
        esfera(g, (-0.7 + k * 0.35, 0.62, 0), 0.012, col((0.56, 0.62, 0.66), 0.9))                # los botones
    for x in (-0.92, 0.92):
        for z in (-0.4, 0.4):
            tubo(g, (x, 0.225, z), 0.45, "metal", r=0.02)
            rueda(g, (x, 0.03, z), 0.03)
    caja(g, (-0.98, 0.75, 0), (0.04, 0.6, 0.9), "metal_pintado", bisel=0.015)                # la cabecera
    for z in (-0.47, 0.47):
        tubo(g, (-0.2, 0.75, z), 1.0, "metal", eje="x", r=0.012)                            # las barandas
        for x in (-0.65, 0.25):
            tubo(g, (x, 0.65, z), 0.2, "metal", r=0.01)


def cama_huespedes(g):
    cama_casa(g)
    caja(g, (0.65, 0.66, 0.1), (0.5, 0.2, 0.32), col((0.24, 0.27, 0.32), 0.55), bisel=0.03, seg=3)   # una maleta
    tubo(g, (0.65, 0.77, 0.1), 0.14, "metal_oscuro", eje="x", r=0.01)


def maleta_abierta(g):
    maleta = col((0.24, 0.27, 0.32), 0.55)
    caja(g, (0, 0.07, 0), (0.42, 0.14, 0.6), maleta, bisel=0.025, seg=3)
    caja(g, (0, 0.33, -0.32), (0.42, 0.6, 0.04), maleta, bisel=0.015, rot=inclinar_x(-0.25))
    caja(g, (0, 0.15, 0.02), (0.36, 0.05, 0.5), "ropa", bisel=0.02, seg=3)
    caja(g, (0.05, 0.18, -0.05), (0.25, 0.04, 0.28), col((0.8, 0.78, 0.72), 0.95), bisel=0.015, rot=girar_y(0.2))


def tabla_planchar(g):
    caja(g, (0, 0.6, -0.15), (0.36, 1.2, 0.03), col((0.62, 0.66, 0.6), 0.95), bisel=0.012, rot=inclinar_x(-0.1))   # plegada contra la pared
    esfera(g, (0, 1.2, -0.21), 0.17, col((0.62, 0.66, 0.6), 0.95), escala=(1.05, 0.5, 0.09))       # la punta
    tubo(g, (0, 0.56, -0.12), 1.1, "metal", r=0.01)
    tubo(g, (0.08, 0.5, -0.11), 0.95, "metal", r=0.01, rot=girar_z(0.05))
    caja(g, (0.02, 0.09, 0.08), (0.4, 0.18, 0.34), "ropa", bisel=0.05, seg=4, rot=girar_y(0.3))     # ropa sin planchar


def biombo(g):
    tela = col((0.78, 0.86, 0.88), 0.9)
    for i in range(3):
        m = marco((-0.33 + i * 0.33, 0, 0.08 * (i % 2)), math.degrees(0.35 * (1 if i % 2 == 0 else -1)))
        caja(g, (0, 0.95, 0), (0.3, 1.35, 0.008), tela, m=m)
        for x in (-0.16, 0.16):
            tubo(g, (x, 0.83, 0), 1.65, "metal", r=0.011, m=m)
            esfera(g, colocar((x, 0.025, 0), m), 0.025, "metal_oscuro")
        for y in (0.27, 1.63):
            tubo(g, (0, y, 0), 0.32, "metal", eje="x", r=0.009, m=m)


def maquina_coser(g):
    crema = col((0.88, 0.86, 0.8), 0.35)
    caja(g, (0, 0.72, 0), (0.9, 0.04, 0.42), "madera", bisel=0.01)
    for x in (-0.4, 0.4):
        caja(g, (x, 0.35, 0), (0.04, 0.7, 0.38), "madera", bisel=0.006)
    tubo(g, (0, 0.12, 0), 0.76, "metal_oscuro", eje="x", r=0.012)
    caja(g, (0.0, 0.11, 0.05), (0.3, 0.03, 0.18), "metal_oscuro", bisel=0.006)               # el pedal
    caja(g, (0, 0.78, 0), (0.36, 0.08, 0.18), crema, bisel=0.02, seg=3)                      # la máquina
    caja(g, (0.14, 0.9, 0), (0.08, 0.2, 0.14), crema, bisel=0.025, seg=3)
    caja(g, (0.0, 1.02, 0), (0.34, 0.08, 0.13), crema, bisel=0.03, seg=3)
    caja(g, (-0.15, 0.92, 0), (0.04, 0.12, 0.05), crema, bisel=0.012)
    cilindro(g, (0.19, 1.0, 0), 0.05, 0.02, "metal", eje="x", lados=20)                      # la rueda
    cilindro(g, (0.05, 1.08, 0), 0.012, 0.04, col((0.6, 0.3, 0.3)), lados=10)                # el carretel
    caja(g, (-0.25, 0.745, 0.04), (0.3, 0.01, 0.3), "tela_cojin", rot=girar_y(0.3))


# ------------------------------------------------------------------
# los detalles: en la pared (miran a +z, desde la cara de la pared), en el
# techo y planos en el piso
# ------------------------------------------------------------------

def tubo_fluorescente(g):
    for x in (-0.5, 0.5):
        tubo(g, (x, 2.62, 0), 0.15, "metal", r=0.004)
    caja(g, (0, 2.53, 0), (1.2, 0.05, 0.16), "metal_pintado", bisel=0.008)
    cilindro(g, (0, 2.49, 0), 0.022, 1.12, col((0.96, 0.97, 0.98), 0.2), eje="x", lados=14)
    for x in (-0.57, 0.57):
        caja(g, (x, 2.49, 0), (0.03, 0.05, 0.05), "blanco", bisel=0.005)


material("pantalla", (0.9, 0.82, 0.66), rugosidad=0.95, doble=True)


def lampara_tela(g):
    tubo(g, (0, 2.42, 0), 0.55, "metal_oscuro", r=0.004)
    cilindro(g, (0, 2.68, 0), 0.05, 0.02, "metal_oscuro", lados=16)
    cilindro(g, (0, 2.05, 0), 0.22, 0.22, "pantalla", r2=0.2, lados=32, tapas=False)
    caja(g, (0, 2.06, 0), (0.06, 0.06, 0.06), col((0.98, 0.96, 0.9), 0.3), bisel=0.025)        # la bombilla


def franja_antideslizante(g):
    caja(g, (0, 0.003, 0), (0.8, 0.006, 0.5), col((0.45, 0.47, 0.5), 0.95), bisel=0.002)
    for z in (-0.2, 0.2):
        caja(g, (0, 0.0045, z), (0.8, 0.007, 0.04), col((0.85, 0.75, 0.3), 0.8))


def felpudo(g):
    caja(g, (0, 0.006, 0), (0.8, 0.012, 0.5), col((0.45, 0.36, 0.25), 0.95), bisel=0.005)
    caja(g, (0, 0.007, 0), (0.7, 0.013, 0.4), "mimbre")


def alcohol_gel(g):
    caja(g, (0.12, 1.15, 0.05), (0.12, 0.22, 0.1), "blanco", bisel=0.02, seg=3)
    caja(g, (0.12, 1.02, 0.08), (0.06, 0.03, 0.04), "metal", bisel=0.008)
    caja(g, (0.12, 1.2, 0.101), (0.07, 0.07, 0.002), "celeste")
    caja(g, (-0.1, 1.55, 0.005), (0.34, 0.24, 0.01), "loza", bisel=0.003)                    # el cartel
    caja(g, (-0.1, 1.645, 0.006), (0.34, 0.05, 0.012), "celeste")
    for i in range(3):
        caja(g, (-0.12, 1.57 - i * 0.04, 0.006), (0.24 - i * 0.05, 0.012, 0.012), "metal_oscuro")


def ganchos_bufanda(g):
    caja(g, (0, 1.6, 0.0125), (0.55, 0.08, 0.025), "madera", bisel=0.006)
    for x in (-0.18, 0.0, 0.18):
        tubo(g, (x, 1.6, 0.05), 0.06, "metal", eje="z", r=0.008)
        esfera(g, (x, 1.6, 0.08), 0.012, "metal")
    caja(g, (-0.18, 1.28, 0.06), (0.12, 0.65, 0.03), col((0.62, 0.3, 0.28), 0.95), bisel=0.01)   # la bufanda
    caja(g, (0.12, 1.36, 0.07), (0.3, 0.38, 0.06), "tela", bisel=0.025, seg=3)                    # la bolsa de tela
    tubo(g, (0.12, 1.55, 0.07), 0.2, "tela", r=0.008, rot=girar_z(0.3))


def pasamanos(g):
    cilindro(g, (0, 0.9, 0.07), 0.025, 2.7, "metal", eje="x", lados=16)
    for x in (-1.2, -0.4, 0.4, 1.2):
        tubo(g, (x, 0.9, 0.03), 0.06, "metal_oscuro", eje="z", r=0.012)
        cilindro(g, (x, 0.9, 0.005), 0.03, 0.01, "metal_oscuro", eje="z", lados=16)


def cuadros_paisaje(g):
    # paisajes de casa, sin soles, lunas, hojas ni gotas (las pistas del puzle 1)
    for i in range(2):
        x = -0.6 + i * 1.2
        caja(g, (x, 1.5, 0.012), (0.44, 0.34, 0.024), "madera", bisel=0.006)
        caja(g, (x, 1.56, 0.025), (0.38, 0.14, 0.004), col((0.62, 0.72, 0.78), 0.6))           # el cielo
        caja(g, (x, 1.43, 0.025), (0.38, 0.12, 0.004), col([(0.48, 0.56, 0.4), (0.56, 0.5, 0.42)][i], 0.6))
        caja(g, (x + 0.06, 1.48, 0.026), (0.2, 0.04, 0.004), col([(0.4, 0.48, 0.34), (0.48, 0.42, 0.36)][i], 0.6),
             rot=girar_z(0.1))                                                                    # una colina


def gabinetes_altos(g):
    caja(g, (0, 1.85, 0.175), (2.0, 0.7, 0.35), "blanco", bisel=0.008)
    for x in (-0.75, -0.25, 0.25, 0.75):
        caja(g, (x, 1.85, 0.351), (0.48, 0.66, 0.008), "blanco", bisel=0.003)
        caja(g, (x, 2.05, 0.357), (0.2, 0.06, 0.004), "celeste")                                 # los rótulos
        tubo(g, (x + 0.18 * (1 if x < 0 else -1), 1.62, 0.365), 0.1, "metal", r=0.006)


def repisa_frascos(g):
    caja(g, (0, 1.5, 0.125), (2.0, 0.03, 0.25), "madera", bisel=0.006)
    for x in (-0.8, 0.8):
        caja(g, (x, 1.45, 0.02), (0.03, 0.1, 0.04), "metal_oscuro")
    colores = [(0.74, 0.62, 0.48), (0.6, 0.35, 0.28), LOZA, (0.45, 0.55, 0.4)]
    for i in range(7):
        alto = 0.14 + 0.03 * (i % 3)
        cilindro(g, (-0.85 + i * 0.28, 1.515 + alto / 2, 0.12), 0.05, alto, "vidrio", lados=16)
        cilindro(g, (-0.85 + i * 0.28, 1.515 + alto * 0.35, 0.12), 0.045, alto * 0.7, col(colores[i % 4], 0.8), lados=16)
        cilindro(g, (-0.85 + i * 0.28, 1.52 + alto, 0.12), 0.052, 0.02, "metal", lados=16)       # la tapa
    cilindro(g, (0, 2.0, 0.12), 0.01, 1.6, "metal", eje="x", lados=10)   # más arriba que los frascos
    for x in (-0.5, 0.0, 0.5):   # ollas colgadas
        tubo(g, (x, 1.96, 0.12), 0.08, "metal", r=0.004)
        cilindro(g, (x, 1.86, 0.12), 0.1, 0.12, "metal_oscuro", lados=20)
        tubo(g, (x + 0.15, 1.9, 0.12), 0.12, "metal_oscuro", eje="x", r=0.008)


def toallas_guantes(g):
    caja(g, (0.15, 1.3, 0.06), (0.3, 0.36, 0.12), "blanco", bisel=0.015)
    caja(g, (0.15, 1.13, 0.12), (0.18, 0.04, 0.02), "loza", bisel=0.008)                       # la toalla que asoma
    caja(g, (-0.2, 0.95, 0.06), (0.26, 0.01, 0.12), "metal")
    caja(g, (-0.2, 1.01, 0.06), (0.24, 0.12, 0.1), "celeste", bisel=0.008)                     # la caja de guantes
    caja(g, (-0.2, 1.07, 0.06), (0.12, 0.006, 0.05), col((0.95, 0.95, 0.95), 0.9), bisel=0.002)


def repasadores(g):
    cilindro(g, (0, 1.2, 0.05), 0.01, 0.6, "metal", eje="x", lados=10)
    for x in (-0.3, 0.3):
        tubo(g, (x, 1.2, 0.025), 0.05, "metal", eje="z", r=0.008)
    for i in range(2):
        caja(g, (-0.15 + i * 0.25, 1.04, 0.055), (0.2, 0.33, 0.012), col([(0.75, 0.42, 0.35), LOZA][i], 0.95), bisel=0.004)
        cilindro(g, (-0.15 + i * 0.25, 1.2, 0.055), 0.016, 0.2, col([(0.75, 0.42, 0.35), LOZA][i], 0.95), eje="x", lados=10)
    tubo(g, (0.3, 1.55, 0.025), 0.05, "metal", eje="z", r=0.01)
    caja(g, (0.3, 1.24, 0.05), (0.3, 0.6, 0.02), "tela_verde", bisel=0.008)                    # el delantal


def barra_jabon(g):
    cilindro(g, (-0.1, 0.9, 0.07), 0.02, 0.6, "metal", eje="x", lados=14)
    for x in (-0.38, 0.18):
        tubo(g, (x, 0.9, 0.035), 0.07, "metal_oscuro", eje="z", r=0.014)
    caja(g, (0.35, 1.2, 0.045), (0.1, 0.18, 0.09), "blanco", bisel=0.02, seg=3)               # el jabón
    caja(g, (0.35, 1.09, 0.07), (0.04, 0.02, 0.03), "metal")


def toallero(g):
    cilindro(g, (0, 1.2, 0.07), 0.012, 0.6, "metal", eje="x", lados=12)
    for x in (-0.3, 0.3):
        tubo(g, (x, 1.2, 0.035), 0.07, "metal", eje="z", r=0.01)
    caja(g, (0.02, 1.0, 0.08), (0.42, 0.42, 0.025), col((0.5, 0.62, 0.66), 0.95), bisel=0.01)
    cilindro(g, (0.02, 1.2, 0.07), 0.022, 0.42, col((0.5, 0.62, 0.66), 0.95), eje="x", lados=12)


def alfombrita(g):
    caja(g, (0, 0.006, 0), (0.7, 0.012, 0.45), col((0.55, 0.65, 0.62), 0.95), bisel=0.005)


def negatoscopio(g):
    caja(g, (0, 1.55, 0.04), (0.8, 0.55, 0.08), "blanco", bisel=0.012)
    caja(g, (0, 1.57, 0.081), (0.7, 0.42, 0.004), col((0.72, 0.76, 0.78), 0.2))               # el vidrio, apagado
    caja(g, (0, 1.57, 0.084), (0.006, 0.42, 0.004), "metal_oscuro")
    for x in (-0.3, 0.3):
        caja(g, (x, 1.79, 0.084), (0.06, 0.02, 0.006), "metal")                                 # las pinzas
    cilindro(g, (0.33, 1.32, 0.085), 0.012, 0.01, col((0.4, 0.6, 0.4), 0.3), eje="z", lados=12)


def repisa_libros(g):
    caja(g, (0, 1.55, 0.11), (1.0, 0.03, 0.22), "madera", bisel=0.006)
    for x in (-0.4, 0.4):
        caja(g, (x, 1.5, 0.02), (0.03, 0.08, 0.04), "metal_oscuro")
    for i in range(8):
        alto = 0.2 + 0.04 * ((i * 5) % 3)
        caja(g, (-0.4 + i * 0.06, 1.565 + alto / 2, 0.1), (0.05, alto, 0.17), col(LIBROS[i % 4], 0.8), bisel=0.004)
    cilindro(g, (0.35, 1.62, 0.1), 0.04, 0.11, col((0.3, 0.38, 0.5), 0.5), lados=14)          # el vaso de lápices
    for x in (0.33, 0.36):
        tubo(g, (x, 1.7, 0.1), 0.16, col((0.85, 0.75, 0.3), 0.6), r=0.004)


def panel_cabecera(g):
    caja(g, (0, 1.45, 0.035), (0.55, 0.2, 0.07), "blanco", bisel=0.012)
    cilindro(g, (-0.15, 1.42, 0.09), 0.03, 0.06, col((0.45, 0.62, 0.45), 0.4), eje="z", lados=14)   # la toma de oxígeno
    for x in (0.08, 0.2):
        caja(g, (x, 1.45, 0.073), (0.08, 0.08, 0.012), "metal", bisel=0.004)
        caja(g, (x, 1.45, 0.08), (0.03, 0.02, 0.006), "metal_oscuro")
    caja(g, (0, 1.62, 0.04), (0.14, 0.05, 0.08), col((0.95, 0.95, 0.9), 0.3), bisel=0.012)   # la luz de cabecera


def repisa_radio(g):
    caja(g, (0, 1.3, 0.11), (0.55, 0.03, 0.22), "madera", bisel=0.006)
    caja(g, (-0.05, 1.4, 0.09), (0.3, 0.17, 0.12), "madera_oscura", bisel=0.015)              # la radio
    caja(g, (-0.1, 1.4, 0.151), (0.12, 0.1, 0.004), "mimbre")
    for x in (0.05, 0.08):
        cilindro(g, (x, 1.42, 0.155), 0.015, 0.015, "metal_oscuro", eje="z", lados=14)
    tubo(g, (0.05, 1.6, 0.06), 0.3, "metal", r=0.003, rot=girar_z(-0.4))


def alfombra(g):
    caja(g, (0, 0.006, 0), (1.4, 0.012, 0.7), col((0.5, 0.36, 0.34), 0.95), bisel=0.005)
    caja(g, (0, 0.007, 0), (1.25, 0.013, 0.55), col((0.6, 0.46, 0.4), 0.95), bisel=0.005)
    caja(g, (0, 0.0075, 0), (0.6, 0.014, 0.25), col((0.5, 0.36, 0.34), 0.95), bisel=0.005)


def cartel_espera(g):
    caja(g, (0, 2.05, 0.01), (0.9, 0.28, 0.02), "blanco", bisel=0.004)                       # «Sala de espera»
    caja(g, (0, 2.155, 0.021), (0.9, 0.07, 0.004), "celeste")
    caja(g, (0, 2.02, 0.021), (0.6, 0.035, 0.004), "metal_oscuro")
    caja(g, (0, 1.7, 0.01), (0.42, 0.16, 0.02), "loza", bisel=0.004)                         # «Silencio, por favor»
    caja(g, (0, 1.7, 0.021), (0.3, 0.025, 0.004), "metal_oscuro")


def ganchos_paraguas(g):
    caja(g, (0, 1.6, 0.0125), (0.7, 0.08, 0.025), "madera", bisel=0.006)
    for x in (-0.25, 0.0, 0.25):
        tubo(g, (x, 1.6, 0.05), 0.06, "metal", eje="z", r=0.008)
    negro = col((0.2, 0.22, 0.28), 0.6)
    cilindro(g, (-0.25, 1.15, 0.07), 0.045, 0.75, negro, r2=0.02, lados=12)                   # el paraguas
    tubo(g, (-0.25, 1.56, 0.07), 0.1, "madera_oscura", r=0.008)
    caja(g, (0.12, 1.3, 0.1), (0.3, 0.42, 0.16), col((0.42, 0.36, 0.34), 0.9), bisel=0.05, seg=4)   # la mochila
    caja(g, (0.12, 1.22, 0.185), (0.22, 0.16, 0.03), col((0.38, 0.32, 0.3), 0.9), bisel=0.012)


# ------------------------------------------------------------------
# los objetos (modelos/objetos.glb): lo que se mira con E y lo que se toma.
# Cada uno con el mismo origen y las mismas medidas que tenía con cajas.
# ------------------------------------------------------------------

def cama_hospital(g):
    # la cama del dormitorio (acto_1_objetos.gd): 2 m a lo largo de x, la cabecera al oeste
    caja(g, (0, 0.45, 0), (1.95, 0.06, 0.9), "metal", bisel=0.01)                            # el somier
    for z in (-0.44, 0.44):
        tubo(g, (0, 0.45, z), 1.95, "metal", eje="x", r=0.018)
    caja(g, (0.02, 0.55, 0), (1.88, 0.14, 0.86), col((0.95, 0.95, 0.93), 0.9), bisel=0.05, seg=4)   # colchón y sábanas
    caja(g, (0.45, 0.625, 0), (0.9, 0.02, 0.88), col((0.88, 0.9, 0.92), 0.9), bisel=0.008)   # la sábana doblada
    caja(g, (-0.7, 0.67, 0), (0.38, 0.1, 0.58), col((0.98, 0.98, 0.97), 0.9), bisel=0.045, seg=4)   # la almohada
    caja(g, (-0.97, 0.62, 0), (0.04, 0.6, 0.86), "metal_pintado", bisel=0.012)               # la cabecera
    for z in (-0.44, 0.44):
        tubo(g, (-0.97, 0.5, z), 1.0, "metal", r=0.02)
        tubo(g, (0.96, 0.4, z), 0.8, "metal", r=0.018)
    tubo(g, (-0.97, 1.0, 0), 0.9, "metal", eje="z", r=0.02)
    tubo(g, (0.96, 0.8, 0), 0.9, "metal", eje="z", r=0.018)
    for x in (-0.9, 0.9):
        for z in (-0.4, 0.4):
            tubo(g, (x, 0.24, z), 0.4, "metal", r=0.018)
            rueda(g, (x, 0.03, z), 0.03)


def escritorio(g):
    caja(g, (0, 0.74, 0), (1.4, 0.04, 0.6), col((0.5, 0.42, 0.34), 0.6), bisel=0.008)
    for x in (-0.65, 0.65):
        caja(g, (x, 0.36, 0), (0.05, 0.72, 0.55), col((0.45, 0.38, 0.3), 0.6), bisel=0.006)
    caja(g, (0, 0.55, -0.26), (1.25, 0.3, 0.02), col((0.45, 0.38, 0.3), 0.6), bisel=0.004)    # el fondo
    papel = col((0.94, 0.93, 0.88), 0.9)
    for i in range(10):   # hojas y sobres desordenados
        caja(g, (-0.5 + i * 0.105, 0.763 + (i % 4) * 0.002, -0.12 + (i % 3) * 0.1), (0.21, 0.003, 0.28), papel,
             rot=girar_y(0.35 * ((i % 3) - 1) + i * 0.07))
    colores = [(0.45, 0.2, 0.18), (0.2, 0.3, 0.42), (0.3, 0.38, 0.25), (0.55, 0.48, 0.3)]
    for i in range(4):    # dos pilas de libros, una a cada lado
        caja(g, (-0.52, 0.785 + i * 0.05, -0.15), (0.26, 0.048, 0.19), col(colores[i], 0.7), bisel=0.005,
             rot=girar_y(0.15 * (i % 2) - 0.05))
        caja(g, (-0.52 + 0.004, 0.785 + i * 0.05, -0.15), (0.255, 0.04, 0.186), papel, rot=girar_y(0.15 * (i % 2) - 0.05))
    for i in range(3):
        caja(g, (0.5, 0.78 + i * 0.04, -0.18), (0.22, 0.038, 0.16), col(colores[(i + 2) % 4], 0.7), bisel=0.005,
             rot=girar_y(-0.2 + 0.12 * i))
    for lado in (-1, 1):  # un libro abierto
        m = marco((0.32, 0.765, 0.12), math.degrees(0.25))
        caja(g, (lado * 0.085, 0.008, 0), (0.17, 0.016, 0.22), papel, bisel=0.003, m=m, rot=girar_z(-lado * 0.06))
    caja(g, (0.32, 0.762, 0.12), (0.35, 0.006, 0.23), col(colores[1], 0.7), rot=girar_y(0.25))


def batas(g):
    tubo(g, (-0.1, 1.75, 0), 0.95, "metal", eje="z", r=0.014)
    tela = col((0.78, 0.84, 0.88), 0.95)
    for i in range(4):
        z = -0.33 + i * 0.22
        tubo(g, (-0.1, 1.7, z), 0.08, "metal_oscuro", r=0.005)                                # el gancho
        caja(g, (-0.03, 1.62, z), (0.04, 0.03, 0.2), "metal_oscuro", bisel=0.01)
        caja(g, (0, 1.2, z), (0.1, 0.82, 0.19), tela, bisel=0.035, seg=3)                     # la bata
        caja(g, (0, 1.58, z), (0.08, 0.1, 0.22), tela, bisel=0.03, seg=3)                     # los hombros
        caja(g, (0.052, 1.45, z), (0.004, 0.08, 0.008), col((0.6, 0.7, 0.78)))                # las cintas


def taza_vieja(g):
    # una mesita con la taza de café viejo
    caja(g, (0, 0.585, 0), (0.6, 0.03, 0.4), col((0.5, 0.42, 0.34), 0.6), bisel=0.008)
    for x in (-0.27, 0.27):
        for z in (-0.17, 0.17):
            cilindro(g, (x, 0.285, z), 0.012, 0.57, col((0.45, 0.38, 0.3), 0.6), r2=0.017, lados=10)
    taza = col((0.86, 0.84, 0.78), 0.3)
    if "taza_hueca" not in MATS:                                                               # se ve por dentro y por fuera
        material("taza_hueca", (0.86, 0.84, 0.78), rugosidad=0.3, doble=True)
    cilindro(g, (0.05, 0.65, 0.02), 0.038, 0.1, "taza_hueca", r2=0.045, lados=24, tapas=False)   # hueca, abierta arriba
    cilindro(g, (0.05, 0.601, 0.02), 0.038, 0.002, taza, lados=24)                           # el fondo
    cilindro(g, (0.05, 0.685, 0.02), 0.0435, 0.002, col((0.25, 0.16, 0.1), 0.2), lados=24)  # el café, más abajo del borde
    for k in range(13):                                                                        # el asa, en arco
        a = math.pi * (k / 12.0 - 0.5)
        cilindro(g, (0.093 + 0.022 * math.cos(a), 0.652 + 0.022 * math.sin(a), 0.02), 0.0065, 0.008, taza,
                 lados=10, tapas=False, rot=girar_z(a))


def planta_marchita(g):
    barro = col((0.55, 0.35, 0.26), 0.85)
    cilindro(g, (0, 0.15, 0), 0.12, 0.3, barro, r2=0.155, lados=24)                         # la maceta
    cilindro(g, (0, 0.305, 0), 0.165, 0.03, barro, lados=24)                                 # el borde
    cilindro(g, (0, 0.3, 0), 0.15, 0.012, col((0.5, 0.42, 0.33), 0.95), lados=24)           # tierra seca
    for k in range(3):                                                                         # grietas
        caja(g, (0.03 * k - 0.03, 0.307, 0.02 * k), (0.1, 0.002, 0.004), col((0.38, 0.3, 0.22)), rot=girar_y(k * 1.1))
    hoja = col((0.55, 0.45, 0.25), 0.9)
    for i in range(6):   # hojas secas, caídas hacia afuera
        giro = i * math.tau / 6.0
        esfera(g, (math.sin(giro) * 0.1, 0.38, math.cos(giro) * 0.1), 0.15, hoja, escala=(0.22, 1.0, 0.05),
               rot=girar_y(giro) @ inclinar_x(1.0 + 0.15 * (i % 2)), seg=10)
    cilindro(g, (0, 0.42, 0), 0.008, 0.25, col((0.45, 0.38, 0.22), 0.9), r2=0.004, lados=8)   # el tallo
    esfera(g, (0.28, 0.004, 0.1), 0.06, hoja, escala=(0.5, 0.05, 1.0), rot=girar_y(0.7), seg=10)   # una hoja en el piso


def foto(g):
    # personas que no se distinguen: manchas de colores suaves, sin caras
    caja(g, (0, 0.23, 0), (0.62, 0.46, 0.025), "madera_oscura", bisel=0.008)
    caja(g, (0, 0.23, 0.012), (0.56, 0.4, 0.004), col((0.92, 0.9, 0.85), 0.8))               # el paspartú
    caja(g, (0, 0.23, 0.014), (0.5, 0.34, 0.004), col((0.78, 0.74, 0.66), 0.6))
    colores = [(0.6, 0.5, 0.48), (0.52, 0.56, 0.62), (0.62, 0.58, 0.46), (0.5, 0.58, 0.5), (0.6, 0.52, 0.56)]
    for i in range(5):
        x = -0.2 + i * 0.1
        esfera(g, (x, 0.12, 0.017), 0.07, col(colores[i], 0.8), escala=(0.55, 1.0, 0.03), seg=14)   # el cuerpo
        esfera(g, (x, 0.215, 0.017), 0.025, col((0.72, 0.64, 0.58), 0.8), escala=(1.0, 1.15, 0.12), seg=14)   # sin cara
    caja(g, (0, 0.23, 0.0175), (0.5, 0.34, 0.001), "vidrio")


def mesa_cocina(g):
    # la mesa de la cocina, donde se acumulan los platos (la parte de arriba a 0.76 m)
    caja(g, (0, 0.74, 0), (1.2, 0.04, 0.8), col((0.5, 0.42, 0.34), 0.6), bisel=0.01)
    caja(g, (0, 0.69, 0), (1.08, 0.06, 0.68), "metal_oscuro", bisel=0.004)
    for x in (-0.55, 0.55):
        for z in (-0.35, 0.35):
            tubo(g, (x, 0.36, z), 0.72, "metal", r=0.018)
            cilindro(g, (x, 0.008, z), 0.022, 0.016, col((0.2, 0.2, 0.22)), lados=10)


def llave(g, color):
    metal = col(color, 0.35, 0.8)
    for k in range(14):                                                                        # el aro
        a = k * math.tau / 14
        tubo(g, (-0.04 + 0.0185 * math.cos(a), 0.005, 0.0185 * math.sin(a)), 0.0095, metal, eje="x", r=0.0045,
             rot=girar_y(-a + math.pi / 2))
    caja(g, (0.02, 0.005, 0), (0.07, 0.006, 0.012), metal, bisel=0.0015)
    for k, (x, largo) in enumerate(((0.038, 0.02), (0.048, 0.014), (0.056, 0.018))):          # los dientes
        caja(g, (x, 0.005, 0.006 + largo / 2), (0.006, 0.006, largo), metal, bisel=0.001)
    cilindro(g, (-0.012, 0.005, 0), 0.008, 0.007, metal, lados=12)


def llave_dorada(g):
    llave(g, (0.8, 0.66, 0.3))


def llave_sala(g):
    llave(g, (0.62, 0.62, 0.66))


def llave_tv(g):
    llave(g, (0.66, 0.5, 0.38))   # de bronce, más oscura


def gancho(g):
    # un gancho de ropa de alambre, en el plano YZ (de lado mira hacia X)
    alambre = col((0.2, 0.2, 0.22), 0.5, 0.6)
    tubo(g, (0, -0.1, 0), 0.36, alambre, eje="z", r=0.004)
    for lado in (-1, 1):
        tubo(g, (0, -0.035, lado * 0.09), 0.21, alambre, eje="z", r=0.004, rot=inclinar_x(lado * 0.66))
    tubo(g, (0, 0.0525, 0), 0.045, alambre, r=0.004)
    for k in range(7):                                                                         # la curva de arriba
        a = math.pi * k / 6
        tubo(g, (0, 0.075 + 0.016 * math.sin(a), -0.016 + 0.016 * math.cos(a)), 0.01, alambre, r=0.004,
             rot=inclinar_x(-a))


def celular(g):
    # el cuerpo del celular, de pantalla para arriba (la pantalla la pone el código)
    caja(g, (0, 0.0045, 0), (0.075, 0.009, 0.155), col((0.05, 0.05, 0.06), 0.3), bisel=0.004, seg=3)
    caja(g, (0, 0.0089, 0), (0.07, 0.0004, 0.15), col((0.02, 0.02, 0.03), 0.1), bisel=0.0002)   # el vidrio
    for z, largo in ((-0.03, 0.025), (0.0, 0.015)):                                           # los botones
        caja(g, (0.038, 0.0045, z), (0.002, 0.003, largo), col((0.1, 0.1, 0.11), 0.4), bisel=0.0008)


def silla_celular(g):
    # la silla del cuarto vacío: el respaldo hacia +z
    otro(g, silla_madera, giro=180)


# ------------------------------------------------------------------
# los objetos, parte 2 (05/11/2026): platos, cartas, el candado, las rejillas,
# el cuarto de TV, el recuerdo, los detalles del hogar y el cuadro que cambia
# de lugar. Mismo origen y mismas medidas que sus cajas en cada script.
# ------------------------------------------------------------------

def torno(g, c, perfil, mat, lados=24, liso=True):
    """Una pieza redonda: el perfil (radio, alto) gira alrededor del eje y."""
    bm = bmesh.new()
    anillos = []
    for r, y in perfil:
        if r < 1e-5:
            anillos.append([bm.verts.new((0.0, y, 0.0))])
        else:
            anillos.append([bm.verts.new((r * math.cos(math.tau * k / lados), y, r * math.sin(math.tau * k / lados)))
                            for k in range(lados)])
    for a, b in zip(anillos, anillos[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        for k in range(lados):
            k2 = (k + 1) % lados
            if len(a) == 1:
                bm.faces.new((a[0], b[k2], b[k]))
            elif len(b) == 1:
                bm.faces.new((a[k], a[k2], b[0]))
            else:
                bm.faces.new((a[k], a[k2], b[k2], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return pieza(bm, mat, g, c, liso=liso)


def plato(g):
    # un plato hondo de loza; el color lo pone capa_real.gd (más amarillento si es viejo)
    torno(g, (0, 0, 0), [(0, 0.0), (0.038, 0.0), (0.042, 0.002), (0.046, 0.004), (0.06, 0.012), (0.063, 0.014),
                         (0.062, 0.0152), (0.058, 0.0135), (0.046, 0.0065), (0.04, 0.0055), (0, 0.0055)],
          col(LOZA, 0.25), lados=32)


def carta(g):
    papel = col((0.9, 0.87, 0.78), 0.85)
    caja(g, (0, 0, 0), (0.16, 0.003, 0.11), papel, bisel=0.001)
    pliegue = col((0.8, 0.77, 0.68), 0.85)
    for lado in (-1, 1):   # la solapa del sobre, en V
        caja(g, (0.04 * lado, 0.0017, -0.022), (0.094, 0.0004, 0.0025), pliegue, rot=girar_y(0.6 * lado))
    caja(g, (0.055, 0.002, -0.03), (0.025, 0.001, 0.02), col((0.45, 0.25, 0.25), 0.7))          # el sello
    caja(g, (0.055, 0.0026, -0.03), (0.018, 0.0004, 0.013), col((0.62, 0.42, 0.38), 0.7))
    tinta = col((0.35, 0.35, 0.4), 0.8)
    for i, largo in enumerate((0.07, 0.06, 0.045)):   # la dirección
        caja(g, (-0.01 - (0.07 - largo) / 2, 0.002, 0.01 + i * 0.012), (largo, 0.0006, 0.004), tinta)


def olla(g):
    # el origen en el centro (como el cilindro que reemplaza)
    metal = col((0.42, 0.43, 0.45), 0.4, 0.7)
    torno(g, (0, -0.07, 0), [(0, 0.0), (0.112, 0.0), (0.12, 0.006), (0.125, 0.02), (0.13, 0.12), (0.134, 0.124),
                             (0.13, 0.127), (0.124, 0.124), (0.124, 0.02), (0, 0.02)], metal, lados=32)
    torno(g, (0, 0.055, 0), [(0.132, 0.0), (0.12, 0.008), (0.06, 0.018), (0.0, 0.02)], metal, lados=32)   # la tapa
    cilindro(g, (0, 0.082, 0), 0.018, 0.016, col((0.15, 0.15, 0.16), 0.6), lados=16)           # la perilla
    for lado in (-1, 1):
        caja(g, (0.15 * lado, 0.035, 0), (0.04, 0.014, 0.05), col((0.15, 0.15, 0.16), 0.6), bisel=0.005)


def taza_sucia(g):
    # el origen en el centro (como el cilindro que reemplaza)
    if "taza_sucia" not in MATS:
        material("taza_sucia", (0.7, 0.68, 0.62), rugosidad=0.35, doble=True)
    torno(g, (0, -0.045, 0), [(0, 0.0), (0.034, 0.0), (0.036, 0.004), (0.04, 0.09), (0.037, 0.09), (0.033, 0.006),
                              (0, 0.006)], "taza_sucia", lados=24)
    cilindro(g, (0, -0.03, 0), 0.032, 0.002, col((0.32, 0.22, 0.14), 0.3), lados=20)          # el resto de café seco
    for k in range(11):
        a = math.pi * (k / 10.0 - 0.5)
        cilindro(g, (0.045 + 0.018 * math.cos(a), 0.02 * math.sin(a), 0), 0.006, 0.007, "taza_sucia",
                 lados=8, tapas=False, rot=girar_z(a))


def teclado(g):
    # la cajita de los códigos (puzles 1, 3 y 6), mira hacia +z
    caja(g, (0, 0, -0.012), (0.17, 0.23, 0.008), col((0.55, 0.56, 0.58), 0.4, 0.6), bisel=0.003)   # la placa en la pared
    caja(g, (0, 0, 0), (0.14, 0.2, 0.03), col((0.25, 0.27, 0.3), 0.45, 0.3), bisel=0.008)
    caja(g, (0, 0.075, 0.0152), (0.11, 0.032, 0.002), col((0.1, 0.12, 0.13), 0.2))                 # donde va el cartel
    tecla = col((0.8, 0.8, 0.78), 0.5)
    for i in range(12):
        caja(g, (-0.038 + 0.038 * (i % 3), 0.03 - 0.035 * (i // 3), 0.017), (0.03, 0.025, 0.008), tecla, bisel=0.003)
    for x in (-0.072, 0.072):   # los tornillos
        for y in (-0.105, 0.105):
            cilindro(g, (x, y, -0.007), 0.004, 0.003, "metal", eje="z", lados=10)


def rejilla(g):
    # la rejilla suelta del ducto (puzle 3), mira hacia +z; le falta un tornillo
    caja(g, (0, 0, 0.004), (0.4, 0.24, 0.008), col((0.06, 0.06, 0.07), 0.9))                         # el hueco oscuro
    marco = col((0.72, 0.73, 0.74), 0.45, 0.4)
    caja(g, (0, 0.118, 0.016), (0.42, 0.024, 0.016), marco, bisel=0.003)
    caja(g, (0, -0.118, 0.016), (0.42, 0.024, 0.016), marco, bisel=0.003)
    caja(g, (0.198, 0, 0.016), (0.024, 0.26, 0.016), marco, bisel=0.003)
    caja(g, (-0.198, 0, 0.016), (0.024, 0.26, 0.016), marco, bisel=0.003)
    for i in range(6):   # las tablillas, inclinadas
        caja(g, (0, -0.095 + i * 0.038, 0.016), (0.372, 0.03, 0.003), marco, rot=inclinar_x(-0.7))
    for x, y in ((-0.198, 0.118), (0.198, 0.118), (-0.198, -0.118)):
        cilindro(g, (x, y, 0.025), 0.005, 0.003, "metal_oscuro", eje="z", lados=10)
    cilindro(g, (0.198, -0.118, 0.025), 0.003, 0.003, col((0.05, 0.05, 0.05)), eje="z", lados=8)  # el agujero vacío


# --- el cuarto de TV ---

material("tela_sofa_tv", tex=tex_tela("objeto_tela_sofa_tv", (0.42, 0.44, 0.47)), escala=0.8, rugosidad=0.95)
material("cobija_tv", tex=tex_tela("objeto_cobija_tv", (0.38, 0.47, 0.4), trama=60, fuerza=0.25), escala=0.6,
         rugosidad=0.95)
MATS["cobija_tv_doble"] = MATS["cobija_tv"].copy()   # la misma tela, vista de los dos lados
MATS["cobija_tv_doble"].use_backface_culling = False
MATS["cobija_tv_doble"].name = "cobija_tv_doble"
ESCALA["cobija_tv_doble"] = 0.6


def sofa_tv(g):
    # contra la pared norte, mirando a la tele: el respaldo hacia -z
    tela = "tela_sofa_tv"
    caja(g, (0, 0.13, 0), (1.96, 0.2, 0.8), tela, bisel=0.02)                                        # la base
    for x in (-0.42, 0.42):
        caja(g, (x, 0.32, 0.06), (0.82, 0.16, 0.66), tela, bisel=0.05, seg=3)                       # el asiento
        caja(g, (x, 0.62, -0.3), (0.82, 0.42, 0.2), tela, bisel=0.06, seg=3, rot=inclinar_x(-0.12))   # el respaldo
    for x in (-0.92, 0.92):
        caja(g, (x, 0.4, 0), (0.17, 0.34, 0.85), tela, bisel=0.06, seg=3)                            # los brazos
    for x in (-0.9, 0.9):
        for z in (-0.34, 0.34):
            cilindro(g, (x, 0.02, z), 0.02, 0.04, "madera_oscura", lados=10)
    # la cobija: una tela arrugada sobre el asiento, que cae por delante
    verts, caras = [], []
    filas, cols = 14, 22
    for i in range(filas + 1):
        v = i / filas                                   # de atrás (0) hacia adelante (1)
        for j in range(cols + 1):
            u = j / cols
            x = -0.45 + 1.25 * u
            z = -0.2 + 0.62 * v
            y = 0.445 + 0.025 * math.sin(u * 17.0 + v * 3.0) * math.cos(v * 9.0 + u * 4.0)
            y += 0.11 * math.exp(-((x - 0.5) ** 2 + (z - 0.08) ** 2) / 0.03)   # un bulto, donde quedó amontonada
            if v > 0.75:                                # cae por el borde del asiento
                caida = (v - 0.75) / 0.25
                z = -0.2 + 0.62 * 0.75 + 0.06 * caida
                y -= 0.22 * caida * (0.6 + 0.4 * math.sin(u * 9.0))
            verts.append((x, y, z))
    for i in range(filas):
        for j in range(cols):
            a = i * (cols + 1) + j
            caras.append((a, a + 1, a + cols + 2, a + cols + 1))
    malla(g, verts, caras, "cobija_tv_doble", liso=True)
    # la almohada, en un brazo
    caja(g, (-0.6, 0.5, -0.08), (0.5, 0.14, 0.34), col((0.88, 0.87, 0.84), 0.95), bisel=0.06, seg=4,
         rot=girar_y(0.2) @ girar_z(-0.3))


def mueble_tele(g):
    # un mueble bajo de madera debajo de la tele; el frente hacia -z (hacia el cuarto)
    caja(g, (0, 0.27, 0), (1.4, 0.42, 0.4), "madera", bisel=0.008)
    caja(g, (0, 0.495, 0), (1.42, 0.03, 0.42), "madera", bisel=0.006)
    for x in (-0.35, 0.35):
        caja(g, (x, 0.27, -0.2), (0.66, 0.36, 0.01), "madera_oscura", bisel=0.003)                     # las puertas
        caja(g, (x + (0.25 if x < 0 else -0.25), 0.3, -0.21), (0.012, 0.08, 0.012), "metal", bisel=0.003)
    for x in (-0.64, 0.64):
        for z in (-0.16, 0.16):
            cilindro(g, (x, 0.03, z), 0.018, 0.06, "metal_oscuro", lados=10)


def marco_tele(g):
    # el marco negro alrededor de la pantalla (pantalla_tv); la pared queda hacia +z
    negro = col((0.06, 0.06, 0.07), 0.35)
    caja(g, (0, 0.33, 0), (1.04, 0.04, 0.05), negro, bisel=0.008)
    caja(g, (0, -0.34, 0), (1.04, 0.06, 0.05), negro, bisel=0.008)
    for x in (-0.5, 0.5):
        caja(g, (x, 0, 0), (0.04, 0.7, 0.05), negro, bisel=0.008)
    caja(g, (0, 0, 0.036), (0.94, 0.62, 0.024), negro, bisel=0.01)                                     # la espalda
    caja(g, (0, 0, 0.065), (0.3, 0.2, 0.04), "metal_oscuro")                                           # el soporte
    cilindro(g, (0.42, -0.34, -0.026), 0.004, 0.002, col((0.3, 0.35, 0.4), 0.3), eje="z", lados=8)    # la lucecita, apagada


def libros_tv(g):
    colores = [(0.55, 0.3, 0.28), (0.3, 0.38, 0.5), (0.62, 0.55, 0.38), (0.35, 0.45, 0.36), (0.5, 0.48, 0.45)]
    hojas = col((0.9, 0.87, 0.78), 0.9)
    for pila in range(3):
        alto = 0.0
        for i in range(4 + pila):
            grosor = 0.035 + 0.01 * ((i + pila) % 3)
            c = (-0.27 + pila * 0.27, alto + grosor / 2.0, 0.02 * (i % 2))
            giro = girar_y(0.12 * ((i + pila) % 3) - 0.1)
            tapa = col(colores[(i + pila) % len(colores)], 0.7)
            caja(g, (0, 0, 0), (0.24, grosor, 0.17), tapa, bisel=0.002, m=(Vector(c), 0.0, giro))
            # las hojas, un poco afuera del lomo por el frente
            caja(g, (0.004, 0, 0), (0.236, grosor - 0.006, 0.172), hojas, m=(Vector(c), 0.0, giro))
            alto += grosor


def enchufe(g):
    # en la pared este del cuarto: el frente hacia -x
    caja(g, (0, 0, 0), (0.015, 0.11, 0.07), col((0.93, 0.93, 0.91), 0.4), bisel=0.004)
    for y in (0.025, -0.025):
        cilindro(g, (-0.0072, y, 0), 0.016, 0.002, col((0.86, 0.86, 0.84), 0.4), eje="x", lados=20)
        for z in (-0.006, 0.006):
            cilindro(g, (-0.0082, y, z), 0.0025, 0.002, col((0.1, 0.1, 0.1)), eje="x", lados=8)


# --- el recuerdo ---

def silla_abrigo(g):
    # la silla del comedor con el abrigo colgado del respaldo (hacia -z)
    otro(g, silla_madera)
    abrigo = col((0.32, 0.36, 0.42), 0.9)
    esfera(g, (0, 0.8, -0.2), 0.2, abrigo, escala=(1.2, 0.35, 0.35), seg=16)                          # sobre el respaldo
    caja(g, (0, 0.6, -0.235), (0.44, 0.42, 0.035), abrigo, bisel=0.015, rot=inclinar_x(0.06))          # cae por detrás
    caja(g, (0, 0.66, -0.165), (0.4, 0.3, 0.03), abrigo, bisel=0.012)                                   # y por delante
    for x in (-0.24, 0.24):
        caja(g, (x, 0.55, -0.21), (0.08, 0.38, 0.07), abrigo, bisel=0.03, seg=3, rot=girar_z(0.05 if x > 0 else -0.05))
    for y in (0.72, 0.64):
        cilindro(g, (0.04, y, -0.148), 0.007, 0.004, col((0.15, 0.14, 0.13), 0.5), eje="z", lados=10)


def bolsa_compras(g):
    papel = col((0.72, 0.6, 0.42), 0.9)
    caja(g, (0, 0.16, 0), (0.28, 0.32, 0.18), papel, bisel=0.006)
    caja(g, (0, 0.33, 0), (0.285, 0.03, 0.185), col((0.66, 0.54, 0.37), 0.9), bisel=0.008)              # el borde doblado
    cilindro(g, (-0.06, 0.38, 0.02), 0.03, 0.34, col((0.78, 0.58, 0.32), 0.9), lados=12,
             rot=girar_z(0.25) @ inclinar_x(0.1))                                                       # el pan
    for k in range(3):                                                                                  # unas hojas verdes
        esfera(g, (0.06 + 0.02 * k, 0.36 + 0.02 * (k % 2), -0.03 + 0.03 * k), 0.05, col((0.36, 0.52, 0.3), 0.8),
               escala=(1.0, 0.7, 0.8), seg=10)
    cilindro(g, (0.08, 0.38, 0.05), 0.022, 0.16, col((0.5, 0.62, 0.55), 0.2), lados=14)                # una botella
    cilindro(g, (0.08, 0.48, 0.05), 0.009, 0.05, col((0.5, 0.62, 0.55), 0.2), lados=10)


def perchero_abrigo(g):
    madera = col((0.35, 0.3, 0.25), 0.6)
    cilindro(g, (0, 0.85, 0), 0.02, 1.7, madera, lados=12)
    esfera(g, (0, 1.72, 0), 0.03, madera, seg=12)
    for k in range(4):   # las patas y los ganchos
        a = k * math.tau / 4 + 0.4
        caja(g, (math.cos(a) * 0.16, 0.03, math.sin(a) * 0.16), (0.32, 0.03, 0.035), madera, bisel=0.008, rot=girar_y(-a))
        cilindro(g, (math.cos(a) * 0.08, 1.6, math.sin(a) * 0.08), 0.01, 0.14, madera, lados=8,
                 rot=girar_y(-a) @ girar_z(-1.0))
    abrigo = col((0.32, 0.36, 0.42), 0.9)
    esfera(g, (-0.02, 1.52, 0), 0.12, abrigo, escala=(0.45, 0.4, 1.2), seg=14)                         # los hombros
    caja(g, (-0.03, 1.2, 0), (0.09, 0.62, 0.36), abrigo, bisel=0.04, seg=3)
    caja(g, (-0.03, 1.02, 0), (0.1, 0.3, 0.4), abrigo, bisel=0.045, seg=3)


# --- los detalles del hogar (aparecen con la lucidez) ---

material("manta_hogar", tex=tex_tela("objeto_manta_hogar", (0.72, 0.42, 0.3), trama=50, fuerza=0.3), escala=0.5,
         rugosidad=0.95)
material("pantalla_hogar", (0.95, 0.82, 0.6), rugosidad=0.95, doble=True)
material("cortina_hogar", (0.45, 0.55, 0.6), rugosidad=0.95, doble=True)


def manta_doblada(g):
    # una manta tejida, doblada, sobre los pies de la cama (el origen en su centro)
    for i, y in enumerate((0.005, 0.02, 0.035)):   # apenas encima del colchón
        caja(g, (0.005 * i, y, 0), (0.6 - 0.01 * i, 0.016, 0.88 - 0.01 * i), "manta_hogar", bisel=0.007, seg=2)
    cilindro(g, (0.3, 0.02, 0), 0.025, 0.86, "manta_hogar", eje="z", lados=12)                         # el doblez
    for z in (-0.3, 0.0, 0.3):   # rayas claras
        caja(g, (0, 0.0435, z), (0.6, 0.002, 0.05), col((0.85, 0.65, 0.45), 0.95))


def lampara_hogar(g):
    bronce = col((0.3, 0.28, 0.26), 0.45, 0.5)
    torno(g, (0, 0, 0), [(0, 0.0), (0.15, 0.0), (0.15, 0.012), (0.12, 0.03), (0.03, 0.04), (0, 0.04)], bronce)
    cilindro(g, (0, 0.73, 0), 0.012, 1.38, bronce, lados=12)
    esfera(g, (0, 1.45, 0), 0.03, col((0.98, 0.95, 0.88), 0.2), seg=12)                               # la ampolleta
    cilindro(g, (0, 1.5, 0), 0.2, 0.28, "pantalla_hogar", r2=0.13, lados=28, tapas=False)
    for r, y in ((0.2, 1.36), (0.13, 1.64)):   # los bordes de la pantalla
        torno(g, (0, y, 0), [(r, -0.005), (r + 0.004, 0.0), (r, 0.005)], "pantalla_hogar", lados=28)


def alfombra_hogar(g):
    caja(g, (0, 0.006, 0), (2.2, 0.012, 1.5), col((0.55, 0.3, 0.3), 0.95), bisel=0.005)
    caja(g, (0, 0.0075, 0), (1.9, 0.013, 1.2), col((0.78, 0.62, 0.42), 0.95), bisel=0.005)
    caja(g, (0, 0.008, 0), (1.5, 0.0132, 0.8), col((0.72, 0.55, 0.38), 0.95), bisel=0.005)
    caja(g, (0, 0.0085, 0), (0.5, 0.0135, 0.3), col((0.55, 0.3, 0.3), 0.95), bisel=0.005, rot=girar_y(math.pi / 4))
    flecos = col((0.85, 0.78, 0.64), 0.95)
    for lado in (-1, 1):
        for k in range(30):
            caja(g, (lado * 1.135, 0.003, -0.72 + k * 0.05), (0.07, 0.004, 0.012), flecos)


def cortinas_hogar(g):
    # a cada lado de la ventana (a lo largo de z), con pliegues y la barra
    madera = col((0.35, 0.3, 0.25), 0.6)
    for lado in (-0.85, 0.85):
        verts, caras = [], []
        filas, cols = 8, 14
        for i in range(filas + 1):
            y = 0.25 + 2.0 * i / filas
            ancho = 0.35 * (1.15 - 0.15 * i / filas)   # un poco más ancha abajo
            for j in range(cols + 1):
                z = lado + (j / cols - 0.5) * ancho
                verts.append((0.025 * math.sin(j / cols * math.tau * 2.5), y, z))
        for i in range(filas):
            for j in range(cols):
                a = i * (cols + 1) + j
                caras.append((a, a + 1, a + cols + 2, a + cols + 1))
        malla(g, verts, caras, "cortina_hogar", liso=True)
        for j in range(4):   # las argollas
            torno(g, (0, 2.28, lado - 0.15 + j * 0.1), [(0.02, -0.004), (0.024, 0.0), (0.02, 0.004)], madera, lados=10)
    cilindro(g, (0, 2.28, 0), 0.015, 2.1, madera, eje="z", lados=12)
    for z in (-1.06, 1.06):
        esfera(g, (0, 2.28, z), 0.028, madera, seg=12)


# --- el cuadro que cambia de lugar (puzle 4) ---

def tex_cuadro_mar(nombre, w=480, h=330):
    y, x = grilla(h, w)
    rgb = mezclar(color((0.66, 0.8, 0.88), (h, w)), color((0.86, 0.9, 0.92), (h, w)), np.clip((0.95 - y) * 1.5, 0, 1))
    agua = mezclar(color((0.42, 0.6, 0.72), (h, w)), color((0.36, 0.52, 0.64), (h, w)), np.clip((0.5 - y) * 3, 0, 1))
    mar = y < 0.5
    rgb[mar] = agua[mar]
    rgb[y < 0.27 + 0.06 * np.sin(x * 4 + 0.5)] = (0.62, 0.66, 0.5)   # la loma
    rgb[y < 0.15 + 0.04 * np.sin(x * 7 + 2)] = (0.55, 0.6, 0.44)
    rgb[np.abs(x - 0.8) + np.abs(y - 0.8) * 0.69 < 0.06] = (0.98, 0.92, 0.7)   # el sol, un rombo como antes
    rgb *= (0.92 + 0.16 * fbm(h, w, 40, 3))[..., None]   # pinceladas
    return guardar(nombre, rgb)


material("pintura_cuadro_movil", tex=tex_cuadro_mar("objeto_cuadro_movil"), rugosidad=0.8)


def cuadro_movil(g):
    # el marco y la pintura; el vidrio (superficie.gd) va adelante, en z = 0,012
    caja(g, (0, 0, -0.008), (0.86, 0.61, 0.014), col((0.82, 0.8, 0.76), 0.6))                         # el fondo
    caja(g, (0, 0, 0.0), (0.8, 0.55, 0.004), "pintura_cuadro_movil", ajuste=True)
    marco = col((0.82, 0.8, 0.76), 0.55)
    for y in (0.3, -0.3):
        caja(g, (0, y, 0.005), (0.9, 0.05, 0.04), marco, bisel=0.01, seg=3)
    for x in (-0.425, 0.425):
        caja(g, (x, 0, 0.005), (0.05, 0.65, 0.04), marco, bisel=0.01, seg=3)
    dorado = col((0.72, 0.62, 0.4), 0.4, 0.6)
    for y in (0.27, -0.27):   # el filete dorado de adentro
        caja(g, (0, y, 0.01), (0.81, 0.012, 0.02), dorado)
    for x in (-0.4, 0.4):
        caja(g, (x, 0, 0.01), (0.012, 0.55, 0.02), dorado)




# --- el interruptor de la luz (escenarios, 05/11/2026): la placa y la tecla por separado ---

def interruptor_placa(g):
    # mira hacia +z, como escenas/interruptor.tscn
    blanco = col((0.95, 0.95, 0.94), 0.35)
    caja(g, (0, 0, 0), (0.08, 0.12, 0.012), blanco, bisel=0.004, seg=3)
    caja(g, (0, 0, 0.006), (0.036, 0.06, 0.004), col((0.85, 0.85, 0.83), 0.4))                   # el hueco de la tecla
    for y in (-0.045, 0.045):
        cilindro(g, (0, y, 0.0062), 0.003, 0.001, col((0.7, 0.7, 0.7), 0.4, 0.6), eje="z", lados=10)   # los tornillos


def interruptor_palanca(g):
    # la tecla: gira en x (interruptor.gd)
    # el nodo "palanca" está 2 cm delante de la placa: la tecla queda apenas afuera
    caja(g, (0, 0, -0.011), (0.03, 0.05, 0.01), col((0.97, 0.97, 0.96), 0.3), bisel=0.003, seg=2)


# --- las puertas que se abren (escenarios, 05/11/2026) ---
# puerta.gd estira la hoja al ancho y alto de cada puerta; los herrajes y las
# bisagras van aparte, sin estirarse.

def puerta_hoja(g):
    # 0,88 x 2,09 x 0,05, con el centro en el origen: blanca de hospital, con una
    # placa de metal abajo (de los dos lados) y el canto un poco redondeado
    blanco = col((0.94, 0.95, 0.95), 0.4)
    caja(g, (0, 0, 0), (0.88, 2.09, 0.05), blanco, bisel=0.006, seg=2)
    for lado in (-1, 1):
        caja(g, (0, -0.94, lado * 0.0255), (0.84, 0.18, 0.002), col((0.78, 0.79, 0.8), 0.35, 0.7))
        for y in (-0.6, 0.2):   # dos tableros apenas marcados
            caja(g, (0, y + 0.2, lado * 0.0252), (0.66, 0.002, 0.002), col((0.86, 0.87, 0.87), 0.4))
            caja(g, (0, y - 0.3 + 0.2, lado * 0.0252), (0.66, 0.002, 0.002), col((0.86, 0.87, 0.87), 0.4))


def puerta_herrajes(g):
    # la manija de palanca y la placa para empujar, de los dos lados; el origen en el eje de la manija
    acero = col((0.78, 0.79, 0.8), 0.3, 0.8)
    for lado in (-1, 1):
        z = lado * 0.025
        caja(g, (0, 0.25, z + lado * 0.002), (0.1, 0.3, 0.004), acero, bisel=0.002)                       # la placa
        cilindro(g, (0, 0, z + lado * 0.004), 0.028, 0.008, acero, eje="z", lados=20)                     # la roseta
        cilindro(g, (0, 0, z + lado * 0.03), 0.009, 0.05, acero, eje="z", lados=12)
        caja(g, (-0.055, 0, z + lado * 0.055), (0.12, 0.018, 0.018), acero, bisel=0.006, seg=2)           # la palanca
        caja(g, (0, -0.06, z + lado * 0.003), (0.03, 0.05, 0.006), acero, bisel=0.002)                    # la cerradura
        cilindro(g, (0, -0.06, z + lado * 0.0065), 0.007, 0.002, col((0.2, 0.2, 0.2), 0.4), eje="z", lados=10)


def puerta_bisagra(g):
    cilindro(g, (0, 0, 0), 0.01, 0.1, col((0.62, 0.62, 0.6), 0.35, 0.8), lados=12)
    for y in (-0.05, 0.05):
        esfera(g, (0, y, 0), 0.01, col((0.62, 0.62, 0.6), 0.35, 0.8), seg=10)

from blender_mano import mano_pulsera   # la mano con la pulsera (Q), hecha con metabolas
OBJETOS = [cama_hospital, escritorio, batas, taza_vieja, planta_marchita, foto, mesa_cocina,
           llave_dorada, llave_sala, llave_tv, gancho, celular, silla_celular,
           # la parte 2
           plato, carta, olla, taza_sucia, teclado, rejilla, sofa_tv, mueble_tele, marco_tele, libros_tv, enchufe,
           silla_abrigo, bolsa_compras, perchero_abrigo, manta_doblada, lampara_hogar, alfombra_hogar,
           cortinas_hogar, cuadro_movil, interruptor_placa, interruptor_palanca, puerta_hoja, puerta_herrajes,
           puerta_bisagra, mano_pulsera]


MUEBLES = [
    mesita_ruedas, mesita_noche, silla_plastico, silla_madera, silla_ropa, portasuero, perchero,
    armario_metal, comoda, cama_casa, sillon_acompanante, baul,
    sofa, fila_sillas, estanteria_metal, estante_libros, mesa_plegable, mesa_comedor,
    mesa_revistas, mesa_centro, silla_ruedas, sillon_cojin, dispensador_agua, carro_bandejas, aparador,
    gabinetes_blancos, mesada, armario_medicamentos, refrigerador, carro_curaciones, estufa, taburete, lampara_pie,
    carro_ropa, lavadora, carro_sabanas, tendedero, estante_sabanas, estante_detergentes, bolsa_ropa, canasto_ropa,
    lavamanos_hospital, lavamanos_casa, inodoro, inodoro_barras,
    archivador, librero, camilla, sillon, silla_escritorio, lampara_exploracion,
    banca_espera, zapatero, estante_insumos, cajas_ropa,
    # el segundo piso
    estantes_metal, cajas_mudanza, sillas_apiladas, bicicleta, cajas_insumos, maleta_cajas, colchones, sillon_tapado,
    cajas_navidad, banera_barandas, banera_cortina, silla_ducha, cesto_ropa, planta_plastico,
    mesa_domino, mesita_revistas, estante_juegos, canasto_mantas,
    cama_sin_sabanas, cama_huespedes, maleta_abierta, tabla_planchar, biombo, maquina_coser,
    # los detalles
    tubo_fluorescente, lampara_tela, franja_antideslizante, felpudo, alcohol_gel, ganchos_bufanda, pasamanos,
    cuadros_paisaje, gabinetes_altos, repisa_frascos, toallas_guantes, repasadores, barra_jabon, toallero,
    alfombrita, negatoscopio, repisa_libros, panel_cabecera, repisa_radio, alfombra, cartel_espera, ganchos_paraguas,
]

for armar in MUEBLES + OBJETOS:
    GRUPOS[armar.__name__] = []
    armar(armar.__name__)

hechos = unir_grupos()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RAIZ, "blender", "muebles.blend"))
exportar([hechos[a.__name__] for a in MUEBLES], os.path.join(RAIZ, "modelos", "muebles.glb"))
exportar([hechos[a.__name__] for a in OBJETOS], os.path.join(RAIZ, "modelos", "objetos.glb"))
