# Combat VFX System 1.0

## Obiettivo

Realizzare un sistema riutilizzabile di effetti di combattimento 2D per Aurora Squadron. Il sistema deve dare peso agli impatti e rendere immediatamente comprensibili danni e distruzioni, senza bloccare il controllo del giocatore.

Implementazione coerente con l'attuale JavaScript + Canvas 2D. Non usare nodi o classi Godot (es. GPUParticles2D) perché non è il motore di questo progetto. Se si introduce un piccolo shader WebGL/Canvas compositing, deve essere opzionale e avere fallback Canvas 2D.

## A. Hit flash

- Flash bianco del bersaglio per circa 1–2 frame.
- Implementare preferibilmente con sprite bianco pre-generato/atlas o compositing Canvas, evitando di ricreare filtri costosi a ogni frame.
- Durata configurabile in secondi o frame; non dipendere da un refresh rate fisso.
- Ripristino garantito del colore originale.
- Supportare nemici, boss e oggetti distruttibili; evitare il flash continuo su ogni singolo proiettile se genera sfarfallio.

## B. Esplosioni multi-layer

Ogni preset combina livelli indipendenti e sincronizzati:

1. Flash iniziale bianco.
2. Nucleo luminoso bianco/giallo.
3. Palla di fuoco gialla/arancione/rossa.
4. Faville ad alta velocità.
5. Detriti/frammenti con traiettorie e gravità.
6. Fumo che si espande e scurisce.
7. Anello d'onda d'urto.
8. Bagliore residuo breve, se utile.

Ogni layer ha posizione, scala, durata, velocità, alpha e curva di easing proprie. Usare sprite sheet o disegno procedurale Canvas per gli elementi principali; usare particelle leggere per faville e fumo.

Preset minimi:
- impatto proiettile leggero;
- colpo significativo;
- aereo leggero abbattuto;
- bombardiere/elicottero distrutto;
- bomba;
- boss/obiettivo grande;
- nave/convoglio, se presenti nella missione.

## C. Shockwave

- Anello 2D espandibile, con alpha decrescente.
- Per gli impatti grandi, possibile distorsione radiale dello sfondo.
- La distorsione deve essere opzionale, limitata a eventi importanti e avere fallback senza shader.
- Evitare un BackBufferCopy per ogni impatto: questa è una tecnica di altri motori, non un requisito del Canvas 2D corrente.
- La wave non deve coprire HUD o indicatori critici.

## D. Hitstop / freeze-frame

Valori iniziali da provare, non dogmi:
- colpo ordinario: 0 ms;
- impatto significativo: 30 ms;
- aereo abbattuto: 45 ms;
- bomba: 50 ms;
- obiettivo grande/nave: 60 ms.

Requisiti:
- applicare hitstop soltanto a eventi significativi;
- evitare che richieste sovrapposte accumulino pause eccessive;
- congelare solo l'aggiornamento simulazione/azione necessario, non requestAnimationFrame, audio, input di uscita o UI;
- usare un clock reale monotono per la durata del freeze;
- non lasciare mai il gioco congelato in caso di errore, pausa, cambio schermata o perdita di focus;
- verificare che il delta time dopo il freeze non provochi salti simulativi.

## E. Camera shake

Il codice attuale usa già `G.shake` e un offset casuale in `src/draw.js`. Prima di aggiungere un sistema nuovo, centralizzare e sostituire/estendere quello esistente senza doppio shake.

- Preset leggero, medio, forte.
- Impulso iniziale e decadimento progressivo.
- Combinazione controllata di richieste concorrenti.
- Nessun accumulo permanente dell'offset.
- Limiti configurabili per ampiezza e durata.
- Opzione accessibilità per ridurre/disattivare lo shake.
- Lo shake non deve spostare HUD o input touch se non desiderato.

## F. Traccianti, impatti e armi

- Traccianti visibili ma sottili, con coda breve e colori coerenti con il tipo di arma.
- Distinguere proiettili del giocatore e nemici.
- Piccoli flash d'impatto su terreno, aerei e navi.
- Effetti diversi per impatto su acqua, terra, corazza e bersaglio aereo.
- Non aumentare la dimensione apparente dei proiettili al punto da falsare le hitbox.

## G. Danni progressivi

- Stati visivi: integro, danneggiato, gravemente danneggiato, in fiamme, distrutto.
- Fumo e fiamme devono dipendere da HP/stato, non da timer casuali scollegati.
- Il danno visuale non deve cambiare collisioni o bilanciamento.
- Aereo del giocatore: segnali leggibili e non invasivi; non oscurare il campo visivo.

## H. Detriti e acqua

- Detriti con velocità iniziale, gravità, rotazione, fade e lifetime.
- Splash e colonne d'acqua 2D quando proiettili/bombe colpiscono il mare.
- Onde concentriche opzionali.
- Pooling o buffer riutilizzabili per evitare allocazioni eccessive.

## I. Architettura suggerita

Prima verificare i moduli esistenti. Introdurre un modulo dedicato, ad esempio `src/vfx.js`, solo se riduce accoppiamento e duplicazione. API concettuale:
- `emitImpact(type, x, y, options)`
- `emitExplosion(type, x, y, scale, options)`
- `requestHitstop(milliseconds, intensity)`
- `requestShake(intensity, duration)`
- `updateVfx(dt)`
- `drawVfx(ctx)`

Le firme effettive devono seguire lo stile del codice esistente. Un solo manager deve governare lifetime e pooling. Evitare dipendenze circolari.

## J. Audio e feedback

Sincronizzare suoni con flash/impatti, non con ogni particella. Differenziare impatto leggero, esplosione, bomba e distruzione importante. Non tagliare musica o audio di sistema durante hitstop.

## K. Qualità e accessibilità

- Impostazioni: VFX qualità alta/media/bassa; camera shake on/off o ridotto.
- Su dispositivi meno potenti ridurre quantità particelle, blur/distorsione e overdraw.
- Rispettare `prefers-reduced-motion` quando applicabile.
- Non lampeggiare a schermo intero ripetutamente; flash locale e breve.
- Mantenere contrasto e leggibilità.

## Criteri di accettazione

1. Ogni preset si distingue visivamente.
2. Un aereo abbattuto produce flash, fireball, sparks/debris, shockwave e fumo con timing coerente.
3. Hitstop 30–60 ms si percepisce ma non rende il controllo frustrante.
4. Shake decade e non lascia offset residui.
5. Nessun errore quando più esplosioni avvengono insieme.
6. Nessun peggioramento evidente di frame pacing sui dispositivi di riferimento.
7. Le hitbox, il punteggio e la fisica restano invariati.
8. Tutti gli effetti hanno fallback leggero.
