# Sistema effetti visivi (VFX)

Il gioco dice **cosa** è successo, il sistema decide **come** si vede. È solo grafica: usa un generatore casuale
proprio e non tocca mai collisioni, punteggio, `Engine.time_scale` o la simulazione.

## Uso

`scripts/vfx/vfx.gd` va registrato come autoload `Vfx` in `project.godot`.

```gdscript
Vfx.bind($World/Ground, $World/Air, $World/Camera)   # mondo in unità logiche 360×640, camera con zoom 3
Vfx.play(&"explosion_fighter", enemy.global_position, 1.0, enemy.rotation, enemy.velocity)
Vfx.play(&"boss_death", boss.global_position, 1.0, 0.0, Vector2.ZERO, boss)   # gli scoppi inseguono il boss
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
| Suoni e vibrazione | segnale `Vfx.played(id, position, scale)` |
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

## Qualità e sicurezza

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Quantità di particelle | 40% | 70% | 100% | 130% |
| Fusione dei fotogrammi, scie dei detriti | no | sì | sì | sì |
| Onda d'urto a schermo | no | no | sì | sì |
| Luci dinamiche | 0 | 0 | 4 | 8 |
| Effetti ambientali | CPUParticles2D | GPU | GPU | GPU |

Se la scena è affollata gli effetti meno importanti si diradano da soli (`priority`). La scossa ha un tetto e torna sempre a zero;
lo scenario va disegnato almeno 20 unità oltre i bordi del campo, altrimenti durante la scossa si vede il vuoto. L'hit-stop è
limitato a 0,16 s per ogni secondo di tempo reale (più la riserva iniziale), i lampi a schermo a 3 al secondo.

### Texture su telefono

`flipbook_light.webp` è alto 9216 pixel solo come file: è importato come `Texture2DArray` a 6 strati, quindi la scheda grafica
riceve riquadri da 1536×1536 e il limite di 4096 o 8192 pixel dei telefoni non lo tocca. Non va importato come texture semplice.

I flipbook sono importati in formato compatto: circa 3 MB nel pacchetto, 75 MB nella memoria della scheda grafica, e funzionano
ovunque senza impostazioni. Per scendere a circa 19 MB con lo stesso aspetto servono
`rendering/textures/vram_compression/import_etc2_astc=true` in `project.godot` e, nell'importazione di `flipbook_light.webp`,
`compress/mode=2` con `compress/high_quality=true`. Il pacchetto cresce di circa 16 MB: conviene deciderlo con le esportazioni mobili.

### Costo misurato

Carico massimo del laboratorio (14 esplosioni al secondo più la battaglia), 1080×1920, renderer Compatibility, solo processore:

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Aggiornamento per fotogramma | 0,10 ms | 0,13 ms | 0,18 ms | 0,17 ms |
| Chiamate di disegno, scena compresa | 22 | 19 | 21 | 21 |
| Particelle insieme, massimo | 543 | 954 | 1299 | 1520 |

Il tempo della scheda grafica è `[DA VERIFICARE]` su un telefono vero: qui è stato provato solo un renderer software.

## Prove

```bash
godot --path . res://scenes/effects/vfx_lab.tscn                      # laboratorio: ogni effetto, battaglia, carico massimo
godot --headless --path . --fixed-fps 60 res://tests/vfx/test_vfx.tscn # prove automatiche
godot --path . res://tests/vfx/bench_vfx.tscn                         # misura del costo
```

Per rifare i flipbook: `python3 tools/vfx/bake_flipbooks.py sim` e poi `pack` (circa 15 minuti su 4 core).
