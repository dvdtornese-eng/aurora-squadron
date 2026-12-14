# G0 — Verifica remota supplementare

**Data aggiornamento:** 13 dicembre 2026  
**Ambito:** esclusivamente `app-sorgenti/aurora-squadron/` principale; esclusi `pacifico/` e `volo/`.  
**Branch:** `audit/aurora-squadron-g0`  
**PR:** [#148 — G0 audit and isolated build verification](https://github.com/dvdtornese-eng/tornil/pull/148) — aperta, in bozza, non integrata.

## 1. Stato del branch e isolamento

Il branch audit è separato da `main`. Il confronto Git documentato nell'audit iniziale aveva rilevato divergenza; i commit successivi di `main` esaminati in quella ricognizione interessavano soltanto `pacifico/`. Non si sincronizza il branch alla cieca e non si integra la PR finché il gate non è verificato.

La PR #148 contiene documentazione G0 e il workflow di build dedicato. Non modifica il gameplay e non esegue deploy. Restano esclusi dal perimetro `pacifico/`, `volo/` e tutte le altre app Tornil.

## 2. Inventario remoto dei file

L'albero Git ricorsivo esaminato nell'audit iniziale conteneva, per l'app principale e al netto di `pacifico/` e `volo/`, **53 file**. I binari versionati rilevati erano 6, per un totale di 143.106 byte:

| File | Dimensione |
|---|---:|
| `public/copertina.webp` | 77.498 B |
| `src/font/chakra-petch-latin-500-normal.woff2` | 9.956 B |
| `src/font/chakra-petch-latin-600-normal.woff2` | 9.968 B |
| `src/font/chakra-petch-latin-700-normal.woff2` | 9.900 B |
| `src/font/ibm-plex-mono-latin-500-normal.woff2` | 14.888 B |
| `src/font/saira-stencil-one-latin-400-normal.woff2` | 20.896 B |

È un inventario dei binari versionati, non una misura degli asset generati a runtime, delle geometrie, della memoria GPU o della qualità visiva.

## 3. Build isolata — eseguita con successo

È stato aggiunto `.github/workflows/aurora-squadron-g0.yml` sul branch audit. Il workflow:
- usa Node.js 22;
- installa le dipendenze con `npm ci` dalla lockfile root;
- esegue esclusivamente `npx vite build --config app-sorgenti/aurora-squadron/vite.config.js`;
- verifica che `dist/_privato/apps/aurora-squadron/index.html` esista e non sia vuoto;
- conserva l'output come artefatto per 7 giorni;
- non pubblica su Aruba e non compila `pacifico/` o `volo/`.

**Evidenze GitHub Actions sul commit `e87c04b22275972e20cfeb0f937db89343481403`:**

| Evento | Run | Esito | Passaggi |
|---|---:|---|---|
| push | #3 — ID `49111687234` | SUCCESS | installazione, build Vite dedicata, verifica HTML, upload artefatto |
| pull_request | #4 — ID `49111691093` | SUCCESS | installazione, build Vite dedicata, verifica HTML, upload artefatto |

Una seconda coppia di esecuzioni, dopo gli aggiornamenti della documentazione G0, ha ripetuto con successo gli stessi passaggi sul commit `8c8f8c664c1a5668c397f686177942f801e65f35`:

| Evento | Run | Esito |
|---|---:|---|
| push | #8 — ID `49173539314` | SUCCESS |
| pull_request | #9 — ID `49173541670` | SUCCESS |

Per la run PR #9 è stato verificato un secondo artefatto:
- nome: `aurora-squadron-g0-build`;
- ID: `16700966561`;
- dimensione: 445.392 byte;
- SHA-256: `8a721e67ae160504a0b13dea5c4266fbc78aa970044eded62649a7a8f0db241f`;
- scadenza prevista: 20 dicembre 2026.

Per la run PR #4 era stato verificato l'artefatto:
- nome: `aurora-squadron-g0-build`;
- ID: `16674659901`;
- dimensione: 445.392 byte;
- SHA-256: `fa31bdee6e49a15832b73d73e56f3114bc821c8d094c4400caff6bd6a7f95745`;
- scadenza prevista: 20 dicembre 2026.

**Conclusione:** la compilazione isolata dell'app principale è verificata da CI. Questo risultato non certifica avvio in browser, assenza di errori runtime, qualità visiva, parità tra renderer, FPS, input touch o funzionamento degli account.

## 4. Chiarimento architetturale 2D / 3D

La lettura di `src/main.js`, `src/draw.js`, `src/models.js`, `src/render3d.js` e `src/tre.js` consente di precisare il comportamento:

1. Il loop di disegno tenta di avviare la scena Three.js quando non è già attiva e gli sprite sono disponibili.
2. La scena predefinita usa Three.js per terreno, paesaggio e modelli; il canvas 2D resta responsabile di HUD, proiettili, overlay e altri effetti.
3. Il parametro `?2d=1` impedisce l'avvio della scena di gioco Three.js e seleziona il terreno dipinto e i renderer 2D di riserva.
4. **La modalità 2D non è però indipendente da Three.js:** `main.js` importa `models.js` e `render3d.js`; `models.js` importa `tre.js`; quando WebGL è disponibile, `initSprites()` usa un renderer Three.js per cuocere i modelli in sprite 2D. Se WebGL non è disponibile, `initSprites()` non produce quegli sprite e il gioco ricade sui disegni di riserva, la cui parità visiva non è verificata.

Quindi `?2d=1` significa “nessuna scena 3D durante il gameplay”, non “build 2D autonoma senza dipendenza Three.js”. Il requisito finale dovrà essere una pipeline 2D nativa, con asset e rendering utilizzabili senza WebGL/Three.js a runtime. La progettazione di questa trasformazione appartiene a G1/G2, non va anticipata modificando il renderer durante l'audit.

## 5. Stato delle verifiche G0

| Verifica | Stato | Evidenza / limite |
|---|---|---|
| Struttura e architettura sorgente | VERIFICATA DA CODICE | Moduli principali ispezionati |
| Stato branch e isolamento | VERIFICATA DA GITHUB | Branch audit e PR dedicata; nessun merge |
| Inventario binari versionati | VERIFICATO DA GITHUB | 6 file, 143.106 byte nell'inventario iniziale |
| Build dedicata | **PASSATA CI** | Quattro run riuscite, due push e due pull_request |
| Artefatto build | **VERIFICATO** | Artefatti PR #4 e #9 presenti, entrambi 445.392 byte |
| Test browser e console | **PASSATI SU CI** | Chromium: 2 test, default e `?2d=1`, entrambi superati; nessun errore JS non gestito |
| Screenshot/video delle 10 scene | PARZIALI | 4 screenshot acquisiti per menu e gameplay default/2D; le 10 scene non sono ancora coperte |
| Confronto visivo default vs `?2d=1` | PARZIALE | Screenshot gameplay molto simili nella singola scena Coral Sea; differenze e parità globali non certificate |
| Benchmark desktop e mobile | NON ESEGUITI | Il browser smoke CI non misura FPS, frame-time o memoria; mobile touch smoke aggiunto ma in attesa di CI |
| Flussi ospite/autenticato e classifica | NON ESEGUITI | Richiedono sessioni runtime |
| Parità dei renderer 2D di riserva | PARZIALE | La scena iniziale provata appare simile; non è verificata l'intera campagna né la resa senza WebGL |
| Flusso account/classifica lato codice | VERIFICATO STATICAMENTE | Frontend e `public/classifica.php` ispezionati; runtime non provato |
| Matrice completa main vs branch storico | PARZIALE | Audit statico e confronto campagna documentati; manca la revisione funzionale completa |

## 6. Account Tornil e classifica — verifica statica

Il frontend `src/overlay.js` carica `classifica.php` con credenziali same-origin e interroga anche `/api/sessione.php` per il token CSRF. L'endpoint effettivo è `public/classifica.php`, copiato dalla publicDir Vite nella radice dell'app pubblicata.

Dal codice server:
- la GET è consentita a un utente autenticato; è consentita anche in modalità app pubblica, in sola lettura;
- un ospite non può registrare un risultato: il POST richiede un account Tornil;
- il POST autenticato verifica origine e token CSRF;
- i valori ricevuti vengono convertiti e limitati a intervalli massimi, ma restano dati dichiarati dal client: non esiste una simulazione server-side del volo né una verifica anti-cheat robusta;
- il record e i trofei sono conservati nel database SQLite centrale del portale.

Il frontend mostra lo stato ospite/autenticato e, se non può caricare la classifica, presenta un fallback locale. La verifica del codice non dimostra però che routing `gate.php`, sessione, cookie, CSRF, permessi e persistenza funzionino sull'hosting attuale: questi punti restano da provare con sessioni reali, senza esporre credenziali.

La schermata menu espone tre azioni distinte — Scramble, Campaign e Hangar — e indica lo stato account come Guest/Connected. Il test CI attuale copre Scramble e selezione pilota, non apre ancora Campaign/Hangar né simula un account autenticato.

## 7.1 Evidenza browser e confronto visivo

La run PR #21 — ID `49173763447` — ha completato con successo tutti i passaggi:
- build isolata Vite;
- installazione Playwright e Chromium;
- preview server locale del runner;
- test browser default;
- test browser con `?2d=1`;
- upload artefatti.

Il log Playwright registra **2 test superati in 28,9 secondi**. I test aprono il menu, passano alla selezione pilota, avviano la partita, attendono il rendering, verificano pixel visibili sul canvas e assenza di errori JavaScript non gestiti. In modalità `?2d=1` verificano inoltre l'assenza del canvas della scena 3D (`#c3`).

Artefatti della run:
- build: `aurora-squadron-g0-build`, ID `16700923956`, 445.392 byte;
- screenshot e output test: `aurora-squadron-g0-browser-evidence`, ID `16700799703`, 2.356.275 byte.

Sono stati scaricati e ispezionati i quattro screenshot: menu e gameplay per modalità predefinita e `?2d=1`. Nella singola scena iniziale Coral Sea, i due gameplay risultano visivamente molto vicini: stessa mappa, aereo, HUD, proiettili e overlay missione; le differenze osservabili sono soprattutto nel rendering di dettagli atmosferici. I due menu sono sostanzialmente identici. Questa osservazione è limitata a una sola missione e a una breve finestra dopo l'avvio: non è una certificazione di parità completa né un benchmark.

È stato aggiunto un ulteriore test mobile touch con viewport 390×844, verifica del layout senza overflow orizzontale, tap su menu/selezione e avvio gameplay. Il test è presente nel branch ma **non è ancora certificato da una run CI conclusa**. La lettura CSS conferma un layout a stage centrato con rapporto logico 360×640, ridimensionamento in base alla viewport, `touch-action:none` sul body e safe-area per i controlli fullscreen/link. Sono segnali di adattamento mobile, non prove di ergonomia o prestazioni touch reali.

## 8. Decisione

**G0 resta IN CORSO e NON SUPERATO.** La build isolata è ora verificata, ma non sostituisce le prove runtime e visive. Non si dichiara superato il gate e non si avvia G1.

La limitazione operativa è esplicita: in questa sessione è possibile intervenire sul repository remoto e verificare CI; non è disponibile il controllo diretto del browser/GUI del Mac né un dispositivo mobile collegato. Non si attribuiscono esiti a test che non sono stati eseguiti.

## 9. Prossimo lavoro

Continuare la verifica della copertura funzionale del menu e della campagna, tenere sotto osservazione l'esecuzione CI del test mobile appena aggiunto e completare la matrice comparativa con il branch storico. Le prove di prestazione su dispositivi reali, i flussi account sull'hosting e la copertura di tutte le missioni restano aperti.

## 7.2 Copertura funzionale aggiuntiva — 14 dicembre 2026

La ricognizione statica di `flow.js`, `state.js`, `overlay.js`, `hangar.js` e `classifica.php` è stata estesa e registrata in `docs/G0-MAPPA-FUNZIONALE.md`.

Nuove osservazioni:
- Campaign espone 11 stage, ma per l'ospite è selezionabile soltanto lo stage 1; per l'account il limite è il massimo livello registrato.
- Hangar richiama la stessa schermata di selezione pilota di Scramble; include scheda aereo e ispezione, ma non è una sezione autonoma di gestione flotta.
- Il retry riparte dal checkpoint registrato all'inizio dello stage.
- La pausa è attivabile con P/Escape e viene richiesta anche quando la scheda browser diventa hidden.
- La classifica valida sessione/origine/CSRF e limita i valori, ma accetta ancora progressione e punteggi dichiarati dal client: non è un sistema anti-cheat.

È stato aggiunto un quarto scenario Playwright per Campaign, blocco dello stage 2 in modalità guest, Hangar, lancio e pausa/ripresa. **Non è ancora eseguito né superato da CI.** Anche il test touch mobile rimane in attesa di una run valida. Le due precedenti prove Playwright restano l'unica evidenza browser superata.

## 7.3 CI completa — 14 dicembre 2026

Le due esecuzioni GitHub Actions sul commit `18762a175a96c361f09023816acf6fca4cd7df25` sono terminate con successo:
- Push run **#39**, ID `49177634634`: build isolata, verifica output, installazione Playwright/Chromium, preview Vite, test browser e upload artefatti completati.
- Pull request run **#40**, ID `49177636409`: stessi passaggi completati.
- Entrambe le esecuzioni riportano **4 test Playwright superati** in un worker: renderer default, fallback `?2d=1`, viewport/touch mobile 390×844, Campaign/Hangar/pausa-ripresa.
- In ciascuna run sono stati generati gli artefatti `aurora-squadron-g0-browser-evidence` e `aurora-squadron-g0-build`. I file restano scaricabili dagli artefatti GitHub per 7 giorni dalla creazione.
- SHA-256 build identico nelle due run: `5df3f339b6442ed720c71c466f59c44f82a9608e89b54bb790d2b7f741df4e22`.

Questa evidenza chiude i blocchi di esecuzione CI e del test touch simulato. Non equivale a test su iPhone/iPad fisici, né a benchmark prestazionali o validazione di tutti gli stati di missione.

### Limiti ancora aperti
- Non è ancora stata automatizzata la verifica end-to-end di sconfitta, vittoria, retry e transizione tra stage fino alla conclusione della campagna.
- Account, cookie, CSRF, persistenza e classifica non sono stati provati contro l'hosting Aruba con sessione reale.
- Nessun FPS/frame-time/memoria su hardware fisico.
- Nessuna verifica visiva completa di tutte le 11 ambientazioni e della parità 2D.
- La modalità `?2d=1` resta dipendente dal percorso asset che importa Three.js e può usare WebGL per la generazione degli sprite; non è ancora una build 2D autonoma priva di WebGL.

**Decisione:** G0 resta IN CORSO. La build isolata e i quattro smoke test browser sono verificati; i limiti sopra richiedono completamento dell'audit e review prima di aprire G1.

## 10. Chiusura formale G0 — 14 dicembre 2026

La presente sezione è l'aggiornamento conclusivo e prevale sulle precedenti note provvisorie che indicavano G0 ancora in corso.

### Run #54 — esito completo

Commit testato: `cb440bbf03a9eb6c8f7c40b106023f4be10c298a`.

GitHub Actions push run #54 (ID `49179155438`) è terminata con successo. Il log certifica:
- Node.js 22.23.5 e installazione dipendenze;
- build Vite dedicata, 38 moduli trasformati, HTML prodotto e verificato;
- installazione Playwright e Chromium;
- avvio preview server isolato;
- **5/5 test Playwright superati in 41,1 secondi**;
- upload degli artefatti browser e build.

Test eseguiti:
1. menu, selezione pilota e gameplay con renderer predefinito;
2. menu, selezione pilota e gameplay con `?2d=1`;
3. layout mobile emulato e input touch 390×844;
4. Campaign, blocco stage 2 per guest, Hangar, lancio e pausa/ripresa;
5. sconfitta, schermata di fallimento, retry checkpoint, avanzamento stage, vittoria e nuovo decollo.

Il quinto test usa un hook QA opt-in (`window.__test`) impostato esclusivamente dal test Playwright prima del caricamento dell'app. Il normale runtime non attiva il hook. Il test invoca gli handler reali di sconfitta, retry, avanzamento e vittoria e verifica le schermate e i pulsanti effettivi; non simula una partita completa fino alla sconfitta o alla vittoria.

Artefatti:
- `aurora-squadron-g0-browser-evidence`, ID `16703276791`, 4.238.379 byte, SHA-256 `277bf669ce24c9d9d137d539d5e5d2023d736a75c1363547daa3255f831fe58b`.
- `aurora-squadron-g0-build`, ID `16702608840`, 445.457 byte, SHA-256 `1efa5b04211ab8312a4f3ef1f6d757c0eef8bf63832334c3822baca531f0ec25`.

### Osservazioni tecniche della build

La build è riuscita ma segnala un bundle JavaScript minificato di 1.077,71 kB, sopra la soglia warning di 900 kB. Inoltre `npm ci` ha riportato due vulnerabilità high nel dependency tree root. La successiva installazione di Playwright ha modificato il dependency tree temporaneo del runner e ha mostrato zero vulnerabilità in quel diverso stato: questo non sostituisce un audit riproducibile della lockfile. Entrambi i punti sono debito tecnico da affrontare in G9 con report dedicato; non vengono nascosti né dichiarati risolti.

### Limiti non certificati da G0

- Il test mobile è emulazione Chromium, non prova su iPhone/iPad o Android fisici.
- Nessun benchmark FPS, 1% low, frame-time o memoria su hardware fisico.
- Nessuna sessione autenticata reale sul portale/hosting; i flussi account sono stati ricostruiti staticamente.
- Nessuna revisione artistica completa di tutte le 11 ambientazioni.
- `?2d=1` disabilita la scena 3D di gameplay ma non rimuove il grafo Three.js/WebGL usato anche per generare sprite.
- Il test di fine missione esercita gli handler e le UI reali tramite il seam QA, non un'intera run arcade naturale.

Queste verifiche sono registrate come non eseguite o trasferite ai gate competenti. Non si trasformano in falsi PASS.

### Decisione

**G0 — AUDIT E RICOGNIZIONE: SUPERATO.**

L'audit ha stabilito una baseline verificabile e riproducibile, chiarito il divario tra simulazione 2D e presentazione ibrida, documentato la discrepanza della campagna multi-scenario, mappato i flussi e aggiunto una suite browser di cinque test verdi. Le verifiche di prodotto e di accettazione che richiedono hardware, account reali o implementazione sono assegnate ai gate successivi.

**G1 è autorizzato a partire.** PR #148 resta draft e non viene integrata in `main` automaticamente.
