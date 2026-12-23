"""Aerei zombie della modalita' a ondate: rottami tornati su dal mare, lamiera marcia cresciuta sopra le ossa. Forme e livree inventate.

    husk      la carcassa di un caccia: ali strappate con le centine d'osso, bocca al posto del motore
    wraith    lo stesso caccia quando torna la seconda volta: solo ossa e brace
    shrieker  scheletro alato che si butta in picchiata
    bloater   trasporto gonfio di sacche, che scoppia
    spitter   due travi e una gola che sputa acido

Il verde acceso vuol dire «vivo»: occhi, gola e sacche. Le luci sono cotte nell'immagine, il battito lo aggiunge il gioco.
Buchi e bordi strappati sono una maschera dipinta come la livrea (Pelle.buco, Pelle.morsi): sotto si vedono ossa vere.
Prova: SOLO=husk python prova.py zombie 0 30 -40
"""
import os
import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import forme as F
import aereo as A
import banco as B
from tela import Tela, rumore

LAMIERA, MUFFA, CARNE, RUGGINE, NERO = '#8a9478', '#39432f', '#8d3f38', '#7a4a2a', '#15140f'
VERDE, BRACE, ROSSO = '#8dff4a', '#ff7a1e', '#ff2412'


# ---------- pelle ----------
class Pelle(Tela):
    """Una tela con due maschere in piu': dove la lamiera non c'e' piu' e dove brilla."""

    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.pieno = Image.new('L', (self.w, self.h), 255)
        self.brilla = Image.new('L', (self.w, self.h), 0)

    def buco(self, x, y, r, seme, ry=None):
        """Squarcio con il labbro di carne; sotto si vedono le ossa."""
        rng = np.random.default_rng(seme)
        n = 15
        a = np.linspace(0, 2 * np.pi, n, endpoint=False) + rng.uniform(-.15, .15, n)
        q = rng.uniform(.6, 1.2, n)
        ry = ry or r
        fuori = [(x + np.cos(t) * r * k * 1.35, y + np.sin(t) * ry * k * 1.3) for t, k in zip(a, q)]
        dentro = [(x + np.cos(t) * r * k, y + np.sin(t) * ry * k) for t, k in zip(a, q)]
        self.poligono(fuori, NERO, .75, r * .12)
        self.poligono(fuori, CARNE, .85, r * .05)
        self.poligono(dentro, NERO)
        ImageDraw.Draw(self.brilla).line(self.pp(dentro + dentro[:1]), fill=34, width=max(2, int(r * .10 * self.ppm)), joint='curve')
        ImageDraw.Draw(self.pieno).polygon(self.pp(dentro), fill=0)

    def morsi(self, bordo, passo, fondo, seme, verso=1):
        """Bordo strappato: denti di sega irregolari che mangiano l'ala dal bordo dato (lista di punti) verso il muso."""
        rng = np.random.default_rng(seme)
        d = ImageDraw.Draw(self.pieno)
        p = np.array(bordo, float)
        lung = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        s = 0
        while s < lung[-1]:
            w = passo * rng.uniform(.6, 1.6)
            f = fondo * rng.uniform(.25, 1.5)
            x = np.interp([s, s + w * .5, s + w], lung, p[:, 0])
            y = np.interp([s, s + w * .5, s + w], lung, p[:, 1])
            m = rng.uniform(-.2, .2) * w
            q = [(x[0], y[0] - verso * .8), (x[0], y[0]), (x[1] + m, y[1] + verso * f), (x[2], y[2]), (x[2], y[2] - verso * .8)]
            self.linea(q[1:4], .16, NERO, .7)
            d.polygon(self.pp(q), fill=0)
            s += w * rng.uniform(.8, 1.3)

    def vene(self, n, seme, colore='#241318', larghezza=.05, lungo=1.6, brilla=0):
        """Vene che si ramificano dal centro verso fuori."""
        rng = np.random.default_rng(seme)
        for _ in range(n):
            x, y = rng.uniform(self.xmin * .8, self.xmax * .8), rng.uniform(self.ymin * .8, self.ymax * .8)
            a = np.arctan2(y, x) + rng.normal(0, .5)
            pts = [(x, y)]
            for _k in range(6):
                a += rng.normal(0, .45)
                x, y = x + np.cos(a) * lungo / 6, y + np.sin(a) * lungo / 6
                pts.append((x, y))
            self.linea(pts, larghezza, colore, .8)
            if brilla:
                ImageDraw.Draw(self.brilla).line(self.pp(pts), fill=brilla, width=max(1, int(larghezza * self.ppm * .6)), joint='curve')

    def marcio(self, seme, k=1.0):
        """Muffa, carne scoperta e ruggine sulla lamiera."""
        self.macchie(MUFFA, 1.1 * k, .50, .30, seme=seme, alfa=.8)
        self.macchie(RUGGINE, .6 * k, .70, .25, seme=seme + 1, alfa=.6)
        self.macchie(CARNE, 1.0 * k, .78, .10, seme=seme + 2, alfa=.85)
        self.macchie('#b4bb98', .45 * k, .80, .20, seme=seme + 3, alfa=.55)


def pelle(nome, sopra, sotto=None, lato=None, luce=VERDE, forza=5.0):
    """Vernice con buchi veri e parti che brillano, viste dall'alto."""
    m = B.vernice(nome, sopra, sotto, lato, rilievo=.03, lustro=.25)
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    N, L = nt.nodes.new, nt.links.new
    tc, sep, c = N('ShaderNodeTexCoord'), N('ShaderNodeSeparateXYZ'), N('ShaderNodeCombineXYZ')
    L(tc.outputs['Object'], sep.inputs[0])
    for i, (ax, lo, hi) in enumerate((('X', sopra.xmin, sopra.xmax), ('Y', sopra.ymin, sopra.ymax))):
        r = N('ShaderNodeMapRange')
        r.clamp = False
        r.inputs['From Min'].default_value, r.inputs['From Max'].default_value = lo, hi
        L(sep.outputs[ax], r.inputs['Value'])
        L(r.outputs[0], c.inputs[i])
    im = N('ShaderNodeTexImage')
    vuoto = Image.new('L', sopra.pieno.size, 0)
    im.image, im.extension = B._img(Image.merge('RGB', (sopra.pieno, sopra.brilla, vuoto)), nome + '-maschera', False), 'EXTEND'
    L(c.outputs[0], im.inputs[0])
    s = N('ShaderNodeSeparateColor')
    L(im.outputs[0], s.inputs[0])
    L(s.outputs['Red'], b.inputs['Alpha'])
    b.inputs['Emission Color'].default_value = _lin(luce)
    k = N('ShaderNodeMath')
    k.operation = 'MULTIPLY'
    k.inputs[1].default_value = forza
    L(s.outputs['Green'], k.inputs[0])
    L(k.outputs[0], b.inputs['Emission Strength'])
    return m


