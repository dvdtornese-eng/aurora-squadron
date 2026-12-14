# G0 — Piano di verifica riproducibile

Questo documento completa il piano di audit statico. Le verifiche visive e prestazionali devono essere eseguite su una build reale; non vanno simulate leggendo il codice.

## Preparazione locale

Dalla root del repository:

```bash
npm ci
npx vite build --config app-sorgenti/aurora-squadron/vite.config.js
npx vite --config app-sorgenti/aurora-squadron/vite.config.js --host 127.0.0.1
```

Aprire l'indirizzo locale stampato da Vite. Per confrontare i renderer, aprire la stessa build con e senza `?2d=1`.

Non usare il comando root `npm run build` come unico test di Aurora: compila anche le altre applicazioni, incluse le app sorelle `volo/` e `pacifico/`.

## Matrice minima delle scene

Per ogni scena acquisire screenshot alla stessa dimensione viewport e annotare browser, sistema operativo, DPR, preset e modalità renderer.

| ID | Schermata/scena | Cosa verificare |
|---|---|---|
| G0-V01 | Menu iniziale | gerarchia, identità visiva, leggibilità, caricamento, assenza di errori |
| G0-V02 | Hangar / selezione pilota | silhouette e proporzioni aereo, materiali, luce, dettagli e coerenza tra piloti |
| G0-V03 | Selezione teatro / briefing | varietà reale dei teatri, chiarezza missione, coerenza palette e ambientazione |
| G0-V04 | Gameplay tranquillo | terreno, parallasse, nuvole, meteo, leggibilità del giocatore |
| G0-V05 | Combattimento affollato | leggibilità proiettili, nemici, HUD, priorità visive |
| G0-V06 | Impatto ed esplosione | flash, particelle, fumo, schegge, anello d'urto, persistenza e stratificazione |
| G0-V07 | Danni progressivi | fumo/fiamme coerenti con HP e non invasivi |
| G0-V08 | Boss e unità terrestri/navali | silhouette, scala, contrasto e corretto piano di profondità |
| G0-V09 | Pausa / game over / debrief | continuità visiva e usabilità |
| G0-V10 | Mobile touch | controlli, ritaglio, testo, safe area, prestazioni e input |

## Confronto 2D obbligatorio

Ripetere almeno G0-V02, V03, V04, V05, V06 e V08:
- build predefinita;
- stessa build con `?2d=1`.

Registrare per ciascuna:
- elementi che scompaiono o cambiano;
- qualità percepita e leggibilità;
- eventuali differenze di posizione/allineamento;
- errori console e problemi di caricamento;
- costo di rendering osservabile.

Il requisito di progetto è che la versione finale sia 2D nativa. Questo test serve a quantificare la distanza tra il fallback attuale e il risultato richiesto; non è una proposta di mantenere il fallback invariato.

## Prestazioni

Su almeno un desktop e un dispositivo mobile reale, eseguire una sessione di 3 minuti in una scena tranquilla e una in una scena affollata. Registrare:
- FPS medio e 1% low, se disponibile;
- frame-time mediano e 95° percentile;
- memoria JS e memoria GPU, se disponibile;
- tempo iniziale al primo frame giocabile;
- picchi e stutter durante esplosioni e boss;
- preset qualità e DPR effettivi.

Non usare una sola media FPS: i picchi di frame-time sono importanti per un arcade.

## Account e persistenza

Eseguire in due sessioni separate:
1. ospite/non autenticato;
2. utente autenticato sul portale Tornil.

Verificare accesso, menu, ripresa progressione, registrazione punteggi e gestione degli errori di rete. Non utilizzare credenziali reali nei log o negli screenshot condivisi.

## Evidenze richieste per chiudere G0

- Screenshot originali delle scene sopra, almeno in modalità 2D richiesta.
- Video breve di gameplay con combattimento e boss.
- Output della build dedicata e console senza errori bloccanti.
- Tabella prestazioni desktop/mobile.
- Tabella differenze renderer 3D attuale vs fallback 2D.
- Inventario degli asset effettivi con peso, dimensioni e tipo.
- Esito account ospite/autenticato.

