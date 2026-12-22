"""Pezzi comuni agli aerei: motore, ogiva, tettuccio con pilota, eliche, e lo scatto di tutte le pose."""
import bpy
import numpy as np
import forme as F
import banco as B
from scipy.interpolate import PchipInterpolator


class Materiali:
    """Materiali condivisi; ogni aereo aggiunge la sua vernice."""

    def __init__(s):
        s.scuro = B.materiale('scuro', '#0d0f10', .8)
        s.gomma = B.materiale('gomma', '#1b1c1d', .9)
        s.acciaio = B.materiale('acciaio', '#6d7173', .38, .8)
        s.alluminio = B.materiale('alluminio', '#b9bdbd', .34, .9)
        s.brunito = B.materiale('brunito', '#26282a', .45, .6)
        s.bruciato = B.materiale('bruciato', '#4a3426', .7, .5)
        s.interno = B.materiale('interno', '#2d3a2c', .8)
        s.cuoio = B.materiale('cuoio', '#5a3a22', .6)
        s.tela_volo = B.materiale('tela_volo', '#8a7a58', .85)
        s.pelle = B.materiale('pelle', '#c89472', .6)
        s.lente = B.materiale('lente', '#7fa6b4', .12, .2, 1)
        s.cinghia = B.materiale('cinghia', '#b5a479', .8)
        s.vetro = B.vetro()
        s.rosso_luce = B.materiale('luce_rossa', '#ff3b28', .2, luce_propria=1.5)
        s.verde_luce = B.materiale('luce_verde', '#37e07a', .2, luce_propria=1.5)


def motore_radiale(M, y, r, lungo, mat, z=0.0, x=0.0, ogiva=(.22, .45), mat_ogiva=None, flabelli=True, bocca=.80, stringi=.96, cilindri=9):
    """Cofano di un motore stellare: y = labbro anteriore, r = raggio massimo, lungo = lunghezza del cofano.
    ogiva = (raggio, lunghezza) oppure None. Dentro si vedono i cilindri."""
    e = 2.0
    F.fusoliera([(y + .02, r * bocca, z + r * bocca, z - r * bocca, e), (y + .0, r * (bocca + .07), z + r * (bocca + .07), z - r * (bocca + .07), e),
                 (y - .09, r * .95, z + r * .95, z - r * .95, e), (y - .30, r, z + r, z - r, e),
                 (y - lungo * .7, r, z + r, z - r, e), (y - lungo, r * stringi, z + r * stringi, z - r * stringi, e)],
                mat, x0=x, nome='cofano', chiudi=False, passi=40)
    # interno scuro e cilindri
    F.cilindro((x, y - .30, z), (x, y - .34, z), r * .94, M.scuro, nome='fondo_motore')
    F.cilindro((x, y + .0, z), (x, y - .3, z), r * bocca * 1.0, M.scuro, r2=r * .93, nome='gola', tappi=False)
    for i in range(cilindri):
        a = 2 * np.pi * i / cilindri + .2
        c, s = np.cos(a), np.sin(a)
        F.cilindro((x + c * r * .28, y - .2, z + s * r * .28), (x + c * r * .82, y - .2, z + s * r * .82), r * .145, M.acciaio, lati=14, nome='cilindro')
    F.cilindro((x, y - .05, z), (x, y - .3, z), r * .26, M.acciaio, nome='riduttore')
    if flabelli:   # alette di raffreddamento aperte dietro al cofano
        F.fusoliera([(y - lungo + .02, r * stringi * .995, z + r * stringi * .995, z - r * stringi * .995, e),
                     (y - lungo - .16, r * stringi * 1.05, z + r * stringi * 1.05, z - r * stringi * 1.05, e)], mat, x0=x, nome='flabelli', chiudi=False, passi=4)
        F.cilindro((x, y - lungo - .02, z), (x, y - lungo - .14, z), r * stringi * 1.0, M.scuro, r2=r * stringi * .9, nome='sfogo')
    if ogiva:
        fai_ogiva(M, x, y + .03, z, ogiva[0], ogiva[1], mat_ogiva or M.alluminio)


def fai_ogiva(M, x, y, z, r, lungo, mat):
    q = np.linspace(0, 1, 9)
    F.fusoliera([(y + lungo * (1 - t), r * np.sqrt(max(1e-4, 1 - (1 - t) ** 2)), z + r * np.sqrt(max(1e-4, 1 - (1 - t) ** 2)),
                  z - r * np.sqrt(max(1e-4, 1 - (1 - t) ** 2)), 2) for t in q], mat, x0=x, nome='ogiva', passi=20)


def elica_ferma(M, x, y, z, r, pale=3, colore='#2a2c2e', punta='#d8b13a', ang=.5, larga=.13, mat=None):
    """Pale vere, ferme: servono nell'immagine grande per l'hangar, non negli sprite di volo."""
    m = mat or B.materiale('pala', colore, .4, .3)
    p = B.materiale('punta_pala', punta, .5)
    obs = []
    for i in range(pale):
        a = ang + 2 * np.pi * i / pale
        for (r0, r1, mm) in ((.10, .88, m), (.88, 1.0, p)):
            st = []
            for t in np.linspace(r0, r1, 12):
                w = larga * r * (np.sin(np.pi * min(1, t * .9 + .12)) ** .7) * (1 if t < .97 else .6)
                st.append((t * r, w * .5, -w * .5, 0, .10))
            o = F.ala(st, mm, specchia=False, camber=.02, nome='pala')[0]
            o.location = (x, y, z)
            o.rotation_euler = (np.radians(62), 0, 0)     # passo
            o.rotation_mode = 'XYZ'
            from mathutils import Matrix
            o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(-a, 4, 'Y') @ Matrix.Rotation(np.radians(62), 4, 'X')
            obs.append(o)
    F.cilindro((x, y + .05, z), (x, y - .08, z), r * .09, M.acciaio, nome='mozzo')
    return obs


