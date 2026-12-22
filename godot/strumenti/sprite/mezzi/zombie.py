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

LAMIERA, MUFFA, CARNE, RUGGINE, NERO = '#6f7a62', '#39432f', '#8d3f38', '#7a4a2a', '#15140f'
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
        ImageDraw.Draw(self.brilla).line(self.pp(dentro + dentro[:1]), fill=150, width=max(2, int(r * .22 * self.ppm)), joint='curve')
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
        s.osso = vernice_ossa('osso', '#d3c89e', '#5d5236', grana)
        s.osso_scuro = B.materiale('osso_scuro', '#8f8361', .6)
        s.carne = B.materiale('carne', '#7c2f2b', .32, 0, .7)
        s.gola = B.materiale('gola', '#160a0a', .6)
        s.luce = B.materiale('luce', luce, .3, luce_propria=2.6 if luce == ROSSO else 5.5)
        s.alone = B.materiale('alone', luce, .3, luce_propria=1.6)
        s.sacca = B.materiale('sacca', '#7f9a2c', .16, 0, 1.0, luce_propria=.16)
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


def centine(M, stazioni, xs, r=.055, mat=None, k=(.06, .97)):
    """Ossa dentro l'ala, una per ogni x: si vedono dai buchi e sporgono dal bordo strappato. Piu' un longherone."""
    q = np.array([s[:4] for s in stazioni], float)
    p = lambda x: [np.interp(x, q[:, 0], q[:, i]) for i in (1, 2, 3)]
    for s in (-1, 1):
        for x in xs:
            le, te, z = p(x)
            A._nastro([(s * x, le - (le - te) * t, z + .05 * np.sin(np.pi * t)) for t in np.linspace(*k, 8)], r * 2 * (1.1 - .4 * x / q[-1, 0]), mat or M.osso)
        for f, rr in ((.3, 1.5), (.62, 1.1)):
            A._nastro([(s * x, p(x)[0] - (p(x)[0] - p(x)[1]) * f, p(x)[2] + .03) for x in np.linspace(xs[0] * .5, xs[-1] * 1.04, 10)], r * 2 * rr, mat or M.osso)


# ---------- husk e wraith ----------
META = dict(id='husk', cartella='zombies', nome='HUSK', apertura_m=11.6, apertura_u=40, riquadro_u=(46, 42), verso=-1, tonneau=True, pxu=5,
            eliche=[], bocche=[(0, 4.6)], punte_ala=[(-5.5, .4), (5.5, .4)], scarichi=[(0, -4.4, .1)], fumo=[(.6, 1.4)])
