"""«The Crescent» di Ooma, l'aliena che ha disertato: una falce di luna color perla con le punte in avanti e una sfera di luce viola nel mezzo.
Invenzione nostra. Apertura 9,8 m: niente eliche né ali, la tiene su la sfera."""
import bpy
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='crescent', cartella='aircraft', nome='THE CRESCENT', apertura_m=9.8, apertura_u=46, riquadro_u=(54, 52), verso=1, virata=4, tonneau=True,
            eliche=[], bocche=[(-3.05, 4.35), (3.05, 4.35)], punte_ala=[(-4.8, .3), (4.8, .3)], scarichi=[(0, -4.3)], fumo=[(0, -3.4)],
            voce=dict(jet=True, flame='#c58cff'), tagli_u=dict(ala=9, muso=.34, coda=.80))

PERLA, OMBRA, VIOLA, INDACO, ORO = '#bdb3d2', '#8f86b0', '#9d45ff', '#2b1b4d', '#d3a848'
FUORI, DENTRO = ((0, .0), 4.9), ((0, 1.35), 3.72)         # centro e raggio dei due cerchi che fanno la falce


def bordo(cerchio, a):
    (cx, cy), r = cerchio
    return np.array([cx + r * np.sin(a), cy - r * np.cos(a)])


def livrea():
    t = Tela(-5.4, 5.4, -5.4, 5.4, 118, PERLA, seme=141)
    t.macchie('#a99dc6', 1.6, .50, .3, alfa=.8)
    (ox, oy), R = FUORI
    # conchiglia: solchi concentrici e raggi
    for k in (.18, .40, .66, .86):
        t.pannello([tuple(bordo(FUORI, a) * (1 - k) + bordo(DENTRO, a * 1.05) * k) for a in np.linspace(-2.35, 2.35, 90)], larghezza=.05, forza=.7)
    for a in np.linspace(-2.2, 2.2, 23):
        t.pannello([tuple(bordo(FUORI, a)), tuple(bordo(DENTRO, a * 1.05))], larghezza=.045, forza=.55)
    # la curva di fuori sfuma nell'indaco, le punte sono viola
    for a0, a1 in ((-2.6, 2.6),):
        g = np.linspace(a0, a1, 90)
        t.poligono([tuple(bordo(FUORI, a) * 1.03) for a in g] + [tuple(bordo(FUORI, a) * .905) for a in g[::-1]], INDACO, .92, .10)
        t.poligono([tuple(bordo(FUORI, a) * .90) for a in g] + [tuple(bordo(FUORI, a) * .875) for a in g[::-1]], ORO, 1, .015)
    for s in (-1, 1):
        t.poligono([(s * 1.4, 3.35), (s * 5.4, 3.35), (s * 5.4, 5.4), (s * 1.4, 5.4)], VIOLA, .95, .35)
        # segni della sua gente: tre lune sempre più piccole
        for i, a in enumerate((.95, 1.22, 1.45)):
            c = bordo(FUORI, s * a) * .56 + bordo(DENTRO, s * a * 1.05) * .44
            r = .30 - .06 * i
            t.cerchio(c[0], c[1], r, INDACO)
            t.cerchio(c[0], c[1] + r * .42, r * .80, '#d6cde8')
    t.poligono([(-.80, -4.2), (.80, -4.2), (.50, 1.9), (-.50, 1.9)], '#cfc6e2', .9, .15)
    t.poligono([(-.10, -4.2), (.10, -4.2), (.06, 1.9), (-.06, 1.9)], VIOLA, .9, .03)
    t.invecchia(.18)
    g = Tela(-5.4, 5.4, -5.4, 5.4, 50, OMBRA, seme=142)
    for a in np.linspace(-2.2, 2.2, 23):
        g.pannello([tuple(bordo(FUORI, a)), tuple(bordo(DENTRO, a * 1.05))], larghezza=.05)
    return t, g


