extends Control
## Banco di ascolto: tutti gli eventi, i brani, la tensione e i volumi, da usare col tocco.

const Catalogo := preload("res://scripts/audio/catalogo.gd")
const Volumi := preload("res://scripts/audio/volumi.gd")
const Autoload := preload("res://scripts/audio/audio.gd")

const RADICE_VERA: String = "res://assets/audio/"
const RADICE_FINTI: String = "res://tests/audio/finti/"
const ALTEZZA: float = 48.0
const BRANI: Array[StringName] = [&"menu", &"hangar", &"teatro_01", &"teatro_02", &"teatro_03",
	&"teatro_04", &"teatro_05", &"teatro_06", &"teatro_07", &"teatro_08", &"teatro_09", &"teatro_10",
	&"teatro_11", &"teatro_12", &"teatro_13", &"teatro_14", &"teatro_15", &"teatro_20", &"boss_predoni", &"boss_mutanti",
	&"boss_macchine", &"boss_alieni", &"boss_octopus", &"allarme", &"vittoria", &"sconfitta", &"finale"]

@onready var _audio: Autoload = get_node("/root/Audio")

var _colonna: VBoxContainer
var _stato: Label
var _panorama: HSlider
var _transizione: OptionButton
var _raffica: Timer
var _ultima_fine: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var tema := Theme.new()
	tema.default_font_size = 15
	theme = tema
	# Senza i file veri si ascoltano i toni finti, se ci sono.
	if not ResourceLoader.exists(RADICE_VERA + "effetti/ui_sposta_1.wav") \
			and ResourceLoader.exists(RADICE_FINTI + "effetti/ui_sposta_1.wav"):
		_audio.imposta_radice(RADICE_FINTI)
	_audio.musica_finita.connect(_su_musica_finita)

	var sfondo := ColorRect.new()
	sfondo.color = Color(0.09, 0.12, 0.15)
	sfondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var pagina := VBoxContainer.new()
	pagina.set_anchors_preset(Control.PRESET_FULL_RECT, false)
	pagina.offset_left = 8.0
	pagina.offset_right = -8.0
	pagina.offset_top = 8.0
	add_child(pagina)
	_stato = Label.new()
	_stato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stato.custom_minimum_size.y = 66.0
	pagina.add_child(_stato)
	var scorri := ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.scroll_deadzone = 12
	pagina.add_child(scorri)
	_colonna = VBoxContainer.new()
	_colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(_colonna)

	_raffica = Timer.new()
	_raffica.wait_time = 0.15
	_raffica.timeout.connect(func() -> void: _audio.suona(&"arma_mitragliatrice", _dove()))
	add_child(_raffica)

	_sezione_musica()
	_sezione_volumi()
	_sezione_effetti()
	_sezione_cicli()


func _exit_tree() -> void:
	_audio.pausa(false)
	_audio.pericolo(false)


func _process(_delta: float) -> void:
	var m := _audio.lettore_musica
	var riga: String = "Brano: %s" % (m.corrente() if not m.corrente().is_empty() else &"nessuno")
	if not m.richiesto().is_empty():
		riga += " → %s" % m.richiesto()
	riga += "  %.1f s\nVoci: %d  Cicli: %d  Rubate: %d  Scartate: %d" % [m.posizione(), _audio.voci.attive(),
			_audio.cicli.quanti_attivi(), _audio.voci.rubate, _audio.voci.scartate]
	riga += "\n" + ("Toni finti di prova" if _audio.radice == RADICE_FINTI else "Suoni veri") + _ultima_fine
	_stato.text = riga


func _su_musica_finita(brano: StringName) -> void:
	_ultima_fine = " — finito: %s" % brano


func _dove() -> Vector2:
	var meta: Vector2 = get_viewport().get_visible_rect().size * 0.5
	return meta + Vector2(_panorama.value * meta.x, 0.0)


# --- Sezioni ----------------------------------------------------------------

func _sezione_musica() -> void:
	_titolo("Musica")
	_transizione = OptionButton.new()
	for nome: String in ["Cambia alla battuta", "Cambia subito", "Cambia in dissolvenza"]:
		_transizione.add_item(nome)
	_transizione.custom_minimum_size.y = ALTEZZA
	_colonna.add_child(_transizione)
	var griglia: GridContainer = _griglia()
	for brano: StringName in BRANI:
		_pulsante(griglia, brano, func() -> void:
			var come: Array[StringName] = [&"battuta", &"subito", &"sfuma"]
			_ultima_fine = ""
			_audio.musica(brano, come[_transizione.selected]))
	_pulsante(griglia, "Ferma musica", func() -> void: _audio.ferma_musica())
	_cursore("Tensione (calma → battaglia)", 0.0, 1.0, 0.0, func(v: float) -> void: _audio.tensione(v))
	var riga: GridContainer = _griglia()
	_interruttore(riga, "Pausa del gioco", func(si: bool) -> void: _audio.pausa(si))
	_interruttore(riga, "Vita bassa (pericolo)", func(si: bool) -> void: _audio.pericolo(si))


