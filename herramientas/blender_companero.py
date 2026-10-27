# El Compañero (tarea 2.5): figura de la cintura para arriba, con una estela de
# luz en lugar de piernas, como un genio que sale de una tetera.
#
# Uso:  blender -b --python herramientas/blender_companero.py -- <carpeta para imagenes de prueba>
#
# Estilo de figura de juguete (según la imagen de referencia aprobada): cabeza
# grande y redonda, orejas grandes, pelo negro con flequillo de lado, ojos negros
# con brillo, cejas gruesas, nariz pequeña, sonrisa, piel clara y camiseta blanca
# de manga corta. De la cintura para abajo, la estela de luz (como en la historia).
#
# - Una sola malla, con los colores pintados en los vértices (atributo "Col").
#   En Godot lleva el material de holograma, que usa esos colores.
# - Cuatro caras (shape keys), bien marcadas: la base es "neutral" (sonrisa), y
#   además "preocupado" (cejas inclinadas, boca hacia abajo), "llanto" (ojos
#   cerrados, boca temblorosa y lágrimas) y "boca" (la boca bien abierta).
#   Cada cara se arma con la MISMA función (construir) y otros parámetros: así
#   los vértices coinciden uno a uno.
# - Un esqueleto simple para gestos futuros: tocar el vidrio, extender la mano.
#
# Guarda blender/companero.blend y exporta modelos/companero.glb.
# Medidas en metros, coordenadas de Blender: z arriba, la cara mira hacia -y.
# La cintura está en z = 0; la estela baja hasta z = -0.92.

import bpy
import bmesh
import math
import os
import sys
from mathutils import Vector, Matrix

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
VISTAS = argumentos[0] if argumentos else ""

bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene


def lineal(c):
    """Color sRGB (como se ve) a lineal (como lo guarda el modelo)."""
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c) + (1.0,)


PIEL = lineal((0.96, 0.78, 0.66))
PELO = lineal((0.13, 0.13, 0.14))
CAMISETA = lineal((0.95, 0.95, 0.94))
OJOS = lineal((0.05, 0.05, 0.06))
BRILLO = lineal((1.0, 1.0, 1.0))
BOCA = lineal((0.62, 0.27, 0.25))
LAGRIMA = lineal((0.6, 0.85, 1.0))
ESTELA = lineal((0.55, 0.85, 1.0))

# la cabeza: centro y radios (ancho, fondo, alto)
CABEZA = Vector((0.0, 0.0, 0.52))
RADIOS = Vector((0.162, 0.145, 0.158))
OJO_X, OJO_Z = 0.055, -0.012
CEJA_Z = 0.036
NARIZ_Z = -0.038
BOCA_Z = -0.07

# las cuatro caras: cuánto suben las cejas por dentro (grados), cuánto suben,
# qué tan abiertos los ojos, la curva de la boca (+ sonrisa, - triste), su medio
# ancho, cuánto se abre, si tiembla y qué tan grandes son las lágrimas
CARAS = {
    "neutral":    dict(ceja_angulo=0, ceja_sube=0.0, ojos=1.0, curva=0.45, boca_ancho=0.022, abre=0.0, tiembla=0.0, lagrimas=0.0),
    "preocupado": dict(ceja_angulo=26, ceja_sube=0.008, ojos=1.12, curva=-0.55, boca_ancho=0.017, abre=0.12, tiembla=0.0, lagrimas=0.0),
    "llanto":     dict(ceja_angulo=32, ceja_sube=0.004, ojos=0.16, curva=-1.0, boca_ancho=0.026, abre=0.45, tiembla=1.0, lagrimas=1.0),
    "boca":       dict(ceja_angulo=-4, ceja_sube=0.008, ojos=1.1, curva=0.0, boca_ancho=0.021, abre=1.0, tiembla=0.0, lagrimas=0.0),
}


def sobre_cara(x, z, afuera=0.0):
    """El punto de la cara (al frente de la cabeza) a esa altura y ese costado, más
    "afuera" metros hacia afuera de la superficie. Devuelve el punto y la normal."""
    nx, nz = x / RADIOS.x, z / RADIOS.z
    ny = -math.sqrt(max(0.0, 1.0 - nx * nx - nz * nz))
    normal = Vector((nx / RADIOS.x, ny / RADIOS.y, nz / RADIOS.z)).normalized()
    return CABEZA + Vector((x, ny * RADIOS.y, z)) + normal * afuera, normal


