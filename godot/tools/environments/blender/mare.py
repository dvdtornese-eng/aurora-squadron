"""Relitti e rottami in mare per Aurora Squadron 2D: portaerei, mercantile arenato, detriti, chiazze d'olio.
Riusa materiali, geometria e resa di uomo.py. Uso:
    python3 mare.py                     rigenera tutto
    python3 mare.py detriti_mare_01     solo gli oggetti indicati
    python3 mare.py --prova NOME        prima rotazione, pochi campioni, in out/uomo/_prove
    python3 mare.py --foglio            ricompone out/mare_foglio.jpg
"""
import sys, os, math, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import uomo
from uomo import *

# ================================================================== materiali
def ponte_volo(nome, buchi, disco, crepe=()):
    """Ponte di volo in legno stinto: tavole per il lungo, bruciature attorno ai fori, disco rosso sbiadito."""
    k = Nodi(nome); passo = .62
    tav = k.cella(k.op('DIVIDE', k.x, passo), k.op('DIVIDE', k.op('ADD', k.y, k.op('MULTIPLY', k.cella(k.op('DIVIDE', k.x, passo), 0.0), 9.0)), 5.5))
    c = k.rampa(tav, [(0, tinta('#6f675a')), (.5, tinta('#8a8170')), (1, tinta('#a0967f'))])
    g = k.rumore(k.scala(k.pos, (5.0, .5, 1)), 1, 5, .65); c = k.moltiplica(c, k.fra(k.soglia(g, .3, .7), .82, 1.12))
    c = k.moltiplica(c, k.fra(k.soglia(k.rumore(k.pos, .22, 6, .65), .34, .66), .68, 1.10))
    c = k.moltiplica(c, k.op('SUBTRACT', 1.0, k.op('MULTIPLY', k.righe(k.x, passo, .075), .42)))
    c = k.moltiplica(c, k.op('SUBTRACT', 1.0, k.op('MULTIPLY', k.righe(k.y, 9.0, .14), .5)))
    n = k.rumore(k.pos, .9, 5, .7)
    # linea di mezzeria stinta, a tratti
    m = k.op('MULTIPLY', k.soglia(k.op('ABSOLUTE', k.x), .22, .12), k.soglia(k.op('PINGPONG', k.y, 2.6), 1.0, 1.3))
    c = k.mix(k.op('MULTIPLY', m, k.fra(k.soglia(n, .4, .6), 0, .6)), c, tinta('#c4c0b0'))
    def dist(x, y, sx=1.0, sy=1.0):
        return k.op('SQRT', k.op('ADD', k.op('POWER', k.op('MULTIPLY', k.op('SUBTRACT', k.x, x), sx), 2), k.op('POWER', k.op('MULTIPLY', k.op('SUBTRACT', k.y, y), sy), 2)))
    # disco del Sol Levante, consumato e scrostato
    d = dist(0.0, disco[0]); r = disco[1]; usura = k.soglia(k.rumore(k.pos, 1.1, 6, .75), .62, .48)
    c = k.mix(k.op('MULTIPLY', k.soglia(d, r+.7, r+.55), k.fra(usura, .2, .6)), c, tinta('#aaa493'))
    c = k.mix(k.op('MULTIPLY', k.soglia(d, r+.08, r-.08), k.fra(usura, .35, .9)), c, k.moltiplica(tinta('#784a42'), k.fra(g, .7, 1.25)))
    # fuliggine e carbone
    fr = k.fra(k.rumore(k.pos, .55, 6, .72, .8), -2.4, 2.4)
    for x, y, rr in buchi:
        d = k.op('ADD', dist(x, y, 1.0, .75), fr)
        c = k.mix(k.op('MULTIPLY', k.soglia(d, rr*2.3, rr*1.1), .82), c, tinta('#33302d'))
        c = k.mix(k.soglia(d, rr*1.35, rr*.95), c, tinta('#171615'))
    for x, y, rr in crepe:
        d = k.op('ADD', dist(x, y, .45, 1.8), k.op('MULTIPLY', fr, .6)); c = k.mix(k.op('MULTIPLY', k.soglia(d, rr, rr*.3), .7), c, tinta('#2b2926'))
    c, a = acqua(k, c); return k.fine(c, .85, 0, g, .4, .05, a)

def schiuma_mat(nome):
    """Velo di schiuma e acqua smossa: solo alfa a chiazze."""
    k = Nodi(nome); r = k.rumore(k.pos, 1.1, 6, .72, 1.2)
    a = k.op('MULTIPLY', k.soglia(r, .52, .70), .38)
    a = k.op('MULTIPLY', a, k.soglia(k.v, 1.0, .35))
    return k.fine(tinta('#b9ced0'), 1.0, alfa=a)

