"""Cuoce nemici e boss inventati:  python cuoci.py <modulo> [id...] [--prova]

Ogni modulo (marea, mutazione, macchine, invasione, boss_*) registra i suoi soggetti con @soggetto o @figura:
  @soggetto(id, cartella, w, h, ...)  un corpo costruito in Blender: fn(k) riceve il modulo kit gia' pronto
  @figura(id, cartella, w, h, ...)    un pezzo piatto disegnato con numpy/PIL: fn(px) -> immagine RGBA larga px[0] x px[1]
Voci facoltative di @soggetto
  pxu       pixel per unita' (5 i piccoli, 4 i medi, 3 i boss)
  virate    gradi di rollio dei fotogrammi, con lo 0 in mezzo; (0,) per chi non si inclina
  verso     -1 (di base) per chi in gioco sta col muso in giu': la luce cotta torna giusta quando il gioco lo gira; 1 per chi non gira
  rig       pezzi che il gioco muove (docs/NEMICI.md, «Parti che si muovono»); gli altri campi di `voce` finiscono nel manifest
  detriti   False per chi non va in pezzi; tagli = dove si spezza (vedi produci.detriti)
  relitto   True: scrive anche <id>_dead, lo stesso corpo bruciato e sfondato (mezzi a terra e navi)
--prova non tocca gli asset: compone il soggetto con il suo rig su un fondo di mare in /tmp/bestiario/<id>.png.
"""
import importlib
import os
import sys
import time
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI, os.path.join(QUI, '..', 'sprite')]
import numpy as np
from PIL import Image
import banco as B

REGISTRO = {}
PROVA = '/tmp/bestiario'
FONDI = {'mare': (30, 84, 108), 'terra': (150, 132, 92), 'buio': (26, 28, 40)}


def soggetto(id, cartella, w, h, **k):
    def reg(fn):
        REGISTRO[id] = dict(id=id, cartella=cartella, w=w, h=h, fn=fn, tipo='corpo', **k)
        return fn
    return reg


def figura(id, cartella, w, h, **k):
    def reg(fn):
        REGISTRO[id] = dict(id=id, cartella=cartella, w=w, h=h, fn=fn, tipo='figura', **k)
        return fn
    return reg


def corpo(d, campioni):
    """Le pose del soggetto come immagini."""
    import kit as K
    B.nuovo(campioni)
    e = K.perno()
    d['fn'](K)
    import bpy
    for o in list(bpy.context.scene.objects):
        if o is not e and o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
            o.parent = e
    B.luce(d.get('verso', -1))
    prima, B.PXU = B.PXU, d.get('pxu', 4)
    foto = []
    for a in d.get('virate', (0,)):
        e.rotation_euler = (0, np.radians(a), 0)
        foto.append(B.nitido(B.scatta(d['w'], d['h'], 1.0, d.get('centro', (0, 0)), normali=False)[0], 60))
    B.PXU = prima
    return foto


def bruciato(im, seme=1):
    """Lo stesso soggetto dopo l'esplosione: carbone, squarci, qualche brace."""
    from tela import rumore
    x = np.asarray(im).astype(np.float32)
    h, w = x.shape[:2]
    n, m = rumore(h, w, max(8, w * .16), seme, 4), rumore(h, w, max(4, w * .05), seme + 1, 3)
    c = x[..., :3] * (.42 + .25 * m[..., None])
    c = c * (1 - .72 * np.clip(n * 1.5 - .3, 0, 1)[..., None]) + np.array([15, 13, 12]) * (.72 * np.clip(n * 1.5 - .3, 0, 1)[..., None])
    buco = np.clip((n - .80) * 14, 0, 1)
    orlo = np.clip(1 - abs(n - .80) * 34, 0, 1) * (m > .35)
    c = c * (1 - buco[..., None]) + np.array([5, 5, 6]) * buco[..., None]
    c = c * (1 - orlo[..., None]) + np.array([226, 92, 24]) * orlo[..., None]
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), x[..., 3]]).astype(np.uint8), 'RGBA')


def immagini(d, campioni):
    pxu = d.get('pxu', 4)
    if d['tipo'] == 'figura':
        im = d['fn']((round(d['w'] * pxu), round(d['h'] * pxu)))
        return im if isinstance(im, list) else [im]
    return corpo(d, campioni)


