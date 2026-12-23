# Scenari 2D

Undici teatri del Pacifico e dodici mondi inventati, con mare o liquidi animati, terreno, vegetazione, basi, nuvole, luce e tempo. Tutto 2D: in Godot entrano solo immagini,
la profondità nasce dalla parallasse per quota. Renderer Compatibility.

## Come si usa

```gdscript
const SCENERY := preload("res://scenes/environments/world_scenery.tscn")

var scenery: WorldScenery = SCENERY.instantiate()
world.add_child(scenery)                                             # stesso spazio del gioco: x 0..360, y 0..640 verso il basso
scenery.setup(&"stage_01", Vector2(360, 640), WorldScenery.Quality.HIGH)   # nella schermata di caricamento, circa mezzo secondo

func _process(delta: float) -> void:
	scenery.set_progress(scroll / level_length)                      # luce e tempo passano dall'inizio alla fine del livello
	scenery.set_scroll(scroll, camera_side, delta)                   # delta 0 = pausa: si fermano anche le onde
```

- **Misura visibile**: il secondo argomento di `setup` è quanto campo si vede, in unità (360 × 640, 360 × 800, 1140 × 640...). Lo scenario si
  centra da solo su (180, 320). Se la finestra cambia, `set_view(nuova_misura)`.
- **`camera_side`**: spostamento orizzontale della Camera2D. Il terreno resta agganciato al mondo, le cose alte si spostano in parallasse.
- **Ordine**: terreno a z −200; carri, treni e navi fra −190 e −20; fumo e nuvole basse a −10; aerei da 0 in su; nuvole alte a +100.
- **Lampi**: `lightning_struck(strength)` per il tuono; `reduced_flashes = true` toglie il lampo e lascia il segnale.
- **Tempo e luce per gli altri**: `scenery.theme.weather` è il nome da passare a `Vfx.ambient()`; `scenery.theme.actor_light` è la tinta
  consigliata per aerei e navi (bianca di giorno, azzurra di notte).
- **`ground_kind_at(punto)`**: suolo sotto un punto del campo, per scegliere schizzo, polvere o cratere.
- **`set_open_sea_from(wy)`**: da `wy` in avanti la terra finisce. L'ultima costa sta entro 170 unità, poi solo mare profondo senza
  oggetti, strade, ombre né barriera, e con nuvole basse velate che non coprono la nave; vale anche per `SceneryMap`, fino al prossimo `setup()`. Serve ai boss navali: si chiama dopo `setup()` con
  `wy = inizio del quadro + lunghezza + 500`, così la nave arriva quando la costa è già passata, oppure in volo finché `wy` è oltre il bordo alto dello schermo. Costa circa mezzo millisecondo.

## La mappa per la simulazione

`SceneryMap` contiene solo dati e funziona senza scena. `wy` è la distanza del gioco storico (`scroll + 640 - y`).

```gdscript
var map := SceneryMap.open(&"stage_01")      # oppure scenery.map
map.type_at(x, wy)                           # 0 mare profondo, 1 acqua bassa, 2 spiaggia, 3 aperto, 6 roccia, 8 base o villaggio, 9 foresta
map.is_open_water(x, wy, 30.0)               # posto per una nave
map.road_on(wy); map.road_x(wy)              # anche rail_ e river_, più river_width; x è NAN dove non c'è
map.next_path(&"road", wy, 300.0, 1500.0)    # prossimo punto da cui la strada prosegue per 300 unità, cercando per 1500
```

La mappa è lunga 8192 unità e si ripete. A ogni giro si sposta di lato e un giro sì e uno no è **specchiata**: i livelli lunghi passano fino a
cinque volte sulla stessa mappa senza mostrare due volte lo stesso posto. `SceneryMap.to_field()` e `to_map()` convertono fra x del campo e x
della mappa. Gli oggetti non vengono specchiati come immagini (la luce resta in alto a sinistra): si usa la rotazione contraria. Restano dal
lato di partenza le ombre dei monti, che sono disegnate nella mappa.

Gli scafi affondati non contano come acqua: le navi del gioco non ci nascono sopra.

## Gli scenari

Quale quadro usa quale scenario lo dice `scenery` in `data/stages/stage_NN.tres`; la storia è in `docs/CAMPAGNA.md`.

