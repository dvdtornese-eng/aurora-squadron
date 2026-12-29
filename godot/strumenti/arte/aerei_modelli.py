"""I velivoli: piante e proporzioni storiche (misure in metri dal muso), livree 1942. Tutto a codice, nessun modello esterno."""
from aerei_pezzi import *

NAVY = dict(top='#7f93a0', bot='#d3d8d4', rough=.42)
OD = dict(top='#7d7a45', bot='#aab0ac', rough=.55)

MODELLI = {}


def modello(f):
    MODELLI[f.__name__] = f
    return f


def finish_info(pl, w, units, sc=None, zr=0., h=None, scale=4):
    """w: lato logico; units: apertura in unità logiche"""
    if w <= 34:                       # da piccoli le scrostature fanno rumore: quasi via
        pl.wear = .35
    pl.info.update(w=w, h=h or w, scale=scale, mpu=pl.span / units, sc=sc if sc is not None else pl.length / 2, zr=zr)
    return pl


# ================================================================== alleati
@modello
def wildcat(**kw):
    """Grumman F4F-4: botte corta, ala media con estremità quasi quadre"""
    pl = Plane('wildcat', 11.58, 8.76, **kw)
    lv = NAVY
    K = 1.07
    st = [(1.30, .62, .62, -.64, 0), (1.8, .69, .72, -.82, 0), (2.6, .71, .84, -.96, 0), (2.95, .70, .88, -.97, 0), (3.2, .68, .86, -.96, 0),
          (4.0, .65, .88, -.92, 0), (4.45, .61, 1.02, -.84, .02), (4.8, .57, 1.08, -.76, .04), (5.5, .46, .98, -.58, .08), (6.4, .32, .76, -.34, .12),
          (7.3, .19, .55, -.12, .18), (8.2, .10, .42, .02, .22), (8.6, .05, .36, .10, .24)]
    st = [(a, b * K, c * K, d * K, e, 2.15, 2.2) for a, b, c, d, e in st]
    pl.add(loft('fus', st, cap1=.12),
           fus_paint(lv, rings=(1.75, 2.25, 2.75, 3.3, 3.9, 4.5, 5.1, 5.7, 6.3, 6.9, 7.5), split=-.30,
                     roundel=[(STAR, 5.32, .22, 1.0)], decals=[(dec_text('F-4', '#eef0ea'), 6.42, .26, .40, (-1, 1))],
                     stain=[(1.72, -.52, .13, 1.6, .75)], cockpit=(2.98, 4.42, .40)), (1536, 768))
    cw = cowl(pl, 0, 0, [(1.62, .735), (1.45, .752), (1.1, .752), (.72, .715), (.52, .66), (.43, .585), (.47, .53), (.62, .50), (.95, .49)],
              cowl_paint(lv, .43, 1.62, flaps=(1.32, 18), rings=(.62, .98), split=-.45, lip=(.50, '#59646b')))
    radial_engine(pl, 0, .72, 0, .52)
    ribs = (.85, 1.45, 2.05, 2.65, 3.25, 3.85, 4.45, 5.05)
    g = surface('ala', [(0, 1.74, 4.32), (.7, 1.77, 4.26), (3.2, 1.92, 3.98), (5.79, 2.10, 3.66)], 5.28, z=-.02, dihedral=[(.7, 5)],
                n_tip=3.6, fillet=.28, tc=(.15, .10))

    def ex(T, x, ax):
        T.line((T.c - .30) * T.chord, (ax > 1.2) & (ax < 5.2), .5)
        T.cut(ax - 1.72, (T.c < .98), T.LW * 1.3, .5)                       # cerniera dell'ala ripiegabile
        T.put('#8b1f1c', (np.hypot(x + 5.62, T.c * T.chord - .35) < .055) * 1.)
        T.put('#1f7a3c', (np.hypot(x - 5.62, T.c * T.chord - .35) < .055) * 1.)
    wing_with(pl, g, wing_paint(lv, 5.79, ribs, (.14, .30, .50), ail=(3.35, 5.45), flap=(.85, 3.3), hinge=.78, roundel=[(STAR, 4.02, .47, 1.62, True)],
                                walk=(.72, 1.25), guns=(2.35, 2.62, 3.35), extra=ex, stain=[(.62, .22, .0, .30), (-.62, .22, .0, .30)]), (2048, 768))
    g = surface('piano', [(0, 7.28, 8.52), (2.09, 7.52, 8.34)], 1.72, z=.42, tc=(.11, .08), n_tip=3, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 2.09, (.5, 1.0, 1.5), (.3,), ail=(.16, 1.98), hinge=.58, seed=5), (1024, 384))
    fin(pl, [(0, 6.95, 8.70), (.5, 7.35, 8.72), (1.38, 7.86, 8.56)], 1.02, .42, lv, extra=None, rud=.58)
    canopy(pl, [(2.86, .28, .93, .90), (3.02, .40, 1.14, .88), (3.24, .43, 1.36, .86), (3.7, .44, 1.42, .86), (4.3, .42, 1.40, .90), (4.72, .36, 1.27, 1.0)],
           (2.88, 3.26, 3.62, 4.02, 4.42, 4.70), (62, 118), lv, solid=((4.60, 4.8),))
    pilot(pl, 0, 3.72, .90, 1.05)
    pl.add(tube('mirino', (0, 3.16, .95), (0, 3.16, 1.12), .05), mat=('#15181a', .4, .5))
    for sx in (-1, 1):
        for gx in (2.35, 2.62, 3.35):
            pl.add(tube('arma', (sx * gx, 1.70, .10 + .087 * (gx - .7)), (sx * gx, 2.0, .10 + .087 * (gx - .7)), .035), mat=('#17191a', .4, .7))
            pl.guns.append((sx * gx, 1.70, 0))
        stub(pl, sx * .52, 1.62, -.52, sx, .20, .07)
    mast(pl, (0, 3.02, 1.1), (0, 2.96, 1.75), .022)
    pl.add(tube('filo', (0, 2.96, 1.73), (0, 8.0, 1.62), .007), mat=('#2b2b2b', .6, 0))
    pl.add(tube('pitot', (-5.2, 2.05, .38), (-5.2, 1.62, .38), .02), mat=('#9aa3a6', .3, .8))
    spinner(pl, 0, 0, [(.02, .02), (.05, .10), (.18, .13), (.42, .15), (.7, .20)], '#8d9496', .35, .7)
    blade_set(pl, 0, .20, 0, 1.49, 3, .35, 'us')
    pl.props = [(0, .20, 0, 1.49)]
    return finish_info(pl, 52, 45.5, sc=4.42, zr=.15)


# ================================================================== Giappone
def zero(name, w, units, lv, kind='21', bands=(), tail=None, cowlc='#24272b', code='AI-155', lead=False, hino_side=True, spin='#8f9698', extra=None, **kw):
    """Mitsubishi A6M: 21 (apertura 12 m, estremità tonde), 32 (11 m, estremità tagliate), 52 (11 m, tonde, scarichi singoli)"""
    b = {'21': 6.0, '32': 5.5, '52': 5.5}[kind]
    pl = Plane(name, b * 2, 9.06, **kw)
    K = kw.pop('K', 1.16) if 'K' in kw else 1.16
    st = [(1.25, .55, .56, -.56, 0), (1.9, .56, .60, -.64, 0), (2.6, .55, .66, -.68, 0), (3.0, .54, .66, -.68, 0), (3.6, .52, .64, -.66, 0), (4.4, .47, .66, -.60, .02),
          (5.2, .40, .66, -.50, .04), (6.2, .29, .56, -.34, .08), (7.2, .18, .42, -.18, .10), (8.2, .10, .30, -.04, .12), (9.02, .03, .20, .08, .14)]
    st = [(a, x * K, c * K, d * K, e, 2.1, 2.2) for a, x, c, d, e in st]
    dec = [(HINO_W if lv.get('ringed') else HINO, 6.15, .12, .86)] if hino_side else None
    pl.add(loft('fus', st, cap1=.10),
           fus_paint(lv, rings=(1.7, 2.2, 2.7, 3.3, 3.9, 4.5, 5.1, 5.7, 6.3, 6.9, 7.5, 8.1), split=lv.get('split', -.25), roundel=dec, bands=bands,
                     stain=[(1.75, -.40, .12, 1.8, .7)], cockpit=(2.98, 4.9, .36), anti=(1.2, 2.95, .34)), (1536, 768))
    cowl(pl, 0, 0, [(1.42, .665), (1.25, .685), (.95, .69), (.66, .67), (.47, .61), (.38, .54), (.42, .48), (.55, .45), (.9, .44)],
         cowl_paint(lv, .38, 1.42, col=cowlc, flaps=(1.20, 16), rings=(.85,), wear=1.1))
    radial_engine(pl, 0, .62, 0, .43, n=7)
    ribs = (.9, 1.5, 2.1, 2.7, 3.3, 3.9, 4.5, 5.1)
    tipn, tip0 = {'21': (2.15, 5.0), '32': (6., 5.28), '52': (2.1, 4.6)}[kind]
    g = surface('ala', [(0, 1.72, 4.30), (.6, 1.74, 4.24), (3.0, 1.90, 3.92), (b, 2.12, 3.50)], tip0, z=-.30, dihedral=[(.5, 6)], n_tip=tipn, fillet=.40,
                tc=(.15, .10), m_tip=.36)

    def ex(T, x, ax):
        T.line((T.c - .30) * T.chord, (ax > .8) & (ax < b * .9), .5)
        if extra:
            extra(T, x, ax)
    hx = b * .665
    im = HINO_W if lv.get('ringed') else HINO
    wing_with(pl, g, wing_paint(lv, b, ribs, (.14, .30, .52), ail=(b * .52, b * .93), flap=(.75, b * .50), hinge=.79,
                                roundel=[(im, hx, .47, lv.get('hd', 1.55), True)], walk=None, guns=(2.15,), extra=ex,
                                lead=('#d9a520', .75, b * .56, .075) if lead else None, wear=lv.get('wear', 1.),
                                stain=[(.55, .26, .0, .55), (-.55, .26, .0, .55)], tip=lv.get('tip')), (2048, 768))
    g = surface('piano', [(0, 7.32, 8.62), (.5, 7.45, 8.60), (2.28, 7.90, 8.42)], 1.70, z=.17, tc=(.10, .08), n_tip=2.1, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 2.28, (.55, 1.1, 1.65), (.3,), ail=(.2, 2.15), hinge=.60, seed=5), (1024, 384))

    def fx(T):
        if tail:
            tail(T)
        for sgn in (-1, 1):
            T.decal(dec_text(code, lv.get('codec', '#b4201d')), sgn * (7.95 - T.S), -(T.Z - .95), .26, (T.up * -sgn > 0) * 1., wear=.2)
    fin(pl, [(0, 7.0, 8.95), (.35, 7.30, 8.95), (1.45, 8.02, 8.72)], .72, .24, lv, rud=.60, extra=fx, n_tip=2.1)
    canopy(pl, [(2.80, .28, .78, .74), (3.02, .42, 1.04, .72), (3.3, .47, 1.24, .71), (3.8, .48, 1.30, .71), (4.4, .43, 1.21, .72), (5.0, .32, .96, .73), (5.3, .18, .78, .74)],
           (2.86, 3.30, 3.58, 3.86, 4.16, 4.48, 4.82, 5.22), (58, 122), lv, fw=.05, fcol=lv.get('frame'))
    pilot(pl, 0, 3.62, .66, 1.05, 'jp')
    for sx in (-1, 1):
        zz = -.30 + .105 * 1.6
        pl.add(tube('arma', (sx * 2.15, 1.48, zz), (sx * 2.15, 1.95, zz), .04), mat=('#17191a', .4, .7))
        pl.guns.append((sx * 2.15, 1.48, 0))
        if kind == '52':
            for i, a in enumerate((-.42, -.16, .12)):
                stub(pl, sx * .58 * math.cos(a), 1.42 + .06 * i, .62 * math.sin(a), sx, .30, .055)
        else:
            stub(pl, sx * .44, 1.40, -.42, sx, .26, .07)
    mast(pl, (0, 4.05, 1.18), (0, 3.98, 1.72), .02)
    pl.add(tube('pitot', (-b * .82, 2.05, .16), (-b * .82, 1.60, .16), .02), mat=('#9aa3a6', .3, .8))
    spinner(pl, 0, 0, [(.0, .01), (.03, .08), (.12, .16), (.28, .225), (.46, .25), (.62, .25)], spin, .3, .6)
    blade_set(pl, 0, .34, 0, 1.45, 3, .35, 'jp')
    pl.props = [(0, .34, 0, 1.45)]
    return finish_info(pl, w, units, sc=4.53)


