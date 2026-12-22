"""Costruisce le mappe degli undici teatri: rilievo, coste, materiali, basi, villaggi, vegetazione.

Uso: python3 build_levels.py [id ...]      senza argomenti: tutti
Per ogni livello scrive in assets/environments/levels/<id>/ :
  map_a.webp  R distanza dalla costa (0.5 = riva, +-64 unita')  G profondita' (mare, /60) o quota (terra, /160)  B foresta  A roccia (terra) o corallo (mare)
  map_b.webp  RG normale del rilievo  B luce diretta x occlusione  A terra battuta (terra) o frangente (mare)
  kind.png   tipo di suolo per il gioco, una cella ogni 4 unita' (vedi SUOLO)
  layout.json  oggetti, strade, piste, ferrovie, punti luce e punti fumo
Coordinate: x = 0 al centro del campo, y = distanza percorsa (cresce in avanti). La mappa e' lunga 8192 e si ripete.
"""
import sys, os, json, math, time, numpy as np
from PIL import Image
from scipy import ndimage as nd
from terrain import *
QUI = os.path.dirname(os.path.abspath(__file__)); RADICE = os.path.join(QUI, '..', '..', 'assets', 'environments')
from levels import LIVELLI, ATLANTI, CORTI
SPR = {}; SPR_ALT = {}; L = LY * CELLA
def usa_atlante(nome):
    """gli oggetti disponibili dipendono dal mondo: ogni capitolo ha il suo atlante (ATLANTI in levels.py)"""
    SPR.clear(); SPR.update(json.load(open(f"{RADICE}/props/{nome + '/' if nome else ''}props.json"))); SPR_ALT.clear(); SPR_ALT.update({v[0]: v[13] for v in SPR.values()})
SUOLO = dict(abisso=0, basso=1, spiaggia=2, aperto=3, foresta=4, roccia=5, base=6, strada=7, ferrovia=8)
ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
def smax(a, b, k=18.): h = np.clip(.5 + .5 * (a - b) / k, 0, 1); return b * (1 - h) + a * h + k * h * (1 - h)

def cuci(a, verso=1, raggio=190.):
    """rende il campo speculare (verso -1: antispeculare) attorno alla giunzione y=0: il giro dopo della mappa, girato, combacia"""
    k = ss(raggio, 0, np.abs(dy(griglia()[1], 0))); return (a * (1 - k * .5) + verso * a[:, ::-1] * k * .5).astype(np.float32)

