# La campagna a capitoli

Richiesta di Davide del 22/12/2026: quattro capitoli, ognuno con un suo stile che cambia da un quadro all'altro, quadri bonus, nemici
inventati al posto dei giapponesi. Questo documento è il punto d'incontro tra chi fa scenari, nemici, aerei e modalità zombie: **i nomi qui
sotto sono quelli che la campagna usa**. Le regole della simulazione restano in `ARCHITETTURA.md`.

Dal 23/12/2026 la campagna principale è quella della mappa, 50 quadri di tipi diversi (`SORTITE.md`). Quella descritta qui (il volo lungo: undici quadri di
fila, più i bonus) dal 24/12/2026 non si apre più dai menu. Storia, capitoli, scenari, nemici e boss sono gli stessi per tutt'e due.

## La storia

Decisa con Davide il 22/12/2026 (sera). È il 1944, nell'Indo-Pacifico: quindici piloti di ogni parte del mondo si trovano su un'isola, ognuno per
un motivo suo. È un gioco per ragazzi, una mischia alla Street Fighter ma in volo. Niente nazioni nemiche, niente simboli storici, niente nomi
di navi o reparti veri. Dietro a tutto c'è un avversario solo, **Octopus**, che lavora nell'ombra e si scopre poco a poco.

1. **Pacific.** Nemici umani: la **Black Tide**, predoni senza bandiera (onda nera su tondo arancione), con aerei, navi e carri. La loro
   ammiraglia porta una bomba mai provata: affonda, e la bomba esplode. Chi gliel'ha data?
2. **Mutation.** Il lampo ha cambiato il mare e tutto quello che ci vive. Dalla baia si alza un mostro grande come un'isola (quadro 4).
   Verso la fine ricompaiono gli aerei della Black Tide, modificati, senza nessuno a bordo.
3. **Machines.** Qualcuno li ricostruisce: aerei modificati, poi robot veri. Obbediscono tutti a una voce, che ogni tanto entra nella radio.
4. **Invasion.** La voce è Octopus: la Black Tide, la bomba e le macchine erano sue. Ha chiamato gli alieni. L'ultimo scontro è con lui.

### Chi parla
Niente messaggi a tutto schermo all'inizio dei quadri: Davide non li vuole. Al loro posto parlano dei personaggi, con una o due righe in un
angolo, **solo in certi momenti** (sei quadri su undici cominciano in silenzio o quasi). Volti in `assets/ui/art/radio/`, elenco in `Speaker`.
La bocca si muove a sillabe (`TalkingFace`), e tra le due immagini cambiano solo le zone `moves`: lo controlla `tests/ui/prova_voci.gd`.

| Chi | Che cosa fa |
|---|---|
| Nova | operatrice radio dell'isola: missioni, incoraggiamento |
| Doc Fizz | scienziato: spiega mutanti e mostri |
| Bolt | robot scappato dalla fabbrica: dal capitolo 3 dice come si battono le macchine |
| Octopus | prima solo due occhi nel buio («Unknown signal», quadri 3, 8 e 9), poi in persona |