MATERIALI.update(
    mare_schiuma=schiuma_mat,
    car_scafo=lambda n: lamiera(n, '#646a6b', '#737877', '#4e5455', .75, '#6d5a4c', .08, colature=.5),
    car_grigia=lambda n: lamiera(n, '#878c8a', '#979b96', '#6f7472', .55, '#74655a', .08, colature=.45),
    car_carbone=lambda n: lamiera(n, '#3a3734', '#4d4843', '#262524', .7, '#5c4a3f', .05, colature=.4),
    tr_scafo=lambda n: lamiera(n, '#565654', '#666461', '#41403f', 1.0, '#76563f', .08, colature=.55),
    tr_ponte=lambda n: lamiera(n, '#746c62', '#877e72', '#575049', .95, '#7a5a42', .05, colature=.45),
    tr_grigia=lambda n: lamiera(n, '#7b7a74', '#8c8a82', '#64625d', .9, '#79593f', .05, colature=.5),
    tr_bianca=lambda n: lamiera(n, '#99968a', '#aba798', '#77736a', .8, '#77594a', .05, colature=.6),
    det_grigio=lambda n: vernice(n, '#8f9492', .35, ruv=.8), det_telo=lambda n: tela(n, '#868a80', '#a3a699', '#666b62'),
    det_chiglia=lambda n: legno(n, '#8d8475', '#a89e8c', '#6d665b', '#a8a9a0', .35))

# ================================================================== geometria comune
def liv(y, punti):
    """Interpolazione lineare a tratti di (y, valore)."""
    return float(np.interp(y, [p[0] for p in punti], [p[1] for p in punti]))

def piastra(k, mat, x0, x1, y0, y1, passo, z, tieni, muovi=None):
    """Lamiera o tavolato a quadretti: z(x,y) la quota, tieni(x,y) dice quali quadretti restano."""
    nx, ny = max(1, round((x1-x0)/passo)), max(1, round((y1-y0)/passo)); idx = {}; P = []; U = []; F = []
    def v(i, j):
        if (i, j) not in idx:
            x, y = x0+(x1-x0)*i/nx, y0+(y1-y0)*j/ny
            if muovi: x, y = muovi(x, y, i, j)
            idx[i, j] = len(P); P.append((x, y, z(x, y))); U.append((x, y))
        return idx[i, j]
    for j in range(ny):
        for i in range(nx):
            if tieni(x0+(x1-x0)*(i+.5)/nx, y0+(y1-y0)*(j+.5)/ny): F.append((v(i, j), v(i+1, j), v(i+1, j+1), v(i, j+1)))
    k.metti(mat, P, F, U)

def fianco(k, mat, b, yA, yB, z0, z1, sg, rientro=.14, file=3):
    """Fiancata a corsi di lamiera da quota z0 (alto) a z1 (basso); b(y) = mezza larghezza."""
    D = z0-z1
    def f(u, v):
        y = yA+u; t = v/D; return V((sg*b(y)*(1-rientro*t*t), y, z0-v)), V((sg, 0, .1)).normalized()
    k.fogli(mat, f, yB-yA, D, 1.1, 3, file, .0, 2, .5, .0)

def rottame(k, mats, cx, cy, sx, sy, z, n, l=(.6, 2.6), w=(.08, .7), incl=.6):
    """Pezzi contorti sparsi."""
    for _ in range(n):
        k.box(k.r.choice(mats), (cx+k.r.uniform(-sx, sx), cy+k.r.uniform(-sy, sy), z+k.r.uniform(-.4, .4)), (k.r.uniform(*w), k.r.uniform(*l), .08),
              M=(Rz(k.r.uniform(0, 6.3)) @ Rx(k.r.uniform(-incl, incl))).to_3x3())

def antiaerea(k, x, y, z, a):
    k.cil('car_grigia', (x, y, z), (x, y, z+.55), .75, n=10); d = V((math.cos(a), math.sin(a), 0)); l = V((-d.y, d.x, 0))
    k.box('car_carbone', (x, y, z+.8), (.9, .9, .5), a)
    for s in (-1, 1): p = V((x, y, z+.95))+l*.24*s; k.cil('metallo_sc', p, p+d*2.0+Z*.35, .11, n=6)

# ================================================================== portaerei
BUCHI = ((-1.4, 25.0, 3.3), (2.0, -2.5, 4.1), (-3.0, -17.0, 2.2), (2.6, -33.0, 3.0))
ASCENSORE = (.3, 11.0, 4.3, 4.6)          # cx, cy, mezza larghezza, mezza lunghezza
MATERIALI['car_ponte'] = lambda n: ponte_volo(n, BUCHI, (38.0, 4.6), ((0, 31.5, 6.5), (-2.0, -41, 4.5), (-2.5, 9.0, 3.2)))