AME = dict(top='#97a18f', bot='#c4c9bf', rough=.40, split=-.6, hd=1.75)


@modello
def raptor(**kw):
    """A6M2 mod. 21 da portaerei, grigio-verde chiaro"""
    def tail(T):
        T.put('#c42a22', (T.q > .98) * (T.q < 1.10) * 1.)
        T.put('#c42a22', (T.q > .28) * (T.q < .40) * 1. * 0)
    return zero('raptor', 34, 31, AME, '21', bands=((6.86, 7.08, '#c42a22'),), tail=tail, **kw)


GREY = dict(top='#8d979c', bot='#b9bfc0', rough=.42, split=-.6, hd=1.75, codec='#22262a')
GREEN = dict(top='#3f5e4b', rim=.55, bot='#a9b0ab', rough=.50, split=-.30, hd=1.75, ringed=True, codec='#e6c23a')


@modello
def wasp(**kw):
    """A6M3 mod. 32, grigio cenere, estremità tagliate"""
    return zero('wasp', 26, 24, GREY, '32', bands=((6.80, 7.15, '#e9e9e2'),), code='X-183', K=1.24, **kw)


@modello
def reaper(**kw):
    """A6M5 mod. 52, verde scuro, bordo d'attacco giallo"""
    return zero('reaper', 28, 25.6, GREEN, '52', cowlc='#23282c', code='61-121', lead=True, spin='#6e4a37', K=1.22, **kw)


