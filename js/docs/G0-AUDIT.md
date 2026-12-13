# G0 — Audit iniziale di Aurora Squadron

**Data audit:** 13 dicembre 2026  
**Repository:** `dvdtornese-eng/tornil`  
**Applicazione:** `app-sorgenti/aurora-squadron/`  
**Branch audit:** `audit/aurora-squadron-g0` (creato da `main`)  
**Baseline main osservata:** commit `2fa2384f63ee4a1d1c47984efa30f0ac47d19823`  
**Stato gate:** IN CORSO — non approvato.

## 1. Perimetro e protezioni

Questo audit riguarda esclusivamente Aurora Squadron principale. Sono fuori perimetro:
- `app-sorgenti/aurora-squadron/pacifico/` (app/progetto Pacifico separato);
- `app-sorgenti/aurora-squadron/volo/`;
- ogni altra applicazione del portale Tornil.

Non sono state apportate modifiche al gameplay, al renderer, agli asset o alla campagna. È stato creato soltanto questo documento di audit su un branch dedicato.

## 2. Cronologia GitHub rilevante

- PR #104: menu, carriera Tornil e primi combat VFX; integrata.
- PR #105: traccianti, danni progressivi, impatti e hit-stop; integrata.
- PR #106: Flight Deck e navigazione campagna; integrata.
- PR #107: ricostruzione visiva della campagna principale come Pacifico 1942; integrata.

La PR #107 è il cambiamento che spiega la differenza tra la campagna attuale e la precedente identità multi-ambientazione.

## 3. Identità e discrepanza della campagna

### Stato attuale su main

`src/campaign.js` definisce 11 teatri tutti collocati nel Pacifico del 1942:
Coral Sea, Port Moresby, Midway, Aleutian Approach, Guadalcanal, Eastern Solomons, Henderson Field, Santa Cruz, Cape Esperance, Buna–Gona e Ironbottom Sound.

La direzione artistica corrente (`docs/ART-DIRECTION.md`) è stata aggiornata a Pacific 1942.

### Stato sul branch storico

Il branch `redesign/aurora-squadron-flight-deck` conserva una campagna con ambientazioni differenti:
River Valley, Salt Desert, Frozen Peaks, Kingdom of Stone, Coral Sea, Xeno Frontier, Moonfall, Magma Fields, Storm Sea, Sunset City e Abyssal Citadel.

### Impatto sul progetto

La richiesta attuale del proprietario è che Aurora Squadron 2D mantenga la propria identità multi-scenario e non venga trasformato in un gioco esclusivamente ambientato nel Pacifico. Pertanto la campagna di main è una discrepanza funzionale e di identità da risolvere nel G1.

**Non ripristinare automaticamente il vecchio elenco:** in G1 occorre confrontare le ambientazioni storiche, la richiesta attuale e il materiale già esistente, quindi approvare una campagna definitiva. La app Pacifico 3D resta distinta e intoccabile.

## 4. Architettura tecnica verificata

- JavaScript ES modules e Vite.
- Bootstrap e loop: `src/main.js`.
- Coordinate logiche del gioco: 360 × 640, definite in `src/core.js`.
- Stato e flusso partita: `src/state.js`, `src/flow.js`, `src/update.js`.
- Combattimento: `src/combat.js`, `src/director.js`, `src/bosses.js`.
- Rendering e HUD: `src/draw.js`, `src/renderers.js`, `src/actors2d.js`, `src/sprites2d.js`.
- Campagna e roster: `src/campaign.js`, `src/spawn.js`.
- Audio: `src/audio.js`.
- Overlay/menu: `src/overlay.js`.
- Esistono anche `src/render3d.js`, `src/tre.js`, `src/models.js` e `src/paesaggio3d.js`.

### Punto architetturale da non confondere

La simulazione usa coordinate arcade 2D, ma **la modalità predefinita attuale avvia una scena Three.js** per terreno e modelli. Il canvas 2D disegna elementi sovrapposti; `?2d=1` seleziona il fallback 2D piatto.

