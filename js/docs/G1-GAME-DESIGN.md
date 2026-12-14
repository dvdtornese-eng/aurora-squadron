# G1 — Game Design Document
## Aurora Squadron 2D

Versione 1.0 — 14 dicembre 2026  
Gate: G1 — Game Design e Art Bible  
Stato: specifica progettuale completata; review finale prima di G2.  
Perimetro: esclusivamente Aurora Squadron 2D. Aurora Pacifico 3D è un prodotto separato.

## 1. Visione

Aurora Squadron 2D è un arcade aereo cinematografico premium, costruito attorno a sortite intense, squadroni riconoscibili, scenari diversi e campagne con identità propria. Il giocatore deve percepire di pilotare un velivolo dentro un mondo vivo, non di comandare un cursore su una dashboard.

Il prodotto deve essere:
- 2D nativo: avvio e gameplay senza Three.js, WebGL o renderer 3D obbligatorio.
- Multi-campagna e multi-scenario: Pacifico 1942 è una campagna, non l'intero universo.
- Arcade con credibilità visiva: controlli immediati, aerei e ambientazioni riconoscibili, regia spettacolare ma leggibile.
- Cinematografico: briefing, ingressi in scena, boss, impatti, distruzioni e debrief con ritmo e identità.
- Modulare: campagne, teatri, fazioni, roster, missioni, boss e pacchetti artistici aggiungibili senza duplicare il motore.
- Mobile-first nella leggibilità e completo nei controlli desktop/controller.

## 2. Pilastri

1. Il volo è protagonista: posizione, direzione, minacce, proiettili, obiettivi e vie di fuga devono essere leggibili immediatamente.
2. Ogni campagna è un mondo: periodo, fazioni, velivoli, palette, architetture, nemici, obiettivi, audio e boss dedicati.
3. Combattimento soddisfacente: ogni colpo comunica traiettoria, impatto e conseguenza; danni progressivi, hit-stop breve, camera feedback controllato, particelle stratificate e audio sincronizzato.
4. Produzione 2D coerente: prospettiva, scala, illuminazione simulata, ombre, shading, densità di dettaglio e animazione condivisi.
5. Progressione significativa: piloti, velivoli, campagne, medaglie e risultati premiano il gioco senza grind forzato o pay-to-win.

## 3. Identità e struttura contenuti

Aurora Squadron 2D non è Aurora Pacifico 3D: roadmap, build e gate separati. Non si trasferiscono asset o codice dal progetto Pacifico senza decisione esplicita.

La campagna Pacifico 1942 esistente viene conservata come contenuto e riferimento storico, ma la sua attuale esclusività è superata. Il vecchio ramo fantasy/sci-fi è un riferimento per varietà di biomi, non contenuto da ripristinare in blocco.

### Architettura campagne

Ogni campagna autonoma prevede:
- prologo/cinematic intro;
- briefing e selezione sortita;
- obiettivo primario e obiettivi secondari;
- 6–10 missioni principali come target di produzione, non contenuto già esistente;
- missioni speciali opzionali o challenge;
- debrief, risultati e ricompense;
- epilogo e sblocco successivo, se previsto.

### Catalogo campagne approvato come baseline di prodotto

| Campagna | Identità | Vocabolario ambientale |
|---|---|---|
| Pacific 1942 | Campagna storica già presente, da rifinire e ampliare | Portaerei, atolli, giungla, convogli, battaglie navali e basi insulari |
| European Front | Campagna storica da progettare | Canali, coste, città, campagne, montagne, aeroporti e formazioni europee |
| Mediterranean / North Africa | Campagna storica da progettare | Deserto, coste, porti, isole, convogli, basi e rilievi rocciosi |
| Frontier Operations | Universo immaginario separato e dichiaratamente fiction | Mondi estremi, architetture e fazioni originali, tecnologia coerente con la lore |

Questa è la struttura editoriale fissata per la produzione. Date, velivoli, fazioni, teatri ed eventi storici devono essere verificati in G3 prima di produrre asset e testi. Frontier non deve contaminare le campagne storiche con tecnologia anacronistica. L'ordine di rilascio e il numero di missioni di ogni pacchetto sono dimensionati in G3/G5.

## 4. Core loop

1. Preparazione: campagna, missione disponibile, pilota e velivolo.
2. Briefing: obiettivo primario, secondari, teatro, condizioni meteo e minacce.
3. Sortita: volo, schivata, attacco e protezione/distruzione obiettivi.
4. Escalation: nuove ondate, supporto, eventi ambientali e minacce speciali.
5. Climax: boss o obiettivo di missione con fase leggibile e riconoscibile.
6. Esito: vittoria, sconfitta o ritirata; motivazione chiara.
7. Debrief: score, precisione, danni, obiettivi, combo e ricompense.
8. Progressione: missioni, piloti, livree cosmetiche, dossier e sfide.

## 5. Modalità

- Campaign: progressione narrativa per campagne e teatri.
- Scramble: sortita arcade rapida con difficoltà progressiva.
- Challenge: obiettivi speciali a tempo, sopravvivenza, precisione, scorta o attacco.
- Hangar: sezione autonoma per piloti e velivoli, con ispezione, scheda tecnica, livrea, storia e confronto.
- Training: prima missione guidata, giocabile, che insegna movimento, fuoco, schivata, bombe/missili, obiettivi e boss.