@modello
def reaper_ace(**kw):
    """Asso: Zero notturno con insegne personali"""
    lv = dict(top='#33454b', frame='#93a7aa', rim=.5, bot='#8f999b', rough=.36, split=-.45, hd=1.62, ringed=True, codec='#f1efe6', wear=1.25, tip=('#e9e6da', 5.02))

    def ex(T, x, ax):
        # freccia bianca e gialla dietro la coccarda, lungo la corda
        up = (T.up > 0) * 1.
        d = np.abs(ax - (1.72 + (T.c - .1) * .55))
        T.put('#e9e6da', (1 - ss(.10, .13, d)) * up * (T.c > .075))
        d = np.abs(ax - (2.02 + (T.c - .1) * .55))
        T.put('#b8130f', (1 - ss(.055, .08, d)) * up * (T.c > .075))

    def tail(T):
        T.put('#e9e6da', (T.q > .30) * 1. * (T.q < 1.60))
        z = np.abs(((T.S * 1.9 + .0) % 1) - .5) * 2                       # saetta rossa
        T.put('#b8130f', 1 - ss(.10, .13, np.abs(T.q - .56 - .22 * z)))
        for i in range(8):                                               # vittorie
            cx, cz = 8.02 + (i % 4) * .20, 1.02 + .20 * (i // 4)
            T.put('#1d2629', 1 - ss(.055, .07, np.hypot(T.S - cx, T.q - cz)))
    pl = zero('reaper_ace', 120, 110, lv, '52', cowlc='#a5160f', bands=((5.22, 5.36, '#e9e6da'), (6.92, 7.10, '#e9e6da'), (7.18, 7.36, '#b8130f')), code=' ', lead=True, tail=tail,
              spin='#b01a12', extra=ex, K=1.14, **kw)
    pl.info['scale'] = 3
    return pl


# ---------------------------------------------------------------- caccia alleati
def usaaf_num(t):
    return dec_text(t, '#e9b92c')


@modello
def warhawk(**kw):
    """Curtiss P-40E: muso lungo e stretto con la presa sotto, bocca di squalo"""
    pl = Plane('warhawk', 11.38, 9.66, **kw)

    def camo(x, s, z, T):
        m = ss(.10, .30, noise(x, s, 2.4, 77, 3))
        return [('#5b623c', m * .8)]
    lv = dict(top='#837f55', bot='#adb3b0', rough=.55, camo=camo)
    K = 1.08
    st = [(.66, .375, .375, -.42, 0), (1.0, .43, .45, -.64, -.05), (1.6, .47, .53, -.80, -.10), (2.4, .50, .59, -.78, -.08), (3.2, .53, .64, -.74, -.04), (3.9, .54, .68, -.74, 0), (4.6, .53, .72, -.72, 0),
          (5.15, .49, .90, -.66, 0), (5.9, .43, .86, -.55, .04), (6.8, .32, .72, -.37, .10), (7.8, .19, .55, -.14, .16), (8.7, .09, .44, .05, .22), (9.2, .03, .38, .16, .26)]
    st = [(a, b * K, c * K, d * K, e, 2.2, 2.2) for a, b, c, d, e in st]
    # bocca di squalo
    im = Image.new('RGBA', (1200, 640), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    up = [(20, 250), (300, 160), (620, 150), (900, 230), (1180, 420)]
    lo = [(1180, 420), (900, 520), (600, 600), (280, 590), (20, 520)]
    d.polygon(up + lo, fill='#a3170f', outline='#161412', width=16)
    nU, nL = 9, 8
    ip = lambda P, u: (np.interp(u, np.linspace(0, 1, len(P)), [q[0] for q in P]), np.interp(u, np.linspace(0, 1, len(P)), [q[1] for q in P]))
    for i in range(nU):
        a, b = ip(up, i / nU), ip(up, (i + 1) / nU)
        d.polygon([a, b, ((a[0] + b[0]) / 2 + 10, max(a[1], b[1]) + 125 * (1 - i / nU * .55))], fill='#f4f1e6')
    for i in range(nL):
        a, b = ip(lo[::-1], i / nL), ip(lo[::-1], (i + 1) / nL)
        d.polygon([a, b, ((a[0] + b[0]) / 2 + 10, min(a[1], b[1]) - 115 * (1 - i / nL * .55))], fill='#f4f1e6')
    d.line(up, fill='#161412', width=20)
    d.line(lo, fill='#161412', width=20)

    def ex(T):
        for sgn in (-1, 1):
            on = (np.sign(T.X) == sgn) * 1.
            T.decal(im if True else im, (T.S - 1.52), -(T.Z + .13), .98, on, wear=.1)
            r = np.hypot(T.S - 1.62, (T.Z - .335) * 1.25)
            T.put('#f4f1e6', (1 - ss(.115, .135, r)) * on)
            T.put('#a3170f', (1 - ss(.075, .09, r)) * on)
            T.put('#14110f', (1 - ss(.040, .055, np.hypot(T.S - 1.60, T.Z - .33))) * on)
    pl.add(loft('fus', st, cap1=.12),
           fus_paint(lv, rings=(1.1, 1.75, 2.4, 3.1, 3.9, 4.6, 5.3, 6.0, 6.7, 7.4, 8.1), split=-.42, soft=.05, roundel=[(STAR, 6.35, .16, .92)], bands=((7.25, 7.62, '#e6e4d8'),),
                     decals=[(dec_text('48', '#e6e4d8'), 5.40, .16, .50, (-1, 1))], stain=[(1.6, .20, .13, 1.6, .85)], cockpit=(3.35, 4.9, .38), extra=ex, anti=(.8, 3.3, .24)), (1536, 768))
    chin = [(.86, .27, -.20, -.72, -.45, 3, 2.4), (1.3, .33, -.10, -.88, -.45, 3, 2.4), (2.0, .34, -.1, -.88, -.45, 3, 2.4), (2.7, .20, -.2, -.70, -.45, 2, 2)]
    pl.add(loft('presa', chin, nu=50, nv=41, cap0=.10), fus_paint(lv, rings=(2.05,), split=.2, seed=3), (256, 256))
    pl.add(blob('bocca', (0, .87, -.47), (.21, .06, .19)), mat=('#0b0b0b', .9, 0))
    pl.add(loft('presa_c', [(1.05, .10, .60, .40, .46, 2.4, 2), (1.5, .12, .69, .45, .5, 2.4, 2), (2.6, .08, .66, .5, .54, 2, 2)], nu=30, nv=25, cap0=.08), mat=('#77713f', .55, 0))
    pl.add(blob('presa_b', (0, 1.045, .52), (.07, .02, .05)), mat=('#0b0b0b', .9, 0))
    b = 5.69
    g = surface('ala', [(0, 2.52, 5.36), (1.5, 2.60, 5.16), (3.8, 2.95, 4.74), (b, 3.32, 4.28)], 4.75, z=-.50, dihedral=[(.5, 6)], n_tip=2.1, fillet=.42, tc=(.15, .09))

    def wx(T, x, ax):
        T.put('#e6e4d8', 0 * ax)
    wing_with(pl, g, wing_paint(lv, b, (.95, 1.5, 2.1, 2.7, 3.3, 3.9, 4.5), (.14, .30, .52), ail=(3.2, 5.05), flap=(.6, 3.1), hinge=.78, roundel=[(STAR, 4.05, .47, 1.48, True)], walk=(.60, 1.05),
                                guns=(2.05, 2.32, 2.59), extra=wx, stain=[(.60, .24, .0, .6), (-.60, .24, .0, .6)]), (2048, 768))
    for sx in (-1, 1):
        f = fus_paint(lv, angs=(90,), split=-.2, seed=8)
        f.x0 = sx * 1.32
        z = -.42
        pl.add(loft('carrello', [(2.30, .13, z + .10, z - .16, z), (2.7, .22, z + .20, z - .26, z), (3.3, .21, z + .21, z - .24, z), (4.2, .05, z + .12, z - .1, z)], x0=sx * 1.32, cap0=.2, nu=40, nv=29), f, (128, 128))
        for gx in (2.05, 2.32, 2.59):
            zz = -.42 + .105 * (gx - .5)
            pl.add(tube('arma', (sx * gx, 2.36, zz), (sx * gx, 2.9, zz), .034), mat=('#17191a', .4, .7))
            pl.guns.append((sx * gx, 2.36, 0))
        for i in range(6):
            stub(pl, sx * .455, 1.42 + i * .17, .20, sx, .13, .05)
    g = surface('piano', [(0, 7.80, 9.18), (1.95, 8.22, 8.98)], 1.25, z=.34, tc=(.11, .08), n_tip=2.2, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 1.95, (.5, 1.0, 1.5), (.3,), ail=(.16, 1.85), hinge=.56, seed=5), (1024, 384))
    fin(pl, [(0, 7.7, 9.62), (.5, 8.12, 9.66), (1.42, 8.72, 9.42)], .72, .42, lv, rud=.55, n_tip=2.1,
        extra=lambda T: [T.decal(usaaf_num('48'), s * (8.6 - T.S), -(T.Z - 1.05), .3, (T.up * -s > 0) * 1.) for s in (-1, 1)])
    canopy(pl, [(3.22, .27, .76, .70), (3.48, .41, 1.02, .69), (3.82, .46, 1.24, .69), (4.5, .46, 1.27, .72), (4.95, .42, 1.16, .80), (5.7, .33, .98, .84)], (3.25, 3.84, 4.14, 4.52, 4.94, 5.66), (60, 120), lv,
           solid=((4.90, 5.02), (5.5, 5.8)), fw=.055)
    pilot(pl, 0, 4.25, .74, 1.02)
    mast(pl, (0, 5.75, .85), (0, 5.82, 1.45), .02)
    pl.add(tube('pitot', (-5.0, 3.4, .0), (-5.0, 2.85, .0), .02), mat=('#9aa3a6', .3, .8))
    spinner(pl, 0, 0, [(.0, .01), (.03, .09), (.12, .20), (.30, .315), (.52, .385), (.70, .41)], '#a3170f', .35, .0)
    blade_set(pl, 0, .42, 0, 1.68, 3, .35, 'us')
    pl.props = [(0, .42, 0, 1.68)]
    return finish_info(pl, 52, 45.5, sc=4.83, zr=.05)


@modello
def airacobra(**kw):
    """Bell P-39D: muso sottile, motore dietro al pilota, portiere da automobile, cannone nell'ogiva"""
    pl = Plane('airacobra', 10.36, 9.2, **kw)

    def camo(x, s, z, T):
        return [('#5a6b43', ss(.05, .25, noise(x, s, 2.0, 58, 3)) * .5)]
    lv = dict(top='#76805a', bot='#adb3b0', rough=.55, camo=camo)
    K = 1.10
    st = [(.70, .335, .335, -.345, 0), (1.3, .39, .42, -.47, 0), (2.2, .45, .51, -.58, 0), (2.9, .48, .57, -.65, 0), (3.6, .50, .62, -.68, 0), (4.6, .50, .68, -.66, 0), (5.2, .47, .88, -.60, 0), (6.2, .38, .78, -.46, .04),
          (7.2, .26, .60, -.28, .08), (8.2, .13, .44, -.06, .16), (8.78, .04, .35, .10, .22)]
    st = [(a, b * K, c * K, d * K, e, 2.15, 2.3) for a, b, c, d, e in st]

    def ex(T):
        for sgn in (-1, 1):                              # porta da automobile
            r = np.maximum(np.abs(T.S - 3.78) - .34, np.abs(T.Z - .18) - .46)
            T.cut(np.abs(r), (T.NZ > -.6) & (T.Z < .62), T.LW * 1.2, .55)
            T.put('#101112', np.exp(-((T.X - sgn * .15) / .035) ** 2) * (T.S > .95) * (T.S < 1.75) * (T.NZ > 0) * .9)
    pl.add(loft('fus', st, cap1=.12),
           fus_paint(lv, rings=(.95, 1.5, 2.1, 2.75, 3.4, 4.2, 4.9, 5.6, 6.3, 7.0, 7.7), split=-.42, soft=.05, roundel=[(STAR, 6.45, .12, .84)], bands=((7.28, 7.60, '#e2b32c'),), anti=(.72, 2.75, .30),
                     decals=[(dec_text('16', '#e2b32c'), 5.45, .02, .5, (-1, 1))], stain=[(5.15, .34, .12, 1.7, .85)], cockpit=(2.85, 4.75, .40), extra=ex), (1536, 768))
    pl.add(loft('presa', [(5.02, .13, 1.12, .80, .92, 2.5, 2), (5.3, .15, 1.17, .8, .92, 2.5, 2), (6.3, .05, .92, .7, .8, 2, 2)], nu=30, nv=25, cap0=.08), mat=('#626c4a', .55, 0))
    pl.add(blob('presa_b', (0, 5.02, 1.0), (.10, .02, .09)), mat=('#0b0b0b', .9, 0))
    b = 5.18
    g = surface('ala', [(0, 2.88, 5.46), (1.3, 3.00, 5.24), (3.4, 3.30, 4.80), (b, 3.58, 4.42)], 4.55, z=-.48, dihedral=[(.4, 5)], n_tip=2.4, fillet=.36, tc=(.15, .09))
    wing_with(pl, g, wing_paint(lv, b, (.95, 1.5, 2.1, 2.7, 3.3, 3.9, 4.5), (.14, .30, .52), ail=(3.05, 4.7), flap=(.6, 2.95), hinge=.78, roundel=[(STAR, 3.72, .47, 1.42, True)], walk=(.60, 1.05),
                                guns=(2.0, 2.3), stain=[(.60, .22, .3, .45), (-.60, .22, .3, .45)]), (2048, 768))
    for sx in (-1, 1):
        for gx in (2.0, 2.3):
            zz = -.42 + .0875 * (gx - .4)
            pl.add(tube('arma', (sx * gx, 2.62, zz), (sx * gx, 3.2, zz), .034), mat=('#17191a', .4, .7))
            pl.guns.append((sx * gx, 2.62, 0))
        pl.add(tube('arma', (sx * .15, .92, .33), (sx * .15, 1.6, .45), .035), mat=('#17191a', .4, .7))
        for i in range(6):
            stub(pl, sx * .47, 4.95 + i * .13, .36, sx, .11, .045)
        pl.add(blob('presa_ala', (sx * .78, 2.98, -.44), (.17, .05, .085)), mat=('#0c0d0d', .9, 0))
    g = surface('piano', [(0, 7.62, 8.92), (1.98, 8.05, 8.72)], 1.25, z=.30, tc=(.11, .08), n_tip=2.2, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 1.98, (.5, 1.0, 1.5), (.3,), ail=(.16, 1.85), hinge=.56, seed=5), (1024, 384))
    fin(pl, [(0, 7.35, 9.15), (.5, 7.85, 9.2), (1.38, 8.42, 9.0)], .72, .36, lv, rud=.58, n_tip=2.2,
        extra=lambda T: [T.decal(usaaf_num('41-16'), s * (8.35 - T.S), -(T.Z - .95), .24, (T.up * -s > 0) * 1.) for s in (-1, 1)])
    canopy(pl, [(2.62, .27, .68, .62), (2.92, .42, .98, .63), (3.3, .48, 1.24, .65), (3.9, .49, 1.30, .68), (4.5, .47, 1.24, .74), (5.15, .37, 1.05, .84)], (2.66, 3.34, 4.18, 4.74, 5.12), (90,), lv, fw=.075, solid=((5.0, 5.3),))
    pilot(pl, 0, 3.75, .72, 1.02)
    mast(pl, (0, 6.35, .80), (0, 6.42, 1.35), .02)
    spinner(pl, 0, 0, [(.0, .06), (.02, .10), (.12, .17), (.32, .27), (.55, .345), (.74, .375)], '#e2b32c', .35, .0)
    pl.add(tube('cannone', (0, -.22, 0), (0, .1, 0), .055, .065), mat=('#17191a', .35, .8))
    blade_set(pl, 0, .46, 0, 1.58, 3, .35, 'us')
    pl.guns.insert(0, (0, -.22, 0))
    pl.props = [(0, .46, 0, 1.58)]
    return finish_info(pl, 52, 44.0, sc=4.55, zr=.05)


