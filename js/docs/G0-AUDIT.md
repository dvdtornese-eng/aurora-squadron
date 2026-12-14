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

Quindi non è corretto descrivere la build attuale come esclusivamente 2D. La modalità `?2d=1` disattiva la scena 3D durante il gameplay, ma non elimina la dipendenza da Three.js: `models.js` importa `tre.js` e, quando WebGL è disponibile, `initSprites()` usa Three.js per cuocere i modelli in sprite 2D. Se WebGL non è disponibile, gli sprite non vengono cotti e il gioco usa disegni di riserva. La richiesta finale va tradotta in G1/G2 come pipeline 2D nativa, avviabile e giocabile senza Three.js/WebGL, con asset 2D dedicati e qualità verificabile. Prima di pianificare l'intervento, va misurata la perdita visiva e funzionale del fallback esistente.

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


## 10. Integrazione audit — verifica approfondita (13 dicembre 2026)

### 10.1 Confronto Git corretto

Il confronto GitHub tra `main` e `redesign/aurora-squadron-flight-deck` restituisce:
- stato `diverged`;
- branch storico avanti di 16 commit e indietro di 96 rispetto a main;
- merge-base `c39ea6657a59ce020dd8e3f08cd37e08da2ed51e`.

Il branch storico **non è una versione pronta da ripristinare** e non contiene una campagna storica multi-teatro: la sua `campaign.js` descrive un universo arcade/fantasy/sci-fi (River Valley, Salt Desert, Frozen Peaks, Kingdom of Stone, Coral Sea, Xeno Frontier, Moonfall, Magma Fields, Storm Sea, Sunset City, Abyssal Citadel), con personaggi e velivoli immaginari. È utile come riferimento per la varietà di biomi e palette, ma non deve essere reintrodotto in blocco né confuso con una campagna storica.

### 10.2 Renderer: conferma dal percorso effettivo

La lettura di `src/draw.js` conferma che il frame loop chiama `attivo3D()||(SPR&&avvia3D())`. Se il renderer 3D si avvia, il terreno viene renderizzato su texture/scena Three.js e la scena viene composta sotto il canvas 2D; gli aerei sono modelli 3D e il canvas 2D mantiene HUD, proiettili e vari overlay.

La modalità `?2d=1` impedisce l'avvio della scena Three.js durante il gameplay e usa terreno dipinto e renderer 2D di riserva. Non rende però il progetto indipendente da Three.js: `initSprites()` in `src/models.js` può usare WebGL/Three.js per generare gli sprite impiegati poi nel disegno 2D. Se WebGL non è disponibile, questi sprite non vengono creati e vengono usate le alternative di riserva. Alcuni renderer 2D disegnano sagome semplificate, non necessariamente gli stessi modelli e dettagli della modalità predefinita.

**Conclusione:** oggi il progetto è un arcade con simulazione/collisioni 2D e presentazione visiva ibrida 3D+2D predefinita, non un gioco rigorosamente 2D. La modalità 2D esiste già, ma la sua parità qualitativa non è dimostrata. G1 deve fissare l'obiettivo 2D e G2 dovrà progettare una pipeline 2D nativa senza dipendenza runtime da Three.js, solo dopo aver verificato gli asset riutilizzabili.

### 10.3 Direzione artistica e documentazione in conflitto

`docs/ART-DIRECTION.md` dichiara Pacific 1942 come direzione vincolante, pur ammettendo una scena 3D ausiliaria. `docs/IMPLEMENTATION-STATUS.md` documenta la ricostruzione della campagna principale in Pacifico e i sei aerei a elica. Questi documenti descrivono l'intento della tranche precedente, non il brief attuale del proprietario. Devono essere revisionati in G1 dopo una decisione esplicita, non assunti come requisiti permanenti.

### 10.4 Asset e rendering — inventario preliminare verificato dal codice