def falce(mat, n=120, giri=28):
    """Tubo piatto lungo l'arco: largo dietro, sottile e appuntito verso le due punte davanti."""
    righe = []
    for a in np.linspace(-2.52, 2.52, n):
        p, q = bordo(FUORI, a), bordo(DENTRO, np.clip(a * 1.05, -2.62, 2.62))
        k = 1 - (abs(a) / 2.52) ** 3
        if abs(a) > 2.0:                                      # le punte si chiudono prima che i due cerchi si allontanino
            u = (abs(a) - 2.0) / .52
            q = p + (q - p) * (1 - u) ** .8
        m, d = (p + q) / 2, (q - p) / 2
        h = .06 + .40 * k
        righe.append([(m[0] + d[0] * np.cos(b), m[1] + d[1] * np.cos(b), h * np.sin(b) * (1 if np.sin(b) > 0 else .7) + .10 * (1 - k)) for b in np.linspace(0, 2 * np.pi, giri, endpoint=False)])
    v, f = F._griglia(righe)
    f += [tuple(range(giri)), tuple(range((n - 1) * giri + giri - 1, (n - 1) * giri - 1, -1))]
    return F._maglia('falce', v, f, mat)


def filo(punti, r, mat):
    for p, q in zip(punti, punti[1:]):
        F.cilindro(tuple(p), tuple(q), r, mat, lati=8, tappi=False)


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), rilievo=.02, lustro=.8)
    luce = B.materiale('luce', VIOLA, .3, luce_propria=1.15)
    chiaro = B.materiale('chiaro', '#efd2ff', .3, luce_propria=1.1)
    oro = B.materiale('oro', ORO, .28, .85)
    indaco = B.materiale('indaco', INDACO, .3, .1, .8)
    falce(v)
    # la luce corre lungo il bordo interno
    filo([(*bordo(((0, 1.35), 3.66), a), .14) for a in np.linspace(-1.95, 1.95, 70)], .085, luce)
    # goccia centrale con la cupola del pilota
    F.fusoliera([(1.95, .04, .06, -.04, 2), (1.6, .34, .26, -.22, 2), (.7, .70, .46, -.40, 2), (-.6, .92, .58, -.52, 2), (-2.2, .95, .62, -.52, 2), (-3.6, .72, .48, -.42, 2), (-4.5, .34, .26, -.22, 2), (-4.95, .05, .04, -.03, 2)], v, nome='goccia')
    for s in (-1, 1):
        # due bracci che tengono la sfera davanti
        filo([(s * (.36 + .52 * np.sin(q)), 1.35 + 1.9 * q / np.pi, .04) for q in np.linspace(0, np.pi, 16)], .075, oro)
        # emettitori sulle punte
        b = bordo(FUORI, s * 2.44)
        F.sfera(b[0] * .985, b[1] + .10, .12, .20, luce, (1, 1.3, 1), 'emettitore')
        F.anello(b[0] * .985, b[1] - .12, .12, .19, .05, oro, asse='y')
        filo([(s * (.60 + .20 * np.sin(q)), -.2 - 3.3 * q / np.pi, .54 - .10 * q / np.pi) for q in np.linspace(0, np.pi, 14)], .040, luce)
    F.sfera(0, 2.62, .06, .50, luce, (1, 1, 1), 'sfera')
    F.sfera(0, 2.66, .30, .30, chiaro, (1, 1, 1), 'cuore')
    F.anello(0, 2.62, .06, .66, .045, oro)
    # propulsore: una fessura di luce dietro
    F.fusoliera([(-4.25, .10, .30, .06, 2), (-4.5, .34, .22, .0, 2), (-4.9, .22, .10, -.04, 2)], luce, nome='scia')
    # Ooma: testa allungata, pelle indaco, due occhi chiari
    A.abitacolo(M, .52, -1.75, .52, .56)
    prima = set(bpy.context.scene.objects)
    F.sfera(0, -.78, .92, .27, B.materiale('pelle_ooma', '#7f63c9', .35, 0, .5), (.86, 1.30, .95), 'testa')
    F.sfera(0, -1.10, .98, .20, indaco, (.9, 1.2, .8), 'nuca')
    for s in (-1, 1):
        F.sfera(s * .125, -.52, 1.04, .082, chiaro, (.8, 1.3, .7), 'occhio')
        F.sfera(s * .30, -.95, .58, .20, indaco, (1, 1, .8), 'spalla')
    if not A.A_BORDO:
        A.scende(prima, M, (-.80, 1.02, 0, 1.1))
    A.tettuccio(M, [(.72, .08, .56, .42, 2), (.35, .42, .92, .36, 2), (-.30, .60, 1.24, .34, 2), (-1.0, .62, 1.30, .34, 2), (-1.6, .44, 1.02, .38, 2), (-1.98, .10, .66, .46, 2)],
                vetro=B.vetro('cupola', (.80, .66, 1.0)))
    return dict(META)