def elipsoide(bm, capa, color, centro, ejes, radios, segmentos=16, anillos=12):
    """Una esfera estirada. ejes: tres direcciones (largo, alto, fondo)."""
    nueva = bmesh.ops.create_uvsphere(bm, u_segments=segmentos, v_segments=anillos, radius=1.0)
    for v in nueva["verts"]:
        n = v.co.copy()
        v.co = centro + ejes[0] * n.x * radios[0] + ejes[1] * n.z * radios[1] + ejes[2] * n.y * radios[2]
        v[capa] = color
    # si los ejes quedaron como en un espejo (las piezas del otro lado), las caras
    # quedan al revés y Godot no dibuja su frente: se dan vuelta
    if Matrix((ejes[0], ejes[2], ejes[1])).determinant() < 0:
        caras = list({cara for v in nueva["verts"] for cara in v.link_faces})
        bmesh.ops.reverse_faces(bm, faces=caras)
    return nueva["verts"]


def ejes_en(normal, giro_grados=0.0, lado=1):
    """Tres direcciones sobre la cara: a lo largo (hacia afuera, girado), hacia arriba y
    hacia afuera de la piel. Con giro, el lado de adentro (hacia la nariz) sube."""
    arriba = Vector((0, 0, 1))
    largo = normal.cross(arriba).normalized() * lado
    alto = largo.cross(normal).normalized() * lado
    giro = Matrix.Rotation(-math.radians(giro_grados) * lado, 3, normal)
    return [giro @ largo, giro @ alto, normal]


def tubo(bm, capa, color, puntos, radios, lados=12, tapas=True):
    anillos = []
    for k, (p, r) in enumerate(zip(puntos, radios)):
        p = Vector(p)
        adelante = (Vector(puntos[min(k + 1, len(puntos) - 1)]) - Vector(puntos[max(k - 1, 0)])).normalized()
        u = adelante.cross(Vector((0, 1, 0))).normalized()
        if u.length < 0.5:
            u = adelante.cross(Vector((1, 0, 0))).normalized()
        v = adelante.cross(u).normalized()
        anillo = []
        for i in range(lados):
            a = 2 * math.pi * i / lados
            vert = bm.verts.new(p + (u * math.cos(a) + v * math.sin(a)) * r)
            vert[capa] = color
            anillo.append(vert)
        anillos.append(anillo)
    for a, b in zip(anillos, anillos[1:]):
        for i in range(lados):
            j = (i + 1) % lados
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if tapas:
        bm.faces.new(list(reversed(anillos[0])))
        bm.faces.new(anillos[-1])


# ------------------------------------------------------------------
# el cuerpo: camiseta y estela, de la punta de la estela al cuello
# ------------------------------------------------------------------

# altura, medio ancho, media profundidad, giro (grados), color
ANILLOS = [
    (-0.86, 0.012, 0.012, 80, ESTELA),
    (-0.72, 0.035, 0.03, 60, ESTELA),
    (-0.55, 0.06, 0.05, 40, ESTELA),
    (-0.38, 0.085, 0.065, 22, ESTELA),
    (-0.2, 0.11, 0.08, 10, ESTELA),
    (-0.04, 0.125, 0.088, 0, ESTELA),
    (-0.03, 0.135, 0.095, 0, CAMISETA),   # el borde de la camiseta
    (0.0, 0.135, 0.095, 0, CAMISETA),
    (0.12, 0.138, 0.096, 0, CAMISETA),
    (0.24, 0.142, 0.095, 0, CAMISETA),
    (0.3, 0.14, 0.088, 0, CAMISETA),      # hombros redondeados
    (0.335, 0.11, 0.075, 0, CAMISETA),
    (0.355, 0.062, 0.055, 0, CAMISETA),   # cuello de la camiseta
    (0.36, 0.05, 0.046, 0, PIEL),
    (0.42, 0.045, 0.042, 0, PIEL),        # cuello, metido en la cabeza
]
LADOS = 20