| Capitolo | Id | Aspetto | Suolo e percorsi |
|---|---|---|---|
| 1 | `coral_sea` | laguna turchese, mattina limpida e poi nuvole | isole |
| 1 | `port_moresby` | giungla smeraldo, foschia e poi pioggia | terra, fiume, strada, binari |
| 1 | `midway` | tramonto, l'ultimo cielo pulito prima del lampo | mare, un atollo |
| 1, bonus | `volcano` | basalto nero, fiumi di lava, coni con il lago dentro | terra |
| 2 | `toxic_bay` | acido verde che brilla, funghi giganti, tentacoli | isole |
| 2 | `mutant_jungle` | foresta viola, fiume turchese | terra e fiume; largo 200 unità dove passa il convoglio (strada 3400-5050) |
| 2 | `dead_fleet` | mare viola scuro, relitti, coralli luminosi | mare con pochi scogli |
| 2, bonus | `glacier` | banchisa spaccata, montagne, una base abbandonata | ghiaccio con canali |
| 3 | `scrap_desert` | dune, ferraglia, tralicci, deposito a y 2280-2920 | terra, strada, binari |
| 3 | `ruined_city` | isolati, palazzi sventrati, incendi | terra, strade ad angolo retto |
| 3 | `machine_core` | piattaforme d'acciaio su un mare nero con correnti rosse | piattaforme |
| 3, bonus | `moon` | crateri, cristalli, una base | terra |
| 4 | `alien_shore` | terra viva viola, fiume di luce, portali | terra e fiume, niente strada |
| 4 | `hive_world` | mare viola con correnti di luce, isole vive | mare libero al centro |
| 4, bonus | `deep_space` | nebulosa, stelle, un gigante con l'anello, nei giri dispari la Terra spaccata | vuoto (`ground_space.gdshader`) |

Del Pacifico restano nel progetto anche `aleutians`, `guadalcanal`, `eastern_solomons`, `henderson_field`, `santa_cruz`, `cape_esperance`,
`buna_gona` e `ironbottom_sound`: nessun quadro li usa, quindi nella versione web non ci sono (`never` in `platforms/web/pacchi.json`). Chi ne
riusa uno lo sposta nel pacco del suo quadro.

