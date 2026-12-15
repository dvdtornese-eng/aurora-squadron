# G3 — Avvio produzione asset e ambientazioni

Versione 1.0 — 15 dicembre 2026
Stato: **IN PROGRESS**.

## Obiettivo
Sostituire progressivamente le sagome e gli ambienti provvisori con un sistema di asset 2D originale, coerente, storicamente credibile e leggibile alle dimensioni reali di gioco. Il primo vertical slice resta Pacific 1942, senza trasformare questa campagna nell'unico contenuto futuro del gioco.

## Regole non negoziabili
- Non modificare Aurora Pacifico 3D o Volo.
- Non introdurre Three.js/WebGL nel runtime nativo.
- Non sostituire la simulazione testata per ottenere un risultato visivo.
- Nessun asset AI o stock entra automaticamente in produzione: reference, anatomia, prospettiva, marcature, silhouette, licenza e pulizia manuale vanno revisionate.
- Ogni asset ha ID stabile, sorgente, export, dimensioni, pivot, collision box, frame, palette, provenienza/licenza, hash e versione.
- Testare gli asset nella scala reale del canvas 360×640 e su fondali chiari/scuri.
- I protagonisti devono restare riconoscibili in movimento e su schermi mobili.

## Vertical slice artistico P0
1. Velivolo giocatore Pacifico: F4F Wildcat come primo benchmark. Silhouette storicamente corretta, vista top-down, ali, fusoliera, coda, cockpit, elica, insegne documentate, ombra, banking, fuoco, danno, fumo e distruzione.
2. Nemici aerei: un caccia e un bombardiere con silhouette nettamente distinguibili; stati volo, attacco, hit, fumo e distruzione.
3. Kit ambiente Coral Sea: oceano con profondità e variazione, laguna, barriera corallina, coste, spiagge, isole e giungla; parallasse e transizioni senza pattern ripetitivo evidente.
4. Proiettili e VFX: colpi alleati/nemici distinguibili, flash d'impatto, esplosione, fumo, detriti e shock ring; gerarchia leggibile senza coprire il player.
5. UI e Hangar: scheda velivolo e pilota coerente con la stessa direzione artistica; sostituire i placeholder vettoriali quando il nuovo asset è verificato.

## Pipeline tecnica
- Definire un manifest JSON versionato per ID, path, frame, dimensioni, pivot, hitbox, palette e provenienza.
- Mantenere separati sorgenti editabili ed export runtime.
- Usare sprite sheet o singoli asset con naming deterministico; nessuna dipendenza runtime da tool di authoring.
- Caricare e riutilizzare texture/sprite tramite asset manager; evitare creazione ripetuta di canvas durante il gameplay.
- Aggiungere controlli automatici per asset mancanti, dimensioni invalide, frame fuori sheet e licenza/provenienza non documentata.
- Inserire ogni asset nel renderer Canvas 2D attraverso adapter piccoli, senza alterare la logica di simulazione.

## Sequenza di lavoro
- G3.1 benchmark F4F Wildcat e manifest.
- G3.2 nemici e proiettili.
- G3.3 ambiente Coral Sea e parallasse.
- G3.4 VFX e stati di danno.
- G3.5 Hangar e schede pilota.
- G3.6 verifica visiva desktop/mobile e consolidamento.

## Criteri di uscita
Il gate non si chiude con una cartella di immagini. Il F4F, almeno due nemici, il kit Coral Sea e i relativi effetti devono essere integrati nel runtime nativo, leggibili alla scala effettiva, privi di errori e verificati con screenshot e test browser. Nessun placeholder P0 può essere spacciato per asset finale.

## Primo blocco da realizzare
Un F4F Wildcat top-down premium, leggibile a 48–72 px, con silhouette storicamente plausibile e set di stati essenziali. È il benchmark che determina scala, dettaglio, outline, ombra e pipeline per tutto il resto.
## Avanzamento G3 — primo benchmark e controllo provenienza
Run CI sul commit 6b64ddfbe3f20faa61f19556fbac47cf66789fcf: build principale, build nativa e suite Playwright completate con SUCCESS; screenshot browser acquisiti nell'artefatto 16862211096.
- Il fallback player nativo è stato ridisegnato come prototipo F4F-inspired top-down: piano alare, superfici mobili, pannellature, canopy, roundel, dettagli motore, luci e ombra. È un primo benchmark vettoriale originale, non un asset storico finale né un modello validato da reference archivistiche.
- Creato assets/manifest.json con ID stabili e stato esplicito per F4F, A6M, D3A, ambiente Coral Sea, VFX e Hangar.
- Creato scripts/validate-asset-manifest.mjs e aggiunto il controllo al workflow CI: ID duplicati, stati ammessi, dimensioni, provenienza/licenza e requisiti per gli asset dichiarati ready.
- Il manifest registra zero asset production-ready: nessun placeholder viene promosso implicitamente a contenuto definitivo.

Prossima priorità: sostituire il prototipo vettoriale con sprite editabili a frame multipli e reference storiche controllate; poi differenziare davvero le silhouette dei nemici e realizzare il kit ambientale Coral Sea.