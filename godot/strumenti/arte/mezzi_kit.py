"""Aurora Squadron — attrezzi comuni per cuocere mezzi, navi e boss (viste dall'alto).

Si costruisce tutto in «unita» di gioco (1 unita = 1 pixel logico): x a destra, y verso prua/muso (in alto
nell'immagine), z verso chi guarda. Nel gioco entrano solo i PNG: qui il 3D serve a fare luce, ombre e usura.

Python: serve bpy (Blender come modulo), numpy, scipy, PIL.  Vedi mezzi.py per i comandi.
"""
import math, os, random, tempfile
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, zoom

TMP = tempfile.mkdtemp(prefix='mezzi_')
THREADS = int(os.environ.get('MEZZI_THREADS', '2'))
SOLE = Vector((1, -1, -1.19 * math.sqrt(2)))          # da in alto a sinistra, elevazione 50 gradi


def srgb(h):
    """'#rrggbb' -> lineare"""
    if not isinstance(h, str):
        return tuple(h[:3])
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)


def rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def rumore(h, w, cella, seme=0, ottave=4, pers=.5):
    """fbm 0..1 su una griglia h x w; cella = lato della macchia piu grande in pixel (numero o coppia y,x)"""
    r = np.random.default_rng(seme)
    if np.isscalar(cella):
        cella = (cella, cella)
    out = np.zeros((h, w)); amp = 1.; tot = 0
    for o in range(ottave):
        cy, cx = max(1., cella[0] / 2 ** o), max(1., cella[1] / 2 ** o)
        gy, gx = int(h / cy) + 4, int(w / cx) + 4
        g = r.random((gy, gx))
        z = zoom(g, (h / (gy - 3), w / (gx - 3)), order=1)[:h, :w] if (cy > 1 or cx > 1) else r.random((h, w))
        out += amp * z; tot += amp; amp *= pers
    out /= tot
    a, b = np.percentile(out, [1, 99])
    return np.clip((out - a) / (b - a + 1e-9), 0, 1)


