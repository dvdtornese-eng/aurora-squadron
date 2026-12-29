# Sistema effetti visivi (VFX)

Il gioco dice **cosa** è successo, il sistema decide **come** si vede. È solo grafica: usa un generatore casuale
proprio e non tocca mai collisioni, punteggio, `Engine.time_scale` o la simulazione.

## Uso

`scripts/vfx/vfx.gd` va registrato come autoload `Vfx` in `project.godot`.

```gdscript
Vfx.bind($World/Ground, $World/Air, $World/Camera)   # mondo in unità logiche 360×640, camera con zoom 3
Vfx.play(&"explosion_fighter", enemy.global_position, 1.0, enemy.rotation, enemy.velocity)
Vfx.play(&"boss_death", punto, 1.0, 0.0, Vector2.ZERO, nodo)   # gli scoppi inseguono il nodo; il finale è già explosion_boss
var smoke := Vfx.attach(&"smoke_heavy", enemy, Vector2(6, 0))                  # si ferma da solo se il nemico sparisce
smoke.intensity = 0.5 ; smoke.stop()
Vfx.hit_flash(enemy_sprite)          # lo sprite deve usare shaders/vfx/sprite_fx.gdshader
Vfx.ambient(&"storm")                # rain, storm, ash, embers, spray, dust; &"" per spegnere
Vfx.clear()                          # a ogni cambio livello e al ritorno al menu: azzera anche l'orologio interno
```

**Angoli.** In `play` e `attach` 0 vuol dire «verso l'alto dello schermo» (il muso di un aereo che sale), in senso orario.
Un angolo ricavato da `atan2(vy, vx)` va quindi aumentato di `PI / 2`; un impatto che schizza verso chi ha sparato dal basso
usa `PI`. Gli effetti agganciati seguono la rotazione del nodo.

| Cosa serve | Chiamata |
|---|---|
| Tempo di gioco con hit-stop | moltiplicare il proprio delta per `Vfx.time_scale` |
| Scenario che scorre con camera ferma | `Vfx.set_world_motion(velocità_terreno, velocità_aria)`; inutile se si muove la camera |
| Suoni | segnale `Vfx.played(id, position, scale)` |
| Mondo già in pixel invece che in unità logiche | quarto argomento di `bind`: pixel per unità logica |
| Luce dello scenario su fumo e polvere | `Vfx.set_lighting(sole, ambiente)` |
| Qualità e accessibilità | `Vfx.set_quality(Vfx.Quality.LOW…ULTRA)`, `Vfx.set_reduced_motion(true)` |
| Effetti singoli | `Vfx.shake()`, `Vfx.flash()`, `Vfx.hit_stop()`, `Vfx.shockwave()` |

Proiettili, tutti in una chiamata di disegno. Posizioni e collisioni restano del gioco:

```gdscript
var style := Vfx.tracers.style(&"enemy")     # una volta sola; anche player, player_heavy, ally, enemy_fast, boss
Vfx.tracers.begin()
for b in bullets: Vfx.tracers.add(b.position, b.velocity, style)      # poi, facoltativi: grandezza e strada già fatta
Vfx.tracers.commit(time)
```

La strada già fatta accorcia la scia dei colpi appena sparati, che altrimenti attraverserebbe l'aereo. In uno stile
`richness` porta dal colpo normale (0) a quello potenziato (1): linea più grossa, alone più forte, schegge lungo la coda.

**Effetti** — aria: `explosion_small`, `explosion_fighter`, `explosion_bomber`, `explosion_player`, `explosion_bomb`,
`explosion_boss`, `boss_death` (catena di 2,6 s con finale), `flak_burst`. Terra e mare: `explosion_ground`,
`explosion_ground_small`, `explosion_ship`, `splash_large`. Impatti: `impact_metal`, `impact_heavy`, `impact_ground`,
`impact_water`, `impact_shield`. Altro: `muzzle_flash`, `muzzle_flash_heavy`, `smoke_puff`, `pickup`.
**Continui** — `smoke_light`, `smoke_heavy`, `fire`, `rocket_trail`, `vapor`, `exhaust`; per gli aerei colpiti `engine_smoke` e
`engine_fire`, che escono all'indietro dal motore. Le scie delle navi le disegna il gioco (`scripts/view/ship_wake.gd`).

## Com'è fatto

- **Campi** (`VfxField`): ogni tipo di particella è un solo `MultiMeshInstance2D` con capacità fissa. La CPU scrive la
  particella quando nasce, poi posizione, età e colore li calcola lo shader. È il pooling: nessun nodo nasce o muore
  durante il gioco, e 5 o 50 esplosioni costano le stesse chiamate di disegno. Da vuoto un campo non disegna nulla.
  Quando disegna, il numero di pezzi è sempre la capacità intera: su iPhone e Mac ogni numero nuovo fa preparare di nuovo lo shader, cioè uno scatto.