META_WRAITH = dict(META, id='wraith', nome='WRAITH', tonneau=False)
ALA_HUSK = F.pianta_trapezia(5.8, 2.9, 1.35, 2.35, freccia=.75, diedro=5, z0=-.30, spess=(.15, .10), punta=.14)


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
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_HUSK], [q[2] for q in ALA_HUSK])) for x in np.linspace(.9, 5.7, 14)], .62, .62, 72 + s)
        t.morsi([(s * 2.6, -5.0), (s * .4, -5.0)], .45, .5, 78 + s)
    # i due lati non sono uguali: un'ala ha perso la punta
    t.buco(3.35, .75, .72, 73, .62)
    t.buco(-2.1, .55, .55, 74, .75)
    t.buco(-4.3, .65, .50, 75, .42)
    t.buco(1.75, -.05, .38, 76)
    ImageDraw.Draw(t.pieno).polygon(t.pp([(4.75, 3), (5.0, 1.3), (4.65, .9), (5.05, .5), (4.5, -.2), (4.7, -2), (7, -2), (7, 3)]), fill=0)
    t.vene(18, 77)
    t.vene(16, 770, '#101a08', .07, 1.5, brilla=230)
    for y in (2.6, 1.6, -1.1, -2.2, -3.2):
        t.pannello([(-.6, y), (.6, y)], forza=.6)
    t.buco(.1, -2.35, .30, 79, .62)
    if ossa:                      # torna la seconda volta: della lamiera restano brandelli carbonizzati
        n = rumore(t.h, t.w, .9 * t.ppm, 991, 3)
        a = np.asarray(t.pieno).copy()
        a[n < .74] = 0
        t.pieno = Image.fromarray(a)
        t.rettangolo(-6, -5.4, 6, 5, '#1d1512', .82)
        bordo = np.clip(1 - np.abs(n - .76) / .035, 0, 1)
        t.brilla = Image.fromarray((bordo * 255).astype(np.uint8))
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
    if not ossa:
        F.fusoliera([(3.7, .56, .52, -.50, 2.0), (2.6, .62, .62, -.62, 2.2), (1.4, .60, .60, -.66, 2.2), (.2, .52, .50, -.6, 2.2), (-1.0, .42, .44, -.5, 2.0),
                     (-2.2, .30, .40, -.34, 2.0), (-3.4, .18, .34, -.12, 2.0), (-4.6, .05, .2, .02, 2.0)], v)
    F.ala(ALA_HUSK, v)
    F.ala(F.pianta_trapezia(2.5, 1.45, .7, -3.05, freccia=.6, diedro=2, z0=.18, spess=(.10, .07), punta=.3), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.1, -2.9, -4.5), (.5, -3.2, -4.75), (.9, -3.6, -4.85), (1.25, -4.0, -4.7))], v if not ossa else M.osso, specchia=False, verticale=True, nome='deriva')
    centine(M, ALA_HUSK, (1.1, 2.0, 2.9, 3.8, 4.7, 5.35))
    for s in (-1, 1):
        for x in (.8, 1.5, 2.1):
            osso(M, (s * x, -3.3 - .18 * x, .2), (s * x, -4.5 - .02 * x, .2), .04)
    osso(M, (4.6, .95, .12), (5.75, .55, .3), .07)         # il moncone dell'ala rotta
    spina(M, 1.0 if ossa else -.9, -4.6, 13 if ossa else 9, .46 if not ossa else .2, .17)
    if ossa:
        costole(M, 2.9, -1.4, 8, .62, .5, 0, .055)
        F.sfera(0, 1.2, 0, .42, M.luce, (.8, 1.6, .7), 'cuore')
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
    tel = B.materiale('telaio', '#4a4638', .7, .4)
    for y, h in ((1.6, .82), (.1, 1.0), (-.5, .86)):
        A._nastro([(np.cos(a) * .40, y, .52 + np.sin(a) * (h - .52)) for a in np.linspace(0, np.pi * (.55 if y == .1 else 1), 14)], .06, tel)
    return META_WRAITH if ossa else META


# ---------- shrieker ----------
META_SHRIEKER = dict(id='shrieker', cartella='zombies', nome='SHRIEKER', apertura_m=9.0, apertura_u=36, riquadro_u=(42, 46), verso=-1, tonneau=False, pxu=5,
                     eliche=[], bocche=[(0, 4.9)], punte_ala=[(-4.3, -2.0), (4.3, -2.0)], scarichi=[(0, -4.2, .1)], fumo=[(0, 0)])