@oggetto('relitto_portaerei_01', (15, 110), 3, immersione=dict(attiva=True, fondo=4.6, acqua=tinta('#356875')), altezza=8.0)
def relitto_portaerei_01(k):
    """Portaerei da 115 m: ponte di legno sfondato, ascensore crollato, isola a dritta, poppa che affonda"""
    ponte = [(-55, 5.0), (-50, 6.6), (-35, 8.0), (20, 8.3), (34, 7.8), (44, 6.3), (48.5, 4.6)]
    scafo_ = [(-57.5, 2.2), (-50, 5.4), (-35, 7.4), (25, 7.6), (40, 6.0), (50, 3.6), (55, 1.7), (57.5, .15)]
    dw = lambda y: liv(y, ponte); hb = lambda y: liv(y, scafo_)
    def deforma(x, y):           # ponte gonfiato e piegato verso prua, labbra dei fori sollevate
        z = .08*(1-(x/9)**2)
        g = math.exp(-((y-32.0-.18*x+.8*rn(x, y, 1, .5))/1.9)**2); z += g*(2.3+.7*rn(x, y, 2, .35)) - 1.0*math.exp(-((y-28.4-.18*x)/1.6)**2)
        for bx, by, r in BUCHI:
            d = math.hypot(x-bx, (y-by)*.8)/r
            z += 1.1*math.exp(-((d-1.12)/.22)**2)*(rn(x, y, 5, .8)*1.3+.35) - .5*liscia((1.9-d)/.9)
        return z+.05*rn(x, y, 6, .4)
    def resta(x, y):
        if abs(x) > dw(y): return False
        for bx, by, r in BUCHI:
            if math.hypot(x-bx, (y-by)*.8) < r*(1+.36*rn(x, y, 7, .75)+.22*rn(x, y, 8, 2.1)): return False
        if abs(y-30.0-.18*x-1.1*rn(x, y, 11, .55)) < (x-.5)*.17+.5*rn(x, y, 12, 1.3): return False     # lamiera strappata sulla piega
        cx, cy, hx, hy = ASCENSORE
        if abs(x-cx) < hx and abs(y-cy) < hy: return False
        if y > 45.5 and rn(x, y, 9, .7) > .05+(48.5-y)*.12: return False          # bordo di prua strappato
        if y < -50.0 and rn(x, y, 13, .6) < (-50.0-y)*.22-.45: return False      # poppa sbrecciata
        return True
    k.a(T_(0, 0, 2.0), Rx(.092), Ry(.075)); k.__enter__()
    piastra(k, 'car_ponte', -8.4, 8.4, -55.0, 48.5, .28, deforma, resta, lambda x, y, i, j: (max(-dw(y), min(dw(y), x)), y))
    # aviorimessa: fondo nero, travi e macerie
    piastra(k, 'nave_buio', -7.2, 7.2, -52.0, 46.0, 1.2, lambda x, y: -3.2, lambda x, y: abs(x) < hb(y)-.3)
    for y in np.arange(-48, 45, 2.6): k.trave('car_carbone', (-dw(y)+.6, y, -1.25), (dw(y)-.6, y, -1.25+k.r.uniform(-.25, .1)), .22, .3)
    for x in (-4.6, 0, 4.6): k.trave('car_carbone', (x, -48, -1.5), (x, 44, -1.5), .2, .25)
    for bx, by, r in BUCHI:
        rottame(k, ('car_carbone', 'car_scafo', 'car_grigia'), bx, by, r*.8, r, -1.7, int(9*r), (.5, 3.0), (.08, .8), 1.0)
        for i in range(int(3*r)):
            a = k.r.uniform(0, 6.3); p = V((bx+math.cos(a)*r*1.05, by+math.sin(a)*r*1.25, .1)); q = p+V((-math.cos(a), -math.sin(a), 0))*k.r.uniform(.6, 2.0)+Z*k.r.uniform(-1.0, .9)
            k.trave(k.r.choice(('car_carbone', 'legno_sc', 'car_grigia')), p, q, k.r.uniform(.14, .4), .1)
    # ascensore crollato: piattaforma di traverso dentro il pozzo
    cx, cy, hx, hy = ASCENSORE
    with k.a(T_(cx+.5, cy-.5, -.55), Rz(.11), Ry(.17), Rx(-.12)):
        piastra(k, 'car_ponte', -hx*.9, hx*.9, -hy*.9, hy*.9, .4, lambda x, y: .0, lambda x, y: x-y < 6.0+rn(x, y, 3, 1.0))
    for sx in (-1, 1): k.box('car_grigia', (cx+sx*(hx+.12), cy, -.2), (.3, 2*hy+.5, .5))
    for sy in (-1, 1): k.box('car_grigia', (cx, cy+sy*(hy+.12), -.2), (2*hx+.2, .3, .5))
    rottame(k, ('car_carbone', 'car_scafo'), cx, cy, hx, hy, -1.0, 14)
    # orlo del ponte, passerelle, candelieri
    for sg in (-1, 1):
        for y in np.arange(-54, 46.5, 2.0):
            if k.r.random() < .08: continue
            k.trave('car_grigia', (sg*(dw(y)+.05), y, -.05), (sg*(dw(y+2)+.05), y+2, -.05), .34, .3)
            if k.r.random() < .5: k.trave('car_scafo', (sg*(dw(y)-.3), y, -.3), (sg*(dw(y)+.65), y, -.75), .12)
        fianco(k, 'car_scafo', hb, -57.5, 57.4, -2.3, -8.0, sg)
        fianco(k, [('car_grigia', 2), ('car_scafo', 1)], lambda y: hb(y)*.99, -50, 40, -.5, -2.3, sg, 0.0, 1)
        for y in np.arange(-48, 40, 3.2): k.box('nave_buio', (sg*hb(y), y, -1.4), (.12, 1.7, 1.1))
    # castello di prua sotto il ponte, con catene e argani; puntelli del ponte
    piastra(k, 'car_ponte' if False else 'car_scafo', -7, 7, 41.0, 57.4, .7, lambda x, y: -2.3, lambda x, y: abs(x) < hb(y))
    for sg in (-1, 1):
        k.tubo('car_grigia', [V((sg*hb(y), y, -1.5)) for y in np.linspace(45, 57.3, 12)], .2, 6)
        k.tubo('metallo_sc', [(sg*.5, 49.0, -2.1), (sg*.9, 52.5, -2.1), (sg*1.3, 55.0, -2.1)], .2, 6); verricello(k, sg*1.4, 49.6, -2.3)
        k.cil('car_grigia', (sg*3.4, 46.6, -2.3), (sg*3.9, 47.6, .0), .2, n=8)
    # piattaforme antiaeree a mezzaluna
    for sg, ys in ((-1, (-30, -8, 4, 19, 37)), (1, (-27, -13, 22, 36))):
        for y in ys:
            x = sg*(dw(y)+.1); arco_ = [(x+sg*1.65*math.cos(a), y+2.3*math.sin(a)) for a in np.linspace(-PI/2, PI/2, 10)]
            k.prisma('car_grigia', arco_ if sg > 0 else arco_, -1.35, -1.0)
            k.tubo('car_scafo', [V((px, py, -.6)) for px, py in arco_], .13, 6)
            antiaerea(k, x+sg*.55, y, -1.0, (0 if sg > 0 else PI)+k.r.uniform(-1.1, 1.1))
    # isola a dritta, annerita, con albero a tripode caduto verso il ponte
    with k.a(T_(7.5, 2.5, 0), Rz(.015), Matrix.Diagonal((1.35, 1.15, 1.25, 1.0))):
        k.box('car_grigia', (0, 0, 1.2), (3.2, 10.0, 2.4)); k.box('car_carbone', (0, -.2, 2.42), (2.9, 9.4, .12))
        k.box('car_grigia', (-.05, 1.0, 3.5), (2.7, 6.0, 2.1)); k.box('nave_buio', (-.05, 1.0, 4.05), (2.8, 6.1, .35))
        k.box('car_grigia', (-.1, 2.2, 5.2), (2.3, 3.0, 1.3)); k.box('car_carbone', (-.1, 2.2, 5.9), (2.0, 2.7, .12))
        for y in (-3.6, -2.2): k.cil('car_grigia', (0, y, 2.4), (0, y, 3.3), .6, n=12); k.cil('nave_buio', (0, y, 3.3), (0, y, 3.36), .45, n=12)
        k.cil('car_grigia', (-.1, 2.6, 5.9), (-.1, 2.6, 6.5), .7, n=12); k.box('car_grigia', (-.1, 2.6, 6.7), (2.8, .45, .35), .5)
        k.cil('car_grigia', (0, -.6, 3.5), (-7.6, -7.0, .7), .24, .12, n=8); k.trave('car_grigia', (-5.8, -3.7, 1.0), (-3.6, -6.5, 1.3), .2)
        k.corda('cavo', (0, 3, 5.5), (-6.5, 8.5, .3), .06, .3)
    # fumaiolo ripiegato verso il mare
    k.tubo('car_scafo', [(7.6, -7.0, -.6), (9.0, -7.4, -.5), (9.8, -8.2, -1.6)], 1.15, 12); k.cil('nave_buio', (9.8, -8.2, -1.6), (10.0, -8.45, -1.95), 1.0, n=12)
    # cavi d'arresto, barriera e rottami sul ponte
    for y in (-40, -35, -30, -24): k.tubo('metallo_sc', [V((x, y+k.r.uniform(-.2, .2), .2+deforma(x, y))) for x in np.linspace(-dw(y)+.4, dw(y)-.4, 9)], .07, 5)
    for x, y, n in ((-3, 17, 10), (3.5, 3, 12), (-4, -6, 14), (1, 22, 8), (-2, 33, 7), (4, -20, 8)): rottame(k, ('car_carbone', 'car_carbone', 'car_grigia', 'legno_sc'), x, y, 2.4, 2.4, .45, n, (.3, 1.8), (.06, .45), .25)
    for x, y, n in ((1.5, -28, 12), (-3.5, -40, 10)): rottame(k, ('car_carbone', 'car_grigia', 'legno_sc'), x, y, 2.6, 3.0, .5, n, (.5, 2.6), (.1, .5), .25)
    # carcassa di un velivolo bruciato
    with k.a(T_(-3.7, 3.8, .55), Rz(-.75)):
        k.cil('car_carbone', (0, -3.6, 0), (0, 1.6, .15), .2, .55, n=10); k.cil('metallo_sc', (0, 1.6, .15), (0, 2.3, .15), .6, n=10)
        k.prisma('car_carbone', [(.3, -.4), (4.6, -.2), (4.4, .6), (.3, 1.1)], -.1, .02); k.prisma('car_carbone', [(-2.3, -.1), (-.3, -.4), (-.3, 1.1), (-2.0, .9)], -.1, .02)
        k.prisma('car_carbone', [(-1.6, -3.6), (1.6, -3.6), (.2, -2.6), (-.2, -2.6)], 0, .1)
    k.__exit__()
    # tavole e rottami a galla attorno alla poppa
    for sg, y in ((-1, -26), (-1, -44), (1, -37), (1, -50)): rottame(k, ('legno_sc', 'palo', 'car_grigia'), sg*10.2, y, 1.0, 4.0, .1, 7, (.6, 2.4), (.18, .4), .1)