@modello
def lightning(**kw):
    """Lockheed P-38F: due travi di coda, gondola centrale, turbocompressori in vista"""
    pl = Plane('lightning', 15.85, 11.53, **kw)

    def camo(x, s, z, T):
        return [('#646a46', ss(.05, .3, noise(x, s, 3., 44, 3)) * .5)]
    lv = dict(top='#7f7f56', bot='#adb3b0', rough=.52, camo=camo)
    B = 2.44
    st = [(0, .36, .32, -.36, 0), (1.0, .48, .42, -.48, 0), (2.0, .56, .50, -.56, 0), (3.0, .60, .54, -.58, 0), (4.0, .56, .54, -.50, 0), (5.0, .40, .40, -.32, 0), (5.95, .06, .16, -.02, .05)]

    def ex(T):
        T.put('#24282b', ss(.02, .0, T.S - .0) * 0)
        for x in (-.24, -.09, .09, .24):
            T.put('#101112', np.exp(-((T.X - x) / .03) ** 2) * (T.S > .45) * (T.S < .85) * (T.NZ > .2) * .85)
    pl.add(loft('fus', st, cap0=1.15, cap1=.2), fus_paint(lv, rings=(.9, 1.5, 2.1, 2.7, 3.4, 4.1, 4.8), split=-.42, soft=.05, cockpit=(2.35, 4.2, .40), anti=(.6, 2.25, .26), extra=ex,
                                                         decals=[(dec_text('24', '#e6e4d8'), 1.55, .02, .42, (-1, 1))]), (1024, 512))
    for x in (-.24, -.09, .09, .24):
        zz = .13 if abs(x) < .1 else -.02
        pl.add(tube('arma', (x, -.10 - (.12 if abs(x) < .1 else 0), zz), (x, .5, zz), .035), mat=('#17191a', .35, .8))
        pl.guns.append((x, -.12, 0))
    for sx in (-1, 1):
        x = sx * B
        bm = [(1.68, .40, .40, -.44, 0), (2.4, .49, .50, -.60, 0), (3.4, .51, .52, -.62, 0), (4.6, .47, .52, -.52, 0), (5.6, .41, .46, -.44, 0), (7.0, .34, .36, -.35, 0), (8.5, .25, .29, -.25, 0), (10.0, .17, .22, -.16, .02), (11.3, .06, .14, -.04, .05)]
        f = fus_paint(lv, rings=(2.1, 2.8, 3.5, 4.4, 5.8, 6.6, 7.8, 8.8, 9.6), split=-.42, soft=.05, seed=20 + sx, roundel=[(STAR, 9.2, .02, .42)], bands=((9.62, 9.98, '#e6e4d8'),), anti=(1.7, 3.0, .0) if False else None,
                      stain=[(5.5, .30, .30, 2.2, .5)])
        f.x0 = x
        pl.add(loft('trave', bm, x0=x, nu=130, nv=49, cap1=.15), f, (1536, 384))
        pl.add(tube('turbo', (x, 5.02, .30), (x, 5.02, .56), .33, .30, nv=28), mat=('#3d3a37', .45, .8))
        pl.add(tube('turbo2', (x, 5.02, .50), (x, 5.02, .60), .19, .17, nv=24), mat=('#8a5a3c', .4, .85))
        pl.add(blob('turbo3', (x, 5.02, .60), (.08, .08, .04)), mat=('#1a1817', .5, .6))
        for q in (-1, 1):
            rx = x + q * .36
            g = [(6.45, .17, .20, -.26, -.03), (6.8, .22, .25, -.32, -.03), (7.7, .20, .22, -.28, -.03), (8.5, .05, .1, -.1, 0)]
            f2 = fus_paint(lv, rings=(7.6,), split=-.3, seed=33)
            f2.x0 = rx
            pl.add(loft('radiatore', g, x0=rx, nu=36, nv=29, cap0=.08), f2, (128, 128))
            pl.add(blob('radiatore_b', (rx + q * .02, 6.47, -.03), (.13, .03, .18)), mat=('#0c0d0d', .9, 0))
            stub(pl, x + q * .40, 3.3, .22, q, .2, .06)
        pl.exh = [(-B, 5.02, .6), (B, 5.02, .6)]
        pl.add(blob('mento', (x, 1.88, -.40), (.26, .10, .12)), mat=('#0c0d0d', .9, 0))
        spinner(pl, x, 0, [(.98, .01), (1.01, .09), (1.10, .20), (1.28, .32), (1.50, .39), (1.72, .42)], '#e2b32c', .35, 0)
        blade_set(pl, x, 1.45, 0, 1.76, 3, .4 * sx + .3, 'us')
        # derive ovali, sopra e sotto
        fe = (lambda T, s=sx: [T.decal(usaaf_num('24'), k * (10.95 - T.S), -(T.Z - .62), .34, (T.up * -k > 0) * 1.) for k in (-1, 1)])
        fin(pl, [(0, 9.95, 11.5), (.45, 10.12, 11.53), (1.35, 10.62, 11.28)], .35, .08, lv, x0=x, rud=.60, n_tip=2., extra=fe, tex=(256, 256))
        g = fin(pl, [(0, 9.95, 11.5), (.3, 10.15, 11.5), (.75, 10.6, 11.2)], .1, .08, lv, x0=x, rud=.60, n_tip=2., tex=(256, 256))
        g.pos[..., 2] = .16 - g.pos[..., 2]
        g.flip = not g.flip
    pl.exh = [(-B, 5.02, .6), (B, 5.02, .6)]
    b = 7.925
    g = surface('ala', [(0, 2.92, 6.05), (B, 3.10, 5.74), (5.5, 3.55, 5.02), (b, 3.88, 4.72)], 7.05, z=-.06, dihedral=[(B, 5.6)], n_tip=2.15, fillet=.25, tc=(.16, .10))
    wing_with(pl, g, wing_paint(lv, b, (1.0, 1.75, 3.2, 3.9, 4.6, 5.3, 6.0, 6.7), (.14, .32, .55), ail=(4.75, 7.2), flap=(3.05, 4.65), hinge=.77, roundel=[(STAR, 5.62, .47, 1.30, True)],
                                stain=[(B, .55, .55, .5), (-B, .55, .55, .5)]), (2048, 768))
    g = surface('piano', [(0, 10.06, 11.34), (3.3, 10.12, 11.28)], 2.72, z=.14, tc=(.11, .10), n_tip=2.0, nx=101, nc=18)
    wing_with(pl, g, wing_paint(lv, 3.3, (.8, 1.6), (.3,), ail=(.05, 2.25), hinge=.62, seed=5), (1024, 256))
    canopy(pl, [(2.12, .30, .56, .48), (2.42, .47, .86, .48), (2.85, .52, 1.10, .48), (3.5, .50, 1.12, .50), (4.15, .40, .90, .50), (4.7, .20, .58, .48)], (2.15, 2.86, 3.2, 3.62, 4.0, 4.6), (62, 118), lv, fw=.07)
    pilot(pl, 0, 3.25, .55, 1.1)
    pl.props = [(-B, 1.45, 0, 1.76), (B, 1.45, 0, 1.76)]
    return finish_info(pl, 52, 48.5, sc=5.70, zr=.0)


@modello
def dauntless(**kw):
    """Douglas SBD-3: ala a tre pezzi, freni di picchiata forati, mitragliere dietro"""
    pl = Plane('dauntless', 12.66, 10.09, **kw)
    lv = dict(top='#6d8798', bot='#d0d6d3', rough=.44)
    K = 1.06
    st = [(1.55, .66, .68, -.70, 0), (2.4, .69, .76, -.84, 0), (3.0, .68, .82, -.88, 0), (3.6, .67, .82, -.86, 0), (5.0, .61, .81, -.76, 0), (6.2, .51, .78, -.60, .03), (6.6, .46, .82, -.54, .05),
          (7.4, .35, .72, -.38, .1), (8.6, .20, .55, -.14, .16), (9.6, .09, .42, .03, .22), (9.98, .03, .36, .12, .24)]
    st = [(a, b * K, c * K, d * K, e, 2.15, 2.2) for a, b, c, d, e in st]
    pl.add(loft('fus', st, cap1=.12), fus_paint(lv, rings=(1.95, 2.5, 3.1, 3.8, 4.5, 5.2, 5.9, 6.6, 7.3, 8.0, 8.7), split=-.30, roundel=[(STAR, 7.05, .12, .92)],
                                               decals=[(dec_text('B-1', '#eef0ea'), 5.95, .20, .44, (-1, 1))], stain=[(1.75, -.42, .15, 1.8, .8)], cockpit=(3.15, 6.3, .42)), (1536, 768))
    cowl(pl, 0, 0, [(1.72, .73), (1.5, .755), (1.1, .76), (.72, .725), (.52, .665), (.43, .59), (.47, .53), (.62, .50), (.95, .49)],
         cowl_paint(lv, .43, 1.72, flaps=(1.40, 18), rings=(.70, 1.05), split=-.45, lip=(.51, '#59646b')))
    radial_engine(pl, 0, .72, 0, .52)
    b = 6.33
    g = surface('ala', [(0, 1.92, 4.98), (1.9, 1.96, 4.92), (4.2, 2.40, 4.36), (b, 2.86, 3.86)], 5.55, z=-.52, dihedral=[(1.95, 8)], n_tip=2.35, fillet=.25, tc=(.15, .10))

    def ex(T, x, ax):
        inn = (ax > .72) & (ax < 4.02) & (T.c > .775)
        gx, gy = ax / .20, (T.c - .775) * T.chord / .19
        r = np.hypot((gx % 1) - .5, (gy % 1) - .5)
        T.put('#1f2a31', (1 - ss(.24, .34, r)) * inn * (T.c < .97), .8)                    # freni forati
        for sx in (4.55, 4.95, 5.35):
            T.put('#1f2a31', (np.abs(ax - sx) < .13) * (np.abs((T.c - .13) * T.chord) < .035) * 1.)   # fessure
        T.cut(ax - 1.95, None, T.LW * 1.2, .5)
    wing_with(pl, g, wing_paint(lv, b, (.9, 1.95, 2.6, 3.2, 3.8, 4.4, 5.0, 5.6), (.14, .30, .52), ail=(4.12, 6.0), flap=(.70, 4.02), hinge=.77, roundel=[(STAR, 4.72, .46, 1.60, True)], walk=(.72, 1.25), extra=ex,
                                stain=[(.66, .24, .0, .45), (-.66, .24, .0, .45)]), (2048, 768))
    g = surface('piano', [(0, 7.95, 9.80), (2.86, 8.50, 9.50)], 2.05, z=.44, tc=(.11, .08), n_tip=2.2, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 2.86, (.6, 1.2, 1.8, 2.3), (.3,), ail=(.16, 2.7), hinge=.58, seed=5), (1024, 384))
    fin(pl, [(0, 7.35, 10.02), (.5, 8.0, 10.06), (1.6, 8.85, 9.88)], .85, .46, lv, rud=.60, n_tip=2.1)
    canopy(pl, [(2.85, .32, .96, .90), (3.12, .46, 1.20, .88), (3.45, .50, 1.44, .87), (4.3, .51, 1.49, .86), (5.2, .49, 1.44, .85), (5.75, .46, 1.34, .85)], (2.88, 3.46, 3.82, 4.20, 4.60, 5.0, 5.36, 5.72), (60, 120), lv, fw=.06)
    pilot(pl, 0, 3.85, .92, 1.02)
    pilot(pl, 0, 5.95, .86, 1.0, gunner=True)
    pl.add(tube('anello', (0, 6.28, .84), (0, 6.28, .90), .42, .42, nv=28), mat=('#3b4247', .5, .3))
    for q in (-1, 1):
        pl.add(tube('arma', (q * .07, 6.15, 1.22), (q * .07, 7.25, 1.38), .035, .028), mat=('#17191a', .4, .7))
        pl.add(tube('arma', (q * .16, 1.75, .80), (q * .16, 2.8, .84), .035), mat=('#17191a', .4, .7))
        pl.guns.append((q * .16, 1.75, .8))
        stub(pl, q * .50, 1.70, -.50, q, .22, .07)
    pl.add(loft('bomba', [(2.6, .24, -1.06, -1.54, -1.3), (3.2, .27, -1.03, -1.57, -1.3), (4.0, .22, -1.08, -1.52, -1.3), (4.7, .06, -1.24, -1.36, -1.3)], cap0=.4, nu=30, nv=25), mat=('#4a5042', .6, 0))
    mast(pl, (0, 2.75, .95), (0, 2.68, 1.75), .022)
    pl.add(tube('filo', (0, 2.68, 1.73), (0, 9.0, 1.95), .007), mat=('#2b2b2b', .6, 0))
    spinner(pl, 0, 0, [(.02, .02), (.05, .10), (.18, .13), (.42, .15), (.7, .20)], '#8d9496', .35, .7)
    blade_set(pl, 0, .20, 0, 1.65, 3, .35, 'us')
    pl.props = [(0, .20, 0, 1.65)]
    return finish_info(pl, 52, 47.5, sc=5.0, zr=.05)


