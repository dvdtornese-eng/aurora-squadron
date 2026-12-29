#!/usr/bin/env python3
"""Misura la campagna con giocatori simulati e assegna a ogni quadro il suo pezzo di mappa.

    GODOT=~/godot/godot python3 tools/tara_voli.py <copia del progetto> tratti|taglio|misura|campagna [--voli 11,12] [--partite 8] [--livelli novizio,medio,esperto]

Si lancia su una COPIA del progetto già importata, mai nella cartella del repository.
  tratti     scrive scripts/sorties/sortie_tuning.gd: da quale punto della mappa parte ogni quadro. Si rifà quando se ne aggiunge uno
  taglio     scrive nello stesso file di quanti gradi ogni quadro va spostato perché chi usa tutto quello che ha prenda il voto che ci si aspetta lì.
             Si rifà quando cambiano nemici, armi o comandi: --giri volte, ogni volta partendo da dove era arrivato
  misura     ogni quadro com'è disegnato, o spostato di --passo gradi
  campagna   la campagna intera con `Pacer` che impara: che cosa trova un principiante, un giocatore medio, uno esperto
Che cosa ci si aspetta: docs/SORTITE.md, «La difficoltà».
"""
import argparse, json, os, re, subprocess, sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

FILE = "scripts/sorties/sortie_tuning.gd"
TETTO = {True: (-7.0, 7.0), False: (-6.0, 6.0)}      # gradi di taglio al massimo, coi boss e senza
PRIMI = 0.5                                           # quelli in più al primo quadro: chi comincia deve trovare strada libera
SCALA = {True: 9.0, False: 6.0}                       # gradi per ogni punto di voto che manca o avanza


def lancia(prog, k, argomenti):
    env = dict(os.environ, XDG_DATA_HOME="/tmp/tara_%d_%d" % (os.getpid(), k))      # due tarature insieme non si toccano
    os.makedirs(env["XDG_DATA_HOME"], exist_ok=True)
    r = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", prog, "--script", "res://tests/collaudo/tara_voli.gd", "--", *argomenti],
                       capture_output=True, text=True, env=env)
    if "SCRIPT ERROR" in r.stdout + r.stderr:
        sys.exit((r.stdout + r.stderr)[-3000:])
    return [json.loads(l[5:]) for l in r.stdout.splitlines() if l.startswith("TARA ")]


def media(v):
    v = list(v)
    return sum(v) / len(v) if v else 0.0


def scrivi(prog, tabella, dati, forma):
    dove = os.path.join(prog, FILE)
    righe = "".join(forma % kv for kv in sorted(dati.items()))
    testo = re.sub(r"(const %s: Dictionary\[int, float\] = \{).*?\n\}" % tabella, lambda m: m[1] + "\n" + righe + "}", open(dove).read(), flags=re.S)
    open(dove, "w").write(testo)


def leggi(prog, tabella):
    testo = open(os.path.join(prog, FILE)).read().split("const %s:" % tabella)[1].split("\n}")[0]
    return {int(k): float(v) for k, v in re.findall(r"^\t(\d+): ([-\d.]+),$", testo, re.M)}


