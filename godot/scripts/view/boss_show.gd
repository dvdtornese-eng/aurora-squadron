class_name BossShow
extends RefCounted
## Lo spettacolo di un boss: arrivo, ruggito, corazza che salta, carica dell'attacco speciale, agonia e scoppio finale, e i suoi
## pericoli (BossHazards). Solo figura: legge la partita e i suoi segnali. I cartellini con il nome li scrive HudBoss.

const DEATH := 2.8
const SPLAT := 0.8

var hazards := BossHazards.new()
var chunks := BossChunks.new()

## Strato a terra (buio, ombra dell'arrivo) e strato di luce in aria.
var _ground := Node2D.new()
var _light := Node2D.new()
## Polvere o schiuma intorno a chi arriva per terra o dal mare.
var _mist := Node2D.new()
var _misty := false
## Vero quando un mezzo di terra si trova in acqua: è anfibio, e intorno gli si vede la schiuma.
var _wading := false
var _batch := BossBatch.new()
var _shade: Sprite2D
var _shade_material: ShaderMaterial
var _sim: Sim
var _view: BossView
var _seen: Boss
var _phase := Boss.Phase.FIGHT
var _t := 0.0
## Secondi rimasti della carica e del lampo del ruggito e del botto finale.
var _charge := 0.0
var _roar := 0.0
var _boom := 0.0
var _boom_at := Vector2.ZERO
## Chiazze d'inchiostro rimaste dove è scoppiato: posto, grandezza e secondi rimasti (x, y, raggio, tempo).
var _splats: Array[Vector4] = []
var _roar_at := Vector2.ZERO
var _beat := 0.0
var _darkness := 0.0


## `shadows` è lo strato delle ombre, `air` quello degli aerei, `after` il nodo dopo il quale stanno i pericoli.
func setup(shadows: Node2D, air: Node2D, after: Node) -> void:
	shadows.add_child(_ground)
	shadows.add_child(hazards.under)
	_ground.draw.connect(_draw_ground)
	after.add_sibling(hazards.over)
	hazards.over.add_sibling(hazards.light)
	hazards.light.add_sibling(_mist)
	_mist.add_sibling(chunks)
	_mist.draw.connect(_draw_mist)
	chunks.add_sibling(_light)
	_light.material = Rig.light()
	_light.draw.connect(_draw_light)


## A schermo nero, prima di un quadro con un boss.
func prepare(stage: StageData) -> void:
	if not stage.has_boss():
		return
	BossArt.prepare(stage.boss_type)
	if stage.boss_after != &"":
		BossArt.prepare(stage.boss_after)


func bind(s: Sim) -> void:
	_sim = s
	s.boss_phase.connect(_on_phase)
	s.boss_special.connect(_on_special)
	s.boss_blast.connect(_on_blast)
	s.boss_dying.connect(_on_dying)
	s.boss_destroyed.connect(_on_destroyed)


func clear() -> void:
	hazards.clear()
	chunks.clear()
	_view = null
	_seen = null
	_charge = 0.0
	_roar = 0.0
	_boom = 0.0
	_darkness = 0.0
	_drop_shade()
	_splats.clear()
	_misty = false
	_mist.queue_redraw()
	_ground.queue_redraw()
	_light.queue_redraw()