def sfuma(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Tela:
    """Un foglio dipinto (vernici, assi, segni) steso sopra i pezzi guardando dall'alto. Coordinate in unita."""

    def __init__(s, w, h, ppu, base='#808080'):
        s.w, s.h, s.ppu = w, h, ppu
        s.W, s.H = int(w * ppu), int(h * ppu)
        s.a = np.ones((s.H, s.W, 3)) * rgb(base)
        yy, xx = np.mgrid[0:s.H, 0:s.W]
        s.X = (xx + .5) / ppu - w / 2
        s.Y = h / 2 - (yy + .5) / ppu

    def n(s, cella, seme, ottave=4):
        c = cella if np.isscalar(cella) else (cella[1], cella[0])
        c = c * s.ppu if np.isscalar(c) else (c[0] * s.ppu, c[1] * s.ppu)
        return rumore(s.H, s.W, c, seme, ottave)

    def mesci(s, col, m):
        c = rgb(col) if isinstance(col, str) else np.asarray(col)
        s.a = s.a * (1 - m[..., None]) + c * m[..., None]

    def scala(s, m):
        s.a = np.clip(s.a * m[..., None], 0, 1)

    def maschera(s, disegna, sfoca=0):
        """disegna(d, p, r) con d = ImageDraw a doppia risoluzione, p((x,y)) -> pixel, r = pixel per unita"""
        im = Image.new('L', (s.W * 2, s.H * 2), 0)
        k = s.ppu * 2
        d = ImageDraw.Draw(im)
        disegna(d, lambda q: ((q[0] + s.w / 2) * k, (s.h / 2 - q[1]) * k), k)
        im = im.resize((s.W, s.H), Image.LANCZOS)
        m = np.asarray(im, float) / 255
        return gaussian_filter(m, sfoca * s.ppu) if sfoca else m

    def cerchio(s, x, y, r, morb=None):
        d = np.hypot(s.X - x, s.Y - y); m = morb or .7 / s.ppu
        return 1 - sfuma(r - m, r + m, d)

    def rett(s, x0, y0, x1, y1):
        return s.maschera(lambda d, p, r: d.rectangle([*p((min(x0, x1), max(y0, y1))), *p((max(x0, x1), min(y0, y1)))], fill=255))

    def linea(s, pts, larg, sfoca=0):
        return s.maschera(lambda d, p, r: d.line([p(q) for q in pts], fill=255, width=max(1, int(larg * r)), joint='curve'), sfoca)

    def poli(s, pts, sfoca=0):
        return s.maschera(lambda d, p, r: d.polygon([p(q) for q in pts], fill=255), sfoca)

    def assi(s, larg, lung, seme, forza=.16, fuga=.35, verso='y', dove=None):
        """tavolato: ogni asse ha il suo tono, le fughe sono scure, i giunti sfalsati"""
        U, V = (s.X, s.Y) if verso == 'y' else (s.Y, s.X)
        r = np.random.default_rng(seme)
        i = np.floor(U / larg).astype(int); i -= i.min()
        off = r.random(i.max() + 1) * lung
        vv = V + off[i]
        j = np.floor(vv / lung).astype(int); j -= j.min()
        tono = r.random((i.max() + 1, j.max() + 1))[i, j]
        t = 1 + (tono - .5) * 2 * forza
        fu = np.abs((U / larg) % 1 - .5) * 2          # 1 sul bordo dell'asse
        lp = 1.1 / (larg * s.ppu)
        seam = sfuma(1 - 2.2 * lp, 1 - .4 * lp, fu)
        fv = np.abs((vv / lung) % 1 - .5) * 2
        lq = 1.1 / (lung * s.ppu)
        giun = sfuma(1 - 2.2 * lq, 1 - .4 * lq, fv)
        vena = s.n((larg * .35, lung * .5) if verso == 'y' else (lung * .5, larg * .35), seme + 1, 3)
        m = t * (1 - fuga * np.maximum(seam, giun * .8)) * (.93 + .14 * vena)
        if dove is not None:
            m = m * dove + (1 - dove)
        s.scala(m)

    def salva(s, nome):
        f = os.path.join(TMP, nome + '.png')
        Image.fromarray((np.clip(s.a, 0, 1) * 255 + .5).astype('uint8')).save(f)
        return f


class Kit:
    def __init__(s, w, h, scale, seme=1, bruciato=0., deforma=0.):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.w, s.h, s.scale = w, h, scale
        s.scena = bpy.context.scene
        s.T = [Matrix.Identity(4)]
        s.mats = {}
        s.r = random.Random(seme)
        s.bruciato, s.deforma = bruciato, deforma
        s.ogg = []

    # ---- posizione dei sottogruppi
    def spingi(s, x=0, y=0, z=0, rot=0, sc=1, rx=0, ry=0):
        m = (Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rot), 4, 'Z') @ Matrix.Rotation(math.radians(ry), 4, 'Y')
             @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Diagonal((sc, sc, sc, 1)))
        s.T.append(s.T[-1] @ m)

    def togli(s):
        s.T.pop()

    # ---- materiali
    def vernice(s, nome, col, rough=.62, metal=0., usura=.55, sporco=.55, ruggine=.12, var=.16, scala=1., img=None, ao=1.6,
                brucia=None, luce=None, strisce=.0, bump=.0):
        """vernice navale/militare: tinta con variazioni, spigoli consumati piu chiari, sporco negli angoli, ruggine"""
        if nome in s.mats:
            return s.mats[nome]
        m = bpy.data.materials.new(nome); m.use_nodes = True
        t = m.node_tree; N = t.nodes; L = t.links
        N.clear()
        out = N.new('ShaderNodeOutputMaterial'); bs = N.new('ShaderNodeBsdfPrincipled')
        L.new(bs.outputs[0], out.inputs[0])
        bs.inputs['Roughness'].default_value = rough; bs.inputs['Specular IOR Level'].default_value = .22 if img else .5; bs.inputs['Metallic'].default_value = metal
        geo = N.new('ShaderNodeNewGeometry')

        def noise(sc, det=3, stretch=None, off=0):
            mp = N.new('ShaderNodeMapping'); L.new(geo.outputs['Position'], mp.inputs[0])
            mp.inputs['Location'].default_value = (off, off * 1.7, off * .3)
            if stretch: mp.inputs['Scale'].default_value = stretch
            n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = sc * scala; n.inputs['Detail'].default_value = det
            L.new(mp.outputs[0], n.inputs['Vector']); return n.outputs[0]

        def ramp(x, a, b, c=0., d=1.):
            r = N.new('ShaderNodeMapRange'); r.interpolation_type = 'SMOOTHSTEP'
            L.new(x, r.inputs[0]); r.inputs[1].default_value = a; r.inputs[2].default_value = b
            r.inputs[3].default_value = c; r.inputs[4].default_value = d; return r.outputs[0]

        def math_(op, a, b):
            r = N.new('ShaderNodeMath'); r.operation = op; r.use_clamp = False
            for i, v in enumerate((a, b)):
                if isinstance(v, (int, float)): r.inputs[i].default_value = v
                else: L.new(v, r.inputs[i])
            return r.outputs[0]

        def mix(fac, a, b, tipo='MIX'):
            r = N.new('ShaderNodeMix'); r.data_type = 'RGBA'; r.blend_type = tipo; r.clamp_result = False
            for i, v in ((0, fac), (6, a), (7, b)):
                if isinstance(v, (int, float)): r.inputs[i].default_value = v
                elif isinstance(v, tuple): r.inputs[i].default_value = (*v[:3], 1)
                else: L.new(v, r.inputs[i])
            return r.outputs[2]

        c = srgb(col)
        if img:
            im = N.new('ShaderNodeTexImage'); im.image = bpy.data.images.load(img); im.extension = 'EXTEND'
            mp = N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1 / s.w, 1 / s.h, 1)
            mp.inputs['Location'].default_value = (.5, .5, 0)
            L.new(geo.outputs['Position'], mp.inputs[0]); L.new(mp.outputs[0], im.inputs[0]); base = im.outputs[0]
        else:
            base = c
        # variazione larga + fine
        v = math_('ADD', ramp(noise(.22, 3, off=3), .3, .7, -var, var), ramp(noise(1.3, 4, off=9), .3, .7, -var * .5, var * .5))
        if strisce:
            v = math_('ADD', v, ramp(noise(1., 3, (3.2, .22, 1), 5), .35, .7, -strisce, strisce))
        v = math_('ADD', v, 1.)
        vv = N.new('ShaderNodeCombineColor'); [L.new(v, vv.inputs[i]) for i in range(3)]
        cur = mix(1., base, vv.outputs[0], 'MULTIPLY')
        # ruggine
        if ruggine:
            ru = math_('MULTIPLY', ramp(noise(.9, 5, off=33), .56, .72), ramp(noise(3.5, 3, off=40), .35, .65))
            cur = mix(math_('MULTIPLY', ru, ruggine), cur, srgb('#6e4a30'))
        # bruciato: fuliggine, cenere e un po' della tinta di prima; gli spigoli restano di lamiera nuda
        b = s.bruciato if brucia is None else brucia
        if b:
            q = ramp(noise(.20, 3, off=55), .66 - .52 * b, .86 - .52 * b)
            nero = mix(ramp(noise(.45, 4, off=60), .34, .72), srgb('#201f1e'), srgb('#585552'))
            nero = mix(math_('MULTIPLY', ramp(noise(.16, 3, off=71), .52, .70), .30), nero, srgb('#6b5140'))
            nero = mix(math_('MULTIPLY', ramp(noise(1.6, 4, off=77), .56, .70), .55), nero, srgb('#8f8b84'))
            cur = mix(q, cur, nero)
        # spigoli consumati
        if usura:
            be = N.new('ShaderNodeBevel'); be.samples = 6; be.inputs[0].default_value = .22 * scala
            dt = N.new('ShaderNodeVectorMath'); dt.operation = 'DOT_PRODUCT'
            L.new(be.outputs[0], dt.inputs[0]); L.new(geo.outputs['Normal'], dt.inputs[1])
            e = ramp(dt.outputs['Value'], .995, .86)
            e = math_('MULTIPLY', e, ramp(noise(1.1, 3, off=21), .25, .6, .35, 1.))
            chiaro = srgb('#a39f97') if b else tuple(min(1, x * 1.6 + .10) for x in c)
            cur = mix(math_('MULTIPLY', e, usura), cur, chiaro)
        # sporco e occlusione negli angoli
        if sporco:
            a = N.new('ShaderNodeAmbientOcclusion'); a.samples = 8; a.inputs['Distance'].default_value = ao
            d = ramp(a.outputs['AO'], .95, .3, 0., sporco)
            cur = mix(d, cur, mix(1., cur, srgb('#4a4640'), 'MULTIPLY'))
        L.new(cur, bs.inputs['Base Color'])
        if bump:
            bu = N.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = bump; bu.inputs['Distance'].default_value = .3
            L.new(noise(1.4, 4, off=80), bu.inputs['Height']); L.new(bu.outputs[0], bs.inputs['Normal'])
        if luce:
            bs.inputs['Emission Color'].default_value = (*srgb(luce[0]), 1)
            L.new(math_('MULTIPLY', ramp(noise(.55, 4, off=91), .50, .72), luce[1]), bs.inputs['Emission Strength'])
        s.mats[nome] = m
        return m

    # ---- geometria
    def _ogg(s, bm, mat, bev=0., seg=2, ang=30, smusso_ang=32, foglia=False):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bev > 0:
            ed = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(smusso_ang)]
            if ed:
                bmesh.ops.bevel(bm, geom=ed, offset=bev, segments=seg, profile=.6, affect='EDGES', clamp_overlap=True)
        bm.transform(s.T[-1])
        if s.T[-1].determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        if s.deforma and not foglia:
            from mathutils import noise as nz
            for v in bm.verts:
                q = v.co * .16
                v.co += Vector(nz.noise_vector(q + Vector((7, 3, 1)))) * s.deforma + Vector(nz.noise_vector(q * 4)) * s.deforma * .3
        me = bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free()
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        me.set_sharp_from_angle(angle=math.radians(ang))
        o = bpy.data.objects.new('o', me); me.materials.append(mat)
        s.scena.collection.objects.link(o); s.ogg.append(o)
        return o

    def scatola(s, c, d, mat, bev=.25, rot=0, rx=0, ry=0, cima=1., cimay=None, seg=2):
        """c = centro della base, d = lati; cima = quanto si stringe in alto"""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        cy = cima if cimay is None else cimay
        for v in bm.verts:
            up = v.co.z > 0
            v.co = Vector((v.co.x * d[0] * (cima if up else 1), v.co.y * d[1] * (cy if up else 1), (v.co.z + .5) * d[2]))
        bm.transform(Matrix.Translation(c) @ Matrix.Rotation(math.radians(rot), 4, 'Z') @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X'))
        return s._ogg(bm, mat, min(bev, min(d) * .45), seg)

    def cil(s, c, r, h, mat, r2=None, seg=32, bev=.15, sx=1., sy=1., rot=0):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
        bm.transform(Matrix.Translation((c[0], c[1], c[2] + h / 2)) @ Matrix.Rotation(math.radians(rot), 4, 'Z') @ Matrix.Diagonal((sx, sy, 1, 1)))
        return s._ogg(bm, mat, min(bev, h * .4, r * .4), 2)

    def tubo(s, a, b, r, mat, r2=None, seg=16, bev=.0):
        a, b = Vector(a), Vector(b); d = b - a
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
        bm.transform(Matrix.Translation((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4())
        return s._ogg(bm, mat, bev, 2, ang=50)

    def palla(s, c, r, mat, seg=20, taglia=None, rot=0):
        """ellissoide; r = numero o terna"""
        r = (r, r, r) if np.isscalar(r) else r
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg // 2), radius=1)
        bm.transform(Matrix.Translation(c) @ Matrix.Rotation(math.radians(rot), 4, 'Z') @ Matrix.Diagonal((*r, 1)))
        return s._ogg(bm, mat, ang=180)

    def anello(s, c, R, r, mat, seg=48, sz=1., a0=0, a1=360, sq=False):
        """toro (o parapetto a sezione rettangolare con sq=(spessore, altezza)) su un arco"""
        bm = bmesh.new(); chiuso = abs(a1 - a0) >= 359.9
        n = max(3, int(seg * abs(a1 - a0) / 360)); sez = 10
        P = ([(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)] if sq else [(math.cos(k / sez * math.tau), math.sin(k / sez * math.tau)) for k in range(sez)])
        rows = []
        for i in range(n if chiuso else n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            if sq: rows.append([bm.verts.new((c[0] + math.cos(a) * (R + p[0] * sq[0]), c[1] + math.sin(a) * (R + p[0] * sq[0]), c[2] + p[1] * sq[1])) for p in P])
            else: rows.append([bm.verts.new((c[0] + math.cos(a) * (R + p[0] * r), c[1] + math.sin(a) * (R + p[0] * r), c[2] + p[1] * r * sz)) for p in P])
        m = len(P)
        for i in range(len(rows) if chiuso else len(rows) - 1):
            A, B = rows[i], rows[(i + 1) % len(rows)]
            for k in range(m): bm.faces.new((A[k], A[(k + 1) % m], B[(k + 1) % m], B[k]))
        if not chiuso:
            bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1])
        return s._ogg(bm, mat, .1 if sq else 0, 2, ang=40)

    def prisma(s, pts, z0, z1, mat, bev=.25, sotto=1., seg=2):
        """sagoma 2D estrusa; sotto = quanto si stringe la base (scafi)"""
        bm = bmesh.new()
        lo = [bm.verts.new((p[0] * sotto, p[1] * (1 - (1 - sotto) * .35), z0)) for p in pts]; hi = [bm.verts.new((p[0], p[1], z1)) for p in pts]
        n = len(pts)
        bm.faces.new(hi); bm.faces.new(lo[::-1])
        for i in range(n): bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
        return s._ogg(bm, mat, bev, seg)

    def cordone(s, pts, z, r, mat, sez=12):
        """bordo tondo chiuso lungo una sagoma (falchetta, corrimano dei carri): senza, il piano arriva vivo al taglio e sembra cartone"""
        P = [Vector((p[0], p[1], z)) for p in pts]
        P = [p for i, p in enumerate(P) if (p - P[i - 1]).length > .05]
        bm = bmesh.new(); rows = []; n = len(P)
        for i, p in enumerate(P):
            t = (P[(i + 1) % n] - P[i - 1]).normalized(); lato = Vector((-t.y, t.x, 0))
            rows.append([bm.verts.new(p + lato * math.cos(k / sez * math.tau) * r + Vector((0, 0, math.sin(k / sez * math.tau) * r))) for k in range(sez)])
        for i in range(n):
            A, B = rows[i], rows[(i + 1) % n]
            for k in range(sez): bm.faces.new((A[k], A[(k + 1) % sez], B[(k + 1) % sez], B[k]))
        return s._ogg(bm, mat, ang=180)

    def buca(s, o, altri):
        """toglie da o i volumi in altri (booleana)"""
        bpy.context.view_layer.update()
        for k in altri:
            md = o.modifiers.new('b', 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.object = k; md.solver = 'EXACT'
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        o.modifiers.clear(); o.data = me
        me.set_sharp_from_angle(angle=math.radians(30))
        for k in altri:
            bpy.data.objects.remove(k); s.ogg.remove(k)

    def solo_ombra(s, o):
        """il pezzo non si vede ma fa ombra: serve per le torrette che sono sprite a parte"""
        o.visible_camera = False; o.visible_glossy = False
        return o

    # ---- pezzi piccoli riusabili
    def sacco(s, x, y, z, rot, mat, l=3., w=1.7, h=1.1):
        j = s.r.uniform
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=3, use_grid_fill=True)
        for v in bm.verts:
            q = v.co * 2                                   # -1..1
            f = 1 - .30 * abs(q.x) ** 4
            zz = q.z * (1 - .45 * max(abs(q.x) ** 3, abs(q.y) ** 2.4))
            v.co = Vector((q.x * l / 2, q.y * w / 2 * f, zz * h / 2))
        bm.transform(Matrix.Translation((x + j(-.12, .12), y + j(-.12, .12), z + h / 2)) @ Matrix.Rotation(math.radians(rot + j(-7, 7)), 4, 'Z') @ Matrix.Rotation(math.radians(j(-6, 6)), 4, 'X'))
        return s._ogg(bm, mat, ang=180)

    def giro_sacchi(s, R, z, mats, l=3., vuoto=None, cx=0, cy=0, strati=2, w=1.8):
        for k in range(strati):
            RR = R - k * .28; n = int(math.tau * RR / (l * .93))
            for i in range(n):
                a = (i + (.5 if k % 2 else 0)) / n * 360
                if vuoto and any(abs((a - v0 + 180) % 360 - 180) < v1 for v0, v1 in vuoto): continue
                t = math.radians(a)
                s.sacco(cx + math.cos(t) * RR, cy + math.sin(t) * RR, z + k * .85, a + 90, s.r.choice(mats), l, w)

    def uomo(s, x, y, z, rot, divisa, elmo, pelle, k=1., braccia=True):
        s.spingi(x, y, z, rot, k)
        s.palla((0, 0, 1.2), (1.35, .72, .8), divisa, 14)
        if braccia:
            for q in (-1, 1): s.tubo((q * 1.15, .1, 1.2), (q * .75, 1.7, 1.), .34, divisa, .26, 8); s.palla((q * .72, 1.85, 1.), .3, pelle, 8)
        s.palla((0, .15, 2.1), (.62, .68, .5), elmo, 14)
        s.anello((0, .15, 1.95), .62, .13, elmo, 16)
        s.togli()

    # ---- luce, scatto, rifinitura
    def scatta(s, file, ss=3, campioni=40, contrasto=1.12, satura=1.10, bordo=.22, nitido=70, sole=2.75, cielo=.62, post=None, quota=False, larg_bordo=1.0, margine=1.0):
        sc = s.scena
        su = bpy.data.lights.new('sole', 'SUN'); su.energy = sole; su.angle = .02; su.color = (1, .945, .85)
        so = bpy.data.objects.new('sole', su); so.rotation_euler = SOLE.to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(so)
        w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; N = w.node_tree.nodes; L = w.node_tree.links
        bg = N['Background']; tc = N.new('ShaderNodeTexCoord'); sep = N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Generated'], sep.inputs[0])
        cr = N.new('ShaderNodeValToRGB'); mr = N.new('ShaderNodeMapRange'); L.new(sep.outputs[2], mr.inputs[0]); mr.inputs[1].default_value = -1; mr.inputs[2].default_value = 1
        L.new(mr.outputs[0], cr.inputs[0]); el = cr.color_ramp.elements
        el[0].position = .42; el[0].color = (.10, .16, .18, 1); el[1].position = 1; el[1].color = (.55, .74, 1.0, 1)
        e = el.new(.56); e.color = (.80, .88, .95, 1)
        L.new(cr.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = cielo
        c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.clip_end = 1000; c.ortho_scale = max(s.w, s.h) * margine
        co = bpy.data.objects.new('c', c); co.location = (0, 0, 300); sc.collection.objects.link(co); sc.camera = co
        r = sc.render; r.engine = 'CYCLES'; cy = sc.cycles; cy.device = 'CPU'; cy.samples = campioni; cy.use_denoising = True; cy.denoiser = 'OPENIMAGEDENOISE'
        cy.max_bounces = 4; cy.diffuse_bounces = 2; cy.glossy_bounces = 2; cy.use_adaptive_sampling = True; cy.adaptive_threshold = .02
        r.threads_mode = 'FIXED'; r.threads = THREADS; r.film_transparent = True; cy.pixel_filter_type = 'BLACKMAN_HARRIS'; cy.filter_width = 1.2
        r.resolution_x, r.resolution_y = int(round(s.w * s.scale * ss)), int(round(s.h * s.scale * ss)); r.resolution_percentage = 100
        sc.view_settings.view_transform = 'Standard'; sc.display_settings.display_device = 'sRGB'
        r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'; r.image_settings.color_depth = '16'
        raw = os.path.join(TMP, 'raw.png'); r.filepath = raw
        bpy.ops.render.render(write_still=True)
        a = leggi16(raw)
        z = None
        if quota:                                        # seconda passata: la quota z di ogni punto, per la linea d'acqua
            m = bpy.data.materials.new('quota'); m.use_nodes = True; N = m.node_tree.nodes; L = m.node_tree.links; N.clear()
            g = N.new('ShaderNodeNewGeometry'); sp = N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Position'], sp.inputs[0])
            mr = N.new('ShaderNodeMapRange'); L.new(sp.outputs[2], mr.inputs[0]); mr.inputs[1].default_value = -20; mr.inputs[2].default_value = 20
            em = N.new('ShaderNodeEmission'); L.new(mr.outputs[0], em.inputs[0]); o = N.new('ShaderNodeOutputMaterial'); L.new(em.outputs[0], o.inputs[0])
            sc.view_layers[0].material_override = m; cy.samples = 4; cy.use_denoising = False; sc.view_settings.view_transform = 'Raw'
            q = os.path.join(TMP, 'z.png'); r.filepath = q; bpy.ops.render.render(write_still=True)
            z = leggi16(q)[..., 0] * 40 - 20
        if post: a = post(a, z)
        im = riduci(a, int(round(s.w * s.scale)), int(round(s.h * s.scale)))
        im = rifinisci(im, contrasto, satura, bordo, nitido, larg_bordo)
        Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype('uint8'), 'RGBA').save(file, optimize=True)
        return file


def leggi16(f):
    im = bpy.data.images.load(f, check_existing=False); im.colorspace_settings.name = 'Non-Color'
    w, h = im.size; a = np.empty(w * h * 4, 'f4'); im.pixels.foreach_get(a); bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1].astype(float)


def riduci(a, w, h):
    """rimpicciolisce con l'alfa premoltiplicato: niente aloni"""
    p = a.copy(); p[..., :3] *= p[..., 3:]
    ch = [np.asarray(Image.fromarray(p[..., i].astype('f4'), 'F').resize((w, h), Image.LANCZOS)) for i in range(4)]
    p = np.stack(ch, -1).astype(float); al = np.clip(p[..., 3], 0, 1); al[al < .015] = 0
    c = np.where(al[..., None] > 0, p[..., :3] / np.maximum(al[..., None], 1e-4), 0)
    return np.dstack([np.clip(c, 0, 1), al])


def rifinisci(im, contrasto, satura, bordo, nitido, larg=1.0):
    c, al = im[..., :3], im[..., 3]
    # colore spinto oltre il bordo, cosi nitidezza e filtri non pescano nero
    k = gaussian_filter(al, 1.2)[..., None] + 1e-4
    c = np.where(al[..., None] > .5, c, gaussian_filter(c * al[..., None], (1.2, 1.2, 0)) / k)
    if nitido:
        c = c + (c - gaussian_filter(c, (.8, .8, 0))) * nitido / 100
    c = np.clip(c, 0, 1)
    c = np.clip((c - .42) * contrasto + .42, 0, 1)
    g = c @ np.array([.3, .59, .11]); c = np.clip(g[..., None] + (c - g[..., None]) * satura, 0, 1)
    if bordo:                                            # filo di luce dal lato del sole, filo d'ombra dall'altro
        d = max(1, int(round(larg)))
        su = np.roll(np.roll(al, d, 0), d, 1); giu = np.roll(np.roll(al, -d, 0), -d, 1)
        lu = np.clip(al - su, 0, 1)[..., None]; om = np.clip(al - giu, 0, 1)[..., None]
        c = c + (1 - c) * lu * bordo * np.array([1, .97, .88]); c = c * (1 - om * bordo * 1.3)
    return np.dstack([np.clip(c, 0, 1), al])


def liscia(pts, n=8):
    """curva chiusa morbida (Catmull-Rom) che passa per i punti"""
    out = []; m = len(pts)
    for i in range(m):
        p0, p1, p2, p3 = (np.array(pts[(i + k) % m], float) for k in (-1, 0, 1, 2))
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)))
    return out


