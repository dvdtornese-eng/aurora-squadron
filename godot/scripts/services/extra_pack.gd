extends Node
## Pacchi di dati della versione web (autoload «ExtraPack»). Il sito manda circa mezzo MB al secondo: per iniziare
## si scarica solo quello che serve al menu, il resto arriva mentre si guarda il menu e si vola. Li scarica
## platforms/web/shell.js; cosa contengono lo decidono exclude_filter dell'esportazione «Web» (le voci assets/…)
## e platforms/web/pacchi.json. Sulle altre piattaforme c'è già tutto e questo nodo non fa niente.

## Un pacco è aperto: le sue risorse si possono caricare.
signal mounted(pack: StringName)
## Sono aperti tutti.
signal completed
## Qualcuno ha bisogno di un pacco non ancora arrivato: l'interfaccia mostra `WaitScreen`. `stage` è il quadro che sta per partire, o 0.
signal waiting(stage: int)
## L'attesa è finita: i pacchi ci sono, oppure il giocatore è tornato indietro.
signal wait_over(arrived: bool)

enum Status { LOADING, READY, OFFLINE, LOST }

## Musica del menu e i disegni degli aerei degli altri piloti: il menu si apre senza, ed entrano appena arrivano.
const MENU := &"menu"
## La campagna, con l'illustrazione del capitolo 1: è il primo pulsante del menu. Le altre illustrazioni stanno in `CHARTS`, e finché non
## arrivano la schermata mostra il cielo del menu.
const SAGA := &"saga"
const HANGAR := &"hangar"
## Tutto il quadro 1 con l'aereo del primo pilota: serve per qualunque volo.
const FLIGHT := &"flight"
## Gli aerei dei primi piloti dopo quello di partenza, in volo e sulla giostra dell'hangar (che intanto mostra il disegno del menu).
const PLANES := &"planes"
const GALLERY := &"gallery"
## Musiche del quadro 1, dell'hangar e degli esiti; e quelle di ogni capitolo. Per volare non si aspettano: la musica entra quando arriva.
const MUSIC := &"music"
const SONGS: Array[StringName] = [&"music_1", &"music_2", &"music_3", &"music_4"]
const WAVE_SONGS := &"music_zombies"
## Illustrazioni degli altri capitoli, storia ed esiti.
const CHARTS := &"charts"
## Un pacco per capitolo: scenari, nemici e boss. Il quadro 1 sta nel pacco del volo, e ogni capitolo usa anche i nemici di quelli prima.
const CHAPTERS: Array[StringName] = [&"chapter_1", &"chapter_2", &"chapter_3", &"chapter_4"]
## Zombie e boss della modalità a ondate, e la sua locandina.
const ZOMBIES := &"zombies"
## Nell'ordine in cui si scaricano.
const PACKS: Array[StringName] = [MENU, SAGA, FLIGHT, HANGAR, MUSIC, CHARTS, PLANES, GALLERY, CHAPTERS[0], SONGS[0],
	CHAPTERS[1], SONGS[1], CHAPTERS[2], SONGS[2], CHAPTERS[3], SONGS[3], ZOMBIES, WAVE_SONGS]
## Un aereo per pacco, con tutte le sue immagini e il ritratto del pilota: si scaricano solo se il giocatore lo guarda o lo sceglie.
## Il nome è quello dello sprite.
const ON_DEMAND: Array[StringName] = [&"spitfire", &"shinden", &"warhawk", &"flyingfish", &"crescent",
	&"pfeil", &"sturmovik", &"hurricane", &"dewoitine",
	# Le mappe di vernice dell'officina, una per aereo: arrivano solo se quell'aereo è ridipinto (PaintJob).
	&"paint_wildcat", &"paint_folgore", &"paint_dauntless", &"paint_lightning", &"paint_airacobra",
	&"paint_devastator", &"paint_spitfire", &"paint_shinden", &"paint_warhawk", &"paint_flyingfish",
	&"paint_crescent", &"paint_pfeil", &"paint_sturmovik", &"paint_hurricane", &"paint_dewoitine"]
const POLL := 0.25

## Vero quando non c'è più niente in arrivo.
var complete := true
var _missing: Array[StringName] = []
var _awaited: Array[StringName] = []
## `auroraPacks` di platforms/web/shell.js. Le prove ne mettono uno finto.
var _page: Object
var _next_poll := 0.0
## I pezzi non ci sono più, perché nel frattempo è uscita una versione nuova: la pagina si ricarica da sola, una volta.
var _renewed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("auroraPacks")
	if _page != null:
		_missing.assign(PACKS + ON_DEMAND)
	complete = _missing.is_empty()
	set_process(not complete)