def taglio(o, ids):
    """Ogni giro fa volare chi spende subito bombe e missili (se è giusto per lui, nessuno trova il cielo vuoto) e sposta ogni quadro verso il voto giusto, sempre meno. Vale la media degli ultimi giri."""
    dati = leggi(o.prog, "TRIM")
    storia = defaultdict(list)
    for giro in range(o.giri):
        lavori = [["fase=misura", "voli=%d" % v, "livelli=scaltro", "partite=%d" % o.partite, "seme=%d" % (1000 * (giro + 1))] for v in ids]
        with ThreadPoolExecutor(o.processi) as p:
            gruppi = list(p.map(lambda kv: lancia(o.prog, kv[0] % o.processi, kv[1]), enumerate(lavori)))
        scarti = []
        for g in gruppi:
            e = g[0]
            scarto = media(x["voto"] for x in g) - e["atteso"]
            scarti.append(abs(scarto))
            basso, alto = TETTO[e["boss"]]
            alto = PRIMI + (alto - PRIMI) * min(1.0, 2.0 * (e["n"] - 1) / 49)
            dati[e["id"]] = min(alto, max(basso, dati.get(e["id"], 0.0) + scarto * SCALA[e["boss"]] / (1 + giro * 0.5)))
            storia[e["id"]].append(dati[e["id"]])
        print("giro %d: scarto medio dal voto atteso %.3f" % (giro + 1, media(scarti)), flush=True)
        scrivi(o.prog, "TRIM", dati, "\t%d: %.2f,\n")
    for v in ids:
        dati[v] = media(storia[v][o.giri // 2:])
    scrivi(o.prog, "TRIM", dati, "\t%d: %.2f,\n")


def main():
    a = argparse.ArgumentParser()
    a.add_argument("prog"); a.add_argument("fase", choices=["tratti", "taglio", "misura", "campagna"]); a.add_argument("--voli", default="")
    a.add_argument("--partite", type=int, default=8); a.add_argument("--giri", type=int, default=4); a.add_argument("--processi", type=int, default=os.cpu_count())
    a.add_argument("--passo", default="0", help="gradi in più o in meno, in «misura»"); a.add_argument("--prova", help="altri valori di Pacer: HEAT, HIDE, CROWD, AID, RUSH, due numeri l'uno"); a.add_argument("--livelli", default="novizio,medio,esperto"); a.add_argument("--grezzo", help="file dove scrivere tutte le righe")
    o = a.parse_args()
    libro = open(os.path.join(o.prog, "scripts/sorties/sortie_book.gd")).read().split("const TYPES")[0]
    ids = []
    for riga in libro.splitlines():
        m = re.match(r"^\t(\d+): \[", riga)
        if m:
            posto, k = int(m[1]), 0
        elif riga.startswith('\t\t{"name"'):
            k += 1
            ids.append(posto * 10 + k)
    if o.voli:
        ids = [int(v) for v in o.voli.split(",")]
    if o.fase == "taglio":
        return taglio(o, ids)
    livelli = o.livelli.split(",")
    if o.fase == "campagna":
        lavori = [["livelli=" + l, "partite=1", "seme=%d" % (100 + i)] for l in livelli for i in range(o.partite)]
    elif o.fase == "misura":
        lavori = [["voli=%d" % v, "livelli=" + l, "partite=%d" % o.partite, "passo=" + o.passo] + (["prova=" + o.prova] if o.prova else []) for v in ids for l in livelli]
    else:
        lavori = [["voli=%d" % (p * 10 + 1)] for p in sorted({v // 10 for v in ids})]
    with ThreadPoolExecutor(o.processi) as p:
        esiti = [x for l in p.map(lambda kv: lancia(o.prog, kv[0] % o.processi, ["fase=" + o.fase, *kv[1]]), enumerate(lavori)) for x in l]
    if o.grezzo:
        open(o.grezzo, "w").write("\n".join(map(json.dumps, esiti)))
    if o.fase == "tratti":
        dati = leggi(o.prog, "START")
        for e in esiti:
            dati[e["id"]] = e["start"]
            if e["forza"] > 1 and e["voto"] < 0.5:
                print("terreno scarso:", e)
        scrivi(o.prog, "START", dati, "\t%d: %s,\n")
        print("tratti:", len(esiti))
        return
    per = defaultdict(list)
    for e in esiti:
        per[e["n"], e["livello"]].append(e)
    print("  n   id tipo       " + "".join("| %-34s" % l for l in livelli))
    for n in sorted({k[0] for k in per}):
        riga = ""
        for l in livelli:
            v = per.get((n, l), [])
            if not v:
                riga += "| %-34s" % "-"
                continue
            vinti = [e for e in v if e["vinto"]]
            ordini = [min(1.0, x[1] / x[2]) for e in vinti for x in e["ordini"]]
            riga += "| vinti %3d%% colpi %3.1f ord %3d%% %s" % (100 * len(vinti) / len(v), media(e["colpi"] for e in vinti), 100 * media(ordini),
                                                         ("passo %+.1f" % media(e["passo"] for e in v)) if "passo" in v[0] else "sec %3d   " % media(e["secondi"] for e in vinti))
        e = next(x for x in esiti if x["n"] == n)
        print("%3d %4d %-10s%s %s" % (n, e["id"], e["tipo"], "B" if e["boss"] else " ", riga))
    for l in livelli:
        v = [e for e in esiti if e["livello"] == l]
        print("%-8s vinti %3d%%  stelle %.2f  tempo %d s" % (l, 100 * media(e["vinto"] for e in v), media(e["stelle"] for e in v if e["vinto"]), media(e["secondi"] for e in v if e["vinto"])))


main()