DITA = [((0.5, 1.7), (2.3, 2.6), (4.45, .9)), ((.5, 1.5), (2.3, 2.6), (3.7, -1.9)), ((.5, 1.3), (2.0, 1.7), (2.35, -2.6)), ((.4, .9), (1.1, .4), (1.1, -2.7))]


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
        me = F.prisma([(s * x, y) for x, y in (pianta if s < 0 else pianta[::-1])][::-1], -.02, .03, v, 0, 'membrana')
        for d, r in zip(DITA, (.12, .085, .075, .065)):
            A._nastro([(s * p[0], p[1], .10) for p in (d if d[0] != d[1] else d[1:])], r * 2, M.osso)
            F.sfera(s * d[1][0], d[1][1], .1, r * 1.7, M.osso, seg=10)
            F.cilindro((s * d[2][0], d[2][1], .1), (s * (d[2][0] + (.35 if d is DITA[0] else 0)), d[2][1] - .45, .1), r * .8, M.osso, r2=.01, lati=8)
        F.cilindro((s * 2.3, 2.6, .1), (s * 2.55, 3.35, .15), .09, M.osso, r2=.01, lati=8)      # artiglio
    # corpo di vertebre e costole, con un resto di fusoliera e gli impennaggi di un aereo
    spina(M, 2.3, -4.3, 15, .22, .24)
    costole(M, 2.1, -.6, 7, .62, .44, .05, .06)
    F.sfera(0, 1.0, .0, .36, M.carne, (.9, 2.2, .8), 'viscere')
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
ALA_BLOATER = F.pianta_trapezia(8.75, 4.2, 2.1, 3.1, freccia=1.0, diedro=4, z0=-.1, spess=(.16, .10), punta=.12)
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
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_BLOATER], [q[2] for q in ALA_BLOATER])) for x in np.linspace(2.4, 8.6, 14)], .85, .75, 92 + s)
        t.fuliggine(s * 4.6, 2.0, 4.2, .5, .8)
    t.buco(6.0, .9, .75, 95, .85)
    t.buco(-7.3, .8, .65, 96, .8)
    t.buco(-3.2, -.2, .5, 97, .6)
    t.vene(34, 98, '#33141a', .08, 2.6)
    t.vene(16, 980, '#101a08', .10, 2.4, brilla=200)
    t.invecchia(1.2)
    l = Pelle(-8.4, 8.4, -2.6, 3.2, 60, '#6d7458', seme=99)
    l.marcio(990, 1.4)
    l.vene(20, 991, '#33141a', .08, 2.0)
    l.invecchia(1.2)
    v = pelle('pelle', t, None, l)
    F.fusoliera([(6.6, 1.05, .95, -1.0, 2.0), (5.6, 1.45, 1.25, -1.3, 2.1), (4.2, 1.95, 1.5, -1.6, 2.2), (2.2, 2.45, 1.75, -1.8, 2.2), (0, 2.5, 1.7, -1.8, 2.2), (-2.2, 2.0, 1.4, -1.4, 2.1),
                 (-4.0, 1.1, 1.0, -.8, 2.0), (-5.8, .5, .8, -.1, 2.0), (-7.4, .12, .5, .2, 2.0)], v)
    F.ala(ALA_BLOATER, v)
    centine(M, ALA_BLOATER, (2.9, 3.9, 5.2, 6.1, 7.2, 8.0), .09)
    F.ala(F.pianta_trapezia(3.7, 2.0, 1.0, -5.1, freccia=.8, diedro=0, z0=.35, spess=(.11, .08), punta=.3), v, camber=0)
    F.ala([(z, le, te, 0, .10) for z, le, te in ((.3, -4.7, -7.2), (1.0, -5.3, -7.5), (1.8, -6.1, -7.6), (2.2, -6.7, -7.4))], v, specchia=False, verticale=True, nome='deriva')
    for s in (-1, 1):
        A.motore_radiale(M, 4.3, .85, 2.3, v, x=s * 4.6, z=.15, ogiva=None, cilindri=7)
        F.fusoliera([(2.1, .82, .95, -.6, 2), (.4, .6, .75, -.45, 2), (-1.4, .1, .3, 0, 2)], v, x0=s * 4.6, nome='gondola')
        for i in range(3):      # pale spezzate
            a = .5 + i * 2.1 + (.4 if s > 0 else 0)
            q = (1.75, 1.05, 1.5)[i]
            F.cilindro((s * 4.6, 4.45, .15), (s * 4.6 + np.cos(a) * q, 4.4, .15 + np.sin(a) * q), .11, M.brunito, r2=.05, lati=8)
    rng = np.random.default_rng(9)
    for x, y, r, h in SACCHE:
        z = 1.35 if abs(x) < 2.2 else .35
        F.sfera(x, y, z, r * 1.06, M.carne, (1, 1, h * .62), 'bordo_sacca', 24)
        F.sfera(x, y, z + .16, r * .93, M.sacca, (1, 1, h * .72), 'sacca', 24)
        F.sfera(x - r * .12, y - r * .05, z + .30 + r * .1, r * .5, M.sacca_viva, (1, 1, h * .95), 'cuore_sacca', 18)
        for _ in range(5):
            a = rng.uniform(0, 6.28)
            A._nastro([(x + np.cos(a) * r * k, y + np.sin(a) * r * k, z + .16 + r * h * .74 * np.sqrt(max(0, 1 - (k * .98) ** 2))) for k in np.linspace(.25, 1.0, 7)], .07, M.carne)
    fauci(M, 6.7, -.05, .92, 11, .8)
    occhi(M, .62, 5.75, 1.16, .20)
    return META_BLOATER


# ---------- spitter ----------
META_SPITTER = dict(id='spitter', cartella='zombies', nome='SPITTER', apertura_m=13.4, apertura_u=52, riquadro_u=(58, 54), verso=-1, tonneau=False, pxu=4.5,
                    eliche=[], bocche=[(0, 5.1)], punte_ala=[(-6.5, .3), (6.5, .3)], scarichi=[(-2.7, -1.2, .3), (2.7, -1.2, .3)], fumo=[(2.7, 1.2, .3)])
ALA_SPITTER = F.pianta_trapezia(6.7, 2.6, 1.0, 1.5, freccia=.5, diedro=5, z0=-.05, spess=(.15, .10), punta=.14)
ACIDO = '#ffd21e'