def _lin(c):
    from tela import rgb
    v = [q / 255 for q in rgb(c)]
    return (*[q / 12.92 if q <= .04045 else ((q + .055) / 1.055) ** 2.4 for q in v], 1)


def vernice_ossa(nome, chiaro, scuro, scala=2.2):
    """Osso sporco: chiazze scure e crepe, uguali su ogni pezzo perche' il disegno sta nello spazio del modello."""
    m = B.materiale(nome, chiaro, .55, 0, .1)
    nt = m.node_tree
    N, L = nt.nodes.new, nt.links.new
    tc, n, k, mix = N('ShaderNodeTexCoord'), N('ShaderNodeTexNoise'), N('ShaderNodeMapRange'), N('ShaderNodeMix')
    n.inputs['Scale'].default_value, n.inputs['Detail'].default_value = scala, 5
    n.inputs['Distortion'].default_value = 1.2
    k.inputs['From Min'].default_value, k.inputs['From Max'].default_value = .50, .66
    mix.data_type = 'RGBA'
    L(tc.outputs['Object'], n.inputs['Vector'])
    L(n.outputs[0], k.inputs['Value'])
    L(k.outputs[0], mix.inputs[0])
    mix.inputs[6].default_value, mix.inputs[7].default_value = _lin(chiaro), _lin(scuro)
    L(mix.outputs[2], nt.nodes['Principled BSDF'].inputs['Base Color'])
    return m


class Corpo(A.Materiali):
    """Materiali in comune: osso, carne, bocca, luce."""

    def __init__(s, luce=VERDE, grana=2.2):
        super().__init__()
        s.osso = vernice_ossa('osso', '#aaa078', '#463d28', grana)
        s.osso_scuro = B.materiale('osso_scuro', '#6f654a', .6)
        s.carne = B.materiale('carne', '#7c2f2b', .32, 0, .7)
        s.gola = B.materiale('gola', '#160a0a', .6)
        s.benda = vernice_ossa('benda', '#968761', '#3f3420', 5.0)
        s.benda_scura = vernice_ossa('benda_scura', '#70623f', '#2a2214', 6.0)
        s.luce = B.materiale('luce', luce, .3, luce_propria=2.6 if luce == ROSSO else 5.5)
        s.alone = B.materiale('alone', luce, .3, luce_propria=1.6)
        s.sacca = vernice_ossa('sacca', '#7c8c38', '#242c12', 1.5)
        b = s.sacca.node_tree.nodes['Principled BSDF']
        b.inputs['Roughness'].default_value, b.inputs['Coat Weight'].default_value = .2, 1.0
        b.inputs['Emission Color'].default_value, b.inputs['Emission Strength'].default_value = _lin('#a8c832'), .10
        s.vena = B.materiale('vena', '#5a2430', .3, 0, .8)
        s.sacca_viva = B.materiale('sacca_viva', luce, .16, 0, 1.0, luce_propria=.8)


# ---------- pezzi d'osso ----------
def osso(M, a, b, r, mat=None):
    """Osso lungo con le due teste piu' grosse."""
    mat = mat or M.osso
    F.cilindro(a, b, r, mat, lati=12, nome='osso')
    for p in (a, b):
        F.sfera(*p, r * 1.55, mat, seg=12)


def costole(M, y0, y1, n, w, h, z=0.0, r=.05, mat=None, apri=.9):
    """Gabbia: archi d'osso che partono dalla spina e scendono sui fianchi."""
    for i in range(n):
        t = i / max(1, n - 1)
        y = y0 + (y1 - y0) * t
        k = np.sin(np.pi * (.18 + .72 * t)) ** .7
        for s in (-1, 1):
            g = np.linspace(np.pi / 2, -np.pi / 2 * apri + .2, 12)
            pts = [(s * np.cos(a) * w * k, y - .18 * (1 - np.sin(a)) * k, z + np.sin(a) * h * k) for a in g]
            A._nastro(pts, r * 2, mat or M.osso)


def spina(M, y0, y1, n, z, r, mat=None):
    """Vertebre in fila, piu' piccole verso la coda, con la spina che sporge in alto."""
    for i in range(n):
        t = i / (n - 1)
        y = y0 + (y1 - y0) * t
        q = r * (1.05 - .55 * t)
        F.sfera(0, y, z, q, mat or M.osso, (1.25, .8, 1), 'vertebra', 12)
        F.cilindro((0, y, z), (0, y - q * .9, z + q * 1.9), q * .42, mat or M.osso, r2=q * .08, lati=8, nome='apofisi')


def fauci(M, y, z, r, denti=9, lungo=.5, x=0.0, apri=1.0, luce=True):
    """Bocca tonda aperta in avanti: labbro di carne, corona di denti, gola che brilla."""
    F.anello(x, y, z, r, r * .16, M.carne, 'y')
    F.cilindro((x, y - .02, z), (x, y - r * 1.1, z), r * .95, M.gola, r2=r * .5, tappi=False)
    if luce:
        F.sfera(x, y - r * .75, z, r * .62, M.luce, (1, .5, 1), 'gola_luce', 16)
    for i in range(denti):
        a = 2 * np.pi * i / denti + .25
        c, s = np.cos(a), np.sin(a)
        k = lungo * (1 if i % 2 else .68)
        F.cilindro((x + c * r, y, z + s * r), (x + c * r * (1.25 - .55 * apri), y + k, z + s * r * (1.25 - .55 * apri)), r * .16, M.osso, r2=.012, lati=8, nome='dente')


def occhi(M, x, y, z, r, mat=None):
    for s in (-1, 1):
        F.sfera(s * x, y, z, r, mat or M.luce, (1, 1.15, 1), 'occhio', 14)


def centine(M, stazioni, xs, r=.07, mat=None, k=(.06, .97)):
    """Ossa dentro l'ala, una per ogni x: si vedono dai buchi e sporgono dal bordo strappato. Piu' un longherone."""
    q = np.array([s[:4] for s in stazioni], float)
    p = lambda x: [np.interp(x, q[:, 0], q[:, i]) for i in (1, 2, 3)]
    for s in (-1, 1):
        for x in xs:
            le, te, z = p(x)
            A._nastro([(s * x, le - (le - te) * t, z + .05 * np.sin(np.pi * t)) for t in np.linspace(*k, 8)], r * 2 * (1.1 - .4 * x / q[-1, 0]), mat or M.osso)
        for f, rr in ((.3, 1.5), (.62, 1.1)):
            A._nastro([(s * x, p(x)[0] - (p(x)[0] - p(x)[1]) * f, p(x)[2] + .03) for x in np.linspace(xs[0] * .5, xs[-1] * 1.04, 10)], r * 2 * rr, mat or M.osso)


