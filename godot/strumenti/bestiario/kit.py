"""Kit del bestiario: forme, vernici e scatto per nemici e boss inventati (macchine, mutanti, alieni).

Tutto in unita' di gioco: x a destra, y verso il muso (in alto nell'immagine), z verso chi guarda. Luce, scatto e forme di base
arrivano da ../sprite (banco.py, forme.py); qui le vernici sono procedurali: sporco nelle fessure, spigoli consumati e pannelli
si calcolano da soli, senza dipingere una tela per ogni pezzo.
"""
import os
import sys
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(QUI, '..', 'sprite')]
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFilter
import banco as B
import forme as F
from tela import rgb, rumore

ANTRACITE, ARANCIO, CREMA = '#525c64', '#e8731c', '#d9d2bd'      # la Black Tide


def lin(c, alfa=1.0):
    v = [q / 255 for q in rgb(c)]
    return (*[x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v], alfa)


class Nodi:
    """Un materiale a nodi scritto in poche righe. Le coordinate sono quelle del soggetto, quindi non scivolano quando rolla."""

    def __init__(s, nome):
        s.m = bpy.data.materials.new(nome)
        s.m.use_nodes = True
        s.t = s.m.node_tree
        s.b = s.t.nodes['Principled BSDF']
        s.tc = s.n('ShaderNodeTexCoord')
        s.tc.object = bpy.data.objects['perno']
        s.pos = s.tc.outputs['Object']

    def n(s, tipo, **k):
        x = s.t.nodes.new(tipo)
        for a, v in k.items():
            setattr(x, a, v)
        return x

    def l(s, da, a):
        s.t.links.new(da, a)

    def mat(s, op, a, b=0.0, c=None, limita=False):
        x = s.n('ShaderNodeMath', operation=op, use_clamp=limita)
        for i, v in enumerate((a, b) if c is None else (a, b, c)):
            if hasattr(v, 'links'):
                s.l(v, x.inputs[i])
            else:
                x.inputs[i].default_value = v
        return x.outputs[0]

    def rampa(s, v, da, a, b0=0.0, b1=1.0):
        x = s.n('ShaderNodeMapRange')
        x.interpolation_type = 'SMOOTHSTEP'
        for k, q in (('From Min', da), ('From Max', a), ('To Min', b0), ('To Max', b1)):
            x.inputs[k].default_value = q
        s.l(v, x.inputs['Value'])
        return x.outputs[0]

    def rum(s, scala, dettaglio=3.0, allunga=(1, 1, 1), seme=0.0, tipo='noise'):
        mp = s.n('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = allunga
        mp.inputs['Location'].default_value = (seme * 7.3, seme * 3.1, seme)
        s.l(s.pos, mp.inputs[0])
        if tipo == 'noise':
            x = s.n('ShaderNodeTexNoise')
            x.inputs['Detail'].default_value = dettaglio
        else:
            x = s.n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE' if tipo == 'vene' else 'F1')
        x.inputs['Scale'].default_value = 1.0 / scala
        s.l(mp.outputs[0], x.inputs['Vector'])
        return x.outputs[0]

    def mesci(s, a, b, f, modo='MIX'):
        x = s.n('ShaderNodeMix', data_type='RGBA', blend_type=modo)
        for i, v in ((0, f), (6, a), (7, b)):
            if hasattr(v, 'links'):
                s.l(v, x.inputs[i])
            elif i == 0:
                x.inputs[0].default_value = v
            else:
                x.inputs[i].default_value = lin(v) if isinstance(v, str) else v
        return x.outputs[2]

    def occlusione(s, dist):
        x = s.n('ShaderNodeAmbientOcclusion', samples=6)
        x.inputs['Distance'].default_value = dist
        return x.outputs['AO']

    def spigolo(s, r):
        """1 sugli spigoli vivi: confronta la normale vera con quella smussata."""
        bv, g, d = s.n('ShaderNodeBevel', samples=4), s.n('ShaderNodeNewGeometry'), s.n('ShaderNodeVectorMath', operation='DOT_PRODUCT')
        bv.inputs['Radius'].default_value = r
        s.l(bv.outputs[0], d.inputs[0])
        s.l(g.outputs['Normal'], d.inputs[1])
        return s.mat('SUBTRACT', 1.0, d.outputs['Value'])


def perno():
    BOMBATE.clear()
    e = bpy.data.objects.new('perno', None)
    bpy.context.collection.objects.link(e)
    return e


# ---------- vernici ----------
def vernice(colore, chiaro=None, usura=.6, pannelli=None, sporco=.6, ruvido=.45, metallo=.25, scala=9.0, seme=1, strisce=None, lustro=.15, spigoli=.28):
    """Lamiera dipinta. pannelli = passo (x, y) dei giunti; strisce = (colore, passo, angolo) per le fasce di pericolo."""
    s = Nodi('vernice')
    base = s.mesci(colore, s.mesci(colore, '#000000', .42), s.rampa(s.rum(scala, 4, seme=seme), .35, .75))
    base = s.mesci(base, s.mesci(colore, '#ffffff', .22), s.rampa(s.rum(scala * .22, 3, (3, .5, 1), seme + 1), .55, .85, 0, .5))
    if strisce:
        sep = s.n('ShaderNodeSeparateXYZ')
        s.l(s.pos, sep.inputs[0])
        a = np.radians(strisce[2])
        u = s.mat('ADD', s.mat('MULTIPLY', sep.outputs[0], np.cos(a)), s.mat('MULTIPLY', sep.outputs[1], np.sin(a)))
        q = s.mat('PINGPONG', u, strisce[1])
        base = s.mesci(base, strisce[0], s.rampa(q, strisce[1] * .47, strisce[1] * .53))
    if pannelli:
        sep = s.n('ShaderNodeSeparateXYZ')
        s.l(s.pos, sep.inputs[0])
        for asse, passo in enumerate(pannelli):
            if passo:
                q = s.mat('PINGPONG', s.mat('ADD', sep.outputs[asse], passo * .5), passo * .5)      # simmetrico rispetto all'asse
                base = s.mesci(base, '#0b0d0f', s.rampa(q, .14, .05, 0, .3))      # giunti appena accennati: fitti e scuri sembrano carta a quadretti
    ao = s.rampa(s.occlusione(2.6), .35, .95)
    base = s.mesci(base, s.mesci(base, '#0d0b09', sporco), s.mat('SUBTRACT', 1.0, ao))
    graffio = s.mat('MULTIPLY', s.rampa(s.spigolo(spigoli), .02, .12), s.rampa(s.rum(1.6, 3, seme=seme + 2), .62 - usura * .4, .72 - usura * .3), limita=True)
    base = s.mesci(base, chiaro or s.mesci(colore, '#f2ead8', .62), s.mat('MULTIPLY', graffio, .9))
    s.l(base, s.b.inputs['Base Color'])
    s.l(s.mat('ADD', metallo, s.mat('MULTIPLY', graffio, .4)), s.b.inputs['Metallic'])
    s.l(s.rampa(s.rum(3.0, 3, seme=seme + 3), .2, .8, ruvido - .1, ruvido + .2), s.b.inputs['Roughness'])
    s.b.inputs['Coat Weight'].default_value = lustro
    return s.m


def metallo(colore='#7c8286', ruvido=.35, sporco=.6, seme=5):
    return vernice(colore, usura=.4, sporco=sporco, ruvido=ruvido, metallo=.85, scala=4, seme=seme, lustro=0)


def pelle(colore, scuro, macchie=None, vene=None, scaglie=0.0, grana=2.2, umido=.6, luce=None, seme=1, scala=7.0, bordo=None):
    """Carne, chitina, alghe. macchie = colore delle chiazze; vene = (colore, passo, forza di luce); luce = (colore, forza) dei puntini accesi;
    scaglie = passo delle placche in rilievo; bordo = colore di taglio, come luce che attraversa la pelle."""
    s = Nodi('pelle')
    base = s.mesci(scuro, colore, s.rampa(s.rum(scala, 4, seme=seme), .3, .7))
    if macchie:
        base = s.mesci(base, macchie, s.rampa(s.rum(scala * .55, 3, seme=seme + 4), .54, .64))
    ao = s.rampa(s.occlusione(3.2), .3, .95)
    base = s.mesci(s.mesci(base, scuro, .75), base, ao)
    alto = s.rum(grana, 4, seme=seme + 2)
    if scaglie:
        v = s.rampa(s.rum(scaglie, tipo='vene', seme=seme), 0.0, .16)
        base = s.mesci(s.mesci(base, scuro, .8), base, v)
        alto = s.mat('ADD', s.mat('MULTIPLY', alto, .4), s.mat('MULTIPLY', v, .8))
    if bordo:
        fr = s.n('ShaderNodeLayerWeight')
        fr.inputs[0].default_value = .35
        base = s.mesci(base, bordo, s.rampa(fr.outputs['Facing'], .35, 1.0, 0, .8))
    emette, forza = None, 0
    if vene:
        q = s.rampa(s.rum(vene[1], tipo='vene', seme=seme + 6), .055, .0)
        q = s.mat('MULTIPLY', q, s.rampa(s.rum(vene[1] * 2.4, 2, seme=seme + 7), .38, .6))
        base = s.mesci(base, vene[0], q)
        emette, forza = (vene[0], q), vene[2]
    if luce:
        q = s.rampa(s.rum(2.6, tipo='punti', seme=seme + 9), .24, .12)
        q = s.mat('MULTIPLY', q, s.rampa(s.rum(9, 2, seme=seme + 8), .5, .62))
        base = s.mesci(base, luce[0], q)
        if not emette:
            emette, forza = (luce[0], q), luce[1]
    s.l(base, s.b.inputs['Base Color'])
    if emette:
        s.b.inputs['Emission Color'].default_value = lin(emette[0])
        s.l(s.mat('MULTIPLY', emette[1], forza), s.b.inputs['Emission Strength'])
    bu = s.n('ShaderNodeBump')
    bu.inputs['Distance'].default_value = .5
    bu.inputs['Strength'].default_value = .55
    s.l(alto, bu.inputs['Height'])
    s.l(bu.outputs[0], s.b.inputs['Normal'])
    s.b.inputs['Roughness'].default_value = .42
    s.b.inputs['Coat Weight'].default_value = umido
    s.b.inputs['Coat Roughness'].default_value = .18
    return s.m


def acceso(colore, forza=2.2, cuore=None):
    """Luce propria: occhi, reattori, finestre. cuore = colore al centro, visto di fronte."""
    s = Nodi('acceso')
    c = lin(colore)
    if cuore:
        fr = s.n('ShaderNodeLayerWeight')
        fr.inputs[0].default_value = .5
        q = s.mesci(cuore, colore, s.rampa(fr.outputs['Facing'], .1, .7))
        s.l(q, s.b.inputs['Emission Color'])
    else:
        s.b.inputs['Emission Color'].default_value = c
    s.b.inputs['Base Color'].default_value = c
    s.b.inputs['Emission Strength'].default_value = forza
    s.b.inputs['Roughness'].default_value = .25
    return s.m


def lucido(colore, ruvido=.12, metallo=.0, bordo=None):
    """Vetro scuro, gusci alieni, calotte: riflessi netti."""
    s = Nodi('lucido')
    base = lin(colore)
    if bordo:
        fr = s.n('ShaderNodeLayerWeight')
        fr.inputs[0].default_value = .4
        s.l(s.mesci(colore, bordo, s.rampa(fr.outputs['Facing'], .3, .95)), s.b.inputs['Base Color'])
    else:
        s.b.inputs['Base Color'].default_value = base
    s.b.inputs['Roughness'].default_value = ruvido
    s.b.inputs['Metallic'].default_value = metallo
    s.b.inputs['Coat Weight'].default_value = 1
    return s.m


def velo(colore, alfa=.45, luce=0.0, vene=None):
    """Membrana: ali d'insetto, pinne, bolle. Si vede quello che c'e' sotto."""
    s = Nodi('velo')
    base = s.mesci(colore, '#ffffff', s.rampa(s.rum(5, 2), .3, .8, 0, .25))
    a = alfa
    if vene:
        q = s.rampa(s.rum(vene[1], tipo='vene', seme=3), .06, .015)
        base = s.mesci(base, vene[0], q)
        s.l(s.rampa(q, 0, 1, alfa, .95), s.b.inputs['Alpha'])
    else:
        s.b.inputs['Alpha'].default_value = a
    s.l(base, s.b.inputs['Base Color'])
    s.b.inputs['Roughness'].default_value = .2
    s.b.inputs['Coat Weight'].default_value = 1
    if luce:
        s.b.inputs['Emission Color'].default_value = lin(colore)
        s.b.inputs['Emission Strength'].default_value = luce
    return s.m


# ---------- forme ----------
def _coppia(fn, spec):
    """fn(lato) per i due lati, o solo per il destro."""
    return [fn(q) for q in ((1, -1) if spec else (1,))]


# Le lastre non sono mai piatte: in cima sono bombate e hanno l'orlo tondo, cosi' il sole le modella (ART-BIBLE, «Volume»).
BOMBATE = []                     # le lastre gia' fatte nella scena: chi ci si appoggia ne segue la curva
RAGGIO, GONFIO = 3.2, .5         # larghezza del raccordo dall'orlo (unita') e altezza della pancia rispetto al raccordo


def _bordo(P, q):
    """Distanza di ogni punto di q dall'orlo del poligono P, e se ci sta dentro."""
    a, b = P, np.roll(P, -1, 0)
    ab, aq = b - a, q[:, None, :] - a[None]
    t = np.clip((aq * ab).sum(-1) / np.maximum((ab * ab).sum(-1), 1e-9), 0, 1)
    d = np.linalg.norm(aq - t[..., None] * ab, axis=-1).min(1)
    sale = (a[None, :, 1] > q[:, 1:2]) != (b[None, :, 1] > q[:, 1:2])
    x = a[:, 0] + (q[:, 1:2] - a[:, 1]) * ab[:, 0] / np.where(ab[:, 1] == 0, 1e-9, ab[:, 1])
    return d, ((sale & (q[:, 0:1] < x)).sum(1) % 2).astype(bool)


def _pancia(d, raggio):
    k = np.clip(d / max(raggio, 1e-6), 0, 1)
    return np.sqrt(1 - (1 - k) ** 2)


def appoggio(q, z):
    """Di quanto va alzato, punto per punto, qualcosa che sta a quota z sopra le lastre gia' fatte."""
    q = np.asarray(q, float)
    su = np.zeros(len(q))
    for b in BOMBATE:
        if b['z1'] <= z + .3:
            d, dentro = _bordo(b['P'], q)
            su = np.where(dentro, np.maximum(su, b['H'] * _pancia(d, b['R']) + b['su']), su)
    return su


def alza(p):
    """Lo stesso punto (x, y, z), salito quanto la pancia della lastra che ha sotto: occhi, luci e canne restano in vista."""
    return (p[0], p[1], p[2] + float(appoggio([p[:2]], p[2])[0]))


def bombata(pts, z0, z1, mat, gonfio=None, nome='lastra'):
    """Lastra di pianta qualsiasi con la cima a cuscino. gonfio < 0 = a conca (membrane tese fra le ossa)."""
    from mathutils.geometry import delaunay_2d_cdt
    P = np.array(pts, float)
    lati = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1)
    area = .5 * abs((P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]).sum())
    largo = 2 * area / max(lati.sum(), 1e-6)
    passo = float(np.clip(largo / 7, .25, .7))
    orlo = []
    for i, L in enumerate(lati):
        n = max(1, int(L / passo))
        orlo += [P[i] + (P[(i + 1) % len(P)] - P[i]) * t / n for t in range(n)]
    orlo = np.array(orlo)
    lo, hi = P.min(0), P.max(0)
    gx, gy = np.meshgrid(np.arange(lo[0] + passo / 2, hi[0], passo), np.arange(lo[1] + passo / 2, hi[1], passo))
    dentro_q = np.column_stack([gx.ravel(), gy.ravel()])
    d, in_ = _bordo(P, dentro_q)
    dentro_q = dentro_q[in_ & (d > passo * .45)]
    v = [Vector(p) for p in np.concatenate([orlo, dentro_q])]
    n0 = len(orlo)
    v2, _e, tri, *_ = delaunay_2d_cdt(v, [(i, (i + 1) % n0) for i in range(n0)], [list(range(n0))], 1, 1e-5)
    q = np.array([tuple(p) for p in v2], float)
    d, _ = _bordo(P, q)
    raggio = min(RAGGIO, max(float(d.max()), .15))
    liscia = z1 - z0 <= .2                                   # una decalcomania: segue la forma sotto e basta
    k = 0 if liscia else (GONFIO if gonfio is None else gonfio)
    H = k * raggio
    su = appoggio(q, z0)
    f = _pancia(d, raggio)
    N = len(q)
    vert = [(x, y, z1 + H * a + s) for (x, y), a, s in zip(q, f, su)] + [(x, y, z0 - max(H, 0) * .3 * a + min(H, 0) * a + s) for (x, y), a, s in zip(q, f, su)]
    facce, spigoli = [], {}
    for t in tri:
        a, b, c = (q[i] for i in t)
        t = list(t) if (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) > 0 else list(t)[::-1]
        facce += [tuple(t), tuple(i + N for i in t[::-1])]
        for i in range(3):
            spigoli[(t[i], t[(i + 1) % 3])] = True
    facce += [(b, a, a + N, b + N) for a, b in spigoli if (b, a) not in spigoli]
    o = F._maglia(nome, vert, facce, mat)
    me = o.data
    me.set_sharp_from_angle(angle=np.radians(55))
    if not liscia:
        BOMBATE.append(dict(P=P, z1=z1, H=max(H, 0), R=raggio, su=float(np.median(su))))
    return o