def cuerpo(bm, capa):
    anillos = []
    for z, ancho, fondo, giro, color in ANILLOS:
        anillo = []
        for i in range(LADOS):
            a = 2 * math.pi * i / LADOS + math.radians(giro)
            c, s = math.cos(a), math.sin(a)
            potencia = 0.8 if 0.0 <= z <= 0.3 else 1.0   # el tronco, un poco cuadrado
            v = bm.verts.new((math.copysign(abs(c) ** potencia, c) * ancho, math.copysign(abs(s) ** potencia, s) * fondo, z))
            v[capa] = color
            anillo.append(v)
        anillos.append(anillo)
    for a, b in zip(anillos, anillos[1:]):
        for i in range(LADOS):
            j = (i + 1) % LADOS
            bm.faces.new((a[i], a[j], b[j], b[i]))
    punta = bm.verts.new((0.02, 0.0, -0.92))
    punta[capa] = ESTELA
    for i in range(LADOS):
        bm.faces.new((anillos[0][(i + 1) % LADOS], anillos[0][i], punta))
    # el cuello redondo de la camiseta
    tubo(bm, capa, CAMISETA, [(0.052 * math.cos(2 * math.pi * i / 16), 0.048 * math.sin(2 * math.pi * i / 16), 0.355) for i in range(17)],
         [0.009] * 17, lados=8, tapas=False)


def brazos(bm, capa):
    for lado in (-1, 1):
        # la manga corta, un poco abierta
        tubo(bm, capa, CAMISETA, [(lado * 0.125, 0.0, 0.3), (lado * 0.16, 0.0, 0.255), (lado * 0.185, 0.0, 0.2)], [0.052, 0.054, 0.05])
        # el brazo, de la manga a la mano
        tubo(bm, capa, PIEL, [(lado * 0.18, 0.0, 0.21), (lado * 0.192, -0.005, 0.1), (lado * 0.196, -0.015, -0.02)], [0.033, 0.031, 0.029], lados=10)
        # la mano: redonda, con el pulgar hacia adelante
        elipsoide(bm, capa, PIEL, Vector((lado * 0.196, -0.018, -0.06)), [Vector((1, 0, 0)), Vector((0, 0, 1)), Vector((0, -1, 0))], (0.03, 0.05, 0.034), 12, 8)
        elipsoide(bm, capa, PIEL, Vector((lado * 0.18, -0.05, -0.045)), [Vector((1, 0, 0)), Vector((0, 0, 1)), Vector((0, -1, 0))], (0.013, 0.022, 0.013), 8, 6)


# ------------------------------------------------------------------
# la cabeza, el pelo y la cara
# ------------------------------------------------------------------

def cabeza(bm, capa):
    nueva = bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=30, radius=1.0)
    for v in nueva["verts"]:
        n = v.co.copy()
        # cachetes redondos y mentón suave
        cachete = math.exp(-((abs(n.x) - 0.55) ** 2 + (n.z + 0.35) ** 2) / 0.08) * max(0.0, -n.y)
        mandibula = 1.0 - 0.1 * max(0.0, -n.z) ** 2
        v.co = CABEZA + Vector((n.x * RADIOS.x * mandibula, n.y * RADIOS.y, n.z * RADIOS.z)) + Vector((n.x, n.y, 0)) * 0.008 * cachete
        v[capa] = PIEL
    for lado in (-1, 1):
        # orejas grandes y redondas
        elipsoide(bm, capa, PIEL, CABEZA + Vector((lado * RADIOS.x * 0.97, 0.01, -0.012)),
                  [Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((lado, 0, 0))], (0.032, 0.05, 0.018), 14, 10)


