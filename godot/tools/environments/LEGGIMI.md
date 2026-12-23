# Fabbrica degli scenari

Servono Python 3 con `numpy scipy numba pillow bpy` (Blender 5.3 come modulo) e una cartella di lavoro: `export SCENARI=~/scenari`.

| Passo | Comando | Risultato |
|---|---|---|
| 1. Texture CC0 | `python3 polyhaven.py tex aerial_beach_02 coast_sand_01 rocky_terrain_02 grass_ground aerial_rocks_02 aerial_rocks_04 mossy_rock dirt_aerial_02 dirt_aerial_03 brown_mud_leaves_01 coral_gravel snow_field_aerial burned_ground_01 rock_boulder_cracked mud_cracked_dry_03 concrete_debris aerial_asphalt_01 red_mud_stones` | `$SCENARI/ph` |
| 2. Oggetti | `python3 blender/natura.py`, `python3 blender/uomo.py`, `python3 blender/mare.py` (relitti e detriti), `python3 blender/mondi.py [nome ...]` (oggetti dei mondi inventati), `python3 blender/giappone.py [nome ...]` (il castello), `python3 blender/eventi.py [cartella] [balena|uccello|cratere]` (sprite degli eventi a sorpresa, finiscono in `assets/environments/events`) | `$SCENARI/out` |
| 3. Suoli, acqua, nuvole, strade | `python3 textures.py $SCENARI/ph $SCENARI/out` | `assets/environments/ground`, `sky` |
| 4. Atlante | `python3 atlas.py $SCENARI/out` | `assets/environments/props`; con uno o più nomi di `MONDI` (`python3 atlas.py $SCENARI/out mutation`) rifà i loro atlanti in `props/<nome>` |
| 5. Mappe | `python3 build_levels.py [id ...]` (circa 20 secondi l'una; per i mondi inventati `RIGHE=2048`, 5 secondi, e lo mette da solo) | `assets/environments/levels` |
| 6. Colori e tempo | `python3 themes.py` | `resources/environments/*.tres` |
| 7. Importazione | istruzioni in testa a `imports.py` | file `.import` |

Per cambiare un livello bastano il passo 5 e la sua ricetta in `levels.py`: isole, coste, fiumi, basi, strade e villaggi sono righe di testo.
`preview.py <id>` mostra la mappa senza aprire Godot. I passi 1 e 2 servono solo per oggetti o suoli nuovi: se cambia l'ordine degli oggetti
nell'atlante (passo 4) vanno rifatte tutte le mappe. `atlas.py` lascia fuori le rotazioni che nessun livello usa (`SCARTA`): se una ricetta ne chiede
una, `build_levels.py` si ferma con il suo nome.

I **mondi inventati** sono le ricette in fondo a `levels.py` (`MONDI`), con mappa corta e cucita: vedi «I mondi inventati» in `docs/SCENARI.md`.
Dopo `atlas.py <nome>` vanno rifatte solo le mappe che usano quell'atlante (`ATLANTI`).
