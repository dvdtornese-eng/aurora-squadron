"""Quello che gli aerei a elica del giocatore hanno in comune: la livrea (pannelli, usura, punte d'ala, fascia di coda, insegne) e i pezzi piccoli.
Ogni aereo dà misure, colori e insegna, e aggiunge i suoi segni: mezzi/hurricane_mk2, dewoitine_d520, sturmovik_il2, pfeil_do335."""
import numpy as np
import forme as F
from tela import Tela

BIANCO = '#eceae2'


def bordi(p):
    """Bordo d'entrata e d'uscita di un'ala a trapezio, con gli stessi numeri di F.pianta_trapezia."""
    q = lambda x: (abs(x) - p.get('x0', 0)) / (p['semi'] - p.get('x0', 0))
    le = lambda x: p['y_int'] - p.get('freccia', 0) * q(x)
    return le, lambda x: le(x) - (p['corda_int'] + (p['corda_est'] - p['corda_int']) * q(x))


def ala(p, mat, **kw):
    """L'ala descritta da un dizionario: gli stessi numeri servono alla livrea."""
    k = {a: b for a, b in p.items() if a not in ('semi', 'corda_int', 'corda_est', 'y_int')}
    return F.ala(F.pianta_trapezia(p['semi'], p['corda_int'], p['corda_est'], p['y_int'], **k), mat, **kw)


def livrea(quadro, ali, coda, base, chiazze, ventre, accento, insegna, posto, fianco, fascia, punta, larga=.6, ppm=118, seme=200, scudo=None):
    """quadro = (x massima, y minima, y massima); ali, coda = numeri di pianta_trapezia; chiazze = [(colore, scala, soglia)];
    insegna(tela, x, y, r); posto = (x, y, r) sull'ala; fianco = (y, z, r); fascia = (y0, y1) in coda; punta = x da cui l'ala prende l'accento."""
    X, y0, y1 = quadro
    le, te = bordi(ali)
    lc, tc = bordi(coda)
    S = ali['semi']

    def mimetica(t, k, s):
        for i, (c, scala, soglia) in enumerate(chiazze):
            t.macchie(c, scala * k, soglia, .02, seme=s + 7 * i, allunga=(.8, 1.3))
    t = Tela(-X, X, y0, y1, ppm, base, seme=seme)
    mimetica(t, 1, seme + 3)
    for s in (-1, 1):
        for f in (.24, .62):
            t.pannello([(s * x, le(x) + (te(x) - le(x)) * f) for x in (.6, S * .95)])
        for q in (.2, .32, .44, .57, .69, .81, .91):
            x = S * q
            t.pannello([(s * x, le(x)), (s * x, te(x))], forza=.28)
            t.rivetti([(s * (x + .1), le(x) - .1), (s * (x + .1), te(x) + .2)], .2)
        a, b = S * .56, S * .93                                                             # alettone e ipersostentatore
        t.fessura([(s * a, te(a)), (s * a, te(a) + .42), (s * b, te(b) + .30), (s * b, te(b))])
        t.fessura([(s * .8, te(.8) + .40), (s * a * .96, te(a) + .36)], .05)
        t.graffi([(s * .6, le(.6)), (s * S * .85, le(S * .85)), (s * S * .85, le(S * .85) - .16), (s * .6, le(.6) - .24)], .30)
        t.graffi([(s * larga, le(.6)), (s * (larga + .6), le(1.2)), (s * (larga + .6), te(1.2) + .5), (s * larga, te(.6) + .5)], .36)
        c = coda['semi']
        t.fessura([(s * .2, (lc(.2) + tc(.2) * 1.2) / 2.2), (s * c * .92, (lc(c * .92) + tc(c * .92) * 1.2) / 2.2)], .055)
        t.pannello([(s * c * .55, lc(c * .55)), (s * c * .55, tc(c * .55))], forza=.35)
        insegna(t, s * posto[0], posto[1], posto[2])
        t.poligono([(s * punta, y1), (s * X, y1), (s * X, te(S) - .9), (s * punta, te(punta) - .3)], accento)
        t.poligono([(s * (punta - .14), y1), (s * (punta - .06), y1), (s * (punta - .06), te(punta) - .3), (s * (punta - .14), te(punta) - .3)], BIANCO)
    for y in np.arange(y1 - .9, y0 + .9, -.8):
        t.pannello([(-larga, y), (larga, y)])
    for s in (-1, 1):
        t.rivetti([(s * larga * .35, 0), (s * larga * .2, fascia[0])], .18)
    if scudo:
        t.poligono(*scudo)
    t.rettangolo(-larga, fascia[0] - .05, larga, fascia[1] + .05, BIANCO)
    t.rettangolo(-larga, fascia[0], larga, fascia[1], accento)

    g = Tela(-X, X, y0, y1, 50, ventre, seme=seme + 1)
    for s in (-1, 1):
        for q in (.2, .44, .69):
            g.pannello([(s * S * q, le(S * q)), (s * S * q, te(S * q))])
        g.poligono([(s * punta, y1), (s * X, y1), (s * X, te(S) - .9), (s * punta, te(punta) - .3)], accento)
        insegna(g, s * posto[0], posto[1], posto[2])

    l = Tela(y0, y1, -1.6, 2.4, 128, base, seme=seme + 2)
    mimetica(l, .7, seme + 31)
    l.rettangolo(y0, -1.6, y1, -.40, ventre, sfuma=.03)
    for y in np.arange(y1 - .9, y0 + .9, -.8):
        l.pannello([(y, -.9), (y, .7)])
    insegna(l, *fianco)
    l.rettangolo(fascia[0] - .05, -1.3, fascia[1] + .05, 1.0, BIANCO)
    l.rettangolo(fascia[0], -1.3, fascia[1], 1.0, accento)
    return t, g, l


def luci(M, ali):
    """Rossa e verde alle punte."""
    le, te = bordi(ali)
    x = ali['semi'] * .965
    z = ali.get('z0', 0) + x * np.tan(np.radians(ali.get('diedro', 0)))
    for s in (-1, 1):
        F.sfera(s * x, (le(x) * .6 + te(x) * .4), z + .04, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))


def scarichi(M, x, y, z, n, passo=.26, r=.055):
    for s in (-1, 1):
        for i in range(n):
            F.cilindro((s * x, y - i * passo, z), (s * (x + .15), y - i * passo - .18, z), r, M.bruciato, lati=12, nome='scarico')


def deriva(mat, punti, x=0.0, spess=.09):
    """punti = [(altezza, y davanti, y dietro)]"""
    d = F.ala([(h, a, b, 0, spess) for h, a, b in punti], mat, specchia=False, verticale=True, nome='deriva')[0]
    d.location.x = x
    return d