# ================================================================== mercantile arenato
@oggetto('relitto_trasporto_01', (30, 100), 3, immersione=dict(attiva=True, fondo=4.2, acqua=tinta('#3a6a73')), altezza=8.0)
def relitto_trasporto_01(k):
    """Mercantile da 75 m arenato di prua e spezzato: la prua e' in secco, la poppa e' sotto"""
    k.mappa = {'nave_scafo': 'tr_scafo', 'nave_ponte': 'tr_ponte', 'nave_grigia': 'tr_grigia', 'nave_bianca': 'tr_bianca'}
    S = Matrix.Diagonal((.85, .775, .85, 1.0))
    # troncone di prua, in secco sulla spiaggia
    with k.a(S, T_(1.1, 2.8, 1.1), Rz(-.085), Rx(.04), Ry(.13), T_(0, -2)):
        b, sh = nave_tronco(k, 1.0, 50.0, 'giu', B=13.6)
        for y0, y1, assi in ((9.0, 18.5, .28), (25.5, 35.5, .14)):
            stiva(k, -3.5, 3.5, y0, y1, sh((y0+y1)/2), assi)
            rottame(k, ('tr_scafo', 'car_carbone', 'legno_sc'), 0, (y0+y1)/2, 3.0, (y1-y0)/2-1, sh(y0)+.75, 16, (.7, 3.2), (.15, .9), .3)
            for i in range(5):
                x, y = k.r.uniform(-2.3, 2.3), k.r.uniform(y0+1, y1-1); cassa(k, x, y, sh(y)+.2, (1.3, 1.6, .9), k.r.uniform(0, 3), 'legno_sc', 'legno_sc')
        for x, y in ((-2.0, 29.0), (1.7, 32.0), (2.1, 14.0)): fusto(k, x, y, sh(y)+.4, 'metallo_sc', .55, 1.4, coricato=k.r.uniform(0, 3))
        # albero abbattuto di traverso e bighi
        k.box('nave_grigia', (0, 22.0, sh(22)+.9), (3.8, 2.0, 1.8))
        k.cil('nave_grigia', (.2, 22.0, sh(22)+1.7), (-7.6, 33.5, sh(33)+1.2), .42, .25, n=10); k.trave('nave_grigia', (-6.3, 29.3, sh(30)+1.3), (-3.9, 31.0, sh(30)+1.5), .26)
        k.cil('nave_grigia', (1.2, 23.0, sh(23)+2.0), (3.0, 36.0, sh(36)+1.6), .24, .17, n=8); k.cil('nave_grigia', (-1.0, 21.0, sh(21)+2.0), (5.4, 9.5, sh(10)+1.4), .24, .17, n=8)
        k.corda('cavo', (-7, 32.5, sh(32)+1.3), (0, 47, sh(47)+1.5), .07, .4); k.corda('cavo', (5.4, 9.5, sh(10)+1.4), (0, 2, sh(2)+1), .07, .4)
        verricello(k, -2.2, 23.8, sh(24)+.1); verricello(k, 2.2, 20.0, sh(20)+.1)
        def ca(u, v): y = 39.0+u; w = b(min(y, 49.8))*.99; q = -1+2*v; return V((w*q, y, sh(y)+2.0)), Z
        k.fogli('nave_ponte', ca, 10.7, 1.0, .8, 3, 6, .0, 2, .4, .03); k.box('nave_grigia', (0, 39.0, sh(39)+1.0), (2*b(39), .3, 2.0))
        for sg in (-1, 1):
            k.tubo('nave_grigia', [V((sg*b(y), y, sh(y)+2.3)) for y in np.linspace(39, 49.9, 9)], .2, 6); bitta(k, sg*2.4, 43.5, sh(43)+2.1)
        verricello(k, 0, 42.0, sh(42)+2.05); tromba(k, -2.0, 40.3, sh(40)+2.0, 1.2); tromba(k, 3.9, 6.0, sh(6), .4)
    # troncone di poppa con la plancia bruciata, di sbieco e sommerso all'indietro
    with k.a(S, T_(-3.3, -5.6, -.5), Rz(.17), Rx(.085), Ry(-.17), T_(0, 2)):
        b, sh = nave_tronco(k, -47.0, -2.0, 'su', B=13.6)
        for h, w, y0, y1 in ((2.4, 9.8, -16.5, -5.0), (4.6, 7.4, -13.0, -5.6)):
            k.box('nave_bianca', (0, (y0+y1)/2, h/2), (w, y1-y0, h))
            piastra(k, 'car_carbone', -w/2-.3, w/2+.3, y0-.3, y1+.3, .45, lambda x, y: h+.08+.12*rn(x, y, 4, .7), lambda x, y: rn(x, y, int(h*3), .42) > -.22)
            for sg in (-1, 1): k.trave('nave_bianca', (sg*(w/2+.3), y0, h+.2), (sg*(w/2+.3), y1, h+.2), .24)
            k.trave('nave_bianca', (-w/2-.3, y1+.3, h+.2), (w/2+.3, y1+.3, h+.2), .24)
        rottame(k, ('nave_buio', 'car_carbone', 'tr_grigia'), 0, -9.5, 3.2, 3.5, 4.9, 22, (.5, 2.2), (.1, .7), .5)
        for x in (-2.0, 0, 2.0): k.box('nave_buio', (x, -5.55, 3.5), (1.1, .12, .7))
        for sg in (-1, 1): k.box('nave_ponte', (sg*5.2, -7.5, 4.55), (3.2, 2.0, .16)); k.box('nave_bianca', (sg*6.8, -7.5, 5.0), (.16, 2.0, .9))
        with k.a(T_(.4, -19.5, .2), Ry(-.6), Rx(.15)):
            k.cil('tr_grigia', (0, 0, 0), (0, 0, 4.4), 1.45, 1.35, n=18, mat_tappo='nave_buio'); k.cil('car_carbone', (0, 0, 3.3), (0, 0, 4.35), 1.52, n=18, tappi=False); k.cil('nave_buio', (0, 0, 4.4), (0, 0, 4.45), 1.15, n=18)
        stiva(k, -3.3, 3.3, -33.0, -24.0, sh(-29), .3); rottame(k, ('tr_scafo', 'legno_sc'), 0, -28.5, 2.6, 3.2, sh(-28)+.8, 10)
        k.cil('nave_grigia', (0, -22.0, sh(-22)+1.0), (6.8, -36.0, sh(-36)+.9), .36, .2, n=8); k.trave('nave_grigia', (3.7, -31.5, sh(-31)+1.1), (6.3, -30.2, sh(-30)+1.2), .24)
        k.box('nave_grigia', (0, -40.5, 1.1), (6.6, 6.0, 2.0)); tromba(k, -2.4, -37.0, 2.1, 1.0); tromba(k, 2.4, -20.5, sh(-20), 2.3)
    # macerie fra i due tronconi
    rottame(k, ('tr_scafo', 'car_carbone', 'legno_sc'), -.8, -1.4, 4.0, 2.6, -.4, 18, (.6, 2.6), (.12, .8), .5)

