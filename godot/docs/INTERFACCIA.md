# Interfaccia

Menu, campagna, hangar, impostazioni, crediti, record, pausa, rapporto di fine missione e HUD. Legge `Sim`, `Game`, `Profile` e `Settings`; non cambia mai le
regole: avvisa con i segnali di `GameUI` e `scripts/core/main.gd` li collega a `Game`.

## Dove sta
| Cosa | File |
|---|---|
| Pila delle schermate, tasto indietro, dispositivo in uso, area sicura | `scripts/ui/game_ui.gd`, `scenes/menus/interface.tscn` |
| Base di ogni schermata | `scripts/ui/ui_screen.gd` |
| Schermate | `scripts/ui/*_screen.gd`, `main_menu.gd`, scene in `scenes/menus/` |
| Colori, caratteri, tema, testo disegnato | `scripts/ui/ui_style.gd` |
| Sfondi che si muovono, aereo del menu, aereo dell'hangar, carta | `backdrop.gd`, `flight_view.gd`, `aircraft_spin.gd`, `chart_view.gd` |
| HUD | `scenes/hud/hud.tscn`, `scripts/ui/hud/` |

## Segnali e metodi di `GameUI`
`play_requested(quadro, pilota)`, `continue_requested`, `training_requested`, `tutorial_skipped`, `retry_requested`, `pause_requested`,
`resume_requested`, `menu_requested`, `bomb_pressed`, `missiles_pressed`. Metodi: `bind_sim`, `show_menu`, `show_hud`, `show_pause`,
`show_game_over(run)`, `show_victory(run)`; dalle schermate `open(id, dati)` e `back()`.

## Aggiungere una schermata
1. Una classe che estende `UiScreen`: i nodi nascono in `build()`, si mettono a posto in `arrange()`, che si ripete a ogni cambio di misura.
2. Una scena in `scenes/menus/` e una voce in `GameUI.SCREENS`.
3. `first_focus()` torna il pulsante da cui parte chi usa tastiera o controller. I vicini li calcola `UiScreen` da solo.
4. Una voce in `SCREENS` di `tests/ui/prova_interfaccia.gd`.

## Regole
- Misura di progetto 1080×1920, che si allarga: telefono 1080×2400, iPad 1440×1920 e 2560×1920, monitor 3413×1920. `wide` sceglie
  l'impaginazione larga, `big` ingrandisce i riquadri sui monitor (`place_big`, `tall`), `area` esclude tacche e barre di sistema.
- Le etichette non vanno a capo da sole: il testo lungo si scrive con `write()`, che lo spezza prima. L'a capo automatico di Godot dà altezze sbagliate.
- Pulsanti di almeno 120 unità di lato: 43 punti su un telefono largo 390, quanto serve a un dito.
- In volo le scritte che crescono tengono fisso il corpo e usano `draw_set_transform`: ogni corpo nuovo fa ridisegnare il carattere e può dare uno scatto.
- Le schermate si liberano quando si chiudono: le illustrazioni grandi non restano in memoria. La carta tiene un foglio alla volta.
- Con «Reduce motion» niente entra, ondeggia o luccica; con «Reduce flashes» niente lampeggia.
- Una risorsa nuova con attribuzione obbligatoria va scritta anche in `credits_screen.gd`, oltre che in `CREDITI.md`.
- Illustrazioni in `assets/ui/art` e `map`: importazione con perdita, qualità 0,92 (`compress/mode=1`). Caratteri e lamiere senza perdita.
- Un mare nuovo negli sfondi va descritto in `Backdrop.WATER`, con le navi fuori dalla fascia.

## Rifare le immagini
| Immagini | Strumento |
|---|---|
| Lamiere, pulsanti, ghiere, carta (`kit/`) | `python3 strumenti/arte/ui_metallo.py` (numpy, Pillow) |
| Ritratti e sfondi (`art/`) | `strumenti/arte/ui_illustrazioni.py` (FLUX.2 klein 4B in locale) |
| Aerei in volo (`art/flight/`) | `strumenti/sprite/volo.py` (Blender, circa due minuti l'uno) |
| Carta nautica (`map/`) | `strumenti/arte/ui_carta.py` (scarica rilievi e coste) |

## Prove
```bash
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/ui/prova_interfaccia.gd
xvfb-run -a godot --path . --script res://tests/ui/foto_schermate.gd -- viste=main,hangar misura=1080x1920 cartella=/tmp/foto
```
La prima controlla tutto da sola; `misure=1080x2400 comandi=0` ne fa una parte. La seconda scatta le immagini da guardare (l'elenco delle viste è in testa al file).

[DA VERIFICARE] su dispositivi veri: tacche e barre di sistema, leggibilità al sole, controller collegato a un telefono.