Se una verifica non è possibile, segnare `NON ESEGUITA` con motivo e responsabile. Non segnare `PASSATA` per assenza di segnalazioni.


## Stato CI automatizzata

La build dedicata è stata eseguita da GitHub Actions sul branch di audit e risulta superata:
- run push #3, ID `49111687234`: SUCCESS;
- run pull_request #4, ID `49111691093`: SUCCESS;
- artefatto della run PR #4: `aurora-squadron-g0-build`, ID `16674659901`.

Questa evidenza soddisfa la voce “build dedicata” per la compilazione CI. Non soddisfa le voci di avvio browser, console runtime, acquisizione visiva, parità 2D o benchmark: restano da eseguire su un runtime reale.


## Estensione QA browser

- [x] Chromium CI: menu, selezione pilota e avvio partita modalità predefinita.
- [x] Chromium CI: menu, selezione pilota e avvio partita con `?2d=1`.
- [x] Nessun errore JavaScript non gestito nei due percorsi desktop emulati.
- [x] Screenshot menu e gameplay acquisiti per entrambe le modalità.
- [ ] Chromium touch 390×844: test aggiunto, attendere run CI conclusa.
- [ ] Misurazione FPS/frame-time/memoria su dispositivi reali.
- [ ] Prove account ospite/autenticato e classifica sull'hosting.
- [ ] Copertura delle 11 missioni, boss, pausa, game-over e progressione.

## Aggiornamento 14 dicembre 2026 — flussi funzionali
- [x] Ricognizione statica Campaign, Hangar, selezione pilota, retry/checkpoint, pausa e classifica.
- [ ] Esecuzione CI del nuovo smoke test Campaign/Hangar/pause-resume.
- [ ] Esecuzione CI del test mobile touch.
- [ ] Prova runtime di game-over, vittoria e retry stage.
- [ ] Verifica account/classifica su hosting con sessione reale.
- [ ] Benchmark FPS, frame-time e memoria su dispositivi reali.

## Aggiornamento 14 dicembre 2026 — CI conclusa
- [x] Build dedicata Aurora Squadron principale su GitHub Actions.
- [x] Verifica file HTML di output.
- [x] Playwright Chromium: renderer default.
- [x] Playwright Chromium: fallback `?2d=1`.
- [x] Playwright mobile emulato: viewport 390×844, touch e controllo overflow.
- [x] Playwright: Campaign, 11 stage, blocco stage 2 guest, Hangar, lancio e pausa/ripresa.
- [x] Push run #39 e PR run #40 concluse con successo; 4/4 test ciascuna.
- [ ] Prova automatica di sconfitta, vittoria, retry e avanzamento reale tra stage.
- [ ] Verifica account/classifica su hosting con sessione reale.
- [ ] Benchmark FPS, frame-time e memoria su dispositivi reali.
- [ ] Ispezione visiva di tutte le 11 ambientazioni e parità 2D.
- [ ] Verifica architettura 2D indipendente da Three.js/WebGL.

## Risultati ricognizione architettura/campagna — 14 dicembre 2026
- [x] Accertata dipendenza del percorso `?2d=1` da Three.js e possibile WebGL per il baking degli sprite.
- [x] Documentato il requisito per un renderer Canvas 2D nativo e indipendente da WebGL nei gate di progettazione/implementazione.
- [x] Confrontato il catalogo dei 12 archetipi boss con la campagna: soltanto 4 tipi sono assegnati agli 11 stage attivi.
- [x] Documentato che il catalogo di ambientazioni/biomi non equivale a campagne alternative già giocabili.
- [ ] Verificare su browser l'effettiva qualità del fallback senza WebGL (attualmente non testabile con il solo parametro `?2d=1`).
- [ ] Completare test di sconfitta/vittoria/retry e progressione tra stage.
- [ ] Verificare account e classifica sull'hosting live.
- [ ] Misurare prestazioni su dispositivi fisici.

## Chiusura Gate G0 — 14 dicembre 2026