# ================================================================== detriti
def scialuppa_rovescia(k, x, y, a, L=7.6, B=2.7):
    with k.a(T_(x, y, -.15), Rz(a), Ry(.16), Rx(.04)):
        mezza = lambda s: B/2*max(.02, 1-abs(s)**2.3)**.8
        def f(u, v):
            s = 2*u-1; t = 2*v-1; return (mezza(s)*t, s*L/2, .95*max(0, 1-t*t)**.55*(1-.4*abs(s)**3))
        k.sup('det_chiglia', f, 28, 16, L, B*1.3)
        k.tubo('legno_sc', [V(f(i/20, .5))+Z*.06 for i in range(1, 20)], .13, 6)
        for v in (.0, 1.0): k.tubo('legno_sc', [V(f(i/20, v))+Z*.08 for i in range(21)], .11, 6)
        for v in (.2, .34, .66, .8): k.tubo('legno_sc', [V(f(i/20, v)) for i in range(1, 20)], .04, 5)

def zattera(k, x, y, a, w=2.6, l=3.6):
    with k.a(T_(x, y, .0), Rz(a), Rx(.05)):
        P = []
        for i in range(41):
            t = 2*PI*i/40; c, s = math.cos(t), math.sin(t)
            P.append(V((w/2*math.copysign(abs(c)**.55, c), l/2*math.copysign(abs(s)**.55, s), .2)))
        k.tubo('det_grigio', P, .36, 10)
        for i in (4, 14, 24, 34): k.tubo('corda', P[i:i+3], .39, 8)
        for i in range(7): k.box('legno_sc', (0, -l*.36+l*.12*i, .06), (w*.82, .3, .08), k.r.uniform(-.04, .04))
        k.trave('legno_ch', (-.3, -l*.55, .55), (.9, l*.35, .5), .12); k.box('legno_ch', (.95, l*.42, .5), (.35, .8, .07), -.14)

