"""Capitolo 1, la Black Tide: predoni con macchine rubate e rimontate. Antracite, arancio, tubi a vista."""
import kit as K
from cuoci import soggetto, figura
import pezzi  # noqa: F401  (rotori e aloni)

ARIA = 'enemies/air'
VIR = (-34, -17, 0, 17, 34)


@soggetto('hornet', ARIA, 40, 36, pxu=5, virate=VIR,
          rig=[dict(sprite='rotor3', x=0, y=-1.5, z=6, scala=.84, moto='gira', ritmo=2.6)])
def hornet(k):
    """Autogiro da ricognizione: guscio tondo, rotore grande, motore a spinta dietro."""
    M = k.Vernici()
    k.scafo([(13, .5, 1.2, -.8, 2), (11, 2.6, 2.6, -2.2, 2.2), (6, 4.2, 3.6, -3.2, 2.4), (0, 4.0, 3.4, -3, 2.4), (-5, 2.4, 2.2, -1.8, 2.2), (-7, 1.2, 1.2, -.9, 2)], M.scocca)
    k.palla(0, 7.6, 1.4, 3.1, k.lucido('#20333c', bordo='#9fc4d2'), (1, 1.25, .95))
    k.piastra([(-2.2, 3.6), (2.2, 3.6), (1.6, -1), (-1.6, -1)], 3.2, 3.9, M.segno, .3)
    # ali corte con le armi in punta
    k.piastra([(3, 4.2), (13, 2.4), (13.6, .2), (3, -.6)], -.6, .4, M.chiara, .25, spec=True)
    k.cil((13, 6.4, -.2), (13, -1.6, -.2), .95, M.brunito, spec=True)
    k.cil((13, 6.6, -.2), (13, 5.6, -.2), .55, M.nero, spec=True)
    k.piastra([(9.2, 3.2), (11.2, 2.8), (11.2, .1), (9.2, 0)], .4, .5, M.segno, .1, spec=True)
    # travi di coda e impennaggi
    k.tubo([(2.6, -2, .6), (4.6, -8, .8), (4.8, -13.5, .8)], [.7, .55, .5], M.ferro, spec=True)
    k.piastra([(-6.4, -12), (6.4, -12), (5.6, -15), (-5.6, -15)], .4, 1.2, M.segno, .25)
    k.piastra([(4.5, -10.5), (5.1, -10.5), (5.1, -15.6), (4.5, -15.6)], .8, 4, M.scura, .15, spec=True)
    k.cil((0, -4, 1.4), (0, -8.4, 1.2), 1.9, M.brunito, r2=1.5)
    k.anello(0, -8.2, 1.2, 1.5, .3, M.ferro, asse='y')
    k.cil((0, -1.5, 3), (0, -1.5, 6.4), .8, M.ferro)


@soggetto('raptor', ARIA, 48, 44, pxu=5, virate=VIR,
          rig=[dict(sprite='rotor5', x=-8.6, y=4.4, z=0, scala=.20, moto='gira', ritmo=3.2), dict(sprite='rotor5', x=8.6, y=4.4, z=0, scala=.20, moto='gira', ritmo=-3.2)])
def raptor(k):
    """Caccia ad ali di gabbiano rovesciate in avanti, due ventole intubate nelle ali."""
    M = k.Vernici()
    k.scafo([(19, .3, .5, -.3, 2), (15, 1.6, 1.8, -1.2, 2.1), (8, 2.8, 3.0, -2.2, 2.3), (0, 3.0, 2.8, -2.4, 2.5), (-9, 2.2, 2.0, -1.8, 2.5), (-14, 1.7, 1.5, -1.3, 2.4)], M.scocca)
    k.scafo([(9.5, .3, 2.8, 2.4, 2), (7, 1.5, 4.3, 2, 2), (3, 1.6, 4.4, 2, 2), (-1.5, .4, 3.0, 2, 2)], k.lucido('#2a1a10', bordo='#ffb066'))
    # ali a freccia negativa
    k.piastra([(2.4, 3), (14, 9.4), (21, 12.4), (21.6, 9.2), (14, 1.2), (2.6, -7)], -.8, .5, M.scocca, .35, spec=True)
    k.piastra([(15.8, 10.4), (18, 11.3), (18.6, 6.9), (16.4, 4.2)], .5, .62, M.segno, .1, spec=True)
    k.ventola(8.6, -4.4 + 0, .4, 4.0, M, 2.0, spec=True) if False else k.ventola(8.6, -.0 - 4.4, .4, 3.9, M, 2.2, spec=True)
    k.cil((20.8, 15.4, -.1), (20.8, 7.6, -.1), .55, M.brunito, spec=True)
    k.piastra([(1.4, -9), (7.6, -14.6), (7.2, -17.2), (1.2, -14.6)], .2, .9, M.chiara, .25, spec=True)
    k.piastra([(5.2, -12.4), (7.6, -14.6), (7.2, -17.2), (5.6, -16.4)], .9, 1.0, M.segno, .1, spec=True)
    k.cil((0, -12, 0), (0, -16.4, 0), 1.7, M.ferro, r2=1.35)
    k.cil((0, -16.2, 0), (0, -16.6, 0), 1.15, k.acceso('#ff8a2a', 3.0, '#fff2c0'))
    k.emblema(0, -4.2, 3.05, 2.1)
