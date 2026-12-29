"""Cuoce i fogli degli aerei di Aurora Squadron e scrive i manifest. Serve Python con bpy (Blender come modulo).

  python aerei_cuoci.py prova  nomi  angoli  cartella     scatti singoli di prova
  python aerei_cuoci.py fogli  [nomi]                     fogli di rollio (assets/aircraft, assets/enemies/air)
  python aerei_cuoci.py manifest [nomi]                   solo i manifest, senza cuocere
  python aerei_cuoci.py hangar [nomi]                     giostra dell'hangar (assets/hangar)
  python aerei_cuoci.py eliche                            dischi delle eliche
  python aerei_cuoci.py motore                            gondola bruciata del quadrimotore

AEREI_THREADS = fili di Cycles (2 se non detto).
"""
import fcntl
import json
import math
import os
import sys
import time

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import bpy
import numpy as np
from PIL import Image
from mathutils import Matrix, Vector
import aerei_scena as S
from aerei_modelli import MODELLI, GREEN
import aerei_pezzi as PZ
from aerei_base import noise, ss, mix, hexc, TAU
from scipy.ndimage import gaussian_filter

RADICE = os.path.normpath(os.path.join(QUI, '..', '..', 'assets'))
ALLEATI = ['wildcat', 'warhawk', 'dauntless', 'lightning', 'airacobra', 'devastator']
NEMICI = ['hornet', 'raptor', 'wasp', 'reaper', 'viper', 'lancer', 'ghost', 'gunship', 'hammer', 'titan', 'reaper_ace', 'nightwing']
GIAPP = set(NEMICI)


def manifest(folder, name, data):
    """aggiorna una voce del manifest (con blocco: più cotture possono girare insieme)"""
    p = os.path.join(RADICE, folder, 'manifest.json')
    with open(os.path.join('/tmp', 'aerei_' + folder.replace('/', '_') + '.lock'), 'w') as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        d = json.load(open(p)) if os.path.exists(p) else {}
        d[name] = data
        rows = [json.dumps(k) + ': ' + json.dumps(d[k], ensure_ascii=False) for k in sorted(d)]
        with open(p + '.tmp', 'w') as f:
            f.write('{\n' + ',\n'.join(rows) + '\n}\n')
        os.replace(p + '.tmp', p)


def rolls(name, angles, samples=30, sup=2, TS=.5, **kw):
    pl = MODELLI[name](TS=TS, **kw)
    i = pl.info
    S.new_scene()
    t = time.time()
    root = S.build(pl)
    t1 = time.time()
    S.light_top()
    S.camera_top(i['w'], i['h'], i['mpu'])
    W, H = round(i['w'] * i['scale']), round(i['h'] * i['scale'])
    out = []
    for a in angles:
        # i nemici in gioco volano col muso in basso: si fotografano così, col sole del contratto, e poi si raddrizza
        # l'immagine; quando Godot li rigira di 180° la luce torna in alto a sinistra come su tutto il resto
        giu = name in GIAPP
        root.matrix_world = Matrix.Rotation(math.pi if giu else 0, 4, 'Z') @ Matrix.Rotation(math.radians(a), 4, 'Y')
        im = S.finish(S.shoot(W * sup, H * sup, samples), (W, H), rim=pl.rim)
        out.append(im.transpose(Image.ROTATE_180) if giu else im)
    print(name, 'costruzione %.1fs, scatti %.1fs' % (t1 - t, time.time() - t1), flush=True)
    return pl, out