- `src/models.js`: generazione/gestione di sprite e modelli procedurali per aerei, nemici e mezzi; i modelli sono usati sia dal renderer 3D sia da disegni/sprite derivati.
- `src/sprites2d.js`: nuvole e sagome 2D semplici di riserva.
- `src/actors2d.js`: meteo, foschia, passaggi in formazione e disegno 2D di riserva di attori.
- `src/terrain.js`: generatore procedurale di terreno e chunk 2D; include palette e mondi non-Pacifico ancora definiti nel codice.
- `src/paesaggio3d.js`: paesaggio 3D procedurale, geometrie, superfici e oggetti.
- `src/render3d.js`: scena Three.js, luci/ombre, modelli, particelle e bloom.
- `src/audio.js`: musica e SFX generati via Web Audio, con temi composti nel codice.
- `public/`: inventario binario non ancora enumerato; da verificare su checkout locale o tramite elenco ricorsivo dei contenuti.

L'inventario è preliminare: non sono stati ancora misurati peso, risoluzione, dimensioni texture, numero di triangoli, costo GPU, licenze o qualità percettiva degli asset.

### 10.5 CI / build — prova disponibile

Per il commit `ef3390dc5fb5b970e7ef32574df7da16dc7e1ac3` è presente la run GitHub Actions `Pubblica su Aruba` n. 798 (run ID `49096720153`), conclusa con esito `success`. I job riportano installazione dipendenze, compilazione del sito, controlli PHP, upload FTP e verifica disponibilità completati.

Il comando root `npm run build` include la build dedicata di Aurora Squadron principale, ma include anche altre applicazioni, tra cui `volo/` e `pacifico/`. Questa run dimostra che la pipeline complessiva è riuscita su quel commit; **non dimostra** un test visivo, una misura FPS, una parità 2D o la correttezza di ogni scena di Aurora Squadron.

### 10.6 Decisioni tecniche provvisorie per G1 (da approvare)

1. Mantenere intatta l'identità di Aurora Squadron 2D e non convertirlo in Aurora Pacifico.
2. Non ripristinare automaticamente il branch fantasy storico: usarlo solo come riferimento per la varietà visiva e verificare la campagna desiderata con il proprietario.
3. Definire 2D nativo come requisito: nessun renderer Three.js necessario per avviare o giocare la versione 2D finale.
4. Riutilizzare simulazione, script missione, collisioni, sistemi di spawn, stato e audio ove compatibili; valutare separatamente gli asset che oggi esistono solo come modelli 3D.
5. Evitare la riscrittura del gameplay finché l'audit non mostra problemi funzionali; la priorità è la direzione e la pipeline di presentazione.
6. Nessun merge di questo branch di audit su main e nessun deploy automatico.



### 10.7 Precisazione sulla dipendenza 3D della modalità 2D

La distinzione è ora verificata direttamente nel percorso di bootstrap:
- `src/main.js` importa `models.js` e avvia `initSprites()`;
- `src/models.js` importa `tre.js`; `initSprites()` ritorna subito se `HAS3D` è falso, altrimenti crea un renderer WebGL e cuoce modelli Three.js in canvas/sprite;
- `src/draw.js` usa `?2d=1` per non avviare la scena 3D di gameplay, ma mantiene i moduli e gli sprite generati;
- `src/render3d.js` e `src/paesaggio3d.js` restano parte del grafo dei moduli.

Perciò la modalità esistente è un **percorso di gameplay 2D con asset derivati anche da modelli 3D**, non una build 2D autonoma priva di Three.js/WebGL. La pipeline autonoma è un requisito da progettare in G1/G2. Non si interviene sul codice di rendering in G0.


## 11. Approfondimento campagna, piloti e mondi — G0

La lettura integrale di `src/campaign.js` conferma che la campagna giocabile attualmente dichiarata contiene 11 stage, tutti ambientati nel Pacifico tra maggio e novembre 1942: Coral Sea, Port Moresby, Midway, Aleutian Approach, Guadalcanal, Eastern Solomons, Henderson Field, Santa Cruz, Cape Esperance, Buna–Gona e Ironbottom Sound.

