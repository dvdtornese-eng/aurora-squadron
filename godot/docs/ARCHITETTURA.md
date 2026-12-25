# Architettura

Tre strati, dal basso. Ogni strato conosce solo quelli sotto di sé.

1. **Regole** (`scripts/gameplay`, `ai`, `combat`, `campaign`): `Sim` e gli oggetti che contiene. Sono `RefCounted`, senza nodi, immagini o
   suoni: una partita intera gira senza schermo. Le funzioni di ogni sistema sono statiche e ricevono `Sim`.
2. **Regia** (`scripts/core`, `services`): `Game` avvia, mette in pausa e chiude le partite; `Profile` e `Settings` salvano; `CloudSave` tiene uguali i dispositivi della stessa persona (`docs/SALVATAGGI.md`).
3. **Presentazione** (`scripts/view`, `vfx`, `environments`, `audio`, `ui`): legge `Sim`, ascolta i suoi segnali, non cambia mai le regole.
   Unica eccezione: comandi (`PlayerInput`) e rallentatore (`Vfx.time_scale`, applicato al tempo prima di `sim.step`).

```
Main ── GameView ── WorldScenery        mare, terra, nuvole
     │            ├ Ground              relitti, mezzi, navi, effetti a terra
     │            ├ Shadows             ombre degli aerei
     │            ├ Air                 aerei, boss, giocatore, oggetti, barre, traccianti, effetti
     │            ├ PlayerInput         tastiera, mouse, dito, controller
     │            └ GameAudio           segnali della partita → suoni e musica
     └── GameUI (scenes/menus/interface.tscn)
```

## Misure
Campo largo 360 unità, y verso il basso, altezza di riferimento 640 (fino a 800 sui telefoni alti: `Sim.field_h`). La camera ingrandisce.
Punto del terreno: `wy = scroll + 640 - y`. Su schermi larghi si vede più scenario ai lati, scurito: si vola sempre tra 0 e 360.
Ordine (`z_index`): terreno -200, attori a terra -100, ombre -60, nuvole basse -10, aria 0, nuvole alte +100, ombra laterale +150.
Leggibilità: le nuvole alte si aprono attorno al giocatore (`WorldScenery.clear_around`) e, più la luce del tema è bassa, più un bordo di luna stacca aerei e navi dallo sfondo (`rim` in `sprite_fx.gdshader`, forza decisa in `GameView._set_light`).

## Un quadro
`TUTORIAL` (solo la prima volta) → `RUN` → `WARN` → `BOSS` → `CLEAR` → quadro dopo. Il copione (`Screenplay`) nasce dai dati del quadro con semi
fissi: gli stessi nemici arrivano nello stesso punto a ogni partita. `Spawner` esegue le comparse, `Director` regola tensione e difficoltà.

### La campagna in crescendo
Capitoli, storia, quadri bonus e attori: `CAMPAGNA.md`. Qui ci sono le regole del ritmo.

Richiesta di Davide del 22/12/2026: i primi quadri lenti, una novità alla volta (prima gli aerei, poi la nave, poi il resto). La sera stessa,
dopo averli provati: «forse l'hai rallentato troppo». Da allora il primo quadro scorre circa il 17% più in fretta e l'ultimo il 5%, gli aerei
nemici volano dal 14 al 4% più veloci (`Campaign.briskness`), il volo prima del boss è un po' più corto e la pattuglia dei primi quadri più fitta.
- `Campaign`: andatura, difficoltà e secondi di volo di ogni quadro. Ogni quadro riparte un po' sotto la fine del precedente.
- `Roster`: il quadro in cui debutta ogni nemico. In quel quadro il copione ha l'azione `debut:<nome>`: il nemico arriva da solo, senza
  pattuglia attorno, e compare la scheda «NEW THREAT». Prima del debutto le azioni che lo chiedono mandano un nemico più semplice (`INSTEAD`).
- `Screenplay._many(pochi, tanti)`: quante comparse porta un'azione, dal primo quadro all'ultimo. `lull` è il respiro: conviene metterlo prima di un debutto.
- Una nave o un treno senza posto sul terreno aspetta il primo punto adatto (`Sim.waiting_cues`).
- Anche i boss crescono, con i numeri in testa al loro cervello (`NEMICI.md`); fino al quadro 4 il boss porta sempre un POWER UP
  (`Loot.EARLY_STAGES`). La curva si misura con `tests/collaudo/prova_difficolta.gd`, tutti i piloti e almeno quattro partite: con meno, oscilla troppo.