class Mappa:
    def __init__(s, seme, spiaggia=11., barriera=46., freddo=False, frastaglio=1.0, foresta=.5, fondale=52., erba_alta=0., grana_foresta=256., cucita=False):
        s.cucita = cucita
        s.seme = seme; s.r = np.random.default_rng(seme); s.X, s.Y = griglia(); s.bw = spiaggia; s.dr = barriera; s.freddo = freddo; s.soglia = foresta; s.fondale = fondale; s.kunai = erba_alta; s.gf = grana_foresta
        s.w1 = s.nebbia(512., 5, seme, verso=-1); s.w2 = s.nebbia(512., 5, seme + 7); s.n1 = s.nebbia(128., 5, seme + 13); s.n2 = s.nebbia(256., 4, seme + 29)
        a = 88 * frastaglio; s.x = s.X + s.w1 * a; s.y = s.Y + s.w2 * a; s.fr = frastaglio
        s.F = np.full((LY, LX), -500., np.float32); s.P = s.F.copy(); s.K = np.zeros((LY, LX), np.float32); s.D = s.K.copy(); s.V = np.ones((LY, LX), np.float32); s.B = s.K.copy()
        s.acqua = []; s.oggetti = []; s.strisce = []; s.luci = []; s.fumi = []; s.occ = np.zeros((LY, LX), bool); s.piane = []; s.dopo = []; s.scafi = []; s.pozze = []; s.conche = []; s.coni = []; s.piastre = []; s.piano = 0.; s.rocce_ovunque = 0.
    def nebbia(s, lung, ottave, seme, modo=0, verso=1):
        a = fbm(LX, LY, CELLA, lung, ottave, seme, modo); return cuci(a, verso) if s.cucita else a
    # --- forme ---
    def isola(s, x, y, rx, ry, rot=0, monti=0., verde=1., piattaforma=None):
        c, k = math.cos(math.radians(rot)), math.sin(math.radians(rot)); u, v = s.x - x, dy(s.y, y); a, b = u * c + v * k, -u * k + v * c
        q = np.sqrt((a / rx) ** 2 + (b / ry) ** 2); f = min(rx, ry) * (1 - q) + s.n1 * min(34, min(rx, ry) * .34) * s.fr
        s.F = smax(s.F, f.astype(np.float32)); s.P = np.maximum(s.P, f + (s.dr if piattaforma is None else piattaforma) * (1 + .7 * s.n2))
        m = ss(0, .55, 1 - q); s.K = np.maximum(s.K, m * monti); s.V = np.where(f > 0, verde, s.V); return s
    def atollo(s, x, y, rx, ry, rot=0, isolotti=7, larg=30, verde=1.):
        c, k = math.cos(math.radians(rot)), math.sin(math.radians(rot)); u, v = s.x - x, dy(s.y, y); a, b = u * c + v * k, -u * k + v * c
        q = np.sqrt((a / rx) ** 2 + (b / ry) ** 2); s.P = np.maximum(s.P, min(rx, ry) * (1 - q) + 26 * s.n2)
        s0 = s.r.uniform(0, 6.28)
        for i in range(isolotti):
            t = s0 + (i + s.r.uniform(-.3, .3)) / isolotti * 6.283; g = 1 - (larg * .9 + 8) / min(rx, ry); px, py = math.cos(t) * rx * g, math.sin(t) * ry * g
            X0, Y0 = x + px * c - py * k, y + px * k + py * c; tang = math.degrees(math.atan2(math.cos(t) * ry, -math.sin(t) * rx)) + rot; lun = s.r.uniform(1.2, 3.2) * larg
            s.isola(X0, Y0, lun, larg * s.r.uniform(.55, .95), tang, 0, verde, 0)
        return s
    def costa(s, lato, f, y0, y1, monti=0., verde=1.):
        """terra dal lato indicato (+1 destra, -1 sinistra) oltre la linea x=f(y)"""
        m = (y1 - y0) / 2; g = -smax(-lato * (s.x - f(s.Y)), -(m - np.abs(dy(s.y, (y0 + y1) / 2))) * .8, 260.) + s.n1 * 34 * s.fr + s.n2 * 26 * s.fr
        s.F = smax(s.F, g.astype(np.float32), 40.); s.P = np.maximum(s.P, g + s.dr * (1 + .7 * s.n2)); s.K = np.maximum(s.K, ss(60, 330, g) * monti); s.V = np.where(g > 0, verde, s.V); return s
    def terra(s, y0, y1, monti=0., verde=1., valle=None):
        """terra su tutta la larghezza; valle=(x(y), semilarghezza) lascia piana una striscia"""
        m = (y1 - y0) / 2; g = (m - np.abs(dy(s.y, (y0 + y1) / 2))) + s.n1 * 34 * s.fr + s.n2 * 40 * s.fr; s.F = smax(s.F, g.astype(np.float32), 40.); s.P = np.maximum(s.P, g + s.dr * (1 + .7 * s.n2))
        k = ss(60, 500, g) * monti
        if valle: k = k * ss(valle[1] * .5, valle[1] * 1.9, np.abs(s.X - valle[0](s.Y) + s.w1 * 60))
        s.K = np.maximum(s.K, k); s.V = np.where(g > 0, verde, s.V); return s
    def fiume(s, xf, y0, y1, larg):
        ys = np.arange(y0, y1 + 1, 24.); xs = np.array([xf(v) for v in ys]); s.acqua.append((xs.astype(np.float64), ys.astype(np.float64), larg)); return s
    def lago(s, x, y, r, ry=None):
        """liquido dentro la terra: laghi di lava, pozze di acido"""
        s.pozze.append((x, y, r, ry or r)); return s
    def cratere(s, x, y, r, prof=.5, orlo=.35, piatto=.0):
        """conca con l'orlo rialzato; prof e orlo in frazioni del raggio, piatto = fondo in piano (0..1)"""
        s.conche.append((x, y, r, prof, orlo, piatto)); return s
    def cono(s, x, y, r, alto, bocca=.42):
        """vulcano: pendici larghe, orlo a quota `alto`, dentro un lago di raggio r*bocca"""
        s.coni.append((x, y, r, alto, bocca)); return s.lago(x, y, r * bocca)
    def altopiano(s, q): s.piano = q; return s
    def lastre(s, grana=150., canale=9., pieno=.8):
        """banchisa: lastre di ghiaccio separate da canali d'acqua; pieno = quante lastre restano"""
        from scipy.spatial import cKDTree
        nx, ny = int(1500 / grana), int(L / grana); r = s.r; g = np.stack(np.meshgrid(np.arange(nx), np.arange(ny)), -1).reshape(-1, 2) + r.uniform(.08, .92, (nx * ny, 2)); p = g * [1500 / nx, L / ny] - [750, 0]; k = np.arange(len(p))
        P = np.concatenate([p + [0, d] for d in (-L, 0, L)]); K = np.concatenate([k] * 3); d, i = cKDTree(P).query(np.stack([(s.X + s.w1 * 26 + s.n1 * 9).ravel(), (s.Y + s.w2 * 26).ravel()], 1), k=2); via = r.uniform(size=len(p)) > pieno
        f = ((d[:, 1] - d[:, 0]) * .5 - canale * (.35 + 1.3 * r.uniform(size=len(p))[K[i[:, 0]]])).reshape(s.F.shape); f = np.where(via[K[i[:, 0]]].reshape(f.shape), -np.abs(f) - 6, f); s.F = np.maximum(s.F, f.astype(np.float32)); return s
    def piastra(s, x, y, w, h, taglio=14):
        """piattaforma d'acciaio: rettangolo con gli angoli tagliati"""
        a, b = np.abs(s.X - x) - w / 2, np.abs(dy(s.Y, y)) - h / 2; s.F = np.maximum(s.F, -np.maximum(np.maximum(a, b), (a + b + taglio) * .7071).astype(np.float32)); return s
    def indici(s, nomi): return {SPR[n][0] for n in nomi if n in SPR}
    def spiana(s, x, y, w, h, terra=0.): s.piane.append((x, y, w / 2, h / 2, terra)); return s
    # --- rilievo ---
    def componi(s):
        for x, y, w, h, t in s.piane:                                        # una base sta sempre all'asciutto
            e = (np.abs(s.X - x + s.w1 * 40 + s.n1 * 16) / w) ** 3.2 + (np.abs(dy(s.Y, y) + s.w2 * 40 + s.n1 * 16) / h) ** 3.2; q = min(w, h) * (1 - e ** (1 / 3.2)); s.F = np.maximum(s.F, np.minimum(q + 30, 60).astype(np.float32)); s.K *= 1 - ss(-70, 5, q); s.P = np.maximum(s.P, q + 70)
            if t: s.D = np.maximum(s.D, ss(-10, 26, q + s.n1 * 40 - 12) * t * np.clip(.62 + s.n2 * .9 + s.n1 * .5, .05, 1))
            s.B = np.maximum(s.B, ss(-14, 6, q))
        asciutto = np.zeros_like(s.F); s.riva = np.full_like(s.F, 999.)
        for x, y, w, h, t in s.piane: asciutto = np.maximum(asciutto, ss(30, 70, np.minimum(w - np.abs(s.X - x), h - np.abs(dy(s.Y, y)))))
        terra0 = s.F.copy()                                                  # com'era la terra prima dei fiumi: dice dove l'acqua e' dolce
        for xs, ys, w in s.acqua:
            d, _ = polilinea(s.X + s.w1 * 60 + s.n2 * 22, s.Y + s.w2 * 60 + s.n1 * 10, xs, ys, L); d = d + s.n1 * 6 + asciutto * 300; lw = w * (1 + .35 * s.n2); s.riva = np.minimum(s.riva, d - lw / 2)
            s.F = np.where(s.F > 0, -smax(-s.F, (lw / 2 - d) * 1.0, 6.), s.F).astype(np.float32); s.P = np.where(d < lw / 2 + 8, np.maximum(s.P, 60), s.P)
        for x, y, a, b in s.pozze:
            q = np.sqrt(((s.X - x + s.w1 * 30) / a) ** 2 + ((dy(s.Y, y) + s.w2 * 30) / b) ** 2); f = min(a, b) * (1 - q) + s.n1 * min(20, min(a, b) * .3); s.F = np.minimum(s.F, -f).astype(np.float32); s.K *= ss(.9, 1.7, q)
        s.limo = ss(-90, 0, terra0) * ss(26, 0, s.riva); argine = ss(-20, 20, terra0) * ss(15, 5, s.riva + s.n1 * 6)
        if s.cucita: s.F, s.P, s.limo = cuci(s.F, 1, 60.), cuci(s.P, 1, 60.), cuci(s.limo, 1, 60.)
        s.d = distanza(s.F); s.pd = distanza(s.P); g = np.clip(s.d, 0, None)
        cresta = s.nebbia(512., 6, s.seme + 41, 1); colli = s.nebbia(256., 5, s.seme + 43) * .5 + .5; m = ss(6, 150, g)
        alto = s.K * .62 * m * (.25 + 1.25 * cresta) * (.6 + .8 * colli); h = 1.2 + np.minimum(g, 40) * .06 + colli * 5 * ss(16, 90, g) * (1 - s.B) + alto
        if s.K.max() > 5:
            e = erodi(h, (g > 14) * 1., 40); k = ss(3, 22, alto); h = h * (1 - k) + (e * 1.05) * k
        if s.piano: h = h + s.piano * ss(0, 60, g)
        for x, y, r, prof, orlo, piatto in s.conche:
            q = np.hypot(s.X - x + s.w1 * r * .10, dy(s.Y, y) + s.w2 * r * .10) / r * (1 + .05 * s.n1); fondo = np.maximum(q, piatto); conca = np.where(q < 1, (fondo ** 2 - 1) * prof * r + orlo * r * .5, orlo * r * .5 * np.exp(-(q - 1) * 3.4)); h = np.where(q < 1, np.minimum(h, h * q ** 2 + s.piano * (1 - q ** 2)), h) + conca * ss(3.2, 1.6, q)
        for x, y, r, alto, bocca in s.coni:
            q = np.hypot(s.X - x + s.w1 * 26, dy(s.Y, y) + s.w2 * 26) / r * (1 + .06 * s.n1); solchi = .72 + .5 * cresta
            fuori = alto * np.exp(-np.maximum(q - 1, 0) * 1.35) * (1 - (1 - solchi) * ss(1., 1.5, q)); h = np.where(q < 1, alto * ss(bocca, 1.02, q) ** .8 + 1, np.maximum(h, fuori * ss(3.6, 2.2, q) + h * ss(1., 2.6, q)))
        h = np.clip(h, .5, 159)
        if s.cucita: h = cuci(h, 1, 40.)
        s.H = np.where(s.d > 0, h, 0).astype(np.float32)
        # --- mare: laguna, cresta della barriera, scarpata ---
        o = np.clip(-s.d, 0, None); pd = s.pd; pezze = ss(.52, .66, s.nebbia(64., 4, s.seme + 53) * .5 + .5 + .12 * s.n2)
        if s.freddo: prof = np.minimum(o * .30, 14) + np.clip(o - 40, 0, None) * .35; cor = np.zeros_like(o); fra = np.zeros_like(o)
        else:
            lag = np.minimum(1.0 + o * .12, 1.2 + np.clip(pd - 14, 0, 80) * .10); lag = np.minimum(lag, 8.5) * (1 - .62 * pezze * ss(10, 30, o)); cr = np.exp(-((pd - 9) / 8.) ** 2) * ss(4, 22, o)
            lag = lag * (1 - cr * .8) + .8 * cr; fuori = 1.6 + np.clip(-pd, 0, None) * .50; prof = np.where(pd > 0, lag, fuori); prof = np.minimum(prof, np.minimum(o * .22 + .1, 1e9))
            cor = np.clip(cr * 1.1 + pezze * ss(8, 26, o) * ss(8, 30, pd) * .85 + ss(-42, -2, pd) * (pd <= 0) * (.55 + .5 * s.n1), 0, 1)
            fra = np.exp(-((pd - 2.) / 6.) ** 2) * ss(10, 30, o) * np.clip(.55 + s.n2 * 1.6 + s.n1 * .5, 0, 1)
        prof = prof + np.clip(prof - 10, 0, None) * s.w2 * .5; s.prof = np.clip(prof, 0, s.fondale + 8 * s.w1); s.cor, s.fra = cor, fra
        nx, ny, ao = luce(s.H * .95); s.nx, s.ny = nx, ny; s.pend = np.hypot(nx, ny); s.om = ombra(s.H * .8, CELLA, *SOLE, 70); s.ao = ao
        s.roc = np.clip(ss(.55, .78, s.pend + .10 * s.n1) * ss(8, 26, s.H) + (ss(26, 40, s.H * (1 + .3 * s.n1)) if s.freddo else 0), 0, 1) * (s.d > 0)
        ff = s.nebbia(s.gf, 5, s.seme + 61) * .5 + .5; f = ss(s.soglia - .03, s.soglia + .09, ff + .10 * ss(20, 90, s.H)) * ss(s.bw + 3, s.bw + 16, s.d + 8 * s.n1)
        s.fo = f * s.V * (1 - s.D) * (1 - s.B) * (1 - .8 * s.roc); s.dirt = np.maximum(s.D, argine * .9) * (s.d > 0); s.cor = s.cor * (1 - s.limo); s.fra = s.fra * (1 - s.limo)
        s.corso = s.corsi()
        for q in s.dopo: q()
        return s
    def lungo(s, k, lato):
        """linea che costeggia il fiume k a distanza `lato` (negativa = a sinistra), senza mai attraversarlo"""
        y0, y1 = s.acqua[k][1][0], s.acqua[k][1][-1]; p = [q for c in s.corso for q in c if y0 <= q[1] <= y1 and abs(q[0] - np.interp(q[1], s.acqua[k][1], s.acqua[k][0])) < 130]; p.sort(key=lambda q: q[1])
        ys = np.arange(y0, y1, 16.); xs = nd.gaussian_filter1d(np.interp(ys, [q[1] for q in p], [q[0] for q in p]), 9, mode='nearest'); return lambda y: np.interp(y, ys, xs) + lato
    # --- oggetti ---
    def _c(s, x, y): return int(round((y % L) / CELLA - .5)) % LY, int(min(max(round((x + 512) / CELLA - .5), 0), LX - 1))
    def leggi(s, a, x, y): return a[s._c(x, y)]
    def occupa(s, x, y, w, h):
        r0, c0 = s._c(x - w / 2, y - h / 2); nr, nc = max(1, int(h / CELLA)), max(1, int(w / CELLA)); rr = np.arange(r0, r0 + nr) % LY; s.occ[rr[:, None], np.arange(c0, min(c0 + nc, LX))] = True
    def libero(s, x, y, w, h):
        r0, c0 = s._c(x - w / 2, y - h / 2); nr, nc = max(1, int(h / CELLA)), max(1, int(w / CELLA)); rr = np.arange(r0, r0 + nr) % LY; return not s.occ[rr[:, None], np.arange(c0, min(c0 + nc, LX))].any()
    def metti(s, n, x, y, sc=1.0, forza=False, occupa=True, m=1.0, sotto=False, solido=False):
        """n: nome sprite. Ritorna True se c'era posto."""
        v = SPR[n]; w, h = min(v[3], v[4] if v[13] > 14 and n[:3] in ('pal', 'alb') else 1e9) / 4 * sc * m, v[4] / 4 * sc * m
        if abs(x) > 505 or (not forza and not s.libero(x, y, w, h)): return False
        if occupa: s.occupa(x, y, w, h)
        if solido:
            r0, c0 = s._c(x - w * .45, y - h * .45); s.B[np.arange(r0, r0 + int(h * .9 / CELLA) + 1) % LY][:, c0:c0 + int(w * .9 / CELLA) + 1] = 1
        s.oggetti.append((v[0], x, y % L, sc, float(s.leggi(s.H, x, y)), 1 if sotto else 0)); return True
    def semina(s, nomi, prob, passo, sc=(.85, 1.15), m=.55, y0=0, y1=L, sotto=False, massimo=99999):
        """semina a griglia sfalsata: prob = mappa 0..1"""
        nx, ny = int(1000 / passo), int((y1 - y0) / passo); n = 0; j = s.r.uniform(0, 1, (ny, nx, 4))
        for a in range(ny):
            for b in range(nx):
                x = -500 + (b + j[a, b, 0]) * passo; y = y0 + (a + j[a, b, 1]) * passo
                if j[a, b, 2] < s.leggi(prob, x, y) and n < massimo:
                    e = nomi[int(j[a, b, 3] * 997) % len(nomi)]; n += s.metti(e, x, y, s.r.uniform(*sc), m=m, sotto=sotto)
        return n
    def striscia(s, tipo, punti, larg, aspetto=None):
        """pista, strada o ferrovia lungo una spezzata; tipo: coral, steel, road, rail"""
        xs = np.array([p[0] for p in punti], float); ys = np.array([p[1] for p in punti], float); d, _ = polilinea(s.X, s.Y, xs, ys, L); s.occ |= d < larg / 2 + 3
        k = ss(larg / 2 + 12, larg / 2, d + s.n1 * 6); s.fo *= 1 - ss(larg / 2 + 14, larg / 2 + 4, d + (s.n1 * 22 + s.n2 * 16 if larg > 40 else s.n1 * 6)); s.dirt = np.maximum(s.dirt, k * (.75 if larg > 40 else .45) * (s.d > 0)); s.strisce.append((tipo, [(round(float(a), 1), round(float(b), 1)) for a, b in punti], larg, aspetto)); s.roc *= 1 - k
    def strada(s, f, y0, y1, tipo='road', larg=20, passo=24, guado=5, aspetto=None):
        """strada o ferrovia lungo x=f(y): si interrompe in acqua, con un ponte se il guado e' corto (meno di `guado` passi)"""
        ys = np.arange(y0, y1 + 1, passo); xs = np.array([f(v) for v in ys]); a = np.array([s.leggi(s.d, u, v) > 2 for u, v in zip(xs, ys)]); i = 0; tratti = []
        while i < len(ys):
            if not a[i]: i += 1; continue
            j = i
            while j + 1 < len(ys) and (a[j + 1] or (a[j + 1:j + guado].any())): j += 1
            while not a[j]: j -= 1
            if (j - i) * passo > 180: tratti.append((i, j))
            i = j + 1
        for i, j in tratti:
            s.striscia(tipo, list(zip(xs[i:j + 1], ys[i:j + 1])), larg, aspetto)
            k = i
            while k <= j:
                if a[k]: k += 1; continue
                q = k
                while not a[q]: q += 1
                for t in np.arange(ys[k] - 14, ys[q - 1] + 40, 46): x = f(t); s.metti('ponte_01_r000', x, t, 1, True, False)
                k = q
    def pista(s, x, y, lung, ang=0, tipo='coral', larg=78):
        c, k = math.sin(math.radians(ang)), math.cos(math.radians(ang)); s.striscia(tipo, [(x - c * lung / 2, y - k * lung / 2), (x + c * lung / 2, y + k * lung / 2)], larg)
    def base(s, x, y, lung, lato=1, tipo='coral', stile='usa', crateri=0, luci=True):
        """campo d'aviazione con pista parallela al volo: hangar, ripari, depositi, tende, torre"""
        s.pista(x, y, lung, 0, tipo); b = lato; r = s.r
        for sd in (b, -b):                                                   # ripari per aerei ai due lati, collegati da raccordi
            for i, q in enumerate(np.arange(y - lung * .38, y + lung * .40, 118)):
                if sd == b and abs(q - y) < 150: continue
                px = x + sd * 92; s.striscia('road', [(x + sd * 34, q), (px - sd * 14, q)], 20); s.metti(f"terrapieno_01_r{'270' if sd > 0 else '090'}", px, q, 1, True, solido=True)
        hx = x + b * 96; H = ['hangar_01', 'hangar_02'] if stile == 'usa' else ['hangar_02', 'hangar_02']
        for i, q in enumerate((y - 92, y, y + 92)):
            n = H[i % 2]; v = f'{n}_r270' if n == 'hangar_01' and b > 0 else f'{n}_r090'; s.striscia('road', [(x + b * 34, q), (hx - b * 30, q)], 26); s.metti(v, hx, q, 1, True, solido=True)
        s.metti('torre_01_r090', x + b * 66, y + 150, solido=True); s.metti('manica_vento_01', x - b * 52, y + lung * .3); s.metti('antenna_01', x + b * 178, y + 60, m=.4)
        tx = x + b * 168
        for i in range(5): s.metti(r.choice(['quonset_01_r000', 'quonset_01_r000', 'baracca_01_r000', 'baracca_02_r000']), tx + b * r.uniform(-4, 4), y - 130 + i * 44, solido=True)
        for i in range(4):
            for j in range(3): s.metti(['tenda_01_r000', 'tenda_02_r000', 'tenda_01_r045'][(i + j) % 3], tx + b * (28 + j * 17) + r.uniform(-2, 2), y - 128 + i * 19 + r.uniform(-2, 2))
        for i in range(4): s.metti('serbatoio_01' if i % 3 else 'serbatoio_02', x - b * (92 + (i % 2) * 34), y - 34 + (i // 2) * 36, solido=True)
        for i in range(9): s.metti(r.choice(['casse_01', 'casse_02', 'casse_03', 'fusti_01', 'fusti_02', 'fusti_03']), x + b * r.uniform(60, 150), y + r.uniform(-170, 170))
        for u, v in ((-60, .46), (62, -.47), (118, .30), (-122, -.22), (150, -.36)): s.metti(r.choice(['piazzola_01_r000', 'piazzola_01_r090', 'piazzola_02_r180']), x + b * u, y + lung * v)
        for i in range(crateri): s.metti(f'cratere_0{r.integers(1, 5)}', x + r.normal() * 70, y + r.uniform(-.5, .5) * lung, r.uniform(.8, 1.3), True, False)
        for i in range(crateri // 4): s.metti(f'bruciato_0{r.integers(1, 3)}', x + r.normal() * 90, y + r.uniform(-.5, .5) * lung, r.uniform(.8, 1.3), True, False)
        if luci:
            for q in (y - 92, y, y + 92, y + 150): s.luci.append((hx - b * 34, q % L, 70, 0))
            for i in range(int(lung // 90)): s.luci += [(x - 40, (y - lung / 2 + 45 + i * 90) % L, 16, 1), (x + 40, (y - lung / 2 + 45 + i * 90) % L, 16, 1)]
    def villaggio(s, x, y, n=9, r=75, chiesa=False, mare=False):
        k = np.hypot(s.X - x, dy(s.Y, y)); t = ss(r * 1.05, r * .55, k + 30 * s.n1); s.fo *= 1 - t; s.dirt = np.maximum(s.dirt, t * .55 * (s.d > 0))
        if chiesa: s.metti('chiesa_01_r045', x, y, solido=True)
        for i in range(n * 6):
            a, d = s.r.uniform(0, 6.28), s.r.uniform(.15, .9) * r; u, v = x + math.cos(a) * d, y + math.sin(a) * d
            if s.leggi(s.d, u, v) < 8: continue
            if s.metti(s.r.choice(['capanna_01_r000', 'capanna_01_r045', 'capanna_01_r090', 'capanna_02_r045', 'capanna_02_r135', 'capanna_02_r090', 'capanna_03', 'capanna_04']), u, v, m=1.15, solido=True): n -= 1; s.luci.append((u, v % L, 26, 2)) if s.r.random() < .5 else None
            if n <= 0: break
        for i in range(60 if mare else 0):
            a, d = s.r.uniform(0, 6.28), s.r.uniform(.6, 1.9) * r; u, v = x + math.cos(a) * d, y + math.sin(a) * d; q = s.leggi(s.d, u, v)
            if -34 < q < -14: s.metti(s.r.choice(['palafitta_01_r000', 'palafitta_01_r045', 'palafitta_02_r090', 'palafitta_02_r000']), u, v, m=1.3)
            elif -9 < q < 4: s.metti(s.r.choice(['barca_01_r045', 'barca_01_r090', 'barca_01_r180', 'barca_01_r315']), u, v)
    def piantagione(s, x, y, w, h, passo=17):
        q = np.minimum(w / 2 - np.abs(s.X - x), h / 2 - np.abs(dy(s.Y, y))); s.fo *= 1 - ss(-4, 6, q)
        for a in np.arange(-h / 2, h / 2, passo):
            for b in np.arange(-w / 2, w / 2, passo):
                u, v = x + b + s.r.normal() * 1.1, y + a + s.r.normal() * 1.1
                if s.leggi(s.d, u, v) > 5 and s.r.random() < .94: s.metti(f'palma_0{s.r.integers(1, 9)}', u, v, s.r.uniform(.85, 1.05), m=.3)
    def molo(s, x, y, verso, tratti=5, testa=True):
        """molo da terra verso il largo: verso 'n','s','e','o'. Parte dalla riva piu' vicina lungo quel verso."""
        u, v = dict(n=(0, 1), s=(0, -1), e=(1, 0), o=(-1, 0))[verso]
        for i in range(200):
            if s.leggi(s.d, x, y) < 3: break
            x += u * 4; y += v * 4
        rot = 'r000' if u == 0 else 'r090'; x -= u * 8; y -= v * 8
        for i in range(tratti): s.metti('molo_tratto_' + rot, x + u * (16 + 32 * i), y + v * (16 + 32 * i), 1, True)
        e = 32 * tratti + 9
        if testa: s.metti('molo_testa_' + dict(n='r000', e='r090', s='r180', o='r270')[verso], x + u * e, y + v * e, 1, True)
        for i in range(5):
            d = s.r.uniform(.35, 1) * e; k = s.r.choice([-1, 1]); s.metti(('barca_02_' if s.r.random() < .6 else 'barca_03_') + ('r000' if u == 0 else 'r090'), x + u * d + k * abs(v) * 17, y + v * d + k * abs(u) * 17)
        s.luci.append((x + u * e, (y + v * e) % L, 46, 0))
    def relitto(s, n, x, y, fumo=False, fuoco=False, sc=1.):
        s.metti(n, x, y, sc, True)
        if n[:12] in ('relitto_nave', 'relitto_port', 'relitto_tras'): s.scafi.append((n, x, y))      # le navi del gioco ci girano intorno
        if fumo or fuoco: s.fumi.append((x, y % L, 1.0 if fuoco else .55, 1 if fuoco else 0))
    def naufragio(s, n, x, y, fuochi=((0, 0),), olio=1, detriti=4):
        """nave perduta in mare aperto: chiazza d'olio sottovento, rottami attorno, un incendio in ogni punto di `fuochi` (rispetto al centro)"""
        for i in range(olio): s.metti(f'chiazza_olio_0{1 + (i + int(y)) % 2}', x + 34 + i * 70, y - 62 - i * 78, s.r.uniform(1.9, 2.5), True, False)
        s.relitto(n, x, y); s.rottami(x, y, detriti)
        for u, v in fuochi: s.fumi.append((x + u, (y + v) % L, 1.0, 1))
    def rottami(s, x, y, n=4, largo=95):
        for i in range(n * 5):
            a = s.r.uniform(0, 6.28); d = s.r.uniform(.4, 1.35) * largo; n -= s.metti(f'detriti_mare_0{1 + i % 3}', x + math.cos(a) * d, y + math.sin(a) * d, s.r.uniform(.8, 1.1))
            if n <= 0: break
    def campo(s, x, y, r, nomi, tiri=40):
        """alloggi, depositi e difese sparsi attorno a un punto, all'asciutto e fuori dalle piste"""
        for n in nomi:
            for i in range(tiri):
                a, d = s.r.uniform(0, 6.28), math.sqrt(s.r.uniform(0, 1)) * r; u, v = x + math.cos(a) * d, y + math.sin(a) * d
                if s.leggi(s.d, u, v) > 16 and s.metti(n, u, v, solido=True): break
    def arenato(s, y, verso='r100', fumo=False):
        """nave da carico spezzata, con la prua sulla prima riva che si incontra andando verso destra"""
        u, v = dict(r100=(76, -22), r030=(47, 64))[verso]
        x = next((q for q in range(-330, 430, 3) if s.leggi(s.d, q, y + v) > 1), None)
        if x is None: raise SystemExit(f'nessuna riva a {y}')
        s.relitto('relitto_trasporto_01_' + verso, x - u + 14, y, fumo); s.rottami(x - u - 40, y, 2, 70)
    def natura(s, palme=.5, alberi=.35, cespugli=.25, rocce=.0, scogli=.0, kunai=0., mangrovie=0., neve=0., secchi=0., coralli=1.):
        """vegetazione e sassi dove il terreno lo permette, per ultimi"""
        d, fo = s.d, s.fo; secco = (d > 3); bordo = ss(.03, .25, fo) * ss(.95, .5, fo); aperto = (1 - ss(.05, .3, fo)) * (1 - s.dirt) * (1 - s.roc) * secco
        riva = ss(s.bw * .55, s.bw * .9, d) * ss(s.bw + 34, s.bw + 14, d); P = [f'palma_0{i}' for i in range(1, 9)]; A = [f'albero_0{i}' for i in range(1, 9)]; C = [f'cespuglio_0{i}' for i in range(1, 7)] + ['pandano_01', 'pandano_02', 'pandano_03']
        if palme: s.semina(P, riva * palme * s.V, 15, (.8, 1.1), .32); s.semina(P, (bordo * .4 + aperto * .06) * palme * s.V, 24, (.85, 1.15), .35)
        if alberi: s.semina(A, (bordo * .8 + aperto * .10 * ss(18, 40, d)) * alberi * s.V, 26, (.6, 1.0), .7)
        if mangrovie: s.semina([f'mangrovia_0{i}' for i in range(1, 5)], ss(-13, -4, d) * ss(9, 2, d) * mangrovie * ss(-.1, .15, s.n2), 13, (.8, 1.25), .55)
        if kunai: s.semina(['kunai_01', 'kunai_02', 'kunai_03'], aperto * kunai * ss(-.2, .2, s.n2) * ss(s.bw + 2, s.bw + 12, d), 9, (.9, 1.5), .5)
        if cespugli: s.semina(C, (aperto * .6 * ss(s.bw * .8, s.bw + 6, d) + bordo) * cespugli, 13, (.8, 1.4), .6)
        if secchi: s.semina(['albero_secco_01', 'albero_secco_02', 'albero_secco_03', 'tronco_02'], aperto * secchi * .3, 22, (.8, 1.2), .6)
        if rocce: s.semina([f'roccia_0{i}' for i in range(1, 7)], (aperto * .25 + s.roc * .4 + riva * .3) * rocce, 22, (.6, 1.3), .7)
        if neve: s.semina([f'roccia_neve_0{i}' for i in range(1, 5)], ss(18, 34, s.H) * neve, 26, (.8, 1.5), .7)
        if scogli: s.semina([f'scoglio_0{i}' for i in range(1, 6)], ss(-34, -10, d) * ss(3, -5, d) * scogli * ss(-.05, .2, s.n1), 30, (.6, 1.35), .7)
        if not s.freddo:
            s.semina(['tronco_01', 'tronco_02', 'tronco_03'], ss(1, 4, d) * ss(s.bw, s.bw * .6, d) * .07, 18, (.7, 1.1))
            if coralli: s.semina([f'testa_corallo_0{i}' for i in range(1, 5)], (d < -16) * ss(16, 34, s.pd) * .16 * coralli, 26, (.7, 1.4), .8, sotto=True)
    # --- uscita ---
    def corsi(s):
        """mezzeria e larghezza dei fiumi, un punto ogni 16 unita': [x, y, larghezza, ...] per ogni tratto navigabile"""
        fuori = []; xs = s.X[0]
        for px, py, _ in s.acqua:
            v, x0 = [], None
            for y in np.arange(py[0], py[-1], 16.):
                w = s.d[s._c(0, y)[0]] < -.5; b = np.flatnonzero(np.diff(np.concatenate([[0], w.astype(np.int8), [0]]))); a, z = xs[b[::2]], xs[np.minimum(b[1::2], LX - 1)]
                m, l = (a + z) / 2, z - a; q = float(np.interp(y, py, px)) if x0 is None else x0; ok = (l > 14) & (l < 130) & (np.abs(m - q) < (110 if x0 is None else 34)); i = np.argmin(np.where(ok, np.abs(m - q), 1e9)) if len(m) else 0
                if len(m) and ok[i]: x0 = m[i]; v.append((x0, y, l[i])); continue
                if len(v) > 14: fuori.append(v)
                v, x0 = [], None
            if len(v) > 14: fuori.append(v)
        return [[[round(float(c), 1) for c in q] for q in zip(nd.gaussian_filter1d([r[0] for r in v], 1.5), [r[1] for r in v], [r[2] for r in v])] for v in fuori]
    def salva(s, idl):
        out = f'{RADICE}/levels/{idl}'; os.makedirs(out, exist_ok=True); su = s.d > 0; u8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
        A = np.dstack([u8(s.d / 128 + .5), u8(np.where(su, np.sqrt(np.clip(s.H, 0, 160) / 160), np.sqrt(s.prof / 60))), u8(s.fo * su), u8(np.where(su, s.roc, s.cor))])
        B = np.dstack([u8(s.nx * .5 + .5), u8(s.ny * .5 + .5), u8(np.where(su, (1 - .50 * s.om) * s.ao / 1.12, 1 - s.limo)), u8(np.where(su, s.dirt, s.fra))])
        for n, a in (('map_a', A), ('map_b', B)): Image.fromarray(a[::-1]).save(f'{out}/{n}.webp', lossless=True, quality=60, method=4, exact=True)
        k = np.where(su, 3, np.where(s.prof < 9, 1, 0)); k = np.where(su & (s.d < s.bw * .9), 2, k); k = np.where(su & (s.fo > .45), 4, k); k = np.where(su & (s.roc > .5), 5, k); k = np.where(su & (s.B > .6), 6, k)
        for t, p, w, _ in s.strisce:
            d, _ = polilinea(s.X, s.Y, np.array([q[0] for q in p], float), np.array([q[1] for q in p], float), L); k = np.where(d < w / 2 - 1, dict(road=7, street=7, rail=8).get(t, 6), k)
        for n, x, y in s.scafi:
            g = math.radians(int(n[-3:])); a = (s.X - x) * math.sin(g) + dy(s.Y, y) * math.cos(g); b = (s.X - x) * math.cos(g) - dy(s.Y, y) * math.sin(g)
            k = np.where((np.abs(a) < SPR_LUNGO[n[:12]]) & (np.abs(b) < 17) & ~su, 5, k)
        Image.fromarray(k[::2, ::2].astype(np.uint8)[::-1]).save(f'{out}/kind.png')
        o = sorted(s.oggetti, key=lambda q: (q[5] == 0, SPR_ALT[q[0]] + q[4])); dati = dict(length=int(L), **({'sewn': True} if s.cucita else {}), props=[v for q in o for v in (q[0], round(q[1] * 4), round(q[2] * 4), round(q[3] * 100), round(q[4] * 4), q[5])],
            rivers=[[v for q in c for v in q] for c in s.corso], strips=[[t, w, [c for q in p for c in q]] + ([v] if v else []) for t, p, w, v in s.strisce], lights=[[round(float(v), 1) for v in q] for q in s.luci], smokes=[[round(float(v), 2) for v in q] for q in s.fumi])
        json.dump(dati, open(f'{out}/layout.json', 'w'), separators=(',', ':')); print(f"{idl}: {len(o)} oggetti, terra {su.mean():.0%}, quota max {s.H.max():.0f}, {sum(os.path.getsize(out + '/' + f) for f in os.listdir(out)) // 1024} KB", flush=True)
SPR_LUNGO = dict(relitto_nave=92, relitto_port=108, relitto_tras=72)     # mezza lunghezza degli scafi, in unita'
sen = lambda a, p, f=0., b=0.: (lambda y: b + a * np.sin(y / p + f))

if __name__ == '__main__':
    for i in sys.argv[1:] or LIVELLI:
        if i in CORTI and LY == 4096: import subprocess; subprocess.run([sys.executable, __file__, i], env={**os.environ, 'RIGHE': '2048'}, check=True); continue
        t = time.time(); usa_atlante(ATLANTI.get(i, '')); LIVELLI[i](Mappa).salva(i); print('   ', round(time.time() - t, 1), 's', flush=True)