func update(delta: float, view: BossView) -> void:
	if _sim == null:
		return
	_t += delta
	_view = view
	var b := _sim.boss
	if view != null:      # la stessa luce dello scenario che ha il boss
		var tint := (view.get_parent() as CanvasItem).modulate
		_mist.modulate = tint
		chunks.modulate = tint
	hazards.update(delta, _sim)
	chunks.update(delta)
	if b != _seen:
		_seen = b
		_phase = Boss.Phase.ENTER if b != null else Boss.Phase.FIGHT
		if b == null:
			_drop_shade()
	if b != null:
		match b.phase:
			Boss.Phase.ENTER:
				_enter(b, delta)
			Boss.Phase.FIGHT:
				if _phase == Boss.Phase.ENTER:
					_do_roar(b)
			Boss.Phase.DYING:
				_agony(b, delta)
		_phase = b.phase
	var arriving := b != null and b.phase == Boss.Phase.ENTER and b.place != Boss.Place.AIR
	for i in range(_splats.size() - 1, -1, -1):
		_splats[i].w -= delta
		if _splats[i].w <= 0.0:
			_splats.remove_at(i)
	_wading = b != null and b.place == Boss.Place.LAND and b.phase != Boss.Phase.DYING and _sim.terrain.is_water(b.x, _sim.scroll + K.H - b.y)
	if arriving or _wading or _misty or not _splats.is_empty():
		_misty = arriving or _wading or not _splats.is_empty()
		_mist.queue_redraw()
	var dark := 0.3 if b != null and b.phase == Boss.Phase.ENTER else 0.0
	var was := _darkness
	_darkness = move_toward(_darkness, dark, delta * 0.6)
	if was > 0.0 or _darkness > 0.0:
		_ground.queue_redraw()
	var lit := _charge > 0.0 or _roar > 0.0 or _boom > 0.0 or b != null and b.phase == Boss.Phase.DYING
	_charge = maxf(0.0, _charge - delta)
	_roar = maxf(0.0, _roar - delta)
	_boom = maxf(0.0, _boom - delta)
	if lit or _charge > 0.0:
		_light.queue_redraw()


# ================= arrivo =================

## Prima del boss si vede che cosa sta arrivando: un'ombra enorme dal cielo, una massa sotto l'acqua, il terreno che trema.
func _enter(b: Boss, delta: float) -> void:
	var k := clampf(b.t / 3.0, 0.0, 1.0)
	if _shade == null and b.place != Boss.Place.LAND:      # per terra l'ombra c'è già, e il resto lo fa la polvere
		_make_shade(b)
	var e := SpriteLibrary.get_entry(b.look if b.look != &"" else b.type)
	var at := Vector2(b.x, b.y)
	var stop := Vector2(b.x, b.hover_y)
	match b.place:
		Boss.Place.AIR:      # passa sopra il campo, grande, prima di scendere al suo posto
			var pass_k := smoothstep(0.0, 0.85, k)
			_shade.position = Vector2(b.x + 26.0 * (1.0 - k), lerpf(-190.0, _sim.field_h * 0.78, pass_k) - (_sim.field_h * 0.78 - stop.y - 40.0) * smoothstep(0.55, 1.0, k))
			_shade.scale = Vector2.ONE * e.scale * lerpf(2.1, 1.05, smoothstep(0.4, 1.0, k))
			_shade.modulate.a = smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.82, 1.0, k))
		Boss.Place.SEA:
			_shade.position = stop + Vector2(0.0, 24.0 * (1.0 - k))
			_shade.scale = Vector2.ONE * e.scale * lerpf(1.55, 1.1, k)
			_shade.modulate.a = 0.6 * smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.6, 0.95, k))
	_beat -= delta
	if _beat > 0.0 or k < 0.08 or k > 0.92:
		return
	match b.place:
		Boss.Place.SEA:
			_beat = 0.24
			var off := Vector2(randf_range(-1.0, 1.0) * b.half_w * 1.3, randf_range(-1.0, 1.0) * b.half_h * 0.7)
			Vfx.play(&"splash_large", stop + off, randf_range(0.5, 1.0))
		Boss.Place.LAND:
			_beat = 0.2
			var side := 1.0 if randf() < 0.5 else -1.0
			Vfx.play(&"impact_ground", at + Vector2(side * b.half_w * randf_range(0.8, 1.2), randf_range(-0.6, 0.9) * b.half_h), randf_range(2.0, 3.4))
			Vfx.shake(0.12)
		Boss.Place.AIR:
			_beat = 0.34
			Vfx.shake(0.07 + 0.12 * k)


func _make_shade(b: Boss) -> void:
	var e := SpriteLibrary.get_entry(b.look if b.look != &"" else b.type)
	if _shade_material == null:
		_shade_material = ShaderMaterial.new()
		_shade_material.shader = ActorView.SHADOW
		_shade_material.set_shader_parameter(&"strength", 0.6)
		_shade_material.set_shader_parameter(&"blur", 3.0)
	_shade = ActorView.make_sprite(e, _ground.get_parent(), false)
	_shade.material = _shade_material
	_shade.modulate.a = 0.0


