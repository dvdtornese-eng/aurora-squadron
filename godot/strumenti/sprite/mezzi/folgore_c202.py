"""Macchi C.202 Folgore di Marco «Diavolo» Ferri. Apertura 10,58 m, lunghezza 8,85 m: sabbia ad anelli di fumo verdi e la gobba dietro al posto di guida."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='folgore', cartella='aircraft', nome='C.202 FOLGORE', apertura_m=10.58, apertura_u=44, riquadro_u=(50, 44), verso=1, virata=4, tonneau=True,
            eliche=[dict(x=0, y=3.62, z=0, r=1.52, pale=3)],
            bocche=[(-.16, 3.3), (.16, 3.3), (-2.2, 1.55), (2.2, 1.55)],
            punte_ala=[(-5.22, .35), (5.22, .35)], fumo=[(0, 2.3)])

SABBIA, VERDE, VENTRE, AMBRA, BIANCO = '#b79c68', '#4a5638', '#a3adb2', '#ffb53d', '#eceae2'
ITALIA = [(1, '#2f8a4a'), (.72, BIANCO), (.40, '#c2322b')]


def anelli(t, quanti, raggi, seme):
    """Gli «anelli di fumo»: cerchi verdi irregolari dati a spruzzo sulla sabbia, mai uno sopra l'altro."""
    rng = np.random.default_rng(seme)
    m, d = t._maschera()
    messi = []
    for _ in range(quanti * 40):
        if len(messi) >= quanti:
            break
        x, y, r = rng.uniform(t.xmin, t.xmax), rng.uniform(t.ymin, t.ymax), rng.uniform(*raggi)
        if any(np.hypot(x - a, y - b) < (r + c) * 1.12 for a, b, c in messi):
            continue
        messi.append((x, y, r))
        giro = np.linspace(0, 2 * np.pi, 26, endpoint=False)
        onda = r * (1 + .16 * np.sin(giro * 3 + rng.uniform(0, 6)) + .10 * np.sin(giro * 5 + rng.uniform(0, 6)))
        pts = [t.p(x + q * np.cos(a), y + q * np.sin(a)) for q, a in zip(onda, giro)]
        manca = rng.integers(0, 26)                       # qualche anello resta aperto
        pts = pts[manca:] + pts[:manca + (1 if rng.random() < .65 else -3)]
        d.line(pts, fill=255, width=max(2, int(r * .42 * t.ppm)), joint='curve')
        for p in pts:
            q = r * .21 * t.ppm
            d.ellipse([p[0] - q, p[1] - q, p[0] + q, p[1] + q], fill=255)
    t.incolla(VERDE, m.filter(ImageFilter.GaussianBlur(.03 * t.ppm)))


def livrea():
    t = Tela(-5.6, 5.6, -5.3, 4.4, 120, SABBIA, seme=71)
    anelli(t, 150, (.20, .40), 711)
    for s in (-1, 1):
        t.pannello([(s * .6, .95), (s * 5.0, .66)])
        t.pannello([(s * .6, .05), (s * 4.95, .10)])
        for x in (1.2, 1.9, 2.7, 3.4, 4.1):
            t.pannello([(s * x, 1.5), (s * x, -.7)], forza=.28)
            t.rivetti([(s * (x + .1), 1.3), (s * (x + .1), -.5)], .2)
        t.fessura([(s * 2.9, -.62), (s * 2.9, -.10), (s * 4.7, .04), (s * 4.85, -.12)])
        t.fessura([(s * .75, -.52), (s * 2.8, -.32)], .05)
        t.portello(s * 2.02, .30, s * 2.38, 1.05, '#a78f60')
        t.fuliggine(s * 2.2, 1.45, 1.5, .055, .6)
        t.rettangolo(s * .58, -.6, s * .90, 1.0, '#2b2a20', .6)
        t.graffi([(s * .6, 1.6), (s * 4.9, 1.1), (s * 4.9, .95), (s * .6, 1.3)], .30)
        t.graffi([(s * .55, 1.1), (s * 1.1, 1.1), (s * 1.1, -.5), (s * .55, -.5)], .38)
        t.fessura([(s * .2, -4.42), (s * 1.65, -4.30)], .055)
        t.coccarda(s * 3.62, .42, .66, ITALIA)
        t.poligono([(s * 4.52, 2), (s * 6, 2), (s * 6, -1.2), (s * 4.52, -1.2)], AMBRA)
        t.poligono([(s * 4.38, 2), (s * 4.46, 2), (s * 4.46, -1.2), (s * 4.38, -1.2)], BIANCO)
    t.rettangolo(-.7, 3.05, .7, 4.4, AMBRA)                               # muso nel colore del pilota
    t.rettangolo(-.7, 2.96, .7, 3.05, BIANCO)
    for y in (2.2, 1.5, -1.3, -2.0, -3.4):
        t.pannello([(-.6, y), (.6, y)])
    for s in (-1, 1):
        t.pannello([(s * .22, 3.0), (s * .26, 1.5)])
        t.linea([(s * .16, 3.35), (s * .16, 2.2)], .07, '#15171a')        # solchi delle armi nel cofano
        t.fuliggine(s * .42, 1.95, 2.3, .10, .8)
    t.rettangolo(-.6, -3.02, .6, -2.42, BIANCO)
    t.rettangolo(-.6, -2.96, .6, -2.48, AMBRA)
    t.invecchia(.9)

    g = Tela(-5.6, 5.6, -5.3, 4.4, 50, VENTRE, seme=72)
    for s in (-1, 1):
        for x in (1.2, 2.7, 4.1):
            g.pannello([(s * x, 1.5), (s * x, -.6)])
        g.poligono([(s * 4.52, 2), (s * 6, 2), (s * 6, -1.2), (s * 4.52, -1.2)], AMBRA)
        g.coccarda(s * 3.62, .42, .66, ITALIA)
        g.cerchio(s * 1.4, .75, .34, '#87928f')
    g.rettangolo(-.7, 3.05, .7, 4.4, AMBRA)
    g.invecchia(1.0)

    l = Tela(-5.3, 4.4, -1.4, 1.8, 140, SABBIA, seme=73)
    anelli(l, 70, (.16, .30), 731)
    l.rettangolo(-5.3, -1.4, 4.4, -.40, VENTRE, sfuma=.05)
    l.rettangolo(3.05, -1.4, 4.4, 1.8, AMBRA)
    l.rettangolo(2.96, -1.4, 3.05, 1.8, BIANCO)
    for y in (1.5, -1.3, -2.0, -3.4):
        l.pannello([(y, -.9), (y, .6)])
    l.poligono([(2.8, .18), (.9, .0), (.9, .24)], '#241e18', .45, sfuma=.05)
    l.rettangolo(-3.02, -1.2, -2.42, .9, BIANCO)
    l.rettangolo(-2.96, -1.2, -2.48, .9, AMBRA)
    l.testo(-1.55, .04, '4', .46, '#eceae2')
    l.testo(-3.35, .08, 'D', .34, '#b3221f')
    for i, c in enumerate(('#2f8a4a', BIANCO, '#c2322b')):               # tricolore sulla deriva
        l.rettangolo(-4.02 - i * .19, .42, -3.83 - i * .19, 1.02, c)
    l.fessura([(-4.45, .1), (-4.45, 1.5)])
    l.invecchia(.8)
    return t, g, l


