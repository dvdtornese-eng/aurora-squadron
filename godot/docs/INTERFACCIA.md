# Interfaccia

Menu, campagna, hangar (con potenziamenti e poteri della stella), impostazioni, comandi, crediti, record, pausa, finale, rapporto di fine missione e HUD. Legge `Sim`, `Game`, `Profile` e `Settings`; non cambia mai le
regole: avvisa con i segnali di `GameUI` e `scripts/core/main.gd` li collega a `Game`.

## Telefono in orizzontale
Sotto i 520 punti di altezza `GameUI._magnify` ingrandisce di un quarto pagine, suggerimenti e HUD: disegnati per il monitor, lì diventavano illeggibili.
Le schermate non se ne accorgono: usano `size` e `page_area()`, che sono già nelle loro misure. Chi legge posizioni del mondo le converte (`HudPops`).
Nelle prove: `misure=4155x1920@390`, nelle foto `punti=390`. I pulsanti del controller li sceglie `Glyph.family_of`; nel browser il nome vero lo dà
la pagina (`auroraDisplay.padName`), perché Godot lì li chiama tutti allo stesso modo.

## Dove sta
| Cosa | File |
|---|---|
| Pila delle schermate, tasto indietro, dispositivo in uso, area sicura | `scripts/ui/game_ui.gd`, `scenes/menus/interface.tscn` |
| Base di ogni schermata | `scripts/ui/ui_screen.gd` |
| Schermate | `scripts/ui/*_screen.gd`, `main_menu.gd`, scene in `scenes/menus/` |
| Pagina della modalità zombie (vedi `ZOMBIE.md`) | `scripts/ui/survival_screen.gd` |
| Campagna: i quadri dentro l'illustrazione del capitolo, e il risultato (vedi `SORTITE.md`) | `scripts/ui/sorties_screen.gd`, `sortie_trail.gd`, `sortie_result_screen.gd` |
| Le stesse due schermate per chi vola in due (vedi `DUO.md`) | `scripts/ui/duo_screen.gd`, `duo_result_screen.gd`: estendono quelle della campagna |
| Scelta della difficoltà e il pulsante che la apre (menu, rapporto) | `scripts/ui/difficulty_screen.gd`, `mode_button.gd` |
| Colori, caratteri, tema, testo disegnato | `scripts/ui/ui_style.gd` |
| Sfondi che si muovono, aereo del menu, aereo dell'hangar | `backdrop.gd`, `flight_view.gd`, `aircraft_spin.gd` |
| Storia tra un capitolo e l'altro (solo il volo lungo, che dai menu non si apre più) | `story_screen.gd`, aperta da `Game.story_began` |
| Scene fra i luoghi della campagna | `scene_screen.gd` con lo sfondo `crossing.gd`; si aprono con `await ui.play_scene(nome)` |
| HUD | `scenes/hud/hud.tscn`, `scripts/ui/hud/` |
| Tasti e pulsanti scelti dal giocatore | `scripts/services/bindings.gd`, `scripts/ui/controls_screen.gd` |
| Disegno di tasti, pulsanti del controller e mouse; segni sopra ai pulsanti che comandano | `scripts/ui/glyph.gd`, `scripts/ui/button_signs.gd` |
| Invito al secondo giocatore: codice, stato, uscita | `scripts/ui/invite_screen.gd`, sopra a `platforms/web/due.js` |
| Vibrazione di telefono e controller | `scripts/ui/haptics.gd` |
| Attesa dei pacchi nella versione web | `scripts/ui/wait_screen.gd`, chiamata da `scripts/services/extra_pack.gd` |
| Pagina di avvio web, prima che parta il motore | `platforms/web/shell.html`, `shell.css`, `avvio/` |
| Classifica condivisa e trofei del sito | `scripts/services/squadron_board.gd` |

## Segnali e metodi di `GameUI`
`play_requested(quadro, pilota)`, `training_requested`, `tutorial_skipped`, `retry_requested`,
`boss_retry_requested`, `pause_requested`, `resume_requested`, `menu_requested`, `bomb_pressed`,
`missiles_pressed`, `story_over`. Metodi: `bind_sim`, `show_menu`, `show_hud`, `show_pause`, `show_game_over(run)`, `show_victory(run)`, `show_story(pagine)`; dalle schermate `open(id, dati)` e `back()`.

## Aggiungere una schermata
1. Una classe che estende `UiScreen`: i nodi nascono in `build()`, si mettono a posto in `arrange()`, che si ripete a ogni cambio di misura.
2. Una scena in `scenes/menus/` e una voce in `GameUI.SCREENS`.
3. `first_focus()` torna il pulsante da cui parte chi usa tastiera o controller. I vicini li calcola `UiScreen` da solo.
4. `hints()` se oltre a «scegli» e «indietro» c'è altro: una riga per segno, `[controllo, pulsante del controller, tasto, angolo, parola]`.
   Il pulsante per tornare indietro si crea con `back_arrow()`, le linguette si segnano con `mark_tab()` e si scorrono con L1 e R1.
