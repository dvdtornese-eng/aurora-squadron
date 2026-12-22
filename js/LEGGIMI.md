# Aurora Squadron (app del portale)

Sparatutto aereo arcade a scorrimento verticale. Il campo di gioco è una scena 3D vera (three.js): paesaggio in rilievo
(colline, montagne, rive, acqua, alberi, case, palazzi), aerei, nuvole, ombre, luci e scintille; sopra resta un canvas 2D trasparente per colpi, scritte e comandi. I boss e i mezzi
a terra sono ancora sprite (modelli 3D cotti in immagini all'avvio). Si apre da "Le tue app" solo dopo l'accesso, da `/apps/aurora-squadron/`.

## Compilazione

```bash
npm ci
npm run dev            # sviluppo, solo il gioco
npm run build          # gioco e prova di volo, in dist/ (e dist/volo/)
```

Per provarlo in locale basta servire `dist/` con un server statico: la classifica senza il sito risponde "non disponibile",
il resto funziona. `public/classifica.php` gira solo dentro il sito tornil.it, che le passa accesso, sessione e database.

| File | Cosa fa |
|---|---|
| `src/main.js` | Avvio e ciclo di gioco; carica i moduli nell'ordine del vecchio file unico |
| `src/core.js` | Costanti, canvas, qualità adattiva, schermo intero |
| `src/audio.js` | Colonna sonora procedurale ed effetti sonori |
| `src/terrain.js` | Mondo: temi, terreno illustrato, oggetti, strade e ferrovie |
| `src/tre.js` | three.js da npm, con colori e luci tarati come la vecchia versione r128 |
| `src/render3d.js` | Scena 3D: camera inclinata, luci e ombre per mondo, aerei, nuvole, particelle, bagliore; livelli di qualità |
| `src/paesaggio3d.js` | Paesaggio 3D: rilievo, acqua, strade e oggetti costruiti a pezzi mentre il quadro avanza |
| `src/models.js` | Modelli 3D di aerei, nemici e boss, cotti in sprite |
| `src/campaign.js` | Quadri, difficoltà, piloti |
| `src/state.js`, `src/flow.js` | Stato della partita, comandi, menu e passaggi tra quadri |
| `src/spawn.js`, `src/director.js` | Comparsa dei nemici, copioni dei quadri, equilibrio e bottino |
| `src/bosses.js`, `src/combat.js` | Boss, punteggio, armi speciali |
| `src/update.js`, `src/draw.js`, `src/renderers.js`, `src/actors2d.js`, `src/sprites2d.js` | Aggiornamento e disegno |
| `src/hangar.js`, `src/overlay.js` | Scelta del pilota, schermate e classifica |
| `public/classifica.php` | Classifica collegata agli account del portale (tabella `aurora_punteggi`, creata al primo uso; inclusa nei backup) |

I moduli sono nati dividendo automaticamente il vecchio `index.html` unico: lo stato condiviso che un modulo cambia
in un altro passa da piccole funzioni `set_<nome>()` esportate dal modulo che lo dichiara.

## Note

- three.js arriva dal pacchetto npm `three` (licenza MIT, `LICENZA-three.txt`) ed entra nel file compilato.
- La camera è ortografica e inclinata di 45°: ogni punto del gioco viene posato nella scena 3D proprio sotto il suo pixel sullo schermo: il disegno 2D sopra
  resta allineato e la logica di gioco (coordinate, colpi, collisioni) non è cambiata.
- Il paesaggio nasce dalle stesse funzioni del terreno 2D (`terrain.js`: tipo di suolo, colore, altezza) e si costruisce
  a pezzi alti `CH` poco alla volta mentre si vola; le montagne restano sotto la quota degli aerei, strade, rive e
  città stanno in piano, così i mezzi a terra (ancora disegnati sul velo 2D sopra il suolo) restano appoggiati.
- Qualità: `alta`, `media` (predefinita su telefono), `bassa`; si sceglie con `?q=alta|media|bassa` e scende da sola
  se il gioco rallenta. `?2d=1` forza il vecchio disegno piatto, che è anche il ripiego se WebGL non parte.
- `src/font/`: Saira Stencil One e Chakra Petch, licenza OFL (`public/font/LICENZA-*.txt`). Nessuna risorsa esterna.
- Aggiungendo `?test=1` all'indirizzo compare nel menu la scelta del quadro, per le prove.
- Il gioco è in inglese di proposito (pubblico internazionale); l'interfaccia del portale resta in italiano.
- **Link pubblico** (da "Le tue app", solo admin): `/p/<token>/` apre il gioco senza accesso al portale, con schermo
  intero al primo tocco e pulsante per uscire. Da lì la classifica si legge soltanto: per entrarci serve un account.
  "Rigenera" cambia l'indirizzo (il vecchio smette di funzionare), "Revoca" lo spegne. I percorsi del build sono
  relativi (`base: './'`), quindi funzionano sia sotto `/apps/aurora-squadron/` sia sotto `/p/<token>/`.

## Aurora Squadron 3D — prova di volo (Fase 1)

Il nuovo gioco a volo libero (piano del 21/11/2026) nasce **a parte** in `volo/`, con una build sua
(`volo/vite.config.js`, eseguita da `npm run build` subito dopo quella del gioco 2D).
Si apre da `/apps/aurora-squadron/volo/` (e dal link pubblico, `/p/<token>/volo/`). Il gioco 2D non usa niente di questa cartella.

| File | Cosa fa |
|---|---|
| `volo/src/sim/numeri.js` | Matematica deterministica: seno, coseno, atan2, generatore casuale con seme, impronta dello stato |
| `volo/src/sim/terreno.js` | Griglia delle altezze (40 m per cella, 6,4 km di lato): la stessa per urti e grafica |
| `volo/src/sim/volo.js` | La simulazione: volo arcade, volo facile, confine, colpi, bersagli. Passo fisso 1/60 s |
| `volo/src/registro.js` | Registrazione dei comandi (un comando per passo, ripetizioni compresse) e replay |
| `volo/src/comandi.js` | Telefono (stick dove appoggi il pollice + pulsanti), mouse, tastiera, gamepad → comando intero |
| `volo/src/scena.js` | three.js: terreno a facce piatte, acqua, alberi, nuvole, aereo a forme base, palloni, camera dietro |
| `volo/src/main.js` | Ciclo a passo fisso con interpolazione, HUD, menu, qualità che scende da sola |

**Determinismo (serve alla classifica rigiocata dal server, Fase 6).** Dentro `volo/src/sim/` niente three.js, niente
tempo del browser, niente `Math.random`, `Math.sin`/`cos`/`atan2`/`pow`/`exp` (ogni motore li calcola a modo suo):
solo + − × ÷, `Math.sqrt`, `abs`, `min`, `max`, `floor`, `imul` e le funzioni di `numeri.js`. La simulazione riceve
solo comandi interi (`sx`, `sy` da −100 a 100 e i tasti a bit, opzioni comprese). "Replay last flight" rigioca il volo
registrato e confronta l'impronta finale; lo stesso registro, rigiocato in Node, dà la stessa impronta.

Prove: `?debug=1` mostra fotogrammi, chiamate di disegno, triangoli, impronta e comando; `?q=alta|media|bassa` forza la qualità.

## Aurora Squadron: Pacific 1942

Il gioco 3D nato da questa prova vive nel repository `dvdtornese-eng/aurora-pacific`, che lo pubblica da solo in
`/apps/aurora-squadron/pacifico/`. La pubblicazione di questo repository non tocca quella cartella.

### Equipaggio ampliato — dicembre 2026

Il roster giocabile comprende sei piloti: Vega Moretti / Valkyrie, Marco Ferri / Diavolo, Kofi Mensah / Bastion, Zyx / Nebula, Aiko Kato / Kitsune e Rafael Costa / Manta. Aiko e Rafael hanno modelli 3D procedurali dedicati in `src/models.js`, ritratti illustrati dedicati in `src/hangar.js`, statistiche e schede in `src/campaign.js`. I modelli sono distinti: Kitsune è un intercettore stealth compatto bimotore; Manta è un velivolo da attacco navale ad ala larga con carichi esterni.
