# Aurora Squadron 2D, Godot 4.8

Sparatutto verticale, rigorosamente 2D, GDScript tipizzato. Testi del gioco in inglese, commenti e documenti in italiano.
Prima di lavorare: `docs/ARCHITETTURA.md`; poi, secondo la parte, `docs/PILOTI.md`, `CAMPAGNA.md`, `VFX.md`, `AUDIO.md`, `SCENARI.md`, `INTERFACCIA.md`, `ZOMBIE.md` (modalità a ondate), `SORTITE.md` (voli brevi), `DUE_GIOCATORI.md` (un amico col suo telefono), `DUO.md` (le dieci partite per due), `ARMI.md` (armi raccolte e mosse speciali), `POTERI.md` (il potere di ogni aereo, i gradi e il negozio), `OFFICINA.md` (personalizzazione), `SALVATAGGI.md` (progressi in comune fra i dispositivi), `ETA.md` (il limite dei 13 anni), `LIBRERIE.md` (componenti di altri e dati), `CONTRATTO-ASSET.md`.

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

## Regole dell'audio e dei volti, da non aggirare
- I rumori continui della partita li decide solo `GameAudio._process` (si vola o no): una schermata nuova non deve spegnerli a mano.
  I cicli in pausa si fermano e ripartono, mai `stream_paused`: nel browser è una velocità zero e non tutti smettono di suonare.
- Sul web l'audio si prova sull'esportazione (`tests/web/prova_suono.cjs`): le prove senza browser non sentono niente.
- Un ritratto a bocca aperta cambia solo nelle zone `moves` di `Speaker.CAST`: un volto ridipinto intero, alternato, sembra finto.

## Regole dei comandi, da non aggirare
- L'aereo sta con la mano: le velocità sono in cima a `scripts/gameplay/player.gd`, i tempi massimi in `tests/ui/prova_comandi.gd`. Non si allungano.
- Levetta e tasti devono essere precisi e veloci insieme: un colpetto sposta l'aereo di meno di un nemico, tenendo premuto si attraversa lo schermo in
  poco più di mezzo secondo, e abbassare la sensibilità rende più fini senza togliere la velocità piena. Le misure sono in `prova_comandi.gd`.
- `Settings.sensitivity` vale per ogni comando e la applica solo `PlayerInput`. Un'impostazione nuova nasce con la sua misura in `PROBES` di
  `tests/ui/prova_impostazioni.gd`: se non cambia niente nel gioco non va mostrata.

## Regole dei salvataggi, da non aggirare
- Un campo nuovo in `Profile.snapshot()` vuole la sua regola in `SaveMerge.RULES`: dice come si uniscono due dispositivi. `VERSION` cresce se cambia
  il significato di un campo che c'è già, e `Profile._fill()` porta avanti quelli vecchi.
- I progressi arrivati dall'account entrano solo dal menu principale (`CloudSave.can_adopt`): mai in volo né sotto a una schermata che li mostra.

