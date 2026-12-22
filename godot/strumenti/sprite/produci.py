"""Produce gli sprite degli aerei: python produci.py modulo [modulo...]   (SOLO=id,id per farne solo alcuni)

Per ogni soggetto scrive, nella cartella e con i nomi che il gioco gia' legge (docs/CONTRATTO-ASSET.md):
  <id>.webp          striscia di 9 fotogrammi, rollio da -40 a +40 gradi (indice 4 = livellato, indice 0 = ala sinistra giu')
  <id>_n.webp        normali della stessa striscia, a meta' misura (stesse UV)
  <id>_roll.webp     il resto del giro, da 60 a 300 gradi a passi di 20 (13 fotogrammi), per tonneau e abbattimento
  <id>_debris.webp   i pezzi bruciati dell'abbattimento, uno accanto all'altro
  <id>_damaged.webp  (e _damaged_n) la striscia dell'aereo colpito, solo per chi ha lo stato 'distrutto'
  manifest.json      la voce del soggetto: punti di attacco in unita' logiche, y in giu'

Voci di META
  id, nome, cartella, apertura_m / apertura_u = metri veri e unita' con cui si cuoce (a 4 px l'una)
  riquadro_u = (larghezza, altezza) del fotogramma, centro_u = punto del mezzo che sta al centro (di solito (0, 0))
  verso: 1 se in gioco sta col muso in su, -1 se vola col muso in giu' (la luce cotta si gira di conseguenza)
  tonneau: False per chi non fa mai il giro completo; stati: ('distrutto',) richiama costruisci(stato='distrutto')
  punti: bocche, eliche, fumo, punte_ala, scarichi, in metri nel sistema del modello (y verso il muso)
  facoltative: virate = gradi dei fotogrammi (dispari, con lo 0 in mezzo) al posto dei 9 soliti; pxu = pixel per unita' di
  questo soggetto; voce = campi in piu' per il manifest; pezzi_extra = [(nome, x, y, mezzo_x, mezzo_y)] in unita', pezzi
  ovali in piu' fra i detriti
"""
import fcntl
import importlib
import json
import os
import sys
import time
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI]
import bpy
import numpy as np
from PIL import Image
import banco as B
from tela import rumore

RADICE = os.environ.get('GODOT_RADICE', os.path.abspath(os.path.join(QUI, '..', '..')))
CAMP = int(os.environ.get('CAMP', 18))
VIRATA = list(range(-40, 41, 10))
GIRO = list(range(60, 301, 20))
LIMITE = 4096                      # lato massimo di un'immagine: oltre, molti telefoni non la caricano
CARTELLE = dict(aircraft='aircraft', enemies='enemies/air', bosses='enemies/air', zombies='zombies')
# pixel per unita' di gioco: chi e' piccolo in campo si cuoce piu' fitto, cosi' resta nitido anche su schermi grandi
FITTO = dict(hornet=5, raptor=5, wasp=5, reaper=5, lancer=5, ghost=5.5, gunship=3.6, hammer=3.6, reaper_ace=3, reaper_ace_lunga=3, reaper_ace_ki43=3,
             raptor_verde=5, wasp_grigio=5, hornet_grigio=5, lancer_metallo=5)   # seconde livree (mezzi/livree2.py)


def punti(meta, u):
    """Punti dal modello (metri, y verso il muso) al gioco (unita' logiche, y in giu'). u = unita' per metro."""
    P = lambda c: [[round(p[0] * u, 1), round(-p[1] * u, 1), round((p[2] if len(p) > 2 else 0) * u, 1)] for p in meta.get(c, ())]
    d = dict(props=[dict(x=round(e['x'] * u, 1), y=round(-e['y'] * u, 1), z=round(e['z'] * u, 1), d=round(2 * e['r'] * u, 1)) for e in meta.get('eliche', ())],
             guns=P('bocche'), exhausts=P('scarichi'), wingtips=P('punte_ala'), smoke=P('fumo'))
    if meta.get('fiamma'):      # colore delle fiammate di notte, se non e' quello di un motore vero
        d['flame'] = meta['fiamma']
    return d


def pose(meta, angoli):
    e = bpy.data.objects.get('perno') or B.perno()
    mpu = meta['apertura_m'] / meta['apertura_u']
    col, nor = [], []
    for a in angoli:
        e.rotation_euler = (0, np.radians(a), 0)
        c, n = B.scatta(*meta['riquadro_u'], mpu, meta.get('centro_u', (0, 0)))
        col.append(B.sbordo(B.nitido(c)))
        nor.append(n)
    return col, nor