def piastra(pts, z0, z1, mat, smusso=.35, spec=False, alto=1.0, gonfio=None):
    """Lastra bombata con pianta qualsiasi (x, y). gonfio < 0 = a conca."""
    def fa(q):
        return bombata([(q * x, y) for x, y in pts], z0, z1, mat, gonfio)
    return _coppia(fa, spec)


def scatola(x, y, z, dx, dy, dz, mat, smusso=.3, rot=0.0, spec=False, stringi=(1, 1)):
    return _coppia(lambda q: F.scatola(*alza((q * x, y, z)), dx, dy, dz, mat, smusso, q * np.radians(rot), rastrema=stringi), spec)


def cil(a, b, r, mat, r2=None, spec=False, lati=24):
    return _coppia(lambda q: F.cilindro(alza((q * a[0], *a[1:])), alza((q * b[0], *b[1:])), r, mat, r2, lati), spec)


def palla(x, y, z, r, mat, scala=(1, 1, 1), spec=False, seg=28):
    return _coppia(lambda q: F.sfera(*alza((q * x, y, z)), r, mat, scala, seg=seg), spec)


def anello(x, y, z, r, sezione, mat, spec=False, asse='z'):
    return _coppia(lambda q: F.anello(*alza((q * x, y, z)), r, sezione, mat, asse), spec)


