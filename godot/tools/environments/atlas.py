"""Raccoglie gli sprite di scenario in un atlante unico (colore) e uno a meta' risoluzione (ombre).

Uso: python3 atlas.py CARTELLA_OGGETTI [mondo ...]   -> assets/environments/props/props.webp, props_shadow.png, props.json
     con uno o piu' mondi (chiavi di MONDI) fa i loro atlanti, piu' piccoli, in props/<mondo>/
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
# atlanti dei mondi inventati: nome = immagine resa, oppure (immagine, tinta RGB, saturazione): cosi' gli oggetti del Pacifico rinascono bruciati, marci o gelati
_n = lambda *g: {f'{b}_{i:02d}': None for b, q in g for i in range(1, q + 1)}
_t = lambda col, sat, **g: {f'{k}_{i:02d}': (f'{b}_{i:02d}', col, sat) for k, (b, q) in g.items() for i in range(1, q + 1)}
_r = lambda col, sat, *nomi: {n: (n, col, sat) for n in nomi}
MONDI = {
    'pacific_bonus': _n(('colonne', 3), ('bomba', 2), ('fumarola', 1), ('ossidiana', 2)) | _t((.42, .40, .42), .3, basalto=('roccia', 6)) | _t((.38, .33, .32), .2, arso=('albero_secco', 3)),
    'mutation': _n(('fungo', 4), ('tentacolo', 3), ('bulbi', 2), ('rovo', 2), ('cristallo_tox', 2), ('corallone', 2)) | _t((.92, .50, 1.15), .9, mutalbero=('albero', 4)) | _t((.55, .95, 1.15), .8, mutapalma=('palma', 4)) | _t((.62, .60, .58), .35, secco=('albero_secco', 3)) | _t((.60, .62, .66), .5, scoglio=('scoglio', 4))
        | _r((.92, .80, .66), .8, 'relitto_nave_01_r000', 'relitto_nave_01_r045', 'relitto_nave_01_r120', 'relitto_trasporto_01_r030', 'relitto_trasporto_01_r100', 'relitto_chiatta_01_r000', 'relitto_chiatta_01_r135', 'relitto_aereo_01_r120', 'relitto_aereo_02_r000')
        | _r((.80, .82, .66), .6, 'capanna_01_r045', 'capanna_02_r135', 'capanna_03', 'fusti_01', 'fusti_02', 'detriti_mare_01', 'detriti_mare_02', 'detriti_mare_03'),
    'mutation_bonus': _n(('seracco', 2), ('cristallo_ice', 2), ('cupola', 1), ('parabola', 1)) | _t((1.15, 1.2, 1.25), .7, roccia_neve=('roccia_neve', 4)) | _t((1.5, 1.9, 2.0), .35, gelato=('tentacolo', 3)) | _r((1.1, 1.15, 1.2), .6, 'relitto_aereo_01_r240', 'serbatoio_02', 'casse_01', 'casse_02', 'antenna_01'),
    'machines': _n(('rottami', 3), ('ingranaggio', 2), ('traliccio', 2), ('palazzo', 5), ('auto', 3), ('ciminiera', 1), ('server', 3), ('nucleo', 2), ('torre_macchina', 1)) | _t((1.25, .86, .66), .9, roccia_rossa=('roccia', 5)) | _t((.95, .85, .75), .6, secco=('albero_secco', 3))
        | _r((.86, .50, .34), .35, 'relitto_aereo_01_r000', 'relitto_aereo_02_r120') | _r((.95, .86, .78), .8, 'serbatoio_01', 'serbatoio_02', 'fusti_01', 'fusti_03', 'casse_02', 'antenna_01', 'bruciato_01', 'bruciato_02'),
    'machines_bonus': _n(('masso_luna', 3), ('lander', 1), ('cupola', 1), ('pannelli', 2), ('parabola', 1), ('cristallo_al', 3)) | _r((1.1, 1.1, 1.12), .2, 'serbatoio_02', 'casse_02', 'antenna_01'),
    'invasion': _n(('corno', 3), ('cristallo_al', 3), ('alveare', 2), ('portale', 1), ('uova', 2), ('fiore', 3)) | _t((.70, .55, .85), .5, roccia_viola=('roccia', 5)),
    'japan': _n(('tenshu', 2), ('yagura', 1), ('mura', 4), ('porta', 1), ('goten', 3), ('minka', 4), ('pagoda', 1), ('santuario', 1), ('torii', 1), ('ponterosso', 2), ('sakura', 3), ('pino', 3), ('lanterna', 1), ('sasso', 2)),
    'invasion_bonus': {f'asteroide_{i:02d}': None for i in range(1, 8)} | {f'cometa_{i:02d}': (f'cristallo_al_{i:02d}', (1, 1, 1), 1) for i in (1, 3)} | _n(('stazione', 2))}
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

def tinge(im, col, sat):
    a = np.asarray(im).astype(np.float32); g = a[..., :3] @ np.array([.30, .59, .11], np.float32); a[..., :3] = np.clip((g[..., None] + (a[..., :3] - g[..., None]) * sat) * np.array(col, np.float32), 0, 255); return Image.fromarray((a + .5).astype(np.uint8))

def main(base, mondo=None):
    voci = []; LARGO, ALTO = (1024, 2048) if mondo else (2048, 2048); USCITA_ = os.path.join(USCITA, mondo) if mondo else USCITA
    tutti = {os.path.basename(p)[:-5]: p for c in ('natura', 'uomo') + (('mondi', 'giappone') if mondo else ()) for p in glob.glob(f'{base}/{c}/*.json')}
    scelti = {n: (v or (n, None, 1)) for n, v in MONDI[mondo].items()} if mondo else {n: (n, None, 1) for n in tutti if n not in SCARTA}
    for n, (origine, col, sat) in sorted(scelti.items()):
        p = tutti[origine]; d = json.load(open(p))
        if d.get('tessera'): continue
        a = Image.open(p[:-5] + '.png').convert('RGBA'); a = tinge(a, col, sat) if col else a; b = a.getchannel('A').point(lambda v: 255 if v > 6 else 0).getbbox()
        s = np.asarray(Image.open(p[:-5] + '_ombra.png').convert('L')).astype(np.float32)
        s = np.clip((s - 44) / (255 - 44), 0, 1); s = Image.fromarray((s * 255).astype(np.uint8)); so = s.point(lambda v: 255 if v > 4 else 0).getbbox() or (0, 0, 2, 2)   # toglie il velo grigio del denoiser
        voci.append((n, a.crop(b), (a.width / 2 - b[0], a.height / 2 - b[1]), s.crop(so), (s.width / 2 - so[0], s.height / 2 - so[1]), d['alt']))
    P = impacca([(v[1].width + 2 * PAD, v[1].height + 2 * PAD) for v in voci], LARGO, ALTO); O = impacca([(v[3].width + 2 * PAD, v[3].height + 2 * PAD) for v in voci], LARGO // 2, ALTO + 176)
    ombre = ALTO // 2 + 176
    if mondo: su = lambda pos, i: -(-max(q[1] + v[i].height + 2 * PAD for q, v in zip(pos, voci)) // 64) * 64; ALTO, ombre = su(P, 1), su(O, 3)
    A = Image.new('RGBA', (LARGO, ALTO)); S = Image.new('L', (LARGO // 2, ombre)); dati = {}
    for i, (v, p, o) in enumerate(zip(voci, P, O)):
        A.paste(v[1], (p[0] + PAD, p[1] + PAD)); S.paste(v[3], (o[0] + PAD, o[1] + PAD))
        dati[v[0]] = [i, p[0] + PAD, p[1] + PAD, v[1].width, v[1].height, round(v[2][0], 1), round(v[2][1], 1), o[0] + PAD, o[1] + PAD, v[3].width, v[3].height, round(v[4][0], 1), round(v[4][1], 1), v[5]]
    # il colore si allarga sotto l'alfa zero: niente bordi scuri quando la texture viene rimpicciolita
    a = np.asarray(A).copy(); from scipy import ndimage as nd
    idx = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True); a[..., :3] = a[idx[0], idx[1], :3]
    os.makedirs(USCITA_, exist_ok=True); Image.fromarray(a).save(f'{USCITA_}/props.webp', quality=93, method=6, exact=True); S.save(f'{USCITA_}/props_shadow.png', optimize=False)
    json.dump(dati, open(f'{USCITA_}/props.json', 'w'), separators=(',', ':')); print(mondo or 'Pacifico', (LARGO, ALTO), ombre, len(voci), 'sprite', os.path.getsize(f'{USCITA_}/props.webp') // 1024, 'KB')

if __name__ == '__main__':
    for m in sys.argv[2:] or [None]: main(sys.argv[1], m)