def points(pl):
    """punti utili a Godot in unità logiche dal centro: x a destra, y verso la coda, z verso l'alto (per il rollio)"""
    m, sc, zr = pl.info['mpu'], pl.info['sc'], pl.info.get('zr', 0)
    u = lambda p: [round(p[0] / m, 1), round((p[1] - sc) / m, 1), round((p[2] - zr) / m, 1)]
    wing = [g for g in pl.parts if g.name in ('ala', 'ala_alta')][0]
    a, b, z = wing.at(wing.span * .97)
    tip = lambda s: u((s * wing.span, (a + b) / 2, z))
    return dict(props=[dict(zip('xyz', u(p)), d=round(2 * p[3] / m, 1)) for p in pl.props],
                guns=[u((g[0], g[1], g[2] or (wing.at(g[0])[2] if abs(g[0]) > 1 else 0.))) for g in pl.guns],
                exhausts=[u(e) for e in (pl.exh if len(pl.exh) <= 4 else [pl.exh[-1], pl.exh[len(pl.exh) // 2 - 1]])],
                wingtips=[tip(-1), tip(1)], span=round(pl.span / m, 1), length=round(pl.length / m, 1))


def strip(fr):
    w, h = fr[0].size
    im = Image.new('RGBA', (w * len(fr), h))
    for i, f in enumerate(fr):
        im.paste(f, (i * w, 0))
    return im


def entro_limite(fr, i, lato=4096):
    """nessuna immagine oltre 4096 px (limite di molti telefoni): via i margini vuoti in larghezza, poi si riduce quanto basta"""
    w, h = fr[0].size
    vuoto = min(min(b[0], w - b[2]) for b in (f.getchannel('A').getbbox() for f in fr))
    vuoto = max(0, vuoto - 2)
    k = min(1, (lato // len(fr)) / (w - 2 * vuoto))
    nw, nh = int((w - 2 * vuoto) * k), round(h * k)
    fr[:] = [f.crop((vuoto, 0, w - vuoto, h)).convert('RGBa').resize((nw, nh), Image.LANCZOS).convert('RGBA') for f in fr]
    i.update(w=(w - 2 * vuoto) / i['scale'], scale=round(i['scale'] * k, 4))


def fogli(names, scatti=True):
    """scatti=False riscrive solo i manifest (punti di motori, armi, scarichi), senza cuocere"""
    for n in names:
        ang = [-12, -6, 0, 6, 12] if n == 'nightwing' else list(range(-40, 41, 10))
        pl, fr = rolls(n, ang) if scatti else (MODELLI[n](TS=.1), None)
        folder = 'enemies/air' if n in GIAPP else 'aircraft'
        f = os.path.join(RADICE, folder, n + '.webp')
        if scatti:
            if fr[0].width * len(fr) > 4096: entro_limite(fr, pl.info)
            im = strip(fr)
            big = im.width > 2600
            im.save(f, 'WEBP', lossless=not big, quality=92 if big else 100, alpha_quality=100, method=6, exact=False)
        i = pl.info
        d = dict(file=n + '.webp', w=i['w'], h=i['h'], scale=i['scale'], frames=len(ang), level=len(ang) // 2, roll_deg=ang, **points(pl))
        d['prop_sprite'] = 'prop_jp' if n in GIAPP else 'prop_us'
        if n == 'nightwing':
            d['engines'] = [dict(x=x, y=y, z=min(d['props'], key=lambda p: abs(p['x'] - x))['z'], r=13) for x, y in i['engines_u']]
            d['engine_dead'] = 'nightwing_engine_dead'
        d['note'] = (MODELLI[n].__doc__ or '').strip() + ('. Disegnato col muso in alto: in gioco va girato di 180° (la luce è già cotta per quel verso: sole in alto a sinistra a muso in basso)' if n in GIAPP else '')
        manifest(folder, n, d)
        print(n, os.path.getsize(f) // 1024, 'KB', flush=True)


def eliche():
    """disco dell'elica visto quasi di taglio: lente trasparente con le scie delle pale, 4 fotogrammi"""
    w, h, sc, sup = 32, 10, 4, 4
    W, H = w * sc * sup, h * sc * sup
    yy, xx = np.mgrid[0:H, 0:W]
    x, y = (xx + .5 - W / 2) / (sc * sup), (yy + .5 - H / 2) / (sc * sup)
    R, tilt = 15., .17
    r = np.hypot(x, y / tilt)
    th = np.arctan2(y / tilt, x)
    for name, blade, tip, folder in (('prop_us', '#1f2225', '#f0c040', 'aircraft'), ('prop_jp', '#33241c', '#e8b23a', 'enemies/air')):
        fr = []
        for f in range(4):
            a = np.zeros_like(x)
            for k in range(3):
                d = (th - (f / 4 * TAU / 3 + k * TAU / 3 + .35) + math.pi) % TAU - math.pi
                a += np.exp(-np.abs(d) / .30) * (d < 0) + np.exp(-(d / .06) ** 2) * (d >= 0)
            disc = (1 - ss(R - .5, R, r)) * ss(.6, 1.8, r)
            al = disc * (.14 + .66 * np.clip(a, 0, 1) * (1 - .35 * r / R)) + .20 * np.exp(-((r - R + .55) / .4) ** 2) * (r < R + .4)
            c = np.broadcast_to(hexc(blade), (H, W, 3)).copy()
            c = mix(c, hexc(tip), (ss(R - 2.0, R - 1.7, r) * .9)[..., None])
            gl = np.exp(-((th + 2.2) / .35) ** 2) * ss(3, 7, r) * (1 - ss(R - 3, R - 2, r))      # riflesso del sole
            c = mix(c, np.array([1., .97, .9]), (gl * .75)[..., None])
            al = np.clip(al + gl * .20 * disc, 0, .82)
            p = np.dstack([c * al[..., None], al]).reshape(H // sup, sup, W // sup, sup, 4).mean((1, 3))
            q = np.dstack([p[..., :3] / np.maximum(p[..., 3:], 1e-4), p[..., 3]])
            fr.append(Image.fromarray((np.clip(q, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA'))
        strip(fr).save(os.path.join(RADICE, folder, name + '.webp'), 'WEBP', lossless=True, method=6)
        manifest(folder, name, dict(file=name + '.webp', w=w, h=h, scale=sc, frames=4, d=2 * R, fps=24,
                                    note='disco dell’elica quasi di taglio, da mettere sopra l’aereo nei punti «props»; scala = props[i].d / d; i 4 fotogrammi in ciclo, non ruotare'))
    print('eliche fatte')


def motore():
    """gondola bruciata, da stendere sopra un motore distrutto del quadrimotore"""
    big = MODELLI['nightwing'](TS=.2)
    m = big.info['mpu']
    pl = PZ.Plane('motore', 1, 1, TS=1.)
    pl.LW, pl.wear = .07, 1.4
    lv = dict(top='#3a3b36', bot='#2a2927', rough=.8, split=-.4)
    w, h = 40, 76
    PZ.nacelle(pl, 0, .35, -31 * m, 1.18, 33 * m, lv, cowlc='#2b2a28', spin='#3a322c', pr=2.35, stain=0, n=14)
    R = np.random.default_rng(4)
    for g in pl.parts:
        if g.name in ('cowl', 'gondola') and g.paint:
            old = g.paint
            nu, nv, _ = g.pos.shape
            n = gaussian_filter(R.normal(size=(nu, nv)), (3, 4), mode='wrap')
            n = n / n.std()
            ctr = np.array([0, 0, .35])
            d = g.pos - ctr
            k = 1 - np.clip(n - .4, 0, 2) * (.10 if g.name == 'cowl' else .06)          # lamiere sfondate
            g.pos[..., 0], g.pos[..., 2] = d[..., 0] * k, .35 + d[..., 2] * k

            def f(T, old=old, name=g.name):
                old(T)
                T.metal[:] = 0
                a = noise(T.X * 1.1 + 3, T.S * .7, 1.1, 5, 5)
                b = noise(T.X * 2 + 9, T.S * 1.6, .8, 8, 4)
                T.put('#1b1816', .62 + .38 * ss(-.3, .3, a), .95)
                T.put('#59402f', ss(.25, .7, b) * .40, .8)                      # ruggine e vernice cotta
                T.put('#8b8377', ss(.60, .9, b) * .28, .6, .3)
                q = noise(T.X * 1.3 + 5, T.S, .62, 21, 3)
                T.put('#80776b', (ss(.44, .50, q) - ss(.50, .56, q)) * .55, .5, .5)
                hole = ss(.50, .56, q)
                T.put('#060504', hole, 1.)
                T.put('#b8441a', ss(.80, 1.05, q) * .75, 1.)                    # brace nel fondo
        else:
            continue
        g.paint = f
    for g in pl.parts:
        if getattr(g, 'blade', False):                                            # pale piegate
            r = np.hypot(g.pos[..., 0], g.pos[..., 2] - .35) / 2.35
            g.pos[..., 1] += r ** 2 * 1.1
    pl.info.update(sc=m, zr=0, mpu=m, w=w, h=h, scale=3)
    S.new_scene()
    root = S.build(pl, blades=True)
    root.matrix_world = Matrix.Rotation(math.pi, 4, 'Z')                          # stessa luce del nightwing
    S.light_top()
    S.camera_top(w, h, m)
    im = S.finish(S.shoot(w * 6, h * 6, 48), (w * 3, h * 3), rim=.22).transpose(Image.ROTATE_180)
    # fuliggine sull'ala attorno
    H, W = h * 3, w * 3
    yy, xx = np.mgrid[0:H, 0:W]
    x, y = (xx + .5) / 3 - w / 2, (yy + .5) / 3 - h / 2
    d = np.hypot(x / 13, (y - 4) / 27)
    n = noise(x, y, 9., 12, 4)
    so = np.clip((1 - ss(.55, 1.25, d + .22 * n)), 0, 1) * .72 * (1 - ss(w / 2 - 3, w / 2, np.abs(x))) * ss(-h / 2 + 2, -h / 2 + 20, y) * (1 - ss(h / 2 - 8, h / 2, y))
    bg = Image.fromarray(np.dstack([np.full((H, W), 20), np.full((H, W), 18), np.full((H, W), 17), so * 255]).astype(np.uint8), 'RGBA')
    bg.alpha_composite(im)
    bg.save(os.path.join(RADICE, 'enemies/air', 'nightwing_engine_dead.webp'), 'WEBP', lossless=True, method=6)
    manifest('enemies/air', 'nightwing_engine_dead', dict(file='nightwing_engine_dead.webp', w=w, h=h, scale=3, frames=1,
             note='gondola bruciata con fuliggine: si mette col centro sul punto «engines» del nightwing (stesso verso, muso in alto), e si spegne il disco dell’elica di quel motore'))


GIOSTRA = 24
EROE = 40           # gradi: il fotogramma 0 è la vista di tre quarti


def hangar(names, only=None, out=None, samples=24):
    for n in names:
        pl = MODELLI[n](TS=.85, hangar=True, LW=.013)
        pl.wear = .72
        S.new_scene()
        t = time.time()
        root = S.build(pl, blades=True)
        S.add_sun((-.55, -.55, .62), 4.6, (1., .87, .68), 6)               # chiave calda, davanti a sinistra
        S.add_sun((.80, .60, .42), 3.4, (.55, .78, 1.), 8)                 # controluce freddo
        S.add_sun((.35, -.85, .12), .7, (.80, .90, 1.), 30)                # riempimento basso
        S.world((.20, .27, .36), (.30, .38, .47), (.10, .11, .12), .60,
                [((-.5, -.45, .74), 14, (1., .93, .80), 5.), ((.7, .5, .5), 20, (.6, .82, 1.), 5.), ((.1, -.3, .95), 30, (1., 1., 1.), 3.)])
        c = bpy.data.cameras.new('cam')
        c.lens, c.sensor_width = 85, 36
        o = bpy.data.objects.new('cam', c)
        bpy.context.scene.collection.objects.link(o)
        bpy.context.scene.camera = o
        ext = max(pl.span, pl.length) * (1.045 if n != 'lightning' else 1.02)
        dist = ext * 85 / 36 * 1.03 + ext * .16
        el = math.radians(22)
        o.location = (0, -dist * math.cos(el), dist * math.sin(el))
        o.rotation_euler = (math.pi / 2 - el, 0, 0)
        fr = []
        for k in (range(GIOSTRA) if only is None else only):
            a = 180 + EROE + k * 360 / GIOSTRA                               # 180° = muso verso chi guarda
            root.matrix_world = Matrix.Rotation(math.radians(a), 4, 'Z') @ Matrix.Rotation(math.radians(0), 4, 'Y')
            fr.append(S.finish(S.shoot(900, 600, samples), (600, 400), rim=.10, sharp=.45, sat=1.08, con=1.06))
        print(n, 'hangar %.0fs' % (time.time() - t), flush=True)
        if out:
            for k, f in zip(only, fr):
                f.save(f'{out}/h_{n}_{k}.png')
            continue
        im = Image.new('RGBA', (3600, 1600))
        for k, f in enumerate(fr):
            im.paste(f, (k % 6 * 600, k // 6 * 400))
        f = os.path.join(RADICE, 'hangar', n + '.webp')
        im.save(f, 'WEBP', quality=88, alpha_quality=95, method=6)
        manifest('hangar', n, dict(file=n + '.webp', w=300, h=200, scale=2, frames=GIOSTRA, cols=6, rows=4, yaw_step=15,
                                   note='giostra dell’hangar in griglia 6×4 (riga per riga); il fotogramma 0 è la vista di tre quarti, poi 15° per fotogramma'))
        print(n, os.path.getsize(f) // 1024, 'KB', flush=True)


if __name__ == '__main__':
    cosa = sys.argv[1]
    arg = sys.argv[2].split(',') if len(sys.argv) > 2 else None
    if cosa == 'prova':
        ang = [float(x) for x in sys.argv[3].split(',')]
        for n in arg:
            for a, f in zip(ang, rolls(n, ang)[1]):
                f.save(f'{sys.argv[4]}/{n}_{int(a)}.png')
    elif cosa == 'fogli':
        fogli(arg or ALLEATI + NEMICI)
    elif cosa == 'manifest':
        fogli(arg or ALLEATI + NEMICI, False)
    elif cosa == 'hangar':
        if len(sys.argv) > 3:
            hangar(arg, [int(x) for x in sys.argv[3].split(',')], sys.argv[4])
        else:
            hangar(arg or ALLEATI)
    elif cosa == 'eliche':
        eliche()
    elif cosa == 'motore':
        motore()