def scafo(stazioni, mat, x=0.0, spec=False, giri=40, passi=60):
    """Corpo affusolato: stazioni (y, mezza larghezza, z alto, z basso, esponente) dal muso alla coda."""
    return _coppia(lambda q: F.fusoliera(stazioni, mat, x0=q * x, giri=giri, passi=passi), spec)


def ala(stazioni, mat, spec=True, verticale=False, camber=.02):
    """stazioni (x, y davanti, y dietro, z, spessore/corda)."""
    return F.ala(stazioni, mat, specchia=spec, camber=camber, verticale=verticale)


def tubo(punti, raggi, mat, spec=False, morbido=True):
    """Tubo che passa per i punti, col raggio che cambia: tentacoli, zampe, cavi, corna."""
    r = [raggi] * len(punti) if np.isscalar(raggi) else raggi

    def fa(q):
        su = [alza((q * c[0], c[1], c[2]))[2] for c in punti]
        cu = bpy.data.curves.new('tubo', 'CURVE')
        cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.resolution_u, cu.use_fill_caps = '3D', 1.0, 5, 10, True
        if morbido:
            sp = cu.splines.new('BEZIER')
            sp.bezier_points.add(len(punti) - 1)
            for p, c, k, z in zip(sp.bezier_points, punti, r, su):
                p.co, p.radius, p.handle_left_type, p.handle_right_type = (q * c[0], c[1], z), k, 'AUTO', 'AUTO'
        else:
            sp = cu.splines.new('POLY')
            sp.points.add(len(punti) - 1)
            for p, c, k, z in zip(sp.points, punti, r, su):
                p.co, p.radius = (q * c[0], c[1], z, 1), k
        o = bpy.data.objects.new('tubo', cu)
        cu.materials.append(mat)
        bpy.context.collection.objects.link(o)
        return o
    return _coppia(fa, spec)


