# Strumenti audio

Servono solo per rifare i suoni: il gioco usa i file già pronti in `assets/audio/`.
Cartella di lavoro (registrazioni, modelli, prove): variabile `AURORA_AUDIO`, altrimenti `/tmp/aurora-audio`.

## `effetti/` — effetti montati da registrazioni CC0

1. `python3 scarica.py` e `python3 scarica_extra.py` prendono da archive.org le registrazioni CC0 della libreria USC (Craig Smith).
2. `python3 tutto.py` rimonta tutti gli effetti (seme fisso) e riscrive la sezione «Effetti» di `assets/audio/CREDITI.md`.
   I suoni lunghi escono in due versioni: quella piena e quella del web in `assets/audio/effetti_web/` (serve `oggenc`, vorbis-tools).
   Una parte sola si rifà da sé: `python3 gen_arsenale.py` (armi raccolte, mosse speciali e tonfi), anche una funzione per volta (`… mosse`).
3. `python3 tests/audio/controlla_effetti.py` controlla formato, durata, sonorità, picchi, varianti e cicli.

Servono numpy, scipy, soundfile, numba, pyloudnorm, matplotlib.

## `musica/` — brani veri, adattati

Quasi tutta la colonna sonora è fatta di brani già pubblicati dai loro autori con licenza CC0,
che permette di metterli dentro un gioco, modificarli e ripubblicarli. L'elenco, con titolo, autore, licenza e pagina, è in `brani.py`.

1. `python3 brani.py scarica` prende gli originali dai siti degli autori.
2. `python3 monta.py [brano…]` trova le battute, sceglie il giro che si richiude meglio (da 36 a 58 secondi), lo cuce, lo porta alla
   sonorità giusta, esporta in Ogg e scrive `musica.json`.
3. `python3 leggera.py [brano…]` rifà dagli stessi originali la versione del web in `assets/audio/musica_web/`. Serve `oggenc` (vorbis-tools).
4. `python3 brani.py crediti` riscrive la tabella dei brani in `assets/audio/CREDITI.md`.

**Per cambiare un brano:** si legge la licenza sulla sua pagina (solo CC0), si controlla che sia solo
strumentale, senza voci neanche campionate né pezzi di opere altrui, si cambia la sua riga in `brani.py`, si rifanno i passi da 1 a 4 e si aggiorna il titolo in
`scripts/ui/credits_screen.gd` e in `docs/CREDITI.md`. `da` e `a` nella riga dicono da che secondo a che secondo cercare il giro, `svelto`
quante volte renderlo più veloce senza cambiare tono.
`python3 giudizio.py file…` dà un voto alla qualità della registrazione: aiuta a scartare, non sostituisce l'orecchio.

Un brano solo è generato (`GENERATI` in `brani.py`): `python3 brani.py lavori` e `python3 genera.py lavori.json` lo suonano con ACE-Step 1.5 XL
turbo (licenza MIT, via diffusers), senza scheda grafica in circa 5 minuti e con 12 GB di memoria. Il convertitore dei pesi che mancano in
diffusers è `converti_tok.py`.
