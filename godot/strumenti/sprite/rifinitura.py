"""Ultima mano agli aerei dei piloti: il sole accende cofano, vetri e bordi d'attacco, e le lamiere si staccano dal mare.

    python3 rifinitura.py <cartella con gli originali> [aereo...]      # basta: numpy, pillow, scipy

Legge i fogli appena cotti da produci.py (non quelli gia' rifiniti: la mano si darebbe due volte) e scrive in assets/aircraft. Forma,
misure e trasparenza non cambiano, quindi manifest, vernici dell'officina e pacchi web restano com'erano."""
import os
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

DOVE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'aircraft'))
SOLE = np.array([-.42, .55, .72])        # in alto a sinistra, come in banco.py
SOLE = SOLE / np.linalg.norm(SOLE)
MEZZO = SOLE + [0, 0, 1]
MEZZO = MEZZO / np.linalg.norm(MEZZO)


def nitido(c, a, raggio, quanto):
    """Contrasto fra vicini, senza aloni: fuori dalla sagoma non c'e' niente da confrontare."""
    peso = gaussian_filter(a, raggio) + 1e-4
    largo = np.stack([gaussian_filter(c[..., k] * a, raggio) / peso for k in range(3)], -1)
    return c + (c - largo) * quanto


def rifinisci(foglio, normali=None):
    f = np.asarray(foglio.convert('RGBA'), np.float32) / 255
    c, a = f[..., :3], f[..., 3]
    c = nitido(nitido(c, a, 5, .30), a, 1.0, .28)
    c = np.clip(c, 0, 1) ** .92
    if normali is not None:
        n = np.asarray(normali.convert('RGB').resize(foglio.size, Image.BICUBIC), np.float32) / 127.5 - 1
        n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-5
        lustro = np.clip(n @ MEZZO, 0, 1) ** 38
        orlo = np.clip(1 - n[..., 2], 0, 1) ** 1.6 * np.clip(n[..., :2] @ np.array([-.6, .8]), 0, 1)
        luce = np.clip(lustro * .30 + orlo * .45, 0, .5)[..., None]
        c = 1 - (1 - np.clip(c, 0, 1)) * (1 - luce * np.array([1.0, .96, .86]))      # la luce si somma senza bruciare
    f = np.dstack([np.clip(c, 0, 1), a])
    return Image.fromarray((f * 255 + .5).astype(np.uint8), 'RGBA')


if __name__ == '__main__':
    da, chi = sys.argv[1], sys.argv[2:]
    for n in sorted(os.listdir(da)):
        if n.endswith('_n.webp') and (not chi or n[:-7] in chi):
            nome = n[:-7]
            for fine in ('', '_roll'):
                p = os.path.join(da, nome + fine + '.webp')
                rifinisci(Image.open(p), Image.open(os.path.join(da, n)) if fine == '' else None).save(os.path.join(DOVE, nome + fine + '.webp'), lossless=True, exact=False, method=6)
            print(nome, flush=True)