- **Livelli** (`VfxStage`): una pila di sei campi nel livello terra e una nel livello aria. Restano sempre davanti ai nodi
  che il gioco aggiunge dopo. I proiettili hanno `z_index` 2; monete, bonus e aereo del giocatore `z_index` 1, così il fumo
  non li nasconde mai.
- **Nastri** (`ribbon_*` in `VfxEmitterPreset`): una linea continua per ciò che corre veloce. Con le sole particelle la scia di un
  razzo si spezza in perline. `ribbon_tail` dice se si assottiglia o si apre, `ribbon_shader` come è disegnata.
- **Ricette** (`resources/vfx/presets/*.tres`): si modificano dall'Inspector, senza codice. Una ricetta nuova va aggiunta a
  `resources/vfx/library.tres`.
- **Fuoco, fumo, polvere, acqua**: flipbook volumetrici ricavati da una simulazione di fluidi 3D (`tools/vfx/bake_flipbooks.py`).
  Contengono dati di luce, non colori: lo shader li illumina con il sole dello scenario e fonde i fotogrammi con i
  vettori di moto. Il materiale è tutto originale, senza licenze di terzi.
- **Schermo** (`VfxScreen`): onda d'urto e lampo, sopra il mondo e sotto l'HUD, accesi solo mentre servono.

### Perché non un GPUParticles2D per ogni esplosione

`GPUParticles2D` e `CPUParticles2D` sono usati per gli effetti ambientali, dove servono molte particelle continue con
turbolenza. Per gli scoppi ogni emettitore sarebbe un nodo con il suo calcolo e la sua chiamata di disegno, e
`emit_particle()`, che permetterebbe di condividerne uno, non funziona nel renderer Compatibility (web e telefoni vecchi).
I campi danno lo stesso risultato su tutti e tre i renderer.

## Armi raccolte, mosse speciali e colpi

La partita sta in `scripts/combat/` (`docs/ARMI.md`); qui c'è solo ciò che si vede. La vista legge `Sim` e i suoi segnali e non scrive mai.

