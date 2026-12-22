# Strumenti audio

Servono solo per rifare i suoni: il gioco usa i file già pronti in `assets/audio/`.
Cartella di lavoro (registrazioni, modelli, prove): variabile `AURORA_AUDIO`, altrimenti `/tmp/aurora-audio`.

## `effetti/` — effetti montati da registrazioni CC0

1. `python3 scarica.py` e `python3 scarica_extra.py` prendono da archive.org le registrazioni CC0 della libreria USC (Craig Smith).
2. `python3 tutto.py` rimonta tutti gli effetti (seme fisso) e riscrive la sezione «Effetti» di `assets/audio/CREDITI.md`.
   I suoni lunghi escono in due versioni: quella piena e quella del web in `assets/audio/effetti_web/` (serve `oggenc`, vorbis-tools).
3. `python3 tests/audio/controlla_effetti.py` controlla formato, durata, sonorità, picchi, varianti e cicli.

Servono numpy, scipy, soundfile, numba, pyloudnorm, matplotlib.

## `musica/` — musiche generate in locale con ACE-Step 1.5

Il metodo è quello della skill ufficiale `acestep-songwriting` (nel repository di ACE-Step 1.5, licenza MIT): una descrizione ricca e senza
stili in conflitto, le sezioni scritte nel testo, tempo e tonalità a parte. Nessun servizio a pagamento e nessuna registrazione di altri.

1. `python3 brani.py [seme…]` scrive `lavori.json`. Lo stile di tutta la colonna sonora è in `STILE` e `FINE`; ogni brano ha il suo tempo, la sua
   tonalità, il suo colore e le sue sezioni in `BRANI`. **Per cambiare genere si cambia qui.**
2. `python3 genera.py lavori.json` suona i brani con ACE-Step 1.5 XL turbo (licenza MIT, via diffusers): senza scheda grafica circa 5 minuti
   l'uno e 12 GB di memoria. Salta i file già fatti; un altro seme è un'altra esecuzione. Il convertitore dei pesi che mancano in diffusers è
   `converti_tok.py`.
3. `python3 giudizio.py file…` dà un voto a ogni esecuzione: aiuta a scartare quelle rotte, non sostituisce l'orecchio.
4. `python3 monta.py [brano…]` trova le battute, sceglie il giro che si richiude meglio (al massimo 32), lo cuce, lo porta alla sonorità giusta,
   esporta in Ogg e scrive `musica.json`. Se di un brano si tiene un altro seme lo si scrive in `SCELTI`.
5. `python3 leggera.py [brano…]` rifà dagli stessi FLAC la versione del web in `assets/audio/musica_web/`. Serve `oggenc` (vorbis-tools).