func _drop_shade() -> void:
	if _shade != null:
		_shade.queue_free()
		_shade = null


## Arrivato: ruggisce, e l'aria si sposta.
func _do_roar(b: Boss) -> void:
	_drop_shade()
	var at := Vector2(b.x, b.y + b.core_y)
	_roar = 0.7
	_roar_at = at
	Vfx.shockwave(at, 430.0, 0.04, 0.75)
	Vfx.shake(1.0)
	Vfx.hit_stop(0.07)
	Vfx.flash(Color(1.0, 0.86, 0.66, 0.28), 0.22)
	for side: float in [-1.0, 1.0]:
		var p := Vector2(b.x + side * b.half_w * 0.8, b.y + b.half_h * 0.2)
		match b.place:
			Boss.Place.SEA:
				Vfx.play(&"splash_large", p, 1.5)
			Boss.Place.LAND:
				Vfx.play(&"impact_ground", p, 4.5)
			_:
				Vfx.play(&"smoke_puff", p, 2.2)


# ================= scontro =================

func _on_phase(b: Boss, stage: int) -> void:
	var at := Vector2(b.x, b.y)
	chunks.burst(b, at, 14 if stage == 1 else 20, 1.0)
	Vfx.flash(Color(1.0, 0.82, 0.55, 0.45), 0.25)
	Vfx.shockwave(at, 300.0, 0.035, 0.6)
	Vfx.shake(0.9)
	Vfx.hit_stop(0.09)
	for i in 2 + stage:
		var off := Vector2(randf_range(-0.7, 0.7) * b.half_w, randf_range(-0.5, 0.5) * b.half_h)
		Vfx.play(&"explosion_fighter" if i > 0 else &"explosion_bomber", at + off, 0.9)
	_roar = 0.5
	_roar_at = at
	if _view is RigBossView:      # fuoco e fumo che restano sullo scafo
		var rig := _view as RigBossView
		var side := 1.0 if stage == 1 else -1.0
		rig.scorch(Vector2(b.half_w * 0.5 * side, b.half_h * 0.1), 1.2)
		rig.scorch(Vector2(-b.half_w * 0.3 * side, -b.half_h * 0.3), 0.8)


func _on_special(b: Boss, _title: String) -> void:
	_charge = 1.1
	Vfx.shockwave(Vector2(b.x, b.y + b.core_y), 130.0, 0.018, 0.5)
	Vfx.shake(0.35)


## Scoppia una bomba del boss. Ne cadono a gruppi: la scossa e i pezzi grossi solo per la prima.
func _on_blast(at: Vector2, radius: float) -> void:
	var b := _sim.boss
	if b == null:
		return
	var size := radius / 30.0
	if b.type == &"octopus":
		_splats.append(Vector4(at.x, at.y, radius, SPLAT))
		Vfx.play(&"impact_water", at, size * 1.6)
	elif b.place == Boss.Place.SEA:
		Vfx.play(&"impact_water", at, size * 2.4)
		Vfx.play(&"explosion_small", at, size * 0.9)
		if int(at.x + at.y) % 3 == 0:      # una colonna d'acqua ogni tanto: tante insieme sembrano bolle
			Vfx.play(&"splash_large", at, size * 0.7)
	else:
		Vfx.play(&"explosion_ground_small", at, size * 1.15)
		Vfx.play(&"explosion_small", at + Vector2(0.0, -6.0), size * 0.9)


# ================= fine =================

func _on_dying(b: Boss) -> void:
	var at := Vector2(b.x, b.y)
	chunks.burst(b, at, 10, 0.9, 0.5)
	Vfx.flash(Color(1.0, 0.97, 0.9, 0.75), 0.3)
	Vfx.hit_stop(0.09)
	Vfx.shockwave(at, 240.0, 0.03, 0.5)
	Vfx.shake(1.0)
	_beat = 0.25


