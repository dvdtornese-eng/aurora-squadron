# Art Direction — Aurora Squadron

## Direzione approvata

- **Stile principale:** Cinematic 2D.
- **Stile secondario:** Semi-realistic 2D.
- **Scenari:** realistici, dettagliati, dipinti digitalmente.
- **Aerei:** semi-realistici, proporzioni e silhouette riconoscibili.
- **Effetti:** cinematografici, stratificati, ma leggibili durante l'azione.

## Regola non negoziabile

Il gioco resta un'esperienza 2D. Non sostituire il gameplay con un simulatore 3D, non cambiare la prospettiva o la fisica per ottenere un effetto estetico. La specifica non autorizza una riscrittura del motore.

## Principi visivi

1. Leggibilità prima dello spettacolo: proiettili, nemici, mirini, pickup e HUD devono restare distinguibili.
2. Gerarchia: il giocatore e la minaccia immediata devono avere il contrasto più alto.
3. Coerenza: stessa illuminazione, grana, palette e livello di dettaglio tra aerei, sfondi, effetti e schermate.
4. Effetti brevi e chiari: non lasciare fumo o particelle persistenti che coprano il bersaglio.
5. Prestazioni: asset riutilizzabili, sprite sheet/atlas, pooling e qualità adattiva.

## Palette di riferimento

- Pacific Blue: `#183B59`
- Ocean: `#367C9B`
- Jungle: `#47734C`
- Sand: `#B6A078`
- Fire: `#D77B35`

Questi colori sono una base, non un vincolo per ogni pixel. Conservare i colori storici delle livree e delle fazioni quando pertinenti.

## Aerei e ambientazioni

- Aerei semi-realistici, riconoscibili per silhouette e ruolo; evitare proporzioni cartoon.
- Texture e dettagli devono rimanere leggibili alla dimensione effettiva dello sprite.
- Fondali con livelli 2D, parallasse e profondità atmosferica.
- Acqua, nuvole, isole e installazioni possono essere animate con tecniche 2D.
- Menu e schermate di briefing devono condividere l'identità grafica militare del gioco.

## Non fare

- Non trasformare tutto in pixel art, anime, flat design o cartoon.
- Non aggiungere bloom/shader costosi ovunque.
- Non aumentare indiscriminatamente il numero di particelle.
- Non usare effetti che nascondono il bersaglio o causano motion sickness.


## Flight Deck redesign — obiettivo prodotto

La schermata iniziale deve funzionare come un vero centro operativo, non come una pagina promozionale lunga. La direzione visiva è una base aerea cinematografica: hangar 3D vivo già presente, pilota e velivolo selezionati in primo piano, gerarchia di missione chiara, pulsanti Sortie / Campaign / Hangar, selezione rapida dell'equipaggio, carriera e account Tornil integrati. Il menu non deve nascondere l'aereo con una colonna di testo. La scelta pilota riusa i modelli 3D e i ritratti esistenti, senza inventare asset o introdurre un secondo motore.