def spitter(stato=None):
    M = Corpo(ACIDO)
    t = Pelle(-7, 7, -6.2, 5.8, 90, '#615a4a', seme=61)
    t.marcio(610, 1.1)
    t.macchie('#a5853a', 1.5, .62, .18, seme=614, alfa=.7)
    for s in (-1, 1):
        for x in (1.2, 2.1, 3.5, 4.4, 5.3, 6.1):
            t.pannello([(s * x, 1.5), (s * x, -1)], larghezza=.04, forza=.5)
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_SPITTER], [q[2] for q in ALA_SPITTER])) for x in np.linspace(.9, 6.6, 15)], .62, .55, 62 + s)
        t.fuliggine(s * 2.7, 1.2, 4.6, .3, .85)
        t.buco(s * 4.5, .35, .48, 64 + s, .5)
    t.buco(-5.6, .3, .35, 67, .4)
    t.buco(2.7, -2.7, .22, 68, .6)
    t.vene(22, 69, '#2a1412', .055, 1.8)
    t.vene(14, 690, '#1a1206', .07, 1.8, brilla=210)
    t.invecchia(1.2)
    l = Pelle(-6.2, 5.8, -1.6, 2.2, 80, '#615a4a', seme=60)
    l.marcio(600, .9)
    l.invecchia(1.2)
    v = pelle('pelle', t, None, l, ACIDO)
    F.ala(ALA_SPITTER, v)
    centine(M, ALA_SPITTER, (1.4, 3.5, 4.3, 5.1, 5.9), .065)
    for s in (-1, 1):      # due travi: davanti carlinga, dietro vertebre
        F.fusoliera([(2.9, .34, .42, -.30, 2), (2.2, .46, .56, -.42, 2.1), (.6, .44, .52, -.42, 2.1), (-1.0, .30, .42, -.24, 2), (-2.2, .18, .34, -.06, 2)], v, x0=s * 2.7, nome='trave')
        for i in range(8):
            y = -2.2 - i * .38
            F.sfera(s * 2.7, y, .16, .22 - i * .008, M.osso, (1.15, .85, 1), 'vertebra', 12)
        for i in range(4):
            a = .4 + i * np.pi / 2
            F.cilindro((s * 2.7, 2.92, .06), (s * 2.7 + np.cos(a) * (.95 if i % 2 else 1.25), 2.86, .06 + np.sin(a)), .08, M.brunito, r2=.04, lati=8)
        F.ala([(z, le, te, 0, .10) for z, le, te in ((-.4, -4.4, -5.6), (.3, -4.2, -5.7), (.9, -4.7, -5.75), (1.2, -5.1, -5.6))], v, specchia=False, verticale=True, nome='deriva')[0].location.x = s * 2.7
    F.ala([(x, -4.6, -5.4, .22, .08) for x in np.linspace(0, 2.8, 6)], v, camber=0, nome='coda')
    # corpo: una gola gonfia di acido
    F.fusoliera([(3.6, .92, .80, -.8, 2.0), (2.8, 1.18, 1.0, -1.0, 2.1), (1.6, 1.12, 1.0, -.95, 2.1), (.2, .85, .8, -.7, 2.1), (-1.2, .45, .5, -.3, 2), (-2.2, .1, .2, 0, 2)], v, nome='gola')
    for x, y, r in ((0, 1.9, .78), (.62, 2.75, .45), (-.66, 2.6, .5), (-.35, .75, .5), (.45, .6, .42)):
        F.sfera(x, y, .72, r * 1.08, M.carne, (1, 1, .72), 'bordo_sacca', 22)
        F.sfera(x, y, .80, r * .95, M.sacca, (1, 1, .80), 'sacca', 22)
        F.sfera(x, y, .92, r * .60, M.sacca_viva, (1, 1, .85), 'cuore_sacca', 16)
    fauci(M, 3.75, 0, .95, 13, .85, apri=.6)
    for s in (-1, 1):      # mandibole che si aprono di lato
        A._nastro([(s * .95, 3.2, .1), (s * 1.45, 4.0, .1), (s * 1.25, 4.9, .05), (s * .7, 5.35, 0)], .26, M.osso)
        F.cilindro((s * .72, 5.33, 0), (s * .35, 5.45, 0), .12, M.osso, r2=.01, lati=8)
    occhi(M, .55, 3.35, .82, .13)
    return META_SPITTER