func has(pack: StringName) -> bool:
	return not _missing.has(pack)


func packs_for(stage: int) -> Array[StringName]:
	var out: Array[StringName] = [FLIGHT]
	var flown := Campaign.pilot(Profile.pilot)
	if flown.pack != &"":
		out.append(flown.pack)
	if Garage.painted(Profile.setup_of(flown.id)):
		out.append(PaintJob.pack_of(flown.sprite))
	if stage == Survival.STAGE:
		out.append(ZOMBIES)      # il resto è già in quello del volo
	elif stage > 1:
		out.append_array(CHAPTERS.slice(0, Campaign.chapter_of(stage)))
	return out


func songs_for(stage: int) -> StringName:
	return WAVE_SONGS if stage == Survival.STAGE else SONGS[Campaign.chapter_of(stage) - 1]


## Le musiche del quadro che sta per cominciare. Va chiamata a schermo nero o dal menu: in volo aprire un pacco farebbe uno scatto,
## e chi gioca di fila sentirebbe sempre la musica del primo quadro.
func open_songs(stage: int) -> void:
	var pack := songs_for(stage)
	if has(pack):
		return
	if int(_page.status(String(pack))) == Status.READY:
		_mount(pack)
	else:
		_page.want(String(pack))


## Un pacco che non si aspetta, ma che adesso serve più degli altri.
func hurry(pack: StringName) -> void:
	if _page != null and not has(pack):
		_page.want(String(pack))


## Il pacco con la giostra di un aereo.
func gallery_of(sprite: StringName) -> StringName:
	return sprite if ON_DEMAND.has(sprite) else GALLERY


func missing_for(stage: int) -> bool:
	return not packs_for(stage).all(has)


func wait_for(stage: int) -> bool:
	open_songs(stage)
	return await wait(packs_for(stage), stage)


## Aspetta che i pacchi siano arrivati e aperti. Falso se il giocatore ha rinunciato.
func wait(packs: Array[StringName], stage := 0) -> bool:
	if packs.all(has):
		return true
	_awaited.assign(packs.filter(func(p: StringName) -> bool: return not has(p)))
	_next_poll = 0.0
	# Chi chiede per ultimo passa davanti: si parte dal fondo, così il primo della lista resta primo.
	for i in range(_awaited.size() - 1, -1, -1):
		_page.want(String(_awaited[i]))
	waiting.emit(stage)
	return await wait_over


func cancel() -> void:
	if is_waiting():
		_awaited.clear()
		wait_over.emit(false)


func is_waiting() -> bool:
	return not _awaited.is_empty()


## Il primo dei pacchi che si stanno aspettando.
func first_awaited() -> StringName:
	for p in _awaited:
		if not has(p):
			return p
	return FLIGHT


## Byte arrivati e byte in tutto dei pacchi che si stanno aspettando.
func received() -> Vector2:
	var sum := Vector2.ZERO
	for p in _awaited:
		sum += Vector2(float(_page.received(String(p))), float(_page.size(String(p))))
	return sum


## Come va l'attesa: vince il pacco messo peggio.
func wait_status() -> Status:
	var worst := Status.READY
	for p in _awaited:
		var now := int(_page.status(String(p))) as Status
		if now == Status.LOST or (now == Status.OFFLINE and worst != Status.LOST) or (now == Status.LOADING and worst == Status.READY):
			worst = now
	return worst


func _process(delta: float) -> void:
	_next_poll -= delta
	if _next_poll > 0.0:
		return
	_next_poll = POLL
	if is_waiting() and not _renewed and wait_status() == Status.LOST:
		_renewed = true
		_page.renew()
	for pack: StringName in _missing.duplicate():
		# Aprire un pacco ferma tutto per qualche fotogramma: mai in volo, a meno che non lo si stia aspettando. Quello delle prime
		# musiche è piccolo, e senza si volerebbe in silenzio.
		if int(_page.status(String(pack))) == Status.READY and (_awaited.has(pack) or pack == MUSIC or Game.state != Game.State.PLAY):
			_mount(pack)


func _mount(pack: StringName) -> void:
	if not ProjectSettings.load_resource_pack(String(_page.mount(String(pack))), false):
		push_warning("Il pacco %s non si apre: si riscarica" % pack)
		_page.again(String(pack))
		return
	_missing.erase(pack)
	set_process(not _missing.is_empty())
	mounted.emit(pack)
	if not complete and _missing.all(ON_DEMAND.has):
		complete = true
		completed.emit()
	if is_waiting() and _awaited.all(has):
		_awaited.clear()
		wait_over.emit(true)