## Verifica (tutte con `godot --headless --path . --script …`, si possono lanciare insieme)
| Prova | Controlla |
|---|---|
| `res://tests/prova_partita.gd` (con `--fixed-fps 60`) | percorso completo: addestramento, pausa, boss, sconfitta, ripresa, vittoria, salvataggi |
| `res://tests/prova_simulazione.gd -- <pilota> <quadro>` | il quadro si gioca fino in fondo sul terreno vero; partite ripetibili |
| `res://tests/collaudo/prova_campagna.gd` | capitoli, bonus, attori e salvataggi (pochi secondi) |
| `res://tests/prova_piloti.gd` | ogni pilota: scheda, immagini, bandiera, arma, abilità (pochi secondi) |
| `res://tests/collaudo/prova_ondate.gd` | modalità zombie: ondate, premi, marea, primato (pochi secondi); `-- misura=6` per la difficoltà |
| `res://tests/collaudo/prova_sortite.gd` | campagna, 50 quadri: tutto aperto finché il gioco è in prova (`game/everything_open`), tipi e luci diversi, ordini raggiungibili, svolte, asso, stelle, difficoltà che sale piano e si adatta, salvataggi, capitoli intatti; `-- passo=1` li vola tutti |
| `res://tests/collaudo/prova_ritmo.gd` | il cielo non resta mai vuoto più di 4,5 secondi e nessun nemico cade dietro la striscia dei punti (un minuto); `-- voli=11,41` o `-- passo=1` per tutti |
| `res://tests/collaudo/prova_scorte.gd` | bombe, missili e scudi contati, tensione che sale e scende, corredo che pesa sulla difficoltà (pochi secondi, `docs/SORTITE.md`) |
| `tools/tara_voli.py <copia> tratti\|taglio\|misura\|campagna` | tara e misura la difficoltà della campagna con giocatori simulati (`docs/SORTITE.md`) |
| `res://tests/collaudo/prova_fuoco.gd` | fuoco nemico: puntini rossi sempre in maggioranza, una forma nuova alla volta, mai troppe insieme, colpi che svaniscono senza ferire, mine, raggi con l'avviso (pochi secondi, `docs/NEMICI.md`) |
| `res://tests/prova_arsenale.gd` | armi raccolte e mosse speciali: premi della campagna, casse, danni, durata, carica (pochi secondi, `docs/ARMI.md`) |
| `res://tests/prova_poteri.gd` | quindici aerei, quindici poteri diversi: ognuno dei sette gradi cambia qualcosa, danni nella forbice, negozio a esperienza, salvataggi (pochi secondi, `docs/POTERI.md`) |
| `res://tests/prova_negozi.gd` | versione dei negozi: chiusa per chi comincia, chi giocava non perde niente, il sito resta aperto (pochi secondi, `docs/PIATTAFORME.md`) |
| `res://tests/prova_progressione.gd` | campagna in crescendo: nemici al minuto, un nemico nuovo alla volta, primo quadro facile (30 secondi) |
| `res://tests/prova_officina.gd` | officina: aerei da aprire, grado, allestimento, mappe di vernice, salvataggi (pochi secondi) |
| `res://tests/prova_potenziamenti.gd` | monete e potenziamenti dell'hangar: prezzi, grado della stella richiesto, effetti in volo, borsellino, salvataggi (pochi secondi) |
| `res://tests/prova_prestazioni.gd -- quadro=11` (con `--fixed-fps 60`) | tempo di calcolo per fotogramma |
| `res://tests/ui/prova_interfaccia.gd` (con `--fixed-fps 60`) | ogni schermata su sei formati e sul telefono in orizzontale, frecce e controller, tasto indietro, più dita; cambiando comando niente si sposta e i segni dei tasti stanno nello schermo; invito al secondo giocatore |
| `res://tests/ui/prova_eta.gd` | vietato ai minori di 13 anni: ogni risposta di Apple, il blocco, la domanda del gioco, che cosa si salva (pochi secondi, `docs/ETA.md`) |
| `res://tests/collaudo/prova_missioni.gd` | scorta e difesa: rotta, durata, siluri, esito, premio; `-- misura=5` per regolare le ondate |
| `res://tests/ui/prova_scene.gd` | le scene fra i luoghi: una per luogo, brevi, leggibili su cinque schermi, saltabili sempre, viste una volta e poi si vola (30 secondi) |
| `res://tests/ui/prova_voci.gd` | i personaggi che parlano: battute brevi, non in ogni quadro, una alla volta, senza coprire niente; parlando si muove solo la bocca, al passo di una voce (30 secondi) |
| `res://tests/audio/prova_motore.gd` (con `--audio-driver Dummy`) | il motore del giocatore sull'altoparlante di un telefono: non più forte degli altri rumori continui, senza raschio (pochi secondi) |
| `res://tests/audio/prova_silenzio.gd` (con `--audio-driver Dummy`) | motore, mare, nemici e allarme si sentono solo mentre si vola: mai in pausa, nella storia, nei caricamenti, sul rapporto (un minuto) |
| `node tests/web/prova_suono.cjs <cartella esportata>` (Playwright) | nel browser il suono esce davvero, nel menu e in volo; la pagina suona anche con l'iPhone in silenzioso, e col gioco muto no; a pagina nascosta tace (due minuti) |
| `node tests/web/prova_aggiornamento.cjs <cartella esportata>` (Playwright) | un telefono con la versione di prima prende da solo quella nuova, mai in volo, senza girare in tondo e senza perdere i salvataggi (due minuti) |
| `python3 tests/platforms/controlla_rete.py` (si lancia da solo) | il gioco installato non chiama nessuno in rete (il secondo telefono si collega a lui) e non usa permessi o estensioni: lo promettono la schermata PRIVACY e la scheda dello store (`docs/LIBRERIE.md`, un attimo) |
| `python3 tests/platforms/controlla_differenze.py` (si lancia da solo) | computer e telefono hanno lo stesso gioco: ogni differenza nel codice è spiegata in `docs/PIATTAFORME.md` (un attimo) |
| `res://tests/collaudo/prova_due.gd` | secondo giocatore: entra, vola, spara, ha le sue vite, esce (`docs/DUE_GIOCATORI.md`) |
| `res://tests/prova_rete.gd` | secondo telefono nell'app, senza sito: porte chiuse finché non si invita, QR, pagina, codice sbagliato, righe storte, rientro, uscita (dieci secondi, `docs/DUE_GIOCATORI.md`) |
| `node tests/web/prova_rete.cjs <copia del progetto>` (Playwright, con `GODOT`) | la stessa cosa con un browser vero al posto del secondo telefono, senza niente da fuori (mezzo minuto) |
| `res://tests/collaudo/prova_duo.gd` | le dieci partite per due: ogni regola, cadute e salvataggi, medaglie (pochi secondi, `docs/DUO.md`); `-- misura=4 abile=1` per la difficoltà |
| `res://tests/collaudo/prova_volume.gd` | niente sprite piatti: misura del volume di nemici, pezzi, zombie, prigioniero, mezzi, navi e massi (un secondo) |
| `res://tests/collaudo/prova_prigionieri.gd` | gabbie: dove stanno, si liberano restando vicini, punti, mai nelle missioni (pochi secondi) |
| `res://tests/prova_salvataggi.gd` | due dispositivi con lo stesso accesso: niente si perde e niente si conta due volte, anche senza rete, in volo, azzerando, con due persone (15 secondi) |
| `res://tests/prova_icloud.gd` | la stessa cosa con iCloud: senza rete, telefono nuovo, backup, tre dispositivi, azzeramento (pochi secondi, `docs/SALVATAGGI.md`) |
| `node tests/web/prova_progressi.cjs <cartella esportata>` (Playwright) | nel browser vero le monete fatte sul computer arrivano sull'iPhone e viceversa (un minuto); con l'indirizzo di una copia locale di tornil prova anche il sito |
| `res://tests/ui/prova_comandi.gd` (con `--fixed-fps 60`) | l'aereo segue levetta, tasti, mouse e dito: secondi da un bordo all'altro, ritardo, sensibilità su ognuno (mezzo minuto) |
| `res://tests/ui/prova_impostazioni.gd` (con `--fixed-fps 60`) | ogni riga delle impostazioni ha un effetto misurato in volo e resta salvata; una riga nuova senza misura la fa fallire (mezzo minuto) |
| `res://tests/ui/prova_vibrazione.gd` | chi vibra, telefono o controller, quando e quanto |
| `res://tests/collaudo/prova_boss.gd` | ogni boss cade con ogni pilota e ogni arma, avvisa prima di colpire, si muove, sta sul suo disegno |
| `res://tests/collaudo/prova_specie.gd` | i nemici nuovi: niente sagome ferme in aria, niente salti, colpi vicini a quelli della parte |
| `res://tests/audio/prova_versi.gd` (con `--audio-driver Dummy`) | ogni nemico, boss, posto e pilota ha il suo suono, e sul web è già arrivato |
| `python3 tests/audio/controlla_crediti.py` | ogni musica è CC0 e ha titolo e autore nei crediti |
| `res://tests/collaudo/regole_partita.gd` | «Continue», monete, primati, dissolvenza, cadenza, dito, salvataggio rovinato, mezzi fuori campo |
| `res://tests/collaudo/difficolta_e_ripresa.gd` | facile, normale, asso; punti, primati e registro; ripartenza dal boss |
| `res://tests/collaudo/prova_difficolta.gd -- quadro=11 livello=medio` | difficoltà misurata con un giocatore simulato imperfetto (`difficolta=ace`, `dal_boss=1`) |
| `res://tests/collaudo/partita_fotografata.gd -- quadro=3` (con `xvfb-run`, senza `--headless`) | un quadro intero nella scena vera, con foto a ogni fatto |
| `res://tests/collaudo/prova_vivi_bersagli.gd`, `…_eventi.gd` | i quadri vivi: ogni posto ha i suoi bersagli e i suoi eventi, senza toccare il caso né le stelle della partita |
| `res://tests/environments/…`, `vfx/…`, `audio/…` | scenari, effetti, suoni (vedi i rispettivi documenti) |
| `tests/platforms/prova_pacchi.sh` (si lancia da solo) | ogni quadro della versione web con i soli pacchi già scaricati |
| `tests/platforms/prova_shader.sh [quadro] [secondi]` (si lancia da solo, Linux) | nessuno shader compilato a volo iniziato: ognuno è uno scatto |
| `tests/platforms/giro_browser.sh <foto>` (si lancia da solo) | tutti i quadri e i boss nel browser vero; `aurora-2d-safari.yml` lo fa in Safari sul Mac e nel motore di Safari con il profilo di un iPhone; `aurora-2d-windows.yml` su Windows in Edge, Chrome e Firefox, con tastiera e mouse |
| `res://tests/platforms/prova_disegni.gd -- quadri=1,10 voli=11 massimo=240` (con `xvfb-run` e `--fixed-fps 60`, senza `--headless`) | disegni a fotogramma nel momento più affollato: sopra 400 Safari perdeva la grafica in volo |
| `tools/schermate_store.sh iphone <cartella>` (si lancia da solo, Linux) | le schermate candidate per l'App Store, da scegliere a occhio (quattro minuti; `ipad` di più) |
| `res://tests/prova_visiva.gd` (con `xvfb-run`, senza `--headless`) | immagini da guardare |

