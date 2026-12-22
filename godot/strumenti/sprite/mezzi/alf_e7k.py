"""Kawanishi E7K2 "Alf": biplano da ricognizione a due scarponi, tre posti aperti. Apertura 14,0 m, lunghezza 10,5 m.
Contiene anche le poche forme in piu' che servono agli altri idrovolanti (pete_f1m, jake_e13a)."""
import numpy as np
import forme as F
import aereo as A
import banco as B
from tela import Tela

META = dict(id='hornet', cartella='enemies', nome='E7K ALF', apertura_m=14.0, apertura_u=36, riquadro_u=(40, 33), verso=-1, virata=3, tonneau=True,
            eliche=[dict(x=0, y=5.25, z=0, r=1.55, pale=2)],
            bocche=[(.28, 4.25), (0, -2.1)], punte_ala=[(-6.95, .75), (6.95, .75)], fumo=[(0, 3.75)])

OLIVA, ARGENTO, NERO_BLU, ROSSO = '#56663a', '#aeb3b0', '#1c2126', '#b3221f'
# ala superiore e inferiore: (bordo d'entrata alla radice, quota); lo scalamento e' la differenza in y
SU_Y, SU_Z, GIU_Y, GIU_Z = 1.95, 1.40, .80, -.55


# ---------- forme in piu' ----------
def sposta(dy):
    """Porta l'origine al centro dell'ingombro: la vernice segue (coordinate dell'oggetto)."""
    import bpy
    for o in bpy.context.scene.objects:
        o.location.y += dy


def profilo_ala(semi, cr, ct, y_le, freccia=0.0, diedro=0.0, z=0.0, spess=(.12, .08), punta=.14, x0=0.0, incavo=None, ellisse=0.0):
    """Stazioni di mezza ala. incavo=(mezza_larghezza, profondita') apre il bordo d'uscita sopra il pilota.
    ellisse = 0..1 quanto la corda segue un'ellisse invece di un trapezio."""
    L = semi - x0
    t = np.concatenate([np.linspace(0, 1 - punta, 34, endpoint=False), 1 - punta + punta * np.sin(np.linspace(0, np.pi / 2, 18))])
    out = []
    for u in t:
        corda = cr + (ct - cr) * u
        if ellisse:
            corda += ellisse * (cr - ct) * (np.sqrt(max(0, 1 - (u * .9) ** 2)) - (1 - u))
        le = y_le - freccia * u - (cr + (ct - cr) * u - corda) * .4
        te = le - corda
        if u > 1 - punta:
            q = np.sqrt(max(0, 1 - ((u - 1 + punta) / punta) ** 2))
            m = le - corda * .44
            le, te = m + (le - m) * q, m + (te - m) * q
        x = x0 + u * L
        if incavo:
            te += incavo[1] * np.clip((incavo[0] + .25 - x) / .25, 0, 1)
        out.append((x, le, te, z + u * L * np.tan(np.radians(diedro)), spess[0] + (spess[1] - spess[0]) * u))
    return out


def deriva(punti, mat, spess=.09):
    """punti: (z, y_entrata, y_uscita)."""
    F.ala([(z, le, te, 0, spess) for z, le, te in punti], mat, specchia=False, verticale=True, nome='deriva')


def montante(a, b, r, mat):
    F.cilindro(a, b, r, mat, lati=10, nome='montante')


def posto(M, y, z, w, lungo, bordo):
    """Posto aperto: vasca scura ovale con l'orlo imbottito."""
    F.fusoliera([(y + lungo, .02, z, z - .08, 2), (y + lungo * .7, w * .72, z, z - .08, 2), (y, w, z, z - .08, 2),
                 (y - lungo * .7, w * .72, z, z - .08, 2), (y - lungo, .02, z, z - .08, 2)], M.scuro, passi=20, nome='vasca')
    an = np.linspace(0, 2 * np.pi, 33)
    for a, b in zip(an, an[1:]):
        F.cilindro((w * np.cos(a), y + lungo * np.sin(a), z), (w * np.cos(b), y + lungo * np.sin(b), z), .05, bordo, lati=8, nome='orlo')


def parabrezza(M, y, z, w, tel):
    A.tettuccio(M, [(y + .30, w * .45, z + .02, z - .06, 2), (y + .12, w * .85, z + .24, z - .08, 2.2), (y - .02, w, z + .28, z - .08, 2.2)],
                montanti=(y - .02,), correnti=(90,), mat_telaio=tel, spessore=.035)


def mitragliera(M, y, z, x=0.0, lungo=.9):
    """Mitragliera dorsale brandeggiabile, puntata verso la coda."""
    montante((x, y, z - .15), (x, y, z + .14), .05, M.brunito)
    montante((x, y + .12, z + .15), (x, y - lungo, z + .24), .04, M.brunito)
    F.cilindro((x, y + .02, z + .13), (x, y + .02, z + .22), .13, M.brunito, nome='caricatore')