def dorso(M, stazioni, xs, grosso=.24):
    """Le ossa cresciute sopra la lamiera: il bordo d'entrata e delle nervature in rilievo, che all'ala danno un dorso."""
    q = np.array([s[:5] for s in stazioni], float)

    def su(x, f):
        le, te, z, tc = (np.interp(x, q[:, 0], q[:, i]) for i in (1, 2, 3, 4))
        c = le - te
        gobba = 5 * (.2969 * np.sqrt(f) - .1260 * f - .3516 * f ** 2 + .2843 * f ** 3 - .1036 * f ** 4)
        return (le - c * f, z + c * (gobba * tc + .07 * 4 * f * (1 - f)))
    for s in (-1, 1):
        pts = [(s * x, *su(x, .08)) for x in np.linspace(xs[0] * .6, xs[-1], 9)]
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            F.cilindro(a, b, grosso * (1 - .5 * i / 8), M.osso_scuro, r2=grosso * (1 - .5 * (i + 1) / 8), lati=12, nome='longherone')
            F.sfera(*a, grosso * (1.15 - .5 * i / 8), M.osso, seg=10)
        for x in xs[1::2]:
            A._nastro([(s * x, *su(x, f)) for f in np.linspace(.08, .7, 7)], grosso * .9, M.osso_scuro)


# ---------- bende e corde ----------
def striscia(pts, largo, mat, seme=0, nome='benda'):
    """Benda avvolta lungo i punti: larghezza irregolare, grossa e a dorso tondo, cosi' prende luce da un lato e ombra dall'altro."""
    rng = np.random.default_rng(seme)
    p = np.array(pts, float)
    # piu' punti di quelli dati, per farci le grinze
    u = np.linspace(0, len(p) - 1, max(len(p) * 3, 12))
    p = np.stack([np.interp(u, np.arange(len(p)), p[:, i]) for i in range(3)], 1)
    d = np.gradient(p, axis=0)
    lato = np.cross(d, (0, 0, 1.0))
    lato /= np.maximum(np.linalg.norm(lato, axis=1, keepdims=True), 1e-9)
    w = largo / 2 * np.interp(u, np.arange(len(pts)), rng.uniform(.6, 1.05, len(pts)))
    w[[0, -1]] *= .45
    righe = []
    for i, (c, l, k) in enumerate(zip(p, lato, w)):
        piega = 1 + .45 * np.sin(i * 2.3 + seme)          # le pieghe della tela tirata
        giro = []
        for t in np.linspace(0, 2 * np.pi, 10, endpoint=False):
            x, z = np.cos(t), np.sin(t)
            giro.append(tuple(c + l * x * k + np.array((0, 0, z * k * (.62 if z > 0 else .2) * piega))))
        righe.append(giro)
    v, f = F._griglia(righe)
    f += [tuple(range(10)), tuple(range(len(v) - 1, len(v) - 11, -1))]
    return F._maglia(nome, v, f, mat)


def fascia_ala(M, stazioni, a, b, largo, seme=0, n=14, alto=.12):
    """Benda stesa di traverso sull'ala, dal punto a al punto b (x, y), con un capo che penzola oltre il bordo."""
    q = np.array([s[:5] for s in stazioni], float)
    rng = np.random.default_rng(seme)
    pts = []
    for t in np.linspace(0, 1, n):
        x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        le, te, z, tc = (np.interp(abs(x), q[:, 0], q[:, i]) for i in (1, 2, 3, 4))
        pts.append((x + rng.uniform(-.05, .05), y, z + tc * (le - te) * .5 + alto))
    x, y, z = pts[-1]
    pts += [(x + rng.uniform(-.2, .2), y - .25, z - .15), (x + rng.uniform(-.3, .3), y - .5, z - .45)]
    striscia(pts, largo * .72, M.benda, seme)
    # accanto, un secondo giro piu' stretto e sfasato: sembra fasciato, non un cerotto
    d = largo * (.75 if seme % 2 else -.75)
    striscia([(px + d + rng.uniform(-.1, .1), py - .12, pz - .03) for px, py, pz in pts[1:-1]], largo * .34, M.benda_scura, seme + 100)


def avvolgi(M, sezione, y0, y1, giri, largo, seme=0, x0=0.0):
    """Benda a spirale attorno a un corpo; sezione = [(y, mezza_larghezza, mezza_altezza, centro_z)]."""
    q = np.array(sorted(sezione), float)
    pts = []
    for t in np.linspace(0, 1, int(26 * giri)):
        y = y0 + (y1 - y0) * t
        w, h, z = (np.interp(y, q[:, 0], q[:, i]) for i in (1, 2, 3))
        a = 2 * np.pi * giri * t + seme
        pts.append((x0 + np.cos(a) * w * 1.08, y, z + np.sin(a) * h * 1.08))
    striscia(pts, largo, M.benda, seme)


# ---------- volumi: sacche, toppe, motore scoperto ----------
def _bozza(x, y, z, r, alto, mat, seme, quanto=.16):
    """Palla bitorzoluta: la buccia e' mossa da un rumore, cosi' la luce ci trova gobbe e pieghe."""
    from mathutils import Vector, noise
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=r, location=(x, y, z))
    o = bpy.context.object
    for v in o.data.vertices:
        v.co *= 1 + quanto * noise.noise(v.co * (2.3 / r) + Vector((seme * 3.7, 1.3, 0)))
    o.scale = (1, 1, alto)
    o.data.materials.append(mat)
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))
    return o


def sacca(M, x, y, z, r, alto, seme=0):
    """Sacca gonfia: buccia a gobbe, strozzata da un collare di carne irregolare, vene che la scavalcano e pustole accese."""
    rng = np.random.default_rng(seme)
    _bozza(x, y, z, r, alto, M.sacca, seme)
    su = lambda k: z + r * alto * np.sqrt(max(0, 1 - k * k)) * 1.04
    giro = 7 + int(r * 4)
    for i in range(giro):      # collare: rotoli di carne che si toccano, mezzi sotto la sacca
        a = 2 * np.pi * (i + rng.uniform(-.2, .2)) / giro
        q = r * rng.uniform(.3, .4)
        _bozza(x + np.cos(a) * r * .86, y + np.sin(a) * r * .86, z - r * alto * .3, q, .7, M.carne, seme + i + 1, .2)
    a0 = rng.uniform(0, 6.28)
    for i in range(4):
        a = a0 + 2 * np.pi * i / 4 + rng.uniform(-.35, .35)
        piega = rng.uniform(-.8, .8)
        pts = [(x + np.cos(a + piega * (1 - k) ** 1.5) * r * k, y + np.sin(a + piega * (1 - k) ** 1.5) * r * k, su(k)) for k in np.linspace(1.04, .3, 14)]
        A._nastro(pts[:7], r * .15, M.vena)
        A._nastro(pts[6:11], r * .10, M.vena)
        A._nastro(pts[10:], r * .05, M.vena)
        m = pts[6]
        A._nastro([m, (x + np.cos(a + piega * .4 + .5) * r * .55, y + np.sin(a + piega * .4 + .5) * r * .55, su(.55))], r * .06, M.vena)
    for i in range(1 + int(r > .9)):
        a, k = a0 + .8 + 2.6 * i, rng.uniform(.2, .45)
        px, py, q = x + np.cos(a) * r * k, y + np.sin(a) * r * k, r * rng.uniform(.17, .22)
        _bozza(px, py, su(k) - q * .55, q * 1.25, .6, M.sacca, seme + 50 + i, .2)
        F.sfera(px, py, su(k) - q * .25, q * .8, M.sacca_viva, (1, 1, .8), 'pustola', 14)