@modello
def devastator(**kw):
    """Douglas TBD-1: ala grande con lamiera ondulata, serra lunga per tre"""
    pl = Plane('devastator', 15.24, 10.67, **kw)
    lv = dict(top='#8798a0', bot='#d0d6d3', rough=.42)
    K = 1.10
    st = [(1.5, .66, .67, -.70, 0), (2.3, .70, .78, -.86, 0), (3.0, .71, .87, -.90, 0), (4.5, .67, .89, -.88, 0), (6.0, .57, .87, -.74, 0), (6.9, .46, .82, -.56, .04), (8.0, .32, .66, -.32, .1),
          (9.3, .17, .50, -.08, .16), (10.2, .07, .40, .06, .22), (10.55, .03, .36, .12, .24)]
    st = [(a, b * K, c * K, d * K, e, 2.15, 2.2) for a, b, c, d, e in st]
    pl.add(loft('fus', st, cap1=.12), fus_paint(lv, rings=(1.95, 2.6, 3.3, 4.0, 4.7, 5.4, 6.1, 6.9, 7.7, 8.5, 9.2), split=-.30, roundel=[(STAR, 7.55, .12, .92)],
                                               decals=[(dec_text('T-5', '#eef0ea'), 6.05, .06, .52, (-1, 1))], stain=[(1.75, -.42, .15, 1.8, .8)], cockpit=(2.75, 6.75, .46)), (1536, 768))
    cowl(pl, 0, 0, [(1.70, .76), (1.5, .785), (1.1, .79), (.72, .755), (.50, .69), (.41, .61), (.45, .55), (.62, .52), (.95, .51)],
         cowl_paint(lv, .41, 1.70, flaps=(1.40, 18), rings=(.70, 1.05), split=-.45, lip=(.50, '#59646b')))
    radial_engine(pl, 0, .72, 0, .54, n=7)
    b = 7.62
    g = surface('ala', [(0, 1.90, 5.36), (2.6, 1.98, 5.24), (5.2, 2.36, 4.72), (b, 2.74, 4.18)], 6.75, z=-.55, dihedral=[(2.6, 6.5)], n_tip=2.35, fillet=.2, tc=(.15, .10))

    def ex(T, x, ax):
        m = ss(2.62, 2.70, ax) * (1 - ss(7.0, 7.1, ax)) * ss(.27, .29, T.c) * (1 - ss(.74, .76, T.c))
        w = np.cos((T.c * T.chord) * TAU / (.17 if T.fine else .30))
        T.col *= (1 + m * (.13 if T.fine else .17) * w)[..., None]                         # lamiera ondulata
        T.h += m * w * .01
        T.cut(ax - 2.62, None, T.LW * 1.7, .6)
    wing_with(pl, g, wing_paint(lv, b, (.9, 1.75, 2.62, 3.5, 4.4, 5.3, 6.2), (.14, .28, .75), ail=(4.6, 7.15), flap=(.70, 4.5), hinge=.79, roundel=[(STAR, 5.55, .47, 1.75, True)], walk=(.75, 1.3), extra=ex,
                                stain=[(.68, .26, .0, .45), (-.68, .26, .0, .45)]), (2048, 768))
    g = surface('piano', [(0, 8.25, 10.2), (3.05, 8.86, 9.95)], 2.15, z=.46, tc=(.11, .08), n_tip=2.2, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 3.05, (.6, 1.2, 1.8, 2.4), (.3,), ail=(.16, 2.85), hinge=.58, seed=5), (1024, 384))

    def stripes(T):
        k = np.floor((T.q - .12) / .20).astype(int) % 2
        m = (T.c > .60) * (T.q > .12) * 1.
        T.put('#eceae0', m)
        T.put('#a81f1a', m * (k == 0))
    fin(pl, [(0, 7.75, 10.55), (.5, 8.4, 10.62), (1.8, 9.35, 10.42)], .95, .48, lv, rud=.60, n_tip=2.1, extra=stripes)
    canopy(pl, [(2.45, .34, 1.0, .94), (2.75, .49, 1.26, .93), (3.15, .53, 1.50, .93), (4.4, .53, 1.55, .94), (5.6, .50, 1.49, .93), (6.4, .43, 1.28, .90), (6.95, .32, 1.02, .87)],
           (2.48, 3.16, 3.56, 3.98, 4.40, 4.82, 5.24, 5.66, 6.1, 6.55, 6.9), (58, 122), lv, fw=.065)
    pilot(pl, 0, 3.45, .95, 1.02)
    pilot(pl, 0, 4.6, .95, 1.0)
    pilot(pl, 0, 5.85, .92, 1.0, gunner=True)
    pl.add(loft('siluro', [(1.9, .26, -1.0, -1.52, -1.26), (2.6, .30, -.96, -1.56, -1.26), (5.0, .29, -.97, -1.55, -1.26), (6.3, .08, -1.18, -1.34, -1.26)], cap0=.35, nu=36, nv=25), mat=('#8b9294', .3, .7))
    pl.add(tube('arma', (0, 6.7, 1.15), (0, 7.75, 1.32), .035, .028), mat=('#17191a', .4, .7))
    for q in (-1, 1):
        pl.add(tube('arma', (q * .30, 1.78, .78), (q * .30, 2.5, .82), .034), mat=('#17191a', .4, .7))
        pl.guns.append((q * .30, 1.78, .8))
        stub(pl, q * .52, 1.70, -.52, q, .22, .07)
    mast(pl, (0, 2.35, 1.0), (0, 2.28, 1.8), .022)
    pl.add(tube('filo', (0, 2.28, 1.78), (0, 9.5, 2.15), .007), mat=('#2b2b2b', .6, 0))
    spinner(pl, 0, 0, [(.02, .02), (.05, .10), (.18, .13), (.42, .15), (.7, .20)], '#8d9496', .35, .7)
    blade_set(pl, 0, .20, 0, 1.65, 3, .35, 'us')
    pl.props = [(0, .20, 0, 1.65)]
    return finish_info(pl, 52, 49.0, sc=5.28, zr=.05)


# ================================================================== Giappone, altri tipi
def hino_im(lv):
    return HINO_W if lv.get('ringed') else HINO


def mottle(col, x, s, scale=.75, seed=61, a=.02, b=.16, amt=.92):
    return [(col, ss(a, b, noise(x, s, scale, seed, 3)) * amt)]


@modello
def viper(**kw):
    """Nakajima Ki-43 Hayabusa: esercito, metallo con macchie verdi"""
    b, K = 5.72, 1.18
    pl = Plane('viper', b * 2, 8.92, **kw)
    lv = dict(top='#a9b0a4', bot='#b4b9b4', rough=.40, metal=.12, split=-.35, camo=lambda x, s, z, T: mottle('#48663f', x, s, .62))
    st = [(1.2, .52, .53, -.53, 0), (1.9, .52, .58, -.62, 0), (2.7, .50, .62, -.64, 0), (3.3, .49, .62, -.62, 0), (4.2, .44, .66, -.56, .02), (5.1, .37, .66, -.46, .04), (6.1, .27, .55, -.32, .08), (7.1, .17, .42, -.17, .1),
          (8.1, .09, .31, -.03, .12), (8.7, .03, .23, .08, .14)]
    st = [(a, x * K, c * K, d * K, e, 2.1, 2.2) for a, x, c, d, e in st]
    pl.add(loft('fus', st, cap1=.10), fus_paint(lv, rings=(1.7, 2.3, 2.9, 3.5, 4.1, 4.8, 5.5, 6.2, 6.9, 7.6), split=-.35, bands=((5.95, 6.30, '#f0eee4'),), anti=(1.2, 2.75, .36), stain=[(1.7, -.38, .12, 1.8, .7)], cockpit=(2.8, 4.2, .36)), (1536, 768))
    cowl(pl, 0, 0, [(1.36, .65), (1.2, .665), (.9, .67), (.62, .645), (.44, .585), (.36, .51), (.40, .46), (.55, .43), (.9, .42)], cowl_paint(lv, .36, 1.36, flaps=(1.15, 16), rings=(.6, .85), lip=(.45, '#8c5a34', .5)))
    radial_engine(pl, 0, .60, 0, .42, n=7)
    g = surface('ala', [(0, 1.62, 4.32), (.7, 1.72, 4.16), (3.0, 1.98, 3.72), (b, 2.34, 3.22)], 4.7, z=-.32, dihedral=[(.5, 6)], n_tip=2.1, fillet=.42, tc=(.14, .10), m_tip=.36)
    wing_with(pl, g, wing_paint(lv, b, (.9, 1.5, 2.1, 2.7, 3.3, 3.9, 4.5, 5.1), (.14, .32, .55), ail=(3.25, 5.2), flap=(.7, 3.1), hinge=.79, roundel=[(HINO_W, 3.92, .47, 1.62, True)], lead=('#d9a520', .85, 3.0, .07),
                                stain=[(.58, .24, .0, .5), (-.58, .24, .0, .5)]), (2048, 768))
    g = surface('piano', [(0, 6.95, 8.25), (.5, 7.10, 8.22), (2.2, 7.58, 8.0)], 1.6, z=.18, tc=(.10, .08), n_tip=2.1, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 2.2, (.55, 1.1, 1.65), (.3,), ail=(.2, 2.05), hinge=.62, seed=5), (1024, 384))

    def tail(T):
        d = np.abs(T.q - (.35 + (8.75 - T.S) * .55))
        T.put('#f0eee4', 1 - ss(.24, .27, d))
        T.put('#b8130f', 1 - ss(.16, .19, d))
    fin(pl, [(0, 7.15, 8.82), (.35, 7.45, 8.88), (1.45, 8.12, 8.72)], .75, .26, lv, rud=.60, extra=tail, n_tip=2.1, col='#48663f')
    canopy(pl, [(2.65, .28, .78, .72), (2.88, .42, 1.04, .70), (3.15, .47, 1.25, .69), (3.7, .47, 1.29, .70), (4.15, .40, 1.12, .73), (4.55, .24, .84, .76)], (2.7, 3.16, 3.5, 3.84, 4.2), (60, 120), lv, fw=.06, fcol='#5d7355')
    pilot(pl, 0, 3.42, .66, 1.05, 'jp')
    for q in (-1, 1):
        pl.add(tube('arma', (q * .18, .95, .60), (q * .18, 1.5, .62), .035), mat=('#17191a', .4, .7))
        pl.guns.append((q * .18, .9, .6))
        stub(pl, q * .46, 1.34, -.42, q, .26, .07)
    mast(pl, (.2, 2.45, .6), (.2, 2.4, 1.2), .02)
    spinner(pl, 0, 0, [(.0, .01), (.03, .08), (.12, .16), (.28, .22), (.46, .245), (.62, .245)], '#7c5a43', .35, .3)
    blade_set(pl, 0, .32, 0, 1.42, 3, .35, 'jp')
    pl.props = [(0, .32, 0, 1.42)]
    return finish_info(pl, 42, 38, sc=4.45)


