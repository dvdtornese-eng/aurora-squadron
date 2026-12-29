class_name CloudSave
extends Node
## Tiene progressi, aerei e preferenze uguali su tutti i dispositivi della stessa persona: nel browser con l'account del sito, su iPhone e iPad con il
## suo iCloud (`ICloudAccount`). Altrove resta spento.
##
## Il gioco salva sempre e prima di tutto sul dispositivo: senza rete o senza accesso non cambia niente, e ciò che manca parte alla prima
## occasione. Ogni giro legge il salvataggio dell'account, lo unisce al proprio (`SaveMerge`) e lo rimanda se è cambiato. Il sito rifiuta chi
## scrive senza aver letto l'ultima versione: allora si unisce di nuovo e si riprova.

## Il profilo o le preferenze sono cambiati per ciò che è arrivato da un altro dispositivo.
signal adopted
## `shared` può essere cambiato.
signal updated

const READ := "/api/gestione.php?azione=giochi.salvataggio&app=aurora-squadron-2d"
const WRITE := "/api/gestione.php?azione=giochi.salva"
const APP := "aurora-squadron-2d"
## Secondi fra un salvataggio e la partenza, e prima di riprovare se il sito non risponde.
const SOON := 0.3
const LATER := 60.0
## Se fra un fotogramma e il successivo passa più di così, la pagina era nascosta: intanto si può aver giocato altrove.
const AWAY_MS := 5000
const TRIES := 4

var profile: Node = Profile
var settings: Node = Settings
## I progressi di qui si possono cambiare adesso? Mai mentre si vola o mentre una schermata li sta mostrando.
var can_adopt := func() -> bool: return true
## Vero se l'ultimo giro è riuscito: questo dispositivo e l'account hanno le stesse cose.
var shared := false

var _site: Node = ICloudAccount.new() if OS.has_feature("ios") else SiteAccount.new()
var _timer := Timer.new()
var _busy := false
var _again := false
## Le modifiche che arrivano da qui non sono modifiche di chi gioca.
var _adopting := false
## C'è qualcosa di un altro dispositivo che aspetta di poter essere preso.
var _held := false
var _last_frame := 0


func _init() -> void:
	_timer.one_shot = true
	add_child(_site)
	add_child(_timer)
	_timer.timeout.connect(sync)


## `origin` serve alle prove; nel gioco lo dice la pagina.
func start(origin := "") -> void:
	_site.start(origin)
	if _site.origin == "":
		set_process(false)
		return
	if _site is ICloudAccount:
		_site.arrived.connect(sync)
	profile.changed.connect(_on_change)
	settings.changed.connect(func(key: StringName) -> void:
		if key in Settings.SHARED:
			_on_change())
	sync()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _last_frame > 0 and now - _last_frame > AWAY_MS:
		sync()
	_last_frame = now
	if _held and not _busy and can_adopt.call():
		sync()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		sync()


func _on_change() -> void:
	if not _adopting:
		_timer.start(SOON)


## Un giro completo. Se ce n'è già uno in corso ne parte un altro subito dopo.
func sync() -> void:
	if _site.origin == "":
		return
	if _busy:
		_again = true
		return
	_busy = true
	_timer.stop()
	_again = true
	while _again:
		_again = false
		shared = await _round()
	_busy = false
	if not shared:
		_timer.start(LATER)
	updated.emit()


## C'è un posto che può tenere i progressi?
func linked() -> bool:
	return _site.origin != ""


## Dove sono i progressi, da dire a chi gioca.
func words() -> String:
	return _site.words(shared)


## Dove arriva un azzeramento.
func reach() -> String:
	return "this device, in iCloud and on your other devices" if _site is ICloudAccount else "every device you play on"


## Aspetta che il giro in corso finisca.
func settle() -> void:
	while _busy:
		await get_tree().process_frame


