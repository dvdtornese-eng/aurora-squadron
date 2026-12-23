#!/usr/bin/env python3
"""Tara i voli della campagna lunga: li fa volare a due giocatori simulati e scrive scripts/sorties/sortie_tuning.gd.

    GODOT=~/godot/godot python3 tools/tara_voli.py <copia del progetto> tratti conta prova [prova ...] [--voli 1-10,33] [--partite 12] [--solo-stelle]

Si lancia su una COPIA del progetto già importata, mai nella cartella del repository; poi si riporta indietro il file scritto.
  tratti   da quale punto della mappa parte ogni volo
  conta    quante cose si riescono a fare in un volo intero: da lì le quantità
  prova    i voli come sono: soglie delle stelle, e una correzione a chi è fuori misura. Una seconda «prova» rifà solo i corretti
Un boss deve cadere entro un volo di BOSS_SECONDI: se no gli si toglie vita. Un volo facile non può finire prima di CORTO secondi.
I bersagli: un volo facile lo vince un principiante almeno 9 volte su 10; uno medio circa 7; uno difficile un giocatore medio da 5 a 8.
"""
import argparse, json, os, re, subprocess, sys, statistics as st
from concurrent.futures import ThreadPoolExecutor

FILE = "scripts/sorties/sortie_tuning.gd"
# Quanta parte di quello che c'è si chiede, per impegno: il resto del volo avanza e diventa punti.
QUOTA = {0: 0.58, 1: 0.70, 2: 0.80}
BOSS_SECONDI = 76
CORTO = 22


def quantile(v, q):
    v = sorted(v)
    i = q * (len(v) - 1)
    a = int(i)
    return v[a] + (v[min(a + 1, len(v) - 1)] - v[a]) * (i - a)


def leggi(prog):
    t = open(os.path.join(prog, FILE)).read()
    return t, {int(m[1]): json.loads(m[2]) for m in re.finditer(r"^\t(\d+): (\[.*\]),$", t, re.M)}


def scrivi(prog, testo, dati):
    righe = "".join("\t%d: %s,\n" % (k, json.dumps(v)) for k, v in sorted(dati.items()))
    testo = re.sub(r"(const FLIGHTS: Dictionary\[int, Array\] = \{\n).*?(^\})", lambda m: m[1] + righe + m[2], testo, flags=re.S | re.M)
    open(os.path.join(prog, FILE), "w").write(testo)


def lancia(prog, fase, voli, partite, processi):
    fette = [voli[i::processi * 3] for i in range(processi * 3)]
    if fase == "tratti":
        fette = [[v for v in voli if (v - 1) // 10 % processi == i] for i in range(processi)]
    def uno(k):
        if not fette[k]:
            return []
        env = dict(os.environ, XDG_DATA_HOME="/tmp/tara_%d" % k)
        os.makedirs(env["XDG_DATA_HOME"], exist_ok=True)
        r = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", prog, "--script", "res://tests/collaudo/tara_voli.gd", "--",
                            "fase=" + fase, "partite=%d" % partite, "voli=" + ",".join(map(str, fette[k]))], capture_output=True, text=True, env=env)
        if "SCRIPT ERROR" in r.stdout + r.stderr:
            sys.exit((r.stdout + r.stderr)[-3000:])
        return [json.loads(l[5:]) for l in r.stdout.splitlines() if l.startswith("TARA ")]
    with ThreadPoolExecutor(processi) as p:
        return [x for l in p.map(uno, range(len(fette))) for x in l]


def tonda(n):
    return n if n < 20 else round(n / 5) * 5 if n < 100 else round(n / 10) * 10


