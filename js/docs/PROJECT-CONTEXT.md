# Project Context — Aurora Squadron

## Identità e confini

- Nome: **Aurora Squadron**.
- Percorso sorgente nel repository: `app-sorgenti/aurora-squadron/`.
- Build Vite dedicata: `app-sorgenti/aurora-squadron/vite.config.js`.
- Destinazione build protetta: `dist/_privato/apps/aurora-squadron`.
- Repository osservato: `dvdtornese-eng/tornil`, branch di lavoro iniziale `docs/aurora-squadron-vfx-sso`.
- URL applicazione: `https://www.tornil.it/dashboard#/app/aurora-squadron`.

**Aurora Squadron e Aurora Pacifico sono due webapp distinte.** Questa documentazione si applica esclusivamente al gioco arcade principale Aurora Squadron. Non copiare le specifiche, gli asset o la roadmap in `app-sorgenti/aurora-squadron/pacifico/` né in `volo/`.

## Architettura verificata nel codice

La versione esaminata è un gioco browser basato su JavaScript ES modules, Vite, Three.js e Canvas 2D sovrapposto. Il mondo/terreno e parte degli aerei sono renderizzati in 3D tramite Three.js; il canvas 2D sovrapposto gestisce colpi, scritte, comandi e altri elementi. Esiste anche una modalità 2D piatta di fallback (`?2d=1`). Il ciclo principale è in `src/main.js`; il canvas logico usa dimensioni 360×640 e ridimensionamento/DPR gestiti in `src/core.js`. La direzione di questo intervento è migliorare l'esperienza del gioco attuale mantenendo la sua presentazione e logica di gioco, senza convertire il progetto a un altro motore o introdurre ulteriori sistemi 3D.

Moduli principali osservati:

- `src/main.js`: bootstrap, import dei moduli, loop requestAnimationFrame, avvio overlay menu.
- `src/core.js`: canvas, coordinate logiche, resize, qualità adattiva, fullscreen.
- `src/state.js`: stato globale della partita e reset.
- `src/flow.js`: flusso menu/partita/pausa e avvio missione.
- `src/overlay.js`: menu, selezione pilota, schermate sovrapposte e classifica.
- `src/combat.js`: colpi, danni, distruzione nemici, bombe, missili, punteggio.
- `src/director.js`: esplosioni/effetti di gioco già esistenti (verificare implementazione completa prima di estendere).
- `src/draw.js`: rendering della scena e HUD; applica già un rudimentale offset di shake tramite `G.shake`.
- `src/renderers.js`, `src/actors2d.js`, `src/sprites2d.js`, `src/models.js`: rendering, sprite e attori.
- `src/audio.js`: audio ed effetti sonori.
- `src/campaign.js`, `src/hangar.js`, `src/spawn.js`, `src/bosses.js`: campagna, hangar/piloti, nemici e boss.

Nota: esiste anche un modulo `src/render3d.js` e il renderer può attivare una scena 3D per alcuni elementi/terreno. La direzione richiesta per questo lavoro è **mantenere il gameplay e la presentazione 2D**: non ampliare né rendere obbligatoria la pipeline 3D, non convertire il gioco a un motore 3D e non rimuovere funzionalità esistenti senza test e approvazione. Gli effetti richiesti devono essere realizzati come effetti 2D Canvas/sprite/shader compatibili con la pipeline corrente.

## Integrazione Tornil verificata

Il portale Tornil usa PHP 8, sessioni PHP e API same-origin. Sono stati verificati:

- `server/_privato/nucleo.php`: avvio e validazione della sessione; cookie `TORNIL_SID` (HTTPS: `__Host-TORNIL_SID`), `HttpOnly`, `SameSite=Lax`, `Path=/`; funzioni sessione e CSRF.
- `server/api/sessione.php`: GET che restituisce `autenticato`, `utente`, `csrf`, opzioni social e messaggi.
- `server/api/accesso.php`: POST per autenticazione Tornil con `utente`, `password`, `csrf`; rigenera l'ID sessione.
- `server/gate.php`: serve le app protette attraverso il gate Tornil.

L'applicazione è servita sullo stesso host del portale; quindi l'integrazione primaria deve usare le API same-origin e la sessione Tornil esistente. Non creare un secondo sistema di password o una seconda tabella utenti per il gioco.

## Aspetti da verificare prima del codice

1. Il percorso di ingresso effettivo alla pagina di login/registrazione Tornil e gli eventuali parametri di ritorno sicuri.
2. Il comportamento reale di `PUBLIC` e l'accesso tramite link pubblici `/p/`.
3. Il metodo di invio dei punteggi/classifiche e le regole attuali per account autenticati e ospiti.
4. Le API di logout, profilo e provisioning account, se necessarie.
5. Le dimensioni effettive del menu su desktop, mobile e fullscreen.

Non indovinare endpoint o route mancanti: cercarli nel codice Tornil prima di implementarli.
