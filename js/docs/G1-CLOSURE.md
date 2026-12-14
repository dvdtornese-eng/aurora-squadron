# G1 — Chiusura Game Design e Art Bible
## Aurora Squadron 2D

**Data:** 14 dicembre 2026  
**Versione:** 1.0  
**Esito:** SUPERATO — baseline di prodotto e standard artistico fissati.  
**Gate successivo:** G2 — Motore grafico.

## 1. Deliverable completati

- G1-GAME-DESIGN.md — visione, pilastri, campagne, core loop, modalità, mission design, volo, combattimento, progressione, UI, audio, requisiti non funzionali e criteri di accettazione.
- G1-ART-BIBLE.md — direzione cinematografica semi-realistica 2D, prospettiva, piani, silhouette, scale, palette, materiali, luce, animazione, VFX, UI/HUD, anti-pattern e quality gate asset.
- G1-RENDERING-ARCHITECTURE.md — contratto del renderer Canvas 2D nativo, componenti, ordine di disegno, asset contract, memoria, performance, accessibilità, migrazione e test G2.
- G1-ASSET-PRODUCTION-PLAN.md — matrice P0/P1/P2, kit per campagna, regole di riuso, pacchetto di consegna e sequenza G3.
- G1-DECISION-LOG.md — decisioni fisse, baseline di produzione e questioni trasferite.

## 2. Decisioni di prodotto fissate

1. Aurora Squadron 2D resta un gioco autonomo e distinto da Aurora Pacifico 3D.
2. Il prodotto finale è un arcade aereo 2D nativo; Three.js/WebGL non sono dipendenze runtime ammesse.
3. Il gioco è multi-campagna e multi-scenario. Pacifico 1942 resta una campagna, non l'intero prodotto.
4. Le campagne storiche e l'universo Frontier fiction sono separati. La vecchia campagna fantasy/sci-fi non viene ripristinata in blocco.
5. Il linguaggio artistico è Cinematic Semi-Realistic 2D, con silhouette forti, materiali credibili, palette controllate e nessun look AI generico.
6. La simulazione, il combattimento, gli spawn, il sistema audio e i VFX esistenti sono valutati per riuso; niente riscrittura indiscriminata.
7. Il Training guidato è la prima esperienza consigliata; Campaign, Scramble, Challenge e Hangar sono modalità distinte.
8. Hangar è progettato come ambiente autonomo di presentazione e gestione, non alias della selezione pilota.
9. Input touch, tastiera e controller sono parte del prodotto.
10. Account Tornil integrato, niente credenziali locali duplicate; progressione competitiva verificata server-side.
11. Nessun pay-to-win; cosmetici e progressione non alterano l'equità competitiva.
12. Accessibilità per flash, shake, particelle, contrasto, testo e rimappatura è requisito di prodotto.

## 3. Criteri di uscita

| Criterio | Esito |
|---|---|
| Visione, posizionamento e pilastri | COMPLETATO |
| Identità multi-campagna e separazione storico/fiction | COMPLETATO |
| Core loop e modalità | COMPLETATO |
| Mission design e tipologie obiettivo | COMPLETATO |
| Volo, armi, danni e difficoltà | COMPLETATO |
| Piloti, velivoli e progressione | COMPLETATO |
| UI, Hangar, HUD e debrief | COMPLETATO |
| Cinematografia e audio | COMPLETATO |
| Art direction, palette, silhouette, materiali e luce | COMPLETATO |
| Animazione 2D e VFX | COMPLETATO |
| Architettura 2D nativa e contratto asset | COMPLETATO |
| Piano di produzione e quality gate asset | COMPLETATO |
| Confini tra G1 e gate implementativi | COMPLETATO |

## 4. Questioni correttamente trasferite

Non bloccano la chiusura progettuale G1, ma diventano criteri obbligatori dei gate di produzione:
- G2: scelta tecnica definitiva di atlas, numero di direzioni/frame, budget memoria e target prestazioni; test senza WebGL.
- G3: verifica storica delle varianti, livree, armamenti, date, unità e licenze; produzione dei kit asset.
- G5: bilanciamento reale, tutorial, input, missioni e Hangar autonomo.
- G7: registrazioni/audio finali, intro e mix dinamico.
- G8: integrazione sessione Tornil e progressione sicura.
- G9: benchmark fisici, ottimizzazione bundle e risoluzione delle vulnerabilità dependency.
- G10: QA su hardware, account reali, visual regression e release.

## 5. Vincoli per G2

G2 può iniziare la progettazione e l'implementazione del renderer nativo, ma:
- non può cambiare identità, campagne o stile senza riaprire G1;
- non può usare sprite derivati da WebGL come asset runtime finale;
- non può eliminare il renderer attuale prima che la nuova pipeline sia completa e comparabile;
- non può toccare Aurora Pacifico 3D o Volo;
- deve preservare il loop di simulazione salvo difetti dimostrati;
- deve produrre test che falliscono se il percorso 2D crea o richiede un contesto WebGL.

## 6. Stato gate

**G1 — GAME DESIGN E ART BIBLE: SUPERATO.**  
**G0 — AUDIT E RICOGNIZIONE: SUPERATO.**  
**G2 — MOTORE GRAFICO: AUTORIZZATO E PROSSIMO.**

Questo esito certifica la completezza della baseline progettuale, non la realizzazione del gioco o la qualità degli asset finali. Le verifiche implementative e di hardware restano nei gate dedicati.
