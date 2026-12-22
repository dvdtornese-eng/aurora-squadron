#!/usr/bin/env python3
"""Regole di importazione degli scenari. Da eseguire dopo il primo import di file nuovi, poi reimportare:
    godot --headless --import && python3 tools/environments/imports.py && godot --headless --import
Suoli e mappe restano file WebP così come sono (li apre SceneryMap.picture): convertiti da Godot peserebbero il quintuplo e la versione
web si scarica. I riquadri dei terreni entrano come Image, atlanti e dati come texture WebP con mipmap."""
import pathlib, re
A = pathlib.Path(__file__).resolve().parents[2] / 'assets/environments'
IMMAGINE = '[remap]\n\nimporter="image"\ntype="Image"\n{uid}\n[deps]\n\nsource_file="{src}"\n\n[params]\n'
DIRETTO = '[remap]\n\nimporter="keep"\n'
TEXTURE = {  # nome: (compressione 0 senza perdita / 1 WebP, qualità, dato nel canale alfa)
    'ground/noise.png': (1, .85, True), 'ground/water.png': (1, .92, True), 'sky/veil.png': (1, .85, True),
    'ground/strip_coral.png': (1, .8, False), 'ground/strip_steel.png': (1, .8, False), 'ground/strip_road.png': (1, .8, False),
    'ground/strip_rail.png': (1, .8, False), 'props/props.webp': (1, .85, False), 'props/props_shadow.png': (0, 1, False),
    'ground/strip_asphalt.png': (1, .8, False), 'sky/clouds.webp': (1, .8, False),
    **{f'props/{d.name}/{f}': v for d in A.glob('props/*/') for f, v in (('props.webp', (1, .85, False)), ('props_shadow.png', (0, 1, False)))}}
for f in sorted([*A.glob('ground/*.webp'), *A.glob('levels/*/*.webp')]):
    f.with_name(f.name + '.import').write_text(DIRETTO)
for f in sorted(A.glob('levels/*/*.png')):
    imp = f.with_name(f.name + '.import'); vecchio = imp.read_text() if imp.exists() else ''
    if 'importer="image"' in vecchio: continue
    uid = re.search(r'^uid=.*\n', vecchio, re.M)
    imp.write_text(IMMAGINE.format(uid=uid[0] if uid else '', src='res://' + f.relative_to(A.parents[1]).as_posix())); print('image', f.name)
for nome, (modo, qualita, dato) in TEXTURE.items():
    imp = A / (nome + '.import'); t = imp.read_text()
    for k, v in {'compress/mode': modo, 'compress/lossy_quality': qualita, 'compress/high_quality': 'false', 'mipmaps/generate': 'true',
                 'process/fix_alpha_border': str(not dato).lower(), 'detect_3d/compress_to': 0}.items():
        t = re.sub(rf'^{re.escape(k)}=.*$', f'{k}={v}', t, flags=re.M)
    imp.write_text(t)
