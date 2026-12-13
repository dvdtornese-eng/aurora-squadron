# G0 — Mappa funzionale e copertura dei flussi

**Aggiornamento:** 14 dicembre 2026  
**Ambito:** Aurora Squadron principale, branch `audit/aurora-squadron-g0`.  
**Stato:** ricognizione statica aggiuntiva; non costituisce superamento di G0.

## Flussi verificati nel codice

| Flusso | Implementazione osservata | Stato della prova |
|---|---|---|
| Menu principale | Scramble apre la selezione pilota; Campaign apre la selezione dei teatri; Hangar apre la selezione pilota con scheda aereo e interazione di ispezione | Codice letto; nuovo smoke test aggiunto, CI da eseguire |
| Campagna | 11 stage sequenziali; stage accessibili calcolati dal record account `LB.my.lvl`; ospite limitato allo stage 1 | Codice letto; test browser guest aggiunto, CI da eseguire |
| Selezione pilota | Navigazione precedente/successivo, scheda con ruolo, perk, aereo e statistiche; trascinamento per ruotare/ispezionare il modello | Codice letto; il test browser precedente copre apertura e lancio, non tutti i piloti |
| Avvio stage | Reset dello stato, seed e terreno per stage, script di spawn, briefing/banner e checkpoint | Codice letto |
| Avanzamento | `nextStage()` incrementa il livello, cambia tema/palette, pulisce gli oggetti e inizializza difficoltà e script del nuovo stage | Codice letto; tutte le transizioni non sono state giocate |
| Pausa | Tasto P/Escape; sospensione audio; ripresa; pausa automatica quando la scheda browser diventa nascosta | Codice letto; nuovo smoke test aggiunto, CI da eseguire |
| Fine partita | Overlay missione fallita/vittoria, riepilogo score/distanza/combo, retry stage e ritorno al menu | Codice letto; non coperto da test browser automatico |
| Classifica/account | GET same-origin, sessione e CSRF; POST autenticato per registrare il volo; fallback locale quando non disponibile | Solo verifica statica; hosting e sessioni reali non provati |

## Precisazioni funzionali

1. **Hangar non è ancora una sezione autonoma.** Il pulsante Hangar richiama lo stesso overlay di selezione pilota usato da Scramble. L'esperienza offre comunque scheda del pilota, statistiche e ispezione/rotazione dell'aereo. Non esiste nel flusso attuale una schermata separata con inventario, configurazione, livree o gestione della flotta.
2. **La campagna non è una selezione libera dei teatri.** L'overlay abilita il primo stage per l'ospite e fino al livello massimo registrato per l'account. Il record viene letto da `LB.my.lvl`.
3. **La progressione account non è anti-cheat.** Il server limita i campi numerici ricevuti, ma accetta dal client livello, punteggio, distanza, combo e configurazione dichiarati. Un client modificato può quindi inviare valori non ottenuti attraverso il normale gameplay. La progressione persistente e lo sblocco dei teatri non devono essere considerati risultati competitivi verificati.
4. **Il retry usa un checkpoint di inizio stage.** `introStage()` memorizza livello, eliminazioni, distanza accumulata, base, bombe, missili, monete e combo; `retryStage()` ripristina quel checkpoint e riavvia lo stage.
5. **Il ciclo di pausa copre anche il cambio scheda.** Quando il documento diventa hidden durante il gioco, il codice richiama `togglePause()`; non è ancora verificato su Safari/iOS o dispositivi reali.

## Copertura E2E aggiunta

Il file `tests/e2e/g0.spec.js` ora contiene un quarto scenario che percorre:
- menu principale → Campaign;
- verifica dei 11 stage e del blocco dello stage 2 per il profilo guest;
- selezione stage 1 → selezione pilota;
- ritorno al menu → Hangar → scheda aereo;
- lancio → pausa con tasto P → ripresa;
- controllo degli errori JavaScript non gestiti.

**Questo scenario è aggiunto al branch ma non è ancora dichiarato superato:** serve una run CI conclusa con successo. La precedente evidenza Playwright resta limitata ai 2 test già eseguiti (renderer default e fallback `?2d=1`). Anche il test touch mobile aggiunto successivamente è ancora in attesa di esecuzione CI.

## Impatto sul gate

- G0 resta **IN CORSO**.
- Ultimo gate superato: nessuno.
- G1 non avviato.
- Nessuna modifica al gameplay, al renderer o ad Aurora Pacifico.
- Restano da verificare: esecuzione CI dei nuovi test, game-over/vittoria e retry reali, copertura di tutte le missioni, flussi account sull'hosting, prestazioni e input su dispositivi fisici, confronto completo delle scene e della modalità 2D senza WebGL.

## Evidenza browser CI — aggiornamento

Le run push #39 e pull request #40 hanno entrambe eseguito 4/4 scenari Playwright con esito positivo. La quarta prova copre Campaign/Hangar/pausa; la terza copre touch e layout mobile simulato. La copertura resta smoke-level: non simula l'intera campagna, i finali missione, la persistenza account o dispositivi fisici. Per i dettagli e gli identificativi degli artefatti vedere `G0-VERIFICA-REMOTA.md`.

## Copertura boss e varietà effettiva della campagna — ricognizione estesa

Il modulo `bosses.js` contiene 11 archetipi implementati: `dread`, `carrier`, `scorpion`, `thunder`, `kraken`, `nightwing`, `serpent`, `hive`, `glacier`, `leviathan`, `reapers`, `citadel` (11 definizioni contando gli archetipi effettivamente dichiarati nel modulo).

La campagna attiva `campaign.js`, però, assegna agli 11 stage soltanto quattro valori `bossType`: `carrier`, `reapers`, `nightwing` e `dread`. I sette archetipi rimanenti sono definiti nel codice ma non risultano assegnati alla progressione standard. Di conseguenza il catalogo tecnico di boss è più ampio della varietà effettivamente incontrata nella campagna.

Questa discrepanza va riportata in G1 Game Design: ogni stage dovrà avere un'identità leggibile e un boss coerente con teatro, periodo, fazione e meccaniche, evitando riuso non motivato e archetipi inutilizzati. Non modificata durante G0.
