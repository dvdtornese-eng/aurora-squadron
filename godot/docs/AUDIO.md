# Audio di Aurora Squadron 2D: come si usa

## Collegarlo al progetto

In `project.godot` (già fatto nel gioco):

```ini
[autoload]
Audio="*res://scripts/audio/audio.gd"

[audio]
buses/default_bus_layout="res://default_bus_layout.tres"   ; è già il valore predefinito
general/ios/session_category=5
```

Se il progetto ha già un suo `default_bus_layout.tres`, i due vanno uniti: servono i bus `Musica`, `Effetti`, `Interfaccia`,
`Armi`, `Esplosioni`, `Ambiente`, il passa-basso e il compressore sulla Musica e il limitatore sul Master.
Lasciare i volumi dei bus a 0 dB: li riscrive `Audio.volume()` (i livelli dei suoni stanno in `catalogo.gd`).

## Chiamate

```gdscript
Audio.suona(&"arma_mitragliatrice", volata.global_position)   # con posizione: panorama sinistra/destra
Audio.suona(&"ui_conferma")                                    # senza posizione
Audio.suona(&"esplosione_media", position, 0.7)                # intensità 0..2 (volume)

Audio.avvia_ciclo(&"motore_giocatore_ciclo", &"motore", self)  # segue il nodo (già nell'albero)
Audio.regola_ciclo(&"motore", 1.0, 1.0 + 0.2 * spinta)         # volume 0..2, tono; anche a ogni fotogramma
Audio.ferma_ciclo(&"motore", 0.5)
Audio.avvia_ciclo(&"mare_ciclo")                               # chiave = nome dell'evento

Audio.prepara_musica(&"boss_macchine")         # carica in anticipo (schermata di caricamento, inizio missione)
Audio.musica(&"teatro_01", &"sfuma")           # &"subito", &"battuta" (predefinito), &"sfuma"
Audio.musica(&"teatro_05", &"sfuma", &"teatro_01")  # l'ultimo è la riserva, se il file non è ancora arrivato (web)
Audio.riprova_musica()                         # è arrivato un pacco: se si aspettava un brano, entra in dissolvenza
Audio.tensione(nemici_vivi / 20.0)             # i brani dei quadri sono velati sotto 0.2 e aperti da 0.5
Audio.musica_finita.connect(_su_fine_brano)    # allarme, vittoria, sconfitta
Audio.ferma_musica()

get_tree().paused = true; Audio.pausa(true)    # sempre insieme: Audio non guarda l'albero
Audio.pericolo(vita < 0.25)                    # filtro + vita_bassa_ciclo (non avviarlo a parte)

Audio.volume(&"Musica", cursore.value)         # 0..1, 0 = muto; salvato in user://audio.cfg
Audio.muto(true)
Audio.salva_volumi = false                     # se i volumi li salva già il gioco
```

Da sapere:

- **Cambio scena:** i cicli che seguono un nodo si spengono da soli quando il nodo sparisce; gli altri (mare, pioggia,
  motore senza nodo) vanno fermati con `ferma_ciclo`. Un effetto lungo sospeso dalla pausa riprende con `pausa(false)`;
  se invece la partita in pausa si abbandona o ricomincia, prima si chiama `Audio.scarta_sospesi()`. Nel gioco ci pensa `game_view.gd`.
- `raccolta_moneta` e `combo` non sono a caso: chiamate ravvicinate salgono di variante (1 → 4).
- Chiamare `suona()` a raffica va bene: ogni evento ha un intervallo minimo e un numero massimo di voci (`catalogo.gd`).
  Le voci sono 32 con posizione, 16 senza, 8 per l'interfaccia; finite quelle, si ruba la meno importante e più vecchia.