def costruisci(**kw):
    M = A.Materiali()
    v = B.vernice('vernice', *livrea(), lustro=.16)
    F.fusoliera([(3.42, .31, .31, -.36, 2.0), (3.25, .38, .37, -.46, 2.1), (2.7, .44, .44, -.58, 2.3), (1.9, .47, .50, -.64, 2.3),
                 (1.2, .48, .54, -.68, 2.2), (.4, .48, .52, -.68, 2.2), (-.5, .45, .70, -.62, 2.0), (-1.1, .39, .84, -.54, 1.9),
                 (-2.1, .29, .60, -.38, 1.95), (-3.1, .20, .40, -.20, 2.0), (-4.1, .10, .28, -.04, 2.0), (-4.85, .025, .18, .06, 2.0)], v)
    A.fai_ogiva(M, 0, 3.42, 0, .31, .62, B.materiale('ogiva', BIANCO, .36, .05, .3))
    for s in (-1, 1):
        for i in range(6):
            y = 2.75 - i * .19
            F.cilindro((s * .40, y, .12), (s * .53, y - .14, .10), .048, M.bruciato, lati=12, nome='scarico')
        F.cilindro((s * .16, 2.3, .47), (s * .16, 3.15, .42), .035, M.brunito, lati=12)
    F.fusoliera([(2.5, .05, -.10, -.22, 2), (2.3, .15, -.02, -.32, 2.2), (1.7, .13, -.04, -.30, 2.2), (1.3, .03, -.12, -.2, 2)], v, x0=-.50, nome='presa_compressore')
    F.ala(F.pianta_trapezia(5.29, 2.48, 1.18, 1.60, freccia=.42, diedro=5, z0=-.54, spess=(.145, .09), punta=.22), v)
    F.fusoliera([(1.7, .38, -.42, -.64, 2.2), (.9, .68, -.34, -.74, 2.2), (-.3, .66, -.34, -.70, 2.2), (-1.2, .40, -.2, -.56, 2.0), (-1.9, .16, -.1, -.38, 2)], v, nome='raccordo')
    F.ala(F.pianta_trapezia(1.85, 1.20, .62, -3.62, freccia=.32, z0=.22, spess=(.10, .07), punta=.34), v, camber=0)
    F.ala([(z, le, te, 0, .09) for z, le, te in ((.15, -3.2, -4.86), (.45, -3.70, -5.0), (.8, -3.98, -5.03), (1.12, -4.18, -4.98), (1.34, -4.38, -4.86), (1.43, -4.60, -4.72))],
          v, specchia=False, verticale=True, nome='deriva')
    A.abitacolo(M, 1.0, -.38, .32, .56)
    A.pilota(M, .20, .92, casco=B.materiale('casco', '#3a2b20', .55), scala=.95)
    A.tettuccio(M, [(1.22, .13, .64, .44, 2.2), (.90, .29, .96, .34, 2.2), (.50, .34, 1.12, .3, 2.2), (.0, .34, 1.15, .3, 2.2), (-.40, .31, 1.06, .34, 2.1), (-.66, .2, .92, .44, 2)],
                montanti=(.90, .52, .02, -.42), correnti=(60, 120, 14, 166), mat_telaio=B.materiale('telaio', '#8c7c56', .5), spessore=.05)
    for s in (-1, 1):
        z = -.54 + 2.2 * np.tan(np.radians(5))
        F.cilindro((s * 2.2, 1.3, z), (s * 2.2, 1.62, z), .035, M.brunito, lati=12)
        F.sfera(s * 5.18, .5, -.06, .055, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    F.scatola(0, -.55, -.98, .62, 1.3, .38, v, .10, nome='radiatore')
    F.cilindro((0, -1.15, .8), (0, -1.20, 1.42), .034, M.brunito, r2=.014)
    F.cilindro((-4.5, .9, -.14), (-4.5, 1.6, -.14), .02, M.brunito)
    return dict(META)