## 6. Mission design

Ogni missione deve avere obiettivo primario esplicito, 1–3 secondari facoltativi, successo misurabile, fallimento chiaro, almeno un evento distintivo, minacce coerenti con il teatro, checkpoint/retry e debrief che spieghi risultato e ricompense.

Tipi di missione:
1. Intercettazione.
2. Scorta.
3. Attacco al suolo.
4. Attacco navale.
5. Difesa di base.
6. Ricognizione.
7. Ricerca e soccorso.
8. Sopravvivenza.
9. Boss encounter a fasi.
10. Operazione combinata.

Non tutte le missioni devono avere un boss. Il boss è un evento di campagna, non un requisito ripetuto meccanicamente.

## 7. Volo e combattimento

### Controllo
- Movimento fluido a 8 direzioni con accelerazione e inerzia controllate.
- Touch: trascinamento/joystick virtuale e pulsanti azione configurabili.
- Tastiera: WASD/frecce, fuoco continuo e azioni dedicate.
- Controller: stick sinistro, trigger fuoco, pulsanti bombe/missili/abilità.
- Dead zone, sensibilità, inversione opzionale e rimappatura.
- Input sempre responsivo; le animazioni non bloccano il controllo.

### Armi e risorse
- Cannoni/mitragliatrici come arma primaria leggibile.
- Bombe, razzi, siluri o missili solo se coerenti con velivolo e campagna.
- Scudi/abilità arcade possono esistere nelle modalità arcade e Frontier, non come tecnologia storica anacronistica.
- Munizioni, cooldown e ricariche leggibili.
- Ogni arma ha telegraph, traiettoria, impatto e feedback coerenti.

### Danni e difficoltà
Stati visivi minimi: integro, danneggiato, fumante, critico/in fiamme, distrutto. I danni non coprono la sagoma. Difficoltà calibrata su densità, velocità, precisione, pattern e risorse, non solo sul numero di proiettili. Preset iniziali: Pilot, Ace, Squadron Leader; assistenze e accessibilità separate dal punteggio competitivo.

## 8. Piloti, velivoli e progressione

Ogni velivolo ha modello/variante, ruolo, velocità, maneggevolezza, potenza, resistenza, carico, punti di forza/debolezza, armamento compatibile, stati di danno e livree. I piloti hanno identità e biografie coerenti con la campagna; nazionalità e ruoli devono essere ricercati e rappresentati con accuratezza, evitando stereotipi e anacronismi.

Ricompense: missioni/campagne, medaglie verificate, livree, insegne, patch e dossier. Nessun pay-to-win. Account Tornil integrato senza credenziali locali duplicate. Il client non è fonte autorevole per punteggi e progressione competitiva: validazione server-side richiesta.

## 9. UI e navigazione

- Main menu: Campaign, Scramble, Training, Hangar, Settings e account.
- Campaign: atlante, selezione campagna, capitoli e missioni.
- Briefing: teatro, obiettivo, rotta, meteo, forze e ricompense.
- Hangar: pilota e aereo protagonisti, ispezione e configurazione.
- HUD: integrità/vite, armi, obiettivo, direzione/minacce e feedback essenziale.
- Debrief: risultato, score, obiettivi, medaglie, next/retry.
- Settings: input, audio, grafica, accessibilità, lingua e account.

L'interfaccia deve sembrare parte di un centro operativo/hangar, ma restare leggera. Niente dashboard amministrativa, card generiche ripetute, testo piccolo, rosa/fucsia dominante, neon diffuso o gradienti gratuiti.

## 10. Cinematografia e audio

- Intro campagna: 8–15 secondi, skippabile.
- Intro missione: 2–5 secondi, non ripetuta a ogni retry se saltata.
- Boss: ingresso e telegraph leggibile, senza cutscene lunga che sottrae controllo.
- Vittoria/sconfitta: breve, distinta, seguita dal debrief.
- Audio dinamico a layer: motore, armi, impatti, esplosioni, ambiente, allarmi e musica.
- Mix mobile con priorità a gameplay e segnali di pericolo; volumi separati.
- Nessuna musica copre feedback critico.

## 11. Requisiti non funzionali

- Canvas 2D nativo senza dipendenza runtime da WebGL/Three.js.
- DPR e qualità adattivi con resa coerente.
- Sprite atlas, caricamento asincrono, pooling di particelle/proiettili.
- Gestione memoria e fallback per dispositivi meno potenti.
- Riduzione movimento, flash e shake configurabili.
- Safe area e viewport mobile.
- Localizzazione italiano/inglese, senza testo incorporato negli sprite quando evitabile.
- Contrasto, dimensione testo, rimappatura e tutorial ripetibile.
- Privacy-by-design e telemetria non invasiva.
- Build riproducibile, CI, test unitari e Playwright.

## 12. Criteri di accettazione G1

G1 è completo quando visione, pilastri, target di esperienza, struttura campagne, mission design, modalità, gameplay, progressione, UI, audio, accessibilità, Art Bible, architettura 2D e piano asset hanno criteri chiari; le decisioni aperte sono elencate senza inventare approvazioni del proprietario.

## 13. Confini

G1 definisce cosa costruire e come deve apparire. Non modifica renderer, non crea asset finali, non riscrive gameplay e non esegue deploy. Renderer in G2, asset in G3, VFX in G4, gameplay in G5.
