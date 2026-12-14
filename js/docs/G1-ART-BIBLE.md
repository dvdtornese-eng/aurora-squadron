# G1 — Art Bible
## Aurora Squadron 2D · Cinematic Semi-Realistic 2D

Versione 1.0 — 14 dicembre 2026  
Standard artistico per la produzione successiva.

## 1. Direzione

Un mondo aereo illustrato con credibilità materiale e regia cinematografica. Non fumetto piatto, pixel art, low-poly 3D convertito in sprite o illustrazione AI generica. Il risultato deve sembrare un videogioco premium con un linguaggio visivo progettato, non una raccolta di immagini scollegate.

Principi:
1. Silhouette prima del dettaglio.
2. Materiali credibili: metallo verniciato, tela, vetro, acqua, sabbia, roccia, vegetazione, cemento e fumo.
3. Dettaglio concentrato su velivoli, unità e punti d'interesse; fondali più semplici.
4. Luce coerente per teatro e ora del giorno.
5. Palette controllata e contrasto per schermi piccoli.
6. Animazione con peso e inerzia, niente oscillazioni casuali.
7. Effetti spettacolari ma brevi e leggibili.
8. Ogni campagna ha vocabolario visivo proprio ma condivide proporzioni, shading e composizione.

## 2. Vista e composizione

Vista top-down obliqua leggera: direzione e fronte dei velivoli leggibili. Coordinate logiche indipendenti dalla risoluzione fisica. Scorrimento continuo e camera che mantiene il giocatore in zona leggibile.

Profondità tramite piani 2D:
1. Cielo e gradiente atmosferico.
2. Nubi lontane e foschia.
3. Orizzonte, rilievi e skyline.
4. Superficie principale: mare, terreno, deserto, città o ghiaccio.
5. Strutture e oggetti ambientali.
6. Unità amiche/nemiche e giocatore.
7. Proiettili, indicatori, particelle e VFX.
8. Foreground atmosferico limitato.
9. HUD e overlay.

Parallasse differenziata ma non aggressiva. Il giocatore non deve sparire dietro nubi, pioggia o esplosioni. Gli effetti foreground non coprono indicatori di pericolo.

## 3. Silhouette e scala

- Ogni velivolo riconoscibile in silhouette a dimensione gameplay.
- Fusoliera con asse e proporzioni stabili; ali, coda, elica, motori, cockpit e armamento coerenti.
- Nemici distinguibili da alleati per silhouette, schema colore e marcature.
- Boss 2–3 volte la massa visiva di un nemico standard senza oscurare HUD.
- Mezzi terrestri/navali con scala relativa coerente.
- Rotazione con set di direzioni/sprite o rotazione 2D progettata; evitare blur da rotazioni ripetute.
- Collisioni definite da bounding box e punti logici, non margini trasparenti.

## 4. Palette per campagna

### Pacifico 1942
Oceano profondo blu Pacifico #105784 e #183B59; acqua bassa turchese #5BC3BE e #367C9B; cielo azzurro freddo; giungla verde medio/scuro; spiagge sabbia chiara; installazioni cemento grigio caldo, metallo grigio-blu e tetti verde-grigio; fuoco arancio caldo come accento temporaneo. Evitare fondali rosso-marroni dominanti.

### Fronte europeo storico
Cielo freddo e foschia; campi verdi/ocra controllati; coste grigio-blu; città in pietra e mattoni desaturati; neve e ghiaccio freddi ma non sovraesposti. Camouflage e insegne documentati.

### Mediterraneo / Nord Africa
Sabbia avorio e ocra chiara, roccia beige/grigia, mare blu profondo, vegetazione rada e città costiere in pietra. Evitare arancione saturo uniforme; luce calda bilanciata da ombre fredde.

### Frontier Operations — fiction
Palette originale per mondo, massimo due colori d'accento per ambiente. Tecnologia e architetture definite da lore coerente, non cliché cyberpunk. Fantascienza separata dalle campagne storiche; neon usato come segnale, non illuminazione globale.

## 5. Materiali

Ogni asset deve avere colore base, ombra coerente, luce principale, dettaglio materiale, trattamento bordi e versione danneggiata se distruttibile.

- Metallo verniciato: riflessi ampi, pannelli, usura localizzata, rivetti minuti.
- Vetro/cockpit: riflessi e trasparenza controllati, mai specchio opaco.
- Acqua: gradienti, riflessi, onde, schiuma e scie direzionali.
- Vegetazione: masse leggibili, variazione tonale e vento, non rumore puntinato.
- Roccia/terreno: forme grandi prima delle texture fini.
- Edifici: volumi credibili, finestre, tetti, ombre e segni d'uso.