def carne(bolle, mat, passo=.6, rilievo=0.0, scala=4.0, spec=False, seme=0):
    """Massa organica: bolle (x, y, z, r) o (x, y, z, r, (sx, sy, sz)) che si fondono fra loro. Con spec le bolle hanno anche il gemello.
    passo = finezza della maglia; rilievo = quanto la superficie e' bitorzoluta."""
    mb = bpy.data.metaballs.new('carne')
    mb.resolution = mb.render_resolution = passo
    mb.threshold = .3
    for b in bolle:
        for q in ((1, -1) if spec and abs(b[0]) > 1e-3 else (1,)):
            e = mb.elements.new()
            e.co, e.radius = (q * b[0], b[1], b[2]), b[3] * 1.35
            if len(b) > 4:
                e.type = 'ELLIPSOID'
                e.size_x, e.size_y, e.size_z = b[4]
    o = bpy.data.objects.new('carne', mb)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    n = bpy.data.objects.new('carne', me)
    bpy.context.collection.objects.link(n)
    me.materials.clear()
    me.materials.append(mat)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    if rilievo:
        bozzi(n, rilievo, scala, seme)
    return n


def bozzi(ob, forza, scala=4.0, seme=0):
    """Rende irregolare la superficie di un oggetto."""
    t = bpy.data.textures.new('bozzi', 'CLOUDS')
    t.noise_scale, t.noise_depth = scala, 3
    d = ob.modifiers.new('bozzi', 'DISPLACE')
    d.texture, d.strength, d.mid_level = t, forza, .5
    d.texture_coords = 'GLOBAL'
    return ob


