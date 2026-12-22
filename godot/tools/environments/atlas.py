"""Raccoglie gli sprite di scenario in un atlante unico (colore) e uno a meta' risoluzione (ombre).

Uso: python3 atlas.py CARTELLA_OGGETTI     -> assets/environments/props/props.webp, props_shadow.png, props.json
props.json: {nome: [indice, x, y, w, h, ax, ay, ox, oy, ow, oh, oax, oay, altezza]}  pixel dell'atlante; ax/ay = ancora dentro il ritaglio.
"""
import sys, os, glob, json, numpy as np
from PIL import Image
QUI = os.path.dirname(os.path.abspath(__file__)); USCITA = os.path.join(QUI, '..', '..', 'assets', 'environments', 'props')
SCARTA = {f'hangar_01_r{a}' for a in ('045', '135', '225', '315')}
PAD = 3

def impacca(rett, W, H):
    """skyline semplice: rett = [(w,h)], ritorna le posizioni"""
    ordine = sorted(range(len(rett)), key=lambda i: (-rett[i][1], -rett[i][0])); cielo = np.zeros(W, np.int32); pos = [None] * len(rett)
    for i in ordine:
        w, h = rett[i]; meglio = None
        from numpy.lib.stride_tricks import sliding_window_view
        m = sliding_window_view(cielo, w).max(1); x = int(np.argmin(m)); y = int(m[x])
        if y + h > H: raise SystemExit(f'atlante pieno: {i} {w}x{h}')
        cielo[x:x + w] = y + h; pos[i] = (x, y)
    print('altezza usata', cielo.max(), 'di', H); return pos

def main(base):
    voci = []
    for p in sorted(glob.glob(f'{base}/natura/*.json') + glob.glob(f'{base}/uomo/*.json')):
        d = json.load(open(p)); n = d.get('nome') or os.path.basename(p)[:-5]
        if d.get('tessera') or n in SCARTA: continue
        a = Image.open(p[:-5] + '.png').convert('RGBA'); b = a.getchannel('A').point(lambda v: 255 if v > 6 else 0).getbbox()
        s = np.asarray(Image.open(p[:-5] + '_ombra.png').convert('L')).astype(np.float32)
        s = np.clip((s - 44) / (255 - 44), 0, 1); s = Image.fromarray((s * 255).astype(np.uint8)); so = s.point(lambda v: 255 if v > 4 else 0).getbbox() or (0, 0, 2, 2)   # toglie il velo grigio del denoiser
        voci.append((n, a.crop(b), (a.width / 2 - b[0], a.height / 2 - b[1]), s.crop(so), (s.width / 2 - so[0], s.height / 2 - so[1]), d['alt']))
    P = impacca([(v[1].width + 2 * PAD, v[1].height + 2 * PAD) for v in voci], 2048, 2048); O = impacca([(v[3].width + 2 * PAD, v[3].height + 2 * PAD) for v in voci], 1024, 2048)
    A = Image.new('RGBA', (2048, 2048)); S = Image.new('L', (1024, 2048)); dati = {}
    for i, (v, p, o) in enumerate(zip(voci, P, O)):
        A.paste(v[1], (p[0] + PAD, p[1] + PAD)); S.paste(v[3], (o[0] + PAD, o[1] + PAD))
        dati[v[0]] = [i, p[0] + PAD, p[1] + PAD, v[1].width, v[1].height, round(v[2][0], 1), round(v[2][1], 1), o[0] + PAD, o[1] + PAD, v[3].width, v[3].height, round(v[4][0], 1), round(v[4][1], 1), v[5]]
    # il colore si allarga sotto l'alfa zero: niente bordi scuri quando la texture viene rimpicciolita
    a = np.asarray(A).copy(); from scipy import ndimage as nd
    idx = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True); a[..., :3] = a[idx[0], idx[1], :3]
    os.makedirs(USCITA, exist_ok=True); Image.fromarray(a).save(f'{USCITA}/props.webp', quality=93, method=6, exact=True); S.save(f'{USCITA}/props_shadow.png', optimize=False)
    json.dump(dati, open(f'{USCITA}/props.json', 'w'), separators=(',', ':')); print(len(voci), 'sprite', os.path.getsize(f'{USCITA}/props.webp') // 1024, 'KB')

if __name__ == '__main__': main(sys.argv[1])
