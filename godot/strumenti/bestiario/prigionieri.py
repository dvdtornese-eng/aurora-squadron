"""Gabbie e prigionieri: pedana, gabbia d'acciaio e il soldato prigioniero che chiama aiuto guardando in su. Tutto modellato e illuminato.

Si vedono dall'alto: chi e' dentro alza la testa verso l'aereo, per questo se ne vede il viso. La gabbia ha la cima spostata
in su di poco, cosi' montanti e fianchi hanno spessore. Le monta scripts/view/captive_view.gd.
    python cuoci.py prigionieri
"""
import numpy as np
import kit as K
from cuoci import soggetto

QUI_ = 'enemies/rescue'
LATO = 15.0            # mezzo lato della gabbia, come Rescue in gioco
CIMA, ALZA = 9.0, 4.0  # altezza della gabbia e di quanto la cima si vede spostata verso l'alto dello schermo


@soggetto('raft', QUI_, 44, 44, pxu=6, verso=1, detriti=False)
def raft(k):
    """Zattera di tronchi legati, con due fusti sotto i fianchi."""
    legno = k.pelle('#a5713f', '#4e321a', macchie='#c4935a', grana=.8, umido=.25, scala=3, seme=3)
    scuro = k.pelle('#7c522c', '#382212', grana=.8, umido=.2, scala=3, seme=5)
    corda = k.pelle('#d2b77e', '#6e5a34', grana=.4, umido=.1, seme=7)
    fusto = k.vernice('#a8452c', usura=.9, sporco=.8, metallo=.5, scala=3, seme=9)
    for q in (-1, 1):
        k.cil((q * 18.2, -11, -2.6), (q * 18.2, 11, -2.6), 2.8, fusto)
        for y in (-6, 6):
            k.anello(q * 18.2, y, -2.6, 2.9, .4, k.metallo('#55585a', .5), asse='y')
    for i, x in enumerate(np.linspace(-15, 15, 7)):
        y = 17.6 + (i % 3) * .7
        k.cil((x, -y + (i % 2), -2), (x, y, -2), 2.55, legno if i % 2 else scuro)
    for y in (-12.5, 12.5):
        k.cil((-17.6, y, .5), (17.6, y, .5), 1.1, scuro)
        for x in np.linspace(-15, 15, 7):
            k.anello(x, y, .2, 1.5, .34, corda, asse='x')


@soggetto('stone', QUI_, 44, 44, pxu=6, verso=1, detriti=False)
def stone(k):
    """Piazzola di blocchi di pietra con l'orlo rialzato."""
    pietre = [k.pelle(c, s, grana=.9, umido=.1, scala=4, seme=11 + i) for i, (c, s) in
              enumerate((('#948d80', '#4f4a42'), ('#a69d8c', '#5c554a'), ('#7f7a70', '#423e38')))]
    k.scatola(0, 0, -4, 37, 37, 2.4, pietre[2], .6)
    for i in range(4):
        for j in range(4):
            k.scatola(-12 + i * 8, -12 + j * 8, -1.8, 7.5, 7.5, 1.4 + ((i * 7 + j * 3) % 3) * .2, pietre[(i + 2 * j) % 3], .5)
    for t in np.linspace(-11.6, 11.6, 5):
        for i, (x, y) in enumerate(((t, 17.4), (t, -17.4), (17.4, t), (-17.4, t))):
            k.scatola(x, y, -2, 5.4, 4.2, 3.0, pietre[(i + int(t)) % 3], .9, rot=90 if i > 1 else 0)
    for x in (-17.4, 17.4):
        for y in (-17.4, 17.4):
            k.scatola(x, y, -2, 5.0, 5.0, 4.2, pietre[0], 1.1)


