# Aurora Squadron 2D, Godot 4.8

Sparatutto verticale, rigorosamente 2D, GDScript tipizzato. Testi del gioco in inglese, commenti e documenti in italiano.
Prima di lavorare: `docs/ARCHITETTURA.md`; poi, secondo la parte, `docs/VFX.md`, `AUDIO.md`, `SCENARI.md`, `INTERFACCIA.md`, `CONTRATTO-ASSET.md`.

## Avvio
- Godot 4.8 stable. Editor: apri `project.godot`. Da terminale: `godot --path .`; la prima volta `godot --headless --path . --import`.
- Renderer Compatibility su ogni piattaforma. Scena principale `scenes/boot/main.tscn`.
- Esportare: `godot --headless --path . --export-release <Web|Windows|macOS|Linux|Android|iOS> <file>` (profili in `export_presets.cfg`,
  modelli di esportazione 4.8 installati). Firme e chiavi stanno fuori dal repository. Requisiti dei negozi: `docs/PIATTAFORME.md`.
- La versione web è a un solo thread: non richiede intestazioni speciali sul server.

## Quando qualcosa si rompe
Riproduci con una prova, trova la causa, correggi il minimo, rilancia solo la prova fallita, poi le altre. Mai togliere una prova per farla passare.
- Classe nuova «not found»: manca `--import`. Autoload «not found» negli script `--script`: caricare la scena con `load()` dentro `_initialize`.
- Negli shader mai `pow()` con base negativa né `smoothstep` con estremi invertiti: su alcune schede grafiche il risultato è indefinito.
- Nessuna immagine oltre 4096 pixel di lato.

## Verifica (tutte con `godot --headless --path . --script …`, si possono lanciare insieme)
| Prova | Controlla |
|---|---|
| `res://tests/prova_partita.gd` (con `--fixed-fps 60`) | percorso completo: addestramento, pausa, boss, sconfitta, ripresa, vittoria, salvataggi |
| `res://tests/prova_simulazione.gd -- <pilota> <quadro>` | il quadro si gioca fino in fondo sul terreno vero; partite ripetibili |
| `res://tests/prova_confronto_js.gd` | copioni identici all'originale |
| `res://tests/prova_prestazioni.gd -- quadro=11` (con `--fixed-fps 60`) | tempo di calcolo per fotogramma |
| `res://tests/ui/prova_interfaccia.gd` (con `--fixed-fps 60`) | ogni schermata su sei formati, frecce e controller, tasto indietro, più dita |
| `res://tests/environments/…`, `vfx/…`, `audio/…` | scenari, effetti, suoni (vedi i rispettivi documenti) |
| `res://tests/prova_visiva.gd` (con `xvfb-run`, senza `--headless`) | immagini da guardare |

«Funziona» vuol dire provato nel gioco avviato. La fluidità si dichiara solo dopo una misura su un dispositivo vero.
- Proprietà `@export` di tipo `Packed...Array`: valore iniziale `:= PackedFloat32Array()`, mai `= []`, altrimenti nelle versioni
  esportate i valori delle risorse si perdono (`tools/esporta_web.sh` lo controlla).
- Immagini nuove dei quadri dal 2 in poi, pesanti: aggiungerle a `exclude_filter` dell'esportazione «Web», così non rallentano l'avvio.
