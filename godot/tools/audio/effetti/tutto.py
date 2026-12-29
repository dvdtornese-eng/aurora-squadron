"""Rigenera tutti gli effetti (seme fisso) e scrive la sezione Effetti di CREDITI.md. Uso: python tutto.py"""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import glob, os, json
import lib, gen_armi, gen_esplosioni, gen_ambiente, gen_interfaccia, gen_capitoli, gen_arsenale

for f in glob.glob(f"{lib.OUT}/*.wav") + glob.glob(f"{lib.OUT}*/*.ogg"):
    os.remove(f)
for m in (gen_armi, gen_esplosioni, gen_ambiente, gen_interfaccia, gen_capitoli, gen_arsenale):
    m.tutto()
    print(m.__name__, 'fatto', flush=True)

righe = {}
for p, eventi in lib.usati.items():
    racc = os.path.basename(os.path.dirname(p))
    righe.setdefault(racc, []).append((os.path.basename(p).replace('__', '/'), sorted(eventi)))
testo = ['## Effetti', '',
         'Tutti i file di `assets/audio/effetti/` sono montati a strati da registrazioni CC0 e da sintesi fatta da noi',
         '(transienti, colpi gravi, rimbombi, campanelli, ottoni, sirena del cicalino, carta, ticchettii radio, aria).',
         'Gli script che li rigenerano usano un seme fisso.', '',
         'Registrazioni: libreria di effetti sonori di Hollywood raccolta da Craig Smith, University of Southern California (USC),',
         'pubblicata su archive.org con licenza **CC0 1.0** (https://creativecommons.org/publicdomain/zero/1.0/).', '']
for racc in sorted(righe):
    testo.append(f'### {racc} — CC0 1.0 (https://archive.org/details/{racc})')
    testo.append('')
    for nome, ev in sorted(righe[racc]):
        testo.append(f'- `{nome}` → {", ".join(ev)}')
    testo.append('')
sezione = '\n'.join(testo).rstrip() + '\n'
dest = os.path.join(os.path.dirname(lib.OUT), 'CREDITI.md')
vecchio = open(dest).read() if os.path.exists(dest) else '# Crediti audio — Aurora Squadron 2D\n'
if '\n## Effetti' in vecchio:
    a = vecchio.index('\n## Effetti')
    b = vecchio.find('\n## ', a + 4)
    nuovo = vecchio[:a + 1] + sezione + ('' if b < 0 else vecchio[b:])
else:
    nuovo = vecchio.rstrip() + '\n\n' + sezione
open(dest, 'w').write(nuovo)
json.dump(sorted(set(lib.tratti)), open(LAVORO+'/cache/effetti/tratti.json', 'w'))
print('CREDITI scritto,', len(lib.usati), 'sorgenti')
