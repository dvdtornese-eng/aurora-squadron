"""Regole di importazione di aerei, nemici, boss e hangar. Dopo il primo import di file nuovi:
    godot --headless --import && python3 strumenti/sprite/importa.py && godot --headless --import
Mipmap su tutto (gli sprite si vedono rimpiccioliti e girati); le normali non si comprimono e non si convertono.
Nemici e boss in WebP con perdita, come gli aerei: senza, i pacchi della versione web crescono di molti MB.
L'hangar si vede quasi a misura piena: niente mipmap e WebP con perdita, per non appesantire la versione web."""
import pathlib
import re
A = pathlib.Path(__file__).resolve().parents[2] / 'assets'
n = 0
for c in ('aircraft', 'enemies/raiders', 'enemies/ground', 'enemies/sea', 'enemies/rig', 'enemies/mutation', 'enemies/machines', 'enemies/invasion', 'enemies/rocks', 'bosses', 'zombies', 'hangar'):
    for f in sorted((A / c).glob('*.import')):
        t = v = f.read_text()
        regole = {'mipmaps/generate': 'true'}
        if c == 'hangar':
            regole = {'mipmaps/generate': 'false', 'compress/mode': 1, 'compress/lossy_quality': 0.75}
        elif c == 'aircraft':
            regole.update({'compress/mode': 1, 'compress/lossy_quality': 0.85})
        elif (c.startswith('enemies') or c == 'zombies') and not f.name.endswith('_n.webp.import') and not f.name.startswith('wake_noise'):
            regole.update({'compress/mode': 1, 'compress/lossy_quality': 0.85})
        elif c == 'bosses':
            regole.update({'compress/mode': 1, 'compress/lossy_quality': 0.9})
        if f.name.endswith('_n.webp.import'):
            regole.update({'compress/normal_map': 2, 'process/fix_alpha_border': 'false'})
        for k, x in regole.items():
            t = re.sub(rf'^{re.escape(k)}=.*$', f'{k}={x}', t, flags=re.M)
        if t != v:
            f.write_text(t)
            n += 1
print('regole scritte in', n, 'file')
