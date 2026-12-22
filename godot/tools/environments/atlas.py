"""Raccoglie gli sprite di scenario in un atlante unico (colore) e uno a meta' risoluzione (ombre).

Uso: python3 atlas.py CARTELLA_OGGETTI     -> assets/environments/props/props.webp, props_shadow.png, props.json
props.json: {nome: [indice, x, y, w, h, ax, ay, ox, oy, ow, oh, oax, oay, altezza]}  pixel dell'atlante; ax/ay = ancora dentro il ritaglio.
"""
import sys, os, glob, json, numpy as np
from PIL import Image
QUI = os.path.dirname(os.path.abspath(__file__)); USCITA = os.path.join(QUI, '..', '..', 'assets', 'environments', 'props')
# rotazioni che nessun livello usa: fuori dall'atlante, pesano e basta. Restano quelle speculari a una usata (servono ai giri di mappa specchiati).
SCARTA = {f'{n}_01_r{a}' if n[-1] != '2' and n[-1] != '3' else f'{n}_r{a}' for n, r in {
    'baracca': '045 135', 'baracca_02': '045 090 135', 'baracca_03': '000 045 090 135', 'barca': '000 135 225', 'barca_02': '045 135 180 225 315',
    'barca_03': '045 135 180 225 315', 'capanna_02': '000', 'chiesa': '000 090', 'hangar': '045 135 180 225 315', 'palafitta': '090', 'palafitta_02': '045 135',
    'piazzola': '180', 'piazzola_02': '000', 'ponte': '045 090 135', 'pontile': '000 090', 'quonset': '045 135', 'quonset_02': '045 090 135', 'tenda_02': '045',
    'tenda_grande': '000 045 090 135', 'terrapieno': '000 180', 'torre': '000'}.items() for a in r.split()}
LARGO, ALTO = 2048, 2048
PAD = 3

def impacca(rett, W, H):
    """skyline: rett = [(w,h)], ritorna le posizioni. Prova diversi ordini di inserimento e tiene il piu' compatto."""
    from numpy.lib.stride_tricks import sliding_window_view
    r = np.random.default_rng(7); base = np.array([h for _, h in rett], float); meglio = (1e9, None)
    for prova in range(60):
        ordine = np.argsort(-base * (1 if prova == 0 else r.uniform(.72, 1.28, len(rett)))); cielo = np.zeros(W, np.int32); pos = [None] * len(rett)
        for i in ordine:
            w, h = rett[i]; m = sliding_window_view(cielo, w).max(1); x = int(np.argmin(m)); pos[i] = (x, int(m[x])); cielo[x:x + w] = m[x] + h
        if cielo.max() < meglio[0]: meglio = (int(cielo.max()), pos)
    print('altezza usata', meglio[0], 'di', H)
    if meglio[0] > H: raise SystemExit('atlante pieno')
    return meglio[1]

def main(base):
    voci = []
    for p in sorted(glob.glob(f'{base}/natura/*.json') + glob.glob(f'{base}/uomo/*.json')):
        d = json.load(open(p)); n = d.get('nome') or os.path.basename(p)[:-5]
        if d.get('tessera') or n in SCARTA: continue
        a = Image.open(p[:-5] + '.png').convert('RGBA'); b = a.getchannel('A').point(lambda v: 255 if v > 6 else 0).getbbox()
        s = np.asarray(Image.open(p[:-5] + '_ombra.png').convert('L')).astype(np.float32)
        s = np.clip((s - 44) / (255 - 44), 0, 1); s = Image.fromarray((s * 255).astype(np.uint8)); so = s.point(lambda v: 255 if v > 4 else 0).getbbox() or (0, 0, 2, 2)   # toglie il velo grigio del denoiser
        voci.append((n, a.crop(b), (a.width / 2 - b[0], a.height / 2 - b[1]), s.crop(so), (s.width / 2 - so[0], s.height / 2 - so[1]), d['alt']))
    P = impacca([(v[1].width + 2 * PAD, v[1].height + 2 * PAD) for v in voci], LARGO, ALTO); O = impacca([(v[3].width + 2 * PAD, v[3].height + 2 * PAD) for v in voci], LARGO // 2, ALTO // 2 + 176)
    A = Image.new('RGBA', (LARGO, ALTO)); S = Image.new('L', (LARGO // 2, ALTO // 2 + 176)); dati = {}
    for i, (v, p, o) in enumerate(zip(voci, P, O)):
        A.paste(v[1], (p[0] + PAD, p[1] + PAD)); S.paste(v[3], (o[0] + PAD, o[1] + PAD))
        dati[v[0]] = [i, p[0] + PAD, p[1] + PAD, v[1].width, v[1].height, round(v[2][0], 1), round(v[2][1], 1), o[0] + PAD, o[1] + PAD, v[3].width, v[3].height, round(v[4][0], 1), round(v[4][1], 1), v[5]]
    # il colore si allarga sotto l'alfa zero: niente bordi scuri quando la texture viene rimpicciolita
    a = np.asarray(A).copy(); from scipy import ndimage as nd
    idx = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True); a[..., :3] = a[idx[0], idx[1], :3]
    os.makedirs(USCITA, exist_ok=True); Image.fromarray(a).save(f'{USCITA}/props.webp', quality=93, method=6, exact=True); S.save(f'{USCITA}/props_shadow.png', optimize=False)
    json.dump(dati, open(f'{USCITA}/props.json', 'w'), separators=(',', ':')); print(len(voci), 'sprite', os.path.getsize(f'{USCITA}/props.webp') // 1024, 'KB')

if __name__ == '__main__': main(sys.argv[1])
