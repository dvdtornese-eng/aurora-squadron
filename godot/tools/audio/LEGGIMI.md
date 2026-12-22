# Strumenti audio

Servono solo per rifare i suoni: il gioco usa i file già pronti in `assets/audio/`.
Cartella di lavoro (registrazioni, modelli, prove): variabile `AURORA_AUDIO`, altrimenti `/tmp/aurora-audio`.

## `effetti/` — effetti montati da registrazioni CC0

1. `python3 scarica.py` e `python3 scarica_extra.py` prendono da archive.org le registrazioni CC0 della libreria USC (Craig Smith).
2. `python3 tutto.py` rimonta tutti gli effetti (seme fisso) e riscrive la sezione «Effetti» di `assets/audio/CREDITI.md`.
   I suoni lunghi escono in due versioni: quella piena e quella del web in `assets/audio/effetti_web/` (serve `oggenc`, vorbis-tools).
3. `python3 tests/audio/controlla_effetti.py` controlla formato, durata, sonorità, picchi, varianti e cicli.

Servono numpy, scipy, soundfile, numba, pyloudnorm, matplotlib.

## `musica/` — musiche orchestrali sui temi del gioco originale

1. `temi.json`: accordi e melodie presi da `js/src/audio.js`, più cinque temi nuovi
   (`maggiore`, `vittoria`, `sconfitta`, `allarme`, `acciaio`).
2. `python3 brani.py` scrive le partiture guida (MIDI → fluidsynth con MuseScore General, licenza MIT) e `lavori.json`.
   Qui si cambiano tempo, tonalità, forma e descrizione di ogni brano.
3. `python3 genera.py lavori.json` le fa suonare a un'orchestra con ACE-Step 1.5 XL turbo (licenza MIT, via diffusers):
   senza scheda grafica circa 4 minuti ogni 75 secondi di musica e 12 GB di memoria. Salta i file già fatti; altro `seed` = altra esecuzione.
   Il convertitore dei pesi che mancano in diffusers è `converti_tok.py`.
4. `python3 monta.py [brano…]` allinea gli strati, chiude il ciclo, porta alla sonorità giusta, esporta in Ogg e scrive `musica.json`.
   Lo strato `ritmo` lo costruisce `ritmo.py` con percussioni registrate (VSCO 2 Community Edition, CC0).

5. `python3 leggera.py [brano…]` rifà dagli stessi FLAC la versione del web in `assets/audio/musica_web/`. Serve `oggenc` (vorbis-tools).

`giudizio.py` misura qualità e fedeltà alla guida: aiuta a scegliere, non sostituisce l'orecchio.
