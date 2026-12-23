class_name FallingLayer
extends Node2D
## Aerei abbattuti: si spezzano nei loro pezzi bruciati oppure cadono in avvitamento. Solo figura: nessuna collisione.

const MAX_PIECES := 48
## Quanto rimpicciolisce chi cade verso il mare.
const FAR := 0.5
const SPIN_CHANCE := 0.3
const SPIN_TIME := 1.7
## Un aereo grande ci mette di più: secondi in più per ogni unità di apertura oltre 50.
const SPIN_TIME_BY_SPAN := 0.015
## Lo stesso per i pezzi di un aereo che si spezza: quelli di un bombardiere sono pesanti, cadono a lungo e girano piano.
const BREAK_TIME_BY_SPAN := 0.007
## Oltre questa apertura bruciano anche le ali e il motore, non solo il troncone di mezzo.
const BIG_SPAN := 100.0
const BURNING: Array[String] = ["mid", "wing_l", "wing_r", "engine"]


class Piece extends RefCounted:
	var node: Sprite2D
	var velocity: Vector2
	var turn: float
	var size: float
	var t := 0.0
	var life: float
	var smoke: VfxEmitter
	## Pezzo senza vernice: lo disegna lo strato insieme a quelli dello stesso foglio (_draw), il nodo gli dice solo dove.
	var sheet: Texture2D
	var part: Rect2
	## Solo per l'aereo intero: il giro completo come coppie (foglio, fotogramma), da ali in piano a ali in piano.
	var roll: Array[Vector2i] = []
	var roll_speed := 0.0
	var sheets: Array[Texture2D] = []
	## Vernice di ogni foglio, per chi ne ha.
	var paints: Array = []
	var counts: PackedInt32Array = []
	var sizes: PackedFloat32Array = []


var _pieces: Array[Piece] = []
var _free: Array[Sprite2D] = []


## `velocity` è quella che l'aereo aveva, in unità al secondo. Con `spin` cade intero in avvitamento, se ha i fotogrammi.
func add(view: AircraftView, velocity: Vector2, spin := randf() < SPIN_CHANCE) -> void:
	var info := view.entry.info
	if spin and info.has("roll"):
		_spin(view, velocity)
	elif info.has("debris"):
		_break(view, velocity)


func _spin(view: AircraftView, velocity: Vector2) -> void:
	var e := view.entry
	var p := _piece(e.scale, SPIN_TIME + maxf(0.0, float(e.info.span) - 50.0) * SPIN_TIME_BY_SPAN)
	p.sheets = [e.texture, SpriteLibrary.sheet(e, "roll")]
	p.counts = [e.frames, int(e.info.roll.frames)]
	p.paints = [view.paint.get(""), view.paint.get("roll")]
	for i in 2:
		p.sizes.append(e.size.x * p.counts[i] / p.sheets[i].get_width())
	var right := randf() < 0.5
	for i in range(e.level, e.frames):
		p.roll.append(Vector2i(0, i))
	for i in p.counts[1]:
		p.roll.append(Vector2i(1, i))
	for i in e.level:
		p.roll.append(Vector2i(0, i))
	p.roll_speed = p.roll.size() * randf_range(1.1, 1.6) * (1.0 if right else -1.0)
	p.node.position = view.position
	p.node.rotation = view.rotation
	p.velocity = velocity.rotated(randf_range(-0.35, 0.35))
	p.turn = randf_range(0.5, 1.1) * (1.0 if right else -1.0)
	_show_roll(p)
	p.smoke = Vfx.attach(&"smoke_heavy", p.node, Vector2.ZERO, clampf(float(e.info.span) / 45.0, 0.6, 2.0))


func _break(view: AircraftView, velocity: Vector2) -> void:
	scatter(view.entry, view.position, view.rotation, velocity, view.paint.get("debris"))