- Se il gioco è disegnato in una `SubViewport`, le posizioni vanno passate in coordinate della finestra principale
  (l'ascoltatore è il centro dello schermo della viewport principale).
- Su PC la musica continua anche senza fuoco (`Audio.sospendi_senza_focus = true` per cambiarlo); su telefono si ferma.
- File mancanti o nomi sbagliati: un avviso una volta sola, il gioco va avanti.
- `musica.json`: per ogni brano `bpm`, `battute`, `durata`, `strati`, `ciclo`, `calma`. La battuta è `durata / battute`.
- Il cambio «alla battuta» ha la precisione di un blocco di mix (10-20 ms su un dispositivo).

## I brani

Una colonna sonora sola: funky da sala giochi anni Novanta, basso slap, fiati e chitarra. Ogni capitolo ha il suo colore, ogni famiglia di
nemici la sua musica da boss (`BOSS_MUSIC`). Il carattere è quello chiesto al modello (`tools/audio/musica/brani.py`).
I brani dei quadri hanno `calma` in `musica.json`: finché non ci sono nemici intorno un passa-basso a 3000 Hz li vela, poi si aprono
(tensione da 0,2 a 0,5). `musica.gd` sa anche suonare un brano a strati (`base`, `ritmo` da 0,2, `eroico` da 0,55); oggi nessuno li usa.
Nei menu li sceglie `GameUI.MUSIC` (hangar e crediti hanno il loro), in partita `game_audio.gd`.

| Nome | Carattere | bpm | Durata | Ciclo |
|---|---|---|---|---|
| `menu` | maestoso, corni e archi | 88 | 65 s | sì |
| `hangar` | swing da big band anni Quaranta | 124 | 31 s | sì |
| `teatro_01` | avventura sul mare, corni e oboe | 132 | 73 s | sì |
| `teatro_02` | flauti di legno, marimba, tamburi di giungla | 122 | 79 s | sì |
| `teatro_03` | marcia militare prima dell'alba | 126 | 76 s | sì |
| `teatro_04` | nebbia del nord: celesta, violoncello, archi gelidi | 116 | 66 s | sì |
| `teatro_05` | sbarco all'alba: archi al galoppo, tromba | 128 | 60 s | sì |
| `teatro_06` | caccia alla flotta: pizzicati, archi velocissimi | 142 | 54 s | sì |
| `teatro_07` | difesa dell'aeroporto, tamburi e corni | 134 | 57 s | sì |
| `teatro_08` | tempesta: archi vorticosi, corno inglese, coro | 144 | 53 s | sì |
| `teatro_09` | missione di notte: bassi scuri, clarinetto basso | 108 | 71 s | sì |
| `teatro_10` | fiume nella giungla: oboe frigio, percussioni a mano | 130 | 59 s | sì |
| `teatro_11` | battaglia finale: coro maschile, campana, ottoni enormi | 138 | 56 s | sì |
| `allarme` | 10 secondi prima del boss | 120 | 10 s | no |
| `boss_portaerei` | rullante e ottoni bassi | 150 | 51 s | sì |
| `boss_caccia` | duello, archi velocissimi | 164 | 47 s | sì |
| `boss_bombardieri` | cromatico, coro minaccioso | 124 | 62 s | sì |
| `boss_corazzata` | lento e pesante, incudine e taiko | 112 | 69 s | sì |
| `vittoria` | fanfara breve, lunga quanto la scena di fine quadro | 112 | 7 s | no |
| `sconfitta` | corale basso | 66 | 18 s | no |
| `finale` | vittoria dell'ultimo livello | 96 | 80 s | sì |

## In partita (`scripts/view/game_audio.gd`)

- **Tensione:** minaccia del direttore diviso 9, più un aiuto che cresce lungo il quadro. In volo la calma occupa circa un quinto del tempo.
- **Tempo dello scenario** (`SceneryTheme.weather`): pioggia, tempesta, polvere, cenere e braci hanno il loro rumore di fondo (`WEATHER`).
- **Boss:** `allarme` parte subito all'avviso; la musica del boss attacca sulla battuta in cui il boss prende posizione (`BOSS_MUSIC_AT`).
  `esplosione_boss` parte quando comincia l'agonia: il suo colpo finale cade a 2,8 secondi, quando il boss sparisce e parte la fanfara.
- Bomba o missili finiti: `ui_errore` (segnale `Sim.weapon_empty`).
- **Famiglie:** mutanti, macchine, alieni e zombie hanno i loro suoni, con lo stesso nome e la famiglia in fondo: `sparo_`, `morte_`,
  `passaggio_`, `verso_` (il boss che arriva o si infuria, e il gigante della famiglia), `sciame_…_ciclo` (il ronzio di fondo). La famiglia la
  dà il capitolo in cui l'attore debutta (`Roster`): un nemico nuovo non chiede niente qui. I predoni usano armi e motori di sempre.
- **Colpi a segno:** `impatto_carne` (mutanti e zombie), `impatto_scudo` (alieni), `impatto_roccia` (asteroidi), se no metallo o corazza.
- **Attacchi dei boss:** `raggio_carica` quando compare la linea di un raggio e `raggio_fuoco` quando brucia; `sferzata` quando un tentacolo o una
  chela si carica (il colpo cade dopo 0,86 secondi, come `BossBrain.WINDUP`). Ogni raffica si sente.
- **Posto** (`PLACE_SOUND`, per scenario): palude, relitti, vento, fabbrica, pianeta, vuoto, lava, cimitero; se manca vale il mondo del quadro.
- **Piloti:** Ooma ha `arma_energia` e `motore_alieno_ciclo`, Marsh `arma_onde`.
- Una famiglia, un posto o un attacco in più: suono in `tools/audio/effetti/gen_capitoli.py`, riga in `catalogo.gd`, pacco in
  `platforms/web/pacchi.json`; `prova_versi.gd` dice che cosa manca.

## Peso e pacchi del web

- I suoni fino a 0,6 secondi sono WAV (importati in QOA), quelli più lunghi e i cicli Ogg. Le musiche sono Ogg qualità 2
  (`tools/audio/musica/monta.py`). In tutto PESO_PIENO MB di musica e 5,4 di effetti.
- **Il web ha i suoi file**, rifatti dagli originali e non da questi Ogg: `musica_web/` (PESO_WEB MB: menu PESO_MENU, quadro 1 PESO_UNO) e
  `effetti_web/` (solo i suoni lunghi, 2,3 MB). Li fanno `tools/audio/musica/leggera.py` e `leggero()` in
  `tools/audio/effetti/lib.py`: 32 kHz (i cicli dei suoni 44,1), qualità intorno a zero, al massimo 32 battute. Il disturbo della
  compressione, pesato sull'orecchio, sale da 0,6 a circa 2,5 dB sulle musiche: dal telefono non dovrebbe notarsi `[DA VERIFICARE]`.
  Le altre versioni del gioco usano `musica/` ed `effetti/`; ogni profilo di esportazione lascia fuori i file che non usa.
- Sul web i file arrivano a pacchi mentre si guarda il menu o si vola. Quando `ExtraPack` ne apre uno, `Audio.file_arrivati()` cerca i
  suoni che mancavano, li carica uno per fotogramma e chiama `riprova_musica()`. Se si chiede un brano che non c'è ancora:
  - con `&"sfuma"` la musica di prima si spegne e c'è silenzio; dopo 8 secondi parte la riserva, se è stata data;
  - con `&"subito"` e `&"battuta"` parte subito la riserva, altrimenti resta la musica di adesso;
  - appena il file arriva il brano entra in dissolvenza (1,5 secondi), senza avvisi nel registro.
  `musica_web/musica.json` deve stare nel primo pacco. Che ogni quadro abbia la sua musica lo controlla `prova_pacchi.sh`.
- Le musiche stanno nel pacco `music` (quadro 1, boss dei predoni, hangar, esiti) e in uno per capitolo, `music_1` … `music_4` e
  `music_zombies`: per decollare non si aspettano. Li apre `ExtraPack.open_songs()` a schermo nero, prima di caricare il quadro.
- I suoni che il quadro 1 non usa (pioggia, vento, fuoco, giungla, tuoni) e le ultime varianti dei più ripetuti stanno nel pacco `chapter_1`;
  quelli di una famiglia nel pacco del suo capitolo (o `zombies`), quelli di un aereo nel pacco dell'aereo.

## iPhone e iPad

`audio/general/ios/session_category` (Godot 4.8): `0` Ambient (predefinito), `3` Playback, `5` Solo Ambient.
**Consiglio `5`**: rispetta l'interruttore del silenzioso e ferma la musica delle altre app, come ci si aspetta da un gioco.
Con `0` la musica dell'utente continua sotto quella del gioco; con `3` si sente anche col telefono in silenzioso.

## Web (export senza thread)

Lasciare il valore di Godot (`audio/general/default_playback_type.web=1`, **Sample**): suona il browser, non il thread del gioco,
quindi non gracchia quando il gioco rallenta. In Sample **non esistono gli effetti dei bus** né `AudioStreamSynchronized`:
il codice se ne accorge da solo (`Audio.campioni`) e compensa. Su PC e telefono nativi non cambia nulla.

| Nativo | Web |
|---|---|
| un lettore con strati sincronizzati e passa-basso | musiche suonate da `platforms/web/musica.js`, col suo passa-basso |
| compressore sotto le esplosioni | -4 dB da codice sotto `Audio.SOTTO` |
| limitatore sul Master | -6 dB di margine sul Master |

- **Le musiche le decodifica il browser** (`scripts/audio/musica_browser.gd` e `platforms/web/musica.js`), per conto suo. Un brano che
  arriva in volo costa al massimo un fotogramma da 25 ms, 80 con il processore rallentato quattro volte; con il motore erano 416 e 1774
  (Chromium, 22/12/2026). `musica.js` va caricato **prima** di `index.js`: prende l'uscita audio che il motore crea.
- Safari legge gli Ogg così solo dalla 18.4 (iPhone con iOS 18.4). Dove non riesce, le musiche tornano al motore da sole, con lo scatto
  di prima: per questo `prepara_musica` si chiama comunque al caricamento.
- Le musiche non passano dai bus del motore: i cursori Master e Musica e il muto li applica `musica.gd`.
- **Memoria:** 8 byte per campione alla frequenza del browser: a 48 kHz circa 23 MB al minuto per strato
  (un quadro circa 20 MB). Si tengono il brano in corso e gli ultimi due preparati.
- Gli strati di un brano devono avere **la stessa durata, o una sua metà esatta** (le percussioni), altrimenti si sfasano a ogni giro.
  In fondo ai cicli di `musica_web/` ci sono 50 ms del loro inizio (`coda` in `musica.json`): servono a cucire il giro senza scatti.
- Il cambio «alla battuta» ha la precisione di un fotogramma (con fotogrammi da 80 ms anche di 90 ms).
- Il margine non è un limitatore: con tutte le voci piene insieme l'uscita può ancora tagliare.
- `[DA VERIFICARE]` su iPhone e Android veri: provato solo in Chromium.

## Prove e banco di ascolto

```bash
python3 tests/audio/genera_finti.py        # toni finti in tests/audio/finti/ (non si consegnano)
python3 tests/audio/controlla_effetti.py  # formato, durata, sonorità, picchi, cicli
godot --headless --import
godot --headless --audio-driver Dummy --path . --script res://tests/audio/prova_audio.gd   # esce con 0 o 1
godot --headless --audio-driver Dummy --path . --script res://tests/audio/prova_versi.gd   # ogni nemico, boss, posto e pilota ha il suo suono
godot --path . res://tests/audio/banco_audio.tscn                                          # ascolto a mano
```

Per regolare i volumi si registra una partita vera col pilota automatico, un file per bus in `user://mix/`, e si confrontano:

```bash
godot --headless --audio-driver Dummy --path . --script res://tests/audio/registra_partita.gd -- quadro=1 secondi=60 salto=0.1
```

Per controllare un quadro intero, passaggi compresi (allarme, boss, vittoria, quadro dopo), si registra tutta la partita e la si misura:

```bash
godot --headless --audio-driver Dummy --path . --script res://tests/audio/registra_livello.gd -- quadro=4 cartella=/tmp/audio lotta=60
python3 tests/audio/controlla_livelli.py /tmp/audio     # cambi, buchi, cuciture, sonorità per fase, strati, suoni al minuto
```

`prova_audio.gd` misura tempi veri: va eseguita da sola, a computer scarico, altrimenti i cambi di brano risultano in ritardo.

Riferimento attuale (quadri 1, 4, 9 e 11): musica circa -18,5 LUFS, effetti circa -20, interfaccia circa -23; dopo il margine sul Master
il gioco esce a circa -19 LUFS. I dB di ogni evento sono in `catalogo.gd`.

Il banco usa i suoni veri di `assets/audio/`; se non ci sono, i toni finti. I pulsanti rossi sono eventi senza file.
Per una versione esportata senza il banco e le prove, escludere `tests/*` nelle impostazioni di esportazione.