def pelo(bm, capa):
    # el casquete: arriba, atrás y a los lados, sin tapar la cara ni las orejas
    nueva = bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=30, radius=1.0)
    borrar = []
    for v in nueva["verts"]:
        n = v.co.copy()
        v.co = CABEZA + Vector((0, 0.006, 0.014)) + Vector((n.x * RADIOS.x * 1.07, n.y * RADIOS.y * 1.08, n.z * RADIOS.z * 1.06))
        v[capa] = PELO
        cara = n.y < -0.3 and n.z < 0.5
        oreja = abs(n.x) > 0.55 and n.z < 0.05 and n.y < 0.35
        nuca = n.z < -0.5
        if cara or oreja or nuca:
            borrar.append(v)
    bmesh.ops.delete(bm, geom=borrar, context="VERTS")
    # el flequillo de lado: mechones gruesos sobre la frente, más bajos a un lado
    for x, z, largo, giro in ((-0.07, 0.085, 0.07, -18), (-0.015, 0.098, 0.065, -10), (0.045, 0.108, 0.06, 4), (0.095, 0.1, 0.05, 25)):
        centro, normal = sobre_cara(x, z, 0.008)
        elipsoide(bm, capa, PELO, centro, ejes_en(normal, giro), (largo, 0.036, 0.022), 16, 10)
    # volumen arriba: un casco liso, un poco más alto del lado de la raya
    elipsoide(bm, capa, PELO, CABEZA + Vector((0.01, 0.008, 0.1)), [Vector((1, 0, 0)), Vector((0, 0, 1)), Vector((0, -1, 0))],
              (RADIOS.x * 1.08, 0.105, RADIOS.y * 1.1), 32, 20)
    # la onda del flequillo, que cruza la frente hacia un lado
    centro, normal = sobre_cara(-0.015, 0.118, 0.016)
    elipsoide(bm, capa, PELO, centro, ejes_en(normal, -14), (0.13, 0.045, 0.03), 24, 12)


def cara(bm, capa, p):
    for lado in (-1, 1):
        # cejas gruesas: el lado de adentro sube con el ángulo
        centro, normal = sobre_cara(lado * 0.058, CEJA_Z + p["ceja_sube"], 0.004)
        elipsoide(bm, capa, PELO, centro, ejes_en(normal, p["ceja_angulo"], lado), (0.027, 0.0085, 0.006), 14, 8)
        # ojos negros: se aplastan hasta una línea al cerrarse
        centro, normal = sobre_cara(lado * OJO_X, OJO_Z, 0.0)
        ejes = ejes_en(normal, 0.0, lado)
        elipsoide(bm, capa, OJOS, centro, ejes, (0.02, 0.022 * p["ojos"], 0.012), 16, 12)
        # el brillo del ojo (se esconde dentro del ojo cuando está cerrado)
        brillo = centro + ejes[0] * 0.006 + ejes[1] * 0.008 * p["ojos"] + normal * (0.009 if p["ojos"] > 0.5 else -0.004)
        elipsoide(bm, capa, BRILLO, brillo, ejes, (0.0055, 0.0055 * min(1.0, p["ojos"]), 0.004), 8, 6)
        # lágrimas: bajan desde el ojo por el cachete (diminutas y escondidas si no llora)
        tamano = max(0.02, p["lagrimas"])
        for k, (dx, dz) in enumerate(((0.004, -0.03), (0.0, -0.052))):
            centro_l, normal_l = sobre_cara(lado * (OJO_X + dx), OJO_Z + dz, 0.004 * p["lagrimas"] - 0.006 * (1 - p["lagrimas"]))
            elipsoide(bm, capa, LAGRIMA, centro_l, ejes_en(normal_l, 0.0, lado), (0.006 * tamano, (0.011 - 0.003 * k) * tamano, 0.004 * tamano), 8, 6)
    # nariz pequeña
    centro, normal = sobre_cara(0.0, NARIZ_Z, 0.003)
    elipsoide(bm, capa, PIEL, centro, ejes_en(normal), (0.016, 0.014, 0.011), 12, 8)
    # la boca: un óvalo que va de una línea con sonrisa a una boca abierta
    puntos = 28
    frente, atras = [], []
    for i in range(puntos):
        a = 2 * math.pi * i / puntos
        x = p["boca_ancho"] * math.cos(a)
        curva = p["curva"] * (x / p["boca_ancho"]) ** 2 * 0.013
        temblor = p["tiembla"] * 0.0025 * math.sin(x / p["boca_ancho"] * 9)
        alto = 0.0024 + p["abre"] * 0.017
        z = BOCA_Z + curva + temblor + alto * math.sin(a) - p["abre"] * 0.006
        punto, normal = sobre_cara(x, z, 0.0015)
        v = bm.verts.new(punto)
        v[capa] = BOCA
        frente.append(v)
        v = bm.verts.new(punto - normal * 0.006)
        v[capa] = BOCA
        atras.append(v)
    bm.faces.new(frente)
    bm.faces.new(list(reversed(atras)))
    for i in range(puntos):
        j = (i + 1) % puntos
        bm.faces.new((frente[j], frente[i], atras[i], atras[j]))