def monta(d, foto, t=0.35, zoom=3, fondo=None, campioni=10, cache={}):
    """Il soggetto col suo rig all'istante t, girato come lo vede chi gioca."""
    pxu = d.get('pxu', 4)
    lato = max(d['w'], d['h'], *[2 * (max(abs(p.get('x', 0)), abs(p.get('y', 0))) + REGISTRO[p['sprite']]['h'] * .8) for p in d.get('rig', ()) if p['sprite'] in REGISTRO] or [0])
    L = int(lato * pxu)
    tela = Image.new('RGBA', (L, L), (0, 0, 0, 0))

    def posa(im, x, y, gradi=0.0, sx=1.0, sy=1.0, alfa=1.0, somma=False):
        im = im.resize((max(1, round(im.width * abs(sx))), max(1, round(im.height * abs(sy)))), Image.LANCZOS)
        if sx < 0:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        im = im.rotate(-gradi, expand=True, resample=Image.BICUBIC)
        if alfa < 1:
            im.putalpha(im.getchannel('A').point(lambda v: int(v * alfa)))
        q = Image.new('RGBA', (L, L), (0, 0, 0, 0))
        q.paste(im, (round(L / 2 + x * pxu - im.width / 2), round(L / 2 + y * pxu - im.height / 2)))
        if somma:
            a, b = np.asarray(tela).astype(np.float32), np.asarray(q).astype(np.float32)
            a[..., :3] = np.clip(a[..., :3] + b[..., :3] * b[..., 3:] / 255, 0, 255)
            a[..., 3] = np.maximum(a[..., 3], b[..., 3] * .8)
            tela.paste(Image.fromarray(a.astype(np.uint8), 'RGBA'))
        else:
            tela.alpha_composite(q)

    def frusta(im, p, z, g, f, n=26):
        """La striscia (radice a sinistra, punta a destra) piegata lungo un'onda, a fettine."""
        lungo, k = p.get('lungo', z['w']), pxu / z.get('pxu', 4) * p.get('scala', 1.0)
        x, y, a = p.get('x', 0), p.get('y', 0), g
        for i in range(n):
            u = i / n
            a = g + p.get('ampiezza', 25) * u * np.sin(f - u * 4.0)
            q = im.crop((int(u * im.width), 0, int((u + 1.6 / n) * im.width), im.height))
            d = lungo / n
            mx, my = x + np.cos(np.radians(a)) * d * .8, y + np.sin(np.radians(a)) * d * .8
            posa(q, mx, my, a, lungo * pxu / im.width * 1.0, k)
            x, y = x + np.cos(np.radians(a)) * d, y + np.sin(np.radians(a)) * d

    def pezzi(sotto):
        for i, p in enumerate(d.get('rig', ())):
            if bool(p.get('sotto')) != sotto or p['sprite'] not in REGISTRO:
                continue
            z = REGISTRO[p['sprite']]
            if p['sprite'] not in cache:
                cache[p['sprite']] = immagini(z, campioni)[0]
            im = cache[p['sprite']]
            k = pxu / z.get('pxu', 4) * p.get('scala', 1.0)
            f, g, sx, sy, al = 2 * np.pi * (p.get('ritmo', 1.0) * t + p.get('fase', 0.0)), p.get('angolo', 0.0), 1.0, 1.0, 1.0
            m = p.get('moto', 'fermo')
            if m == 'gira':
                g += np.degrees(f)
            elif m == 'batte':
                sx = 1 - p.get('ampiezza', .5) * (.5 + .5 * np.sin(f))
            elif m in ('ondeggia', 'passo'):
                g += p.get('ampiezza', 12) * np.sin(f)
            elif m == 'pulsa':
                sx = sy = 1 + p.get('ampiezza', .15) * np.sin(f)
            fl = -1 if p.get('specchio') else 1
            if m != 'gira':
                g *= fl
            if m == 'frusta':
                frusta(im, p, z, g, f)
                continue
            if m == 'scorre':
                q = Image.new('RGBA', (im.width, round(p['lungo'] * z.get('pxu', 4))))
                for y in range(0, q.height, im.height):
                    q.paste(im, (0, y))
                im = q
            px, py = z.get('perno', (0, 0))
            a = np.radians(g)
            vx, vy = -px * fl * sx * p.get('scala', 1.0), -py * sy * p.get('scala', 1.0)
            posa(im, p.get('x', 0) + vx * np.cos(a) - vy * np.sin(a), p.get('y', 0) + vx * np.sin(a) + vy * np.cos(a), g, k * sx * fl, k * sy, al, p.get('somma', False))
    pezzi(True)
    posa(foto, 0, 0)
    pezzi(False)
    if d.get('verso', -1) < 0:
        tela = tela.rotate(180)
    f = Image.new('RGBA', (L, L), FONDI[fondo or d.get('fondo', 'mare')] + (255,))
    ombra = Image.new('RGBA', (L, L), (0, 0, 0, 0))
    ombra.putalpha(tela.getchannel('A').point(lambda v: int(v * .3)))
    f.alpha_composite(ombra.transform(ombra.size, Image.AFFINE, (1, 0, -L * .05, 0, 1, -L * .08)))
    f.alpha_composite(tela)
    k = zoom * 4 / pxu if d['w'] < 90 else 1.3 * 3 / pxu
    return f.resize((round(L * k), round(L * k)), Image.LANCZOS).convert('RGB')