| Cosa | Dove |
|---|---|
| Casse d'armi col paracadute (lettera e colore di ogni arma), razzo pesante | `assets/effects/armory/`, `scripts/view/items_layer.gd` |
| SOLAR LASER, DRAGON FLAME, gregari, lampi di volata | `scripts/view/arsenal_view.gd`, `shaders/view/beam.gdshader`, `flame_jet.gdshader` |
| Fulmini di TESLA e tempesta | `scripts/view/bolts_layer.gd` |
| Le nove mosse nuove (scorta, tagli, drago, onde, buco nero, razzi, ghiaccio, trombe d'aria, petali) | `scripts/view/wonders_view.gd`, `shaders/view/cyclone.gdshader`, `tide.gdshader`, `rift.gdshader`; pezzi in `assets/effects/armory/` |
| Le prime sei mosse speciali | `scripts/view/specials_view.gd`, `shaders/view/time_veil.gdshader`, `nova_ring.gdshader` (`beam` con `column` per `lance`) |
| Titolo della mossa col volto del pilota | `scripts/ui/hud/hud_banner.gd`, `assets/effects/faces/` |
| Tempo rimasto dell'arma, sotto l'aereo | `scripts/view/bars_layer.gd` |
| Abbattimento di un mezzo medio o grosso | `GameView._kill_punch`: `kill_medium` (da 5 punti vita) e `kill_heavy` (da 16, bombardieri e navi; l'unico col fermo immagine) |

Ricette nuove: `thunder_burst`, `kill_medium`, `kill_heavy`, `laser_burn`, `tesla_hit`, `lance_mote`, `nova_core`; continue `dragon_flame` e `thunder_trail`.

- Le immagini stanno sotto `assets/effects/`, quindi arrivano col pacco «flight» e non pesano sul primo.
- Gli shader nuovi sono in `ShaderWarmup`: se se ne aggiunge uno va messo lì.
- Con «flash ridotti» la tempesta non schiarisce, il velo di `chrono` non pulsa e la barra dell'arma non lampeggia; con «movimento ridotto»
  il titolo non scivola e gli anelli stanno fermi; in qualità bassa il raggio perde la grana e i fulmini hanno meno rami.
- Per rifare le casse: `python strumenti/bestiario/cuoci.py armi`, poi `python strumenti/bestiario/rilievo.py armi`.

## Qualità e sicurezza

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Quantità di particelle | 40% | 70% | 100% | 130% |
| Fusione dei fotogrammi, scie dei detriti | no | sì | sì | sì |
| Onda d'urto a schermo | no | no | sì | sì |
| Luci dinamiche | 0 | 0 | 4 | 8 |
| Effetti ambientali | CPUParticles2D | GPU | GPU | GPU |
| Raggio degli aloni | 65% | 82% | 100% | 100% |
| Durata dei segni al suolo | 50% | 75% | 100% | 100% |

Se la scena è affollata gli effetti meno importanti si diradano da soli (`priority`). La scossa ha un tetto e torna sempre a zero;
lo scenario va disegnato almeno 20 unità oltre i bordi del campo, altrimenti durante la scossa si vede il vuoto. L'hit-stop è
limitato a 0,16 s per ogni secondo di tempo reale (più la riserva iniziale), i lampi a schermo a 3 al secondo.

### Pixel disegnati

Su telefono il costo maggiore è il riempimento, quindi ogni campo disegna una forma aderente e non un quadrato:

- **flipbook**: ottagono per fotogramma attorno alla nube (`scripts/vfx/vfx_flipbook_bounds.gd`). Va rigenerato se cambiano
  le texture: lo fa `bake_flipbooks.py pack`, oppure da solo `python3 tools/vfx/bake_flipbooks.py bounds`. Una prova
  controlla che il poligono non tagli la nube.
- **lampi**: ottagono; l'alone si stringe man mano che si spegne. **Anelli**: corona senza il centro vuoto. **Segni**: disco.
- **onda a schermo**: il rettangolo copre solo gli anelli accesi.

`tests/vfx/overdraw_vfx.tscn` misura l'area disegnata per effetto e qualità, in schermi × secondo, e vale su ogni computer:

```bash
xvfb-run -a godot --path . --resolution 270x480 res://tests/vfx/overdraw_vfx.tscn
```

### Texture su telefono

`flipbook_light.webp` contiene 6 sequenze da 36 fotogrammi di 128 pixel. È importato come `Texture2DArray` a 6 strati di 768×768 con
compressione Basis Universal: un solo file per tutte le piattaforme, che all'apertura diventa ASTC, ETC2, BC7 o DXT5 secondo la scheda
grafica. Pesa 1,5 MB da scaricare e 4,7 MB in memoria video. Non va importato come texture semplice.

Con fotogrammi da 256 pixel senza compressione erano 4,1 MB e 75 MB, e a grandezza di gioco la differenza non si nota (39 dB sul fumo, 32 sul
fuoco). `bake_flipbooks.py` rende i fotogrammi un poco più nitidi per compensare la lettura bilineare della scheda grafica.

### Costo misurato

Carico massimo del laboratorio (14 esplosioni al secondo più la battaglia), 1080×1920, renderer Compatibility, solo processore:

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Aggiornamento per fotogramma | 0,10 ms | 0,13 ms | 0,18 ms | 0,17 ms |
| Chiamate di disegno, scena compresa | 22 | 19 | 21 | 21 |
| Particelle insieme, massimo | 543 | 954 | 1299 | 1520 |

## Prove

```bash
godot --path . res://scenes/effects/vfx_lab.tscn                      # laboratorio: ogni effetto, battaglia, carico massimo
godot --headless --path . --fixed-fps 60 res://tests/vfx/test_vfx.tscn # prove automatiche
godot --path . res://tests/vfx/bench_vfx.tscn                         # misura del costo
godot --path . --resolution 270x480 res://tests/vfx/overdraw_vfx.tscn  # area disegnata per effetto
```

Per rifare i flipbook: `python3 tools/vfx/bake_flipbooks.py sim` e poi `pack` (circa 15 minuti su 4 core).

## Lo spettacolo dei boss

Sta tutto in `scripts/view/boss_show.gd` (entrata, ruggito, cambio di fase, speciale, fine), che ascolta i segnali della simulazione e non
cambia nessuna regola del gioco. Le parti:

- `boss_hazards.gd`: bombe in volo con ombra e mirino (raggio = area che fa danno), fronti e muri d'acqua, polvere, energia o veleno con il
  varco segnato, corsia trasparente durante il preavviso.
- `boss_chunks.gd`: pezzi di corazza che si staccano, con spessore, ombra e fumo.
- `boss_art.gd` e `boss_batch.gd`: le texture calcolate a schermo nero (nessun file nuovo) e il disegno a gruppi. I colori di ogni boss
  stanno in `BossArt.THEMES`.
- `scripts/ui/hud/hud_boss.gd`: i cartelli col nome, "ARMOR BROKEN", "ENRAGED", lo speciale e "DESTROYED".

Con `reduced_flashes` e `reduced_motion` si spengono lampi e scosse. Un modo di disegno nuovo va aggiunto anche a
`scripts/view/shader_warmup.gd` (`_forms`), o lo shader si compila a metà combattimento.