def assi(k, x, y, sx, sy, n, l=(1.4, 4.2)):
    for _ in range(n):
        p = V((x+k.r.gauss(0, sx), y+k.r.gauss(0, sy), k.r.uniform(-.06, .2))); a = k.r.gauss(.35, .8)
        L = k.r.uniform(*l); w = k.r.uniform(.2, .42); m = k.r.choice(('legno', 'legno_sc', 'legno_sc', 'palo'))
        d = V((math.cos(a), math.sin(a), 0)); k.trave(m, p-d*L/2, p+d*L/2+Z*k.r.uniform(-.1, .1), w, .12)
        if k.r.random() < .3:        # capo scheggiato
            q = p+d*L/2; k.trave(m, q, q+d*k.r.uniform(.2, .6)+V((-d.y, d.x, 0))*.12, w*.35, .08)

def tavolato(k, x, y, a, w=2.4, l=3.0):
    with k.a(T_(x, y, .04), Rz(a), Ry(.06)):
        n = round(w/.36)
        for i in range(n): k.box(k.r.choice(('legno', 'legno_sc')), (-w/2+w*(i+.5)/n, k.r.uniform(-.25, .25), 0), (w/n-.06, l*k.r.uniform(.7, 1.05), .1))
        for s in (-.3, .28): k.box('legno_sc', (0, s*l, .1), (w, .22, .1))

