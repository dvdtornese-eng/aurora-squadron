# G0 — Verifica remota supplementare

**Data:** 13 dicembre 2026  
**Ambito:** esclusivamente `app-sorgenti/aurora-squadron/` principale; esclusi `pacifico/` e `volo/`.  
**Branch:** `audit/aurora-squadron-g0`.

## 1. Stato del branch e baseline

- Branch audit: `1ee5368bcf8ef3742dfd3ff60d17f3b2afdb2a6a`.
- Baseline `main` registrata nell'audit iniziale: `2fa2384f63ee4a1d1c47984efa30f0ac47d19823`.
- Head `main) rilevato durante la verifica: `d5db7147f3ac859fc0bdc2ae3d35ff945691c5f0`.
- Il confronto Git tra branch audit e `main` risulta `diverged` (main avanti di 6 commit, branch audit avanti di 3 commit).
- I file elencati dal confronto sono tutti sotto `app-sorgenti/aurora-squadron/pacifico/`; nessun file del gioco principale 2D risulta modificato nei commit successivi alla baseline.
- Non sincronizzare il branch audit con `main` solo per eliminare il divario: i commit successivi riguardano il progetto Pacifico separato e non sono necessari a questo audit.

## 2. Inventario remoto dei file

L'albero Git ricorsivo del commit head di `main` è stato letto senza troncamento. Escludendo `pacifico/` e `volo/`, il perimetro Aurora Squadron principale contiene **53 file**.

File binari rilevati nel perimetro (6; totale 143.106 byte):

| File | Dimensione |
|---|---:|
| `public/copertina.webp` | 77.498 B |
| `src/font/chakra-petch-latin-500-normal.woff2` | 9.956 B |
| `src/font/chakra-petch-latin-600-normal.woff2` | 9.968 B |
| `src/font/chakra-petch-latin-700-normal.woff2` | 9.900 B |
| `src/font/ibm-plex-mono-latin-500-normal.woff2` | 14.888 B |
| `src/font/saira-stencil-one-latin-400-normal.woff2` | 20.896 B |

Questo conteggio descrive i file binari versionati nel perimetro Git esaminato; non misura memoria GPU, asset generati a runtime, costo delle geometrie procedurali o qualità visiva. È coerente con l'uso significativo di rendering e asset procedurali già descritto nell'audit iniziale.

## 3. Pull request e isolamento

Le PR storiche #104, #105, #106 e #107 risultano chiuse. Non è presente una PR aperta dedicata al branch `audit/aurora-squadron-g0`. La PR aperta individuata durante la verifica riguarda Riordino Backup e non è pertinente ad Aurora Squadron.

Nessuna modifica è stata apportata a `main`, a `pacifico/`, a `volo/` o al deploy. Questo documento è l'unica aggiunta prevista da questa verifica remota.

## 4. CI: interpretazione corretta

La run `Pubblica su Aruba` n. 798 (ID `49096720153`) ha conclusione `success` sul commit `ef3390dc5fb5b970e7ef32574df7da16dc7e1ac3`. I job disponibili riportano esito positivo per compilazione sito, controlli PHP, caricamento FTP e verifica disponibilità.

La run è precedente all'head `main` rilevato in questa verifica e riguarda la pipeline complessiva del portale. Non costituisce prova di build isolata della baseline 2D corrente, né di test browser, parità 2D, qualità visiva o prestazioni. Non va usata per chiudere questi punti.

## 5. Stato delle verifiche G0

| Verifica | Stato | Evidenza / motivo |
|---|---|---|
| Struttura e architettura sorgente | VERIFICATA DA CODICE | Audit statico iniziale |
| Stato branch e confronto con main | VERIFICATA DA GITHUB | Nessun cambiamento nel perimetro 2D dopo la baseline |
| Inventario binari versionati | VERIFICATO DA GITHUB | 6 file, 143.106 byte |
| PR storiche e isolamento Pacifico | VERIFICATO DA GITHUB | PR storiche chiuse; differenze recenti solo in `pacifico/` |
| Build dedicata locale | NON ESEGUITA | Richiede ambiente Node locale e dipendenze |
| Test browser e console | NON ESEGUITI | Richiedono esecuzione reale |
| Screenshot/video delle 10 scene | NON ESEGUITI | Richiedono browser e acquisizione visiva |
| Confronto visivo default vs `?2d=1` | NON ESEGUITO | Non deducibile dal solo codice |
| Benchmark desktop e mobile | NON ESEGUITI | Richiedono dispositivi reali |
| Flussi ospite/autenticato e classifica | NON ESEGUITI | Richiedono sessioni e verifica runtime |

## 6. Decisione

**G0 resta IN CORSO e NON SUPERATO.** La parte di ricognizione remota è completata; non è corretto dichiarare chiuso il gate senza le verifiche runtime indicate sopra.

**Prossimo passaggio necessario:** eseguire sul Mac la checklist `G0-VALIDATION-CHECKLIST.md`, acquisire le evidenze e riportarle nel repository. G1 non parte finché G0 non viene verificato e approvato.


## 7. Automazione build isolata aggiunta

È stato aggiunto il workflow `.github/workflows/aurora-squadron-g0.yml` sul branch audit (commit `0be3e00c7d99b1fa0d08ec3dd804551ab7eb540a`). Il workflow, quando eseguito, installa le dipendenze dalla lockfile, compila esclusivamente la app principale con la configurazione Vite dedicata, verifica l'HTML di output e conserva l'artefatto per 7 giorni. Non esegue deploy e non include `pacifico/` o `volo/`.

La configurazione Vite conferma che l'output atteso è `dist/_privato/apps/aurora-squadron/index.html`.

È stata aperta la PR in bozza [#148](https://github.com/dvdtornese-eng/tornil/pull/148), senza merge. Il controllo remoto dei workflow associati al commit non restituisce ancora alcuna run, né per evento push né per evento pull_request. Pertanto la pipeline è stata predisposta ma **non è ancora stata eseguita/verificata**; non si attribuisce alcun esito positivo alla build.

La copia locale sul Mac risulta invece essere il branch `main`, non il branch audit. Non è stato richiesto di cambiare branch né di eseguire comandi locali.
