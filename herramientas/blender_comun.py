# Funciones comunes de los scripts de Blender (blender_casa.py, blender_bosque.py):
# texturas pintadas con numpy, materiales y piezas (cajas, cilindros, esferas, mallas).
#
# Todo se escribe en coordenadas de GODOT (x derecha, y arriba, z hacia el frente)
# y se convierte a Blender (z arriba) al crear cada pieza.
# Cada pieza va a un "grupo"; al final unir_grupos() junta cada grupo en un solo objeto.
# Los grupos que terminan en "-col" reciben colision en Godot al importarlos.

import bpy
import bmesh
import math
import os
import random
import sys
import numpy as np
from mathutils import Vector, Matrix

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CARPETA_TEX = os.path.join(RAIZ, "blender", "texturas")
os.makedirs(CARPETA_TEX, exist_ok=True)
argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
VISTAS = argumentos[0] if argumentos else ""

random.seed(3)
rng = np.random.default_rng(3)

bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene
COL = escena.collection


# ------------------------------------------------------------------
# texturas pintadas con numpy
# ------------------------------------------------------------------

def ruido_suave(h, w, cy, cx):
    g = rng.random((cy, cx))
    ys = np.arange(h) * cy / h
    xs = np.arange(w) * cx / w
    y0 = np.floor(ys).astype(int)
    x0 = np.floor(xs).astype(int)
    fy = (ys - y0)[:, None]
    fx = (xs - x0)[None, :]
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    y1 = (y0 + 1) % cy
    x1 = (x0 + 1) % cx
    a = g[y0][:, x0]
    b = g[y0][:, x1]
    c = g[y1][:, x0]
    d = g[y1][:, x1]
    return a * (1 - fx) * (1 - fy) + b * fx * (1 - fy) + c * (1 - fx) * fy + d * fx * fy

def fbm(h, w, base, octavas=4):
    total = np.zeros((h, w))
    amp, suma = 1.0, 0.0
    for o in range(octavas):
        n = base * 2 ** o
        total += ruido_suave(h, w, n, n) * amp
        suma += amp
        amp *= 0.5
    return total / suma

def grilla(h, w):
    y = (np.arange(h)[:, None] + 0.5) / h
    x = (np.arange(w)[None, :] + 0.5) / w
    return np.broadcast_to(y, (h, w)), np.broadcast_to(x, (h, w))

def color(c, forma):
    return np.ones(forma + (3,)) * np.array(c)

def mezclar(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]

RELIEVES = {}   # nombre de la imagen -> su mapa de normales (mejora visual, parte 3)

def guardar(nombre, rgb, relieve=0.0):
    """Guarda la textura. Con relieve > 0 también hace su mapa de normales: lo oscuro
    (las juntas, la trama, la veta) queda un poco hundido."""
    h, w, _ = rgb.shape
    img = bpy.data.images.new(nombre, w, h, alpha=False)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = os.path.join(CARPETA_TEX, nombre + ".png")
    img.file_format = "PNG"
    img.save()
    if relieve > 0:
        RELIEVES[img.name] = guardar_normales(nombre + "_relieve", rgb, relieve)
    return img