## L'agonia: a ogni schianto si stacca qualcos'altro, e da dentro esce sempre più luce.
func _agony(b: Boss, delta: float) -> void:
	_beat -= delta
	if _beat > 0.0:
		return
	var k := clampf(b.death_t / DEATH, 0.0, 1.0)
	_beat = lerpf(0.3, 0.14, k) * (1.6 if Settings.reduced_motion else 1.0)
	var off := Vector2(randf_range(-0.55, 0.55) * b.half_w, randf_range(-0.5, 0.5) * b.half_h)
	chunks.burst(b, Vector2(b.x, b.y) + off, 3, 0.8 + 0.4 * k, 0.2, 0.9)
	if randf() < 0.45:
		Vfx.play(&"explosion_bomber", Vector2(b.x, b.y) + off, 0.6 + 0.4 * k)
	Vfx.shake(0.2 + 0.25 * k)


func _on_destroyed(b: Boss) -> void:
	var at := Vector2(b.x, b.y)
	chunks.burst(b, at, 26, 1.5, 0.75, 1.3)
	chunks.burst(b, at, 16, 0.8, 0.5, 0.75)
	_boom = 0.9
	_boom_at = at
	Vfx.play(&"explosion_bomb", at, 1.3)
	for side: float in [-1.0, 1.0]:
		Vfx.play(&"explosion_bomber", at + Vector2(side * b.half_w * 0.6, side * 14.0), 1.3)
	Vfx.shockwave(at, 520.0, 0.055, 0.9)
	Vfx.flash(Color(1.0, 0.93, 0.78, 0.8), 0.45)
	Vfx.shake(1.0)
	Vfx.hit_stop(0.09)


# ================= disegno =================

## L'inchiostro schizza in gocce tonde che si allargano e si assottigliano.
func _draw_splats() -> void:
	if _splats.is_empty():
		return
	for s in _splats:
		var k := 1.0 - s.w / SPLAT
		var out := 1.0 - (1.0 - k) * (1.0 - k)
		var seed := int(s.x * 5.0 + s.y)
		for i in 11:
			var h := BossArt.hash01(seed, i)
			var dir := Vector2.from_angle(i * TAU / 11.0 + h * 0.8)
			var far := s.z * (0.3 + 0.9 * h) * out
			_batch.puff(Vector2(s.x, s.y) + dir * far, s.z * (0.16 + 0.22 * h) * (1.0 - 0.6 * k), Color(1, 1, 1, minf(1.0, (1.0 - k) * 2.0)), i)
		_batch.puff(Vector2(s.x, s.y), s.z * 0.7 * (1.0 - 0.3 * k), Color(1, 1, 1, maxf(0.0, 1.0 - k * 1.6)), seed)
	_batch.flush(_mist, BossArt.puff(BossArt.Kind.INK))


## Nuvoloni che ribollono lungo i fianchi e davanti: chi arriva per terra solleva polvere, chi emerge fa schiuma.
func _draw_mist() -> void:
	_draw_splats()
	var b := _sim.boss if _sim != null else null
	if b == null or b.place == Boss.Place.AIR or b.phase != Boss.Phase.ENTER and not _wading:
		return
	var k := clampf(b.t / 3.0, 0.0, 1.0)
	var on := 0.8 if _wading else smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.72, 1.0, k))
	if on <= 0.0:
		return
	var at := Vector2(b.x, b.y)
	for i in 46:
		var h := BossArt.hash01(i, 3)
		var g := BossArt.hash01(i, 11)
		var p := fposmod(_t * (0.7 + 0.5 * h) + g, 1.0)
		var a := lerpf(-0.25, 1.25, (i + h) / 46.0) * PI
		var dir := Vector2.from_angle(a)
		var from := at + dir * Vector2(b.half_w, b.half_h) * (0.86 + 0.2 * g)
		var wet := b.place == Boss.Place.SEA or _wading
		var fade := on * sin(p * PI) * (0.75 if wet else 1.0)
		_batch.puff(from + dir * p * 34.0 + Vector2(0.0, -p * 10.0), (7.0 + 13.0 * h) * (0.55 + p), Color(1, 1, 1, fade * 0.92), i)
	_batch.flush(_mist, BossArt.puff(BossArt.Kind.DUST if b.place == Boss.Place.LAND and not _wading else BossArt.Kind.WATER))


func _draw_ground() -> void:
	if _darkness > 0.0:
		_ground.draw_rect(Rect2(-80.0, -80.0, K.W + 160.0, 900.0), Color(0.01, 0.02, 0.05, _darkness))


