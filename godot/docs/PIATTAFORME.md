# Piattaforme: esportazione, firma e negozi

Requisiti letti dalle pagine ufficiali il 22 dicembre 2026: ricontrollarli prima di pubblicare. Nessuna chiave, password o certificato
entra nel repository.

## Costruire e provare
```bash
tools/piattaforme/esporta.sh <cartella> [Windows macOS Linux Android "Android Play" iOS]   # senza nomi: le prime quattro
```
- Durante l'esportazione `togli_note.py` toglie le note di lavoro dagli elenchi e i commenti dalla pagina del secondo telefono; poi gli originali tornano a posto.
- Funziona da Linux e dal Mac. Per Android servono `ANDROID_HOME` e la chiave nelle variabili `GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}`.
- Su GitHub lo fa `.github/workflows/aurora-2d-versioni.yml`, a mano o con un'etichetta `aurora-2d-v…`: costruisce, poi avvia davvero il gioco su
  Windows (`prova_windows.ps1`), su un Mac (`prova_mac.sh`) e su un telefono Android 16 simulato (`prova_android.sh`), lo comanda e lo fotografa.
  I tre script si usano anche con un computer vero o un telefono collegato. `prova_iphone.sh` compila per iPhone e iPad veri e avvia il gioco
  nel simulatore.
- `python3 tools/piattaforme/icone.py` rifà le icone di ogni piattaforma se cambia l'illustrazione.
- `tests/platforms/prova_memoria.gd` misura la memoria, `prova_profili.gd` controlla le scelte per dispositivo.

## Sito aperto, negozi chiusi
Sul sito è tutto sbloccato; nelle app dei negozi aerei, quadri, officina e poteri si guadagnano giocando. Lo decide una sola impostazione,
`game/everything_open` in `project.godot`: vera, ma falsa dove c'è l'etichetta `store` (`game/everything_open.store=false`), che i profili «iOS» e
«Android Play» portano in `custom_features`. Il codice la legge con `get_setting_with_override`. Prova: `res://tests/prova_negozi.gd`.

## Solo nel gioco installato
`scripts/native/` non entra nella versione web (`exclude_filter` del profilo «Web»), perché usa parti che il motore ridotto del sito non ha. Quei file
non hanno `class_name` e si caricano per nome, dopo aver guardato `OS.has_feature("web")`. C'è solo `lan_duo.gd`, il secondo telefono senza il
sito (`DUE_GIOCATORI.md`).

## Browser: computer e telefono
Computer e iPhone aprono la stessa pagina e lo stesso gioco: quello che cambia fra i due è solo in questa tabella.
`python3 tests/platforms/controlla_differenze.py` cerca nel codice i punti che riconoscono il telefono e fallisce se ne trova uno che qui
non c'è, o se qui ne resta uno che non esiste più. Una riga nuova vuole un motivo: se non c'è, la differenza si toglie dal codice.

| File | Segno | Che cosa cambia | Perché |
|---|---|---|---|
| `scripts/services/device_profile.gd` | `web_android` | riconosce il browser di un telefono | serve alle righe qui sotto |
| `scripts/services/device_profile.gd` | `web_ios` | come sopra | come sopra |
| `scripts/services/device_profile.gd` | `phone_browser` | come sopra | come sopra |
| `scripts/view/auto_quality.gd` | `phone_browser` | con qualità AUTO il telefono parte senza luci e onde d'urto negli effetti | metà degli shader da preparare prima del decollo; con HIGH ci sono anche lì |
| `scripts/ui/settings_screen.gd` | `web_ios` | su iPhone manca la voce «Full screen» | Safari su iPhone non lo permette alle pagine |
| `scripts/ui/quick_bar.gd` | `web_ios` | come sopra, il pulsante rapido | come sopra |
| `scripts/audio/audio.gd` | `web_android` | l'audio si ferma quando si esce dal gioco | un telefono in tasca non deve suonare |
| `scripts/audio/audio.gd` | `web_ios` | come sopra | come sopra |
| `scripts/gameplay/player_input.gd` | `is_touchscreen_available` | prima del primo comando i consigli parlano di dito e non di mouse | poi vale il comando usato davvero |
| `platforms/web/musica.js` | `audioSession` | su iPhone suona anche in silenzioso | la funzione esiste solo lì |
| `platforms/web/shell.css` | `pointer: coarse` | durante il caricamento il telefono non lascia lo spazio per la riga dei tasti | con il dito quella riga non c'è |
| `scripts/ui/haptics.gd` | `vibrat` | la vibrazione parte solo se la pagina dice che si può | vedi la riga sotto |
| `platforms/web/shell.js` | `vibrat` | si vibra solo dove il browser lo permette | dove manca, la voce «Vibration» non compare |