def scafo(stazioni, n=10):
    """sagoma simmetrica da [(y, mezza larghezza)...] dalla prua alla poppa"""
    ys = np.array([q[0] for q in stazioni], float); xs = np.array([q[1] for q in stazioni], float)
    from scipy.interpolate import PchipInterpolator
    f = PchipInterpolator(-ys, xs); yy = np.concatenate([np.linspace(-ys[i], -ys[i + 1], n, endpoint=False) for i in range(len(ys) - 1)] + [[-ys[-1]]])
    d = [(float(f(v)), float(-v)) for v in yy]
    return [p for p in d if p[0] > 1e-3 or p is d[0]] + [(-x, y) for x, y in reversed(d) if x > 1e-3]


def restringi(pts, k):
    """sposta la sagoma verso l'interno di k unita"""
    n = len(pts); area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n)); sg = 1 if area > 0 else -1
    out = []
    for i in range(n):
        a, b, c = (np.array(pts[(i + j) % n], float) for j in (-1, 0, 1))
        u, v = b - a, c - b; u /= np.hypot(*u) + 1e-9; v /= np.hypot(*v) + 1e-9
        nn = np.array([-(u[1] + v[1]), u[0] + v[0]]) * sg; nn /= np.hypot(*nn) + 1e-9
        q = b + nn * k / max(.4, nn @ (np.array([-u[1], u[0]]) * sg))
        if abs(b[0]) > 1e-3 and q[0] * b[0] <= .02: continue                # punta stretta: i due lati si incrocerebbero
        out.append(tuple(q))
    return out