func _draw_light() -> void:
	var glow := BossArt.glow()
	var b := _sim.boss if _sim != null else null
	var calm := Settings.reduced_flashes
	if _roar > 0.0:      # l'aria che si sposta: un anello sottile e veloce, che non si confonde con quelli che feriscono
		var k := 1.0 - _roar / 0.7
		var r := 30.0 + 250.0 * (1.0 - (1.0 - k) * (1.0 - k))
		_light.draw_arc(_roar_at, r, 0.0, TAU, 56, Color(1.0, 0.92, 0.8, 0.3 * (1.0 - k)), 7.0 * (1.0 - k) + 1.0, true)
		_light.draw_arc(_roar_at, r * 0.72, 0.0, TAU, 48, Color(1.0, 0.8, 0.55, 0.18 * (1.0 - k)), 3.0, true)
	if _charge > 0.0 and b != null:
		var at := Vector2(b.x, b.y + b.core_y)
		var k := 1.0 - _charge / 1.1
		var color := BossArt.tint(BossArt.theme_of(b.type))
		var pulse := 1.0 if calm else 0.82 + 0.18 * sin(_t * 30.0)
		_blot(glow, at, (30.0 + 55.0 * k) * pulse, Color(color, 0.75))
		_blot(glow, at, (10.0 + 18.0 * k) * pulse, Color(1.0, 1.0, 0.95, 0.9))
		for i in 14:      # scintille risucchiate verso il cuore
			var u := fposmod(_t * 1.7 + i * 0.137, 1.0)
			var dir := Vector2.from_angle(i * 2.4 + 0.3)
			var far := lerpf(115.0, 12.0, u * u)
			_light.draw_line(at + dir * far, at + dir * (far + 16.0 * u), Color(color, u), 2.4 * u + 0.4, true)
	if b != null and b.phase == Boss.Phase.DYING:
		var k := clampf(b.death_t / DEATH, 0.0, 1.0)
		var at := Vector2(b.x, b.y)
		var color := Color(1.0, 0.66, 0.25)
		_blot(glow, at, b.half_w * (0.4 + 1.0 * k), Color(color, 0.25 + 0.45 * k))
		for i in 7:      # fasci di luce che bucano lo scafo, uno dopo l'altro
			var born := 0.2 + i * 0.11
			if k < born:
				continue
			var grow := clampf((k - born) * 4.0, 0.0, 1.0)
			var a := i * 2.39 + 0.4 + (0.0 if Settings.reduced_motion else k * 0.6)
			var dir := Vector2.from_angle(a)
			var from := at + dir * 8.0
			var tip := at + dir * (b.half_w * 1.1 + 60.0 * k) * grow
			var side := dir.orthogonal() * (7.0 + 9.0 * k)
			var bright := (0.55 if calm else 0.55 + 0.25 * sin(_t * 23.0 + i * 3.0)) * grow
			_light.draw_polygon(PackedVector2Array([from, tip + side, tip - side]),
					PackedColorArray([Color(1.0, 0.95, 0.75, bright), Color(color, 0.0), Color(color, 0.0)]))
		_blot(glow, at, 16.0 + 34.0 * k, Color(1.0, 0.96, 0.8, 0.5 + 0.5 * k))
	if _boom > 0.0:
		var k := 1.0 - _boom / 0.9
		var soft := 0.45 if calm else 1.0
		_blot(glow, _boom_at, 60.0 + 260.0 * k, Color(1.0, 0.72, 0.35, (1.0 - k) * (1.0 - k) * soft))
		_blot(glow, _boom_at, 40.0 + 90.0 * k, Color(1.0, 0.97, 0.85, maxf(0.0, 1.0 - k * 2.0) * soft))
		_light.draw_arc(_boom_at, 40.0 + 330.0 * sqrt(k), 0.0, TAU, 64, Color(1.0, 0.85, 0.6, 0.7 * (1.0 - k)), 14.0 * (1.0 - k) + 1.0, true)


func _blot(texture: Texture2D, at: Vector2, radius: float, color: Color) -> void:
	_light.draw_texture_rect(texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)