@soggetto('cage', QUI_, 40, 46, pxu=6, verso=1, detriti=False)
def cage(k):
    """La gabbia chiusa: montanti, traverse e tetto a sbarre, col lucchetto davanti."""
    acciaio = k.metallo('#aeb6bd', .28, .5, seme=13)
    telaio = k.vernice('#4a5258', usura=.85, sporco=.6, metallo=.7, scala=3, seme=15)
    ottone = k.metallo('#d8a83a', .3, .4, seme=17)
    a = LATO - 1.0
    giu = lambda x, y: (x, y - ALZA / 2, 0.0)
    su = lambda x, y: (x, y + ALZA / 2, CIMA)
    for base, r in ((giu, 1.0), (su, 1.25)):
        angoli = [base(x, y) for x, y in ((-a, -a), (a, -a), (a, a), (-a, a))]
        for p, q in zip(angoli, angoli[1:] + angoli[:1]):
            k.cil(p, q, r, telaio)
        for p in angoli:
            k.palla(*p, r * 1.55, telaio)
    for x, y in [(sx * a, sy * a) for sx in (-1, 1) for sy in (-1, 1)]:
        k.cil(giu(x, y), su(x, y), 1.1, telaio)
    for t in (-a / 2, 0, a / 2):
        for x, y in ((t, -a), (-a, t), (a, t)):
            k.cil(giu(x, y), su(x, y), .6, acciaio)
    for x in (-a / 2, 0, a / 2):
        k.cil(su(x, -a), su(x, a), .55, acciaio)
    k.scatola(0, -a - ALZA / 2 - .3, 2.2, 5.0, 2.0, 4.2, ottone, .6)
    k.anello(0, -a - ALZA / 2 + .2, 6.8, 1.5, .45, acciaio, asse='y')


