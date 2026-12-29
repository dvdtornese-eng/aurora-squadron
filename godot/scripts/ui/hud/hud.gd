class_name Hud
extends Control
## Tutto ciò che si vede sopra il gioco mentre si vola. Legge Sim, non lo cambia.

const FIELD := 1080.0

var ui: GameUI
var sim: Sim

@onready var pops: HudPops = $Pops
@onready var tint: ColorRect = $Tint
@onready var gauges: HudGauges = $Gauges
@onready var objective: HudObjective = $Objective
@onready var sortie: HudSortie = $Sortie
@onready var cards: HudCards = $Cards
@onready var radio: HudRadio = $Radio
@onready var banner: HudBanner = $Banner
@onready var tutorial: HudTutorial = $Tutorial
@onready var pause_button: HudButton = $Pause
@onready var bomb_button: HudButton = $Bomb
@onready var missile_button: HudButton = $Missiles
@onready var special_button: HudButton = $Special
@onready var fps: Label = $Fps

## I cartellini dei boss (nome, fase, attacco speciale, distrutto).
var boss_card := HudBoss.new()

var _edge := 0.0
var _t := 0.0


func _ready() -> void:
	theme = UiStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(arrange)
	Settings.changed.connect(_on_setting)
	cards.radio = radio
	radio.cards = cards
	banner.add_sibling(boss_card)
	arrange()


func bind(s: Sim) -> void:
	sim = s
	pops.sim = s
	gauges.bind(s)
	objective.sim = s
	sortie.sim = s
	banner.sim = s
	boss_card.bind(s)
	cards.bind(s)
	radio.bind(s)
	tutorial.sim = s
	arrange()


func button_at(at: Vector2) -> bool:
	return [pause_button, bomb_button, missile_button, special_button, tutorial.skip].any(func(b: HudButton) -> bool: return b.is_visible_in_tree() and b.get_global_rect().has_point(at))


func _on_setting(key: StringName) -> void:
	if key == &"left_handed" or key == &"show_fps":
		arrange()


func arrange() -> void:
	if not is_node_ready() or size.x < 1.0:
		return
	var area := ui.page_area() if ui != null else Rect2(Vector2.ZERO, size)
	var c := size.x / 2.0
	var field := FIELD / scale.x      # sul telefono in orizzontale gli strumenti sono ingranditi, il campo no
	# Sugli schermi larghi gli strumenti stanno di fianco al campo, non sopra.
	var left := maxf(area.position.x, c - field / 2.0 - 430.0) + 34.0
	var right := minf(area.end.x, c + field / 2.0 + 430.0) - 34.0
	var top := area.position.y + 22.0
	gauges.left = left
	gauges.right = right
	gauges.centre = c
	gauges.top = top
	pops.top = top
	pops.gauges = gauges
	pops.radio = radio
	objective.centre = c
	objective.top = top
	sortie.centre = c
	sortie.top = top
	banner.centre = c
	banner.y = size.y * 0.36
	boss_card.centre = c
	boss_card.top = top
	boss_card.middle = size.y * 0.42
	cards.card_at = Vector2(left - 6.0, top + 290.0)
	radio.left = left - 6.0
	radio.top = top + 286.0
	radio.margin = c - field / 2.0 - radio.left - 20.0
	# Di lato c'è posto: il cartello dell'addestramento sta fuori dal campo, dove non copre gli aerei che entrano.
	var beside := area.end.x - (c + field / 2.0) >= HudTutorial.WIDTH + 60.0
	tutorial.centre = c + field / 2.0 + 30.0 + HudTutorial.WIDTH / 2.0 if beside else c
	tutorial.y = top + 170.0
	pause_button.size = Vector2(124, 124)
	pause_button.position = Vector2(right - 116.0, top - 8.0)
	var big := 196.0
	var bottom := area.end.y - big - 44.0
	var a := Vector2(left - 8.0, bottom)
	var b := Vector2(right - big + 8.0, bottom)
	for pair: Array in [[bomb_button, b if Settings.left_handed else a], [missile_button, a if Settings.left_handed else b]]:
		pair[0].size = Vector2(big, big)
		pair[0].position = pair[1]
	# La mossa speciale sta sopra i missili, dallo stesso lato: è il pollice che non guida.
	special_button.size = Vector2(big, big)
	special_button.position = missile_button.position - Vector2(0.0, big + 74.0)
	fps.visible = Settings.show_fps
	fps.position = Vector2(c - 100.0, area.end.y - 50.0)
	update_hints()