@modello
def lancer(**kw):
    """Nakajima B5N2 Kate: aerosilurante, serra lunga per tre"""
    b, K = 7.76, 1.16
    pl = Plane('lancer', b * 2, 10.3, **kw)
    lv = dict(GREEN, top='#4b664c')
    st = [(1.6, .62, .63, -.65, 0), (3.0, .62, .75, -.78, 0), (5.0, .54, .76, -.68, 0), (6.6, .40, .72, -.46, .04), (8.0, .24, .52, -.22, .1), (9.4, .10, .36, .0, .14), (10.05, .03, .28, .1, .18)]
    st = [(a, x * K, c * K, d * K, e, 2.1, 2.2) for a, x, c, d, e in st]
    pl.add(loft('fus', st, cap1=.1), fus_paint(lv, rings=(2.1, 2.8, 3.5, 4.2, 5.0, 5.8, 6.6, 7.4, 8.2, 9.0), bands=((7.75, 8.1, '#efece2'),), roundel=[(HINO_W, 7.05, .1, .9)], stain=[(1.75, -.4, .14, 2., .8)], cockpit=(2.95, 6.5, .38)), (1024, 512))
    cowl(pl, 0, 0, [(1.72, .73), (1.5, .755), (1.1, .76), (.75, .725), (.55, .66), (.46, .58), (.50, .52), (.65, .49), (1., .48)], cowl_paint(lv, .46, 1.72, col='#23282c', flaps=(1.42, 16), rings=(1.0,)), (256, 384))
    radial_engine(pl, 0, .74, 0, .48, n=7)
    g = surface('ala', [(0, 1.85, 5.25), (2.4, 2.02, 5.02), (5.2, 2.48, 4.48), (b, 2.94, 4.08)], 6.85, z=-.5, dihedral=[(1.2, 6.5)], n_tip=2.35, fillet=.35, tc=(.15, .10))
    wing_with(pl, g, wing_paint(lv, b, (1.0, 2.0, 3.0, 4.0, 5.0, 6.0), (.14, .30, .52), ail=(4.7, 7.2), flap=(.7, 4.55), hinge=.79, roundel=[(HINO_W, 5.35, .46, 2.05, True)],
                                stain=[(.70, .28, .0, .55), (-.70, .28, .0, .55)]), (1536, 512))
    g = surface('piano', [(0, 8.05, 9.85), (3.1, 8.72, 9.55)], 2.05, z=.38, tc=(.11, .08), n_tip=2.1, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 3.1, (.7, 1.4, 2.1), (.3,), ail=(.2, 2.9), hinge=.60, seed=5), (512, 256))

    def tail(T):
        T.put('#b8130f', (T.q > .5) * (T.q < .72) * 1.)
        T.put('#efece2', (T.q > .85) * (T.q < 1.0) * 1.)
    fin(pl, [(0, 7.9, 10.2), (.5, 8.4, 10.28), (1.7, 9.2, 10.1)], .9, .42, lv, rud=.6, extra=tail)
    canopy(pl, [(2.75, .30, .92, .84), (3.0, .46, 1.18, .84), (3.4, .50, 1.40, .84), (4.6, .49, 1.42, .84), (5.8, .43, 1.28, .82), (6.7, .28, .98, .80)], (2.8, 3.42, 3.9, 4.4, 4.9, 5.4, 5.9, 6.55), (58, 122), lv, fw=.08)
    for q in (3.6, 4.8, 6.0):
        pilot(pl, 0, q, .84, 1.05, 'jp')
    pl.add(loft('siluro', [(1.6, .25, -1.0, -1.5, -1.25), (2.3, .29, -.96, -1.54, -1.25), (5.4, .28, -.97, -1.53, -1.25), (6.7, .07, -1.18, -1.32, -1.25)], cap0=.35, nu=36, nv=25), mat=('#8b9294', .3, .7))
    for q in (-1, 1):
        stub(pl, q * .5, 1.7, -.5, q, .3, .08)
    spinner(pl, 0, 0, [(.0, .01), (.03, .09), (.14, .18), (.34, .25), (.55, .28), (.72, .28)], '#8a3a26', .35, .2)
    blade_set(pl, 0, .38, 0, 1.6, 3, .35, 'jp')
    pl.props = [(0, .38, 0, 1.6)]
    pl.guns = [(0, 6.9, 1.2)]
    return finish_info(pl, 32, 29.6, sc=5.15)


def floats_support(pl, x, s0, s1, ztop, zbot, out=0., r=.06):
    for s in (s0, s1):
        strut(pl, (x + out, s, ztop), (x, s, zbot), r)
    strut(pl, (x + out, s0, ztop), (x, s1, zbot), r * .6)


def biplane(name, w, units, lv, b, L, up, lo, up_tip, lo_tip, sweep_note='', tailc=None, bands=(), code='', K=1.12, hd=1.9, cowlc=None, ntip=2.1, **kw):
    """idrovolante biplano da ricognizione con un galleggiante centrale e due laterali"""
    pl = Plane(name, b * 2, L, **kw)
    lv = dict(lv, split=lv.get('split', -.35))
    st = [(1.25, .55, .56, -.58, 0), (2.2, .56, .66, -.68, 0), (3.3, .54, .72, -.68, 0), (4.4, .50, .74, -.62, 0), (5.6, .41, .68, -.48, .03), (6.8, .28, .55, -.30, .08), (7.9, .16, .42, -.12, .12), (L - .25, .04, .30, .06, .16)]
    st = [(a, x * K, c * K, d * K, e, 2.1, 2.2) for a, x, c, d, e in st]

    def ex(T):
        for s in (3.75, 5.15):                     # abitacoli aperti
            r = np.hypot((T.S - s) / .46, T.X / .34)
            T.put('#5f4632', (1 - ss(1.02, 1.2, r)) * (T.NZ > 0), .6)
            T.put('#121514', (1 - ss(.92, 1.0, r)) * (T.NZ > 0), .85)
    pl.add(loft('fus', st, cap1=.1), fus_paint(lv, rings=(1.9, 2.6, 3.3, 4.4, 5.6, 6.3, 7.0, 7.7), split=lv['split'], bands=bands, roundel=[(hino_im(lv), 6.45, .1, .8)], extra=ex, stain=[(1.5, -.4, .13, 1.6, .7)]), (1024, 512))
    cowl(pl, 0, 0, [(1.40, .665), (1.2, .685), (.92, .69), (.64, .66), (.46, .60), (.38, .53), (.42, .47), (.55, .44), (.9, .43)], cowl_paint(lv, .38, 1.40, col=cowlc, flaps=(1.16, 14), rings=(.8,)), (256, 384))
    radial_engine(pl, 0, .62, 0, .43)
    zu, zl = 1.30, -.42
    rb = [b * f for f in (.18, .36, .54, .72, .88)]
    g2 = surface('ala_bassa', lo, lo_tip, z=zl, dihedral=[(.6, 3)], n_tip=ntip, fillet=.25, tc=(.12, .09), thick=1.5)
    wing_with(pl, g2, wing_paint(lv, lo[-1][0], rb, (.18, .6), flap=(.7, lo[-1][0] * .8), hinge=.78, seed=6), (1024, 256))
    g = surface('ala_alta', up, up_tip, z=zu, dihedral=[(.6, 1.5)], n_tip=ntip, tc=(.12, .09), thick=1.6)
    wing_with(pl, g, wing_paint(lv, b, rb, (.18, .42, .62), ail=(b * .48, b * .92), hinge=.76, roundel=[(hino_im(lv), b * .70, .47, hd, True)]), (1536, 384))
    pl.parts.sort(key=lambda q: 0)
    for q in (-1, 1):
        for f in (.62,):
            xx = q * b * f
            a, c, zz = g.at(xx)
            a2, c2, z2 = g2.at(xx)
            strut(pl, (xx, a + .25, zz), (xx, a2 + .25, z2), .06)
            strut(pl, (xx, c - .45, zz), (xx, c2 - .45, z2), .06)
        strut(pl, (q * .55, 2.4, zu), (q * .42, 2.5, .6), .05)
        strut(pl, (q * .55, 3.3, zu), (q * .42, 3.2, .6), .05)
        x = q * b * .74
        a2, c2, z2 = g2.at(min(abs(x), lo[-1][0] * .92))
        float_body(pl, x, a2 - .75, a2 + 1.75, .24, -1.45, .42, lv)
        floats_support(pl, x, a2 + .2, a2 + .95, z2, -1.3, r=.05)
        stub(pl, q * .46, 1.36, -.42, q, .3, .07)
    float_body(pl, 0, -.42, L - 1.0, .47, -1.75, .95, lv)
    floats_support(pl, 0, 1.6, 4.6, -.6, -1.45, r=.08)
    tb = 2.25
    g = surface('piano', [(0, L - 1.75, L - .35), (tb, L - 1.40, L - .55)], 1.45, z=.30, tc=(.10, .08), n_tip=2.1, nx=71, nc=16)
    wing_with(pl, g, wing_paint(dict(lv, top=tailc or lv['top'], camo=None if tailc else lv.get('camo')), tb, (.6, 1.2, 1.8), (.3,), ail=(.2, 2.1), hinge=.60, seed=5), (512, 256))
    fin(pl, [(0, L - 1.95, L - .02), (.4, L - 1.55, L), (1.45, L - .95, L - .2)], .7, .36, lv, rud=.55, col=tailc)
    pilot(pl, 0, 3.78, .66, 1.05, 'jp')
    pilot(pl, 0, 5.18, .64, 1.05, 'jp', gunner=True)
    canopy(pl, [(3.12, .20, .80, .72), (3.35, .30, 1.10, .72), (3.45, .28, 1.12, .74)], (3.14, 3.42), (90,), lv, fw=.05, nu=20, tex=(96, 96))
    pl.add(tube('arma', (0, 5.4, 1.08), (0, 6.3, 1.2), .035, .028), mat=('#17191a', .4, .7))
    for q in (-1, 1):
        pl.add(tube('arma', (q * .16, .95, .60), (q * .16, 1.9, .64), .035), mat=('#17191a', .4, .7))
        pl.guns.append((q * .16, .9, .6))
    spinner(pl, 0, 0, [(.02, .02), (.05, .11), (.18, .15), (.42, .17), (.7, .2)], '#8d9496', .35, .7)
    blade_set(pl, 0, .24, 0, 1.45, 3, .35, 'jp')
    pl.props = [(0, .24, 0, 1.45)]
    return finish_info(pl, w, units, sc=L / 2 - .2)


@modello
def hornet(**kw):
    """Nakajima E8N Dave: biplano leggero da ricognizione, coda rossa d'anteguerra"""
    lv = dict(top='#97a29f', bot='#adb5b2', rough=.38, split=-.8)
    return biplane('hornet', 26, 23.8, lv, 5.49, 8.81, [(0, 1.95, 3.75), (5.49, 2.60, 4.25)], [(0, 2.7, 4.15), (4.7, 3.05, 4.4)], 4.6, 3.9, tailc='#b3271d', K=1.2, hd=1.75, cowlc='#2a2f33', **kw)


