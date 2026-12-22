"""Pezzi comuni che il gioco muove: rotori, aloni. Si montano nel `rig` dei soggetti."""
import kit as K
from cuoci import figura

COMUNI = 'enemies/rig'


@figura('rotor3', COMUNI, 40, 40)
def _(px):
    return K.rotore(px[0], 3)


@figura('rotor2', COMUNI, 40, 40)
def _(px):
    return K.rotore(px[0], 2, larga=.2)


@figura('rotor5', COMUNI, 40, 40)
def _(px):
    return K.rotore(px[0], 5, larga=.15)


@figura('rotor_big', COMUNI, 100, 100, pxu=3)
def _(px):
    return K.rotore(px[0], 4, larga=.13)


@figura('glow_orange', COMUNI, 16, 16)
def _(px):
    return K.alone(px[0], '#ff7a1e', '#fff0c8')


@figura('glow_green', COMUNI, 16, 16)
def _(px):
    return K.alone(px[0], '#5dff3a', '#f4ffd0')


@figura('glow_red', COMUNI, 16, 16)
def _(px):
    return K.alone(px[0], '#ff2a20', '#ffd8c0')


@figura('glow_cyan', COMUNI, 16, 16)
def _(px):
    return K.alone(px[0], '#28d8ff', '#e8ffff')


@figura('glow_violet', COMUNI, 16, 16)
def _(px):
    return K.alone(px[0], '#b04cff', '#ffe6ff')
