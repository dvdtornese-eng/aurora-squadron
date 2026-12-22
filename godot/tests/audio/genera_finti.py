#!/usr/bin/env python3
"""Toni finti per le prove: stessi nomi e formati dei file veri, in tests/audio/finti/.

Uso: python3 tests/audio/genera_finti.py   (serve numpy e soundfile)
"""
import json
import re
from pathlib import Path

import numpy as np
import soundfile as sf

RADICE = Path(__file__).resolve().parent / "finti"
FS = 44100

# evento -> numero di varianti (dal contratto)
EVENTI = {
    "arma_mitragliatrice": 8, "arma_pesante": 5, "arma_missili": 3, "arma_siluro": 2, "bomba_sgancio": 2,
    "nemico_mitragliatrice": 5, "nemico_contraerea": 5, "nemico_cannone": 3,
    "esplosione_piccola": 6, "esplosione_media": 6, "esplosione_grande": 5, "esplosione_boss": 3,
    "esplosione_acqua": 4, "bomba_giocatore": 2, "impatto_metallo": 8, "impatto_corazza": 5,
    "giocatore_colpito": 3, "giocatore_abbattuto": 2,
    "passaggio_aereo": 6, "picchiata_nemico": 3, "tuono": 4, "sirena_allarme": 1,
    "ui_sposta": 3, "ui_conferma": 2, "ui_indietro": 2, "ui_avvia": 1, "ui_errore": 1, "ui_pausa": 1,
    "ui_carta": 2, "ui_radio_apri": 2, "ui_radio_chiudi": 2,
    "raccolta_potenziamento": 2, "raccolta_moneta": 4, "scudo_attivo": 1, "scudo_fine": 1,
    "potenza_fine": 1, "combo": 4, "squadriglia": 1, "record": 1,
}
CICLI = ["motore_giocatore_ciclo", "motore_bimotore_ciclo", "motore_nemici_ciclo", "vento_ciclo",
         "mare_ciclo", "giungla_ciclo", "pioggia_ciclo", "fuoco_ciclo", "vita_bassa_ciclo"]
# Gli eventi del catalogo che qui sopra non ci sono: due varianti a testa.
for evento in re.findall(r'^\t&"(\w+)": \[', (RADICE.parents[2] / "scripts/audio/catalogo.gd").read_text(), re.M):
    if evento.endswith("_ciclo"):
        CICLI += [evento] if evento not in CICLI else []
    else:
        EVENTI.setdefault(evento, 2)

# brano -> (bpm, battute, strati presenti, strati dichiarati, ciclo)
BRANI = {
    "menu": (120, 4, ["base", "ritmo", "eroico"], None, True),
    "teatro_01": (150, 4, ["base", "ritmo", "eroico"], None, True),
    "teatro_02": (160, 2, ["base"], ["base", "ritmo"], True),  # strato mancante apposta
    "teatro_03": (150, 4, ["base"], None, True),
    "boss_predoni": (180, 3, ["base", "ritmo", "eroico"], None, True),
    "vittoria": (160, 1, ["base"], None, False),
    "allarme": (240, 1, ["base", "ritmo"], None, False),
}


def tono(frequenza, durata, ampiezza=0.5, dissolvi=True):
    t = np.arange(int(round(durata * FS))) / FS
    s = ampiezza * np.sin(2 * np.pi * frequenza * t)
    if dissolvi:
        s *= np.minimum(1.0, (durata - t) / 0.02) * np.minimum(1.0, t / 0.003)
    return s.astype(np.float32)


def main():
    (RADICE / "effetti").mkdir(parents=True, exist_ok=True)
    (RADICE / "musica").mkdir(parents=True, exist_ok=True)
    for i, (nome, quante) in enumerate(EVENTI.items()):
        for n in range(1, quante + 1):
            durata = 2.0 if nome.startswith(("esplosione_boss", "sirena", "ui_avvia")) else 0.3
            sf.write(RADICE / "effetti" / f"{nome}_{n}.wav",
                     tono(220 + 17 * i + 40 * n, durata), FS, subtype="PCM_16")
    for i, nome in enumerate(CICLI):
        # un secondo di frequenza intera: il ciclo si richiude senza scatti
        sf.write(RADICE / "effetti" / f"{nome}.wav",
                 tono(110 + 30 * i, 1.0, 0.4, False), FS, subtype="PCM_16")
    scheda = {}
    for i, (brano, (bpm, battute, presenti, dichiarati, ciclo)) in enumerate(BRANI.items()):
        durata = battute * 4 * 60 / bpm
        for strato in presenti:
            base = {"base": 130, "ritmo": 330, "eroico": 660}[strato] + 11 * i
            s = tono(base, durata, 0.25, False)
            sf.write(RADICE / "musica" / f"{brano}_{strato}.ogg", np.column_stack([s, s]), FS,
                     format="OGG", subtype="VORBIS")
        scheda[brano] = {"bpm": bpm, "battute": battute, "strati": dichiarati or presenti,
                         "ciclo": ciclo, "durata": durata, "calma": brano == "teatro_03"}
    (RADICE / "musica" / "musica.json").write_text(json.dumps(scheda, indent=1))
    print(f"toni finti in {RADICE}")


if __name__ == "__main__":
    main()