# ---------- livrea ----------
def tela_ala(semi, y0, y1, base, seme, centine, alettone=None, hino=None, bordo=.07, ppm=110):
    """Ala vista dall'alto (o dal basso): centine, alettoni, usura, insegna."""
    t = Tela(-semi - .2, semi + .2, y0, y1, ppm, base, seme=seme)
    for s in (-1, 1):
        for x in centine:
            t.linea([(s * x, y1), (s * x, y0)], .035, '#10140e', .22)
        if alettone:
            t.pannello([(s * a, b) for a, b in alettone], larghezza=.04, forza=.5)
    if hino:
        for s in (-1, 1):
            t.hinomaru(s * hino[0], hino[1], hino[2], hino[3] if len(hino) > 3 else 0)
    return t


def livrea():
    # fusoliera e coda
    f = Tela(-2.8, 2.8, -6.2, 4.8, 120, OLIVA, seme=31)
    f.rettangolo(-.8, 2.62, .8, 4.8, NERO_BLU)
    for y in (2.62, 2.0, 1.2, -2.0, -3.2):
        f.pannello([(-.6, y), (.6, y)])
    for s in (-1, 1):
        f.pannello([(s * .28, 2.55), (s * .28, 1.2)])
        f.rivetti([(s * .2, -3.0), (s * .1, -5.2)], .18)
        f.fessura([(s * .25, -5.12), (s * 2.3, -5.05)], .06)
        for x in (.8, 1.5):
            f.linea([(s * x, -4.1), (s * x, -5.9)], .035, '#10140e', .3)
        f.graffi([(s * .3, -4.3), (s * 2.3, -4.45), (s * 2.3, -4.6), (s * .3, -4.5)], .3)
        f.fuliggine(s * .45, 2.45, 2.6, .15, .7)
    f.rettangolo(-.6, -4.25, .6, -3.62, ROSSO)
    f.invecchia(1.0)
    v = Tela(-2.8, 2.8, -6.2, 4.8, 60, ARGENTO, seme=32)
    v.rettangolo(-.8, 2.62, .8, 4.8, NERO_BLU)
    v.rettangolo(-.6, -4.25, .6, -3.62, ROSSO)
    v.invecchia(.9)
    l = Tela(-6.2, 4.8, -1.3, 2.2, 100, OLIVA, seme=33)
    l.rettangolo(-6.2, -1.3, 2.62, -.14, ARGENTO, sfuma=.05)
    l.rettangolo(2.62, -1.3, 4.8, 2.2, NERO_BLU)
    l.rettangolo(-4.25, -1.3, -3.62, .75, ROSSO)
    l.hinomaru(-2.85, .08, .40)
    for y in (2.0, 1.2, -1.95, -3.2):
        l.pannello([(y, -.8), (y, .7)])
    l.fessura([(-5.3, .2), (-5.3, 1.8)])
    l.testo(-5.3, 1.1, 'ZI-12', .2, '#e6e2d4')
    l.invecchia(1.0)
    # ali
    cen = [x * .62 + 1.0 for x in range(10)]

    def alett(y_le):
        return [(3.9, y_le - 1.95), (3.9, y_le - 1.52), (6.4, y_le - 1.80), (6.75, y_le - 2.05)]
    su = tela_ala(7.0, -.8, 2.2, OLIVA, 34, cen, alett(SU_Y), (4.95, SU_Y - 1.22, .66))
    su.linea([(-7.2, SU_Y - .03), (0, SU_Y + .02), (7.2, SU_Y - .03)], .01, OLIVA)
    for s in (-1, 1):
        su.poligono([(s * .75, SU_Y - .04), (s * 6.5, SU_Y - .66), (s * 6.5, SU_Y - .80), (s * .75, SU_Y - .17)], '#c79a2c')
        su.graffi([(s * .2, SU_Y + .1), (s * 6.6, SU_Y - .55), (s * 6.6, SU_Y - .75), (s * .2, SU_Y - .2)], .24)
        su.pannello([(s * .75, SU_Y + .1), (s * .75, SU_Y - 1.5)])
    su.invecchia(1.0)
    giu = tela_ala(7.0, -2.0, 1.0, '#4a5933', 35, cen, alett(GIU_Y))
    giu.invecchia(1.0)
    sotto_su = tela_ala(7.0, -.8, 2.2, ARGENTO, 36, cen, alett(SU_Y), ppm=50)
    sotto_su.invecchia(.8)
    sotto_giu = tela_ala(7.0, -2.0, 1.0, ARGENTO, 37, cen, alett(GIU_Y), (4.95, GIU_Y - 1.2, .66), ppm=60)
    sotto_giu.invecchia(.8)
    # scarponi
    g = Tela(-2.6, 2.6, -3.6, 4.4, 100, '#99a09c', seme=38)
    for s in (-1, 1):
        for y in (3.1, 1.6, .2, -1.4, -2.4):
            g.pannello([(s * 1.2, y), (s * 2.3, y)])
        g.linea([(s * 1.75, 3.6), (s * 1.75, -2.9)], .1, '#4c534a', .75)
        g.rettangolo(s * 1.75 - .3, 3.55, s * 1.75 + .3, 3.72, '#3a403a', .8)
    g.invecchia(1.2)
    return (f, v, l), (su, sotto_su), (giu, sotto_giu), g