- Misura del 22/12/2026 (sera, con l'andatura più veloce; la riga del principiante è di poco prima): quadri superati al primo tentativo, Vega, difficoltà normale, senza potenziamenti, 60 partite per
  caso (incertezza circa 6 punti). Giocatore simulato, mai confrontato con persone vere.

  | | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 |
  |---|---|---|---|---|---|---|---|---|---|---|---|
  | medio, % | 100 | 100 | 100 | 100 | 100 | 93 | 100 | 96 | 88 | 73 | 81 |
  | principiante, % | | | | | | | 46 | 55 | 21 | 38 | 6 |

  Al quadro 11 la media dei quindici piloti è 65%, da 35 (Sora) a 85 (Ooma), con 20 partite ciascuno.
- `tests/prova_progressione.gd` vola tutti i quadri e ferma le modifiche che rompono queste regole; stampa la tabella per regolarle.

| Quadro | Novità | Andatura | Volo |
|---|---|---|---|
| 1 | ricognitori, caccia, motovedetta | 40-59 | 1:38 |
| 2 | camion, carro, contraerea | 42-66 | 1:47 |
| 3 | seconda squadriglia, motosilurante, idrovolante | 45-72 | 1:56 |
| 4 | seme volante, vespa, serpente di mare | 47-79 | 2:05 |
| 5 | razza volante, granchio, fiore acido, la prima missione (scorta) e i siluri | 49-86 | 2:14 |
| 6 | cacciatorpediniere, bestia alata, sommergibile | 52-92 | 2:23 |
| 7 | quadricottero, elicottero robot, treno | 54-99 | 2:32 |
| 8 | drone a reazione, robot a quattro zampe, torre laser | 56-106 | 2:41 |
| 9 | hovercraft, elicottero a due rotori, fabbrica di droni | 58-113 | 2:50 |
| 10 | scheggia di luce, treppiede, disco, monolite | 61-119 | 2:59 |
| 11 | sfera con gli anelli, lancia, incrociatore alieno | 63-126 | 3:08 |

### Le missioni
Obiettivi diversi dal solo sparare (richiesta del 22/12/2026). Scorta di un convoglio ai quadri 5 e 11, difesa di una base al 7 e al 10; i
primi quattro quadri restano senza. Chi fallisce perde solo il premio: il quadro continua e il boss arriva lo stesso.
- I dati stanno in `StageData.mission` (`MissionData`): tratto di strada, andatura lenta, ondate, navi o edifici. Nel copione la parola `mission`
  dice tra quali azioni cade; le altre azioni si dividono la strada che resta. Durante la missione arrivano solo le ondate scritte in `raids`.
- `Mission` tiene alleati, bombe che cadono, esito e premio. Le navi seguono una rotta cercata una volta, a schermo nero: la più dritta che
  resta in acqua. Gli edifici sono fermi e scorrono col terreno. Un alleato si può colpire solo mentre è ben visibile (`AIM_TOP`, `AIM_BOTTOM`).
- Accanto a ogni edificio sventola la bandiera del pilota scelto (`FlagView`, disegnata a codice sopra l'immagine di `hangar_flags`);
  se l'edificio è perduto scende a mezz'asta.
- Gli assalitori (`Spawner.raid`, `AirAI._raider`) non sparano al giocatore. Gli aerosiluranti vengono dai lati e il siluro si abbatte
  in acqua; se in mezzo c'è terra tengono il siluro e colpiscono da vicino, come i bombardieri. La bomba del giocatore ferma anche siluri e bombe.
- Premio: 500 punti per il numero del quadro per ogni alleato salvo, il doppio se sono tutti salvi, più monete, secondo la difficoltà. Chi riparte
  dal boss salta la missione. Il primato resta nel profilo (`mission_best`).
- All'allarme gli alleati salvati mandano una cassa di missili: difenderli ne fa consumare, e senza la cassa il giocatore medio superava il
  quadro 7 il 36% delle volte invece del 56%. Con la cassa, prima e dopo le missioni (60-80 partite): 88 e 97% al quadro 5, 55 e 53% al 7,
  48 e 48% al 10, 20 e 23% all'11.
- Per regolarle: `tests/collaudo/prova_missioni.gd -- misura=5` dice quanti alleati salva ogni giocatore simulato partendo dal decollo.
  Misura del 22/12 con i nemici nuovi, giocatore medio: 3,0 di 3 al quadro 5, 4,6 di 5 al 7, 3,5 di 5 al 10, 3,1 di 4 all'11. Mai verificato con persone vere.
- Immagini: la nave è `transport`, già pronta tra i boss; gli edifici sono ritagli dell'atlante dello scenario. Nessuna immagine nuova.

### I prigionieri
Ai quadri 2, 4, 5, 7, 8 e 10 due gabbie scorrono col terreno (zattere sull'acqua). Restando a meno di 64 unità per 1,4 secondi si
riempie il cerchio e il prigioniero è libero: 750 punti per il grado del quadro, da `Sim.add_points`. Allontanandosi il cerchio cala piano.
- `Rescue` (`scripts/campaign/rescue.gd`) tiene le posizioni (`CAGES`, parte della strada: nelle pause del copione, fuori dalle missioni)
  e le regole; `Captive` i dati; `CaptiveView` disegna la gabbia senza immagini, `BarsLayer` «HELP!» e il cerchio.
- Copioni, schede dei quadri e difficoltà non cambiano. Chi riparte dal boss non le ritrova.
- Segnali di `Sim`: `prisoners_seen`, `prisoners_freed`, `prisoners_lost`, `prisoners_removed`.

### Tre difficoltà
`Difficulty` (`scripts/campaign/difficulty.gd`): facile, normale, asso. «Normale» è la campagna qui sopra; le altre due moltiplicano velocità
dei colpi nemici, colpi al minuto, vita dei boss e corazza. Copioni, numero di nemici e debutti sono uguali per tutte.
- Il giocatore la sceglie nel menu o dopo una sconfitta (`Profile.difficulty`); vale dal decollo dopo (`Sim.set_mode`), mai a metà volo.
- I punti seguono il rischio: x0,5, x1, x1,5, moltiplicati mentre si guadagnano (`Sim.add_points`: ogni premio passa di lì). Così bastano un
  primato e una classifica soli, e quelli già salvati restano validi. La distanza non si moltiplica.
- Un volo porta il nome della difficoltà più facile usata dal decollo del primo quadro in poi (`Sim.flown_on`).

### Ripartire dal boss
All'allarme (`Sim._meet_boss`) il punto di ripresa riceve la voce `boss`: punti, bombe, missili, monete, serie e arma di quel momento.
- `Game.retry_boss` e «Continue» ripartono da lì; `Game.retry_stage` rifà tutto il quadro.
- Chi riparte ha la corazza al massimo e almeno l'arma 4 (`BOSS_RETRY_GUN`), che comincia a scadere quando il boss è in posizione. Senza questo
  aiuto vinceva meno spesso di chi rifaceva il quadro (misurato con `prova_difficolta.gd -- dal_boss=1`).
- Chi è ripartito dal boss non prende il premio di fine quadro. Per il registro è lo stesso volo: una riga sola, la migliore.

A schermo nero, prima di ogni quadro, `GameView` fa leggere tutte le immagini che possono comparire (`SpriteLibrary.prepare`), libera i
fogli grandi che non servono più, prepara musica, allarme e brano del boss, e la prima volta disegna ogni effetto per far compilare gli
shader. `SpriteLibrary.late` elenca le immagini lette in volo: deve restare vuoto (lo stampa `prova_prestazioni`).
- Misure del 22/12 su tutti i quadri e i boss: regole e scena, senza disegno, 0,8-1,8 ms a fotogramma in media e 8,9 nel caso peggiore
  (`prova_prestazioni`); immagini in memoria 140 MB al quadro 1 e 204 al 7, il più pesante (`platforms/prova_memoria`). La fluidità su un
  telefono vero è ancora da misurare.

### Monete e potenziamenti
Le monete raccolte in volo si spendono nell'hangar (`Upgrades`, `UpgradesScreen`): cannoni, missili, bombe e scudo, tre livelli ciascuno, per
sempre e per tutti i piloti. `Upgrades.fitted` monta gli acquisti su una copia della scheda del pilota prima del decollo: `Sim` non sa che esistono.
- Il borsellino è `Profile.wallet()`: monete raccolte da sempre meno `coins_spent`. Le monete si contano a fine quadro, alla sconfitta e quando si
  mette in pausa, così uscendo non si perde niente; quelle dell'addestramento non valgono.
- I prezzi seguono le monete che si raccolgono: da 85 al quadro 1 a 450-550 negli ultimi, circa 3.700 in una campagna senza sconfitte. Tutto costa
  4.240: il primo acquisto arriva dopo il quadro 1, l'ultimo verso la fine. Chi perde raccoglie lo stesso, quindi riprova più forte.
- La campagna resta in crescendo anche così. Chi cambia prezzi, forza o monete rifà la misura con
  `tests/collaudo/prova_difficolta.gd -- potenziamenti=guns:2,shield:1` (24 partite per quadro, sei piloti; incertezza circa 10 punti).

Quadri superati al primo tentativo, senza e con quello che ci si può permettere arrivando lì senza sconfitte (22/12/2026, %):

| Quadro | Acquisti | Principiante | Medio | Esperto |
|---|---|---|---|---|
| 1 | nessuno | 100 → 100 | 100 → 100 | 100 → 100 |
| 2 | scudo 1 | 92 → 92 | 100 → 100 | 96 → 96 |
| 3 | cannoni 1, missili 1 | 62 → 67 | 100 → 100 | 100 → 100 |
| 4 | cannoni 1, missili 1, scudo 1, bombe 1 | 38 → 62 | 88 → 96 | 67 → 83 |
| 5 | cannoni 2, missili 1, scudo 1, bombe 1 | 17 → 58 | 96 → 92 | 92 → 92 |
| 6 | cannoni 2, missili 2, scudo 1 | 0 → 4 | 71 → 83 | 92 → 92 |
| 7 | cannoni 2, missili 2, scudo 2, bombe 1 | 29 → 46 | 83 → 92 | 38 → 83 |
| 8 | cannoni 3, missili 2, scudo 1, bombe 1 | 4 → 0 | 58 → 79 | 88 → 100 |
| 9 | cannoni 3, missili 2, scudo 2, bombe 2 | 0 → 8 | 46 → 79 | 71 → 92 |
| 10 | cannoni 3, missili 3, scudo 1, bombe 1 | 4 → 12 | 54 → 88 | 92 → 92 |
| 11 | cannoni 3, missili 3, scudo 2, bombe 2 | 0 → 0 | 33 → 54 | 62 → 67 |

## Risultati del 22 dicembre 2026
- Tutte le 66 coppie pilota e quadro finiscono sul terreno vero. Partendo dal quadro con l'arma di base durano da 3 minuti (quadro 1) a
  10-14 (quadro 11), come nell'originale (misura di prima della campagna in crescendo e dei boss più corti). Il pilota automatico non perde mai vite: la difficoltà vera [DA VERIFICARE] giocando.
- Calcolo per fotogramma, senza disegno: medio 1,1-1,6 ms con l'interfaccia, 99% sotto 5,5 ms, peggiore 7-11 ms. Fluidità su un telefono vero [DA VERIFICARE].
- Versione web: 3,8 MB prima del menu (motore 2,9), poi in quest'ordine menu 0,5, hangar 0,8, volo e quadro 1 4,6, prime musiche 1,6,
  gli altri cinque aerei 0,7 e le loro giostre 1,8, carta 1,1, quadri 2-6 9,1, altre musiche 8,1 e quadri 7-11 2. Il sito manda circa 0,5 MB al secondo (misurato da un Mac il 22/12). Le immagini le ricomprime
  `tools/alleggerisci_web.py` durante l'esportazione: nel progetto e nelle altre versioni restano piene. Per volare la musica non si
  aspetta, entra quando arriva. I file sono divisi in pezzi da 1 MB,
  compressi (motore e primo pacco in XZ, aperti da `platforms/web/xz.js` in circa 0,4 secondi; gli altri in gzip); `platforms/web/shell.js` li scarica, ripete da solo quelli caduti e li tiene nel browser (serve `DecompressionStream`: su iPhone
  iOS 16.4 o dopo). `scripts/services/extra_pack.gd` li apre e fa aspettare chi arriva prima. Provata in Chromium con linea lenta, cadute,
  ricarica a metà, accesso scaduto, pezzi guasti e versione cambiata mentre si gioca (la pagina si ricarica da sola). Telefono vero [DA VERIFICARE].
- Decollo: `scripts/services/stage_loader.gd` legge le immagini del quadro poco per fotogramma e `GameView.prepare` costruisce lo scenario e
  fa disegnare una prima volta ogni effetto, tutto dietro alla schermata d'attesa. Prima lo schermo restava fermo 2,5 secondi (Chrome su Mac).

## Dove si cambia
| Cosa | Dove |
|---|---|
| Piloti, aerei e armi | `data/pilots`, `scripts/combat/gun.gd`; come se ne aggiunge uno: `PILOTI.md` |
| Quadri | `data/stages` |
| Nemici: vita, punti, quadro d'esordio | `scripts/campaign/roster.gd`, `spawner.gd` |
| Curve di difficoltà | `scripts/campaign/campaign.gd`, `screenplay.gd`; copioni in `data/stages` |
| Missioni | `mission` in `data/stages`, regole in `scripts/campaign/mission.gd`, disegno in `scripts/view/ally_view.gd` e `scripts/ui/hud/hud_objective.gd` |
| Facile, normale, asso | `scripts/campaign/difficulty.gd` |
| Modalità zombie a ondate | `scripts/survival/`, spiegata in `ZOMBIE.md` |
| Campagna: 50 quadri di tipi diversi, svolte, difficoltà che si adatta | `scripts/sorties/`, `scripts/campaign/pacer.gd`, `screenplay.gd`; spiegata in `SORTITE.md` |
| Poteri della stella: prezzi, gradi, regole (`docs/POTERI.md`) | `scripts/campaign/powers.gd`, `scripts/combat/specials.gd`, `wonders.gd`; negozio in `scripts/ui/powers_screen.gd` |
| Potenziamenti: prezzi ed effetti | `scripts/campaign/upgrades.gd`; nomi e testi in `scripts/ui/upgrades_screen.gd` |
| Boss | `scripts/ai/bosses/` (una classe per tipo), danni in `scripts/combat/boss_fight.gd` |
| Quale effetto o suono per quale evento | `scripts/view/game_view.gd`, `game_audio.gd` |

## Scelte rispetto alle regole native di Godot
Le collisioni si calcolano nella simulazione (cerchi, qualche centinaio di confronti) e non con `Area2D`: così le partite sono ripetibili,
si provano senza schermo e pesano meno di un millesimo di secondo a fotogramma. I proiettili si disegnano in un colpo solo (`VfxTracers`).

## Pochi disegni
Su telefono e browser non pesa quanto si disegna, ma in quante volte: ogni disegno separato è un comando per la scheda grafica. Il 23/12/2026,
con circa 400 a fotogramma nei momenti affollati, il motore di Safari sui Mac di prova si interrompeva e la grafica spariva a metà volo.
Adesso il quadro peggiore ne fa circa 200; `tests/platforms/prova_disegni.gd` ferma chi supera 240. Le regole:

- Godot unisce da solo i disegni vicini che hanno **la stessa immagine e lo stesso materiale**. Li separa un `modulate` diverso sul nodo: la tinta si
  passa al singolo disegno, dentro un `_draw` comune (`FallingLayer`, `ItemsLayer`).
- Chi entra in uno sciame si mette accanto ai suoi uguali: `ActorView.line_up`, `AircraftView.join`, e un piano (`z_index`) per immagine in `Rig.rank`.
- `draw_circle`, `draw_arc`, `draw_line`, `draw_polygon` e `draw_rect` con il bordo sono un disegno l'uno. Più forme insieme passano da `Shapes`;
  cerchi e anelli che cambiano a ogni fotogramma da `Stamps`; pezzi della stessa immagine da `BossBatch`.
- In un `_draw` con più oggetti si fa un giro per tipo (tutti gli aloni, tutte le forme, tutte le immagini), non un giro per oggetto.
- Ciò che cambia di rado (HUD) sta in un nodo suo e si ridisegna solo quando cambia.

## Inventario della migrazione
Riferimento: `../js/src` (resta finché la versione Godot non è approvata).

- **Portati e provati**: 6 piloti, armi a 5 livelli, missili, bomba, scudo, monete, combo, 4 boss, punteggi, ripresa dal quadro raggiunto.
- **Cambiati di proposito**: i copioni degli 11 quadri e le curve di velocità (l'originale aveva tanti nemici al minuto al quadro 1 quanti all'11); addestramento interattivo a passi al posto della scritta; su «isole», se nel punto non c'è terra, arriva una
  barca invece di niente; i mezzi si fermano dove la strada finisce; corazza dei piloti in numeri interi; i boss navali arrivano in mare aperto.
- **Non portati perché inutilizzati** nel gioco originale: boss di fantasia del vecchio tema (scorpion, thunder, kraken, serpent, hive, glacier,
  leviathan, citadel), tetti di città, barche di fiume, mimetiche variabili.