# ---------- MOTHER ROT ----------
META_MADRE = dict(id='mother_rot', cartella='zombies', nome='MOTHER ROT', apertura_m=46, apertura_u=216, riquadro_u=(232, 204), verso=-1, tonneau=False, pxu=2.5,
                  virate=[-16, -8, 0, 8, 16], centro_u=(0, 0), eliche=[], bocche=[(0, 19.5)], punte_ala=[(-22.6, 1), (22.6, 1)],
                  scarichi=[(-17, 1, 1), (-10.5, 2.5, 1), (10.5, 2.5, 1), (17, 1, 1)], fumo=[(-10.5, 5, 1), (10.5, 5, 1)])
ALA_MADRE = F.pianta_trapezia(23, 11, 4.6, 8.2, freccia=2.6, diedro=3, z0=.4, spess=(.16, .10), punta=.10)
NIDI = [(-8.2, 3.4), (8.2, 3.4), (-14.4, 1.4), (14.4, 1.4)]          # le sacche che si rompono: pezzi del boss
CUORE = (0, 3.2)


def _nido(M, x, y, z, r, viva=True, seme=0):
    rng = np.random.default_rng(seme)
    F.sfera(x, y, z, r * 1.12, M.carne, (1, 1, .55), 'bordo_nido', 28)
    if viva:
        F.sfera(x, y, z + .25, r, M.sacca, (1, 1, .72), 'nido', 28)
        F.sfera(x - r * .1, y - r * .05, z + .5, r * .62, M.sacca_viva, (1, 1, .98), 'larva', 22)
        F.sfera(x - r * .15, y + r * .1, z + r * .62, r * .26, M.luce, (1, 1.5, .8), 'pupilla', 14)
    else:
        F.sfera(x, y, z + .25, r * .92, M.gola, (1, 1, .62), 'vuoto', 28)
        for i in range(9):
            a = i * .7 + rng.uniform(-.15, .15)
            F.cilindro((x + np.cos(a) * r, y + np.sin(a) * r, z + .3), (x + np.cos(a) * r * 1.25, y + np.sin(a) * r * 1.25, z + 1.2), r * .16, M.carne, r2=.05, lati=8)
    for _ in range(8 if viva else 4):
        a = rng.uniform(0, 6.28)
        A._nastro([(x + np.cos(a + .25 * k) * r * k, y + np.sin(a + .25 * k) * r * k, z + .3 + r * .72 * np.sqrt(max(0, 1 - (k * .97) ** 2))) for k in np.linspace(.3, 1.02, 9)], .26, M.carne)


