#!/usr/bin/env python3
"""Controllo degli effetti sonori veri di `assets/audio/effetti/`.

Uso: python3 tests/audio/controlla_effetti.py [cartella]   (serve numpy, scipy, soundfile)
Esce con 0 se passa tutto, 1 altrimenti.

Come si misura la sonorità:
  * colpi e suoni di 0,4 s o più: massimo su finestra di 0,4 s con la pesatura K (LUFS momentaneo);
  * sotto 0,4 s: RMS (dBFS, senza pesatura) della finestra di 100 ms più forte;
  * cicli: LUFS integrato senza soglie (sono suoni stazionari).
"""
import sys
from itertools import combinations
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
CARTELLA = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "assets" / "audio" / "effetti"
PESO_MASSIMO = 7.2e6  # le quattro famiglie di nemici ne hanno aggiunti 2, armi e mosse 1,5 (quasi tutti WAV: importati pesano un quinto)
PESO_WEB = 2.7e6  # sul web ogni MB in più è attesa: 1,4 fino al capitolo 1, il resto diviso fra capitoli, ondate e aerei
LUNGO = 0.6  # i suoni più lunghi e i cicli sono Ogg, gli altri WAV

# evento: (varianti, sonorità bersaglio, durata minima, durata massima)
EVENTI = {
    "arma_mitragliatrice": (8, -21, 0.10, 0.35), "arma_pesante": (5, -19, 0.15, 0.45),
    "arma_missili": (3, -18, 0.8, 2.0), "arma_siluro": (2, -18, 0.8, 2.0),
    "bomba_sgancio": (2, -20, 0.6, 1.6),  # bersaglio non nel contratto
    "nemico_mitragliatrice": (5, -25, 0.15, 0.45), "nemico_contraerea": (5, -20, 0.5, 1.3),
    "nemico_cannone": (3, -16, 1.2, 3.0),
    "esplosione_piccola": (6, -18, 0.6, 1.2), "esplosione_media": (6, -16, 1.2, 2.2),
    "esplosione_grande": (5, -14, 2.2, 3.6), "esplosione_boss": (3, -12, 4.0, 6.0),
    "esplosione_acqua": (4, -18, 1.4, 2.6), "bomba_giocatore": (2, -12, 3.0, 4.05),
    "impatto_metallo": (8, -25, 0.05, 0.25), "impatto_corazza": (5, -22, 0.2, 0.7),
    "giocatore_colpito": (3, -14, 0.6, 1.3), "giocatore_abbattuto": (2, -12, 2.0, 3.05),
    "passaggio_aereo": (6, -20, 1.8, 3.2),
    "picchiata_nemico": (3, -20, 2.0, 3.5),  # bersaglio non nel contratto
    "tuono": (4, -18, 3.0, 6.0), "sirena_allarme": (1, -18, 2.9, 3.1),
    "ui_sposta": (3, -22, 0.04, 0.2), "ui_conferma": (2, -22, 0.2, 0.8), "ui_indietro": (2, -22, 0.1, 0.5),
    "ui_avvia": (1, -22, 2.4, 2.6), "ui_errore": (1, -22, 0.15, 0.6), "ui_pausa": (1, -22, 0.2, 0.7),
    "ui_carta": (2, -22, 0.25, 0.8), "ui_radio_apri": (2, -22, 0.2, 0.6), "ui_radio_chiudi": (2, -22, 0.15, 0.5),
    "raccolta_potenziamento": (2, -20, 0.5, 1.4), "raccolta_moneta": (4, -20, 0.2, 0.6),
    "scudo_attivo": (1, -20, 0.6, 1.5), "scudo_fine": (1, -20, 0.4, 1.2), "potenza_fine": (1, -20, 0.3, 1.0),
    "combo": (4, -20, 0.3, 0.9), "squadriglia": (1, -20, 0.6, 1.6), "record": (1, -20, 1.5, 3.0),
    "radio_nova": (1, -22, 0.3, 0.6), "radio_doc": (1, -22, 0.3, 0.6), "radio_bolt": (1, -22, 0.3, 0.6), "radio_octopus": (1, -22, 0.4, 0.9),
    "prigioniero_libero": (2, -20, 0.8, 1.4),
    # ---- capitoli 2-4 e ondate: una voce per famiglia (gen_capitoli.py) ----
    "sparo_mutante": (4, -25, 0.15, 0.5), "sparo_macchina": (4, -25, 0.15, 0.5),
    "sparo_alieno": (3, -25, 0.15, 0.5), "sparo_zombie": (3, -25, 0.15, 0.5),
    "morte_mutante": (4, -20, 0.8, 1.3), "morte_macchina": (4, -20, 0.8, 1.3),
    "morte_alieno": (3, -20, 0.8, 1.3), "morte_zombie": (4, -20, 0.8, 1.3),
    "passaggio_mutante": (3, -21, 1.0, 1.6), "passaggio_macchina": (3, -21, 1.0, 1.6), "passaggio_alieno": (3, -21, 1.0, 1.6),
    "urlo_zombie": (3, -20, 1.0, 1.8),
    "verso_mutante": (3, -18, 2.0, 3.2), "verso_macchina": (3, -18, 2.0, 3.2),
    "verso_alieno": (3, -18, 2.0, 3.2), "verso_zombie": (2, -18, 2.0, 3.2),
    "raggio_carica": (2, -23, 1.0, 1.2),  # dura quanto l'avviso di un raggio (Boss.Beam.warn)
    "raggio_fuoco": (2, -18, 1.2, 2.0),
    "sferzata": (2, -19, 1.1, 1.6),  # il colpo cade dopo 0,86 s (BossBrain.WINDUP)
    "impatto_carne": (3, -27, 0.1, 0.4), "impatto_scudo": (3, -27, 0.1, 0.4), "impatto_roccia": (3, -27, 0.1, 0.4),
    "roccia": (3, -21, 0.6, 1.2),
    "arma_energia": (4, -21, 0.10, 0.35), "arma_onde": (4, -21, 0.10, 0.35),
    # ---- armi raccolte, mosse speciali e colpi con più corpo (gen_arsenale.py) ----
    "arma_laser": (4, -21, 0.2, 0.6), "arma_fiamma": (4, -20, 0.5, 1.0), "arma_sfrigolio": (4, -26, 0.1, 0.4),  # brevi: mai un ronzio
    "arma_tesla": (5, -22, 0.15, 0.45), "arma_razzo": (3, -18, 0.4, 0.8), "arma_gregari": (4, -23, 0.08, 0.2),
    "esplosione_razzo": (3, -16, 0.8, 1.5),
    "arma_presa": (2, -19, 0.6, 1.2), "arma_finita": (1, -21, 0.4, 1.0), "arma_carica_pronta": (1, -19, 0.8, 1.5),
    "arma_mossa_lance": (1, -15, 2.0, 3.2), "arma_mossa_strike": (1, -16, 2.0, 3.2), "arma_mossa_storm": (1, -15, 2.0, 3.2),
    "arma_mossa_chrono": (1, -17, 2.0, 3.2), "arma_mossa_swarm": (1, -16, 1.2, 2.0), "arma_mossa_nova": (1, -14, 2.0, 3.2),
    "arma_mossa_guard": (1, -16, 2.0, 3.2), "arma_mossa_slash": (1, -16, 1.8, 2.8), "arma_mossa_dragon": (1, -15, 2.0, 3.4), "arma_mossa_tide": (1, -15, 2.0, 3.4),
    "arma_mossa_rift": (1, -15, 2.0, 3.4), "arma_mossa_rain": (1, -16, 1.8, 2.8), "arma_mossa_ice": (1, -16, 2.0, 3.2), "arma_mossa_cyclone": (1, -15, 2.0, 3.4),
    "arma_mossa_bloom": (1, -17, 2.0, 3.4),
    "arma_mossa_ritorno": (1, -19, 0.6, 1.4), "arma_mossa_fine": (1, -22, 0.4, 1.0), "arma_saetta": (4, -18, 0.3, 0.8),
    "impatto_tonfo": (4, -23, 0.1, 0.4), "impatto_abbattuto": (4, -17, 0.3, 0.7),
}
# ciclo: (sonorità bersaglio, stereo ammesso)
CICLI = {
    "motore_giocatore_ciclo": (-31, False), "motore_bimotore_ciclo": (-27, False),
    "motore_nemici_ciclo": (-30, False), "vento_ciclo": (-30, True), "mare_ciclo": (-30, True),
    "giungla_ciclo": (-30, True), "pioggia_ciclo": (-30, True),
    "fuoco_ciclo": (-30, False),       # bersaglio non nel contratto
    "vita_bassa_ciclo": (-28, False),  # bersaglio non nel contratto ("discreto")
    "motore_alieno_ciclo": (-27, False),
    "sciame_mutante_ciclo": (-30, False), "sciame_macchina_ciclo": (-30, False),
    "sciame_alieno_ciclo": (-30, False), "sciame_zombie_ciclo": (-30, False),
    "palude_ciclo": (-30, True), "relitti_ciclo": (-30, True), "fabbrica_ciclo": (-30, True), "pianeta_ciclo": (-30, True),
    "vuoto_ciclo": (-30, True), "lava_ciclo": (-30, True), "cimitero_ciclo": (-30, True),
}
# eventi che devono partire subito (colpi ed esplosioni)
CRESCE = ("passaggio", "picchiata", "raggio_carica", "sferzata", "arma_mossa_ritorno")  # questi invece salgono piano dal silenzio
SUBITO = ("arma_", "nemico_", "esplosione_", "bomba_", "impatto_", "giocatore_")