Il roster contiene sei piloti e sei velivoli: F4F Wildcat, P-40 Warhawk, SBD Dauntless, P-38 Lightning, P-39 Airacobra e TBD Devastator. Sono presenti identità nazionali e ruoli differenti, ma la campagna non si estende ancora a teatri storici diversi dal Pacifico 1942.

`src/terrain.js` conserva invece un catalogo tecnico di mondi e palette molto più ampio: oceano, fiume, deserto, montagna, ambientazione medievale, isole, alieno, luna, vulcano, giungla, città e cittadella, oltre a palette stagionali e atmosferiche. La loro presenza nel codice non dimostra che siano missioni complete, bilanciate, accessibili dal menu o coerenti con il tono storico del gioco. Il branch storico `redesign/aurora-squadron-flight-deck` aveva 11 ambientazioni arcade/fantasy/sci-fi, non una seconda campagna storica: è un riferimento per varietà di biomi e palette, non materiale da ripristinare senza selezione.

**Implicazione per G1:** la varietà va progettata a livello di campagne/teatri, fazioni, aerei, obiettivi e linguaggio visivo, non ottenuta semplicemente riciclando i mondi tecnici esistenti. La campagna Pacifico 1942 può restare una campagna storica autonoma, ma non deve diventare l'unico universo di Aurora Squadron se si vuole preservare una selezione ampia di scenari e missioni. Non si aggiungono ora contenuti né si modifica `campaign.js` durante G0.

## 12. Copertura mobile — test aggiunto, esito pendente

È stato aggiunto `tests/e2e/g0.spec.js` un terzo test con contesto Chromium touch, viewport 390×844 e device scale factor 2. Il test controlla overflow orizzontale, dimensioni del canvas, tap su menu e selezione pilota, ingresso in partita e assenza di errori JavaScript non gestiti. La sua presenza nel branch è verificata; non si attribuisce un esito positivo finché una run CI non lo esegue.

## 13. Chiusura G0 — baseline e passaggio a G1 (14 dicembre 2026)

La baseline G0 è stata completata con una run browser CI conclusiva sul commit `cb440bbf03a9eb6c8f7c40b106023f4be10c298a`: build Vite dedicata riuscita, output verificato e 5/5 test Playwright superati (default, `?2d=1`, mobile touch emulato, Campaign/Hangar/pause, defeat/retry/next-stage/victory/restart). Run push #54, ID `49179155438`. Le evidenze e i relativi hash sono riportati in `G0-VERIFICA-REMOTA.md`.

Il test di missione finale attiva gli handler reali tramite un seam QA opt-in e verifica le schermate/pulsanti. Non è una partita arcade completa giocata automaticamente. La copertura hardware, account reali, prestazioni, revisione artistica di tutti gli stage e autonomia no-WebGL resta assegnata ai gate di implementazione e accettazione.

### Baseline vincolante per G1

1. Aurora Squadron principale rimane distinto da Aurora Pacifico 3D.
2. L'identità da progettare è multi-scenario: la campagna Pacifico 1942 corrente non è sufficiente a rappresentare da sola l'intero progetto. Non ripristinare in blocco la vecchia campagna fantasy/sci-fi.
3. Il prodotto finale richiesto è 2D nativo. Il percorso `?2d=1` attuale è un fallback e dipende ancora da Three.js/WebGL per parte degli asset.
4. I sistemi esistenti di simulazione, collisione, spawn, combattimento, audio, progressione e VFX sono patrimonio da valutare e riutilizzare, non da riscrivere automaticamente.
5. Le 11 ambientazioni attive, i sei velivoli e i 12 archetipi boss (solo quattro assegnati alla campagna corrente) costituiscono la baseline documentata.
6. Il bundle >900 kB e le due vulnerabilità high segnalate da `npm ci` sono debito tecnico da misurare e trattare in G9.

**Decisione gate:** G0 SUPERATO. G1 — Game Design e Art Bible — può iniziare. Nessun codice di Pacifico, Volo o `main` è stato modificato e nessun deploy è stato eseguito.
