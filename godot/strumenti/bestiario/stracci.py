"""Bende e corde che sventolano dietro agli zombie: due strisce modellate, che scripts/view/rags_layer.gd piega al vento.

Verticali, con l'attacco in alto: il gioco le distende lungo la striscia.   python cuoci.py stracci
"""
import numpy as np
import kit as K
from cuoci import soggetto


@soggetto('rag', 'zombies', 6, 34, pxu=6, verso=1, detriti=False)
def rag(k):
    """Benda: tela arrotolata a dorso tondo, con i giri che si accavallano e il capo sfilacciato."""
    tela = k.pelle('#cfc093', '#6a5a38', macchie='#8d7c50', grana=.45, umido=.05, scala=2.5, seme=41)
    scura = k.pelle('#a8976a', '#4a3d24', grana=.45, umido=.05, seme=43)
    for i, y in enumerate(np.arange(14.5, -12, -2.3)):
        largo = 2.1 - .045 * (14.5 - y) + (.3 if i % 2 else 0)
        k.cil((-largo, y + .9, 0), (largo, y - .9, .5), 1.05, tela if i % 3 else scura, lati=16)
    for x, y in ((-1.2, -13.4), (.2, -14.6), (1.3, -13.0)):
        k.tubo([(x * .5, -12, 0), (x, y, 0), (x * 1.4, y - 1.8, 0)], [.6, .35, .1], scura)


@soggetto('rope', 'zombies', 3, 34, pxu=6, verso=1, detriti=False)
def rope(k):
    """Corda a due capi ritorti."""
    canapa = k.pelle('#b48c56', '#5a4122', grana=.35, umido=.05, seme=45)
    for giro in (0, np.pi):
        ys = np.linspace(16, -14, 60)
        k.tubo([(np.cos(y * 1.5 + giro) * .55, y, np.sin(y * 1.5 + giro) * .55) for y in ys], .62, canapa)
    for x in (-.9, 0, .9):
        k.tubo([(0, -14, 0), (x, -15.6, 0)], [.35, .08], canapa)