def schiuma(k, x, y, rx, ry, a=0.0):
    """Disco di schiuma: v va da 0 al centro a 1 sul bordo (dissolvenza)."""
    n = 28; P = [(x, y, -.04)]; U = [(x, 0)]
    for i in range(n):
        t = 2*PI*i/n; c, s = math.cos(t)*rx, math.sin(t)*ry
        P.append((x+c*math.cos(a)-s*math.sin(a), y+c*math.sin(a)+s*math.cos(a), -.04)); U.append((x+i, 1))
    k.senza_ombra.add('mare_schiuma')
    k.metti('mare_schiuma', P, [(0, 1+i, 1+(i+1) % n) for i in range(n)], [[U[0], U[1+i], U[1+(i+1) % n]] for i in range(n)])

def bidoni(k, posti):
    for x, y, a, m in posti: fusto(k, x, y, -.3, m, .52, 1.35, coricato=a)

def casse(k, posti):
    for x, y, a, d in posti:
        with k.a(T_(x, y, -d*.3), Rz(a), Ry(k.r.uniform(-.2, .2)), Rx(k.r.uniform(-.2, .2))): cassa(k, 0, 0, 0, (d, d*1.15, d*.7), 0, 'legno', 'legno_sc')

DET = dict(immersione=dict(attiva=True, fondo=.7, acqua=tinta('#3a6a73')), altezza=.6)
@oggetto('detriti_mare_01', (None,), 3, **DET)
def detriti_mare_01(k):
    """Scialuppa rovesciata fra assi e fusti"""
    schiuma(k, -.5, 0, 9.0, 6.5, .4)
    scialuppa_rovescia(k, -1.8, .5, -.85)
    assi(k, 1.0, -.8, 4.0, 2.8, 24); assi(k, 5.0, 2.0, 1.4, 1.4, 6, (.8, 2.0))
    bidoni(k, ((3.2, 1.2, .5, 'metallo_sc'), (4.4, -.7, 2.0, 'ver_oliva'), (-5.3, -3.1, 1.2, 'metallo')))
    casse(k, ((1.6, -3.2, .5, 1.3), (-4.7, 3.4, -.3, 1.1)))
    tavolato(k, 4.6, -3.0, -.5, 2.0, 2.6)

@oggetto('detriti_mare_02', (None,), 3, **DET)
def detriti_mare_02(k):
    """Zattera grigia, casse e legname"""
    schiuma(k, 0, 0, 8.0, 6.0, -.3)
    zattera(k, -2.6, 1.2, .55)
    tavolato(k, 2.8, -1.4, .9, 2.6, 3.6)
    assi(k, .5, -.4, 3.2, 2.4, 20)
    casse(k, ((1.8, 2.4, .3, 1.5), (3.7, 1.4, 1.0, 1.1), (-.8, -3.0, -.4, 1.25), (-4.8, -2.0, .8, .9)))
    bidoni(k, ((4.9, -3.0, -.4, 'metallo_sc'), (.4, 3.9, 2.4, 'ver_oliva')))

@oggetto('detriti_mare_03', (None,), 3, **DET)
def detriti_mare_03(k):
    """Macchia di fusti e rottami, la piu' piccola"""
    schiuma(k, 0, 0, 6.6, 5.0, .7)
    bidoni(k, ((-2.6, 1.0, .4, 'metallo_sc'), (-1.4, -.1, .6, 'ver_oliva'), (-2.9, -1.3, 2.3, 'metallo'), (2.9, -1.9, 1.5, 'metallo_sc')))
    tavolato(k, 1.5, 1.5, -.7, 2.4, 3.2)
    assi(k, 0, -.3, 2.6, 2.0, 17, (1.2, 3.6))
    casse(k, ((3.3, 1.0, .9, 1.2), (.2, -2.6, .2, 1.0)))
    with k.a(T_(-.2, 2.9, -.05), Rz(.3)): k.box('det_telo', (0, 0, 0), (2.4, 1.3, .12), rast=.2); k.box('det_telo', (.5, .2, .1), (1.2, .7, .1), .5)

# ================================================================== chiazze d'olio (numpy)
def rumore2(x, y, seme):
    """Rumore di valore morbido su coordinate qualsiasi."""
    t = np.random.default_rng(seme).random((256, 256))
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-xi, y-yi
    fx, fy = fx*fx*(3-2*fx), fy*fy*(3-2*fy)
    g = lambda i, j: t[(yi+j) % 256, (xi+i) % 256]
    return (g(0, 0)*(1-fx)+g(1, 0)*fx)*(1-fy) + (g(0, 1)*(1-fx)+g(1, 1)*fx)*fy
def fbm(x, y, seme, ott=5):
    s = 0; a = .5
    for o in range(ott): s = s + a*rumore2(x*2**o, y*2**o, seme+o); a *= .52
    return s/(1-.52**ott)/.5*.48
def morbido(v, a, b):
    t = np.clip((v-a)/(b-a), 0, 1); return t*t*(3-2*t)

