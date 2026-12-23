"""Sprite degli eventi a sorpresa (docs/SCENARI.md, «Gli eventi a sorpresa»): la megattera che salta, l'uccello che batte le ali
e il cratere che lascia un meteorite.

Uso: python3 eventi.py [cartella di lavoro] [balena|uccello|cratere ...]   -> assets/environments/events/*.webp
Servono `bpy`, numpy e pillow. Stessa luce degli oggetti di scenario (comune.py). Ogni fotogramma della balena e' visto un poco di
tre quarti (CAMERA_TILT dalla verticale) e tagliato al pelo dell'acqua; l'uccello e' visto dall'alto. 4 pixel per unita' di gioco.
"""
import bpy, bmesh, math, os, sys, tempfile
import numpy as np
from mathutils import Vector, Matrix
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import comune
USCITA = os.path.join(QUI, '..', '..', '..', 'assets', 'environments', 'events')
CAMERA_TILT = math.radians(34.0)


def materiale(nome, colore=None, rugoso=0.4, vertice=False, metal=0.0):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    n = m.node_tree.nodes; b = n['Principled BSDF']
    b.inputs['Roughness'].default_value = rugoso
    b.inputs['Metallic'].default_value = metal
    if vertice:
        a = n.new('ShaderNodeAttribute'); a.attribute_name = 'Col'
        # macchie e cicatrici: la pelle non e' mai di un colore solo
        rumore = n.new('ShaderNodeTexNoise'); rumore.inputs['Scale'].default_value = 1.7; rumore.inputs['Detail'].default_value = 6.0
        coord = n.new('ShaderNodeTexCoord'); m.node_tree.links.new(coord.outputs['Object'], rumore.inputs['Vector'])
        mappa = n.new('ShaderNodeMapRange'); mappa.inputs['From Min'].default_value = 0.35; mappa.inputs['From Max'].default_value = 0.7
        mappa.inputs['To Min'].default_value = 0.72; mappa.inputs['To Max'].default_value = 1.22
        m.node_tree.links.new(rumore.outputs['Fac'], mappa.inputs['Value'])
        molt = n.new('ShaderNodeVectorMath'); molt.operation = 'SCALE'
        m.node_tree.links.new(a.outputs['Color'], molt.inputs[0]); m.node_tree.links.new(mappa.outputs['Result'], molt.inputs['Scale'])
        m.node_tree.links.new(molt.outputs[0], b.inputs['Base Color'])
    else:
        b.inputs['Base Color'].default_value = (*colore, 1)
    return m


def maglia(nome, verts, facce, colori, mat, liscia=True):
    me = bpy.data.meshes.new(nome); me.from_pydata(verts, [], facce); me.update()
    if colori is not None:
        c = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        for i, col in enumerate(colori):
            c.data[i].color = (*col, 1)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    if liscia:
        for p in me.polygons:
            p.use_smooth = True
    me.materials.append(mat)
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o)
    return o


def tubo(nome, sezioni, giri, colore_di, mat):
    """sezioni: [(y, z, mezza larghezza, mezza altezza)] lungo l'asse; colore_di(y, angolo) -> rgb."""
    verts, colori, facce = [], [], []
    for y, z, a, b in sezioni:
        for k in range(giri):
            t = 2 * math.pi * k / giri
            verts.append((a * math.cos(t), y, z + b * math.sin(t))); colori.append(colore_di(y, t))
    for s in range(len(sezioni) - 1):
        for k in range(giri):
            p, q = s * giri + k, s * giri + (k + 1) % giri
            facce.append((p, q, q + giri, p + giri))
    facce.append(tuple(range(giri))); facce.append(tuple(range((len(sezioni) - 1) * giri, len(sezioni) * giri)))
    return maglia(nome, verts, facce, colori, mat)