Quindi non è corretto descrivere la build attuale come esclusivamente 2D. La richiesta di mantenere Aurora Squadron 2D deve essere tradotta in G1 in un criterio tecnico verificabile: modalità Canvas 2D come presentazione effettiva del gioco, senza dipendenza obbligatoria dal renderer 3D. Prima di pianificare un intervento, va misurato e confrontato il fallback esistente e verificato quali asset e comportamenti perde.

Non rimuovere Three.js o i suoi moduli durante G0.

## 5. VFX e gameplay già presenti

Nel codice attuale sono già presenti:
- esplosioni stratificate in `src/director.js`, con scintille, flash, fumo, schegge e anelli d'urto;
- impatti e particelle di danno in `src/update.js`;
- danni visivi progressivi in `src/draw.js`;
- hit-stop attraverso `G.hitstop`;
- camera shake attraverso `G.shake`;
- gestione di qualità adattiva tramite `Q.low` e limiti alle particelle;
- feedback audio tramite `src/audio.js`.

Questi sistemi sono una base esistente da misurare e valutare, non una prova che gli effetti abbiano già qualità premium. Non sono stati verificati visivamente in questa sessione.

## 6. Build e test disponibili

- Build dedicata: `vite build --config app-sorgenti/aurora-squadron/vite.config.js`.
- La build completa del portale esegue anche le build di Aurora Squadron, `volo/` e `pacifico/`; per il lavoro sul gioco principale preferire inizialmente la build dedicata.
- Il repository ha uno script `npm run build` completo e workflow CI.
- Il codice contiene un hook di test `window.__test` in `src/main.js`, utile per test automatizzati/strumentazione.

**Non eseguiti durante questo audit:** installazione dipendenze, build locale, test browser, screenshot, registrazioni, benchmark FPS/frame-time, test su telefono fisico, sessione Tornil autenticata. I risultati CI citati nelle PR precedenti non sostituiscono le verifiche sulla baseline corrente.

## 7. Problemi e rischi iniziali

1. **P0 — Identità della campagna:** main è Pacifico 1942 soltanto, mentre la direzione richiesta ora è multi-scenario.
2. **P0 — Presentazione 2D:** il renderer 3D è avviato di default; il fallback Canvas 2D deve essere valutato come vera modalità di produzione.
3. **P1 — Validazione visiva assente:** documentazione e build non dimostrano la qualità degli asset e della resa sullo schermo.
4. **P1 — Prestazioni non misurate:** mancano baseline ripetibili di frame-time/FPS su desktop e dispositivo mobile.
5. **P1 — Asset audit incompleto:** serve inventario di sprite, texture, modelli procedurali, fondali, font e audio con dimensioni e riuso.
6. **P2 — Debito VFX/accessibilità:** verificare preset, riduzione movimento, leggibilità in scene affollate e accumulo di particelle.

## 8. Attività G0 ancora aperte

- [ ] Acquisire screenshot/video baseline di menu, gameplay, campagna, combattimento, danni, esplosioni, pausa e game over.
- [ ] Confrontare visivamente modalità predefinita e `?2d=1`.
- [ ] Misurare frame-time/FPS e memoria su desktop e mobile di riferimento.
- [ ] Inventariare asset e dimensioni effettive.
- [ ] Verificare flusso Tornil autenticato/ospite e API classifica sulla versione corrente.
- [ ] Verificare build dedicata e test pertinenti sulla baseline corrente.
- [ ] Preparare una matrice delle differenze tra `main` e `redesign/aurora-squadron-flight-deck` limitata ad Aurora Squadron principale.

## 9. Criterio di uscita G0

G0 può essere dichiarato SUPERATO soltanto quando le attività aperte che determinano la baseline sono state verificate o esplicitamente registrate come non eseguibili con motivazione, e quando sono chiari:
- l'identità multi-scenario da preservare;
- il requisito tecnico della presentazione 2D;
- lo stato effettivo di gameplay, asset, VFX, audio e prestazioni;
- il punto di partenza riproducibile per G1.

**Prossimo gate:** G1 — Game Design e Art Bible. Non iniziare G2–G6 prima dell'approvazione della direzione in G1.
