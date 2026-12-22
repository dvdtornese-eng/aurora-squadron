#!/usr/bin/env python3
"""Cuoce mezzi di terra, navi e boss.

  python mezzi.py terra                 tutti i mezzi di terra (o: mare, boss)
  python mezzi.py terra tank_hull truck solo quelli
  python mezzi.py terra --bozza DIR     prova veloce, senza toccare gli asset
  python mezzi.py terra --manifest      riscrive solo il manifest

Variabile MEZZI_THREADS = quanti processori usare (2 di base).
"""
import importlib, json, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
QUI = os.path.dirname(os.path.abspath(__file__)); RAD = os.path.abspath(os.path.join(QUI, '..', '..'))
GRUPPI = {'terra': ('mezzi_terra', 'assets/enemies/ground', 4), 'mare': ('mezzi_mare mezzi_navi', 'assets/enemies/sea', 4), 'boss': ('mezzi_boss mezzi_portaerei mezzi_incrociatore mezzi_corazzata mezzi_torrette', 'assets/bosses', 3)}

# torretta che ogni nave boss monta sugli anelli (campo "turret" del manifest)
TORRETTE = {'carrier': 'turret_aa', 'cruiser': 'turret_203', 'battleship': 'turret_356'}


def main():
    arg = sys.argv[1:]; g = arg.pop(0); bozza = None; solo_m = False
    if '--bozza' in arg: i = arg.index('--bozza'); bozza = arg[i + 1]; del arg[i:i + 2]
    if '--manifest' in arg: arg.remove('--manifest'); solo_m = True
    modulo, cart, scala = GRUPPI[g]; PEZZI = {n: p for m in modulo.split() for n, p in importlib.import_module(m).PEZZI.items()}; fuori = bozza or os.path.join(RAD, cart)
    os.makedirs(fuori, exist_ok=True)
    if not solo_m:
        from mezzi_kit import Kit
        for n in arg or list(PEZZI):
            w, h, fn, ko, so, nota = PEZZI[n][:6]; t = time.time()
            k = Kit(w, h, scala, seme=sum(map(ord, n)), **ko); fn(k)
            k.scatta(os.path.join(fuori, n + '.png'), **{**(dict(ss=2, campioni=20) if bozza else {}), **so})
            if len(PEZZI[n]) > 7: PEZZI[n][7](os.path.join(fuori, n + '.png'))       # rifinitura propria del pezzo
            print('cotto', n, round(time.time() - t, 1), 's', flush=True)
    if not bozza:
        man = {}
        for n, p in PEZZI.items():
            if os.path.exists(os.path.join(fuori, n + '.png')):
                man[n] = {'file': n + '.png', 'w': p[0], 'h': p[1], 'scale': scala, 'frames': 1, **(p[6] if len(p) > 6 else {}), 'note': p[5]}
                torre = next((t for pre, t in TORRETTE.items() if n.startswith(pre)), None)
                if torre: man[n]['turret'] = torre
        with open(os.path.join(fuori, 'manifest.json'), 'w') as f: json.dump(man, f, ensure_ascii=False, indent=1); f.write('\n')


main()