@modello
def gunship(**kw):
    """Mitsubishi F1M2 Pete: ali ellittiche, verde scuro, armato"""
    lv = dict(GREEN, top='#3d5a48', split=-.25)
    return biplane('gunship', 52, 46.5, lv, 5.5, 9.5, [(0, 2.0, 4.05), (2.2, 2.12, 3.98), (5.5, 2.52, 3.70)], [(0, 2.65, 4.65), (2.2, 2.75, 4.55), (5.1, 3.15, 4.25)], 4.35, 4.0, bands=((7.15, 7.5, '#efece2'),), hd=1.65, cowlc='#23282c', K=1.14, **kw)


@modello
def hammer(**kw):
    """Aichi E13A Jake: due galleggianti lunghi sotto l'ala"""
    b, K, L = 7.25, 1.16, 11.3
    pl = Plane('hammer', b * 2, L, **kw)
    lv = dict(GREEN, top='#49664f')
    flv = dict(lv, top='#8f9a94', bot='#9aa39e')
    st = [(1.9, .62, .63, -.65, 0), (3.2, .60, .74, -.74, 0), (5.2, .53, .76, -.66, 0), (6.9, .40, .70, -.46, .04), (8.4, .25, .52, -.24, .1), (10.0, .11, .37, -.02, .14), (11.0, .03, .28, .1, .18)]
    st = [(a, x * K, c * K, d * K, e, 2.1, 2.2) for a, x, c, d, e in st]
    pl.add(loft('fus', st, cap1=.1), fus_paint(lv, rings=(2.5, 3.2, 4.0, 4.8, 5.6, 6.4, 7.2, 8.0, 8.8, 9.6), bands=((8.35, 8.75, '#efece2'),), roundel=[(HINO_W, 7.55, .1, .95)], stain=[(2.1, -.4, .14, 2., .8)], cockpit=(3.35, 6.9, .38)), (1024, 512))
    cowl(pl, 0, 0, [(2.05, .73), (1.8, .755), (1.4, .76), (1.0, .735), (.72, .68), (.62, .60), (.66, .54), (.82, .50), (1.2, .49)], cowl_paint(lv, .62, 2.05, col='#23282c', flaps=(1.72, 16), rings=(1.3,)), (384, 384))
    radial_engine(pl, 0, .92, 0, .49)
    g = surface('ala', [(0, 2.45, 5.70), (2.6, 2.70, 5.40), (5.2, 3.20, 4.85), (b, 3.56, 4.56)], 6.35, z=-.42, dihedral=[(1.0, 5)], n_tip=2.3, fillet=.35, tc=(.15, .10))
    wing_with(pl, g, wing_paint(lv, b, (1.0, 1.9, 2.8, 3.7, 4.6, 5.5), (.14, .30, .52), ail=(4.2, 6.6), flap=(.7, 4.05), hinge=.79, roundel=[(HINO_W, 5.0, .46, 1.85, True)],
                                stain=[(.70, .28, .0, .55), (-.70, .28, .0, .55)]), (1536, 512))
    for q in (-1, 1):
        x = q * 2.2
        float_body(pl, x, .55, 9.0, .46, -2.05, 1.0, flv)
        floats_support(pl, x, 2.9, 4.9, -.4, -1.75, r=.09)
        strut(pl, (q * .4, 3.4, -.7), (x, 3.4, -1.75), .07)
        stub(pl, q * .5, 2.02, -.5, q, .3, .08)
    g = surface('piano', [(0, 9.0, 10.75), (2.9, 9.65, 10.45)], 1.9, z=.38, tc=(.11, .08), n_tip=2.1, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 2.9, (.7, 1.4, 2.1), (.3,), ail=(.2, 2.7), hinge=.60, seed=5), (512, 256))
    fin(pl, [(0, 8.8, 11.2), (.5, 9.35, 11.28), (1.7, 10.15, 11.05)], .9, .42, lv, rud=.6, extra=lambda T: T.put('#e6c23a', (T.q > .9) * (T.q < 1.1) * 1.))
    canopy(pl, [(3.15, .30, .92, .84), (3.4, .46, 1.18, .84), (3.8, .50, 1.40, .84), (5.0, .49, 1.42, .84), (6.2, .43, 1.28, .82), (7.1, .28, .98, .80)], (3.2, 3.82, 4.3, 4.8, 5.3, 5.8, 6.3, 6.95), (58, 122), lv, fw=.075)
    for z in (4.0, 5.2, 6.4):
        pilot(pl, 0, z, .84, 1.05, 'jp')
    pl.add(loft('bomba', [(3.0, .2, -.9, -1.3, -1.1), (3.6, .22, -.88, -1.32, -1.1), (4.6, .05, -1.05, -1.15, -1.1)], cap0=.3, nu=26, nv=21), mat=('#4a5042', .6, 0))
    spinner(pl, 0, 0, [(.16, .01), (.19, .09), (.30, .18), (.50, .25), (.70, .28), (.9, .28)], '#8a3a26', .35, .2)
    blade_set(pl, 0, .54, 0, 1.6, 3, .35, 'jp')
    pl.props = [(0, .54, 0, 1.6)]
    pl.guns = [(0, 7.2, 1.2)]
    return finish_info(pl, 60, 54, sc=5.8)


@modello
def titan(**kw):
    """Mitsubishi G4M1 Betty: sigaro volante, due motori"""
    b, L = 12.45, 20.
    pl = Plane('titan', b * 2, L, **kw)
    pl.LW = .05
    lv = dict(top='#4a6551', rim=.5, bot='#a5aca6', rough=.5, split=-.35, ringed=True, camo=lambda x, s, z, T: mottle('#6b6a45', x, s, 3.2, 71, .12, .30, .55))
    st = [(0, .74, .74, -.72, 0), (1.5, 1.10, 1.16, -1.08, 0), (3.2, 1.28, 1.38, -1.28, 0), (7.0, 1.34, 1.46, -1.36, 0), (11.0, 1.22, 1.36, -1.2, 0), (15, .94, 1.08, -.80, 0), (18, .66, .80, -.38, .05), (20, .46, .62, -.12, .2)]

    def ex(T):
        glaze(T, (1 - ss(1.95, 2.0, T.S)) * (T.NZ > -.5), (.35, .8, 1.35, 1.95), (0, 30, 60, 90, 120, 150, 180), .10, '#66785c')
        glaze(T, ss(18.75, 18.8, T.S) * (T.NZ > -.5), (18.8, 19.25, 19.65), (0, 45, 90, 135, 180), .09, '#66785c')
    pl.add(loft('fus', st, cap0=1.25, cap1=.55, nu=150), fus_paint(lv, rings=np.arange(2.6, 18, 1.15), split=-.35, bands=((15.4, 16.1, '#efece2'),), roundel=[(HINO_W, 14.0, .15, 1.45)], extra=ex, soft=.06), (2048, 768))
    g = surface('ala', [(0, 5.55, 10.75), (3.3, 5.95, 10.25), (8, 6.85, 9.35), (b, 7.72, 8.95)], 11.35, z=-.15, dihedral=[(1.2, 5)], n_tip=2.0, fillet=.5, tc=(.16, .10), thick=1.5)
    wing_with(pl, g, wing_paint(lv, b, (1.5, 3.3, 4.8, 6.3, 7.8, 9.3, 10.8), (.14, .30, .52), ail=(7.2, 11.6), flap=(1.5, 7.0), hinge=.80, roundel=[(HINO_W, 8.95, .46, 2.55, True)],
                                stain=[(3.35, .55, .35, .8), (-3.35, .55, .35, .8)]), (2048, 512))
    for q in (-1, 1):
        nacelle(pl, q * 3.35, .12, 3.75, .84, 10.7, lv, cowlc='#2a3033', spin='#7c5a43', pr=1.75, stain=.8, n=9)
        pl.exh.append((q * 3.35, 5.3, .5))
        pl.add(blob('blister', (q * 1.13, 12.4, .35), (.30, .55, .42)), mat=('#1b3440', .1, 0))
    g = surface('piano', [(0, 16.6, 19.35), (4.6, 17.65, 18.95)], 3.5, z=.55, tc=(.11, .08), n_tip=2.1, nx=81, nc=18)
    wing_with(pl, g, wing_paint(lv, 4.6, (1.1, 2.2, 3.3), (.3,), ail=(.3, 4.3), hinge=.62, seed=5), (1024, 384))

    def tail(T):
        T.put('#efece2', (T.q > 1.1) * (T.q < 1.45) * 1.)
        T.put('#b8130f', (T.q > 1.6) * (T.q < 1.95) * 1.)
    fin(pl, [(0, 15.7, 19.7), (1, 16.8, 19.75), (3.1, 18.2, 19.4)], 1.9, .7, lv, rud=.62, extra=tail)
    canopy(pl, [(3.0, .55, 1.40, 1.22), (3.45, .82, 1.78, 1.18), (4.2, .86, 1.96, 1.16), (5.2, .80, 1.90, 1.16), (6.0, .48, 1.56, 1.2)], (3.05, 3.5, 3.95, 4.4, 4.85, 5.3, 5.9), (62, 90, 118), lv, fw=.12)
    pilot(pl, -.36, 4.15, 1.18, 1.25, 'jp')
    pilot(pl, .36, 4.15, 1.18, 1.25, 'jp')
    canopy(pl, [(8.7, .30, 1.62, 1.38), (9.1, .52, 1.88, 1.38), (9.7, .52, 1.90, 1.38), (10.2, .30, 1.62, 1.38)], (8.75, 9.4, 10.15), (90,), lv, fw=.11, nu=30, tex=(128, 128))
    pl.add(tube('arma', (0, 9.9, 1.75), (0, 11.4, 1.95), .06, .05), mat=('#17191a', .4, .7))
    pl.add(tube('arma', (0, 19.7, .3), (0, 20.9, .3), .06, .05), mat=('#17191a', .4, .7))
    pl.add(tube('arma', (0, -.7, 0), (0, .3, 0), .06, .06), mat=('#17191a', .4, .7))
    pl.guns = [(0, -.7, 0), (0, 11.4, 1.95), (0, 20.9, .3)]
    pl.add(tube('filo', (0, 6.3, 2.2), (0, 18.9, 3.4), .015), mat=('#2b2b2b', .6, 0))
    mast(pl, (0, 6.3, 1.2), (0, 6.3, 2.25), .04)
    pl.info['scale'] = 3
    finish_info(pl, 88, 81, sc=10.1, scale=3)
    return pl