def tagliato(col):
    """Il soggetto tocca il bordo del fotogramma? Allora il riquadro e' troppo stretto."""
    a = np.asarray(col.getchannel('A'))
    return max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max()) > 40


def detriti(im, meta, seme=3):
    """Spezza la posa dritta in ali, muso, coda e centro, con bordi strappati e bruciati."""
    x = np.asarray(im).astype(np.float32)
    H, W = x.shape[:2]
    a = x[..., 3]
    ys, xs = np.nonzero(a > 40)
    cx, y0, y1 = W / 2, ys.min(), ys.max()
    span = xs.max() - xs.min()
    n1, n2 = (rumore(H, W, 9, seme + i, 3) - .5 for i in (0, 1))
    X = np.arange(W)[None, :] + n1 * 16
    Y = np.arange(H)[:, None] + n2 * 16
    t = meta.get('tagli_u') or {}
    dx = t.get('ala', .17 * span / B.PXU) * B.PXU
    ym = y0 + (y1 - y0) * t.get('muso', .24)
    yc = y0 + (y1 - y0) * t.get('coda', .66)
    zone = [('wing_l', X < cx - dx), ('wing_r', X > cx + dx), ('nose', (abs(X - cx) <= dx) & (Y < ym)),
            ('mid', (abs(X - cx) <= dx) & (Y >= ym) & (Y < yc)), ('tail', Y >= yc)]
    # la coda prende anche gli impennaggi, larghi piu' della fusoliera
    out = []
    from scipy.ndimage import distance_transform_edt, label
    presi = np.zeros((H, W), bool)
    extra = []
    for nome, ex, ey, rx, ry in meta.get('pezzi_extra', ()):
        ovale = ((X - W / 2 - ex * B.PXU) / (rx * B.PXU)) ** 2 + ((Y - H / 2 - ey * B.PXU) / (ry * B.PXU)) ** 2 < 1
        extra.append((nome, ovale))
        presi |= ovale
    for nome, z in zone[::-1] + extra:
        if nome in dict(extra):
            pass
        elif nome != 'tail':
            z = z & ~presi
        presi |= z
        m = z & (a > 8)
        # via le schegge staccate: resta solo il pezzo grande
        eti, n = label(m)
        if n > 1:
            quanti = np.bincount(eti.ravel())
            z = z & ~((quanti < .12 * quanti[1:].max())[eti] & (eti > 0))
            m = z & (a > 8)
        if m.sum() < 30:
            continue
        # distanza dal taglio (non dal contorno del mezzo): li' la lamiera e' bruciata
        d = distance_transform_edt(z)
        brucia = np.clip(1 - d / 7, 0, 1)[..., None] * .92
        soot = np.clip(n1 + n2 + .25, 0, 1)[..., None] * .55
        c = x[..., :3] * (1 - soot) + np.array([26, 21, 18]) * soot
        c = c * (1 - brucia) + np.array([20, 15, 12]) * brucia
        brace = (np.clip(1 - abs(d - 2.2) / 1.4, 0, 1) * (n1 > .02))[..., None]
        c = c * (1 - brace) + np.array([255, 120, 32]) * brace
        aa = np.where(z, a, 0)
        yy, xx = np.nonzero(aa > 8)
        bx = (max(0, xx.min() - 2), max(0, yy.min() - 2), min(W, xx.max() + 3), min(H, yy.max() + 3))
        p = Image.fromarray(np.dstack([np.clip(c, 0, 255), aa]).astype(np.uint8), 'RGBA').crop(bx)
        out.append((nome, p, [round(((bx[0] + bx[2]) / 2 - W / 2) / B.PXU, 2), round(((bx[1] + bx[3]) / 2 - H / 2) / B.PXU, 2)]))
    return out


def striscia(foto, margine=0):
    """Fotogrammi affiancati. margine > 0 solo per i pezzi di misure diverse (detriti)."""
    W = sum(f.width + 2 * margine for f in foto)
    H = max(f.height for f in foto) + 2 * margine
    if W > LIMITE:                  # il gioco ricava la scala dalla larghezza: basta rimpicciolire i fotogrammi
        k = LIMITE // len(foto)
        foto = [f.resize((k, round(f.height * k / f.width)), Image.LANCZOS) for f in foto]
        W, H = k * len(foto), foto[0].height
    s, q, x = Image.new(foto[0].mode, (W, H)), [], margine
    for f in foto:
        s.paste(f, (x, margine))
        q.append([x, margine, f.width, f.height])
        x += f.width + 2 * margine
    return s, q