def prova(d):
    os.makedirs(PROVA, exist_ok=True)
    t = time.time()
    foto = immagini({**d, 'virate': tuple(d.get('virate', (0,)))[len(d.get('virate', (0,))) // 2:][:3:2] or (0,)}, int(os.environ.get('CAMP', 10)))
    im = [monta(d, foto[0], .35), *[monta(d, f, .6) for f in foto[1:]]]
    im = im if len(im) > 1 or d['w'] > 90 or not d.get('rig') else [im[0], monta(d, foto[0], .6)]
    s = Image.new('RGB', (sum(i.width for i in im), im[0].height))
    x = 0
    for i in im:
        s.paste(i, (x, 0))
        x += i.width
    s.save(f'{PROVA}/{d["id"]}.png', compress_level=1)
    print('prova', d['id'], s.size, round(time.time() - t, 1), 's', flush=True)


def cuoci(d):
    import produci as P
    t = time.time()
    pxu, nome, cart = d.get('pxu', 4), d['id'], d['cartella']
    dove = os.path.join(P.RADICE, 'assets', cart)
    os.makedirs(dove, exist_ok=True)
    foto = immagini(d, int(os.environ.get('CAMP', 20)))
    if d['tipo'] == 'corpo' and any(P.tagliato(f) for f in foto):
        print('ATTENZIONE', nome, ': tocca il bordo, allarga w o h')
    foto = [B.sbordo(f) for f in foto]

    def salva(im, coda=''):
        im.save(os.path.join(dove, nome + coda + '.webp'), lossless=False, quality=92, alpha_quality=100, method=5)
        return nome + coda + '.webp'
    vir = list(d.get('virate', (0,)))
    foglio = P.striscia(foto)[0]
    a = np.asarray(foto[len(foto) // 2 if d['tipo'] == 'corpo' else 0].getchannel('A')) > 40
    xs, ys = np.nonzero(a.any(0))[0], np.nonzero(a.any(1))[0]
    voce = dict(file=salva(foglio), w=d['w'], h=d['h'], scale=pxu, frames=len(foto), level=vir.index(0) if d['tipo'] == 'corpo' else 0,
                span=round((xs[-1] - xs[0] + 1) / pxu, 1), length=round((ys[-1] - ys[0] + 1) / pxu, 1))
    if len(vir) > 1:
        voce['roll_deg'] = vir
    if d['tipo'] == 'corpo' and d.get('detriti', True):
        prima, B.PXU = B.PXU, pxu
        pezzi = P.detriti(foto[len(foto) // 2], dict(tagli_u=d.get('tagli')), seme=sum(map(ord, nome)))
        B.PXU = prima
        k = 1.0 if d['w'] < 90 else .6
        pezzi = [(a, p.resize((max(1, round(p.width * k)), max(1, round(p.height * k))), Image.LANCZOS), c) for a, p, c in pezzi]
        s, q = P.striscia([p for _, p, _ in pezzi], 2)
        voce['debris'] = dict(file=salva(s, '_debris'), scale=round(pxu * k, 3), parts=[dict(name=a, rect=r, x=c[0], y=c[1]) for (a, _, c), r in zip(pezzi, q)])
    if d.get('relitto'):
        rotto = dict(file=salva(bruciato(foto[len(foto) // 2]), '_dead'), w=d['w'], h=d['h'], scale=pxu, frames=1)
        if d.get('perno'):      # il rottame resta agganciato nello stesso punto
            rotto['pivot'] = list(d['perno'])
        P.manifest(cart, nome + '_dead', rotto)
    if d.get('rig'):
        voce['rig'] = d['rig']
    if d.get('perno'):
        voce['pivot'] = list(d['perno'])
    voce.update(d.get('voce', {}))
    P.manifest(cart, nome, voce)
    print('FATTO', nome, foglio.size, round(time.time() - t, 1), 's', flush=True)


if __name__ == '__main__':
    sys.modules['cuoci'] = sys.modules['__main__']
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    importlib.import_module(arg[0])
    altri = [a for a in sys.argv[1:] if a.startswith('--con=')]       # moduli da cui il rig prende i pezzi comuni
    for a in altri:
        importlib.import_module(a[6:])
    for id in arg[1:] or [i for i in REGISTRO]:
        (prova if '--prova' in sys.argv else cuoci)(REGISTRO[id])