errori: list[str] = []


def controlla(ok: bool, nome: str, testo: str) -> None:
    if not ok:
        errori.append(f"{nome}: {testo}")


def pesata_k(x):
    """Filtri K di ITU-R BS.1770 ricalcolati a 44,1 kHz."""
    f0, g, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = np.tan(np.pi * f0 / SR)
    vh = 10 ** (g / 20)
    vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    x = signal.lfilter([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
                       [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x, axis=0)
    f0, q = 38.13547087602444, 0.5003270373238773
    k = np.tan(np.pi * f0 / SR)
    a0 = 1 + k / q + k * k
    return signal.lfilter([1.0, -2.0, 1.0], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x, axis=0)


def sonorita(x, ciclo):
    """x: (campioni, canali)."""
    if ciclo:
        return -0.691 + 10 * np.log10(np.mean(np.sum(pesata_k(x) ** 2, axis=1)) + 1e-20)
    corto = len(x) < int(round(0.4 * SR))
    p = np.mean(x ** 2, axis=1) if corto else np.sum(pesata_k(x) ** 2, axis=1)
    w = int(round((0.1 if corto else 0.4) * SR))
    p = np.pad(p, (0, max(0, w - len(p))))
    c = np.concatenate([[0], np.cumsum(p)])
    return (0 if corto else -0.691) + 10 * np.log10(np.max(c[w:] - c[:-w]) / w + 1e-20)


def correlazione(a, b):
    """Massimo della correlazione normalizzata su tutti gli sfasamenti."""
    c = signal.fftconvolve(a, b[::-1])
    return float(np.max(np.abs(c)) / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-20))


def giunzione(nome, x):
    """Il passaggio dall'ultimo al primo campione deve sembrare un punto qualunque del file."""
    d1 = np.abs(np.diff(x, axis=0))
    controlla(bool(np.all(np.abs(x[0] - x[-1]) <= np.percentile(d1, 99.9, axis=0) + 2 / 32768)), nome,
              f"salto alla giunzione {np.abs(x[0] - x[-1]).max():.4f} sopra il livello normale")
    attorno = np.concatenate([x[-64:], x[:64]])
    d2 = np.abs(np.diff(x, n=2, axis=0))
    controlla(bool(np.abs(np.diff(attorno, n=2, axis=0)).max() <= np.percentile(d2, 99.99, axis=0).max() * 1.2), nome,
              "scatto (derivata seconda) alla giunzione")
    w = int(0.05 * SR)
    livello = lambda s: 10 * np.log10(np.mean(s ** 2) + 1e-20)
    tutti = [livello(x[i:i + w]) for i in range(0, len(x) - w, w)]
    if nome != "vita_bassa_ciclo":  # è fatto di battiti e pause
        qui = livello(np.concatenate([x[-w // 2:], x[:w // 2]]))
        controlla(min(tutti) - 1 <= qui <= max(tutti) + 1, nome, f"buco o colpo di volume alla giunzione ({qui:.1f} dB)")


def leggi(percorso, ciclo, stereo_ok):
    nome = percorso.stem
    info = sf.info(percorso)
    atteso = ("OGG", "VORBIS") if ciclo or info.duration > LUNGO else ("WAV", "PCM_16")
    controlla(info.samplerate == SR and (info.format, info.subtype) == atteso, nome,
              f"formato {info.samplerate} {info.format} {info.subtype}")
    controlla(info.channels == 1 or (stereo_ok and info.channels == 2), nome, f"canali {info.channels}")
    x = sf.read(percorso, always_2d=True)[0]
    picco = 20 * np.log10(np.abs(signal.resample_poly(x, 4, 1, axis=0)).max() + 1e-12)
    controlla(picco <= -1.0, nome, f"picco vero {picco:.2f} dBFS")
    controlla(bool(np.all(np.abs(x.mean(0)) < 5e-4)), nome, f"componente continua {np.abs(x.mean(0)).max():.5f}")
    if not ciclo:
        a = np.abs(x).max(1)
        if nome.startswith(SUBITO) and not nome.startswith(CRESCE):
            attacco = np.argmax(a >= 0.1 * a.max()) / SR * 1000
            controlla(attacco <= 5, nome, f"attacco dopo {attacco:.1f} ms")
        elif not nome.startswith(CRESCE):
            vuoto = np.argmax(a >= 0.01 * a.max()) / SR * 1000
            controlla(vuoto <= 15, nome, f"silenzio iniziale {vuoto:.1f} ms")
        controlla(bool(a[-4:].max() <= (2 / 32768 if atteso[0] == "WAV" else 0.003)), nome, "la coda non finisce a zero")
        fine = x[-int(0.003 * SR):]
        controlla(bool(np.abs(fine).max() < 0.03), nome, "coda tagliata di netto")
    return x


def leggeri(file):
    """effetti_web/: gli stessi suoni lunghi, mono e a 32 kHz (i cicli a 44,1), alla stessa sonorità."""
    cartella = CARTELLA.with_name(CARTELLA.name + "_web")
    web = {p.stem: p for p in cartella.glob("*.ogg")}
    lunghi = {n for n, p in file.items() if p.suffix == ".ogg"}
    controlla(set(web) == lunghi, cartella.name, f"diversi dagli originali: {sorted(set(web) ^ lunghi)}")
    for n in sorted(set(web) & lunghi):
        y, sr = sf.read(web[n], always_2d=True)
        x = sf.read(file[n], always_2d=True)[0]
        ciclo = n.endswith("_ciclo")
        controlla(sr == (SR if ciclo else 32000) and y.shape[1] == 1, n + " (web)", f"formato {sr} {y.shape[1]} canali")
        controlla(abs(len(y) / sr - len(x) / SR) < 0.001, n + " (web)", "durata diversa dall'originale")
        y2 = signal.resample_poly(np.repeat(y, x.shape[1], 1), SR // 100, sr // 100, axis=0)
        scarto = sonorita(y2, ciclo) - sonorita(x, ciclo)
        controlla(abs(scarto) < 1, n + " (web)", f"sonorità diversa di {scarto:.1f} LU")
        controlla(np.abs(y2).max() <= 10 ** (-0.9 / 20), n + " (web)", "picco troppo alto")
        if ciclo:
            giunzione(n, y)
    peso = sum(p.stat().st_size for p in web.values())
    controlla(peso <= PESO_WEB, cartella.name, f"peso {peso / 1e6:.2f} MB")
    return peso


def main():
    controlla(CARTELLA.is_dir(), "cartella", f"non esiste {CARTELLA}")
    file = {p.stem: p for p in CARTELLA.iterdir() if p.suffix in (".wav", ".ogg")}
    presenti = set(file)
    attesi = set()
    righe = []
    for evento, (quante, bersaglio, dmin, dmax) in EVENTI.items():
        nomi = [f"{evento}_{n}" for n in range(1, quante + 1)]
        attesi.update(nomi)
        mancanti = [n for n in nomi if n not in presenti]
        controlla(not mancanti, evento, f"mancano {mancanti}")
        suoni, livelli = [], []
        for n in nomi:
            if n in mancanti:
                continue
            x = leggi(file[n], False, False)
            durata = len(x) / SR
            controlla(dmin <= durata <= dmax, n, f"durata {durata:.2f} s fuori da {dmin}-{dmax}")
            l = sonorita(x, False)
            controlla(abs(l - bersaglio) <= 2, n, f"sonorità {l:.1f} contro {bersaglio}")
            suoni.append((n, x[:, 0]))
            livelli.append(l)
        peggiore = 0.0
        for (na, a), (nb, b) in combinations(suoni, 2):
            c = correlazione(a, b)
            peggiore = max(peggiore, c)
            controlla(c < 0.9, evento, f"{na} e {nb} quasi uguali (correlazione {c:.2f})")
        if livelli:
            scarto = max(abs(l - np.median(livelli)) for l in livelli)
            controlla(scarto <= 1.5, evento, f"varianti di peso diverso ({scarto:.1f} LU)")
            righe.append(f"{evento:28} {len(suoni)}x  {np.median(livelli):6.1f} (bersaglio {bersaglio})  corr. max {peggiore:.2f}")
    for evento, (bersaglio, stereo) in CICLI.items():
        n = evento
        attesi.add(n)
        controlla(n in presenti, evento, "manca")
        if n not in presenti:
            continue
        x = leggi(file[n], True, stereo)
        durata = len(x) / SR
        controlla(6 <= durata <= 20, evento, f"durata {durata:.2f} s")
        l = sonorita(x, True)
        controlla(abs(l - bersaglio) <= 2, evento, f"sonorità {l:.1f} contro {bersaglio}")
        giunzione(evento, x)
        righe.append(f"{evento:28} ciclo {l:6.1f} (bersaglio {bersaglio})  {durata:.1f} s  {x.shape[1]} canali")
    controlla(not presenti - attesi, "cartella", f"file fuori contratto: {sorted(presenti - attesi)}")
    peso = sum(p.stat().st_size for p in file.values())
    controlla(peso <= PESO_MASSIMO * 1.02, "cartella", f"peso {peso / 1e6:.1f} MB")
    web = leggeri(file)
    crediti = CARTELLA.parent / "CREDITI.md"
    controlla(crediti.is_file() and "## Effetti" in crediti.read_text(encoding="utf-8"), "CREDITI.md", "manca la sezione Effetti")

    print("\n".join(righe))
    print(f"\n{len(presenti)} file, {peso / 1e6:.1f} MB; versione web dei suoni lunghi {web / 1e6:.2f} MB")
    if errori:
        print(f"\nFALLITI {len(errori)} controlli:")
        print("\n".join("  " + e for e in errori))
        sys.exit(1)
    print("TUTTI I CONTROLLI SUPERATI")


if __name__ == "__main__":
    main()