def toppe(M, stazioni, posti, seme=0):
    """Lamiere storte bullonate sopra l'ala: fanno spessore e ombra dove prima c'era solo vernice."""
    q = np.array([s[:5] for s in stazioni], float)
    rng = np.random.default_rng(seme)
    mats = [B.materiale('toppa_ruggine', '#6a4a30', .65, .45), B.materiale('toppa_oliva', '#56604a', .55, .45),
            B.materiale('toppa_ferro', '#565c58', .42, .7)]
    for i, (x, y, dx, dy) in enumerate(posti):
        le, te, z, tc = (np.interp(abs(x), q[:, 0], q[:, k]) for k in (1, 2, 3, 4))
        pts = [(sx * dx / 2 * rng.uniform(.6, 1.15), sy * dy / 2 * rng.uniform(.6, 1.15)) for sx, sy in ((-1, -1), (.1, -1), (1, -1), (1, 1), (-1, 1))]
        o = F.prisma(pts, 0, .11, mats[(i + seme) % 3], smusso=.035, scala_alto=.93, nome='toppa')
        o.location = (x, y, z + tc * (le - te) * .5 + .02)
        o.rotation_euler = (rng.uniform(-.16, .16), rng.uniform(-.16, .16), rng.uniform(-.25, .25))
        for px, py in (pts[0], pts[2], pts[3], pts[4]):
            F.sfera(x + px * .7, y + py * .7, o.location.z + .12, .065, M.bruciato, seg=8)


def motore_scoperto(M, y, r, z=0.0, x=0.0, cilindri=9):
    """La stella dei cilindri rimasta senza cofano: teste alettate che sporgono tutt'intorno al muso."""
    F.cilindro((x, y + .2, z), (x, y - .45, z), r * .42, M.brunito)
    for i in range(cilindri):
        a = 2 * np.pi * i / cilindri + .25
        c, s = np.cos(a), np.sin(a)
        p = lambda k, dy=0.0: (x + c * r * k, y + dy, z + s * r * k)
        F.cilindro(p(.3), p(1.0), r * .14, M.brunito, lati=12, nome='canna')
        for k in (.58, .70, .82, .94):
            F.cilindro(p(k), p(k + .055), r * .22, M.acciaio, lati=14, nome='aletta')
        F.sfera(*p(1.08), r * .17, M.bruciato, (1, 1.2, 1), 'testa', 10)
        A._nastro([p(.35, .22), p(.8, .34), p(1.04, .06)], r * .07, M.acciaio)


def pale_piegate(M, x, y, z, lunghe, giro=0.0):
    """Elica rotta: ogni pala e' storta in avanti a meta', cosi' anche da sopra si vede che e' una pala."""
    F.sfera(x, y, z, .3, M.brunito, (1, 1.3, 1), 'mozzo', 14)
    for i, q in enumerate(lunghe):
        a = giro + i * 2.1
        punti = [(x + np.cos(a) * .2, y, z + np.sin(a) * .2), (x + np.cos(a) * q * .65, y + .08, z + np.sin(a) * q * .65),
                 (x + np.cos(a + .25) * (q + .1), y + .42, z + np.sin(a + .25) * (q + .1)), (x + np.cos(a + .5) * (q + .35), y + .8, z + np.sin(a + .5) * (q + .35))]
        v = []
        for (px, py, pz), w in zip(punti, (.2, .42, .36, .12)):
            v += [(px, py - w / 2, pz), (px, py + w / 2, pz), (px, py + w / 2, pz + .07), (px, py - w / 2, pz + .07)]
        f = [(k + j, k + (j + 1) % 4, k + 4 + (j + 1) % 4, k + 4 + j) for k in (0, 4, 8) for j in range(4)]
        F._maglia('pala', v, f + [(3, 2, 1, 0), (12, 13, 14, 15)], M.brunito if i else M.acciaio, liscio=False)


# ---------- husk e wraith ----------
META = dict(id='husk', cartella='zombies', nome='HUSK', apertura_m=11.6, apertura_u=40, riquadro_u=(46, 42), verso=-1, tonneau=True, pxu=5,
            eliche=[], bocche=[(0, 4.6)], punte_ala=[(-5.5, .4), (5.5, .4)], scarichi=[(0, -4.4, .1)], fumo=[(.6, 1.4)])
META_WRAITH = dict(META, id='wraith', nome='WRAITH', tonneau=False)
ALA_HUSK = F.pianta_trapezia(5.8, 2.9, 1.35, 2.35, freccia=.75, diedro=7, z0=-.30, spess=(.24, .17), punta=.14)