def madre(stato=None):
    """Idrovolante gigante diventato un alveare: scafo gonfio, quattro sacche sulle ali, un cuore in mezzo."""
    M = Corpo(VERDE, .55)
    t = Pelle(-24, 24, -21.5, 19, 30, '#66704f', seme=31)
    t.marcio(310, 3.6)
    t.macchie('#8f9a48', 5.5, .60, .3, seme=314, alfa=.6)
    for s in (-1, 1):
        for x in (4.5, 6.2, 11.2, 12.8, 17.2, 19, 20.6, 22):
            t.pannello([(s * x, 9), (s * x, -4)], larghezza=.12, forza=.55)
        t.pannello([(s * 3, 4.6), (s * 22.5, 3)], larghezza=.12)
        t.morsi([(s * x, np.interp(x, [q[0] for q in ALA_MADRE], [q[2] for q in ALA_MADRE])) for x in np.linspace(3.4, 22.6, 24)], 1.9, 1.9, 32 + s)
        t.fuliggine(s * 10.8, 5, 9, .9, .8)
        t.fuliggine(s * 17.2, 3.6, 7, .8, .8)
        t.buco(s * 19.6, 2.1, 1.3, 35 + s, 1.6)
        t.buco(s * 5.6, -.4, .9, 38 + s, 1.1)
    t.buco(11.4, -.6, 1.0, 41, .8)
    t.buco(-21.4, 1.2, .9, 42, 1.0)
    t.buco(1.3, -11.2, .8, 43, 1.7)
    t.vene(60, 44, '#2f1218', .2, 6)
    t.vene(34, 45, '#101a08', .24, 6, brilla=215)
    t.invecchia(1.2)
    l = Pelle(-21.5, 19, -6, 9, 26, '#66704f', seme=46)
    l.marcio(460, 3.2)
    l.vene(20, 461, '#2f1218', .2, 5)
    l.invecchia(1.2)
    v = pelle('pelle', t, None, l)
    F.fusoliera([(17.6, 2.6, 2.2, -2.4, 2.0), (15.5, 3.5, 3.0, -3.2, 2.1), (12, 4.5, 3.6, -4.0, 2.2), (7, 5.5, 4.0, -4.4, 2.2), (2, 5.7, 4.0, -4.2, 2.2), (-3, 4.6, 3.4, -3.2, 2.1),
                 (-8, 3.0, 2.7, -1.8, 2.0), (-13, 1.7, 2.3, -.4, 2.0), (-18.5, .5, 1.7, .6, 2.0)], v)
    F.ala(ALA_MADRE, v)
    centine(M, ALA_MADRE, (5.0, 6.8, 8.6, 11.0, 12.6, 16.4, 18.0, 19.6, 21.2), .24)
    F.ala(F.pianta_trapezia(9.6, 5.2, 2.6, -12.4, freccia=2.4, diedro=6, z0=1.8, spess=(.11, .08), punta=.25), v, camber=0)
    for s in (-1, 1):
        d = F.ala([(z, le, te, 0, .10) for z, le, te in ((1.4, -13.2, -18.6), (3.4, -14, -19.4), (5.4, -15.6, -19.8), (6.4, -17, -19.4))], v, specchia=False, verticale=True, nome='deriva')[0]
        d.location.x = s * 6.6
        for x, y in ((10.8, 7.2), (17.2, 5.0)):
            A.motore_radiale(M, y + 1.3, 1.7, 2.6, v, x=s * x, z=.8, ogiva=None, cilindri=9)
            F.fusoliera([(y - 1, 1.7, 2.4, -.8, 2), (y - 4, 1.2, 1.9, -.4, 2), (y - 7, .2, 1.0, .3, 2)], v, x0=s * x, nome='gondola')
            for i in range(4):
                a = .5 + i * np.pi / 2 + x
                q = (3.4, 1.9, 2.7, 1.4)[i]
                F.cilindro((s * x, y + 1.7, .8), (s * x + np.cos(a) * q, y + 1.6, .8 + np.sin(a) * q), .22, M.brunito, r2=.1, lati=8)
        for i, y in enumerate((9.5, 6.4, 3.2, 0)):           # costole che bucano lo scafo ai lati del cuore
            A._nastro([(s * (1.9 + 4.0 * np.sin(k)), y - .5 * k, 3.4 + 1.5 * np.cos(k)) for k in np.linspace(.1, 1.75, 10)], .62, M.osso)
    spina(M, -3.2, -17.6, 13, 3.0, .75)
    # il cuore: la sacca piu' grande, tra le costole
    F.sfera(*CUORE, 2.9, 3.9, M.carne, (.95, 1.25, .5), 'bordo_cuore', 32)
    F.sfera(*CUORE, 3.3, 3.3, M.sacca, (.95, 1.25, .75), 'cuore', 32)
    F.sfera(CUORE[0], CUORE[1] - .2, 4.0, 2.1, M.sacca_viva, (.95, 1.3, .95), 'nucleo', 24)
    rng = np.random.default_rng(5)
    for _ in range(12):
        a = rng.uniform(0, 6.28)
        A._nastro([(CUORE[0] + np.cos(a + .3 * k) * 3.2 * k, CUORE[1] + np.sin(a + .3 * k) * 4.1 * k, 3.4 + 2.5 * np.sqrt(max(0, 1 - (k * .97) ** 2))) for k in np.linspace(.3, 1.05, 10)], .3, M.carne)
    for i, (x, y) in enumerate(NIDI):
        _nido(M, x, y, 1.9 if abs(x) < 10 else 1.5, 2.15 if abs(x) < 10 else 1.95, True, 50 + i)
    for x, y, r in ((2.9, 12.2, 1.0), (-2.7, 13.0, 1.2), (-3.6, 10.2, .8), (1.5, -6.2, 1.0), (-1.9, -5.0, 1.3), (3.2, -3.0, .9)):
        F.sfera(x, y, 3.0 if y > 0 else 2.6, r * 1.1, M.carne, (1, 1, .8), 'bordo_sacca', 20)
        F.sfera(x, y, 3.2 if y > 0 else 2.8, r, M.sacca, (1, 1, .95), 'sacca', 20)
        F.sfera(x, y, 3.5 if y > 0 else 3.1, r * .5, M.sacca_viva, (1, 1, 1.1), 'cuore_sacca', 14)
    # muso: una bocca larga con sei occhi sopra
    F.anello(0, 17.7, -.1, 2.7, .5, M.carne, 'y')
    fauci(M, 17.8, -.1, 2.5, 15, 2.6)
    for x, y, r in ((.9, 15.6, .55), (2.0, 14.9, .42), (2.7, 13.9, .32)):
        occhi(M, x, y, 2.75 - x * .12, r)
    return META_MADRE