«Funziona» vuol dire provato nel gioco avviato. La fluidità si dichiara solo dopo una misura su un dispositivo vero.
- Proprietà `@export` di tipo `Packed...Array`: valore iniziale `:= PackedFloat32Array()`, mai `= []`, altrimenti nelle versioni
  esportate i valori delle risorse si perdono (`tools/esporta_web.sh` lo controlla).
- Versione web: il primo pacco porta solo il menu (3,8 MB in tutto, il sito manda mezzo MB al secondo). Una risorsa nuova in `assets/`
  che non serve al menu va coperta da `exclude_filter` del profilo «Web»; `platforms/web/pacchi.json` dice in quale pacco arriva dopo
  (se non la nomina, «flight»). `tests/platforms/prova_pacchi.sh` controlla che ogni quadro trovi tutto.
  Le immagini le ricomprime `tools/alleggerisci_web.py` (serve `pip install -r tools/requisiti_web.txt`): le regole per cartella sono in cima.
- Motore e primo pacco sono compressi in XZ, quasi un terzo meno di gzip: li apre `platforms/web/xz.js` (si rifà con
  `tools/compila_xz_web.sh`). Gli altri pacchi restano in gzip, che il browser apre senza fermare il gioco.
- Il pilota di partenza (il primo di `Campaign.PILOT_IDS`) deve avere il suo aereo nei pacchi `index.pck`, `hangar` e `flight`; i cinque dopo
  arrivano da soli (`menu`, `gallery`, `planes`), gli altri solo se il giocatore li guarda (`docs/PILOTI.md`). Se cambia, si scambiano i nomi
  in `pacchi.json` e in `export_presets.cfg`.
- I pezzi si scaricano con XMLHttpRequest, mai leggendo `fetch().body` un poco per volta: Safari 26 non consegna la fine se la pagina è
  occupata, e il secondo scaricamento non finiva mai (https://bugs.webkit.org/show_bug.cgi?id=322545).
- `platforms/web/motore.zip` è Godot senza le parti che il gioco non usa (fisica, navigazione, 3D, SVG, OpenType avanzato…): se ne serve
  una, si toglie da `platforms/web/motore.json` o si aggiunge in `tools/compila_motore_web.sh`, e si ricompila. Le nostre correzioni al
  motore stanno in `tools/motore/*.patch`.