- Le battute di un quadro stanno in `calls` della sua scheda: «momento personaggio parole», al massimo tre e di 76 lettere. Momenti: `start`,
  `mission`, `boss`, `rage`, `octopus` (il secondo boss dell'ultimo quadro), `cage` e `freed` (la prima gabbia vista e la prima aperta), oppure la percentuale di strada (`45`). Le regole le controlla `tests/ui/prova_voci.gd`.
- La storia tra un capitolo e l'altro la racconta uno di loro (`opening_by`, `turn_by` nella scheda del capitolo).
- Per far parlare qualcuno da un'altra parte del gioco: un segnale di `Sim`, agganciato in `HudRadio.bind`.

## I quadri

| N. | Capitolo | Tema | Scenario | Terreno (`world`) | Boss | Missione |
|---|---|---|---|---|---|---|
| 1 | 1 | `pacifico` | `coral_sea` | isole | `zeppelin`, dirigibile corazzato | |
| 2 | 1 | `pacifico` | `port_moresby` | giungla | `land_cruiser`, carro armato grande come una nave | |
| 3 | 1 | `pacifico` | `midway` | mare | `flagship`, l'ammiraglia con la bomba (l'unica portaerei) | |
| 12 | 1, bonus | `vulcano` | `volcano` | terra | nessuno | |
| 4 | 2 | `mutazione` | `toxic_bay` | isole | `magnatoll`, mostro marino con un atollo sulla schiena | |
| 5 | 2 | `mutazione` | `mutant_jungle` | isole | `queen`, vespa regina | scorta |
| 6 | 2 | `mutazione` | `dead_fleet` | mare | `drowned_king`, corazzata e granchio in un corpo solo | |
| 13 | 2, bonus | `ghiacci` | `glacier` | terra | nessuno | |
| 7 | 3 | `macchine` | `scrap_desert` | terra | `hammerhead`, elicottero robot a due rotori | difesa |
| 8 | 3 | `macchine` | `ruined_city` | terra | `arachne`, ragno meccanico | |
| 9 | 3 | `macchine` | `machine_core` | isole | `overseer`, fabbrica volante | |
| 14 | 3, bonus | `luna` | `moon` | terra | nessuno | |
| 10 | 4 | `invasione` | `alien_shore` | terra e fiume | `harvester`, disco che risucchia | difesa |
| 11 | 4 | `invasione` | `hive_world` | mare | `hive_mind`, nave madre, poi `octopus`, l'ultimo scontro | scorta |
| 15 | 4, bonus | `spazio` | `deep_space` | vuoto | nessuno | |

- Il **numero** non cambia mai: è la chiave dei salvataggi (da 1 a 11 come prima, i bonus sono 12-15). L'ordine in cui si volano sta in
  `Campaign.ORDER`. Il 20 è la modalità zombie (`ZOMBIE.md`), che non fa parte della campagna.
- `Sim.stage.number` dice **quale** quadro è; `Sim.level` dice **quanto è duro** (da 1 a 11, `StageData.rank`): vite, punti e boss si regolano
  con `level`. Nei quadri della campagna i due numeri coincidono, nei bonus no.
- Ogni quadro ha la sua scheda in `data/stages/stage_NN.tres`, ogni capitolo in `data/chapters/chapter_N.tres` (titolo, colore, testi).
- `Campaign.drafts` elenca i quadri che aspettano ancora il loro scenario: non si volano e sulla mappa non ci sono. Così il ramo di
  integrazione si può pubblicare in ogni momento. Oggi è vuoto: tutti i quadri hanno il loro scenario.
- `Profile.chapter_done(n)` dice se un capitolo è finito, `Profile.is_open(quadro)` se un quadro si può scegliere: chi sblocca qualcosa con
  la campagna (aerei, modalità) chiede a loro.
- Dal 21 al 25 (Emerald Island, Wreck Strait, Frozen Isles, Burning Reef e Night Cape) sono i cinque posti che si volano solo nella campagna lunga: hanno la scheda e
  lo scenario, ma non stanno in `Campaign.ORDER`.
- Il 26 è Sakura Castle, aggiunto il 23/12/2026 al capitolo 1: un castello assediato dalla Black Tide (quadri 261-263).
- Un quadro a parte (la modalità zombie) usa la sua scheda e `Campaign.stage(n)`: dopo non viene niente, `Campaign.next_of` risponde 0.

## Come si aggancia ogni lavoro

### Scenari
Cartella `assets/environments/levels/<scenario>/`, tema `resources/environments/<scenario>.tres`, nome in `SceneryMap.LEVELS`. Tutti i
quadri hanno il loro (22/12/2026); per cambiarlo basta `scenery = &"…"` nella scheda del quadro. Aspetto e percorsi di ognuno: `docs/SCENARI.md`.
- I quadri 7 e 10 difendono cinque edifici: le posizioni sono in `sites` (x del campo e strada) e lo scenario lascia lì il posto libero
  (`DEPOSITO` e `costaaliena` in `tools/environments/levels.py`). Il 5 e l'11 hanno un canale d'acqua continuo per il convoglio, largo
  abbastanza per i siluri. Chi sposta `sites` o l'inizio della missione deve ritoccare anche la mappa.
- `world` decide quali mezzi possono nascere: acqua per le navi, strade per colonne e camion, binari per il treno, `SPACE` niente a terra.