def manifest(cartella, nome, voce):
    """Aggiorna una voce del manifest, col blocco: piu' cotture possono girare insieme."""
    p = os.path.join(RADICE, 'assets', cartella, 'manifest.json')
    with open(os.path.join(B.TMP, 'manifest.lock'), 'w') as l:
        fcntl.flock(l, fcntl.LOCK_EX)
        d = json.load(open(p)) if os.path.exists(p) else {}
        vecchia = d.get(nome, {})
        # chi ha gia' misurato gli scarichi li tiene, riportati alla nuova misura
        if voce.get('exhausts') == [] and vecchia.get('exhausts'):
            k = voce['span'] / vecchia['span']
            voce['exhausts'] = [[round(v * k, 1) for v in p3] for p3 in vecchia['exhausts']]
        d[nome] = voce
        with open(p, 'w') as f:
            json.dump(dict(sorted(d.items())), f, ensure_ascii=False, indent=1)
            f.write('\n')


def produci(meta, costruisci):
    prima = B.PXU
    B.PXU = meta.get('pxu', prima)
    try:
        _produci(meta, costruisci)
    finally:
        B.PXU = prima


def _produci(meta, costruisci):
    t = time.time()
    nome, cart = meta['id'], CARTELLE[meta.get('cartella', 'enemies')]
    os.makedirs(os.path.join(RADICE, 'assets', cart), exist_ok=True)

    def salva(im, coda, perdita=False):
        f = nome + coda + '.webp'
        im.save(os.path.join(RADICE, 'assets', cart, f), lossless=not perdita, quality=90 if perdita else 60, alpha_quality=100, method=4)
        return f
    B.nuovo(CAMP)
    m = costruisci() or meta
    m = {**meta, **m, 'id': nome}
    B.luce(meta.get('verso', 1))
    virata = meta.get('virate', VIRATA)
    livello = virata.index(0)
    col, nor = pose(meta, virata)
    if any(tagliato(c) for c in col):
        print('ATTENZIONE', nome, ': il soggetto tocca il bordo, allarga riquadro_u')
    fitto = FITTO.get(nome, B.PXU)
    w, h = col[0].size
    ys, xs = np.nonzero(np.asarray(col[livello].getchannel('A')) > 40)
    u = meta['apertura_u'] / meta['apertura_m'] * B.PXU / fitto
    voce = dict(file=salva(striscia(col)[0], ''), w=round(w / fitto, 2), h=round(h / fitto, 2), scale=fitto, px=[w, h], frames=len(virata), level=livello, roll_deg=virata,
                **punti(m, u), span=round(meta['apertura_m'] * u, 1), length=round((ys.max() - ys.min() + 1) / fitto, 1),
                prop_sprite='prop_us' if cart == 'aircraft' else 'prop_jp')
    n = striscia(nor)[0]
    voce['normal'] = salva(n.resize((n.width // 2, n.height // 2), Image.BOX), '_n', True)
    if meta.get('tonneau', True):
        voce['roll'] = dict(file=salva(striscia(pose(meta, GIRO)[0])[0], '_roll'), frames=len(GIRO), roll_deg=GIRO)
    d = detriti(col[livello], meta)
    s, q = striscia([p for _, p, _ in d], 2)
    voce['debris'] = dict(file=salva(s, '_debris'), parts=[dict(name=a, rect=r, x=round(c[0] * B.PXU / fitto, 1), y=round(c[1] * B.PXU / fitto, 1)) for (a, _, c), r in zip(d, q)])
    if 'distrutto' in meta.get('stati', ()):
        B.nuovo(CAMP)
        costruisci(stato='distrutto')
        B.luce(meta.get('verso', 1))
        c2, n2 = pose(meta, virata)
        n = striscia(n2)[0]
        voce['damaged'] = dict(file=salva(striscia(c2)[0], '_damaged'), normal=salva(n.resize((n.width // 2, n.height // 2), Image.BOX), '_damaged_n', True))
    voce['note'] = meta['nome'] + ('' if meta.get('verso', 1) > 0 else '. Muso in alto nel foglio: in gioco si gira di 180 gradi, la luce e\' gia\' cotta per quel verso')
    voce.update(meta.get('voce', {}))
    manifest(cart, nome, voce)
    print('FATTO', nome, round(time.time() - t, 1), 's', flush=True)


if __name__ == '__main__':
    solo = os.environ.get('SOLO')
    for nome in sys.argv[1:]:
        m = importlib.import_module('mezzi.' + nome)
        voci = getattr(m, 'PEZZI', None) or {m.META['id']: (m.META, m.costruisci)}
        for k, (meta, fn) in voci.items():
            if solo and k not in solo.split(','):
                continue
            produci(meta, fn)