func update_hints() -> void:
	if ui == null:
		return
	tutorial.device = ui.device
	bomb_button.hint = [Glyph.MOUSE_RIGHT, null, Bindings.key_name(&"bomb"), Bindings.button(&"bomb")][ui.device]
	missile_button.hint = [Glyph.MOUSE_LEFT, null, Bindings.key_name(&"missiles"), Bindings.button(&"missiles")][ui.device]
	special_button.hint = [null, null, Bindings.key_name(&"special"), Bindings.button(&"special")][ui.device]
	tutorial.skip.hint = [null, null, "TAB", JOY_BUTTON_BACK][ui.device]


func _process(delta: float) -> void:
	if sim == null or not visible:
		return
	_t += delta
	bomb_button.maximum = sim.pilot.max_bombs
	bomb_button.count = sim.bombs
	missile_button.maximum = sim.pilot.max_missiles
	missile_button.count = sim.missile_stock
	# Durante la mossa l'anello si svuota; piena, il pulsante chiama.
	var running := sim.special_t > 0.0
	special_button.charge = sim.special_t / sim.special_time if running else sim.charge
	special_button.pulse = not running and sim.charge >= 1.0 and sim.playing
	special_button.tint = sim.pilot.accent
	special_button.visible = sim.tutorial == null and sim.pilot.special_rank > 0      # senza potere niente bottone
	var step := tutorial.step()
	bomb_button.pulse = step == &"bomb"
	missile_button.pulse = step == &"missiles"
	gauges.hush = boss_card.busy()
	boss_card.make_room(radio.visible and radio.face.visible)
	pops.top = gauges.top + (110.0 if boss_card.busy() else 0.0)
	_uncover_plane(delta)
	if fps.visible:
		fps.text = "%d FPS" % Engine.get_frames_per_second()
	_update_tint(delta)


## L'aereo può volare anche negli angoli: il pulsante che lo coprirebbe diventa trasparente.
func _uncover_plane(delta: float) -> void:
	var at := get_viewport().get_canvas_transform() * Vector2(sim.player.x, sim.player.y)
	for b: HudButton in [pause_button, bomb_button, missile_button, special_button, tutorial.skip]:
		var over := sim.playing and b.get_global_rect().grow(50.0).has_point(at)
		b.modulate.a = move_toward(b.modulate.a, 0.3 if over else 1.0, delta * 5.0)


## Fin dove arrivano, dall'alto, gli strumenti a tutta larghezza.
func strip_end() -> float:
	return (gauges.top + HudGauges.BOSS_END) * scale.y if sim != null and sim.boss != null else 0.0


func _update_tint(delta: float) -> void:
	var want := clampf(sim.hurt_t * 2.0, 0.0, 1.0) * 0.62      # si deve sentire, non coprire i colpi in arrivo
	if sim.playing and sim.lives <= 1 and sim.phase != Sim.Phase.TUTORIAL:
		want = maxf(want, 0.34 if Settings.reduced_flashes else 0.30 + 0.12 * sin(_t * 4.0))
	_edge = want if want > _edge else lerpf(_edge, want, 1.0 - exp(-6.0 * delta))
	var flash := clampf(sim.flash_t * 1.6, 0.0, 0.75) * (0.0 if Settings.reduced_flashes else 1.0)
	tint.visible = _edge > 0.01 or flash > 0.01
	if tint.visible:
		var m: ShaderMaterial = tint.material
		m.set_shader_parameter(&"edge", _edge)
		m.set_shader_parameter(&"flash", flash)
