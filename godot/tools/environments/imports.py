#!/usr/bin/env python3
"""Regole di importazione degli scenari. Da eseguire dopo il primo import di file nuovi, poi reimportare:
    godot --headless --import && python3 tools/environments/imports.py && godot --headless --import
Suoli e mappe entrano come Image (si leggono dal gioco senza passare dalla scheda grafica); dati e atlanti come texture con mipmap."""
import pathlib, re
A = pathlib.Path(__file__).resolve().parents[2] / 'assets/environments'
IMMAGINE = '[remap]\n\nimporter="image"\ntype="Image"\n{uid}\n[deps]\n\nsource_file="{src}"\n\n[params]\n'
TEXTURE = {  # nome: (compressione 0 senza perdita / 2 memoria video, dato nel canale alfa)
    'ground/noise.png': (0, True), 'ground/water.png': (0, True), 'sky/veil.png': (0, True),
    'ground/strip_coral.png': (2, False), 'ground/strip_steel.png': (2, False), 'ground/strip_road.png': (2, False), 'ground/strip_rail.png': (2, False),
    'props/props.webp': (2, False), 'props/props_shadow.png': (0, False), 'sky/clouds.webp': (2, False)}
for f in sorted([*A.glob('ground/*.webp'), *A.glob('levels/*/*.png'), *A.glob('levels/*/*.webp')]):
    imp = f.with_name(f.name + '.import'); vecchio = imp.read_text() if imp.exists() else ''
    if 'importer="image"' in vecchio: continue
    uid = re.search(r'^uid=.*\n', vecchio, re.M)
    imp.write_text(IMMAGINE.format(uid=uid[0] if uid else '', src='res://' + f.relative_to(A.parents[1]).as_posix())); print('image', f.name)
for nome, (modo, dato) in TEXTURE.items():
    imp = A / (nome + '.import'); t = imp.read_text()
    for k, v in {'compress/mode': modo, 'compress/high_quality': str(modo == 2).lower(), 'mipmaps/generate': 'true',
                 'process/fix_alpha_border': str(not dato).lower(), 'detect_3d/compress_to': 0}.items():
        t = re.sub(rf'^{re.escape(k)}=.*$', f'{k}={v}', t, flags=re.M)
    imp.write_text(t)