5. Una voce in `SCREENS` di `tests/ui/prova_interfaccia.gd`.

## Nomi comuni
La stessa cosa ha un nome solo in tutto il gioco, e lo stesso posto fra i pulsanti. «Match», «duet», «sortie» e «stage» sullo schermo non si usano
(restano DUET STRIKE, che è un colpo, e le pagine del volo lungo, che dai menu non si apre più). Li controlla «Nomi uguali dappertutto» in `prova_interfaccia.gd`.

| Che cosa | Come si chiama |
|---|---|
| Un volo, da soli o in due | MISSION, col suo numero |
| La scelta del volo | MAP |
| L'inizio del gioco | MENU |
| Partire | LAUNCH; dopo un risultato FLY AGAIN o NEXT MISSION; dalla pausa RESTART |
| Vinto, perso | MISSION COMPLETE; SO CLOSE o NOT THIS TIME |

- Sotto a LAUNCH: HANGAR, difficoltà (in due, fra i due, INVITE).
- Sotto a FLY AGAIN: l'uscita (MAP, o MENU per gli zombie), HANGAR, difficoltà.
- In pausa: RESUME, RESTART, SETTINGS, l'uscita (MAP con le frecce, o MENU).
- Una modalità nuova estende le schermate che ci sono, non ne disegna altre.

## Regole
- Misura di progetto 1080×1920, che si allarga: telefono 1080×2400, iPad 1440×1920 e 2560×1920, monitor 3413×1920. `wide` sceglie
  l'impaginazione larga, `big` ingrandisce i riquadri sui monitor (`place_big`, `tall`), `area` esclude tacche e barre di sistema.
- Le etichette non vanno a capo da sole: il testo lungo si scrive con `write()`, che lo spezza prima. L'a capo automatico di Godot dà altezze sbagliate.
- Pulsanti di almeno 120 unità di lato: 43 punti su un telefono largo 390, quanto serve a un dito.
- Le liste lunghe si creano con `scroller()` e ciò che contengono ha `MOUSE_FILTER_PASS`, altrimenti il dito non le fa scorrere.
  Con il dito una riga cambia solo al rilascio, e solo se non si è mosso oltre `OptionRow.SLOP`.
- In volo niente copre l'aereo: `Hud._uncover_plane` rende trasparente il pulsante che gli sta sopra. Una scritta alla volta: le schede dei
  nemici aspettano il nome del quadro e chi sta parlando (`HudRadio`, vedi `CAMPAGNA.md`), le linee di vita (`BarsLayer`) spariscono sotto la barra del boss.
- In volo le scritte che crescono tengono fisso il corpo e usano `draw_set_transform`: ogni corpo nuovo fa ridisegnare il carattere e può dare uno scatto.
- Le schermate si liberano quando si chiudono: le illustrazioni grandi non restano in memoria. La mappa della campagna tiene un quadro alla volta.
- Con «Reduce motion» niente entra, ondeggia o luccica; con «Reduce flashes» niente lampeggia.
- La moneta su un pulsante (`UiScreen.call_to_shop`) vuol dire una cosa sola: c'è un potenziamento che ci si può permettere per quell'aereo. Nella fila dell'hangar, al posto del lucchetto, vuol dire che ci si può permettere l'aereo speciale.
- La stella su un pulsante (stessa funzione) vuol dire che l'esperienza dell'aereo basta per un grado del suo potere. Se valgono tutte e due si vede la moneta.
  La portano HANGAR nel menu e nel rapporto e le schede UPGRADES e STAR POWER nell'hangar.
- Una risorsa nuova con attribuzione obbligatoria va scritta anche in `credits_screen.gd`, oltre che in `CREDITI.md`.
- Illustrazioni in `assets/ui/art`: importazione con perdita, qualità 0,92 (`compress/mode=1`). Caratteri e lamiere senza perdita.
- Un mare nuovo negli sfondi va descritto in `Backdrop.WATER`, con le navi fuori dalla fascia.

## Menu col controller
- I segni dei tasti stanno sull'angolo del pulsante che comandano (`ButtonSigns`) e non occupano posto: prendere in mano il controller, la tastiera o
  il mouse non sposta niente. La croce segue da sola il pulsante scelto. `prova_interfaccia` confronta ogni schermata con i quattro comandi.
- Croce sceglie, cerchio torna indietro ovunque, anche dai risultati (alla mappa). L1 e R1 passano al quadro, al pilota o alla linguetta accanto,
  L2 e R2 al capitolo. Tenere giù un tasto continua a scorrere (`GameUI._hold`).
