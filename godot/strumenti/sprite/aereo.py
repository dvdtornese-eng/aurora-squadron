"""Pezzi comuni agli aerei: motore, ogiva, tettuccio con pilota, eliche, e lo scatto di tutte le pose."""
import bpy
import numpy as np
import forme as F
import banco as B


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
        s.sciarpa = B.materiale('sciarpa', '#e6dfcc', .8)
        s.lente = B.materiale('lente', '#7fa6b4', .12, .2, 1)
        s.cruscotto = B.materiale('cruscotto', '#1b1e20', .9)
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


A_BORDO = True      # falso nell'hangar: gli aerei fermi sono vuoti e si vede il sedile


def scende(prima, M, posto=None):
    """Aereo vuoto: chi e' salito dopo `prima` (gli oggetti che c'erano) non si vede piu', ma conta ancora per le misure di `banco.solo_posto`."""
    for o in set(bpy.context.scene.objects) - prima:
        o.hide_render = True
    if posto:
        sedile(M, *posto)


def sedile(M, y, z, x=0.0, scala=1.0):
    """Il sedile vuoto, con le cinghie slacciate sullo schienale e la cloche. z = quota della testa di chi ci siederebbe."""
    k = scala
    P = lambda dx, dy, dz: (x + dx * k, y + dy * k, z + dz * k)
    F.scatola(*P(0, -.24, -.42), .46 * k, .07 * k, .66 * k, M.brunito, .05, nome='sedile')
    F.scatola(*P(0, -.19, -.40), .38 * k, .06 * k, .58 * k, M.cuoio, .05, nome='sedile')
    F.scatola(*P(0, -.20, -.03), .22 * k, .08 * k, .15 * k, M.cuoio, .05, nome='sedile')
    F.scatola(*P(0, .02, -.40), .40 * k, .42 * k, .10 * k, M.cuoio, .05, nome='sedile')
    for s in (-1, 1):
        F.scatola(*P(s * .22, -.10, -.38), .04 * k, .26 * k, .20 * k, M.brunito, .03, nome='sedile')
        _nastro([P(s * .09, -.20, -.10), P(s * .10, -.145, -.16), P(s * .11, -.145, -.30), P(s * .13, -.06, -.335), P(s * .12, .08, -.335)], .040 * k, M.sciarpa)
    F.cilindro(P(0, .32, -.62), P(0, .30, -.30), .016 * k, M.brunito, nome='cloche')
    F.sfera(*P(0, .30, -.29), .032 * k, M.brunito, (1, 1, 1.3), 'cloche')


def pilota(M, y, z, x=0.0, casco=None, scala=1.0, schienale=True):
    """Il pilota seduto: sotto il vetro liscio si vede tutto, quindi ha proporzioni vere. z = quota della testa."""
    prima = set(bpy.context.scene.objects)
    _persona(M, y, z, x, casco, scala, schienale)
    if not A_BORDO:
        scende(prima, M, (y, z, x, scala))


def _persona(M, y, z, x, casco, scala, schienale):
    k = scala
    c = casco or M.cuoio
    P = lambda dx, dy, dz: (x + dx * k, y + dy * k, z + dz * k)
    if schienale:
        F.scatola(*P(0, -.27, -.62), .46 * k, .07 * k, .62 * k, M.brunito, .03, nome='schienale')
        F.scatola(*P(0, -.22, -.10), .24 * k, .08 * k, .20 * k, M.cuoio, .03, nome='poggiatesta')
    # Busto in un pezzo solo, dai fianchi al collo: quota, mezza larghezza, mezza profondita', avanti
    righe = []
    for q, w, p, av in ((-.64, .15, .13, .02), (-.50, .165, .135, .01), (-.36, .195, .13, 0), (-.26, .215, .115, -.01), (-.20, .205, .10, -.02),
                        (-.155, .14, .085, -.02), (-.12, .075, .07, -.01), (-.05, .06, .06, 0)):
        righe.append([P(w * np.sign(np.cos(a)) * abs(np.cos(a)) ** .85, av + p * np.sin(a), q) for a in np.linspace(0, 2 * np.pi, 28, endpoint=False)])
    F._maglia('busto', *F._griglia(righe), M.tela_volo)
    F.sfera(*P(0, .015, -.125), .10 * k, M.sciarpa, (1.05, .98, .42), 'sciarpa')
    # Testa: viso, casco di cuoio che lo avvolge, cuffie, occhialoni con la loro cinghia
    F.sfera(*P(0, .025, -.03), .10 * k, M.pelle, (.94, 1.08, 1.22), 'viso')
    F.sfera(*P(0, .132, -.045), .022 * k, M.pelle, (.8, 1, 1.3), 'naso')
    F.sfera(*P(0, -.018, .018), .118 * k, c, (.98, 1.10, 1.08), 'casco')
    _nastro([P(.121 * np.cos(a), -.018 + .136 * np.sin(a), .035) for a in np.linspace(0, 2 * np.pi, 40)], .030 * k, M.cinghia)
    for s in (-1, 1):
        F.cilindro(P(s * .100, 0, -.02), P(s * .128, 0, -.02), .040 * k, M.brunito, nome='cuffia')
        F.cilindro(P(s * .044, .095, .035), P(s * .050, .135, .035), .040 * k, M.brunito, nome='occhialone')
        F.sfera(*P(s * .050, .133, .035), .031 * k, M.lente, (1, .45, 1), 'lente')
        # Braccia piegate verso la cloche
        spalla, gomito, mano = P(s * .195, -.01, -.235), P(s * .235, .10, -.44), P(s * .045, .30, -.40)
        F.cilindro(spalla, gomito, .068 * k, M.tela_volo, .055 * k, nome='braccio')
        F.cilindro(gomito, mano, .055 * k, M.tela_volo, .040 * k, nome='avambraccio')
        F.sfera(*spalla, .072 * k, M.tela_volo, nome='spalla')
        F.sfera(*gomito, .056 * k, M.tela_volo, nome='gomito')
        F.sfera(*mano, .046 * k, M.cuoio, (1, 1.1, 1), 'guanto')
        _nastro([P(s * .085, -.10, -.165), P(s * .085, .055, -.19), P(s * .085, .122, -.27), P(s * .06, .138, -.42)], .034 * k, M.cinghia)
    F.cilindro(P(0, .32, -.62), P(0, .30, -.34), .016 * k, M.brunito, nome='cloche')


def abitacolo(M, y0, y1, w, z, x=0.0):
    """Vasca scura e ovale appena sopra il dorso della fusoliera, col bordo di cuoio e il cruscotto davanti. Il vetro non ha telaio: qui si vede tutto."""
    ym, r = (y0 + y1) / 2, (y0 - y1) / 2
    giro = [(x + w * .80 * np.sign(np.cos(q)) * abs(np.cos(q)) ** .7, ym + r * np.sign(np.sin(q)) * abs(np.sin(q)) ** .8) for q in np.linspace(0, 2 * np.pi, 48, endpoint=False)]
    F.prisma(giro, z - .05, z, M.scuro, 0, 'vasca')
    _nastro([(*p, z) for p in giro + giro[:1]], .045, M.cuoio)
    F.sfera(x, y0 - .14, z - .02, w * .62, M.cruscotto, (1, .34, .42), 'cruscotto')


def tettuccio(M, stazioni, x0=0.0, z0=0.0, vetro=None):
    """Una goccia di vetro sola, liscia e sottile: niente telaio, montanti o centine. `stazioni` come la fusoliera."""
    F.fusoliera(stazioni, vetro or M.vetro, x0=x0, z0=z0, nome='vetro', giri=48, passi=50)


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