CHIAZZE = {'chiazza_olio_01': (288, 200, 11, -.30), 'chiazza_olio_02': (256, 256, 29, -.72)}
def chiazza(nome, cart):
    W, H, seme, vento = CHIAZZE[nome]
    X, Y = np.meshgrid(np.arange(W)-W/2+.5, H/2-.5-np.arange(H))
    c, s = math.cos(vento), math.sin(vento); u, v = X*c+Y*s, -X*s+Y*c         # u lungo il vento
    wu = fbm(u/70, v/45, seme+10)-.5; wv = fbm(u/60, v/40, seme+20)-.5
    u2, v2 = u+wu*75, v+wv*55
    a_, b_ = (W*.40, H*.25) if W > H else (W*.43, H*.23)
    d = np.sqrt((u2/a_)**2+(v2/b_)**2) + (fbm(u2/55, v2/17, seme+30)-.5)*1.15
    corpo = morbido(d, 1.18, .42)
    strie = fbm(u2/85, v2/9, seme+40)
    alfa = corpo*(.43+.12*morbido(strie, .34, .66))
    # lingue sottili sottovento
    code = morbido(fbm(u2/75, v2/8, seme+50), .54, .72)*morbido(np.sqrt((u2/(a_*1.35))**2+(v2/(b_*1.25))**2), 1.0, .5)
    alfa = np.maximum(alfa, code*.34)
    bordo_f = morbido(X/(W/2), .98, .72)*morbido(-X/(W/2), .98, .72)*morbido(Y/(H/2), .98, .72)*morbido(-Y/(H/2), .98, .72)
    alfa = np.clip(alfa*bordo_f, 0, .55)
    col = np.empty((H, W, 3)); col[:] = (9, 16, 27)
    col += (fbm(u2/40, v2/14, seme+60)-.5)[..., None]*np.array((16, 22, 30))
    # iridescenza tenuissima sull'orlo
    orlo = np.exp(-((alfa-.14)/.075)**2)*morbido(fbm(u/45, v/30, seme+70), .38, .62)
    fase = d*9+fbm(u2/30, v2/22, seme+80)*9
    iride = np.stack([np.sin(fase), np.sin(fase+2.1), np.sin(fase+4.2)], -1)*.5+.5
    col = col*(1-.7*orlo[..., None]) + (np.array((58, 70, 84))+iride*np.array((48, 40, 52)))*.7*orlo[..., None]
    rgba = np.dstack([np.clip(col, 0, 255), alfa*255]).round().astype(np.uint8)
    Image.fromarray(rgba, 'RGBA').save(f'{cart}/{nome}.png')
    # stesse misure che darebbe comune.rendi
    wm, hm, alt = W/8, H/8, .5
    sh = alt/2/comune.SOLE.z; we, he = wm/2+abs(comune.SOLE.x*sh)+.5, hm/2+abs(comune.SOLE.y*sh)+.5
    Image.new('L', (round(2*we*4), round(2*he*4)), 0).save(f'{cart}/{nome}_ombra.png')
    dati = dict(nome=nome, w=round(wm*2, 2), h=round(hm*2, 2), ow=round(4*we, 2), oh=round(4*he, 2), alt=alt)
    json.dump(dati, open(f'{cart}/{nome}.json', 'w')); print('FATTO', json.dumps(dati))

# ================================================================== foglio e comando
MIEI = ['relitto_portaerei_01', 'relitto_trasporto_01', 'detriti_mare_01', 'detriti_mare_02', 'detriti_mare_03']
def componi(nomi, percorso, scala=1.0, cart=USCITA, larg=2300):
    """Foglio su mare blu scuro, con le ombre, allineato a file."""
    celle = []
    for n, c in nomi:
        im = Image.open(f'{c}/{n}.png').convert('RGBA'); om = Image.open(f'{c}/{n}_ombra.png'); om = om.resize((om.width*2, om.height*2))
        W, H = max(im.width, om.width), max(im.height, om.height)
        P = Image.new('RGB', (W, H), '#123a56'); P.paste((5, 12, 24), ((W-om.width)//2, (H-om.height)//2), om.point(lambda a: int(a*.55)))
        P.paste(im, ((W-im.width)//2, (H-im.height)//2), im)
        celle.append(P.resize((max(1, round(W*scala)), max(1, round(H*scala))), Image.LANCZOS))
    x = y = riga = 0; pos = []; lp = max(larg, max(c.width for c in celle))
    for c in celle:
        if x and x+c.width > lp: x = 0; y += riga+10; riga = 0
        pos.append((x, y)); x += c.width+10; riga = max(riga, c.height)
    F = Image.new('RGB', (lp, y+riga), '#123a56')
    for c, p in zip(celle, pos): F.paste(c, p)
    F.save(percorso, quality=92)

def foglio():
    nomi = [('relitto_nave_01_r045', USCITA)] + [(n, USCITA) for m in MIEI for n in uomo.tutti_i_nomi(m)] + [(n, USCITA) for n in CHIAZZE]
    componi(nomi, f'{BASE}/out/mare_foglio.jpg')

if __name__ == '__main__':
    arg = sys.argv[1:]; prova = '--prova' in arg; solo = [a for a in arg if not a.startswith('--')]
    ignoti = [a for a in solo if a not in MIEI and a not in CHIAZZE]
    if ignoti: sys.exit(f'Nomi sconosciuti: {ignoti}')
    if '--foglio' not in arg:
        cart = f'{USCITA}/_prove' if prova else USCITA; fatti = []
        for n in solo or MIEI + list(CHIAZZE):
            if n in CHIAZZE: chiazza(n, cart); fatti.append(n)
            else: fatti += uomo.produci(n, prova, campioni=12 if prova else 48)
        if prova: componi([(f, cart) for f in fatti], f'{cart}/mare_prova.jpg')
    if not prova: foglio()