def guardar_normales(nombre, rgb, fuerza):
    alto = np.clip(rgb, 0, 1) @ np.array([0.3, 0.59, 0.11])
    # suavizado 3 x 3, para que un pixel suelto no haga un pozo
    alto = sum(np.roll(np.roll(alto, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9.0
    k = fuerza * alto.shape[1] / 128.0
    gx = (np.roll(alto, -1, 1) - np.roll(alto, 1, 1)) * 0.5 * k
    gy = (np.roll(alto, -1, 0) - np.roll(alto, 1, 0)) * 0.5 * k
    n = np.stack([-gx, -gy, np.ones_like(gx)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    h, w = alto.shape
    img = bpy.data.images.new(nombre, w, h, alpha=False, is_data=True)
    img.colorspace_settings.name = "Non-Color"   # antes de los pixeles: cambiarlo después los borra
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = n * 0.5 + 0.5
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = os.path.join(CARPETA_TEX, nombre + ".png")
    img.file_format = "PNG"
    img.save()
    return img

def tex_tablas(nombre, base, n=8, largo=2, tam=1024, juntas=0.45):
    y, x = grilla(tam, tam)
    col = np.floor(x * n).astype(int)
    desfase = rng.random(n)
    seg = np.floor(y * largo + desfase[col]).astype(int)
    tonos = rng.random((n, largo + 2)) * 0.28 - 0.14
    tono = tonos[col, seg % (largo + 2)]
    vetas = fbm(tam, tam, 4)
    grano = 0.5 + 0.5 * np.sin(2 * np.pi * (x * n * 7 + vetas * 3 + col * 0.37))
    fino = fbm(tam, tam, 32, 2)
    rgb = color(base, (tam, tam)) * ((1 + tono) * (0.84 + 0.16 * grano) * (0.9 + 0.2 * fino))[..., None]
    fx = (x * n) % 1
    fy = (y * largo + desfase[col]) % 1
    junta = (fx < 0.012) | (fx > 0.988) | (fy < 0.004)
    rgb[junta] *= juntas
    return guardar(nombre, rgb)

def tex_vetas(nombre, base, tam=512, fuerza=0.12):
    y, x = grilla(tam, tam)
    vetas = fbm(tam, tam, 3)
    grano = 0.5 + 0.5 * np.sin(2 * np.pi * (x * 70 + vetas * 5))
    tono = 0.9 + 0.2 * ruido_suave(tam, tam, 2, 12)
    fino = fbm(tam, tam, 40, 2)
    rgb = color(base, (tam, tam)) * (tono * ((1 - fuerza) + fuerza * grano * (0.8 + 0.4 * fino)))[..., None]
    return guardar(nombre, rgb, relieve=1.5)

def tex_azulejos(nombre, c1, n, c2=None, junta=0.035, color_junta=(0.55, 0.55, 0.52), tam=512, variacion=0.05):
    y, x = grilla(tam, tam)
    ix = np.floor(x * n).astype(int)
    iy = np.floor(y * n).astype(int)
    rgb = color(c1, (tam, tam))
    if c2 is not None:
        rgb[(ix + iy) % 2 == 1] = c2
    tonos = rng.random((n, n)) * variacion * 2 - variacion
    rgb *= (1 + tonos[iy % n, ix % n])[..., None]
    rgb *= (0.95 + 0.1 * fbm(tam, tam, 8, 2))[..., None]
    fx = (x * n) % 1
    fy = (y * n) % 1
    rgb[(fx < junta) | (fy < junta)] = color_junta
    return guardar(nombre, rgb)

def tex_pintura(nombre, base, tam=512, manchas=0.08, lunares=None):
    y, x = grilla(tam, tam)
    rgb = color(base, (tam, tam)) * (0.94 + 0.08 * fbm(tam, tam, 6))[..., None]
    mancha = np.clip((fbm(tam, tam, 3) - 0.62) * 4, 0, 1)
    rgb *= (1 - manchas * mancha)[..., None]
    if lunares:
        n, c = lunares
        fx = (x * n) % 1
        fy = (y * n + 0.5 * (np.floor(x * n) % 2)) % 1
        punto = (fx - 0.5) ** 2 + (fy - 0.5) ** 2 < 0.012
        rgb[punto] = c
    return guardar(nombre, rgb)

def tex_papel_sala(nombre, tam=512):
    y, x = grilla(tam, tam)
    franjas = 6
    fx = (x * franjas) % 1
    oscura = fx < 0.5
    rgb = color((0.62, 0.6, 0.42), (tam, tam))
    rgb[oscura] = (0.34, 0.38, 0.27)
    # rombos pequeños en las franjas claras
    gx = (x * franjas * 2) % 1
    gy = (y * 12) % 1
    rombo = (np.abs(gx - 0.5) + np.abs(gy - 0.5) < 0.22) & ~oscura
    rgb[rombo] = (0.5, 0.48, 0.32)
    linea = (np.abs(fx - 0.5) < 0.012) | (fx < 0.012)
    rgb[linea] = (0.7, 0.62, 0.38)
    mancha = np.clip((fbm(tam, tam, 3) - 0.58) * 3, 0, 1)
    rgb = mezclar(rgb, color((0.36, 0.3, 0.2), (tam, tam)), mancha * 0.45)
    rgb *= (0.92 + 0.12 * fbm(tam, tam, 24, 2))[..., None]
    return guardar(nombre, rgb)

def tex_fachada(nombre, tam=512, n=12):
    y, x = grilla(tam, tam)
    fy = (y * n) % 1
    tabla = np.floor(y * n).astype(int)
    tonos = rng.random(n) * 0.1 - 0.05
    rgb = color((0.66, 0.68, 0.62), (tam, tam)) * (1 + tonos[tabla])[..., None]
    rgb *= (0.78 + 0.22 * fy)[..., None]          # sombra bajo cada tabla
    rgb[fy < 0.06] *= 0.55
    gastado = np.clip((fbm(tam, tam, 5) - 0.5) * 2.5, 0, 1)
    rgb = mezclar(rgb, color((0.42, 0.38, 0.32), (tam, tam)), gastado * 0.5)
    vetas = 0.5 + 0.5 * np.sin(2 * np.pi * (x * 30 + fbm(tam, tam, 4) * 3))
    rgb *= (0.94 + 0.06 * vetas)[..., None]
    return guardar(nombre, rgb)

def tex_piedra(nombre, tam=512, filas=5):
    y, x = grilla(tam, tam)
    fila = np.floor(y * filas).astype(int)
    xs = x * 3 + 0.5 * (fila % 2)
    bloque = np.floor(xs).astype(int)
    tonos = rng.random((filas, 8)) * 0.3 - 0.15
    rgb = color((0.36, 0.34, 0.32), (tam, tam)) * (1 + tonos[fila % filas, bloque % 8])[..., None]
    rgb *= (0.8 + 0.35 * fbm(tam, tam, 10, 3))[..., None]
    fx = xs % 1
    fy = (y * filas) % 1
    rgb[(fx < 0.025) | (fy < 0.05)] = (0.2, 0.19, 0.18)
    return guardar(nombre, rgb)

def tex_tejas(nombre, tam=512, filas=10, cols=8):
    y, x = grilla(tam, tam)
    fila = np.floor(y * filas).astype(int)
    xs = x * cols + 0.5 * (fila % 2)
    fx = xs % 1
    fy = (y * filas) % 1
    tonos = rng.random((filas, cols + 1)) * 0.24 - 0.12
    rgb = color((0.42, 0.16, 0.12), (tam, tam)) * (1 + tonos[fila % filas, np.floor(xs).astype(int) % (cols + 1)])[..., None]
    curva = 1 - (2 * np.abs(fx - 0.5)) ** 2 * 0.35
    rgb *= (curva * (0.65 + 0.35 * fy))[..., None]
    rgb[fx < 0.03] *= 0.5
    musgo = np.clip((fbm(tam, tam, 4) - 0.6) * 3, 0, 1)
    rgb = mezclar(rgb, color((0.2, 0.24, 0.12), (tam, tam)), musgo * 0.6)
    return guardar(nombre, rgb)

def tex_tela(nombre, base, tam=512, trama=120, fuerza=0.1):
    y, x = grilla(tam, tam)
    tejido = 0.5 + 0.25 * (np.sin(2 * np.pi * x * trama) + np.sin(2 * np.pi * y * trama))
    rgb = color(base, (tam, tam)) * ((1 - fuerza) + fuerza * tejido)[..., None]
    rgb *= (0.86 + 0.24 * fbm(tam, tam, 5))[..., None]
    return guardar(nombre, rgb, relieve=1.0)

def tex_colcha(nombre, paleta, tam=512, n=6):
    y, x = grilla(tam, tam)
    ix = np.floor(x * n).astype(int)
    iy = np.floor(y * n).astype(int)
    elegidos = rng.integers(0, len(paleta), (n, n))
    rgb = np.array(paleta)[elegidos[iy, ix]]
    tejido = 0.5 + 0.25 * (np.sin(2 * np.pi * x * 160) + np.sin(2 * np.pi * y * 160))
    rgb = rgb * (0.9 + 0.1 * tejido)[..., None]
    fx = (x * n) % 1
    fy = (y * n) % 1
    costura = ((np.abs(fx - 0.06) < 0.008) | (np.abs(fy - 0.06) < 0.008)) & ((np.floor(y * tam / 6) + np.floor(x * tam / 6)) % 2 == 0)
    rgb[costura] *= 0.6
    rgb[(fx < 0.02) | (fy < 0.02)] *= 0.75
    return guardar(nombre, rgb)

def tex_alfombra(nombre, tam=768):
    y, x = grilla(tam, tam)
    dx = np.abs(x - 0.5) * 2
    dy = np.abs(y - 0.5) * 2
    borde = np.maximum(dx, dy)
    rgb = color((0.42, 0.08, 0.07), (tam, tam))
    rgb[(borde > 0.78) & (borde < 0.92)] = (0.12, 0.14, 0.28)
    rgb[(borde > 0.92)] = (0.62, 0.52, 0.36)
    rgb[(np.abs(borde - 0.78) < 0.012) | (np.abs(borde - 0.92) < 0.012)] = (0.75, 0.62, 0.4)
    rombo = dx + dy
    rgb[(rombo < 0.55) & (rombo > 0.5)] = (0.75, 0.62, 0.4)
    rgb[rombo < 0.5] = (0.14, 0.16, 0.3)
    rgb[rombo < 0.28] = (0.55, 0.12, 0.1)
    motivo = (np.sin(x * 70) * np.sin(y * 70) > 0.6) & (borde < 0.76) & (rombo > 0.58)
    rgb[motivo] = (0.6, 0.3, 0.15)
    gastado = np.clip((fbm(tam, tam, 6) - 0.55) * 3, 0, 1)
    rgb = mezclar(rgb, color((0.5, 0.42, 0.34), (tam, tam)), gastado * 0.35)
    tejido = 0.5 + 0.25 * (np.sin(2 * np.pi * x * 200) + np.sin(2 * np.pi * y * 200))
    rgb *= (0.9 + 0.1 * tejido)[..., None]
    return guardar(nombre, rgb)

def tex_cuadro_familia(nombre, w=400, h=500):
    y, x = grilla(h, w)
    y = 1 - y  # y hacia arriba
    rgb = mezclar(color((0.55, 0.45, 0.3), (h, w)), color((0.3, 0.22, 0.14), (h, w)), np.clip(y, 0, 1))
    def figura(cx, cabeza_y, r, ancho, gris):
        cabeza = (x - cx) ** 2 + ((y - cabeza_y) * 0.8) ** 2 < r * r
        cuerpo = (y < cabeza_y - r * 0.8) & (np.abs(x - cx) < ancho * (0.55 + (cabeza_y - y) * 0.8))
        rgb[cabeza | cuerpo] = gris
    figura(0.28, 0.72, 0.075, 0.12, (0.12, 0.09, 0.06))   # Tomas
    figura(0.72, 0.68, 0.07, 0.11, (0.16, 0.12, 0.08))    # Elena
    figura(0.5, 0.5, 0.06, 0.08, (0.2, 0.15, 0.1))        # Lucia
    # la cara de Lucia esta rayada
    rayas = (np.abs(np.sin((x * 1.0 + y * 0.6) * 260)) > 0.75) & ((x - 0.5) ** 2 + ((y - 0.5) * 0.8) ** 2 < 0.07 ** 2)
    rgb[rayas] = (0.75, 0.68, 0.55)
    viñeta = np.clip(((x - 0.5) ** 2 + (y - 0.5) ** 2) * 2.2, 0, 1)
    rgb *= (1 - viñeta * 0.7)[..., None]
    rgb *= (0.9 + 0.2 * fbm(h, w, 12, 3))[..., None]
    return guardar(nombre, rgb)

def tex_cuadro_paisaje(nombre, w=600, h=420):
    y, x = grilla(h, w)
    y = 1 - y
    rgb = mezclar(color((0.85, 0.5, 0.3), (h, w)), color((0.2, 0.18, 0.35), (h, w)), np.clip((y - 0.35) * 1.6, 0, 1))
    colina1 = y < 0.38 + 0.08 * np.sin(x * 5 + 1)
    colina2 = y < 0.25 + 0.05 * np.sin(x * 9 + 3)
    rgb[colina1] = (0.18, 0.24, 0.14)
    rgb[colina2] = (0.1, 0.14, 0.08)
    casa = (np.abs(x - 0.68) < 0.04) & (y < 0.44) & (y > 0.36)
    techo = (y >= 0.44) & (y < 0.44 + 0.05 - np.abs(x - 0.68) * 1.2)
    rgb[casa | techo] = (0.06, 0.05, 0.05)
    rgb[(np.abs(x - 0.67) < 0.008) & (np.abs(y - 0.4) < 0.01)] = (0.95, 0.8, 0.4)
    rgb *= (0.88 + 0.24 * fbm(h, w, 20, 3))[..., None]
    return guardar(nombre, rgb)

def tex_dibujo(nombre, w=300, h=220):
    # dibujo de Lucia: ella y su amigo del espejo tomados de la mano
    y, x = grilla(h, w)
    y = 1 - y
    rgb = color((0.96, 0.95, 0.9), (h, w))
    def nino(cx, c):
        cabeza = np.abs(np.sqrt((x - cx) ** 2 + ((y - 0.68) * 0.75) ** 2) - 0.07) < 0.008
        cuerpo = (np.abs(x - cx) < 0.006) & (y > 0.3) & (y < 0.62)
        brazos = (np.abs(y - 0.52) < 0.008) & (np.abs(x - cx) < 0.11)
        piernas = (np.abs(np.abs(x - cx) - (0.3 - y) * 0.5) < 0.008) & (y < 0.3) & (y > 0.12)
        rgb[cabeza | cuerpo | brazos | piernas] = c
    nino(0.36, (0.85, 0.3, 0.45))
    nino(0.64, (0.2, 0.3, 0.75))
    marco = (np.abs(x - 0.64) > 0.17) & (np.abs(x - 0.64) < 0.185) & (y > 0.08) & (y < 0.88)
    rgb[marco] = (0.45, 0.45, 0.5)
    sol = (x - 0.88) ** 2 + (y - 0.86) ** 2 < 0.004
    rgb[sol] = (0.95, 0.75, 0.2)
    return guardar(nombre, rgb)

# ------------------------------------------------------------------
# materiales
# ------------------------------------------------------------------
MATS = {}
ESCALA = {}

def lineal(c):
    return tuple(v ** 2.2 for v in c)

def material(nombre, c=(0.8, 0.8, 0.8), tex=None, escala=1.0, rugosidad=0.7, metal=0.0, alfa=1.0, doble=False,
             emision=None, fuerza_emision=1.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nodos = m.node_tree.nodes
    p = nodos["Principled BSDF"]
    if tex is not None:
        t = nodos.new("ShaderNodeTexImage")
        t.image = tex
        m.node_tree.links.new(t.outputs["Color"], p.inputs["Base Color"])
        if tex.name in RELIEVES:
            nt = nodos.new("ShaderNodeTexImage")
            nt.image = RELIEVES[tex.name]
            nt.image.colorspace_settings.name = "Non-Color"
            nm = nodos.new("ShaderNodeNormalMap")
            m.node_tree.links.new(nt.outputs["Color"], nm.inputs["Color"])
            m.node_tree.links.new(nm.outputs["Normal"], p.inputs["Normal"])
    else:
        p.inputs["Base Color"].default_value = (*lineal(c), 1.0)
    p.inputs["Roughness"].default_value = rugosidad
    p.inputs["Metallic"].default_value = metal
    if alfa < 1.0:
        p.inputs["Alpha"].default_value = alfa
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            m.blend_method = "BLEND"
    if emision is not None:
        p.inputs["Emission Color"].default_value = (*lineal(emision), 1.0)
        p.inputs["Emission Strength"].default_value = fuerza_emision
    m.use_backface_culling = not doble
    MATS[nombre] = m
    ESCALA[nombre] = escala
    return m

# ------------------------------------------------------------------
# piezas
# ------------------------------------------------------------------
GRUPOS = {}

def a_blender(p):
    return Vector((p[0], -p[2], p[1]))

def marco(o, ang=0.0, inclinar=None):
    """Lugar de un mueble: origen, giro sobre el eje Y (grados) y una rotacion extra opcional.
    En el espacio del mueble, +z es su frente y -z su espalda."""
    return (Vector(o), ang, inclinar)

def colocar(p, m):
    p = Vector(p)
    if m is None:
        return p
    o, ang, inclinar = m
    if inclinar is not None:
        p = inclinar @ p
    a = math.radians(ang)
    c, s = math.cos(a), math.sin(a)
    return Vector((o.x + p.x * c + p.z * s, o.y + p.y, o.z - p.x * s + p.z * c))

def mapear_uv(me, ajuste=False):
    uv = me.uv_layers.new(name="UVMap")
    escalas = [ESCALA.get(m.name, 1.0) for m in me.materials]
    if ajuste:
        cos = [v.co for v in me.vertices]
        mn = [min(c[i] for c in cos) for i in range(3)]
        mx = [max(c[i] for c in cos) for i in range(3)]
    for poly in me.polygons:
        n = poly.normal
        eje = max(range(3), key=lambda i: abs(n[i]))
        i, j = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[eje]
        voltear = (eje == 0 and n.x < 0) or (eje == 1 and n.y > 0)
        s = escalas[poly.material_index] if escalas else 1.0
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if ajuste:
                u = (co[i] - mn[i]) / max(1e-6, mx[i] - mn[i])
                v = (co[j] - mn[j]) / max(1e-6, mx[j] - mn[j])
                if voltear:
                    u = 1 - u
            else:
                u = co[i] / s
                v = co[j] / s
                if voltear:
                    u = -u
            uv.data[li].uv = (u, v)

def pieza(bm, mat, grupo, c=(0, 0, 0), m=None, rot=None, ajuste=False, liso=False):
    for v in bm.verts:
        p = v.co.copy()
        if rot is not None:
            p = rot @ p
        v.co = a_blender(colocar(p + Vector(c), m))
    for f in bm.faces:
        f.smooth = liso and len(f.verts) <= 4
    me = bpy.data.meshes.new(mat)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(mat, me)
    COL.objects.link(ob)
    me.materials.append(MATS[mat])
    mapear_uv(me, ajuste)
    GRUPOS[grupo].append(ob)
    return ob

def caja(grupo, c, t, mat, bisel=0.0, m=None, rot=None, ajuste=False, seg=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(t), verts=bm.verts)
    if bisel > 0:
        b = min(bisel, min(t) * 0.45)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, offset_type="OFFSET", segments=seg,
                        profile=0.5, affect="EDGES", clamp_overlap=True)
    return pieza(bm, mat, grupo, c, m, rot, ajuste)

def caja2(grupo, mn, mx, mat, **kw):
    mn, mx = Vector(mn), Vector(mx)
    return caja(grupo, (mn + mx) / 2, mx - mn, mat, **kw)

def cilindro(grupo, c, r, alto, mat, eje="y", lados=16, r2=None, m=None, rot=None, tapas=True, liso=True, ajuste=False):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=tapas, cap_tris=False, segments=lados, radius1=r,
                          radius2=r if r2 is None else r2, depth=alto)
    for v in bm.verts:
        x, y, z = v.co
        if eje == "y":
            v.co = Vector((x, z, -y))
        elif eje == "x":
            v.co = Vector((z, y, -x))
    return pieza(bm, mat, grupo, c, m, rot, ajuste=ajuste, liso=liso)

def esfera(grupo, c, r, mat, escala=(1, 1, 1), m=None, rot=None, seg=16):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg // 2), radius=r)
    bmesh.ops.scale(bm, vec=Vector(escala), verts=bm.verts)
    return pieza(bm, mat, grupo, c, m, rot, liso=True)

def malla(grupo, verts, caras, mat, liso=False):
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in caras:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return pieza(bm, mat, grupo, liso=liso)

def cajas_con_materiales(grupo, nombre, cajas, elegir):
    """Cajas (min, max) en una sola malla; cada cara recibe el material que devuelve
    elegir(centro, normal) en coordenadas de Godot (paredes con un color por cada lado)."""
    bm = bmesh.new()
    nombres = []
    for mn, mx in cajas:
        geom = bmesh.ops.create_cube(bm, size=1.0)
        centro = (mn + mx) / 2
        t = mx - mn
        for v in geom["verts"]:
            v.co = a_blender(Vector((centro.x + v.co.x * t.x, centro.y + v.co.y * t.y, centro.z + v.co.z * t.z)))
    bm.normal_update()
    for f in bm.faces:
        cb = f.calc_center_median()
        nb = f.normal
        mat = elegir(Vector((cb.x, cb.z, -cb.y)), Vector((nb.x, nb.z, -nb.y)))
        if mat not in nombres:
            nombres.append(mat)
        f.material_index = nombres.index(mat)
    me = bpy.data.meshes.new(nombre)
    bm.to_mesh(me)
    bm.free()
    for n in nombres:
        me.materials.append(MATS[n])
    mapear_uv(me)
    ob = bpy.data.objects.new(nombre, me)
    COL.objects.link(ob)
    GRUPOS[grupo].append(ob)
    return ob

def unir_grupos():
    objetos = {}
    for nombre, piezas in GRUPOS.items():
        if not piezas:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for p in piezas:
            p.select_set(True)
        bpy.context.view_layer.objects.active = piezas[0]
        bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = nombre
        ob.data.name = nombre
        objetos[nombre] = ob
        print("grupo", nombre, len(ob.data.polygons), "caras")
    return objetos

def exportar(objetos, ruta):
    """Exporta solo esos objetos a un .glb."""
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objetos:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", export_apply=True, export_animations=False,
                              export_lights=False, export_cameras=False, use_selection=True)
    print("exportado", ruta)