def main():
    a = argparse.ArgumentParser()
    a.add_argument("prog"); a.add_argument("fasi", nargs="+"); a.add_argument("--voli", default="")
    a.add_argument("--partite", type=int, default=12); a.add_argument("--processi", type=int, default=os.cpu_count())
    a.add_argument("--solo-stelle", action="store_true", help="misura le stelle e non corregge altro")
    o = a.parse_args()
    libro = open(os.path.join(o.prog, "scripts/sorties/sortie_book.gd")).read()
    righe = re.findall(r'^\t\t\["([^"]+)", ([EMH]),', libro, re.M)
    assert len(righe) % 10 == 0, len(righe)
    voli = []
    for p in (o.voli or "1-%d" % len(righe)).split(","):
        x = [int(n) for n in p.split("-")]
        voli += range(x[0], x[-1] + 1)
    for fase in o.fasi:
        testo, dati = leggi(o.prog)
        for v in range(1, len(righe) + 1):
            dati.setdefault(v, [((v - 1) % 10) * 2048.0, [], [8000, 12000], 0])
        esiti = lancia(o.prog, fase, voli, o.partite, o.processi)
        if fase == "tratti":
            for e in esiti:
                dati[e["id"]][0] = e["start"]
                if e["forza"] > 1 and e["voto"] < 0.5:
                    print("terreno scarso: volo", e["id"], e)
        per = {}
        for e in esiti:
            per.setdefault(e["id"], {})[e.get("livello")] = e
        if fase == "conta":
            for v, e in sorted(per.items()):
                fatica = "EMH".index(righe[v - 1][1])
                nov, med = e["novizio"]["fatti"], e["medio"]["fatti"]
                quanti = []
                for k in range(len(nov[0])):
                    n, m = [r[k] for r in nov], [r[k] for r in med]
                    tipo = righe[v - 1][0].split()[k]
                    if tipo.split(":")[0] in ("boss", "duel", "end"):
                        quanti.append(2 if tipo == "duel" or v == 200 else 1); continue
                    if tipo == "cages":
                        quanti.append(2 if quantile(n, 0.3) >= 2 else 1); continue
                    if tipo in ("escort", "defend"):
                        quanti.append(max(1, int(quantile(n, 0.3)))); continue
                    if fatica == 0: q = min(quantile(n, 0.08), st.median(n) * QUOTA[0])
                    elif fatica == 1: q = min(quantile(n, 0.30), quantile(m, 0.12), st.median(m) * QUOTA[1])
                    else: q = min(quantile(m, 0.35), st.median(m) * 0.92)
                    if len(nov[0]) == 2: q *= 0.9
                    quanti.append(max(1, int(tonda(int(q)))))
                dati[v][1] = quanti
                if min(quanti) < 3 and righe[v - 1][0].split(":")[0] not in ("boss", "duel", "end", "cages", "escort", "defend"):
                    print("pochi bersagli: volo %d %s %s  novizio %s medio %s" % (v, righe[v - 1][0], quanti, nov[:4], med[:4]))
        if fase == "prova":
            corretti = []
            for v, e in sorted(per.items()):
                fatica = "EMH".index(righe[v - 1][1])
                n, m = e["novizio"], e["medio"]
                vn, vm = n["vinti"] / o.partite, m["vinti"] / o.partite
                p = m["punti"] if len(m["punti"]) >= 4 else m["punti"] + n["punti"]
                if p:
                    due = round(quantile(p, 0.42) / 50) * 50
                    tre = max(due + 400, round((quantile(p, 0.76) * 1.02) / 50) * 50)
                    dati[v][2] = [due, tre]
                sec = m["secondi"] + n["secondi"]
                nota = ""
                troppo = {0: vn < 0.85, 1: vn < 0.55 or vm < 0.8, 2: vm < 0.45}[fatica]
                poco = {0: False, 1: False, 2: vm > 0.9 and vn > 0.8}[fatica]
                tipi = [t.split(":")[0] for t in righe[v - 1][0].split()]
                contati = [i for i, t in enumerate(tipi) if t not in ("boss", "duel", "end", "cages", "escort", "defend")]
                duello = tipi[0] in ("boss", "duel")
                lungo = duello and (not sec or st.median(sec) > BOSS_SECONDI)
                corto = bool(contati) and vn == 1 and vm == 1 and st.median(sec) < CORTO
                if o.solo_stelle:
                    pass
                elif duello and (troppo or lungo):
                    vita = (dati[v] + [1.0])[4]
                    taglio = min(1.0, BOSS_SECONDI * 0.92 / st.median(sec)) if sec else 0.6
                    dati[v][4:] = [round(max(0.2, vita * min(taglio, 0.75 if troppo else 1.0)), 2)]
                    nota = "  <- troppo lungo o difficile: vita %.2f" % dati[v][4]
                elif corto:
                    for i in contati:
                        dati[v][1][i] = int(tonda(max(dati[v][1][i] + 1, int(dati[v][1][i] * 1.5))))
                    nota = "  <- troppo corto"
                elif troppo or poco:
                    if contati and not (n["caduti"] + m["caduti"] > o.partite * 0.5 and troppo):
                        for i in contati:
                            q = dati[v][1][i]
                            dati[v][1][i] = max(1, int(tonda(min(q - 1, int(q * 0.9))))) if troppo else int(tonda(max(q + 1, int(q * 1.08))))
                    elif troppo and any(t in ("escort", "defend", "cages") for t in tipi) and dati[v][1][0] > 1:
                        dati[v][1][0] -= 1
                    else:
                        dati[v][3] += -1 if troppo else 1
                    nota = "  <- troppo difficile" if troppo else "  <- troppo facile"
                if nota:
                    corretti.append(v)
                print("%3d %-26s %s %-9s novizio %3d%% medio %3d%% cad %2d/%2d  sec %s  stelle %s%s" % (v, righe[v - 1][0], righe[v - 1][1], n["chiesti"], vn * 100, vm * 100,
                      n["caduti"], m["caduti"], "%2d-%2d" % (min(sec), max(sec)) if sec else "--", dati[v][2], nota))
        scrivi(o.prog, testo, dati)
        print("fase %s: %d voli" % (fase, len(voli)), flush=True)
        if fase == "prova":
            voli = corretti
            print("corretti:", *voli)
            if not voli:
                break


main()