META_NIDO = dict(id='mother_rot_sac_dead', cartella='zombies', nome='sacca di Mother Rot scoppiata', apertura_m=5.6, apertura_u=26.3, riquadro_u=(34, 34), verso=-1, tonneau=False, pxu=2.5,
                 virate=[0], eliche=[], bocche=[], punte_ala=[], scarichi=[], fumo=[])


def nido_rotto(stato=None):
    M = Corpo(VERDE)
    _nido(M, 0, 0, 0, 2.15, False, 60)
    return META_NIDO


# ---------- CARRION KING ----------
META_RE = dict(id='carrion_king', cartella='zombies', nome='CARRION KING', apertura_m=40, apertura_u=196, riquadro_u=(212, 176), verso=-1, tonneau=False, pxu=2.5,
               virate=[-24, -12, 0, 12, 24], centro_u=(0, 0), eliche=[], bocche=[(0, 15.8)], punte_ala=[(-19.4, -4), (19.4, -4)],
               scarichi=[(-3.4, -3.5, .8), (3.4, -3.5, .8)], fumo=[(-6, 4, .5), (6, 4, .5)])
BRACCIO = [(1.8, 4.6), (9.4, 9.4), (19.2, 1.2)]
PENNE = [(3.0, 5.2, 3.4, -7.4), (4.8, 6.4, 5.8, -8.4), (6.6, 7.6, 8.2, -8.8), (8.3, 8.8, 10.6, -8.6), (10.2, 8.9, 13.0, -7.6), (12.1, 7.2, 15.2, -6.0), (14.0, 5.6, 17.0, -4.2), (15.9, 4.0, 18.4, -2.2), (17.6, 2.6, 19.4, -.4)]