def costruisci(**kw):
    M = A.Materiali()
    (f, fv, fl), su, giu, g = livrea()
    v = B.vernice('fus', f, fv, fl)
    vs, vg = B.vernice('ala_su', *su), B.vernice('ala_giu', *giu)
    vgal = B.vernice('gall', g)
    # motore e fusoliera
    A.motore_radiale(M, 4.45, .70, 1.15, v, ogiva=(.19, .34), cilindri=9)
    F.fusoliera([(3.35, .63, .65, -.65, 2.0), (2.6, .57, .62, -.72, 2.2), (1.4, .55, .62, -.80, 2.5), (-.4, .54, .60, -.78, 2.5), (-1.9, .49, .56, -.66, 2.4),
                 (-3.2, .34, .46, -.44, 2.2), (-4.4, .20, .38, -.22, 2.0), (-5.3, .09, .32, -.04, 2.0), (-5.85, .025, .22, .08, 2.0)], v)
    # ali: uguali, leggermente a freccia; quella alta piu' avanti
    F.ala(profilo_ala(7.0, 1.82, 1.50, SU_Y, freccia=.62, diedro=1.5, z=SU_Z, incavo=(.42, .50)), vs, nome='ala_su')
    F.ala(profilo_ala(7.0, 1.74, 1.45, GIU_Y, freccia=.62, diedro=3.0, z=GIU_Z, x0=.3), vg, nome='ala_giu')
    # coda
    F.ala(profilo_ala(2.55, 1.55, 1.0, -4.15, freccia=.42, z=.30, spess=(.10, .08), punta=.34), v, camber=0)
    deriva(((.2, -3.9, -5.75), (.7, -4.5, -6.0), (1.2, -4.8, -6.05), (1.6, -5.05, -5.98), (1.82, -5.3, -5.85), (1.9, -5.55, -5.7)), v)
    # montanti e tiranti
    zu, zg = SU_Z, GIU_Z
    for s in (-1, 1):
        yu, yg = SU_Y - .62 * .62, GIU_Y - .62 * .62
        a, b = (s * 4.35, yg - .3, zg + .15), (s * 4.55, yu - .3, zu + .05)
        c, d = (s * 4.35, yg - 1.2, zg + .15), (s * 4.55, yu - 1.2, zu + .05)
        for p, q in ((a, b), (c, d), (a, d)):
            montante(p, q, .06, M.acciaio)
        for p, q in ((a, (s * .5, SU_Y - .4, zu)), (d, (s * .55, yg - .4, zg + .05)), ((s * 1.9, GIU_Y - .5, zg + .1), b)):
            montante(p, q, .014, M.brunito)
        montante((s * .42, 1.55, .55), (s * .72, 1.55, zu), .055, M.acciaio)
        montante((s * .42, .5, .55), (s * .72, .65, zu), .055, M.acciaio)
        montante((s * .42, .5, .55), (s * .72, 1.55, zu), .03, M.acciaio)
        montante((s * .3, -4.9, -.1), (s * 1.6, -4.85, .28), .035, M.acciaio)     # controventi di coda
        # scarponi
        A.galleggiante(M, s * 1.75, 4.2, -3.45, -2.15, .44, .72, vgal)
        for y, yala in ((1.35, .25), (-.35, -.75)):
            montante((s * 1.75, y, -1.9), (s * .45, y, -.65), .07, M.acciaio)          # alla fusoliera
            montante((s * 1.75, y, -1.9), (s * 1.62, yala, zg + .02), .065, M.acciaio)   # all'ala bassa
        montante((s * 1.75, 1.35, -1.9), (s * .45, -.35, -.65), .035, M.acciaio)
        montante((s * .56, 3.25, -.3), (s * .62, 2.9, -.34), .07, M.bruciato)
        F.sfera(s * 6.9, SU_Y - 1.4, SU_Z + .2, .06, M.rosso_luce if s < 0 else M.verde_luce, (1, 2, 1))
    for y in (1.35, -.35):
        montante((-1.75, y, -1.9), (1.75, y, -1.9), .05, M.acciaio)
    # tre posti in fila
    bordo = M.cuoio
    for y, w in ((-.28, .36), (-1.45, .35), (-2.55, .34)):
        z = .625 if y > -2 else .575
        posto(M, y, z, w, .44, bordo)
    tel = B.materiale('telaio', '#7a875e', .5)
    A.pilota(M, -.34, .90, schienale=False, scala=1.05)
    A.pilota(M, -1.52, .88, casco=B.materiale('casco2', '#6b4a2c', .55), schienale=False)
    A.pilota(M, -2.50, .82, schienale=False, scala=.95)
    parabrezza(M, .16, .66, .34, tel)
    parabrezza(M, -.98, .66, .32, tel)
    mitragliera(M, -2.95, .66)
    sposta(.65)
    return dict(META)