Il computer può essere un Mac o un PC Windows: il gioco è lo stesso, cambia solo il tasto del volo di precisione (Z su Windows, `docs/INTERFACCIA.md`).
`.github/workflows/aurora-2d-windows.yml` gioca tutti i quadri e i boss su una macchina Windows in Edge, Chrome e Firefox, con tastiera e mouse veri.

Progressi, aerei e preferenze sono gli stessi ovunque si apra il gioco con lo stesso accesso a tornil.it (`docs/SALVATAGGI.md`). Restano di ogni
dispositivo volumi, qualità, schermo intero, contatore dei fotogrammi, sensibilità, vibrazione e tasti scelti: dipendono da ciò che si ha in mano.

## Che cosa cambia da un dispositivo all'altro
Lo decide `scripts/services/device_profile.gd`; la qualità automatica vera e propria sta in `scripts/view/auto_quality.gd`.

| | PC e Mac | Android | iPhone e iPad |
|---|---|---|---|
| Primo avvio | schermo intero; F o F11 per la finestra, grande l'88% dello schermo | schermo intero | schermo intero |
| Qualità di partenza | piena | piena; ridotta con 4 GB di memoria, leggera con 3 | piena |
| Fotogrammi al secondo | quelli dello schermo | 60 sugli schermi a 120 Hz (tutti con qualità High o Ultra), 30 in pausa | come Android |
| Memoria scarsa | – | – | un gradino in meno dal quadro dopo, quando il sistema avvisa |

- Immagini sulla scheda grafica, misurate il 22 dicembre 2026: 196 MB nel menu, da 183 a 215 MB nei quadri 1, 2, 6 e 11. Non crescono da un quadro
  all'altro: `SpriteLibrary.prepare` lascia andare i fogli che non servono più.
- Scatti in volo: la scheda grafica compila uno shader la prima volta che lo disegna, e di nuovo la prima volta che una luce lo tocca. `Vfx.warm` e
  `ShaderWarmup` li fanno compilare tutti prima del decollo. Chi aggiunge uno shader al volo aggiunge un campione lì; `tests/platforms/prova_shader.sh
  11 20` dice se ne manca uno (2 minuti; con i quadri 2, 7 e 11 passa, e con la qualità dei telefoni nei quadri 1 e 11). Pioggia, cenere e
  braci hanno gli shader più lenti: si preparano solo prima del quadro che le usa.
- Attesa prima del primo volo: senza luci (telefoni) il mondo si disegna una volta sola dietro all'attesa, poi si nasconde finché gli shader non
  sono pronti. In Chromium senza scheda grafica, con le impostazioni dei telefoni, il decollo arriva dopo 10 secondi invece di 15.
- Il disegno è alla risoluzione dello schermo, tranne il terreno (vedi `SCENARI.md`). Il modo «viewport» di Godot la abbasserebbe, ma ingrandisce senza sfumare e i contorni
  vengono seghettati (provato). Se un telefono vero non regge nemmeno la qualità Low, la strada è disegnare il mondo in un `SubViewport` più
  piccolo e lasciare l'interfaccia a piena risoluzione.

## Versione web su iPhone
- L'app per iPad si apre anche sui Mac con chip Apple. Lì Godot vede il puntatore solo mentre si preme: `platforms/ios/puntatore.swift` gli dice dov'è e
  `scripts/native/mac_pointer.gd` ne fa un mouse, con gli stessi comandi del browser: movimento, clic, clic destro, scorrimento, freccia nascosta in
  volo. Lo stesso file lascia arrivare il rilascio dei tasti, che il Mac altrimenti annulla. Su iPhone e iPad non parte. Chi vuole sapere se si gioca
  col dito chiede `DeviceProfile.handheld()`, non `OS.has_feature("mobile")`. Resta diverso dal browser lo schermo intero: lo dà il pulsante verde
  della finestra, non F.