Questa sezione sostituisce gli stati provvisori riportati negli aggiornamenti precedenti. Il gate G0 è un audit di baseline: non certifica la qualità finale del gioco né sostituisce i test di accettazione dei gate di implementazione.

### Evidenze finali riproducibili

- [x] Build Vite isolata dell'app principale completata su GitHub Actions.
- [x] Verifica dell'HTML prodotto.
- [x] Chromium Playwright: renderer predefinito.
- [x] Chromium Playwright: percorso `?2d=1`.
- [x] Chromium touch emulato: 390×844, tap, layout e assenza overflow orizzontale.
- [x] Navigazione Campaign: 11 stage visibili e stage 2 bloccato per ospite.
- [x] Hangar, selezione velivolo, lancio, pausa e ripresa.
- [x] Sconfitta, schermata Mission Failed, retry dallo stage 2, transizione allo stage 3, vittoria e Fly Again.
- [x] Assenza di errori JavaScript non gestiti nei cinque scenari browser.
- [x] Artefatti build e browser caricati e conservati per 7 giorni.

**Run conclusiva:** GitHub Actions push run #54, ID `49179155438`, commit `cb440bbf03a9eb6c8f7c40b106023f4be10c298a`. Esito SUCCESS. Log Playwright: **5 test superati in 41,1 secondi**. Build Vite completata; output HTML verificato.

**Artefatti della run #54:**
- Browser evidence: ID `16703276791`, 4.238.379 byte, SHA-256 `277bf669ce24c9d9d137d539d5e5d2023d736a75c1363547daa3255f831fe58b`.
- Build: ID `16702608840`, 445.457 byte, SHA-256 `1efa5b04211ab8312a4f3ef1f6d757c0eef8bf63832334c3822baca531f0ec25`.

### Rischi e verifiche trasferiti ai gate competenti

| Voce | Esito G0 | Gate di presa in carico |
|---|---|---|
| Renderer attuale ibrido e dipendenza Three.js/WebGL anche nel percorso `?2d=1` | Accertato da codice; requisito 2D nativo formalizzato | G1 decisione, G2 architettura e implementazione |
| Campagna attiva limitata al Pacifico 1942; sei velivoli; 12 archetipi boss, quattro assegnati | Accertato da codice; discrepanza di identità registrata | G1 Game Design |
| Hangar non autonomo, ma riuso della selezione pilota | Accertato da codice | G1 Game Design |
| Account, sessioni e classifica sull'hosting reale | Non eseguibile senza sessione/account di test e ambiente hosting | G8 e G10 |
| FPS, frame-time, memoria e stabilità su hardware fisico | Non eseguibile dal runner CI né da questo accesso remoto | G9 e G10 |
| Ispezione visiva completa delle 11 missioni | Non completata: gli smoke test coprono l'avvio e i flussi, non una revisione artistica di ogni stage | G1 definisce baseline visiva; G3/G9/G10 verificano |
| Rendering realmente indipendente da WebGL | Non presente nella baseline; il fallback attuale non è una prova di autonomia | G1/G2 |
| Chunk JavaScript da 1.077,71 kB minificati | Warning di build registrato, non bloccante per la compilazione | G9 |
| `npm ci` segnala 2 vulnerabilità high nel dependency tree root | Warning di sicurezza registrato; la successiva installazione Playwright non è una verifica sostitutiva dell'audit lockfile | G9, con report `npm audit` dedicato |

### Decisione di uscita

**G0 — AUDIT E RICOGNIZIONE: SUPERATO.**

La baseline è stata ricostruita, le discrepanze funzionali e architetturali sono documentate, la build isolata è riproducibile e i cinque scenari browser disponibili sono passati. Le prove non accessibili da questo ambiente sono esplicitamente registrate come non eseguite e trasferite ai gate competenti: non vengono presentate come superate.

G0 non approva la qualità finale, non approva il renderer attuale come 2D nativo, non certifica account reali o prestazioni su dispositivi fisici e non autorizza il merge automatico. Il gate successivo è G1 — Game Design e Art Bible. La PR resta draft/non integrata fino a revisione della baseline.