def spina(x, y, z, lunga, r, mat, dir=(0, -1, .3), spec=False):
    d = Vector(dir).normalized() * lunga
    return cil((x, y, z), (x + d.x, y + d.y, z + d.z), r, mat, r2=.02, spec=spec, lati=12)


def ruota_pezzi(obs, centro, gradi, asse='Z'):
    from mathutils import Matrix
    c = Vector(centro)
    m = Matrix.Translation(c) @ Matrix.Rotation(np.radians(gradi), 4, asse) @ Matrix.Translation(-c)
    for o in obs:
        o.matrix_world = m @ o.matrix_world
    return obs


def ventola(x, y, z, r, M, alta=2.0, spec=False, guscio=None, dentro=None):
    """Rotore intubato: anello di lamiera, pozzo scuro, croce e mozzo. Le pale girano nel gioco (rig)."""
    g = guscio or M.scocca
    z = alza((x, y, z))[2]                 # tutto il rotore insieme sulla pancia della lastra, non pezzo per pezzo
    sotto, BOMBATE[:] = BOMBATE[:], []
    cil((x, y, z - alta * .5), (x, y, z - alta * .45), r * .96, dentro or M.nero, spec=spec, lati=36)
    F_ = lambda q: F._griglia([[(q * x + np.cos(a) * R, y + np.sin(a) * R, z + h) for a in np.linspace(0, 2 * np.pi, 48, endpoint=False)]
                              for R, h in ((r * .97, -alta * .5), (r * .97, alta * .35), (r * 1.03, alta * .5), (r * 1.14, alta * .42), (r * 1.18, 0), (r * 1.10, -alta * .5))])
    for q in ((1, -1) if spec else (1,)):
        F._maglia('guscio', *F_(q), g)
    for a in (45, 135):
        c, s = np.cos(np.radians(a)) * r, np.sin(np.radians(a)) * r
        cil((x - c, y - s, z - alta * .3), (x + c, y + s, z - alta * .3), .16 * max(1, r / 6), M.ferro, spec=spec, lati=8)
    cil((x, y, z - alta * .4), (x, y, z), r * .18, M.ferro, spec=spec)
    BOMBATE[:] = sotto