def pelle_husk(ossa=False):
    t = Pelle(-6, 6, -5.4, 5, 110, LAMIERA, seme=71)
    t.marcio(710)
    for s in (-1, 1):
        for x in (1.2, 2.2, 3.2, 4.2, 5.1):
            t.pannello([(s * x, 2.2), (s * x, -.5)], forza=.5)
            t.rivetti([(s * (x + .13), 1.9), (s * (x + .13), -.3)], .22)
        t.pannello([(s * .5, 1.35), (s * 5.6, .8)])
        t.graffi([(s * .6, 2.4), (s * 5.6, 1.6), (s * 5.6, 1.2), (s * .6, 1.8)], .4)
        t.fuliggine(s * .7, 2.4, 3.4, .22, .8)
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_HUSK], [q[2] for q in ALA_HUSK])) for x in np.linspace(.9, 5.7, 14)], .62, .34, 72 + s)
        t.morsi([(s * 2.6, -5.0), (s * .4, -5.0)], .45, .5, 78 + s)
    # i due lati non sono uguali: un'ala ha perso la punta
    t.buco(3.35, .75, .46, 73, .40)
    t.buco(-2.1, .55, .34, 74, .46)
    t.buco(-4.3, .65, .30, 75, .26)
    t.buco(1.75, -.05, .24, 76)
    ImageDraw.Draw(t.pieno).polygon(t.pp([(4.75, 3), (5.0, 1.3), (4.65, .9), (5.05, .5), (4.5, -.2), (4.7, -2), (7, -2), (7, 3)]), fill=0)
    t.vene(18, 77)
    t.vene(9, 770, '#101a08', .05, 1.3, brilla=130)
    for y in (2.6, 1.6, -1.1, -2.2, -3.2):
        t.pannello([(-.6, y), (.6, y)], forza=.6)
    t.buco(.1, -2.35, .30, 79, .62)
    if ossa:                      # torna la seconda volta: della lamiera restano brandelli carbonizzati
        n = rumore(t.h, t.w, .9 * t.ppm, 991, 3)
        a = np.asarray(t.pieno).copy()
        a[n < .40] = 0
        t.pieno = Image.fromarray(a)
        t.rettangolo(-6, -5.4, 6, 5, '#3a2a22', .72)
        bordo = np.clip(1 - np.abs(n - .42) / .025, 0, 1)
        t.brilla = Image.fromarray((bordo * 120).astype(np.uint8))
    t.invecchia(1.2)
    l = Pelle(-5.4, 5, -1.4, 2, 90, LAMIERA, seme=75)
    l.marcio(730, .8)
    l.vene(14, 731, lungo=1.0)
    l.invecchia(1.2)
    return t, None, l


def caccia(ossa=False, stato=None):
    luce = BRACE if ossa else VERDE
    M = Corpo(luce)
    if ossa:
        M.osso = vernice_ossa('osso_bruciato', '#c2a676', '#2a1a12', 2.0)
        M.carne = B.materiale('brace', '#5a1a0c', .5, luce_propria=.5)
    t, g, l = pelle_husk(ossa)
    v = pelle('pelle', t, g, None if ossa else l, luce, 7.0 if ossa else 5.0)
    F.fusoliera([(3.7, .56, .52, -.50, 2.0), (2.6, .62, .62, -.62, 2.2), (1.4, .60, .60, -.66, 2.2), (.2, .56, .52, -.6, 2.2), (-1.0, .52, .48, -.5, 2.2),
                 (-2.2, .44, .44, -.34, 2.2), (-3.4, .32, .38, -.12, 2.0), (-4.6, .08, .22, .02, 2.0)], v)
    F.ala(ALA_HUSK, v, camber=.07)
    dorso(M, ALA_HUSK, (1.1, 2.0, 2.9, 3.8, 4.7))
    F.ala(F.pianta_trapezia(2.5, 1.45, .7, -3.05, freccia=.6, diedro=5, z0=.18, spess=(.22, .15), punta=.3), v, camber=.07)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.1, -2.9, -4.5), (.5, -3.2, -4.75), (.9, -3.6, -4.85), (1.25, -4.0, -4.7))], v if not ossa else M.osso, specchia=False, verticale=True, nome='deriva')
    centine(M, ALA_HUSK, (1.1, 2.0, 2.9, 3.8, 4.7, 5.35))
    for s in (-1, 1):
        for x in (.8, 1.5, 2.1):
            osso(M, (s * x, -3.3 - .18 * x, .2), (s * x, -4.5 - .02 * x, .2), .04)
    osso(M, (4.6, .95, .12), (5.75, .55, .3), .07)         # il moncone dell'ala rotta
    spina(M, 1.0 if ossa else -.9, -4.6, 13 if ossa else 9, .5 if not ossa else .25, .2)
    if ossa:
        costole(M, 2.9, -1.4, 7, .80, .66, 0, .085)
        F.sfera(0, 1.2, .35, .42, M.luce, (.8, 1.6, .7), 'cuore')
    else:
        toppe(M, ALA_HUSK, ((1.55, .95, 1.15, 1.2), (-2.5, .5, 1.3, 1.15), (3.55, .2, .9, .9), (-4.4, .75, .9, .8), (2.4, 1.45, .8, .6)), 5)
        for s in (-1, 1):      # armi all'attacco dell'ala
            for x, q in ((1.05, 1.0), (1.75, .7)):
                F.cilindro((s * x, 1.5, .02), (s * x, 2.25 + q, .02), .13, M.brunito, r2=.10, lati=10)
                F.cilindro((s * x, 2.2 + q, .02), (s * x, 2.45 + q, .02), .17, M.acciaio, lati=10)
    motore_scoperto(M, 2.85, 1.18 if not ossa else .95, .0)
    pale_piegate(M, 0, 3.95, 0, (1.75, 1.3, 1.0), .35)
    # muso: il cofano e' diventato una bocca
    F.fusoliera([(4.15, .66, .62, -.60, 2.0), (3.7, .78, .74, -.70, 2.1), (3.1, .74, .70, -.68, 2.2), (2.6, .62, .60, -.6, 2.2)], v if not ossa else M.osso, nome='muso', chiudi=False)
    fauci(M, 4.12, 0, .60, 10, .72)
    for s in (-1, 1):                                      # branchie: la gola accesa si vede anche da sopra
        for y in (3.55, 3.15, 2.75):
            F.sfera(s * .42, y, .58, .17, M.luce, (1.5, .5, .7), 'branchia', 12)
    # abitacolo sfondato: due occhi accesi nel buio
    A.abitacolo(M, 1.75, -.55, .40, .60)
    F.sfera(0, .72, .74, .26, M.osso, (1, 1.15, .9), 'teschio', 18)
    occhi(M, .15, 1.0, .86, .17)
    corpo = [(4.2, .70, .66, 0), (2.6, .66, .66, 0), (1.4, .62, .64, -.02), (-1.0, .53, .50, -.02), (-2.2, .46, .44, .03), (-4.6, .12, .18, .1)]
    avvolgi(M, corpo, 3.45, 2.75, 1.6, .34, 3)
    avvolgi(M, corpo, -1.1, -3.4, 1.3, .34, 5)
    for i, (a, b) in enumerate((((-4.3, 1.9), (-3.0, -.2)), ((1.6, 2.0), (2.7, -.3)))):
        fascia_ala(M, ALA_HUSK, a, b, .46, 11 + i)
    tel = B.materiale('telaio', '#4a4638', .7, .4)
    for y, h in ((1.6, .82), (.1, 1.0), (-.5, .86)):
        A._nastro([(np.cos(a) * .40, y, .52 + np.sin(a) * (h - .52)) for a in np.linspace(0, np.pi * (.55 if y == .1 else 1), 14)], .06, tel)
    return META_WRAITH if ossa else META