# desde qué vértice hasta cuál son los brazos (construir() los arma siempre en el mismo orden)
VERTICES_DE_LOS_BRAZOS = [0, 0]


def construir(nombre_cara):
    """Toda la figura con esa cara. Siempre los mismos vértices en el mismo orden."""
    bm = bmesh.new()
    capa = bm.verts.layers.float_color.new("Col")
    cuerpo(bm, capa)
    VERTICES_DE_LOS_BRAZOS[0] = len(bm.verts)
    brazos(bm, capa)
    VERTICES_DE_LOS_BRAZOS[1] = len(bm.verts)
    cabeza(bm, capa)
    pelo(bm, capa)
    cara(bm, capa, CARAS[nombre_cara])
    bm.verts.index_update()
    return bm


# ------------------------------------------------------------------
# la malla, con la cara neutral, y las otras tres caras como shape keys
# ------------------------------------------------------------------

bm = construir("neutral")
malla = bpy.data.meshes.new("companero")
bm.to_mesh(malla)
bm.free()
for poligono in malla.polygons:
    poligono.use_smooth = True
malla.color_attributes.active_color = malla.color_attributes["Col"]
malla.color_attributes.render_color_index = malla.color_attributes.active_color_index
companero = bpy.data.objects.new("companero", malla)
escena.collection.objects.link(companero)
material = bpy.data.materials.new("holograma")
malla.materials.append(material)
print("malla:", len(malla.vertices), "vertices,", len(malla.polygons), "caras")

companero.shape_key_add(name="neutral", from_mix=False)
for nombre in ("preocupado", "llanto", "boca"):
    otra = construir(nombre)
    assert len(otra.verts) == len(malla.vertices), "la cara %s no coincide" % nombre
    clave = companero.shape_key_add(name=nombre, from_mix=False)
    for i, v in enumerate(otra.verts):
        clave.data[i].co = v.co
    otra.free()
    print("cara", nombre)


# ------------------------------------------------------------------
# el esqueleto: cada vértice sigue a un hueso
# ------------------------------------------------------------------

HUESOS = [
    # nombre, desde, hasta, padre
    ("cadera", (0, 0, -0.3), (0, 0, 0.2), None),
    ("pecho", (0, 0, 0.2), (0, 0, 0.36), "cadera"),
    ("cuello", (0, 0, 0.36), (0, 0, 0.4), "pecho"),
    ("cabeza", (0, 0, 0.4), (0, 0, 0.68), "cuello"),
]
for lado, sufijo in ((-1, ".d"), (1, ".i")):   # la derecha del Compañero queda en -x
    HUESOS += [
        ("hombro" + sufijo, (lado * 0.04, 0, 0.32), (lado * 0.13, 0, 0.3), "pecho"),
        ("brazo" + sufijo, (lado * 0.13, 0, 0.3), (lado * 0.19, -0.005, 0.1), "hombro" + sufijo),
        ("antebrazo" + sufijo, (lado * 0.19, -0.005, 0.1), (lado * 0.196, -0.015, -0.02), "brazo" + sufijo),
        ("mano" + sufijo, (lado * 0.196, -0.015, -0.02), (lado * 0.196, -0.02, -0.11), "antebrazo" + sufijo),
    ]

esqueleto_datos = bpy.data.armatures.new("esqueleto")
esqueleto = bpy.data.objects.new("esqueleto", esqueleto_datos)
escena.collection.objects.link(esqueleto)
bpy.context.view_layer.objects.active = esqueleto
bpy.ops.object.mode_set(mode="EDIT")
for nombre, desde, hasta, padre in HUESOS:
    hueso = esqueleto_datos.edit_bones.new(nombre)
    hueso.head, hueso.tail = desde, hasta
    if padre:
        hueso.parent = esqueleto_datos.edit_bones[padre]
bpy.ops.object.mode_set(mode="OBJECT")


