"""Gli autori delle musiche vanno nominati: lo chiede la loro licenza (CC BY 4.0). Ogni brano di tools/audio/musica/brani.py deve avere titolo e
autore nei crediti del gioco, in docs/CREDITI.md e in assets/audio/CREDITI.md, e ogni brano del gioco deve stare in brani.py.
Uso: python3 tests/audio/controlla_crediti.py   (esce con 0 o 1; non serve installare niente)"""
import json, os, sys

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
    if 'creativecommons.org/licenses/by/4.0' not in testo:
        difetti.append(f'{file}: manca il collegamento alla licenza')
for nome, b in brani.BRANI.items():
    if b['licenza'] not in ('CC BY 4.0', 'CC0 1.0'):
        difetti.append(f"{nome}: licenza «{b['licenza']}» da controllare")
for cartella in ('musica', 'musica_web'):
    suonati = set(json.load(open(f'{RADICE}/assets/audio/{cartella}/musica.json')))
    if suonati != set(brani.NOMI):
        difetti.append(f'{cartella}: brani diversi da brani.py: {sorted(suonati ^ set(brani.NOMI))}')
print('\n'.join(difetti) or f'TUTTO BENE: {len(brani.NOMI)} brani, tutti con il loro autore')
sys.exit(bool(difetti))