def foglio(files, scala, fuori, fondi=('#1a5f80', '#d9c79c', '#3c6b3a'), colonne=None, sopra=None, larg=1900):
    """foglio di prova: ogni sprite sui fondi del gioco, ingrandito 'scala' volte"""
    ims = [Image.open(f).convert('RGBA') if isinstance(f, str) else f for f in files]
    ims = [i.resize((max(1, int(i.width * scala)), max(1, int(i.height * scala))), Image.LANCZOS) for i in ims]
    righe = []; r = []; x = 0
    for i in ims:
        if x + i.width + 12 > larg and r: righe.append(r); r = []; x = 0
        r.append(i); x += i.width + 12
    righe.append(r)
    H = sum(max(i.height for i in r) + 12 for r in righe); W = max(sum(i.width + 12 for i in r) for r in righe)
    out = Image.new('RGB', (W, H * len(fondi)))
    for k, f in enumerate(fondi):
        t = Image.new('RGBA', (W, H), f); y = 0
        for r in righe:
            x = 6
            for i in r:
                om = Image.new('RGBA', i.size, (0, 0, 0, 0)); om.putalpha(i.getchannel('A').filter(ImageFilter.GaussianBlur(2)).point(lambda v: int(v * .38)))
                t.alpha_composite(om, (min(W - i.width, x + 6), min(H - i.height, y + 8))); t.alpha_composite(i, (x, y + 6)); x += i.width + 12
            y += max(i.height for i in r) + 12
        out.paste(t.convert('RGB'), (0, H * k))
    out.save(fuori); return out.size