# ---------- shrieker ----------
META_SHRIEKER = dict(id='shrieker', cartella='zombies', nome='SHRIEKER', apertura_m=9.0, apertura_u=36, riquadro_u=(42, 46), verso=-1, tonneau=False, pxu=5,
                     eliche=[], bocche=[(0, 4.9)], punte_ala=[(-4.3, -2.0), (4.3, -2.0)], scarichi=[(0, -4.2, .1)], fumo=[(0, 0)])
DITA = [((0.5, 1.7), (2.3, 2.6), (4.45, .9)), ((.5, 1.5), (2.3, 2.6), (3.7, -1.9)), ((.5, 1.3), (2.0, 1.7), (2.35, -2.6)), ((.4, .9), (1.1, .4), (1.1, -2.7))]


def tesa(pianta, dita, mat, fondo=.55, passo=.09):
    """Membrana tesa fra le ossa: alta sulle dita, insaccata in mezzo, con il dorso che prende luce a onde."""
    from mathutils import Vector
    from mathutils.geometry import delaunay_2d_cdt
    P = np.array(pianta, float)
    orlo = []
    for a, b in zip(P, np.roll(P, -1, 0)):
        n = max(1, int(np.linalg.norm(b - a) / passo))
        orlo += [a + (b - a) * t / n for t in range(n)]
    n0 = len(orlo)
    gx, gy = np.meshgrid(np.arange(P[:, 0].min(), P[:, 0].max(), passo), np.arange(P[:, 1].min(), P[:, 1].max(), passo))
    q = np.concatenate([np.array(orlo), np.column_stack([gx.ravel(), gy.ravel()])])
    # solo i punti dentro la pianta: li sceglie la triangolazione
    v2, _e, tri, *_ = delaunay_2d_cdt([Vector(p) for p in q], [(i, (i + 1) % n0) for i in range(n0)], [list(range(n0))], 1, 1e-5)
    q = np.array([tuple(p) for p in v2], float)
    d = np.full(len(q), 1e9)
    for osso_ in dita:
        for a, b in zip(np.array(osso_, float), np.array(osso_, float)[1:]):
            ab = b - a
            t = np.clip(((q - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
            d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * ab, axis=1))
    z = .08 - fondo * np.sin(np.clip(d / 1.1, 0, 1) * np.pi / 2)
    return F._maglia('membrana', [(x, y, h) for (x, y), h in zip(q, z)], [tuple(t) for t in tri], mat)


def shrieker(stato=None):
    """Ali da pipistrello: un braccio e quattro dita d'osso, con la tela strappata in mezzo."""
    M = Corpo(ROSSO)
    t = Pelle(-4.8, 4.8, -5, 5.2, 110, '#4d4a3f', seme=81)
    t.marcio(810, .7)
    t.macchie('#7d4038', 1.4, .45, .2, seme=814, alfa=.75)
    t.vene(40, 815, '#1d0d10', .04, 1.4)
    for s in (-1, 1):
        t.buco(s * 2.75, .25, .34, 82 + s, .5)
        t.buco(s * 1.55, -.8, .24, 85 + s, .4)
        t.buco(s * 3.35, -.35, .2, 88 + s, .3)
    t.invecchia(1.2)
    v = pelle('membrana', t, None, None, ROSSO)
    for s in (-1, 1):
        # la membrana tra un dito e l'altro ha il bordo a festoni
        punte = [np.array(d[2]) for d in DITA]
        bordo = [(4.45, .9)]
        for a, b in zip(punte, punte[1:]):
            m = (a + b) / 2 + np.array([0, 1.15])
            bordo += [tuple(a * (1 - q) ** 2 + 2 * m * q * (1 - q) + b * q * q) for q in np.linspace(.12, 1, 8)]
        pianta = [(.35, 1.75), (2.3, 2.62)] + bordo + [(.2, -1.6)]
        tesa([(s * x, y) for x, y in pianta], [[(s * p[0], p[1]) for p in ((0.4, 1.2),) + d] for d in DITA], v)
        for d, r in zip(DITA, (.12, .085, .075, .065)):
            A._nastro([(s * p[0], p[1], .10) for p in (d if d[0] != d[1] else d[1:])], r * 2, M.osso)
            F.sfera(s * d[1][0], d[1][1], .1, r * 1.7, M.osso, seg=10)
            F.cilindro((s * d[2][0], d[2][1], .1), (s * (d[2][0] + (.35 if d is DITA[0] else 0)), d[2][1] - .45, .1), r * .8, M.osso, r2=.01, lati=8)
        F.cilindro((s * 2.3, 2.6, .1), (s * 2.55, 3.35, .15), .09, M.osso, r2=.01, lati=8)      # artiglio
    # corpo di vertebre e costole, con un resto di fusoliera e gli impennaggi di un aereo
    spina(M, 2.3, -4.3, 15, .22, .24)
    costole(M, 2.1, -.6, 7, .62, .44, .05, .06)
    F.sfera(0, 1.0, .0, .36, M.carne, (.9, 2.2, .8), 'viscere')
    corpo = [(2.3, .62, .48, .05), (.8, .60, .44, .05), (-.6, .42, .34, .05), (-4.3, .16, .14, .1)]
    avvolgi(M, corpo, 2.0, -.4, 2.6, .30, 1)
    avvolgi(M, corpo, -1.4, -3.4, 2.4, .22, 4)
    for s in (-1, 1):
        for i, (x, y) in enumerate(((1.4, 2.2), (2.9, 2.0), (1.4, 1.2), (3.0, .2))):
            striscia([(s * (x + .18 * k), y - .42 * k, .34 - .04 * k) for k in range(4)], .34, M.benda, 20 + i)
    f = pelle('coda', t, None, None, ROSSO)
    F.ala(F.pianta_trapezia(1.7, 1.0, .5, -3.3, freccia=.9, diedro=0, z0=.15, spess=(.10, .07), punta=.2, forma='retta'), f, camber=0)
    # teschio lungo, con le mascelle aperte
    F.fusoliera([(4.9, .10, .16, .02, 2), (4.2, .24, .34, -.06, 2.2), (3.5, .42, .50, -.10, 2.2), (2.9, .52, .60, -.12, 2.1), (2.35, .30, .42, -.05, 2)], M.osso, nome='teschio')
    for s in (-1, 1):
        F.fusoliera([(4.5, .05, -.04, -.14, 2), (3.6, .09, -.05, -.2, 2), (2.8, .10, -.02, -.2, 2)], M.osso_scuro, x0=s * .34, nome='mascella')
        F.sfera(s * .30, 3.15, .42, .20, M.gola, seg=14)
        F.sfera(s * .33, 3.2, .50, .15, M.luce, (1, 1.3, .8), 'occhio', 14)
        F.cilindro((s * .4, 2.75, .45), (s * .85, 1.9, .75), .11, M.osso, r2=.01, lati=8)        # corna
        for y in (4.4, 4.05, 3.7):
            F.cilindro((s * .22, y, .02), (s * .26, y + .1, -.22), .05, M.osso, r2=.005, lati=6)
    F.sfera(0, -4.1, .15, .2, M.alone, (1, 1.8, .8), 'scarico')
    return META_SHRIEKER


# ---------- bloater ----------
META_BLOATER = dict(id='bloater', cartella='zombies', nome='BLOATER', apertura_m=17.5, apertura_u=70, riquadro_u=(78, 72), verso=-1, tonneau=False, pxu=4,
                    virate=[-30, -20, -10, 0, 10, 20, 30], eliche=[], bocche=[(0, 7.5)], punte_ala=[(-8.6, .4), (8.6, .4)],
                    scarichi=[(-4.6, .4, .3), (4.6, .4, .3)], fumo=[(-4.6, 2.2, .3), (4.6, 2.2, .3)])
ALA_BLOATER = F.pianta_trapezia(8.75, 4.2, 2.1, 3.1, freccia=1.0, diedro=6, z0=-.1, spess=(.23, .16), punta=.12)
SACCHE = [(0, 2.7, 1.5, 1.30), (1.35, .8, 1.25, 1.05), (-1.45, .4, 1.3, 1.15), (.35, -1.3, 1.45, 1.15), (-.9, -2.8, .95, .8), (.95, -3.2, .8, .7), (1.5, 3.3, .75, .7), (-1.45, 3.5, .8, .75),
          (3.1, .9, .55, .62), (-3.0, 1.3, .55, .7), (6.6, 1.2, .5, .55), (-6.2, .7, .5, .5)]


def bloater(stato=None):
    M = Corpo(VERDE)
    t = Pelle(-9, 9, -8.4, 8.4, 70, '#6d7458', seme=91)
    t.marcio(910, 1.6)
    t.macchie('#96a04a', 2.4, .55, .25, seme=914, alfa=.7)
    for s in (-1, 1):
        for x in (2.4, 3.6, 5.6, 6.8, 7.8):
            t.pannello([(s * x, 3), (s * x, -1.4)], larghezza=.05, forza=.5)
        t.pannello([(s * 2, 1.6), (s * 8.4, 1.0)], larghezza=.05)
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_BLOATER], [q[2] for q in ALA_BLOATER])) for x in np.linspace(2.4, 8.6, 14)], .85, .42, 92 + s)
        t.fuliggine(s * 4.6, 2.0, 4.2, .5, .8)
    t.buco(6.0, .9, .75, 95, .85)
    t.buco(-7.3, .8, .65, 96, .8)
    t.buco(-3.2, -.2, .5, 97, .6)
    t.vene(34, 98, '#33141a', .08, 2.6)
    t.vene(10, 980, '#101a08', .08, 2.2, brilla=110)
    t.invecchia(1.2)
    l = Pelle(-8.4, 8.4, -2.6, 3.2, 60, '#6d7458', seme=99)
    l.marcio(990, 1.4)
    l.vene(20, 991, '#33141a', .08, 2.0)
    l.invecchia(1.2)
    v = pelle('pelle', t, None, l)
    F.fusoliera([(6.6, 1.05, .95, -1.0, 2.0), (5.6, 1.45, 1.25, -1.3, 2.1), (4.2, 1.95, 1.5, -1.6, 2.2), (2.2, 2.45, 1.75, -1.8, 2.2), (0, 2.5, 1.7, -1.8, 2.2), (-2.2, 2.0, 1.4, -1.4, 2.1),
                 (-4.0, 1.1, 1.0, -.8, 2.0), (-5.8, .5, .8, -.1, 2.0), (-7.4, .12, .5, .2, 2.0)], v)
    F.ala(ALA_BLOATER, v, camber=.07)
    dorso(M, ALA_BLOATER, (2.9, 3.9, 5.2, 6.1, 7.2, 8.0), .3)
    centine(M, ALA_BLOATER, (2.9, 3.9, 5.2, 6.1, 7.2, 8.0), .09)
    F.ala(F.pianta_trapezia(3.7, 2.0, 1.0, -5.1, freccia=.8, diedro=6, z0=.35, spess=(.22, .15), punta=.3), v, camber=.07)
    F.ala([(z, le, te, 0, .10) for z, le, te in ((.3, -4.7, -7.2), (1.0, -5.3, -7.5), (1.8, -6.1, -7.6), (2.2, -6.7, -7.4))], v, specchia=False, verticale=True, nome='deriva')
    for s in (-1, 1):
        motore_scoperto(M, 3.55, 1.05, .15, s * 4.6, 9)
        F.fusoliera([(3.6, .62, .75, -.45, 2), (2.1, .82, .95, -.6, 2), (.4, .6, .75, -.45, 2), (-1.4, .1, .3, 0, 2)], v, x0=s * 4.6, nome='gondola')
        pale_piegate(M, s * 4.6, 3.95, .15, (1.75, 1.15, 1.45), .5 + (.4 if s > 0 else 0))
    for i, (x, y, r, h) in enumerate(SACCHE):
        sacca(M, x, y, 1.45 if abs(x) < 2.2 else .4, r * 1.02, h * .74, 20 + i)
    toppe(M, ALA_BLOATER, ((3.2, -.35, 1.4, 1.5), (-3.55, .25, 1.5, 1.6), (5.6, .5, 1.2, 1.5), (-5.7, -.1, 1.3, 1.2), (7.6, .5, 1.0, 1.1), (-7.9, .2, .9, 1.0)), 9)
    spina(M, -3.6, -6.8, 9, 1.0, .38)
    corpo = [(6.6, 1.10, 1.0, 0), (4.2, 2.0, 1.56, 0), (2.2, 2.5, 1.8, 0), (0, 2.55, 1.75, 0), (-2.2, 2.05, 1.45, 0), (-4.0, 1.15, 1.05, .1), (-7.4, .2, .3, .35)]
    avvolgi(M, corpo, 6.0, 4.6, 1.3, .55, 2)
    avvolgi(M, corpo, -3.7, -6.4, 2.4, .50, 6)
    for i, (a, b) in enumerate((((-7.6, 1.9), (-6.0, -.6)), ((3.0, 2.6), (4.0, -.9)))):
        fascia_ala(M, ALA_BLOATER, a, b, .80, 31 + i, alto=.2)
    fauci(M, 6.7, -.05, .92, 11, .8)
    occhi(M, .62, 5.75, 1.16, .20)
    return META_BLOATER


