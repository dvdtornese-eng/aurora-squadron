"""Le musiche sono tutte CC0 e i loro autori si nominano lo stesso. Ogni brano di tools/audio/musica/brani.py deve avere titolo e
autore nei crediti del gioco, in docs/CREDITI.md e in assets/audio/CREDITI.md, e ogni brano del gioco deve stare in brani.py.
Lo stesso per gli autori dei caratteri.
Uso: python3 tests/audio/controlla_crediti.py   (esce con 0 o 1; non serve installare niente)"""
import glob, json, os, sys

sys.dont_write_bytecode = True
RADICE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'))
sys.path.insert(0, RADICE + '/tools/audio/musica')
import brani

difetti = []
for file in ('scripts/ui/credits_screen.gd', 'docs/CREDITI.md', 'assets/audio/CREDITI.md'):
    testo = open(f'{RADICE}/{file}', encoding='utf-8').read()
    for nome in brani.NOMI:
        voce = brani.voce(nome)
        chi = voce.get('autore', 'ACE-Step').split(' (')[0]
        for cosa in ([voce['titolo']] if 'autore' in voce else []) + [chi]:
            if cosa not in testo:
                difetti.append(f'{file}: manca «{cosa}» ({nome})')
    if 'creativecommons.org/publicdomain/zero/1.0' not in testo:
        difetti.append(f'{file}: manca il collegamento alla licenza')
for nome, b in brani.BRANI.items():
    if b['licenza'] != 'CC0 1.0':
        difetti.append(f"{nome}: licenza «{b['licenza']}» da controllare")
for cartella in ('musica', 'musica_web'):
    suonati = set(json.load(open(f'{RADICE}/assets/audio/{cartella}/musica.json')))
    if suonati != set(brani.NOMI):
        difetti.append(f'{cartella}: brani diversi da brani.py: {sorted(suonati ^ set(brani.NOMI))}')
schermata = open(f'{RADICE}/scripts/ui/credits_screen.gd', encoding='utf-8').read()
for file in sorted(glob.glob(f'{RADICE}/assets/fonts/OFL-*.txt')):      # anche i caratteri: la licenza OFL vuole l'avviso degli autori
    autore = open(file, encoding='utf-8').readline().split(' (')[0].strip()
    if autore not in schermata:
        difetti.append(f'credits_screen.gd: manca «{autore}»')
print('\n'.join(difetti) or f'TUTTO BENE: {len(brani.NOMI)} brani, tutti con il loro autore')
sys.exit(bool(difetti))