def pilota(M, y, z, x=0.0, casco=None, scala=1.0, schienale=True):
    """Pilota visto dall'alto: casco, occhiali, spalle, cinghie. z = quota della testa."""
    k = scala
    c = casco or M.cuoio
    if schienale:
        F.scatola(x, y - .30 * k, z - .62 * k, .46 * k, .07 * k, .62 * k, M.brunito, .03, nome='schienale')
        F.scatola(x, y - .24 * k, z - .10 * k, .24 * k, .08 * k, .20 * k, M.cuoio, .03, nome='poggiatesta')
    F.sfera(x, y, z, .135 * k, c, (1, 1.1, 1.05), 'casco')
    F.sfera(x, y + .06 * k, z - .03 * k, .11 * k, M.pelle, (1, 1, 1), 'viso')
    for s in (-1, 1):
        F.sfera(x + s * .05 * k, y + .13 * k, z + .03 * k, .045 * k, M.lente, (1, .5, .8), 'occhiali')
        F.sfera(x + s * .19 * k, y - .03 * k, z - .30 * k, .15 * k, M.tela_volo, (1, 1, .8), 'spalla')
        F.cilindro((x + s * .2 * k, y, z - .34 * k), (x + s * .1 * k, y + .36 * k, z - .5 * k), .06 * k, M.tela_volo, nome='braccio')
        F.cilindro((x + s * .09 * k, y - .14 * k, z - .17 * k), (x + s * .09 * k, y + .10 * k, z - .30 * k), .022 * k, M.cinghia, nome='cinghia')
    F.scatola(x, y - .02 * k, z - .55 * k, .36 * k, .24 * k, .32 * k, M.tela_volo, .06, nome='busto')


def abitacolo(M, y0, y1, w, z, x=0.0):
    """Vasca scura appena sopra il dorso della fusoliera, cruscotto davanti."""
    pts = [(x - w * .85, y1), (x + w * .85, y1), (x + w, y1 + (y0 - y1) * .25), (x + w * .95, y0 - .1), (x + w * .7, y0), (x - w * .7, y0), (x - w * .95, y0 - .1), (x - w, y1 + (y0 - y1) * .25)]
    F.prisma(pts, z - .05, z, M.scuro, 0, 'vasca')
    F.scatola(x, y0 - .12, z - .02, w * 1.5, .12, .12, M.brunito, .02, nome='cruscotto')


def tettuccio(M, stazioni, montanti=(), correnti=(), mat_telaio=None, spessore=.03, x0=0.0, z0=0.0, vetro=None):
    """Vetro sagomato con telaio. stazioni come la fusoliera; montanti = y delle centine;
    correnti = angoli in gradi (90 = colmo) dei longheroni."""
    F.fusoliera(stazioni, vetro or M.vetro, x0=x0, z0=z0, nome='vetro', giri=48, passi=50)
    s = np.array(sorted(stazioni, key=lambda q: -q[0]), float)
    t = -s[:, 0]
    c = [PchipInterpolator(t, s[:, k]) for k in range(1, 5)]

    def punto(y, gradi, fuori=.008):
        w, za, zb, e = (float(q(-y)) for q in c)
        a = np.radians(gradi)
        zm, r = (za + zb) / 2, (za - zb) / 2
        return (x0 + np.sign(np.cos(a)) * abs(np.cos(a)) ** (2 / e) * (w + fuori), y, z0 + zm + np.sign(np.sin(a)) * abs(np.sin(a)) ** (2 / e) * (r + fuori))
    m = mat_telaio or M.brunito
    for y in montanti:
        g = np.linspace(-10, 190, 40)
        _nastro([punto(y, a) for a in g], spessore, m)
    y0, y1 = s[0, 0] - .02, s[-1, 0] + .02
    for a in correnti:
        _nastro([punto(y, a) for y in np.linspace(y0, y1, 40)], spessore, m)


def _nastro(pts, r, mat):
    cu = bpy.data.curves.new('telaio', 'CURVE')
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution = '3D', r / 2, 2
    sp = cu.splines.new('POLY')
    sp.points.add(len(pts) - 1)
    for p, q in zip(sp.points, pts):
        p.co = (*q, 1)
    o = bpy.data.objects.new('telaio', cu)
    cu.materials.append(mat)
    bpy.context.collection.objects.link(o)
    return o


def galleggiante(M, x, y0, y1, z, w, h, mat, sostegni=(), z_su=0.0, x_su=None):
    """Scarpone da idrovolante, con gambe verso l'ala o la fusoliera."""
    L = y0 - y1
    F.fusoliera([(y0, .03, z + h * .15, z + h * .05, 2.2), (y0 - L * .06, w * .55, z + h * .38, z - h * .22, 2.4), (y0 - L * .22, w * .95, z + h * .5, z - h * .45, 2.6),
                 (y0 - L * .5, w, z + h * .5, z - h * .5, 2.6), (y0 - L * .8, w * .62, z + h * .46, z - h * .15, 2.4), (y1, .04, z + h * .36, z + h * .24, 2)],
                mat, x0=x, nome='galleggiante')
    xs = x if x_su is None else x_su
    for y in sostegni:
        F.cilindro((x, y, z + h * .3), (xs, y - .05, z_su), .06, mat, nome='gamba')