## 6. Luce e ombre

Una luce principale coerente con sole/ora e un fill ambientale. Ombre leggere e direzionali. Ombre degli aerei separate dal fondale e coerenti con quota apparente. Rim light solo per separazione, non neon permanente. Esplosioni e fuoco sono fonti calde dominanti durante l'azione. Nebbia e foschia riducono contrasto con la distanza. Niente bloom generalizzato.

## 7. Animazione 2D

Aerei: elica con rotazione/blur dedicato; banking e roll contenuti; motore con vibrazione/scia; fumo influenzato dalla velocità; breakup leggibile in pochi frame con detriti dotati di massa.

Ambiente: nuvole con drift e parallasse; acqua con onde/schiuma e scie navali; vegetazione con sway limitato; pioggia/neve coerente con vento; fuoco con flicker controllato.

Tecnica: delta-time, frame rate controllato, atlas/spritesheet con padding anti-bleed, pivot documentati, animazioni separate dalla logica. Niente GIF come asset runtime principale.

## 8. VFX

- Proiettili: contrasto alto, traiettoria chiara e scia breve.
- Impatto: flash corto, scintille, schegge e ring leggibile.
- Esplosione: flash → nucleo → schegge → fumo → onda d'urto → residuo.
- Danni proporzionali agli HP.
- Boss: telegraph dei pattern e finestre vulnerabili.
- Acqua: splash, spray, cerchi e scie; niente crateri.
- Terra: detriti, polvere e crateri coerenti.
- Effetti full-screen rari, brevi e mai necessari per capire la missione.
- Riduzione flash, shake e particelle nelle opzioni accessibilità.

## 9. UI e HUD

Interfaccia da plancia di volo/briefing, sobria e funzionale. Gerarchia chiara, pochi elementi, testi grandi. Pannelli scuri traslucidi solo per leggibilità. Linee tecniche e tacche hanno funzione, non decorazione. Colori stato coerenti: amico, nemico, obiettivo, pericolo, conferma. No rosa/fucsia dominante, neon eccessivo, gradienti casuali o card tutte uguali.

HUD: integrità/vite e risorse visibili; obiettivo breve e prioritario; boss bar solo quando attivo; messaggi in area non coperta dal giocatore; safe area per notch e home indicator.

## 10. Audio e feedback

Motori differenziati per classe/epoca; armi con attacco e coda distinti; esplosioni stratificate low/mid/high; impatti con micro-feedback; musica dinamica che cresce con la tensione e si riduce nel debrief. Volumi separati per musica, effetti, ambiente e UI. Caption per segnali essenziali dove utile.

## 11. Pipeline asset e naming

Cartelle logiche previste per G3:
- assets/aircraft/<faction>/<aircraft-id>/
- assets/units/<domain>/<unit-id>/
- assets/environments/<campaign>/<theatre-id>/
- assets/vfx/<effect-id>/
- assets/ui/<screen-or-component>/
- assets/audio/<campaign-or-category>/

Ogni asset include sorgente editabile ove possibile, export PNG/WebP alpha, dimensioni/pivot, orientamenti/frame, palette/materiale, licenza/provenienza, hash/versione e stato (concept, blockout, production, approved, deprecated).

Nessun asset entra in produzione senza revisione silhouette, anatomia/proporzioni, marcature, prospettiva e leggibilità in scala.

## 12. Anti-pattern

Vietati: sprite AI generici con dettagli casuali; aerei deformati; nemici indistinguibili dagli alleati; modelli low-poly 3D convertiti in PNG e dichiarati 2D nativi; prospettive incompatibili; fondali rumorosi; glow/neon costante; palette marrone/rossa dominante; UI rosa; effetti che nascondono giocatore o proiettili; font piccoli; asset senza provenienza/licenza.

## 13. Quality gate asset

Concept/reference verificabili → silhouette/proporzioni → palette/materiali → test in scala gameplay → animazione/stati → integrazione su fondali chiari/scuri → performance/memoria → approvazione visiva e versione. Un asset non è finito solo perché il file esiste o è stato generato: deve superare la revisione in gioco.

## 14. Accettazione Art Bible

Identità 2D nativa e prospettiva coerente; palette per campagna; regole di silhouette, scala, materiali, luce e animazione; VFX leggibili/accessibili; UI/HUD gerarchica e sicura; pipeline, naming, licenze e review; anti-pattern espliciti.