@modello
def ghost(**kw):
    """Kawanishi H6K Mavis: idrovolante a parasole, quattro motori (qui piccolo)"""
    b, L, K = 20., 25.6, 1.35
    pl = Plane('ghost', b * 2, L, **kw)
    pl.LW = .16
    lv = dict(top='#84928c', bot='#a9b1ad', rough=.45, split=-.5)
    st = [(0, .95, .9, -1.2, 0), (2, 1.25, 1.2, -1.6, 0), (6, 1.4, 1.5, -1.9, 0), (11, 1.35, 1.5, -1.8, 0), (16, 1.0, 1.3, -.9, .1), (21, .6, 1.1, .0, .4), (25.4, .22, .9, .4, .6)]
    st = [(a, x * K, c * K, d * K, e, 2.3, 1.8) for a, x, c, d, e in st]
    pl.add(loft('fus', st, cap0=2.0, cap1=.6), fus_paint(lv, rings=(3, 6.5, 12, 15, 18), roundel=[(HINO, 16.6, .5, 2.2)], extra=lambda T: glaze(T, (T.S < 1.6) * (T.NZ > .1) * 1., (.8, 1.6), (60, 90, 120), .22, '#7f8c86')), (768, 384))
    canopy(pl, [(3.4, .8, 2.0, 1.6), (4.2, 1.25, 2.75, 1.6), (6.0, 1.25, 2.8, 1.7), (7.0, .8, 2.2, 1.7)], (3.5, 4.4, 5.2, 6.0, 6.9), (90,), lv, fw=.26)
    g = surface('ala', [(0, 7.1, 12.7), (6, 7.3, 12.4), (b, 9.0, 11.6)], 17.6, z=3.1, dihedral=[(6, 3)], n_tip=2.1, tc=(.15, .10), thick=1.5)
    wing_with(pl, g, wing_paint(lv, b, (3, 6, 9, 12, 15), (.16, .5), ail=(11, 18.6), flap=(1.6, 10.6), hinge=.78, roundel=[(HINO, 14.2, .47, 3.5, True)], stain=[(q * x, .8, .25, .7) for q in (-1, 1) for x in (4.4, 9.0)]), (1024, 256))
    for q in (-1, 1):
        for x in (4.4, 9.0):
            nacelle(pl, q * x, 3.1, 4.9, 1.02, 10.6, lv, cowlc='#2a3033', spin='#7c5a43', pr=1.9, stain=0, n=7, flaps=False)
        float_body(pl, q * 14.5, 7.6, 12.4, .55, -.6, 1.0, lv)
        floats_support(pl, q * 14.5, 9., 11, 3.3, -.2, r=.12)
        strut(pl, (q * 6.5, 9.5, 3.0), (q * 1.4, 9.5, 0), .18)
        strut(pl, (q * 6.5, 11, 3.0), (q * 1.4, 11, 0), .18)
        fin(pl, [(0, 21.8, 25.2), (.6, 22.1, 25.3), (3.0, 23.1, 24.9)], 1.6, 1.6, lv, x0=q * 4.3, rud=.6, tex=(128, 128))
    strut(pl, (0, 8.5, 3.0), (0, 8.5, 1.5), .35)
    strut(pl, (0, 11.2, 3.0), (0, 11.2, 1.5), .35)
    g = surface('piano', [(0, 21.6, 24.9), (5.4, 22.2, 24.6)], 4.6, z=2.0, tc=(.11, .08), n_tip=2.2, nx=71, nc=16)
    wing_with(pl, g, wing_paint(lv, 5.4, (2,), (.3,), ail=(.4, 5.1), hinge=.62, seed=5), (256, 128))
    return finish_info(pl, 30, 27.6, sc=12.6)


@modello
def nightwing(**kw):
    """Quadrimotore pesante alla G5N/G8N: gondole centrate a x=±52 e ±96 unità"""
    span, units = 42., 276.
    m = span / units                                  # metri per unità
    pl = Plane('nightwing', span, 31., **kw)
    pl.LW = .07
    C = 15.4                                          # s del centro dell'immagine
    lv = dict(top='#42564c', rim=.5, bot='#8f9893', rough=.48, split=-.35, ringed=True, camo=lambda x, s, z, T: mottle('#33443f', x, s, 5.5, 91, .0, .2, .75))
    st = [(0, 1.0, 1.0, -1.0, 0), (2, 1.55, 1.6, -1.5, 0), (5, 1.80, 1.95, -1.8, 0), (12, 1.86, 2.05, -1.9, 0), (18, 1.72, 1.9, -1.6, 0), (24, 1.30, 1.55, -.95, .05), (29, .85, 1.15, -.35, .2), (31, .62, .95, -.05, .35)]

    def ex(T):
        glaze(T, (1 - ss(2.5, 2.55, T.S)) * (T.NZ > -.5), (.45, 1.0, 1.7, 2.5), (0, 30, 60, 90, 120, 150, 180), .13, '#5c6f64')
        glaze(T, ss(29.4, 29.45, T.S) * (T.NZ > -.5), (29.45, 30.0, 30.5), (0, 45, 90, 135, 180), .11, '#5c6f64')
        for q in (-1, 1):
            T.cut(np.abs(np.maximum(np.abs(T.S - 13.5) - 3.2, np.abs(np.abs(T.X) - .0) - 1.05)), T.NZ > 0, T.LW * 1.1, .4)
    pl.add(loft('fus', st, cap0=1.7, cap1=.7, nu=220, nv=81), fus_paint(lv, rings=np.arange(3.2, 29, 1.25), split=-.35, bands=((23.4, 24.3, '#efece2'), (24.55, 24.85, '#b8130f')), roundel=[(HINO_W, 21.6, .15, 2.1)], extra=ex, soft=.05), (3072, 1024))
    g = surface('ala', [(0, C - 2.6, C + 5.4), (52 * m, C - 1.95, C + 4.4), (96 * m, C - 1.0, C + 3.4), (span / 2, C + .35, C + 2.75)], 19.2, z=-.25, dihedral=[(2., 5)], n_tip=2.1, fillet=.6, tc=(.17, .10), thick=1.45, nx=181)

    def wx(T, x, ax):
        for a in (.09, .2):
            T.line((T.c - a) * T.chord, (ax > 2.2) & (ax < 19))
        for sx in (4.2, 12.6):                      # sportelli dei serbatoi
            r = np.maximum(np.abs(ax - sx) - .55, np.abs(T.c - .42) * T.chord - .40)
            T.cut(np.abs(r), T.up > 0, T.LW, .45)
    st_ = [(q * x * m, 1.55, .30, 1.0) for q in (-1, 1) for x in (52, 96)]
    wing_with(pl, g, wing_paint(lv, span / 2, (2.4, 4., 5.8, 7.98, 10., 12., 14.75, 16.6, 18.4), (.14, .30, .50, .64), ail=(12.8, 19.8), flap=(2.3, 12.6), hinge=.80, roundel=[(HINO_W, 17.35, .47, 2.75, True)], walk=(1.95, 2.9),
                                extra=wx, stain=st_, lead=('#d9a520', 2.4, 6.6, .045)), (4096, 1024))
    for q in (-1, 1):
        for x, cy in ((96, -2), (52, 8)):
            c = C + cy * m
            nacelle(pl, q * x * m, .35 + .087 * (x * m - 2) * .85, c - 31 * m, 1.18, c + 33 * m, lv, cowlc='#2a3033', spin='#8a3a26', pr=2.35, stain=.8, n=14, seed=13 + x)
            pl.exh.append((q * x * m, c - 14 * m, .9))
        f = fus_paint(lv, rings=(27, 28.4), split=-1, seed=8)

        def tail(T, s=q):
            T.put('#efece2', (T.q > 1.7) * (T.q < 2.15) * 1.)
            T.put('#b8130f', (T.q > 2.35) * (T.q < 2.8) * 1.)
        fx = q * 5.9
        fin(pl, [(0, 26.4, 30.6), (1.0, 26.9, 30.8), (3.6, 28.2, 30.3)], 2.0, .8, lv, x0=fx, rud=.6, extra=tail, n_tip=2.1)
        g2 = fin(pl, [(0, 26.4, 30.6), (.6, 26.8, 30.6), (1.4, 27.6, 30.2)], .4, .8, lv, x0=fx, rud=.6)
        g2.pos[..., 2] = 1.6 - g2.pos[..., 2]
        g2.flip = not g2.flip
    g = surface('piano', [(0, 26.3, 30.3), (7.0, 27.2, 29.9)], 6.1, z=.85, tc=(.12, .09), n_tip=2.2, nx=101, nc=20)
    wing_with(pl, g, wing_paint(lv, 7.0, (1.2, 2.4, 3.6, 4.8), (.3,), ail=(.5, 5.7), hinge=.62, seed=5), (1536, 512))
    canopy(pl, [(4.3, .75, 1.95, 1.72), (4.9, 1.18, 2.45, 1.70), (5.8, 1.26, 2.72, 1.70), (7.2, 1.20, 2.66, 1.72), (8.4, .70, 2.2, 1.78)], (4.35, 4.95, 5.5, 6.05, 6.6, 7.2, 8.3), (50, 74, 106, 130), lv, fw=.12)
    for x in (-.55, .55):
        pilot(pl, x, 5.75, 1.75, 1.45, 'jp')
    for s, r in ((10.6, .95), (20.0, .85)):               # torrette dorsali
        z = 1.95 if s < 15 else 1.72
        pl.add(tube('anello', (0, s, z - .25), (0, s, z + .10), r * 1.12, r * 1.05, nv=40), mat=('#4d6257', .5, .2))
        pl.add(blob('torre', (0, s, z + .05), (r * .95, r * .95, r * .62)), mat=('#1b3440', .12, 0))
        for x in (-.2, .2):
            pl.add(tube('arma', (x, s + .3, z + .32), (x, s + 2.5, z + .55), .085, .06), mat=('#17191a', .35, .8))
        for a in (0, 1, 2):
            t0 = a * math.pi / 3
            pl.add(tube('telaio', (math.cos(t0) * r * .96, s + math.sin(t0) * r * .96, z + .06), (0, s, z + r * .64), .05), mat=('#5c6f64', .5, .1))
            pl.add(tube('telaio', (-math.cos(t0) * r * .96, s - math.sin(t0) * r * .96, z + .06), (0, s, z + r * .64), .05), mat=('#5c6f64', .5, .1))
        pl.guns.append((0, s + 2.5, z))
    for x in (-.22, .22):
        pl.add(tube('arma', (x, -1.2, .1), (x, .6, .1), .08, .08), mat=('#17191a', .35, .8))
        pl.add(tube('arma', (x, 30.6, .4), (x, 32.4, .4), .08, .06), mat=('#17191a', .35, .8))
    pl.guns += [(0, -1.2, 0), (0, 32.4, .4)]
    mast(pl, (0, 8.9, 1.8), (0, 8.9, 3.4), .06)
    finish_info(pl, 290, units, sc=C, h=232, scale=3)
    pl.info['engines_u'] = [(-96, -2), (-52, 8), (52, 8), (96, -2)]
    return pl
