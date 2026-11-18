# Aurora Squadron (app del portale)

Sparatutto aereo arcade a scorrimento verticale (Canvas 2D; i mezzi sono modelli 3D trasformati in sprite con
three.js all'avvio). Si apre da "Le tue app" solo dopo l'accesso, da `/apps/aurora-squadron/`.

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

- `public/three.min.js`: three.js r128, licenza MIT (`LICENZA-three.txt`), caricato come script classico.
- `src/font/`: Saira Stencil One e Chakra Petch, licenza OFL (`public/font/LICENZA-*.txt`). Nessuna risorsa esterna.
- Aggiungendo `?test=1` all'indirizzo compare nel menu la scelta del quadro, per le prove.
- Il gioco è in inglese di proposito (pubblico internazionale); l'interfaccia del portale resta in italiano.
- **Link pubblico** (da "Le tue app", solo admin): `/p/<token>/` apre il gioco senza accesso al portale, con schermo
  intero al primo tocco e pulsante per uscire. Da lì la classifica si legge soltanto: per entrarci serve un account.
  "Rigenera" cambia l'indirizzo (il vecchio smette di funzionare), "Revoca" lo spegne. I percorsi del build sono
  relativi (`base: './'`), quindi funzionano sia sotto `/apps/aurora-squadron/` sia sotto `/p/<token>/`.
