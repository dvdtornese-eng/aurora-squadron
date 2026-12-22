"""EXO-1 «Flying Fish» di Marsh, il pilota mezzo umano: uno scafo da sommergibile che le mutazioni hanno coperto di scaglie, con pinne da pesce
volante al posto delle ali. Invenzione nostra. Apertura 10 m, lunghezza 9,4 m: niente eliche, due getti d'acqua dietro."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='flyingfish', cartella='aircraft', nome='EXO-1 FLYING FISH', apertura_m=10.0, apertura_u=46, riquadro_u=(52, 50), verso=1, virata=4, tonneau=True,
            eliche=[], bocche=[(-.44, 3.7), (.44, 3.7)], scarichi=[(-.52, -3.25), (.52, -3.25)],
            punte_ala=[(-4.8, -1.4), (4.8, -1.4)], fumo=[(0, -2.4)], voce=dict(jet=True, flame='#6dffe0'), tagli_u=dict(ala=5.5, muso=.28, coda=.74))

DORSO, FIANCO, VENTRE, LUCE, CORALLO, NOTTE = '#0c4a57', '#1c8c8f', '#a4c6ba', '#4dffcf', '#ff8a5c', '#072a34'


def scaglie(t, larga):
    """File di archetti sfalsati, più fitti verso la coda."""
    y, riga = 3.1, 0
    while y > -3.2:
        passo = .34 if y > 0 else .29
        w = larga(y)
        x = -w + (riga % 2) * passo / 2
        while x < w:
            a = np.linspace(np.pi, 2 * np.pi, 9)
            t.pannello([(x + passo / 2 * np.cos(q), y + passo * .62 * np.sin(q)) for q in a], larghezza=.026, forza=.55)
            x += passo
        y -= passo * .55
        riga += 1


def livrea():
    t = Tela(-5.4, 5.4, -5.4, 5.0, 118, FIANCO, seme=131)
    t.macchie('#156f78', .9, .52, .14, alfa=.7)
    # pinne: chiare e luminose verso il bordo, scure alla radice, con i raggi che si aprono a ventaglio
    for s in (-1, 1):
        for i, (r, c) in enumerate((('#25a7a0', 1.9), ('#35c4b2', 2.8), ('#58e0c4', 3.7))):
            t.poligono([(s * r_, y) for r_, y in ((float(c), 4), (6, 4), (6, -5), (float(c), -5))], r, .75, .9)
        for g in np.linspace(-6, 72, 12):
            a = np.radians(-g)
            x0, y0 = .75, 1.0
            fine = (x0 + 5.6 * np.cos(a), y0 + 5.6 * np.sin(a))
            t.linea([(s * x0, y0), (s * fine[0], fine[1])], .055, NOTTE, .55)
            t.linea([(s * (x0 + .03), y0 + .07), (s * fine[0], fine[1] + .07)], .03, '#c9fff0', .35)
        # macchie a occhio e bordo corallo: si riconosce da lontano
        for x, y, r in ((3.35, -.55, .42), (2.35, -.75, .28), (4.15, -1.15, .26)):
            t.cerchio(s * x, y, r, CORALLO)
            t.cerchio(s * x, y, r * .66, NOTTE)
            t.cerchio(s * (x - r * .16), y + r * .18, r * .24, LUCE)
    t.poligono([(-1.1, 3.4), (1.1, 3.4), (.62, -3.4), (-.62, -3.4)], DORSO, 1, .22)
    scaglie(t, lambda y: .98)
    for y in (3.55, 3.2):
        t.fessura([(-.7, y), (.7, y)], .04)
    t.poligono([(-.95, 2.62), (.95, 2.62), (.95, 2.30), (-.95, 2.30)], CORALLO)
    t.poligono([(-.95, 2.24), (.95, 2.24), (.95, 2.16), (-.95, 2.16)], VENTRE)
    # coda: raggi e punte corallo
    for s in (-1, 1):
        for i in range(5):
            t.linea([(s * .1, -3.4), (s * (.55 + .42 * i), -5.3)], .05, NOTTE, .6)
        t.poligono([(s * 1.45, -3), (s * 3, -3), (s * 3, -5.4), (s * 1.45, -5.4)], CORALLO, 1, .12)
    t.graffi([(-1, 3), (1, 3), (1, -3), (-1, -3)], .14)
    t.invecchia(.35)

    g = Tela(-5.4, 5.4, -5.4, 5.0, 50, VENTRE, seme=132)
    for s in (-1, 1):
        g.poligono([(s * 1.4, 4), (s * 6, 4), (s * 6, -5), (s * 1.4, -5)], '#7fe3cc', 1, .6)
        for a in np.radians(np.linspace(6, -72, 12)):
            g.linea([(s * .75, 1.0), (s * (.75 + 5.6 * np.cos(a)), 1.0 + 5.6 * np.sin(a))], .06, '#1c6f74', .6)
    g.invecchia(.4)

    l = Tela(-5.4, 5.0, -1.4, 2.0, 120, FIANCO, seme=133)
    l.rettangolo(-5.4, -1.4, 5.0, -.10, VENTRE, sfuma=.16)
    l.rettangolo(-5.4, .34, 5.0, 2.0, DORSO, sfuma=.20)
    for i in range(4):                                                       # branchie
        a = np.linspace(-.9, .9, 9)
        l.fessura([(1.35 - .26 * i - .16 * np.cos(q), .02 + .34 * np.sin(q)) for q in a], .06)
    l.rettangolo(2.30, -1.4, 2.62, 2.0, CORALLO)
    for i in range(6):                                                       # raggi della pinna sul dorso
        l.linea([(-.7 - .22 * i, .5), (-1.1 - .34 * i, 1.7)], .05, NOTTE, .6)
    l.invecchia(.4)
    return t, g, l


def pinna(punti_le, punti_te, onde, prof, spess=(.13, .035), n=54, z0=0.0, diedro=6):
    """Pinna a ventaglio: bordo d'entrata e d'uscita da pochi punti (x, y); quello d'uscita è a festoni, uno per raggio."""
    from scipy.interpolate import PchipInterpolator
    le, te = (PchipInterpolator(*np.array(p, float).T) for p in (punti_le, punti_te))
    x0, x1 = punti_le[0][0], punti_le[-1][0]
    out = []
    for x in x0 + (x1 - x0) * np.sin(np.linspace(0, np.pi / 2, n)):
        q = (x - x0) / (x1 - x0)
        a, b = float(le(x)), float(te(x))
        b += prof * (1 - abs(np.sin(np.pi * onde * q))) * min(1, q * 5) * (1 - q ** 6)
        out.append((x, a, min(b, a - .02), z0 + (x - x0) * np.tan(np.radians(diedro)), spess[0] + (spess[1] - spess[0]) * min(1, q * 1.6)))
    return out


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), rilievo=.02, lustro=.55)
    luce = B.materiale('luce', LUCE, .25, luce_propria=1.3)
    ambra = B.materiale('ambra', '#ffb93a', .15, luce_propria=1.1)
    corallo = B.materiale('corallo', CORALLO, .4, 0, .4)
    corazza = B.materiale('corazza', '#2f8f94', .35, .55, .3)
    # corpo: tozzo davanti, sottile verso la coda
    F.fusoliera([(4.42, .05, .02, -.06, 2), (4.25, .34, .18, -.24, 2.1), (3.7, .62, .40, -.44, 2.3), (2.6, .84, .60, -.60, 2.4), (1.2, .92, .68, -.66, 2.3),
                 (-.4, .80, .62, -.58, 2.2), (-1.8, .58, .48, -.44, 2.1), (-3.0, .32, .32, -.28, 2.0), (-3.9, .15, .18, -.16, 2.0), (-4.2, .05, .06, -.05, 2)], v)
    # ali: pinne pettorali, dietro due pinne piccole, coda a forcella
    F.ala(pinna([(.55, 2.05), (1.6, 1.72), (3.2, .95), (4.4, -.15), (4.98, -1.45)], [(.55, -.35), (1.4, -1.55), (2.6, -2.35), (3.8, -2.45), (4.98, -1.50)], 6, .34, z0=.02), v, camber=.03)
    F.ala(pinna([(.35, -1.55), (1.0, -1.95), (1.75, -2.75)], [(.35, -2.35), (.9, -3.0), (1.75, -2.80)], 3, .16, z0=-.12, diedro=-6, n=30), v, camber=.01, nome='pinnetta')
    F.ala(pinna([(.04, -3.55), (.9, -4.05), (2.15, -5.10)], [(.04, -4.25), (.7, -4.62), (2.15, -5.14)], 3, .10, z0=.02, diedro=4, n=30), v, camber=0, nome='coda')
    # pinna sul dorso
    F.ala([(h, a, b, 0, .06) for h, a, b in ((.35, -.45, -2.4), (.7, -.62, -2.35), (1.0, -.95, -2.45), (1.25, -1.45, -2.5), (1.38, -1.95, -2.5))], v, specchia=False, verticale=True, nome='dorsale')
    # nervature luminose sulle pinne e lungo i fianchi
    for s in (-1, 1):
        for g, r in ((26, 3.4), (41, 3.2), (57, 2.7)):
            a = np.radians(-g)
            pts = [(s * (.95 + r * q * np.cos(a)), .95 + r * q * np.sin(a), .13 + r * q * np.cos(a) * np.tan(np.radians(6)) + .05) for q in np.linspace(.12, 1, 14)]
            for p, q in zip(pts, pts[1:]):
                F.cilindro(p, q, .030, luce, lati=8, tappi=False)
        for y in (.75, .25, -.25, -.75, -1.25, -1.7):                        # file di punti luminosi, come nei pesci di profondità
            w = float(np.interp(-y, (-1.2, .4, 1.8), (.92, .80, .58)))
            F.sfera(s * w * .72, y, .44 - .05 * abs(y), .062, luce, (1, 1.3, .6))
        # occhi: due fari ambrati sporgenti
        F.sfera(s * .50, 3.42, .22, .24, corallo, (1, 1, .9), 'orbita')
        F.sfera(s * .56, 3.50, .30, .185, ambra, (1, 1, .9), 'occhio')
        F.sfera(s * .60, 3.56, .43, .075, M.scuro, (.7, 1.3, .6), 'pupilla')
        # lanciadardi sotto il muso e getti dietro
        F.cilindro((s * .44, 3.0, -.10), (s * .44, 3.95, -.10), .085, M.acciaio, lati=16)
        F.cilindro((s * .44, 3.88, -.10), (s * .44, 4.02, -.10), .10, luce, lati=16)
        F.cilindro((s * .52, -1.4, .02), (s * .52, -3.05, .02), .17, corazza, r2=.23, lati=24, nome='getto')
        F.anello(s * .52, -3.05, .02, .235, .04, corallo, asse='y')
        F.cilindro((s * .52, -2.95, .02), (s * .52, -3.10, .02), .19, luce, lati=24)
    A.abitacolo(M, 2.02, .48, .42, .62)
    A.pilota(M, 1.12, 1.02, casco=B.materiale('casco', '#1f9d95', .35, 0, .5), scala=1.12)
    A.tettuccio(M, [(2.20, .10, .64, .50, 2), (1.85, .36, 1.00, .42, 2.1), (1.30, .50, 1.24, .38, 2.1), (.75, .48, 1.22, .38, 2.1), (.25, .32, .96, .42, 2), (-.05, .10, .70, .50, 2)],
                montanti=(1.72, .52), correnti=(90,), mat_telaio=corallo, spessore=.045, vetro=B.vetro('acqua', (.45, .95, .88)))
    return dict(META)
