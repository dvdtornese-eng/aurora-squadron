# G1 — Specifica architettura grafica 2D nativa
## Aurora Squadron 2D

Versione 1.0 — 14 dicembre 2026  
Destinazione: G2 — Motore grafico.  
Questo documento definisce il contratto architetturale, non implementa il renderer.

## 1. Vincolo inderogabile

Il gioco deve avviarsi e completare una missione con WebGL disabilitato o assente. Il bundle runtime di produzione 2D non deve importare Three.js, creare WebGLRenderer o richiedere canvas WebGL per generare sprite. La pipeline di authoring può usare strumenti esterni, ma il prodotto distribuisce asset 2D finali.

Il parametro attuale ?2d=1 non soddisfa il requisito: seleziona un percorso di gameplay senza scena 3D ma il bootstrap importa ancora moduli Three.js e può usare WebGL per il baking degli sprite.

## 2. Componenti logici

1. Game simulation: stato, input, collisioni, spawn, armi, mission director e progressione. Non dipende dal renderer.
2. Render coordinator: raccoglie snapshot/command list senza mutare lo stato di gioco.
3. Camera 2D: viewport logico, scroll, shake limitato, parallax e culling.
4. Environment renderer: cielo, foschia, fondali, terreno/acqua, strutture, oggetti e foreground.
5. Actor renderer: giocatore, aerei, boss, unità navali/terrestri, danni e animazioni.
6. VFX renderer: proiettili, scie, impatti, esplosioni, fumo, particelle e decal.
7. HUD/UI renderer: indicatori di gioco e overlay, separati dal world transform.
8. Asset manager: caricamento asincrono, cache, atlanti, fallback, rilascio risorse e diagnostica.
9. Quality controller: DPR, densità particelle, risoluzione e dettagli in base a frame time e capacità.

## 3. Canvas e coordinate

- Un Canvas 2D principale per il mondo, con layer logici o offscreen canvas solo quando giustificati da profiling.
- Un layer UI separato o coordinate UI indipendenti dalla camera.
- Coordinate logiche di gameplay preservate durante la prima migrazione; risoluzione fisica adattata al viewport.
- Transform camera applicato solo al world layer, non a HUD e menu.
- DPR clamp dinamico; ridimensionamento non deve ricreare asset o perdere stato.
- Safe area mobile calcolata in CSS/layout e rispettata da HUD e controlli.
- Delta-time limitato e indipendente dal refresh rate; animazioni deterministiche quando possibile.

## 4. Ordine di rendering

1. Cielo/colore atmosferico.
2. Nubi lontane e foschia.
3. Orizzonte, montagne, coste e skyline.
4. Superficie principale con texture/tiling 2D.
5. Strutture e oggetti ambientali.
6. Ombre e indicatori di quota.
7. Unità amiche/nemiche e velivolo giocatore.
8. Proiettili e scie.
9. VFX world-space: impatti, esplosioni, fumo e detriti.
10. Foreground atmosferico a opacità limitata.
11. HUD, boss bar e messaggi.
12. Overlay/menu/debrief.

Il render order deve poter essere configurato per eccezioni locali, non tramite hack globali.

## 5. Asset contract

Ogni sprite definisce:
- ID stabile e versione;
- texture e dimensioni;
- pivot;
- bounding box visiva e collision box separata;
- orientamenti disponibili;
- frame rate e sequenza animazione;
- scala di riferimento;
- palette e famiglia campagna;
- stati (idle, banking, firing, damaged, critical, destroyed);
- provenienza/licenza e hash.

Asset aerei: silhouette e frame direzionali coerenti. Preferire 16–32 direzioni per unità protagoniste quando la qualità lo richiede; unità minori possono usare 8–16 direzioni o rotazione 2D con sprite ad alta risoluzione, da validare con test visivo. Non imporre lo stesso costo a ogni oggetto.

Atlanti con padding anti-bleed, dimensioni compatibili con dispositivi target, mip/scale variants solo se profiling lo giustifica. Nessuna generazione asset via WebGL durante il bootstrap.

## 6. Animazione e danni

Animazione guidata da stato e tempo, non da mutazioni del disegno. Separare frame visuale, hitbox, effetti e logica. Danni devono seguire HP e stati della simulazione. Distruzione: evento una tantum, particelle limitate e cleanup garantito.

## 7. Performance e memoria

- Pool per particelle, proiettili e oggetti temporanei.
- Culling fuori schermo e update rate ridotto per elementi lontani.
- Asset manager con caricamento progressivo e priorità al giocatore/missione corrente.
- Nessun decode di texture o generazione pesante nel frame critico.
- Budget particelle e qualità adattivi.
- Nessun offscreen canvas aggiunto senza misurazione.
- Benchmark per device class; registrare frame-time mediano, p95, 1% low, memoria e startup.

## 8. Accessibilità

Riduzione separata di flash, shake, particelle e foreground; opzione contrasto proiettili; indicatori di pericolo non basati solo sul colore; dimensione HUD scalabile; input touch rimappabile.

## 9. Isolamento e migrazione

- La simulazione attuale resta fonte di verità durante la migrazione.
- Il renderer 2D nuovo si sviluppa dietro un'interfaccia esplicita, senza modificare il gameplay in parallelo.
- Evitare dipendenza da moduli di rendering 3D nel grafo import della build 2D.
- Nessun asset 3D convertito al volo nel prodotto runtime.
- Eventuali tool offline di authoring non entrano nel bundle browser.
- Pacifico 3D e Volo restano intatti.

## 10. Test di accettazione G2

- Build con WebGL disabilitato e test che fallisce se viene creato un contesto webgl/webgl2.
- Analisi bundle/import graph: nessun modulo Three.js nel percorso 2D.
- Tutte le scene base renderizzate con asset 2D finali.
- Test visual regression su menu, gameplay, boss, danni, esplosioni, acqua, terra e foreground.
- Test resize, DPR, safe area e perdita/recupero focus.
- Profiling desktop e mobile reale.
- Nessun errore console o asset mancanti.
- Confronto di leggibilità e qualità con la Art Bible.

## 11. Strategia di migrazione proposta

A. Stabilizzare interfacce renderer e snapshot.  
B. Realizzare asset 2D del giocatore e nemici base.  
C. Portare fondali e terreno su layer 2D.  
D. Portare unità, boss, animazioni e danni.  
E. Portare VFX e UI/HUD.  
F. Attivare il renderer nativo come default solo dopo parity e QA.  
G. Rimuovere dipendenze runtime 3D dal bundle 2D dopo verifica regressioni.

G2 non deve cancellare il percorso attuale prima che la nuova pipeline sia completa e comparabile.
