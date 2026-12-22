# Architettura

Tre strati, dal basso. Ogni strato conosce solo quelli sotto di sé.

1. **Regole** (`scripts/gameplay`, `ai`, `combat`, `campaign`): `Sim` e gli oggetti che contiene. Sono `RefCounted`, senza nodi, immagini o
   suoni: una partita intera gira senza schermo. Le funzioni di ogni sistema sono statiche e ricevono `Sim`.
2. **Regia** (`scripts/core`, `services`): `Game` avvia, mette in pausa e chiude le partite; `Profile` e `Settings` salvano.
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

A schermo nero, prima di ogni quadro, `GameView` fa leggere tutte le immagini che possono comparire (`SpriteLibrary.prepare`), libera i
fogli grandi che non servono più, prepara musica, allarme e brano del boss, e la prima volta disegna ogni effetto per far compilare gli
shader. `SpriteLibrary.late` elenca le immagini lette in volo: deve restare vuoto (lo stampa `prova_prestazioni`).

## Risultati del 22 dicembre 2026
- Tutte le 66 coppie pilota e quadro finiscono sul terreno vero. Partendo dal quadro con l'arma di base durano da 3 minuti (quadro 1) a
  10-14 (quadro 11), come nell'originale. Il pilota automatico non perde mai vite: la difficoltà vera [DA VERIFICARE] giocando.
- Calcolo per fotogramma, senza disegno: medio 1,1-1,6 ms con l'interfaccia, 99% sotto 5,5 ms, peggiore 7-11 ms. Fluidità su un telefono vero [DA VERIFICARE].
- Versione web: 67 MB per menu, hangar e quadro 1, poi 66 MB per gli altri quadri, scaricati mentre si gioca. Motore e dati sono compressi
  e li apre `platforms/web/shell.js` (serve `DecompressionStream`: su iPhone iOS 16.4 o dopo). Che cosa va nel secondo pacco lo dice
  `exclude_filter` dell'esportazione «Web»; lo aspetta `scripts/services/extra_pack.gd`. Provata in Chromium dietro il cancello PHP del
  sito con la sua CSP. Safari e telefono vero [DA VERIFICARE].

## Dove si cambia
| Cosa | Dove |
|---|---|
| Piloti e quadri | `data/pilots`, `data/stages` (rigenerati da `tools/dati/genera_dati.gd` solo se cambia l'originale) |
| Nemici: vita, punti, quadro d'esordio | `scripts/campaign/roster.gd`, `spawner.gd` |
| Curve di difficoltà | `scripts/campaign/campaign.gd` |
| Boss | `scripts/ai/bosses/` (una classe per tipo), danni in `scripts/combat/boss_fight.gd` |
| Quale effetto o suono per quale evento | `scripts/view/game_view.gd`, `game_audio.gd` |

## Scelte rispetto alle regole native di Godot
Le collisioni si calcolano nella simulazione (cerchi, qualche centinaio di confronti) e non con `Area2D`: così le partite sono ripetibili,
si provano senza schermo e pesano meno di un millesimo di secondo a fotogramma. I proiettili si disegnano in un colpo solo (`VfxTracers`).

## Inventario della migrazione
Riferimento: `../aurora-squadron/src` (resta finché la versione Godot non è approvata).

- **Identici** (verificato da `prova_confronto_js.gd`): i copioni degli 11 quadri, 1499 comparse con punto e seme.
- **Portati e provati**: 6 piloti, armi a 5 livelli, missili, bomba, scudo, monete, combo, 4 boss, punteggi, ripresa dal quadro raggiunto.
- **Cambiati di proposito**: addestramento interattivo a passi al posto della scritta; su «isole», se nel punto non c'è terra, arriva una
  barca invece di niente; i mezzi si fermano dove la strada finisce; corazza dei piloti in numeri interi; i boss navali arrivano in mare aperto.
- **Non portati perché inutilizzati** nel gioco originale: boss di fantasia del vecchio tema (scorpion, thunder, kraken, serpent, hive, glacier,
  leviathan, citadel), tetti di città, barche di fiume, mimetiche variabili.