- L'iPhone simulato dei Mac di GitHub non può provare il gioco. Il programma che disegna per lui (`SimMetalHost`) si chiude appena una pagina
  disegna con un blocco di dati (`uniform block`), che ogni shader di Godot usa: il 23/12/2026 è caduta dopo 2 fotogrammi anche una pagina di
  poche righe, senza il gioco. Quei Mac sono macchine virtuali e il guasto è del loro Metal, registrato anche per Firefox (bugzilla.mozilla.org 2098967).
- Al suo posto `aurora-2d-safari.yml` gioca tutto nel motore di Safari con schermo, tocco e nome di un iPhone (Playwright WebKit). Non misura
  fluidità e memoria di un telefono.
- L'iPhone simulato resta nel flusso, a mano (`dove: iphone`): parte dalla pagina minima e gioca solo se quella regge.

## Android (Google Play)
- Due esportazioni: «Android» fa l'APK da installare a mano, «Android Play» l'AAB che chiede il negozio (con Gradle, il cui primo avvio scarica
  da internet circa 1 GB).
- L'APK di prova dichiara Android 16 (API 36) come versione di riferimento, minimo API 24, solo `arm64-v8a`. Unico permesso: la vibrazione.
- Dal 31 agosto 2026 Google Play accetta app nuove e aggiornamenti solo con API 36 o superiore: a posto.
- Le librerie del gioco sono allineate a 16 KB, richiesti sui dispositivi a 64 bit: a posto (letto dall'APK).
- Da Android 16 il blocco in verticale non vale sugli schermi grandi: su un tablet il gioco può aprirsi in orizzontale, e l'interfaccia lo prevede.
- La chiave di firma è per sempre: chi ha installato il gioco riceve gli aggiornamenti solo se la chiave resta la stessa. Nel flusso di GitHub va
  nei Secrets `AURORA_ANDROID_KEYSTORE` (il file, in base64, con alias `aurora`) e `AURORA_ANDROID_PASSWORD`; senza, si firma con una usa e getta.

## iPhone e iPad (App Store)
- Limite d'età: `ETA.md`. Componenti e dati: `LIBRERIE.md`. Sul proprio telefono si installa con `tools/piattaforme/telefono_vero.sh`.
- I modelli di Godot 4.8 per il simulatore contengono solo codice per processori Intel, e AccessKit solo quello per Apple Silicon: il progetto
  non si collega per il simulatore così com'è. `prova_iphone.sh` ci gira intorno, solo per la prova, su un Mac Intel. I dispositivi veri non
  hanno il problema.
- Dal 28 aprile 2026 serve Xcode 26 o successivo con l'SDK di iOS 26. L'esportazione definitiva si fa su un Mac.
- Servono l'Apple Developer Program e il Team ID, da mettere in `application/app_store_team_id` solo al momento di esportare.
- Per provarlo su un iPhone basta l'account Apple dentro Xcode («Personal Team»). L'app dura 7 giorni, poi va reinstallata.

## macOS
- Fuori dal Mac App Store: firma Developer ID, hardened runtime e notarizzazione, compresi nell'Apple Developer Program.
- Anche Steam chiede le app per Mac a 64 bit e notarizzate.

## Steam
- `platforms/steam/carica.sh <AppID> <utente>` prepara e manda le tre versioni; con `PROVA=1` prepara soltanto. Servono l'AppID e i tre depositi.
- Steam Deck: tutto raggiungibile con il controller, simboli dei tasti giusti, 1280×800, almeno 30 fotogrammi al secondo, testi mai sotto i 9
  pixel (meglio 12). Il campo di gioco è verticale: ai lati restano le fasce scure.
- I salvataggi su Steam Cloud non richiedono codice: si attiva «Auto-Cloud» sul sito di Steamworks sulla cartella `AuroraSquadron` (Windows
  `%APPDATA%`, macOS `~/Library/Application Support`, Linux `~/.local/share`), solo il file `profile.json`: le impostazioni sono di ogni computer. I traguardi richiedono un'estensione
  Steamworks e l'AppID: non ci sono ancora.

## Fonti
support.google.com/googleplay/android-developer (11926878, 14151465, 6112435), developer.android.com/guide/practices/page-sizes,
developer.apple.com/news/upcoming-requirements, developer.apple.com/help/account (basics/about-your-developer-account, membership/program-enrollment), partner.steamgames.com (onboarding, gettingstarted/appfee, steamdeck/compat, platforms)
