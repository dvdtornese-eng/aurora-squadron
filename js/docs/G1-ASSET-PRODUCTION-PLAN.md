# G1 — Piano di produzione e matrice asset
## Aurora Squadron 2D

Versione 1.0 — 14 dicembre 2026  
Destinazione: G3 — Asset e ambientazioni.

## 1. Regole di produzione

- Prima si definisce il set di asset minimo giocabile, poi si espande la varietà.
- Ogni campagna ha un kit ambientale, un kit unità, una palette, un set audio e un'identità di briefing.
- Gli asset protagonisti ricevono più frame/direzioni e dettaglio degli oggetti di sfondo.
- Gli asset storici richiedono reference e verifica delle varianti; nessuna insegna, livrea o armamento inventato senza nota fiction.
- Le immagini AI possono essere reference/concept, non asset finali automatici: devono superare revisione anatomia, marcature, silhouette, prospettiva e coerenza.
- Sorgenti editabili, export, licenza, hash e versione sono obbligatori.
- Nessuna modifica ad Aurora Pacifico 3D.

## 2. Matrice asset

| Priorità | Famiglia | Asset minimi | Stati/animazioni | Criterio |
|---|---|---|---|---|
| P0 | Player aircraft | 1 velivolo rappresentativo per campagna e roster di lancio | direzioni, banking, firing, damaged, critical, destroyed | silhouette perfetta e leggibilità mobile |
| P0 | Nemici aerei | caccia, bombardiere, ricognitore per campagna | fly, attack, hit, smoke, destroy | riconoscibili in scala |
| P0 | Ambiente | cielo, fondale, superficie, nuvole, costa/terreno | loop e parallasse | profondità senza rumore |
| P0 | Proiettili/VFX | colpi player/enemy, impatto, esplosione, fumo | timing e cleanup | traiettoria e danno leggibili |
| P0 | HUD/UI | menu, briefing, HUD, pause, debrief | stati e feedback | leggibilità, safe area |
| P1 | Unità navali/terra | navi, convogli, artiglieria, veicoli, strutture | idle, firing, damaged, destroyed | scala e piano coerenti |
| P1 | Boss | almeno un boss identitario per arco/missione climax | fasi, telegraph, vulnerabilità, distruzione | silhouette memorabile |
| P1 | Piloti/Hangar | ritratti, schede, aerei in esposizione | idle, inspection, selection | identità e qualità premium |
| P1 | Meteo | pioggia, nebbia, tempesta, neve, vento | loop modulare | mai coprire gameplay |
| P2 | Varianti | livree, decorazioni, strutture secondarie | stati statici/ambientali | varietà senza duplicazione |
| P2 | Frontier | kit originali di mondo, unità e architetture | per lore dedicata | separazione netta dalla storia |

## 3. Campagna e kit ambientali

### Pacifico 1942
Oceano aperto, atolli, barriera corallina, lagune, spiagge, giungla, fiumi, creste, aeroporti insulari, hangar, depositi carburante, porti, moli, convogli e navi. La palette blu/turchese/verde/sabbia è già documentata.

### European Front
Coste, canali, campagne, città, montagne, aeroporti, ponti, ferrovie, porti e infrastrutture. Palette fredda/desaturata; architetture e camouflage devono essere storicamente verificati.

### Mediterranean / North Africa
Deserto, coste rocciose, isole, porti, convogli, basi, piste e città in pietra. Palette sabbia/avorio/ocra controllata, mare blu e ombre fredde.

### Frontier Operations
Universo fiction autonomo: biomi, architetture, velivoli e tecnologie originali con una lore coerente. Non usare il catalogo tecnico di terrain come prova di contenuti finiti.

## 4. Riuso e rifacimento

- Riutilizzare codice di simulazione, spawn, collisioni e logica se supera test.
- Riusare gli attuali disegni 2D solo se raggiungono lo standard Art Bible; le sagome di fallback non sono asset finali.
- I modelli procedurali 3D possono servire come reference offline, non come dipendenza runtime del gioco 2D.
- Gli effetti già presenti sono una base funzionale; vanno ridisegnati e profilati nella pipeline 2D.
- Non importare asset o codice da Pacifico 3D automaticamente.

## 5. Pacchetto di consegna asset

Per ogni unità/asset:
- source editabile;
- export runtime;
- scheda ID, dimensioni, pivot, collision box, orientamenti e frame;
- palette/materiali e stati;
- reference e verifica storica quando applicabile;
- licenza/provenienza;
- hash e versione;
- screenshot in scala gameplay;
- test su fondale chiaro/scuro e su viewport mobile.

## 6. Sequenza G3

1. Asset benchmark del velivolo giocatore.
2. Kit nemici aerei e proiettili.
3. Kit ambiente Pacifico rappresentativo.
4. Kit unità navali/terrestri e strutture.
5. Boss benchmark.
6. Espansione ambientazioni e campagne.
7. Hangar e ritratti.
8. Kit Frontier solo dopo la definizione narrativa del pacchetto.

Il gate G3 non si chiude con un archivio di immagini: ogni famiglia deve essere integrata in una scena di gioco e verificata.