### Nemici: le parti e gli attori
Il copione parla per **parti** (`hornet` = squadriglia, `raptor` = caccia, `flak` = postazione…). Ogni capitolo ha il suo **cast**, che dà a ogni
parte un attore. Un attore nuovo entra in scena con `debut:<nome>`; prima di allora la parte la fa ancora l'attore del capitolo precedente:
così i superstiti della Black Tide si mescolano ai primi mutanti, e il quadro cambia faccia poco a poco.

| Parte | 1 Pacific | 2 Mutation | 3 Machines | 4 Invasion |
|---|---|---|---|---|
| `hornet` e le altre squadriglie | ricognitori (1) e caccia (3) | `spore`, seme volante (4) | `drone`, quadricottero (7) | `wisp`, scheggia di luce (10) |
| `raptor` e `viper`, caccia | caccia (1) | `stinger`, vespa con le ali di un aereo (4) | `razor`, drone a reazione (8) | `saucer`, disco (10) |
| `lancer`, picchiata | | `manta`, razza volante (5) | | `lance`, prende la mira e cade (11) |
| `gunship`, resta sospeso | idrovolante (3) | | `gyro`, elicottero robot (7) | `orbiter`, sfera con gli anelli (11) |
| `hammer`, il suo fratello pesante | | | `gyro_heavy`, due rotori (9) | |
| `titan`, grande e lento | | `maw`, bestia alata che sputa spore (6) | `foundry`, sforna droni (9) | `reaver`, incrociatore alieno (11) |
| `tank`, a terra | carro (2) | `crawler`, granchio corazzato (5) | `walker`, robot su quattro zampe (8) | `strider`, treppiede (10) |
| `flak`, fermo | contraerea (2) | `bloom`, fiore che spara acido (5) | `pylon`, torre laser (8) | `obelisk`, monolite (10) |
| `torpedo_boat`, in acqua | motosilurante (3) | `serpent`, serpente di mare (4) | `skimmer`, hovercraft (9) | |
| `destroyer`, `submarine` | | si vedono dal 6 | | |
| `train`, `truck` | camion (2) | | treno (7) | |

Tra parentesi il quadro del debutto. Una casella vuota vuol dire che la parte resta all'attore di prima, o che non c'è ancora:
il copione manda allora un nemico più semplice (`Screenplay.INSTEAD`). I quadri 6 e 11 sono in mare aperto:
lì non debutta niente che stia a terra.
- Un attore si dichiara in `Roster.INFO`: nome mostrato, tipo, quadro del debutto, parte. Finché è anche in `Roster.drafts` **non esiste
  ancora**: il copione lo salta e la parte resta a chi c'era. Chi consegna disegno e comportamento lo toglie da lì, e il gioco lo usa subito.
- Il comportamento è quello della parte, a meno che `Spawner.act` non ne abbia uno suo per quel nome.
- Immagini: `assets/enemies/mutation/`, `machines/`, `invasion/`, ognuna con il suo `manifest.json`; il nome nel manifest è quello dell'attore,
  stesse misure del `CONTRATTO-ASSET.md`. I mezzi a terra e i boss del capitolo stanno nella stessa cartella.
- `Sim` dà il nome dell'attore nel momento in cui il nemico entra in campo: `Enemy.role` è la parte (`raptor`), `Enemy.id` chi la fa
  (`stinger`), e da `id` vengono disegno e annuncio. Subito dopo passa da `Spawner.dress`, vuota: lì un attore può avere vita, misura,
  punti o rotta suoi.
- Nelle cartelle dei capitoli i pezzi di un attore si chiamano come lui: `walker_turret`, `walker_dead`, `walker_damaged`. Si preparano da
  soli insieme a lui (`SpriteLibrary.set_of`), e solo nei quadri dove è in scena.
- Nuove parole per il copione: `foe:<nome>` e `foe:<nome>:<quanti>` chiamano un attore preciso, anche se la sua parte la fa ormai un altro.
- Nel quadro del debutto il copione deve avere `debut:<nome>`: lo controlla `tests/prova_progressione.gd` appena l'attore esce da `drafts`.

### Boss
`boss_type` sceglie il cervello (`BossBrain.for_type`), `boss_look` l'immagine, `boss_name` la scritta. Nelle schede ci sono ancora i boss già
pronti: chi consegna un boss nuovo cambia quelle tre righe nel suo quadro. Se non bastano per tutti, i più importanti sono quelli che chiudono i
capitoli: 3, 6, 9, 11.

