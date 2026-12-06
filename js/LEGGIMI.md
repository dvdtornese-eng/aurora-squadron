# Aurora Squadron (app del portale)

Sparatutto aereo arcade a scorrimento verticale. Il campo di gioco è una scena 3D vera (three.js): paesaggio in rilievo
(colline, montagne, rive, acqua, alberi, case, palazzi), aerei, nuvole, ombre, luci e scintille; sopra resta un canvas 2D trasparente per colpi, scritte e comandi. I boss e i mezzi
a terra sono ancora sprite (modelli 3D cotti in immagini all'avvio). Si apre da "Le tue app" solo dopo l'accesso, da `/apps/aurora-squadron/`.

## Compilazione

I sorgenti stanno qui; `npm run build` li compila (dopo il portale) in `dist/_privato/apps/aurora-squadron/`.
Solo il gioco: `npm run build:aurora`. Per provarlo in locale basta servire quella cartella con un server statico
(la classifica senza PHP risponde "non disponibile", il resto funziona).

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
(`volo/vite.config.js`, eseguita da `npm run build` e `npm run build:aurora` subito dopo quella del gioco 2D).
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

## Aurora Squadron: Pacific 1942 — prova di Midway (Fase 3)

La nuova edizione (piano approvato il 21/11/2026: guerra aerea nel Pacifico, Midway, 1942) ha la sua prova in
`pacifico/`, con build a parte (`pacifico/vite.config.js`, eseguita da `npm run build` e `npm run build:aurora` dopo
quella di `volo/`). Si apre da `/apps/aurora-squadron/pacifico/`. È un test interno: il gioco non è pubblico.
Il motore (passo fisso, comandi interi, replay con impronta, comandi da telefono, mouse, tastiera e gamepad) è copiato
dalla prova di volo: le due cartelle non condividono file, così ognuna può cambiare per conto suo.

| File | Cosa fa |
|---|---|
| `pacifico/src/sim/mondo.js` | L'atollo come funzione di quota: coste delle isole (poligoni), dune, piste spianate, laguna, barriera. La usano urti e grafica |
| `pacifico/src/sim/volo.js` | La simulazione del prototipo con i numeri di un caccia del 1942 e l'area di volo intorno all'atollo |
| `pacifico/src/scena.js` | three.js: cielo con foschia, cumuli a ciuffi, il P-51D del giocatore (un Wildcat fatto in codice solo se il modello non si carica), le visuali e la vetrina del menu (`vetrina(x, y)`: la camera gira piano attorno all'aereo nello spazio libero accanto al fascicolo) |
| `pacifico/src/grafica/mustang.js` | `caricaMustang()`: carica una volta `src/modelli/p51d.glb` (il «Lil Abner» di Davide fatto con Meshy) e restituisce un clone in metri, muso verso −z, con l'elica a quattro pale fatta in codice, il tettuccio separato, la cabina (cruscotto da `grafica/cruscotto.js`) e in `userData` occhi del pilota, bocche delle armi e attacchi delle visuali |
| `pacifico/src/grafica/terra.js` | Isole (colori per vertice più un dettaglio calcolato all'avvio: sabbia, erba secca, macchia, roccia; sotto quota zero il suolo non si disegna), piste di corallo pressato, edifici con pareti a doghe e tetti in lamiera (tre materiali), cespugli e alberi a ciuffi |
| `pacifico/src/grafica/mare.js` | Il mare: onde da uno spettro d'oceano calcolato all'avvio (trasformata di Fourier) letto a tre scale, colore dall'assorbimento della luce secondo la profondità (turchese in laguna, blu al largo), caustiche sul fondo basso, riflesso del cielo con Fresnel, schiuma su barriera, spiagge e creste |
| `pacifico/src/grafica/ambiente.js` | Mappa dei riflessi (cielo, foschia, mare, sole) cotta una volta, usata dalla vernice dell'aereo |
| `pacifico/strumenti/prepara-p51.mjs` | Da usare a mano quando Davide rifà il P-51D: dal file di Meshy (1,1 milioni di triangoli, texture 8K) al file del gioco (20.000 triangoli). Con `PESANTE=` scrive anche il modello pieno già al suo posto, da cui `cuoci-dettagli.mjs p51d` ricuoce le texture sul modello leggero (circa 1,3 MB). Le istruzioni sono in testa al file |
| `pacifico/src/main.js` | Ciclo, HUD, menu, visuale (pulsante con l'occhio, tasto V, tasto Y del gamepad) |
| `pacifico/prova.mjs` | `node app-sorgenti/aurora-squadron/pacifico/prova.mjs`: due voli uguali devono dare la stessa impronta; niente funzioni di Math vietate in `sim/` |
| `pacifico/CREDITS.md` | Da dove viene ogni risorsa (regola della bibbia visiva) |

Regole del determinismo: le stesse di `volo/` (vedi sopra). La visuale è solo grafica: non entra nella simulazione né
nel registro. Il fuoco automatico è acceso di base su ogni dispositivo (decisione del 21/11/2026) e si spegne dal menu.
Forme, misure e posizioni di isole, piste ed edifici sono approssimate [DA VERIFICARE]: vanno ridisegnate da una carta
vera prima del mondo aperto (Fase 4).


### Equipaggio ampliato — dicembre 2026

Il roster giocabile comprende sei piloti: Vega Moretti / Valkyrie, Marco Ferri / Diavolo, Kofi Mensah / Bastion, Zyx / Nebula, Aiko Kato / Kitsune e Rafael Costa / Manta. Aiko e Rafael hanno modelli 3D procedurali dedicati in `src/models.js`, ritratti illustrati dedicati in `src/hangar.js`, statistiche e schede in `src/campaign.js`. I modelli sono distinti: Kitsune è un intercettore stealth compatto bimotore; Manta è un velivolo da attacco navale ad ala larga con carichi esterni.
