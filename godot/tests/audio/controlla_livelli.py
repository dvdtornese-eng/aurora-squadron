#!/usr/bin/env python3
"""Misura le registrazioni di registra_livello.gd: python3 -I controlla_livelli.py CARTELLA [quadri…]   (numpy, scipy, pyloudnorm)

Per ogni quadro: passaggi tra i brani, buchi di musica, cuciture dei cicli, volumi per fase, quanto gli effetti coprono la musica,
quanto la musica è velata o aperta, bilancio destra/sinistra, suoni più frequenti e quanto si ripetono.
"""
import json
import sys
import warnings
from collections import Counter

import numpy as np
import pyloudnorm

SR = 44100
PASSO = SR // 20          # finestre da 50 ms per cercare i buchi
metro = pyloudnorm.Meter(SR)
warnings.filterwarnings("ignore")


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-9))


def lufs(x):
    return metro.integrated_loudness(x.astype(np.float64)) if len(x) > SR else float("nan")


def livelli(x):
    n = len(x) // PASSO
    return db(np.sqrt((x[:n * PASSO] ** 2).reshape(n, -1).mean(1)))


def controlla(cartella, q):
    radice = f"{cartella}/q{q:02d}"
    righe = [json.loads(r) for r in open(radice + ".jsonl")]
    bus = {b: np.fromfile(f"{radice}_{b}.f32", np.float32).reshape(-1, 2) for b in ("Master", "Musica", "Effetti", "Interfaccia")}
    durata = len(bus["Master"]) / SR
    fasi = [(r["t"], r["fase"], r["quadro"]) for r in righe if "fase" in r]
    brani = [(r["t"], r["brano"]) for r in righe if "brano" in r]
    stato = [r for r in righe if "tensione" in r]
    print(f"\n===== QUADRO {q}: {durata:.0f} s =====")
    print("fasi  ", "  ".join(f"{t:.1f} {n}({k})" for t, n, k in fasi))
    print("brani ", "  ".join(f"{t:.1f} {b or '-'}" for t, b in brani))

    # Buchi: musica sotto -55 dB per più di 0,15 s dopo il primo brano
    m = livelli(bus["Musica"])
    zitto = np.r_[0, (m < -55).astype(int), 0]
    da, a = np.flatnonzero(np.diff(zitto) > 0), np.flatnonzero(np.diff(zitto) < 0)
    buchi = [(i / 20, (j - i) / 20) for i, j in zip(da, a) if j - i >= 3 and i / 20 > brani[0][0] + 0.3]
    print("buchi ", buchi or "nessuno")

    # Cuciture: dove la posizione torna indietro senza cambio di brano
    cuciture = []
    for r, s in zip(stato, stato[1:]):
        cambio = any(r["t"] - 0.3 < t <= s["t"] + 0.3 for t, _ in brani)
        if s["pos"] < r["pos"] - 5 and not cambio:
            i = int((s["t"] - s["pos"]) * 20)
            attorno = np.r_[m[max(0, i - 40):max(0, i - 6)], m[i + 6:i + 40]]
            cuciture.append((round(i / 20, 1), round(float(m[max(0, i - 6):i + 6].min() - np.percentile(attorno, 10)), 1)))
    print("giri  ", f"{len(cuciture)}, calo alla cucitura in dB: {[c for _, c in cuciture]}")

    # Volumi per fase
    fine = [t for t, _, _ in fasi[1:]] + [durata]
    for (t, nome, k), u in zip(fasi, fine):
        if u - t < 2:
            continue
        p = slice(int(t * SR), int(u * SR))
        v = {b: lufs(x[p]) for b, x in bus.items()}
        print(f"  {nome:5s}({k}) {u - t:6.1f} s  " + "  ".join(f"{b} {x:6.1f}" for b, x in v.items()) + f"  picco {db(np.abs(bus['Master'][p]).max()):.1f}")

    # Effetti contro musica, finestre di 3 s
    d = []
    for i in range(int(brani[0][0] * SR) + SR, len(bus["Master"]) - 3 * SR, 3 * SR):
        d.append(db(np.sqrt((bus["Effetti"][i:i + 3 * SR] ** 2).mean())) - db(np.sqrt((bus["Musica"][i:i + 3 * SR] ** 2).mean())))
    print(f"effetti meno musica (dB): 10% {np.percentile(d, 10):.1f}  metà {np.median(d):.1f}  90% {np.percentile(d, 90):.1f}; coperta oltre 6 dB nel {100 * np.mean(np.array(d) > 6):.0f}% del tempo")
    e = bus["Effetti"]
    print(f"effetti sinistra meno destra: {db(np.sqrt((e[:, 0] ** 2).mean())) - db(np.sqrt((e[:, 1] ** 2).mean())):.1f} dB; campioni oltre 0 dB sul Master: {int((np.abs(bus['Master']) > 1).sum())}")
    corsa = [r["tensione"] for r in stato if r["t"] < next((t for t, n, _ in fasi if n == "WARN"), durata)]
    if corsa:
        c = np.array(corsa)
        print(f"musica in volo: velata {100 * np.mean(c <= 0.02):.0f}%  a metà {100 * np.mean((c > 0.02) & (c < 0.1)):.0f}%  aperta {100 * np.mean(c >= 0.1):.0f}%  (cambi {int(np.abs(np.diff((c >= 0.1).astype(int))).sum())})")

    # Suoni
    suoni = Counter(r["suono"] for r in righe if "suono" in r)
    minuti = durata / 60
    print("suoni al minuto:", "  ".join(f"{n} {c / minuti:.0f}" if c / minuti >= 1 else f"{n} ×{c}" for n, c in suoni.most_common()))
    print("voci: massimo", max(r["voci"] for r in stato), " ", {k: righe[-1].get(k) for k in ("rubate", "scartate")})


if __name__ == "__main__":
    for numero in [int(x) for x in sys.argv[2:]] or range(1, 12):
        controlla(sys.argv[1], numero)
