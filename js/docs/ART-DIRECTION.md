# Art Direction — Aurora Squadron: Pacific 1942

## Direzione visiva vincolante

- **Genere e periodo:** combattimento aereo arcade-cinematografico nel teatro del Pacifico, Seconda guerra mondiale, 1942.
- **Stile:** Cinematic 2D + Semi-realistic 2D. Il gameplay rimane 2D; la profondità del paesaggio può essere resa con livelli 2D e la scena 3D ausiliaria già presente, senza trasformare il gioco in un simulatore 3D.
- **Obiettivo:** un videogioco di guerra riconoscibile, non una dashboard/app con un canvas sullo sfondo. Le schermate di selezione e briefing devono sembrare ambienti fisici del mondo di gioco.
- **Gerarchia:** aereo del giocatore e minacce hanno contrasto e leggibilità massimi; il paesaggio dà contesto e profondità, senza rubare la scena.

## Palette e contrasto

- Oceano profondo: blu Pacifico #105784 / #183B59.
- Acqua bassa e lagune: turchese #5BC3BE / #367C9B.
- Cielo: azzurro chiaro e luminoso, con foschia atmosferica fredda.
- Giungla: verdi tropicali distinti, dal verde medio al verde scuro.
- Spiagge: sabbia chiara neutra, non arancione/rossa.
- Installazioni: cemento grigio caldo, metallo grigio-blu, tetti verde-grigio, lamiera chiara.
- Fuoco/esplosioni: arancio caldo, unico accento caldo intenso durante il combattimento.

**Regola di contrasto:** vietati fondali e tetti rosso-marroni dominanti che si confondono con livree, fusoliere o esplosioni. Gli edifici devono usare grigi, blu desaturati, verde-grigi e sabbia chiara. Gli aerei devono staccarsi chiaramente da acqua, vegetazione e terreno.

## Linguaggio degli scenari

Ogni teatro deve essere un paesaggio leggibile, con una base visiva semplice ma credibile:
- Oceano aperto con variazioni di blu, riflessi, onde, scie e schiuma.
- Atolli e isole con barriera corallina, acqua bassa turchese, spiagge chiare, palme e vegetazione.
- Giungla della Nuova Guinea e delle Salomone, fiumi, radure, creste montuose.
- Basi aeree, piste, hangar, depositi carburante, postazioni contraeree e villaggi costieri.
- Porti, moli, convogli, portaerei, corazzate, cacciatorpediniere, sommergibili e navi da trasporto.
- Strade e ferrovie dove coerenti con il teatro; carri armati, camion, treni e artiglieria devono avere un piano fisico nel paesaggio e non apparire come icone isolate.

Gli elementi ambientali devono avere silhouette semplici e palette separate dall'aereo. Il dettaglio fine appartiene alle texture e alle superfici; la massa e la forma restano leggibili anche sullo schermo di un telefono.

## Aerei e mezzi

- Aerei con proporzioni, ali, fusoliera, coda, carrello, elica e livree storicamente credibili per il 1942.
- Niente jet futuristici, astronavi, droni sci-fi, armi energetiche o design alieni nella campagna Pacifico 1942.
- Stati visivi: integro, danneggiato, fumante, in fiamme; i danni devono essere leggibili senza coprire il modello.
- Navi, carri armati, camion, treni e contraerea devono avere dimensioni e ombre coerenti con la prospettiva del mondo.

## Presentazione del giocatore

L'aereo deve essere il protagonista delle schermate di hangar e selezione: grande, illuminato, ruotabile/ispezionabile, con livrea, insegne, dettagli e scheda tecnica. Il pilota è presentato accanto al proprio velivolo come parte di una squadriglia, non come una semplice tessera di un'app. Il briefing deve mostrare il teatro, l'obiettivo, la rotta e le forze nemiche.

## Regole di implementazione

1. Mantenere gameplay 2D e compatibilità mobile.
2. Non riscrivere il motore per ottenere un effetto estetico.
3. Il terreno deve essere semplice e leggibile, con parallasse e profondità atmosferica.
4. Ogni scenario deve avere una palette distinta ma appartenere allo stesso teatro storico.
5. Le unità amiche e nemiche devono essere distinguibili immediatamente.
6. Non usare il rosso-marrone come colore dominante di case e sfondo.
7. Ogni aggiunta deve essere visibile nel gioco effettivo: non basta aggiornare documentazione o menu.