## I pezzi di un soggetto distrutto partono da dove si trovavano su di lui.
func scatter(e: SpriteLibrary.Entry, at: Vector2, angle: float, velocity: Vector2, paint: Material = null) -> void:
	if not e.info.has("debris"):
		return
	var sheet := SpriteLibrary.sheet(e, "debris")
	var pieces: Array = e.info.debris.parts
	var span := float(e.info.span)
	var heavy := clampf(50.0 / span, 0.15, 1.0)
	for i in pieces.size():
		var d: Dictionary = pieces[i]
		var from := Vector2(d.x, d.y).rotated(angle)
		var p := _piece(1.0 / float(e.info.debris.get("scale", e.info.scale)), randf_range(0.9, 1.5) + maxf(0.0, span - 50.0) * BREAK_TIME_BY_SPAN)
		p.part = Rect2(d.rect[0], d.rect[1], d.rect[2], d.rect[3])
		if paint == null:
			p.sheet = sheet
		else:
			p.node.texture = sheet
			p.node.material = paint
			p.node.region_enabled = true
			p.node.region_rect = p.part
		p.node.position = at + from
		p.node.rotation = angle
		p.velocity = velocity * 0.7 + from.normalized() * randf_range(25.0, 60.0) + Vector2.from_angle(randf() * TAU) * 14.0
		p.turn = randf_range(1.5, 6.0) * heavy * (1.0 if randf() < 0.5 else -1.0)
		if d.name == "mid" or span > BIG_SPAN and d.name in BURNING:
			p.smoke = Vfx.attach(&"smoke_heavy" if span > BIG_SPAN else &"smoke_light", p.node, Vector2.ZERO, clampf(span / 45.0, 0.6, 2.0))


func _piece(size: float, life: float) -> Piece:
	if _pieces.size() >= MAX_PIECES:
		_drop(0)
	var p := Piece.new()
	p.node = _free.pop_back() if not _free.is_empty() else Sprite2D.new()
	if p.node.get_parent() == null:
		add_child(p.node)
	p.node.visible = true
	p.node.region_enabled = false
	p.node.hframes = 1
	p.node.frame = 0
	p.node.modulate = Color.WHITE
	p.node.material = null
	p.node.scale = Vector2.ONE * size
	p.size = size
	p.life = life
	_pieces.append(p)
	return p


func _show_roll(p: Piece) -> void:
	var f := p.roll[posmod(int(p.t * p.roll_speed), p.roll.size())]
	var sheet := p.sheets[f.x]
	if p.node.texture != sheet:
		p.node.frame = 0
		p.node.texture = sheet
		p.node.material = p.paints[f.x]
		p.node.hframes = p.counts[f.x]
		p.size = p.sizes[f.x]
	p.node.frame = f.y


## `drift` è lo scorrere del terreno: più un pezzo è caduto, più si muove con lui.
func update(delta: float, drift: float) -> void:
	for i in range(_pieces.size() - 1, -1, -1):
		var p := _pieces[i]
		p.t += delta
		var k := p.t / p.life
		if k >= 1.0:
			if not p.roll.is_empty():
				Vfx.play(&"explosion_small", p.node.position, 0.6)
				Audio.suona(&"esplosione_piccola", p.node.position, 0.6)
			_drop(i)
			continue
		p.node.position += (p.velocity * (1.0 - 0.6 * k) + Vector2(0.0, drift * k)) * delta
		p.node.rotation += p.turn * delta
		if not p.roll.is_empty():
			_show_roll(p)
		p.node.scale = Vector2.ONE * p.size * lerpf(1.0, FAR, k * k)
		var dark := 1.0 - 0.45 * k
		p.node.modulate = Color(dark, dark, dark, clampf((1.0 - k) * 5.0, 0.0, 1.0))
	queue_redraw()


## I nodi con tinte diverse costano un disegno l'uno; qui la tinta viaggia con il pezzo, e un foglio intero ne costa uno.
func _draw() -> void:
	var sheets: Dictionary[Texture2D, Array] = {}
	for p in _pieces:
		if p.sheet != null:
			sheets.get_or_add(p.sheet, []).append(p)
	for sheet: Texture2D in sheets:
		for p: Piece in sheets[sheet]:
			draw_set_transform(p.node.position, p.node.rotation, p.node.scale)
			draw_texture_rect_region(sheet, Rect2(-p.part.size / 2.0, p.part.size), p.part, p.node.modulate)


func _drop(i: int) -> void:
	var p := _pieces[i]
	if p.smoke != null:
		p.smoke.stop()
	p.node.visible = false
	p.node.texture = null
	_free.append(p.node)
	_pieces.remove_at(i)


func clear() -> void:
	for i in range(_pieces.size() - 1, -1, -1):
		_drop(i)