def lama(nome, bordo_davanti, bordo_dietro, spessore, colore_di, mat):
    """Una pinna: due profili di punti (dalla radice alla punta) e uno spessore che si assottiglia."""
    n = len(bordo_davanti); giri = 8; verts, colori, facce = [], [], []
    for i in range(n):
        a, b = Vector(bordo_davanti[i]), Vector(bordo_dietro[i]); mezzo = (a + b) / 2; corda = (a - b) / 2
        h = spessore * (1.0 - 0.85 * i / (n - 1))
        for k in range(giri):
            t = 2 * math.pi * k / giri
            p = mezzo + corda * math.cos(t) + Vector((0, 0, h * math.sin(t)))
            verts.append(tuple(p)); colori.append(colore_di(i / (n - 1), t))
    for i in range(n - 1):
        for k in range(giri):
            p, q = i * giri + k, i * giri + (k + 1) % giri
            facce.append((p, q, q + giri, p + giri))
    facce.append(tuple(range(giri))); facce.append(tuple(range((n - 1) * giri, n * giri)))
    return maglia(nome, verts, facce, colori, mat)


def liscio(v, a, b):
    t = min(1.0, max(0.0, (v - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mischia(a, b, k):
    return tuple(a[i] * (1 - k) + b[i] * k for i in range(3))


# ------------------------------------------------------------------ megattera (asse y: muso a +6, coda a -6; dorso a +z)

DORSO = (0.014, 0.022, 0.034)
VENTRE = (0.55, 0.60, 0.62)


def megattera():
    mat = materiale('pelle', rugoso=0.28, vertice=True)

    def pelle(y, t):
        s = math.sin(t); c = math.cos(t)
        bianco = liscio(-s, 0.25, 0.75) * liscio(y, -2.5, 0.5)
        col = mischia(DORSO, VENTRE, bianco)
        # pieghe della gola: righe lungo il corpo
        if s < -0.3 and y > -0.5:
            col = mischia(col, (0.06, 0.08, 0.10), 0.75 * liscio(math.cos(c * 34.0), 0.35, 0.9))
        return col

    # (y, z del centro, mezza larghezza, mezza altezza)
    prof = [(6.0, -0.05, 0.08, 0.05), (5.85, -0.05, 0.42, 0.22), (5.4, -0.02, 0.72, 0.42), (4.6, 0.02, 0.98, 0.66), (3.6, 0.05, 1.22, 0.95),
            (2.4, 0.06, 1.42, 1.22), (1.0, 0.05, 1.45, 1.34), (-0.4, 0.04, 1.28, 1.22), (-1.8, 0.05, 0.98, 1.00), (-3.0, 0.07, 0.66, 0.74),
            (-4.0, 0.08, 0.42, 0.50), (-4.9, 0.07, 0.26, 0.30), (-5.5, 0.06, 0.20, 0.17), (-5.9, 0.05, 0.14, 0.08)]
    fine = []
    for i in range(len(prof) - 1):
        for k in range(3):
            fine.append(tuple(prof[i][j] + (prof[i + 1][j] - prof[i][j]) * k / 3 for j in range(4)))
    fine.append(prof[-1])
    pezzi = [tubo('corpo', fine, 36, pelle, mat)]

    def nera_sopra(u, t):
        return mischia(DORSO, VENTRE, liscio(-math.sin(t), -0.1, 0.5))

    def pinna_bianca(u, t):
        return mischia((0.10, 0.13, 0.16), (0.60, 0.65, 0.68), max(liscio(u, 0.1, 0.45), liscio(-math.sin(t), -0.2, 0.4)))

    for lato in (-1, 1):
        # le lunghe pinne pettorali, con il bordo davanti a bozzi
        davanti = [(lato * x, y, z) for x, y, z in ((1.0, 3.0, -0.45), (1.9, 2.75, -0.62), (2.75, 2.15, -0.72), (3.5, 1.55, -0.76),
                   (4.15, 0.78, -0.78), (4.75, 0.02, -0.78), (5.2, -0.82, -0.76), (5.45, -1.4, -0.74))]
        dietro = [(lato * x, y, z) for x, y, z in ((0.9, 1.65, -0.5), (1.55, 1.45, -0.64), (2.25, 1.05, -0.72), (2.95, 0.52, -0.76),
                  (3.65, -0.1, -0.78), (4.3, -0.78, -0.78), (4.95, -1.28, -0.76), (5.42, -1.48, -0.74))]
        pezzi.append(lama('pinna', davanti, dietro, 0.17, pinna_bianca, mat))
        # la coda
        davanti = [(lato * x, y, z) for x, y, z in ((0.0, -5.45, 0.06), (0.7, -5.65, 0.06), (1.5, -6.05, 0.05), (2.3, -6.6, 0.05), (2.95, -7.3, 0.05))]
        dietro = [(lato * x, y, z) for x, y, z in ((0.0, -6.55, 0.06), (0.75, -6.9, 0.06), (1.55, -7.15, 0.05), (2.3, -7.35, 0.05), (2.93, -7.36, 0.05))]
        pezzi.append(lama('coda', davanti, dietro, 0.14, nera_sopra, mat))
        # occhio
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.12, location=(lato * 1.02, 4.1, -0.06))
        occhio = bpy.context.object; occhio.data.materials.append(materiale('occhio', (0.004, 0.004, 0.006), 0.1)); pezzi.append(occhio)
    pezzi.append(lama('dorsale', [(0, -1.4, 0.95), (0, -2.0, 1.2), (0, -2.5, 1.42)], [(0, -2.8, 0.7), (0, -2.75, 0.95), (0, -2.56, 1.38)], 0.05,
                      lambda u, t: DORSO, mat))
    # i bozzi sul muso
    r = np.random.default_rng(3)
    for y in np.linspace(3.9, 5.7, 7):
        a = np.interp(y, [3.6, 4.6, 5.4, 5.85], [1.22, 0.98, 0.72, 0.42]); b = np.interp(y, [3.6, 4.6, 5.4, 5.85], [0.95, 0.66, 0.42, 0.22])
        for t in (math.pi / 2, math.pi / 2 - 0.55, math.pi / 2 + 0.55):
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.085, location=(a * math.cos(t), y + r.uniform(-.12, .12), b * math.sin(t)))
            o = bpy.context.object; o.data.materials.append(materiale('bozzo', (0.03, 0.045, 0.06), 0.35)); pezzi.append(o)
    radice = bpy.data.objects.new('balena', None); bpy.context.scene.collection.objects.link(radice)
    for o in pezzi:
        o.parent = radice
    return radice


# il salto: (inclinazione sull'acqua in gradi, rollio in gradi, centro x, y, z)
SALTO = [
    (72, 0, 0.0, -1.6, -5.4), (74, 8, 0.0, -1.4, -3.6), (74, 20, 0.1, -1.1, -1.7), (70, 38, 0.3, -0.7, 0.1), (60, 62, 0.6, -0.2, 1.5),
    (44, 88, 1.0, 0.4, 2.1), (24, 108, 1.4, 1.0, 1.6), (7, 122, 1.7, 1.4, 0.55), (-2, 130, 1.8, 1.5, -0.35), (-7, 134, 1.8, 1.5, -1.15),
    # l'ultimo: la coda che si alza e scivola giu'
    (-112, 0, 0.0, -1.4, -3.5),
]
CELLA_W, CELLA_H = 224, 256


def acqua_che_taglia():
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
    p = bpy.context.object
    m = bpy.data.materials.new('taglio'); m.use_nodes = True
    n = m.node_tree.nodes; n.clear()
    h = n.new('ShaderNodeHoldout'); u = n.new('ShaderNodeOutputMaterial'); m.node_tree.links.new(h.outputs[0], u.inputs['Surface'])
    p.data.materials.append(m)
    p.visible_shadow = False; p.visible_diffuse = False; p.visible_glossy = False
    return p


def inquadra(s, larghezza_m, altezza_m, px_m, tilt):
    cam = s.camera
    cam.rotation_euler = (tilt, 0, 0)
    d = 60.0
    cam.location = (0, -math.sin(tilt) * d, math.cos(tilt) * d)
    s.render.resolution_x = round(larghezza_m * px_m); s.render.resolution_y = round(altezza_m * px_m)
    cam.data.ortho_scale = max(larghezza_m, altezza_m)


def foto(s, percorso, campioni):
    s.cycles.samples = campioni; s.render.filepath = percorso
    bpy.ops.render.render(write_still=True)
    return Image.open(percorso).convert('RGBA')


def foglio(immagini, colonne, percorso):
    w, h = immagini[0].size; righe = math.ceil(len(immagini) / colonne)
    f = Image.new('RGBA', (w * colonne, h * righe))
    for i, im in enumerate(immagini):
        f.paste(im, ((i % colonne) * w, (i // colonne) * h))
    a = np.asarray(f).copy()
    a[a[..., 3] < 3] = 0
    os.makedirs(os.path.dirname(percorso), exist_ok=True)
    Image.fromarray(a).save(percorso, quality=88, method=6, alpha_quality=90)
    print(percorso, f.size, os.path.getsize(percorso) // 1024, 'KB')


def rendi_balena(lavoro):
    s = comune.scena_vuota()
    balena = megattera(); acqua_che_taglia()
    # un filo di luce dal basso: il mare rimanda luce alla pancia
    l = bpy.data.lights.new('mare', 'SUN'); l.energy = 0.55; l.color = (0.45, 0.65, 0.9)
    o = bpy.data.objects.new('mare', l); o.rotation_euler = (math.radians(120), 0, 0); s.collection.objects.link(o)
    inquadra(s, CELLA_W / 14.0, CELLA_H / 14.0, 14.0, CAMERA_TILT)
    immagini = []
    for i, (beccheggio, rollio, x, y, z) in enumerate(SALTO):
        giro = Matrix.Rotation(math.radians(24.0), 4, 'Z') @ Matrix.Rotation(math.radians(beccheggio), 4, 'X') @ Matrix.Rotation(math.radians(rollio), 4, 'Y')
        balena.matrix_world = Matrix.Translation((x, y, z)) @ giro
        immagini.append(foto(s, f'{lavoro}/balena_{i:02d}.png', 40))
    foglio(immagini, 4, os.path.join(USCITA, 'whale.webp'))


# ------------------------------------------------------------------ uccello (visto dall'alto, muso a +y)

def uccello(battito):
    """battito: angolo delle ali in gradi, da -40 (giu') a 40 (su)."""
    mat = materiale('piume', (0.62, 0.64, 0.66), 0.75)
    scuro = materiale('punte', (0.13, 0.14, 0.16), 0.75)
    corpo = [(0.62, 0.02, 0.015, 0.015), (0.52, 0.03, 0.075, 0.07), (0.40, 0.03, 0.09, 0.085), (0.22, 0.0, 0.14, 0.13), (-0.05, 0.0, 0.15, 0.13),
             (-0.30, 0.01, 0.09, 0.08), (-0.45, 0.02, 0.05, 0.035)]
    tubo('corpo', corpo, 14, lambda y, t: (0, 0, 0), mat)
    for lato in (-1, 1):
        a = math.radians(battito); b = math.radians(battito * 1.7 - 8)

        def punto(x, y):
            # due snodi: il braccio si alza di `a`, la mano di `b`
            gomito = 0.62
            if x <= gomito:
                return (lato * (0.08 + x * math.cos(a)), y, x * math.sin(a) + 0.04)
            e = x - gomito
            return (lato * (0.08 + gomito * math.cos(a) + e * math.cos(b)), y, gomito * math.sin(a) + e * math.sin(b) + 0.04)

        xs = [0.0, 0.3, 0.62, 0.92, 1.2, 1.42]
        davanti = [punto(x, y) for x, y in zip(xs, [0.24, 0.30, 0.34, 0.24, 0.10, -0.12])]
        dietro = [punto(x, y) for x, y in zip(xs, [-0.20, -0.14, -0.08, -0.12, -0.18, -0.20])]
        lama('ala', davanti[:4], dietro[:4], 0.045, lambda u, t: (0, 0, 0), mat)
        lama('punta', davanti[3:], dietro[3:], 0.022, lambda u, t: (0, 0, 0), scuro)
    lama('coda', [(0.0, -0.34, 0.02), (0.20, -0.72, 0.02)], [(0.0, -0.70, 0.02), (0.19, -0.74, 0.02)], 0.025, lambda u, t: (0, 0, 0), mat)
    lama('coda2', [(0.0, -0.34, 0.02), (-0.20, -0.72, 0.02)], [(0.0, -0.70, 0.02), (-0.19, -0.74, 0.02)], 0.025, lambda u, t: (0, 0, 0), mat)


def rendi_uccello(lavoro):
    immagini = []
    for i in range(8):
        s = comune.scena_vuota()
        uccello(34.0 * math.sin(2 * math.pi * i / 8) + 4.0)
        inquadra(s, 3.2, 1.8, 30.0, 0.0)
        s.camera.location = (0, -0.05, 60)
        immagini.append(foto(s, f'{lavoro}/uccello_{i}.png', 48))
    foglio(immagini, 8, os.path.join(USCITA, 'bird.webp'))


# ------------------------------------------------------------------ cratere fresco (visto dall'alto, 36 unita' di lato)

def rendi_cratere(lavoro):
    s = comune.scena_vuota()
    r = np.random.default_rng(11)
    n, mezzo, R = 161, 9.0, 4.6
    onde = [(r.uniform(0, 6.28), r.uniform(0.5, 3.2), r.uniform(0, 6.28)) for _ in range(14)]

    def grana(x, y, scala):
        return sum(math.sin((x * math.cos(a) + y * math.sin(a)) * f * scala + p) for a, f, p in onde) / len(onde)

    verts, colori, facce = [], [], []
    for j in range(n):
        for i in range(n):
            x = -mezzo + 2 * mezzo * i / (n - 1); y = -mezzo + 2 * mezzo * j / (n - 1)
            ang = math.atan2(y, x)
            # l'orlo non e' un cerchio
            d = math.hypot(x, y) * (1.0 + 0.07 * math.sin(ang * 3 + 1.0) + 0.05 * math.sin(ang * 7 + 2.6) + 0.10 * grana(x, y, 0.7))
            u = d / R
            if u < 1.0:
                z = -2.2 * (1.0 - u * u) + 1.05 * u ** 5
            else:
                z = 1.05 * math.exp(-((d - R) / 1.5) ** 2)
            z += 0.22 * grana(x, y, 2.6) + 0.09 * grana(y, x, 6.0)
            verts.append((x, y, z))
            tinta = 0.30 + 0.05 * grana(x, y, 1.9)
            # il fondo e' bruciato, attorno i raggi chiari del materiale scagliato fuori
            tinta *= 0.45 + 0.55 * liscio(u, 0.05, 0.75)
            tinta += 0.20 * liscio(u, 0.95, 1.15) * (1.0 - liscio(u, 1.2, 1.9)) * liscio(math.sin(ang * 11 + 3 * grana(x, y, 0.9)), 0.1, 0.9)
            colori.append((tinta, tinta * 0.985, tinta * 0.975))
    for j in range(n - 1):
        for i in range(n - 1):
            p = j * n + i
            facce.append((p, p + 1, p + n + 1, p + n))
    maglia('cratere', verts, facce, colori, materiale('regolite', rugoso=0.95, vertice=True), liscia=False)
    # sassi scagliati sull'orlo
    sasso = materiale('sasso', (0.20, 0.19, 0.19), 0.9)
    for _ in range(46):
        a = r.uniform(0, 6.28); d = R * r.uniform(0.95, 1.65)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r.uniform(0.08, 0.34), location=(d * math.cos(a), d * math.sin(a), 0.6 * math.exp(-((d - R) / 1.5) ** 2) + 0.1))
        o = bpy.context.object; o.scale = (1.0, r.uniform(0.6, 1.3), 0.7); o.data.materials.append(sasso)
    inquadra(s, mezzo * 2, mezzo * 2, 8.0, 0.0)
    im = np.asarray(foto(s, f'{lavoro}/cratere.png', 64)).astype(np.float32)
    h, w = im.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - (w - 1) / 2, yy - (h - 1) / 2) / (w / 2)
    k = np.clip((d - 0.60) / 0.36, 0, 1)
    im[..., 3] *= 1.0 - k * k * (3 - 2 * k)
    os.makedirs(USCITA, exist_ok=True)
    percorso = os.path.join(USCITA, 'crater.webp')
    Image.fromarray(im.astype(np.uint8)).save(percorso, quality=88, method=6, alpha_quality=90)
    print(percorso, (w, h), os.path.getsize(percorso) // 1024, 'KB')


if __name__ == '__main__':
    lavoro = sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp()
    quali = sys.argv[2:] or ['balena', 'uccello', 'cratere']
    os.makedirs(lavoro, exist_ok=True)
    for q in quali:
        {'balena': rendi_balena, 'uccello': rendi_uccello, 'cratere': rendi_cratere}[q](lavoro)