### Peso
Ogni capitolo ha il suo pacco nella versione web (`chapter_1` … `chapter_4` in `platforms/web/pacchi.json`) e si scarica mentre si gioca quello
prima. Un quadro aspetta i pacchi dei capitoli fino al suo. Obiettivo: non più di 4 MB a capitolo, bonus compreso; il primo volo non deve crescere.
Le immagini delle tre cartelle dei nemici nuovi hanno già la loro voce. **Scenari, boss e suoli nuovi vanno aggiunti al pacco del loro
capitolo**: quello che nessuno nomina finisce nel pacco del primo volo e lo appesantisce. Le voci che cominciano con `~` possono non trovare file.

## I quadri bonus
Uno alla fine di ogni capitolo: brevi, senza boss, pieni di monete. Si aprono finendo il capitolo e si vola subito dentro; poi restano sulla
mappa. Chi cade in un bonus non perde la partita: passa al capitolo dopo con quello che aveva prima di entrare.
- Pericolo principale: massi che cadono, `Enemy.Kind.ROCK`. L'aspetto lo dice `rocks` nella scheda del quadro: `rock_lava`, `rock_ice`,
  `rock_moon`, `rock_space`. Quello grande si spezza in due, e ogni masso distrutto lascia monete. Le immagini le disegna
  `strumenti/arte/rocce.py`, senza IA.
- Parole del copione: `rocks` fa cadere massi, `rocks:big` uno grande; `coins:line`, `coins:wave`, `coins:arc` e `coins:wall` stendono una
  scia di monete che scende da sola.
- Il bonus del capitolo 4 si apre vincendo la campagna.

## Le scene
Prima del primo quadro di ogni luogo della campagna c'è una scena di mezzo minuto al massimo (`SceneScreen`): il proprio aereo in viaggio, i
compagni accanto, sotto la terra del luogo, e due o tre personaggi che si parlano. Dice perché si va lì e che cosa è appena successo.
- I copioni stanno in `scripts/campaign/scene_book.gd`, uno per luogo più `ENDING`, dopo l'ultima vittoria. In testa al file c'è come si
  scrive una riga. Trama e nomi sono quelli di `sortie_book.gd`: se cambia un quadro si rilegge la scena del suo luogo.
- Ogni pilota ha una scena in cui parla lui, e quattro risposte (`REPLIES`: `go`, `joke`, `wonder`, `vow`) per quando è lui a volare.
- Regole: battute di 88 lettere al massimo, non più di sei, inglese semplice, si scherza sulle situazioni e mai su un popolo. Le controlla
  `tests/ui/prova_scene.gd`, che le apre tutte su cinque schermi.
- Un tocco passa alla battuta dopo; SKIP e «indietro» chiudono la scena e il volo parte. Ognuna parte da sola una volta (`Profile.scenes_seen`);
  poi si rivede con il pulsante ▶ accanto a LAUNCH.
- Lo sfondo è `Crossing`: un solo riquadro (`shaders/ui/crossing.gdshader`) stende in prospettiva la carta `assets/ui/saga/place_NN` e ci mette
  sopra cielo, sole e foschia; il resto (`SIGHTS`) si disegna da sé. Un luogo nuovo ha la sua scena senza immagini in più. I compagni sono
  `wing_*`, fatti da `strumenti/arte/ui_compagni.py`.
- I piloti hanno un ritratto solo: parlando non muovono la bocca.

## La mappa e la storia
- La mappa (`CampaignScreen`, `ChapterView`) è una pagina per capitolo: l'illustrazione `assets/ui/art/chapter_N`, le tappe sopra, l'aereo che ci
  vola. Le posizioni delle tappe sono in `ChapterView.SPOTS`, in frazioni della parte libera dello schermo.
- Nel volo lungo la storia tra un capitolo e l'altro è `StoryScreen`: compare quando si passa dall'ultimo quadro di un capitolo a quello dopo. Le pagine le
  decide `Campaign.story(da, a)`, i testi e l'illustrazione stanno nella scheda del capitolo (`turn_title`, `turn_text`, `turn_art`).
- `blast` nella scheda del capitolo vuol dire che finisce con un'esplosione: lo schermo diventa bianco invece che nero. Con «meno lampi»
  nelle impostazioni il bianco non c'è.