def _persona(k, braccio_s, braccio_d, gambe=0.0):
    """Il soldato prigioniero visto dall'alto: magro, divisa logora e rattoppata, senza mostrine ne' simboli di nessun paese.
    braccio_* = (gomito, mano) in (x, y, z) per il lato destro; il sinistro e' specchiato."""
    tela = k.vernice('#d9bd7e', usura=.5, sporco=.65, ruvido=.95, metallo=0, scala=2, seme=21)      # giubba cachi stinta, chiara perche' si veda dietro le sbarre
    brache = k.vernice('#a8945c', usura=.5, sporco=.85, ruvido=.95, metallo=0, scala=2, seme=23)
    toppa = k.vernice('#6b7244', usura=.4, sporco=.7, ruvido=.95, metallo=0, scala=2, seme=31)
    bustina = k.vernice('#5f6a3e', usura=.6, sporco=.7, ruvido=.95, metallo=0, scala=2, seme=33)
    cinta = k.pelle('#5a3f27', '#22150b', grana=.6, umido=.15, seme=35)
    pelle = k.pelle('#e2a983', '#8f5a40', grana=.6, umido=.15, scala=3, seme=25)
    barba = k.pelle('#9a7560', '#4e372a', grana=.9, umido=0, scala=5, seme=37)
    capelli = k.pelle('#5a3820', '#1f1208', grana=.35, umido=.2, scala=2, seme=27)
    cuoio = k.pelle('#4a3424', '#20150d', grana=.7, umido=.1, seme=29)
    piastrina = k.metallo('#d9dee2', .25, .5, seme=39)
    buio = k.B.materiale('occhio', '#140c08', .4)
    for q, piega in ((-1, gambe), (1, -gambe)):                       # gambe secche, calzoni larghi stretti in fondo
        ginocchio, caviglia = (q * 2.5, -6.4 + piega, 2.2), (q * 2.7, -8.5 + piega, .8)
        k.tubo([(q * 1.5, -3.4, 3.4), ginocchio, caviglia], [1.25, .95, .7], brache)
        k.tubo([(q * 2.66, -7.9 + piega, 1.15), caviglia], [1.0, .95], cuoio)          # gambaletto dello scarpone
        k.palla(q * 2.8, -9.4 + piega, .7, 1.3, cuoio, (.9, 1.35, .7))
    k.palla(-2.4, -5.8 + gambe * .8, 3.05, .75, toppa, (1, 1.1, .45))                  # toppa al ginocchio
    k.palla(0, -2.7, 3.9, 1.0, brache, (2.3, 1.7, 1.9))
    k.palla(0, -.7, 5.4, 1.0, tela, (2.85, 2.7, 2.3))                                  # busto stretto
    k.tubo([(-2.3, -2.5, 6.2), (0, -2.75, 6.9), (2.3, -2.5, 6.2)], [.55, .55, .55], cinta)
    k.scatola(0, -2.8, 6.9, 1.3, .9, .7, piastrina, .2)                                # fibbia
    k.scatola(-1.45, -.9, 7.15, 1.5, 1.7, .5, toppa, .2, rot=14)                       # rattoppo e taschino
    k.scatola(1.4, .0, 7.45, 1.4, 1.1, .45, brache, .2, rot=-6)
    for q in (-1, 1):                                                                  # spalle ossute, colletto aperto
        k.palla(q * 2.6, .5, 6.3, .95, tela, (1.1, 1, .9))
        k.cil((q * .35, .9, 7.9), (q * 1.9, 1.5, 7.6), .42, tela)
    for dx, y in ((-.35, -.35), (.45, -.55)):                                          # piastrine al collo
        k.tubo([(0, 1.2, 8.1), (dx, y, 7.9)], [.12, .12], piastrina)
        k.scatola(dx, y, 7.75, .7, .95, .3, piastrina, .25)
    for q, (gomito, mano) in ((-1, braccio_s), (1, braccio_d)):
        spalla, g, m = (q * 2.6, .5, 6.3), (q * gomito[0], gomito[1], gomito[2]), (q * mano[0], mano[1], mano[2])
        meta = tuple(g[i] + (m[i] - g[i]) * .38 for i in range(3))
        k.tubo([spalla, g], [1.05, .8], tela)
        k.tubo([g, meta], [.95, .85], tela)                                            # manica rimboccata, strappata
        k.tubo([g, m], [.68, .46], pelle)                                              # avambraccio e polso sottili
        k.palla(*m, 1.05, pelle, (1, 1.15, .8))
    k.palla(0, 3.2, 8.4, 3.0, pelle, (.93, 1.08, 1))                                   # viso scavato
    k.palla(0, 1.35, 9.3, 1.7, barba, (1.15, .8, .8))                                  # barba di giorni
    k.palla(0, 4.4, 8.9, 3.1, capelli, (1.04, .92, .98))
    k.palla(.25, 4.6, 10.4, 2.5, bustina, (1.05, .85, .75))                            # bustina di traverso
    k.tubo([(-2.2, 4.0, 11.5), (.3, 3.7, 12.2), (2.6, 4.3, 11.3)], [.5, .6, .5], bustina)
    for q in (-1, 1):
        k.palla(q * 1.1, 2.05, 11.05, .46, buio)
        k.palla(q * 1.75, 1.35, 10.5, .55, barba, (1, .8, .5))                         # guance infossate
        k.palla(q * 2.9, 3.0, 8.4, .7, pelle)
    k.palla(0, 1.2, 11.5, .5, pelle)
    k.palla(0, .3, 10.75, .65, buio, (1.3, .75, .6))     # la bocca aperta che chiama


def _posa(nome, sinistro, destro, gambe=0.0):
    soggetto(nome, QUI_, 30, 30, pxu=7, verso=1, detriti=False)(lambda k: _persona(k, sinistro, destro, gambe))


ALTO = ((6.2, 3.2, 8.0), (6.0, 8.8, 9.0))
LARGO = ((6.8, 1.6, 7.6), (10.4, 4.6, 8.6))
CONSERTO = ((5.4, -2.0, 6.0), (4.0, -4.0, 6.4))
_posa('captive_a', ALTO, LARGO)                 # chiama agitando un braccio dopo l'altro
_posa('captive_b', LARGO, ALTO)
_posa('captive_free_a', ALTO, ALTO, 1.1)        # libero: braccia al cielo e gambe che ballano
_posa('captive_free_b', LARGO, LARGO, -1.1)