Colori, foschia, nuvole, onde e suoli si cambiano dall'Inspector in `resources/environments/<id>.tres` (`SceneryTheme`). `later` è lo stesso
teatro alla fine del livello. Per ritoccarne molti insieme: `tools/environments/themes.py` li riscrive tutti (le modifiche fatte a mano
nell'Inspector vanno riportate lì, altrimenti si perdono).

## Il castello dei ciliegi

Posto 26 della campagna lunga (`castle`, atlante `japan`): torri a più piani, mura con porte, fossati, ponti rossi, pagode, santuari, ciliegi e pini.
Gli oggetti sono tutti disegnati da `tools/environments/blender/giappone.py`; il terreno è la ricetta `castello` in `levels.py`. Non ha mare profondo.
Rifarlo: `python3 blender/giappone.py`, `python3 atlas.py $SCENARI/out japan`, `python3 build_levels.py castle`.

## I mondi inventati

- **Mappa corta e cucita** (`"sewn": true` in `layout.json`): 4096 unità invece di 8192, metà dei byte. Il rumore è simmetrico attorno alla
  giunzione, quindi un giro e il suo specchio si toccano senza salti. Il campo inquadra x da −70 a 290 nei giri pari e da −290 a 70 nei dispari
  (`SEWN_SHIFT`): fiumi e strade alla giunzione devono passare a x = 0. Lo controlla `_check_seam` in `test_environments.gd`.
- **Terreno `strange`** (`ground_strange_*.gdshader`): liquidi che fanno luce. `crust` 1 è lava con le zolle, 0 è acqua percorsa da correnti
  (`hot_color`, `core_color`, forza `molten`); `veins` accende le crepe del terreno. Le correnti stanno a banchi: in mezzo il liquido resta
  scuro, altrimenti i colpi nemici non si leggono.
- **Atlante per mondo** (`atlas` nel tema, `props/<nome>/`): pochi oggetti ognuno, da 30 a 130 KB sul web. Quello del Pacifico serve comunque
  agli edifici da difendere.
- **Leggibilità**: suoli poco saturi e non chiari; niente oggetti piccoli arancioni o gialli (si confondono con le monete), né luci bianche
  piccole (si confondono con i colpi). Gli asteroidi dello sfondo sono scuri perché quelli che fanno male sono chiari.
- `weather` accetta anche `spores` e `snow` (`scripts/vfx/vfx_ambient.gd`).

## Com'è fatto

- `ground_*.gdshader`: un solo rettangolo disegna mare e terra leggendo due mappe (512 × 4096, una cella ogni 2 unità) e sei suoli ripetibili.
- Oggetti: 157 immagini in un atlante di 2048 × 2048; `SceneryChunks` li riunisce in una maglia ogni 512 unità, quindi una chiamata di disegno per tratto.
  Ombre in uno strato a parte. Sono quattro tratti riusati: in volo non nasce e non muore nessun nodo.
- L'acqua sta ferma sotto l'aereo: gli strati di onde scivolano piano in direzioni opposte e la somma cambia forma sul posto. Se vanno tutti
  dalla stessa parte sembra che si muova il mare (successo fino al 22/12/2026: 10 unità al secondo contro le 34-50 del volo). Lo misura
  `tests/environments/prova_mare.gd`, da lanciare con `xvfb-run` dopo ogni modifica alle onde. Sulla tela piccola il terreno avanza a pixel
  interi (`SmallCanvas.hold`), altrimenti sabbia e onde tremolano.
- Parallasse: ogni punto si allontana dal centro in proporzione alla quota (`PERSP`), dal fondale marino alle nuvole alte.
- Bengala (`flares` nel tema): dipendono solo dalla distanza, uno ogni 1300 unità; illuminano davvero mare, coste e oggetti attorno.
- Qualità: `LOW` suoli da 512 pixel, metà dei cespugli, niente onde fini; `MEDIUM` suoli da 512, rilievo in parallasse e ombra delle foreste;
  `HIGH` suoli da 1024 e riflessi sul fondale. Memoria video dei soli scenari, misurata il 22/12/2026 con schermo 360 × 800: 41-47 MB, 51-58 MB
  e 65-72 MB (i valori alti sono dei quadri con più giungla; `MEDIUM` allora aveva suoli da 768).
- Il terreno è metà del lavoro della scheda grafica. Con `LOW` e `MEDIUM` si disegna a 1 e 1,3 pixel per unità di gioco su un `SubViewport` e si
  ingrandisce (`GROUND_DETAIL`): su uno schermo da due pixel per unità il fotogramma intero costa il 23-30% in meno (quadri 1, 4 e 7, disegno
  senza scheda grafica) e a occhio non si distingue. Se nel browser la scheda grafica si perde mentre si gioca, dalla volta dopo si torna a
  disegnarlo direttamente (`WorldScenery.small_canvases`).
- La foschia (`VEIL_DETAIL`) usa una tela a parte come il terreno, a un quarto di pixel per unità. Delle nuvole si disegna solo la sagoma
  (`SceneryClouds.SHAPES`, numeri di `tools/environments/sagome_nuvole.py`): metà di ogni riquadro è vuota e costava come il pieno. Insieme
  tolgono il 30% al disegno dello scenario nei quadri 4 e 11; l'immagine cambia al massimo di 10 livelli su 255, solo nella foschia.
- Nel progetto serve `rendering/textures/vram_compression/import_etc2_astc=true` per i telefoni (atlanti e nuvole sono compressi).

## Rifare o cambiare gli scenari

Istruzioni in `tools/environments/LEGGIMI.md`. Prove: `godot --headless -s res://tests/environments/test_environments.gd`.
Fluidità su telefono e su scheda grafica vera: `[DA VERIFICARE]`, finora provato solo con il disegno via processore.

## Gli eventi a sorpresa
`scripts/environments/living/living_events*.gd` (`LivingEvents`): uno o due per volo, legati al posto. Il primo è previsto fra 8 e
25 secondi (slitta di qualche secondo se sotto non c'è il terreno adatto), il secondo dopo un intervallo; il momento cambia a ogni
volo, anche ripetendo lo stesso quadro. Si vedono e basta: stanno sotto aerei e colpi, hanno un caso loro e non toccano la partita.

| Posto | Eventi |
|---|---|
| coral_sea · cape_esperance | megattera che salta e sommergibile · riflettori col bengala e sommergibile |
| port_moresby · guadalcanal · rotten_skies · mutant_jungle | temporale con fulmini, stormo in fuga |
| midway · aleutians · santa_cruz | stormo e balena · balena e valanga · tromba marina e balena |
| toxic_bay · dead_fleet · ironbottom_sound | geyser e relitto che va a picco · relitto e temporale · riflettori e relitto |
| scrap_desert · ruined_city · machine_core | trombe di sabbia e crollo · crollo e stormo · archi elettrici e crollo |
| alien_shore · hive_world | varco che si apre, geyser di spore |
| volcano · glacier | eruzione e getti di vapore · valanga e stormo |
| moon · deep_space | meteore e modulo che si posa · stazione che passa e meteore |
| castle · eastern_solomons | fuochi e petali, gru in volo · Kraken che trascina giù un veliero, tromba marina |

- `living_events.gd` è il calendario (tabella `PLACES`); ogni evento è un nodo (`Base`, in `living_events_base.gd`): `start()` cerca il
  posto, `step()` muove, `_draw` disegna. Chi si muove per conto suo (navi, balena, temporale) ha un `drag`, così nei quadri veloci
  non esce subito dallo schermo.
- Il volume viene da: sprite resi in 3D (megattera, uccello, cratere: `tools/environments/blender/eventi.py`; scafi, massi e oggetti
  di scenario già del gioco), campi di particelle di `VfxStage`, gli shader `living_events_funnel` e `living_events_portal`.
- Un evento nuovo: una classe nel file della sua famiglia, una riga in `Kit.make` (e in `Kit.files` se carica immagini), il posto in
  `PLACES`. Per vederlo subito: `force_at = 2.0` e `force_kind`.
- Prova: `tests/collaudo/prova_vivi_eventi.gd` (`-- dettagli` per la tabella con i tempi).

## Le battaglie sullo sfondo
`scripts/environments/living/living_battle*.gd` (`LivingBattle`): sotto l'aereo c'è sempre una guerra, o una vita, in corso. Una regia
sceglie le scene di ogni posto (`living_battle_places.gd`) e le mette dove il terreno è adatto (mare, terra, aria bassa), in ordine diverso
a ogni volo. Si vedono e basta: stanno sotto aerei e colpi, hanno un caso loro e non toccano la partita; durante un boss non ne nascono.

| Posto | Che cosa succede sotto |
|---|---|
| coral_sea · midway · santa_cruz | squadre navali che si cannoneggiano, aerosiluranti; balene, batterie di costa, navi in fiamme secondo il posto |
| port_moresby · guadalcanal | artiglierie, carri, colonne di camion, incendi, bombardamenti, navi al largo |
| ironbottom_sound · cape_esperance · aleutians | scontri di notte con riflettori fra i relitti; flotta contro sommergibili e balene |
| toxic_bay · mutant_jungle · dead_fleet | mante e serpenti contro barche, meduse, mandrie di bestie, sciami, relitti |
| scrap_desert · ruined_city · machine_core | camminatori contro carri, combattimenti di strada, convogli di droni fra vapore e scintille |
| volcano · glacier · moon | eruzioni e colonne in fuga; mandrie e balene; meteore, camion e camminatori |
| alien_shore · hive_world · deep_space | mandrie aliene, creature contro macchine, flotte di navi aliene a raggi fra gli asteroidi |
| castle · eastern_solomons | assedio con trabucchi, torri e cortei; bordate fra velieri e Kraken |
| rotten_skies | zattere di superstiti assalite e motosiluranti che le soccorrono |

- Le misure: lontano vuol dire più piccolo e velato. Niente puntini gialli, arancio o bianchi che sembrino colpi nemici o monete.
- Un disegno nuovo di una scena deve stare nel pacco di quel capitolo (`platforms/web/pacchi.json`): la prova lo controlla. Quelli
  nostri in `assets/environments/living/` si rifanno con `tools/environments/vita.py` e arrivano col pacco `flight`.
- In qualità `LOW` le scene sono più rade; con «movimento ridotto» e «meno lampi» si calmano avvitamenti e bagliori.
- Prova: `tests/collaudo/prova_vivi_battaglie.gd` (`-- dettagli` per la tabella dei posti).