- Tornando indietro la scelta è sul pulsante da cui si era partiti (`UiScreen.left_on`).
- Su un interruttore destra accende e sinistra spegne; croce lo cambia.
- Le schermate che arrivano da sole (`sudden()`: risultati, rapporto) non ascoltano croce e cerchio per `GameUI.CALM` secondi: chi sta ancora
  sparando non parte e non esce senza volerlo.

## Comandi
- `Bindings.start()` riparte dai comandi di `project.godot`, aggiunge quelli del controller nei menu (Godot di suo dà solo le direzioni:
  senza A e B non si conferma niente) e applica le scelte salvate in `user://controls.cfg`.
- Levetta, croce e tasti partono al 30% della velocità e in un quarto di secondo arrivano a `Player.STICK_SPEED` (`PlayerInput._push`): un colpetto di
  meno di un decimo di secondo sposta l'aereo di circa 19 unità, da un bordo all'altro ci vuole poco più di mezzo secondo. Cambiando verso si riparte
  piano, perché di solito è una correzione. Al centro la levetta è più fine che in fondo (`CURVE`).
- Volo di precisione (azione `precise`): L1 o Maiuscole tenuti giù, 35% della velocità. Su Windows il tasto è Z (`Bindings.windows`): lì cinque colpi di
  Maiuscole aprono la finestra «Tasti permanenti» sopra il gioco, e in Firefox Maiuscole e tasto destro insieme aprono il menu della pagina.
- «Aim assist» (solo levetta e tasti, `Combat.AIM_*`): un colpo che passerebbe entro 34 unità dal centro di un nemico si piega appena verso di lui.
  L'aereo non si muove mai da solo. Col dito e col mouse non c'è: lì la mano basta.
- Dito e mouse lo trascinano: conta la strada della mano, non dov'è il puntatore, che in volo non si
  vede e sugli schermi larghi uscirebbe dal campo. Vicino al bordo della finestra il mouse rende di più, così si arriva sempre in fondo.
- La vista accompagna l'aereo ai lati (`GameView._follow_player`, spenta da «Reduce motion»): poco al centro, sempre di più verso il bordo, fino a `K.SIDE_VIEW`; il dito porta l'aereo con sé anche mentre la vista si sposta.
  Nemici e colpi nascono e spariscono ancora più in là (`K.FOE_IN`, `FOE_OUT`, `SHOT_OUT`, calcolati da `SIDE_VIEW`): se la vista si allarga, si spostano da soli.