# ---------- spitter ----------
META_SPITTER = dict(id='spitter', cartella='zombies', nome='SPITTER', apertura_m=13.4, apertura_u=52, riquadro_u=(58, 54), verso=-1, tonneau=False, pxu=4.5,
                    eliche=[], bocche=[(0, 5.1)], punte_ala=[(-6.5, .3), (6.5, .3)], scarichi=[(-2.7, -1.2, .3), (2.7, -1.2, .3)], fumo=[(2.7, 1.2, .3)])
ALA_SPITTER = F.pianta_trapezia(6.7, 2.6, 1.0, 1.5, freccia=.5, diedro=7, z0=-.05, spess=(.24, .17), punta=.14)
ACIDO = '#ffd21e'


def spitter(stato=None):
    M = Corpo(ACIDO)
    t = Pelle(-7, 7, -6.2, 5.8, 90, '#615a4a', seme=61)
    t.marcio(610, 1.1)
    t.macchie('#a5853a', 1.5, .62, .18, seme=614, alfa=.7)
    for s in (-1, 1):
        for x in (1.2, 2.1, 3.5, 4.4, 5.3, 6.1):
            t.pannello([(s * x, 1.5), (s * x, -1)], larghezza=.04, forza=.5)
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_SPITTER], [q[2] for q in ALA_SPITTER])) for x in np.linspace(.9, 6.6, 15)], .62, .32, 62 + s)
        t.fuliggine(s * 2.7, 1.2, 4.6, .3, .85)
        t.buco(s * 4.5, .35, .48, 64 + s, .5)
    t.buco(-5.6, .3, .35, 67, .4)
    t.buco(2.7, -2.7, .22, 68, .6)
    t.vene(22, 69, '#2a1412', .055, 1.8)
    t.vene(9, 690, '#1a1206', .05, 1.6, brilla=120)
    t.invecchia(1.2)
    l = Pelle(-6.2, 5.8, -1.6, 2.2, 80, '#615a4a', seme=60)
    l.marcio(600, .9)
    l.invecchia(1.2)
    v = pelle('pelle', t, None, l, ACIDO)
    F.ala(ALA_SPITTER, v, camber=.07)
    dorso(M, ALA_SPITTER, (1.4, 3.5, 4.3, 5.1, 5.9), .22)
    centine(M, ALA_SPITTER, (1.4, 3.5, 4.3, 5.1, 5.9), .065)
    for s in (-1, 1):      # due travi: davanti carlinga, dietro vertebre
        F.fusoliera([(2.9, .34, .42, -.30, 2), (2.2, .46, .56, -.42, 2.1), (.6, .44, .52, -.42, 2.1), (-1.0, .30, .42, -.24, 2), (-2.2, .18, .34, -.06, 2)], v, x0=s * 2.7, nome='trave')
        F.fusoliera([(-1.9, .26, .36, -.14, 2), (-3.4, .22, .32, -.08, 2), (-4.9, .14, .28, .04, 2)], v, x0=s * 2.7, nome='trave')
        for i in range(7):
            F.sfera(s * 2.7, -2.2 - i * .4, .36, .2 - i * .008, M.osso, (1.0, .7, .8), 'vertebra', 12)
        for i in range(4):
            a = .4 + i * np.pi / 2
            F.cilindro((s * 2.7, 2.92, .06), (s * 2.7 + np.cos(a) * (.95 if i % 2 else 1.25), 2.86, .06 + np.sin(a)), .08, M.brunito, r2=.04, lati=8)
        F.ala([(z, le, te, 0, .10) for z, le, te in ((-.4, -4.4, -5.6), (.3, -4.2, -5.7), (.9, -4.7, -5.75), (1.2, -5.1, -5.6))], v, specchia=False, verticale=True, nome='deriva')[0].location.x = s * 2.7
    F.ala([(x, -4.4, -5.55, .22, .11) for x in np.linspace(0, 2.8, 6)], v, camber=0, nome='coda')
    for s in (-1, 1):
        for x in (.45, 1.15, 1.85):
            osso(M, (s * x, -4.5, .34), (s * x, -5.45, .3), .05)
    # corpo: una gola gonfia di acido
    F.fusoliera([(3.6, .92, .80, -.8, 2.0), (2.8, 1.18, 1.0, -1.0, 2.1), (1.6, 1.12, 1.0, -.95, 2.1), (.2, .85, .8, -.7, 2.1), (-1.2, .45, .5, -.3, 2), (-2.2, .1, .2, 0, 2)], v, nome='gola')
    for i, (x, y, r) in enumerate(((0, 1.9, .82), (.62, 2.8, .46), (-.66, 2.65, .52), (-.35, .65, .54), (.5, .5, .44))):
        sacca(M, x, y, .82, r, .82, 60 + i)
    toppe(M, ALA_SPITTER, ((1.6, -.1, .9, 1.2), (-2.0, .7, 1.0, .9), (3.6, .1, 1.0, 1.0), (-3.9, -.15, .9, .9), (5.6, .6, .8, .7)), 3)
    for s in (-1, 1):
        motore_scoperto(M, 2.45, .72, .06, s * 2.7, 7)
    for i, (a, b) in enumerate((((-5.9, 1.0), (-4.4, -.4)), ((3.6, 1.3), (4.0, -.3)))):
        fascia_ala(M, ALA_SPITTER, a, b, .52, 41 + i)
    for s in (-1, 1):
        avvolgi(M, [(2.9, .38, .46, .07), (.6, .48, .56, .07), (-2.2, .22, .26, .11)], 1.8, -1.6, 2.6, .28, 7 + s, x0=s * 2.7)
    avvolgi(M, [(3.6, .96, .84, 0), (.2, .90, .84, 0), (-2.2, .14, .24, 0)], -.1, -1.9, 2.0, .36, 9)
    fauci(M, 3.75, 0, .95, 13, .85, apri=.6)
    for s in (-1, 1):      # mandibole che si aprono di lato
        A._nastro([(s * .95, 3.2, .1), (s * 1.45, 4.0, .1), (s * 1.25, 4.9, .05), (s * .7, 5.35, 0)], .26, M.osso)
        F.cilindro((s * .72, 5.33, 0), (s * .35, 5.45, 0), .12, M.osso, r2=.01, lati=8)
    occhi(M, .55, 3.35, .82, .13)
    return META_SPITTER


PEZZI = {
    'husk': (META, caccia),
    'wraith': (META_WRAITH, lambda stato=None: caccia(True)),
    'shrieker': (META_SHRIEKER, shrieker),
    'bloater': (META_BLOATER, bloater),
    'spitter': (META_SPITTER, spitter),
}
for _m, _ in PEZZI.values():
    _m['fiamma'] = 'a6f04d'
META, costruisci = PEZZI.get(os.environ.get('SOLO'), PEZZI['husk'])      # prova.py guarda META e costruisci
