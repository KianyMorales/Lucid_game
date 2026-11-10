# La mano con la pulsera (lo que se ve al mirar la muñeca con Q, jugador.gd).
# La usa blender_muebles.py: va en modelos/objetos.glb como "mano_pulsera".
#
# La mano y el antebrazo son de una sola pieza suave, hecha con metabolas (como
# arcilla): el antebrazo, la muñeca, la palma, cuatro dedos con sus nudillos y el
# pulgar. Mano derecha, abierta y relajada, con el dorso hacia la cámara.
# Neutra, como el personaje: tamaño medio, sin uñas pintadas, anillos ni vello.
# Encima, la manga de la bata con pliegues y la pulsera de hospital con su cierre.
#
# Coordenadas de Godot (como blender_comun.py), en metros: el antebrazo va a lo
# largo de +Y, la muñeca en y = 0.06 (donde va la pulsera), el dorso mira a +Z y
# el pulgar queda del lado -X (mano derecha).

import math
import bpy
from mathutils import Vector, Quaternion
from blender_comun import a_blender, material, MATS, GRUPOS, COL, cilindro, caja, lineal

PIEL = (0.72, 0.6, 0.52)   # el mismo tono que ya tenía el juego (jugador.gd)

material("piel", PIEL, rugosidad=0.55)
material("bata_manga", (0.78, 0.84, 0.88), rugosidad=0.9)
material("pulsera_plastico", (0.97, 0.97, 0.95), rugosidad=0.35)
material("pulsera_cierre", (0.86, 0.87, 0.88), rugosidad=0.3)

MURECA_Y = 0.06


def _direccion(angulo_z, curva_x):
    """Hacia dónde va un hueso: girado en Z (abrir los dedos hacia los costados,
    en grados) y doblado hacia la palma (-Z) en X (grados)."""
    d = Vector((0.0, 1.0, 0.0))
    d.rotate(Quaternion(Vector((1, 0, 0)), math.radians(-curva_x)))
    d.rotate(Quaternion(Vector((0, 0, 1)), math.radians(angulo_z)))
    return d.normalized()


def _espejo(p):
    """Mano derecha: el pulgar del lado -X (se dibuja del lado +X y se espeja)."""
    return Vector((-p[0], p[1], p[2]))


def _hueso(elementos, desde, hacia, radio):
    """Una cápsula de 'desde' a 'hacia' (puntos de Godot)."""
    elementos.append(("capsula", _espejo(desde), _espejo(hacia), radio * 1.12))


def _bola(elementos, centro, radios):
    elementos.append(("elipsoide", _espejo(centro), radios))


def _dedo(elementos, base, angulo_z, largos, radio, curvas, pasos=4):
    """Un dedo como un solo tubo: cada falange en varios pedazos cortos (si no,
    las uniones se ven como bolitas). Se afina y se dobla de a poco."""
    p = Vector(base)
    curva = 0.0
    largo_total = sum(largos)
    hecho = 0.0
    for i, largo in enumerate(largos):
        for paso in range(pasos):
            curva += curvas[i] / pasos
            q = p + _direccion(angulo_z, curva) * (largo / pasos)
            hecho += largo / pasos
            _hueso(elementos, p, q, radio * (1.0 - 0.22 * hecho / largo_total))
            p = q
    return p


def _elementos():
    e = []
    # el antebrazo: más ancho cerca del codo, más fino en la muñeca (aplanado en Z)
    for y, rx, rz in ((-0.2, 0.036, 0.031), (-0.13, 0.034, 0.029), (-0.06, 0.031, 0.026),
                      (0.0, 0.028, 0.022), (MURECA_Y, 0.026, 0.019), (0.095, 0.028, 0.018)):
        _bola(e, (0.0, y, 0.0), (rx, 0.05, rz))
    # la palma: plana y ancha; el lado del meñique más bajo y redondeado
    _bola(e, (0.004, 0.13, 0.0), (0.04, 0.042, 0.016))
    _bola(e, (-0.018, 0.12, -0.002), (0.022, 0.04, 0.015))   # la eminencia del meñique
    _bola(e, (0.024, 0.115, -0.004), (0.02, 0.035, 0.016))    # la base del pulgar
    # los nudillos y los dedos: índice (lado del pulgar), medio, anular y meñique
    dedos = [
        # x de la base, y de la base, apertura (grados), largos de las falanges, radio
        (0.03, 0.168, -8.0, (0.036, 0.024, 0.019), 0.0086),
        (0.01, 0.173, -2.0, (0.04, 0.027, 0.02), 0.009),
        (-0.011, 0.17, 6.0, (0.037, 0.025, 0.019), 0.0085),
        (-0.031, 0.16, 14.0, (0.029, 0.019, 0.016), 0.0074),
    ]
    for x, y, abre, largos, radio in dedos:
        _bola(e, (x, y - 0.006, 0.002), (radio * 1.15, radio * 1.1, radio * 1.05))   # el nudillo
        _dedo(e, (x, y, 0.0), abre, largos, radio, (8.0, 14.0, 10.0))
    # el pulgar: sale del costado de la palma, hacia afuera y un poco hacia la palma
    base = Vector((0.032, 0.1, -0.008))
    p = base
    pulgar = ((0.03, -34.0, 24.0, 0.0112), (0.026, -24.0, 30.0, 0.01), (0.021, -18.0, 36.0, 0.0092))
    for largo, angulo, curva, radio in [(l / 3, a, c, r) for l, a, c, r in pulgar for _ in range(3)]:
        q = p + _direccion(angulo, curva) * largo
        _hueso(e, p, q, radio)
        p = q
    return e


