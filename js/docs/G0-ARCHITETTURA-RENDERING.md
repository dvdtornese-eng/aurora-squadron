# G0 — Architettura di rendering e vincolo 2D nativo

**Aggiornamento:** 14 dicembre 2026  
**Ambito:** Aurora Squadron principale. Ricognizione statica di `main.js`, `draw.js`, `models.js`, `tre.js`, `render3d.js`, `sprites2d.js`, `actors2d.js` e `renderers.js`.

## Architettura osservata

L'applicazione usa un loop di gioco JavaScript con coordinate logiche 360×640 e un canvas 2D principale. La pipeline grafica però non è nativamente 2D:

1. `main.js` importa `models.js` e chiama `initSprites()` all'avvio.
2. `models.js` importa `THREE`, `rendererClassico` e `luce` da `tre.js`.
3. `tre.js` importa Three.js e crea un `THREE.WebGLRenderer`.
4. `models.js` verifica il supporto WebGL e, se presente, usa Three.js per generare modelli e cuocerli in sprite Canvas 2D (`SPR`).
5. `draw.js` prova ad avviare la scena 3D con `attivo3D() || (SPR && avvia3D())`; se la scena è attiva, terreno e modelli sono renderizzati nel canvas Three.js, mentre il canvas 2D sovrapposto gestisce elementi di gameplay, proiettili, effetti e HUD.
6. Il parametro `?2d=1` impedisce l'avvio della scena 3D in `render3d.js`, ma non impedisce l'importazione di Three.js né la generazione WebGL degli sprite in `models.js`.

## Conseguenza per il requisito di prodotto

La modalità `?2d=1` è un fallback di presentazione senza scena 3D, non un renderer 2D autonomo. Quando WebGL non è disponibile, `initSprites()` non produce gli sprite dettagliati e il gioco usa disegni di riserva più semplici. La prova browser attuale conferma che il fallback si avvia e mostra pixel, non che mantenga la stessa qualità visiva o che funzioni senza WebGL.

**Per soddisfare il requisito di Aurora Squadron 2D nativo**, G1/G2 dovranno progettare e verificare:
- eliminazione della dipendenza runtime da Three.js/WebGL nel percorso 2D;
- sprite 2D originali e dettagliati per tutti gli aerei, nemici, boss, veicoli, oggetti e ambienti;
- pipeline di animazione 2D, orientamenti/rotazioni, danni e stati;
- renderer Canvas 2D unico e coerente per fondali, profondità a livelli, parallasse, particellari, illuminazione simulata e UI;
- caricamento asincrono, atlanti/spritesheet, gestione memoria e fallback per dispositivi meno potenti;
- test automatici che falliscano se il percorso nativo 2D importa o inizializza Three.js/WebGL.

Non basta aggiungere un parametro URL, nascondere il canvas 3D o riutilizzare sprite derivati da modelli 3D: questo non rispetterebbe il requisito.

## Implicazioni prestazionali da misurare

La pipeline attuale può inizializzare sia il renderer 3D sia il baking WebGL degli sprite. I preset del renderer indicano profili con DPR, risoluzione terreno, ombre e bloom differenti, ma la presenza dei preset non è una misura FPS/frame-time. Mancano ancora prove su dispositivi fisici, memoria GPU, tempi di avvio, perdita del contesto WebGL e comportamento a bassa memoria.

## Stato G0

- Accertato staticamente il percorso ibrido 3D + Canvas 2D.
- Accertato staticamente il limite del parametro `?2d=1`.
- Verificato con CI che entrambi i percorsi attuali si avviano nel browser Chromium.
- Non è stato modificato il renderer durante G0.
- G0 resta IN CORSO; G1/G2 non sono avviati. La progettazione di una pipeline 2D nativa deve essere affrontata nei gate successivi, dopo la review G0.