def re_carogna(stato=None):
    """Uccello d'ossa grande come un bombardiere: le penne sono pale d'elica e lame d'ala, la corona e' un cerchio di bombe."""
    M = Corpo(ROSSO, .55)
    t = Pelle(-20.5, 20.5, -16, 17, 30, '#54524a', seme=21)
    t.marcio(210, 2.4)
    t.macchie('#8a8a80', 2.2, .66, .2, seme=214, alfa=.6)
    t.vene(50, 22, '#1d0d10', .16, 4)
    t.vene(26, 23, '#1a0806', .2, 4, brilla=220)
    for s in (-1, 1):
        t.buco(s * 6.4, -1.5, .7, 24 + s, 1.3)
        t.buco(s * 11.6, .5, .6, 27 + s, 1.0)
    t.invecchia(1.2)
    v = pelle('lame', t, None, None, ROSSO)
    for s in (-1, 1):
        for i, (x0, y0, x1, y1) in enumerate(PENNE):         # penne: lame con la punta spezzata
            d = np.array([x1 - x0, y1 - y0])
            n = np.array([-d[1], d[0]]) / np.hypot(*d)
            w = .95 - .035 * i
            p = [np.array([x0, y0]) + d * k + n * q * w for k, q in ((0, -.55), (.55, -1.0), (.9, -.72), (1.0, -.1), (.93, .25), (.86, .85), (.5, .95), (0, .55))]
            z = .1 + .10 * i
            F.prisma([(s * q[0], q[1]) for q in (p if s > 0 else p[::-1])], z - .08, z + .10, v, .05, 'penna')
            A._nastro([(s * x0, y0, z + .22), (s * (x0 + d[0] * .82), y0 + d[1] * .82, z + .16)], .34, M.osso)
        a, b, c = BRACCIO
        for (p, q, r) in ((a, b, .62), (b, c, .48)):
            osso(M, (s * p[0], p[1], 1.5), (s * q[0], q[1], 1.5), r)
        osso(M, (s * 9.6, 8.6, 1.3), (s * 17.6, 1.6, 1.3), .30)
        for k, (dx, dy) in enumerate(((.6, 4.4), (-1.0, 3.9), (2.2, 3.7))):    # artigli
            A._nastro([(s * 9.4, 9.4, 1.6), (s * (9.4 + dx * .7), 9.4 + dy * .65, 1.9), (s * (9.4 + dx * .8), 9.4 + dy, 1.4)], .5 - .08 * k, M.osso)
        # due motori ancora accesi tra le costole
        A.motore_radiale(M, 5.6, 1.35, 2.6, v, x=s * 3.7, z=.5, ogiva=None, cilindri=7)
        F.fusoliera([(3.4, 1.3, 1.6, -.8, 2), (-.5, .95, 1.4, -.4, 2), (-3.4, .55, .9, 0, 2)], v, x0=s * 3.7, nome='gondola')
        F.sfera(s * 3.7, -3.5, .5, .6, M.luce, (1, 1.6, 1), 'scarico', 14)
    spina(M, 6.2, -13.4, 21, 1.6, .85)
    costole(M, 6.0, -3.2, 9, 2.7, 1.9, .5, .24)
    F.sfera(0, 2.4, .3, 1.35, M.luce, (.9, 1.7, .8), 'cuore', 24)
    F.sfera(0, 2.0, 0, 1.75, M.carne, (.95, 2.0, .7), 'viscere', 24)
    # coda a ventaglio
    for s in (-1, 1):
        for i, a in enumerate((.12, .42, .74)):
            q = 5.6 - .5 * i
            p0 = np.array([s * .3, -11.2])
            e = p0 + np.array([s * np.sin(a), -np.cos(a)]) * q
            n = np.array([np.cos(a), s * np.sin(a)]) * .72
            F.prisma([tuple(p0 - n * .5), tuple(e - n), tuple(e + n), tuple(p0 + n * .5)], .5 + .12 * i, .7 + .12 * i, v, .04, 'timoniera')
            A._nastro([(*p0, 1.0 + .1 * i), (*e, .8 + .1 * i)], .26, M.osso)
    # collo e teschio col becco
    F.fusoliera([(16.4, .14, .1, -.5, 2), (14.6, .8, .75, -.4, 2.1), (12.6, 1.5, 1.5, -.5, 2.2), (10.6, 2.15, 2.2, -.8, 2.2), (8.6, 1.9, 2.0, -.7, 2.1), (7.2, .9, 1.4, -.2, 2)], M.osso, nome='teschio')
    F.fusoliera([(15.2, .35, -.7, -1.2, 2), (12, 1.1, -.8, -1.6, 2), (8.6, 1.2, -.6, -1.4, 2)], M.osso_scuro, nome='mandibola')
    for s in (-1, 1):
        F.sfera(s * 1.25, 11.2, 1.45, .98, M.gola, (1, 1.35, 1), 'orbita', 20)
        F.sfera(s * 1.34, 11.5, 2.0, .60, M.luce, (.85, 1.2, .8), 'occhio', 18)
        A._nastro([(s * .42, 12.9, 1.75), (s * .95, 11.75, 2.55), (s * 1.6, 10.7, 2.75), (s * 2.25, 10.0, 2.2)], .62, M.osso)       # arcata che scende verso il becco
        F.sfera(s * .42, 13.6, .85, .22, M.gola, (1, 2, 1), 'narice', 10)
    for i in range(7):                                     # corona di bombe arrugginite
        a = np.pi + np.pi * i / 6
        x, y = np.cos(a) * 2.0, 8.8 + np.sin(a) * 1.5
        F.cilindro((x, y, 2.0), (x * 1.75, y + np.sin(a) * 1.6 + .2, 3.7), .30, M.brunito, r2=.24, lati=12)
        F.cilindro((x * 1.75, y + np.sin(a) * 1.6 + .2, 3.7), (x * 2.0, y + np.sin(a) * 2.2 + .2, 4.4), .24, M.luce if i % 2 else M.osso, r2=.03, lati=12)
    return META_RE



PEZZI = {
    'husk': (META, caccia),
    'wraith': (META_WRAITH, lambda stato=None: caccia(True)),
    'shrieker': (META_SHRIEKER, shrieker),
    'bloater': (META_BLOATER, bloater),
    'spitter': (META_SPITTER, spitter),
    'mother_rot': (META_MADRE, madre),
    'mother_rot_sac_dead': (META_NIDO, nido_rotto),
    'carrion_king': (META_RE, re_carogna),
}
for _m, _ in PEZZI.values():
    _m['fiamma'] = 'ff4a30' if _m['id'] == 'carrion_king' else 'a6f04d'
META, costruisci = PEZZI.get(os.environ.get('SOLO'), PEZZI['husk'])      # prova.py guarda META e costruisci