def _a_blender_dir(v):
    return a_blender(Vector(v)) - a_blender(Vector((0, 0, 0)))


def _metabolas(grupo, mat, elementos, resolucion=0.0022):
    datos = bpy.data.metaballs.new("mano")
    datos.resolution = resolucion
    datos.render_resolution = resolucion
    datos.threshold = 0.6
    ob = bpy.data.objects.new("mano", datos)
    COL.objects.link(ob)
    for elemento in elementos:
        if elemento[0] == "capsula":
            _, desde, hacia, radio = elemento
            a, b = a_blender(Vector(desde)), a_blender(Vector(hacia))
            el = datos.elements.new(type="CAPSULE")
            el.co = (a + b) / 2
            el.radius = radio * 1.55
            el.size_x = (b - a).length / 2
            el.rotation = Vector((1, 0, 0)).rotation_difference((b - a).normalized())
        else:
            _, centro, radios = elemento
            el = datos.elements.new(type="ELLIPSOID")
            el.co = a_blender(Vector(centro))
            el.radius = 1.55 * max(radios)
            r = _a_blender_dir(radios)
            m = max(radios)
            el.size_x, el.size_y, el.size_z = abs(r.x) / m, abs(r.y) / m, abs(r.z) / m
        el.stiffness = 2.2 if elemento[0] == "elipsoide" else 3.2
    # a malla, suave y liviana
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.convert(target="MESH")
    malla = bpy.context.view_layer.objects.active
    # alisar: que los nudillos y las falanges no se vean como bolitas (como arcilla)
    alisar = malla.modifiers.new("alisar", "LAPLACIANSMOOTH")
    alisar.lambda_factor = 0.6
    alisar.iterations = 25
    alisar.use_volume_preserve = True
    bpy.ops.object.modifier_apply(modifier="alisar")
    reducir = malla.modifiers.new("reducir", "DECIMATE")
    reducir.ratio = min(1.0, 6000 / max(1, len(malla.data.polygons)))
    bpy.ops.object.modifier_apply(modifier="reducir")
    for cara in malla.data.polygons:
        cara.use_smooth = True
    malla.data.materials.clear()
    malla.data.materials.append(MATS[mat])
    GRUPOS[grupo].append(malla)
    return malla


def mano_pulsera(g):
    _metabolas(g, "piel", _elementos())
    # la manga de la bata: un solo tubo que se angosta hacia la muñeca, con dos
    # pliegues suaves, que tapa hasta media altura del antebrazo
    cilindro(g, (0.0, -0.21, 0.0), 0.057, 0.15, "bata_manga", eje="y", lados=24, r2=0.05)
    for y, r in ((-0.235, 0.0575), (-0.175, 0.0545)):
        cilindro(g, (0.0, y, 0.0), r, 0.012, "bata_manga", eje="y", lados=24, r2=r - 0.0015)   # un pliegue
    # la pulsera de hospital: una banda plana alrededor de la muñeca, con su cierre arriba
    cilindro(g, (0.0, MURECA_Y, 0.0), 0.0295, 0.016, "pulsera_plastico", eje="y", lados=24, tapas=False)
    # la placa con el texto: del lado del dorso (+Z), que es el que mira a la cámara; sale de la banda
    # para que las letras (jugador.gd) no queden tapadas
    caja(g, (0.0, MURECA_Y, 0.031), (0.032, 0.02, 0.005), "pulsera_plastico", bisel=0.002)
    caja(g, (-0.021, MURECA_Y, -0.02), (0.008, 0.012, 0.006), "pulsera_cierre", bisel=0.0015)