func _sezione_volumi() -> void:
	_titolo("Volumi")
	for bus: StringName in Volumi.BUS:
		_cursore(bus, 0.0, 1.0, _audio.leggi_volume(bus), func(v: float) -> void: _audio.volume(bus, v))
	var riga: GridContainer = _griglia()
	_interruttore(riga, "Muto", func(si: bool) -> void: _audio.muto(si), _audio.e_muto())


func _sezione_effetti() -> void:
	_titolo("Effetti")
	_panorama = _cursore("Posizione (sinistra ↔ destra)", -1.0, 1.0, 0.0, func(_v: float) -> void: pass)
	var riga: GridContainer = _griglia()
	_interruttore(riga, "Raffica continua", func(si: bool) -> void:
		if si:
			_raffica.start()
		else:
			_raffica.stop())
	_pulsante(riga, "Battaglia (20 colpi)", func() -> void:
		var nomi: Array[StringName] = [&"arma_mitragliatrice", &"nemico_mitragliatrice", &"impatto_metallo",
				&"esplosione_piccola", &"nemico_contraerea"]
		for i: int in 20:
			get_tree().create_timer(i * 0.07).timeout.connect(
					func() -> void: _audio.suona(nomi[i % nomi.size()], _dove())))
	var bus_visto: StringName = &""
	var griglia: GridContainer
	for e: Catalogo.Evento in _audio.catalogo.eventi.values():
		if Catalogo.e_ciclo(e.nome):
			continue
		if e.bus != bus_visto:
			bus_visto = e.bus
			_sottotitolo(bus_visto)
			griglia = _griglia()
		var b: Button = _pulsante(griglia, "%s (%d)" % [e.nome, e.varianti.size()],
				func() -> void: _audio.suona(e.nome, _dove()))
		if e.varianti.is_empty():
			b.modulate = Color(1.0, 0.5, 0.45)


func _sezione_cicli() -> void:
	_titolo("Cicli")
	_sottotitolo("Seguono la posizione scelta sopra")
	var segnaposto := Node2D.new()
	add_child(segnaposto)
	_panorama.value_changed.connect(func(_v: float) -> void: segnaposto.global_position = _dove())
	segnaposto.global_position = get_viewport_rect().size * 0.5
	var griglia: GridContainer = _griglia()
	var avviati: Array[StringName] = []
	for e: Catalogo.Evento in _audio.catalogo.eventi.values():
		if not Catalogo.e_ciclo(e.nome):
			continue
		var b: Button = _interruttore(griglia, e.nome, func(si: bool) -> void:
			if si:
				_audio.avvia_ciclo(e.nome, e.nome, segnaposto)
				avviati.append(e.nome)
			else:
				_audio.ferma_ciclo(e.nome)
				avviati.erase(e.nome))
		if e.varianti.is_empty():
			b.modulate = Color(1.0, 0.5, 0.45)
	var volume: Array[float] = [1.0]
	var tono: Array[float] = [1.0]
	var regola := func() -> void:
		for chiave: StringName in avviati:
			_audio.regola_ciclo(chiave, volume[0], tono[0])
	_cursore("Volume dei cicli", 0.0, 1.5, 1.0, func(v: float) -> void:
		volume[0] = v
		regola.call())
	_cursore("Giri del motore (tono)", 0.5, 1.8, 1.0, func(v: float) -> void:
		tono[0] = v
		regola.call())


# --- Mattoni ----------------------------------------------------------------

func _titolo(testo: String) -> void:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_colonna.add_child(l)


func _sottotitolo(testo: String) -> void:
	var l := Label.new()
	l.text = testo
	l.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
	_colonna.add_child(l)


func _griglia() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	_colonna.add_child(g)
	return g


func _pulsante(dove: Container, testo: String, azione: Callable) -> Button:
	var b := Button.new()
	b.text = testo
	b.custom_minimum_size.y = ALTEZZA
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 13)
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # così si può scorrere trascinando
	if azione.is_valid():
		b.pressed.connect(azione)
	dove.add_child(b)
	return b


func _interruttore(dove: Container, testo: String, azione: Callable, acceso: bool = false) -> Button:
	var b: Button = _pulsante(dove, testo, Callable())
	b.toggle_mode = true
	b.button_pressed = acceso
	b.toggled.connect(azione)
	return b


func _cursore(testo: String, minimo: float, massimo: float, valore: float, azione: Callable) -> HSlider:
	var l := Label.new()
	l.text = testo
	_colonna.add_child(l)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = massimo
	s.step = 0.01
	s.value = valore
	s.custom_minimum_size.y = ALTEZZA
	s.scrollable = false
	s.value_changed.connect(azione)
	_colonna.add_child(s)
	return s