def emblema(x, y, z, r, spec=False, ruota=0):
    """Insegna della Black Tide: onda nera su tondo arancione."""
    im = Image.new('RGBA', (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([4, 4, 252, 252], fill=rgb('#171a1d') + (255,))
    d.ellipse([18, 18, 238, 238], fill=rgb(ARANCIO) + (255,))
    onda = [(18, 150)] + [(18 + i * 4, 150 - 34 * np.sin(i / 55 * np.pi * 2.0 + .5) - i * .1) for i in range(56)] + [(238, 150), (238, 238), (18, 238)]
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).polygon(onda, fill=255)
    # la cresta che si arriccia
    ImageDraw.Draw(m).ellipse([66, 74, 142, 150], fill=255)
    ImageDraw.Draw(m).ellipse([92, 92, 150, 146], fill=0)
    tondo = Image.new('L', im.size, 0)
    ImageDraw.Draw(tondo).ellipse([18, 18, 238, 238], fill=255)
    im.paste(rgb('#171a1d') + (255,), (0, 0), Image.composite(m, Image.new('L', im.size, 0), tondo))
    s = Nodi('emblema')
    t = s.n('ShaderNodeTexImage', extension='CLIP')
    t.image = B._img(im, 'emblema')
    uv = s.n('ShaderNodeUVMap')
    s.l(uv.outputs[0], t.inputs[0])
    s.l(t.outputs[0], s.b.inputs['Base Color'])
    s.l(t.outputs[1], s.b.inputs['Alpha'])
    s.b.inputs['Roughness'].default_value = .5

    def fa(q):
        giro = [(np.cos(v), np.sin(v)) for v in np.linspace(0, 2 * np.pi, 48, endpoint=False)]      # tondo: un quadrato farebbe ombra anche agli angoli
        anelli = [j / 6 for j in range(1, 7)]
        pianta = [(0.0, 0.0)] + [(c * a, d * a) for a in anelli for c, d in giro]
        facce = [(0, 1 + i, 1 + (i + 1) % 48) for i in range(48)]
        for j in range(5):
            p, n = 1 + j * 48, 1 + (j + 1) * 48
            facce += [(p + i, n + i, n + (i + 1) % 48, p + (i + 1) % 48) for i in range(48)]
        g = np.radians(ruota)
        cg, sg = np.cos(g), np.sin(g)
        posti = np.array([(q * x + r * (c * cg - d * sg), y + r * (c * sg + d * cg)) for c, d in pianta])
        su = appoggio(posti, z)
        o = F._maglia('emblema', [(px, py, z + h) for (px, py), h in zip(posti, su)], facce, s.m)
        u = o.data.uv_layers.new()
        for poli in o.data.polygons:
            for li in poli.loop_indices:
                c, d = pianta[o.data.loops[li].vertex_index]
                u.data[li].uv = (.5 + c / 2, .5 + d / 2)
        return o
    return _coppia(fa, spec)


class Vernici:
    """Le tinte che tornano dappertutto."""

    def __init__(s, scocca=ANTRACITE, segno=ARANCIO, pannelli=(4.0, 5.0), seme=1):
        s.scocca = vernice(scocca, pannelli=pannelli, seme=seme)
        s.chiara = vernice(_misto(scocca, '#aab2b6', .38), pannelli=pannelli, seme=seme + 1)
        s.scura = vernice(_misto(scocca, '#000000', .42), seme=seme + 2)
        s.segno = vernice(segno, usura=.75, seme=seme + 3, metallo=.05)
        s.pericolo = vernice('#1b1d1f', strisce=(segno, 1.5, 45), seme=seme + 4, metallo=.05)
        s.ferro = metallo('#8a8f92')
        s.brunito = metallo('#34383b', .4)
        s.nero = B.materiale('nero', '#07090a', .8)
        s.gomma = B.materiale('gomma', '#17181a', .85)


def _misto(a, b, k):
    a, b = np.array(rgb(a), float), np.array(rgb(b), float)
    return '#%02x%02x%02x' % tuple(int(v) for v in a * (1 - k) + b * k)


# ---------- figure piatte, senza Blender ----------
def _polari(lato, ss=3):
    n = lato * ss
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    x, y = (x + .5) / n * 2 - 1, (y + .5) / n * 2 - 1
    return n, np.hypot(x, y), np.arctan2(y, x)


def rotore(d_px, pale=3, colore='#1c1f22', punta=ARANCIO, larga=.16, sfoca=.95, mozzo=True):
    """Rotore visto dall'alto: pale nette con la scia del movimento dietro. Il gioco lo fa girare."""
    ss = 3
    n, r, a = _polari(d_px, ss)
    passo = 2 * np.pi / pale
    k = np.mod(a, passo)                       # 0 = bordo d'attacco; cresce verso la scia
    w = larga * (1.15 - .45 * r)
    pala = np.clip((w - k) * r * d_px * ss / 3, 0, 1) * np.clip(k * r * d_px * ss / 2, 0, 1)
    scia = np.clip(1 - k / (passo * sfoca), 0, 1) ** 1.6 * .34
    dentro = np.clip((.985 - r) * d_px, 0, 1) * np.clip((r - .05) * 30, 0, 1)
    alfa = np.maximum(pala * .95, scia) * dentro
    c = np.ones((n, n, 3), np.float32) * np.array(rgb(colore), np.float32)
    luce = .5 + .5 * np.cos(a - 2.2)
    c += (np.array([150, 158, 165], np.float32) - c) * (.32 * luce * (1 - pala * .5))[..., None]
    fascia = ((r > .84) & (r < .95))[..., None]
    c = np.where(fascia, np.array(rgb(punta), np.float32), c)
    if mozzo:
        m = np.clip((.10 - r) * d_px * ss / 2, 0, 1)
        alfa = np.maximum(alfa, m)
        c = c * (1 - m[..., None]) + np.array([70, 75, 79], np.float32) * (1.25 - 3 * r[..., None]) * m[..., None]
    x = np.dstack([np.clip(c, 0, 255), alfa * 255]).astype(np.uint8)
    return Image.fromarray(x, 'RGBA').convert('RGBa').resize((d_px, d_px), Image.LANCZOS).convert('RGBA')


def alone(d_px, colore, cuore='#ffffff', duro=2.2):
    """Bagliore tondo da sommare allo sfondo: motori, occhi, colpi che si caricano."""
    n, r, _ = _polari(d_px, 1)
    k = np.clip(1 - r, 0, 1) ** duro
    c = np.array(rgb(colore), np.float32) * (1 - k[..., None] ** 2) + np.array(rgb(cuore), np.float32) * k[..., None] ** 2
    return Image.fromarray(np.dstack([c, k * 255]).astype(np.uint8), 'RGBA')