func _round() -> bool:
	_held = false
	await _site.greet()
	if _site.user == "" or not _right_person(_site.user.sha256_text().left(16)):
		return false
	var answer: Dictionary = await _site.ask(READ)
	for i in TRIES:
		if not answer.get("ok", false) or not answer.has("giro"):
			return false
		var theirs := _read(answer.get("dati"))
		if theirs.is_empty():
			return false
		var link := _link(int(theirs.era))
		var era: int = link.era
		var base: Dictionary = link.base
		var mine := SaveMerge.document(profile.snapshot(), settings.shared(), base, era, link.device)
		if era != theirs.era:
			# Uno dei due ha azzerato tutto: i progressi dell'era vecchia non contano più, le preferenze sì.
			var old := mine if theirs.era > era else theirs
			old.profile = profile.cleaned({})
			old.parts = {}
			base = {"profile": profile.cleaned({}), "parts": {}, "settings": base.settings}
			era = maxi(era, theirs.era)
			mine.era = era
		if answer.get("apart", false):
			# Nessun punto in comune: come al primo incontro, dove resta tutto di tutti e due.
			base = {"profile": profile.cleaned({}), "parts": {}, "settings": _first_settings()}
		var both := SaveMerge.merge(base, mine, theirs)
		both.profile.merge(profile.cleaned(both.profile), true)
		var taken: bool = can_adopt.call()
		if taken:
			_adopt(both, {"device": link.device, "who": link.who, "era": era, "base": theirs})
		elif both.profile != mine.profile or both.settings != mine.settings:
			_held = true
		if both == theirs and not answer.get("other", false):
			return true
		answer = await _site.ask(WRITE, {"app": APP, "giro": int(answer.giro), "dati": both})
		if answer.get("salvato", false):
			# Se intanto qui si è azzerato tutto, o il profilo non aveva preso niente, il punto in comune resta quello di prima.
			if taken and profile.cloud.get("era") == era:
				profile.cloud.base = both
				_quietly(profile.save)
			_again = _again or answer.get("more", false)
			return true
	return false


func _adopt(both: Dictionary, link: Dictionary) -> void:
	var news: bool = profile.snapshot() != profile.cleaned(both.profile) or settings.shared() != both.settings
	if not news and profile.cloud == link:
		return
	profile.cloud = link
	_quietly(func() -> void:
		settings.adopt_shared(both.settings)
		profile.adopt(both.profile))
	if news:
		adopted.emit()


func _quietly(action: Callable) -> void:
	_adopting = true
	action.call()
	_adopting = false


## I progressi che ci sono qui sono di chi ha fatto l'accesso? Se sono di un altro si mettono da parte, quando si può.
func _right_person(who: String) -> bool:
	var owner_now: String = profile.cloud.get("who", "")
	if owner_now != "" and owner_now != who:
		if not can_adopt.call():
			_held = true
			return false
		_quietly(profile.hand_over.bind(who))
		adopted.emit()
	return true


## Il legame con l'account, con tutto ciò che serve. Chi si collega per la prima volta entra nell'era dell'account.
func _link(their_era: int) -> Dictionary:
	var link: Dictionary = profile.cloud
	var base: Dictionary = link.get("base", {})
	return {
		"device": _site.device() if _site is ICloudAccount else link.get("device", _new_name()),
		"who": _site.user.sha256_text().left(16),
		"era": int(link.get("era", their_era)),
		"base": {"profile": base.get("profile", profile.cleaned({})), "parts": base.get("parts", {}), "settings": base.get("settings", _first_settings())},
	}


## Un nome che nessun altro dispositivo della stessa persona può avere: l'istante del primo collegamento e un numero a caso.
func _new_name() -> String:
	return "%x%08x" % [int(Time.get_unix_time_from_system() * 1e6), RandomNumberGenerator.new().randi()]


## Le preferenze di chi non ne ha mai toccata una.
func _first_settings() -> Dictionary:
	var fresh: Node = settings.get_script().new()
	var out: Dictionary = fresh.shared()
	fresh.free()
	return out


## Il salvataggio dell'account, ripulito. Vuoto se lo ha scritto una versione più nuova di questa: non si tocca.
func _read(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var kept: Dictionary = d.profile if d.get("profile") is Dictionary else {}
	if kept.get("version") is float and kept.version > profile.VERSION:
		return {}
	var parts := {}
	if d.get("parts") is Dictionary:
		for device: String in d.parts:
			if d.parts[device] is Dictionary:
				parts[device] = {}
				for key: String in SaveMerge.COUNTED:
					var n: Variant = d.parts[device].get(key)
					parts[device][key] = clampf(n, 0.0, 1e12) if n is float and is_finite(n) else 0.0
	var wanted := _first_settings()
	if d.get("settings") is Dictionary:
		for key: String in wanted:
			if typeof(d.settings.get(key)) == typeof(wanted[key]):
				wanted[key] = d.settings[key]
	return {"era": int(d.era) if d.get("era") is float else 0, "parts": parts, "profile": kept.merged(profile.cleaned(kept), true), "settings": wanted}