def distancia_a_hueso(p, desde, hasta):
    a, b = Vector(desde), Vector(hasta)
    t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
    return (p - (a + (b - a) * t)).length


grupos = {nombre: companero.vertex_groups.new(name=nombre) for nombre, *_ in HUESOS}
# los vértices de los brazos solo siguen a los huesos de los brazos, y los del cuerpo
# solo a los del cuerpo: si no, el costado del pantalón seguiría a la mano al levantarla
HUESOS_DEL_CUERPO = [h for h in HUESOS if not h[0].split(".")[0] in ("hombro", "brazo", "antebrazo", "mano")]
HUESOS_DE_LOS_BRAZOS = [h for h in HUESOS if h not in HUESOS_DEL_CUERPO]
for v in malla.vertices:
    es_brazo = VERTICES_DE_LOS_BRAZOS[0] <= v.index < VERTICES_DE_LOS_BRAZOS[1]
    if not es_brazo and v.co.z > 0.36 and abs(v.co.x) < 0.2:
        mejor = "cabeza" if v.co.z > 0.4 else "cuello"   # cabeza, pelo, cara y orejas
    else:
        candidatos = HUESOS_DE_LOS_BRAZOS if es_brazo else HUESOS_DEL_CUERPO
        mejor = min(candidatos, key=lambda h: distancia_a_hueso(v.co, h[1], h[2]))[0]
    grupos[mejor].add([v.index], 1.0, "REPLACE")
companero.parent = esqueleto
modificador = companero.modifiers.new("esqueleto", "ARMATURE")
modificador.object = esqueleto


# ------------------------------------------------------------------
# guardar y exportar
# ------------------------------------------------------------------

os.makedirs(os.path.join(RAIZ, "blender"), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(RAIZ, "blender", "companero.blend"))
bpy.ops.object.select_all(action="DESELECT")
companero.select_set(True)
esqueleto.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(RAIZ, "modelos", "companero.glb"), export_format="GLB",
                          use_selection=True, export_apply=False, export_morph=True, export_skins=True,
                          export_vertex_color="ACTIVE", export_animations=False, export_lights=False,
                          export_cameras=False)
print("exportado modelos/companero.glb")


# ------------------------------------------------------------------
# imágenes de prueba: la figura y las cuatro caras, de frente
# ------------------------------------------------------------------
if VISTAS:
    os.makedirs(VISTAS, exist_ok=True)
    material.use_nodes = True
    nodos = material.node_tree.nodes
    atributo = nodos.new("ShaderNodeAttribute")
    atributo.attribute_name = "Col"
    material.node_tree.links.new(atributo.outputs["Color"], nodos["Principled BSDF"].inputs["Base Color"])
    nodos["Principled BSDF"].inputs["Roughness"].default_value = 0.45
    escena.render.engine = "BLENDER_EEVEE"
    escena.render.resolution_x, escena.render.resolution_y = 600, 800
    mundo = bpy.data.worlds.new("Mundo")
    mundo.color = (0.85, 0.87, 0.9)
    escena.world = mundo
    luz = bpy.data.objects.new("luz", bpy.data.lights.new("luz", "SUN"))
    luz.rotation_euler = (math.radians(55), 0, math.radians(-25))
    luz.data.energy = 3.0
    escena.collection.objects.link(luz)
    camara = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
    escena.collection.objects.link(camara)
    escena.camera = camara
    for vista, posicion, mira, lente in (("cuerpo", (0.0, -2.6, 0.0), (0, 0, -0.1), 50), ("cara", (0.0, -0.9, 0.52), (0, 0, 0.5), 70)):
        camara.location = posicion
        camara.rotation_euler = (Vector(mira) - Vector(posicion)).to_track_quat("-Z", "Y").to_euler()
        camara.data.lens = lente
        for nombre in ("neutral", "preocupado", "llanto", "boca"):
            for clave in companero.data.shape_keys.key_blocks[1:]:
                clave.value = 1.0 if clave.name == nombre else 0.0
            escena.render.filepath = os.path.join(VISTAS, "%s_%s.png" % (vista, nombre))
            bpy.ops.render.render(write_still=True)
            if vista == "cuerpo":
                break
    print("imágenes en", VISTAS)