- «Plane sensitivity» (da 50% a 200%): per dito, mouse e touchpad moltiplica la strada. Per levetta e tasti cambia la finezza, cioè quanto si parte piano
  e quanto si cresce in fretta; sotto il 100% la velocità piena resta la stessa (0,75 secondi da un bordo all'altro al minimo), sopra aumenta.
- Si cambiano volo, missili e bomba. Frecce, Invio, Esc, pausa, muto e schermo intero restano fissi. Un tasto già usato si scambia.
- L'addestramento si salta con il pulsante SKIP, con Tab, con il pulsante VIEW del controller o dal menu di pausa.
- **L'hangar è uno solo** (`hangar_screen.gd`): tre schede per l'aereo scelto, PILOT, UPGRADES (`hangar/upgrades_panel.gd`) e STAR POWER
  (`hangar/power_panel.gd`). Le schede si cambiano toccandole, l'aereo con le frecce ai lati, scorrendo con il dito o con LB e RB. Il borsellino in alto segue la
  scheda: monete, o esperienza dell'aereo. Si apre già sulla scheda giusta con `open(&"hangar", {"tab": …, "pilot": …})`.
- La scheda PILOT mostra tutti i piloti insieme, un volto e una bandiera per casella (`PilotCell`): si tocca o ci si sposta con le frecce, LB e RB fanno
  scorrere. Le caselle stanno in una griglia da cinque sul telefono e in una riga sola sugli schermi larghi. Le immagini piccole si vedono subito,
  ritratto e giostra entrano quando arriva il pacco dell'aereo. Come si aggiunge un pilota: `PILOTI.md`.
- Il nome non copre mai l'aereo. In piedi, su uno schermo largo (iPad) l'hangar mette i volti in due righe e alza l'aereo accanto al titolo; su uno schermo corto (16:9) i volti
  lasciano il posto all'aereo e si cambia con le frecce.
- Le tacche dell'hangar (`stats` in `data/pilots`) seguono i valori di gioco: chi cambia `fire_rate` e gli altri aggiorna anche quelle.
- Grilletti e levette mandano molti eventi per una spinta sola: si usa `Input.is_action_just_pressed_by_event`, mai `event.is_action_pressed`.
- I nomi dei pulsanti seguono il controller collegato (Xbox, PlayStation, Nintendo): sempre con `Glyph`, mai scritti nel testo.
- Controller scollegato in volo: pausa. In volo la freccia del mouse si vede solo sopra i pulsanti dell'HUD.

## Vibrazione
`Haptics` (`ui.haptics`) è l'unico posto che fa vibrare: ascolta i segnali di `Sim` e sceglie il controller, se si gioca con quello, altrimenti
il telefono. Durate e forze sono in cima al file. Una più forte passa sopra a quella in corso, le altre si perdono: tanti abbattuti di fila
non diventano un ronzio. Impostazioni → Vibration la spegne; dove il browser non può, la voce non compare.

| Dove | Telefono | Controller |
|---|---|---|
| App Android e iPhone | sì, con la forza | sì, se il controller ha i motori |
| Windows, Mac, Linux | – | sì |
| Chrome e derivati, anche su Android | sì, solo la durata | sì |
| Safari su Mac (da 16.4) | – | sì |
| Safari su iPhone e iPad | no | no |
| Firefox | no | no |

Chrome su Mac fa vibrare i controller PlayStation con il sistema di Apple (sorgenti di Chromium 155 e 159, lette il 23/12/2026); una guida di Amazon dice
che con il DualSense funziona solo Safari. Per questo in Impostazioni c'è «TEST CONTROLLER VIBRATION» quando un controller è collegato: una vibrazione
lunga e piena, e la risposta della pagina (partita, nessun controller, browser che non può).

Godot 4.8 nel browser non fa vibrare i controller (`start_joy_vibration` non arriva alla pagina): lo fa `auroraHaptics` in `platforms/web/shell.js`.
Righe dei browser da caniuse.com, ricontrollate il 23/12/2026: Safari su iPhone no fino alla 27.3 compresa.

## Classifica del sito
Solo nella versione web dentro Tornil: `SquadronBoard` legge e scrive `/apps/aurora-squadron/classifica.php`, la stessa del gioco JavaScript, con
l'accesso già fatto. Se il sito non risponde o si è fuori dal sito, `online` è falso e restano i primati sul dispositivo. I trofei li assegna il sito.

## Attese del web
- Il sito manda circa mezzo MB al secondo: la pagina di avvio è già la copertina del gioco (stesso cielo e stesso titolo, negli stessi punti
  di `main_menu.gd`), così all'arrivo del motore entra solo l'aereo. Se si sposta il titolo nel menu, si sposta anche in `shell.css`.
- `ExtraPack.wait()` e `wait_for()` avvisano con `waiting`; `GameUI` apre `WaitScreen` e la toglie con `wait_over`. Indietro rinuncia
  (`wait` torna falso) e i pacchi continuano ad arrivare. Durante l'attesa il menu sotto non riceve comandi.
- `WaitScreen` usa solo risorse del primo pacco. I consigli ripetono le regole di `scripts/combat`: se cambiano, si correggono in `TIPS`.

## Rifare le immagini
| Immagini | Strumento |
|---|---|
| Lamiere, pulsanti, ghiere, carta (`kit/`) | `python3 strumenti/arte/ui_metallo.py` (numpy, Pillow) |
| Ritratti, sfondi e quadri dei capitoli (`art/`) | `strumenti/arte/ui_illustrazioni.py` (FLUX.2 klein 4B in locale) |
| Aerei in volo (`art/flight/`) | `strumenti/sprite/volo.py` (Blender, circa due minuti l'uno) |
| Avvio web (`platforms/web/avvio`) | `tools/avvio_web.gd`; il carattere: `pyftsubset assets/fonts/BarlowCondensed-Bold.ttf --unicodes=U+0020-007E,U+2026 --flavor=woff2` |

## Prove
```bash
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/ui/prova_interfaccia.gd
godot --headless --path . --script res://tests/ui/prova_vibrazione.gd
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/ui/prova_comandi.gd
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/ui/prova_impostazioni.gd
xvfb-run -a godot --path . --script res://tests/ui/foto_schermate.gd -- viste=main,hangar misura=1080x1920 cartella=/tmp/foto
```
La prima controlla tutto da sola; `misure=1080x2400 comandi=0` ne fa una parte. La seconda controlla chi vibra, quando e quanto. La terza e la quarta
misurano i comandi e l'effetto di ogni impostazione. L'ultima scatta le immagini da guardare (l'elenco delle viste è in testa al file).

Provato nel browser il 22/12/2026 con la versione esportata: Chromium (telefono, tablet in piedi e di lato, computer, controller simulato) e
WebKitGTK 2.52, il motore di Safari (computer e telefono).
