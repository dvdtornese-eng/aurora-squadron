extends Node
## Prove automatiche del sistema VFX. Il tempo è simulato a mano, quindi durano pochi secondi.
##   godot --headless --path . res://tests/vfx/test_vfx.tscn
## Esce con 0 se tutto passa, 1 altrimenti.

const STEP: float = 1.0 / 60.0

var _failed: int = 0
var _checks: int = 0
var _ground: Node2D
var _air: Node2D
var _camera: Camera2D


func _ready() -> void:
	Vfx.set_process(false)
	_ground = Node2D.new()
	_air = Node2D.new()
	_camera = Camera2D.new()
	_camera.offset = Vector2(3, -5)
	for n: Node in [_ground, _air, _camera]:
		add_child(n)
	for m: Dictionary in get_method_list():
		if (m.name as String).begins_with("test_"):
			Vfx.set_quality(Vfx.Quality.HIGH)
			Vfx.set_reduced_motion(false)
			Vfx.bind(_ground, _air, _camera, 2.0)
			await call(m.name)
			Vfx.unbind()
			await get_tree().process_frame
	print("%d controlli, %d falliti" % [_checks, _failed])
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("FALLITO  ", what)


func _run(seconds: float) -> void:
	for i: int in ceili(seconds / STEP):
		Vfx._process(STEP)


func test_every_effect_plays_and_ends() -> void:
	for q: int in 4:
		Vfx.set_quality(q as Vfx.Quality)
		for id: StringName in Vfx.effect_ids():
			Vfx.play(id, Vector2(200, 300), 1.0, 0.4, Vector2(20, 90))
			_run(STEP * 2)
			_check(Vfx.stats().particles > 0 or Vfx.stats().queued > 0, "%s in qualità %d non produce nulla" % [id, q])
			Vfx.clear()
	for id: StringName in Vfx.effect_ids():
		Vfx.play(id, Vector2(200, 300))
	_run(22.0)
	var s: Dictionary = Vfx.stats()
	_check(s.particles == 0 and s.queued == 0 and s.waves == 0, "restano effetti accesi: %s" % s)
	for stage: VfxStage in [Vfx._ground, Vfx._air]:
		for f: VfxField in stage.fields.values():
			_check(not f.visible, "%s resta visibile da vuoto" % f.name)


func test_pool_creates_no_nodes() -> void:
	Vfx.play(&"explosion_boss", Vector2.ZERO)
	_run(0.1)
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i: int in 300:
		Vfx.play(&"explosion_fighter", Vector2(i, i))
		Vfx.play(&"impact_metal", Vector2(i, i))
		_run(STEP)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "le esplosioni creano nodi")


func test_overload_stays_in_capacity() -> void:
	for i: int in 400:
		Vfx.play(&"explosion_boss", Vector2.ZERO)
	var total: int = 0
	for f: VfxField in Vfx._air.fields.values():
		total += f._capacity
		_check(f.alive(Vfx._now) <= f._capacity, "serbatoio superato in %s" % f.name)
	_check(Vfx._air.alive(Vfx._now) <= total, "troppe particelle vive")


func test_shake_decays_without_residue() -> void:
	for i: int in 50:
		Vfx.shake(0.8, Vector2.DOWN if i == 0 else Vector2.ZERO)
	_check(Vfx.shake_state.trauma <= 1.0, "la scossa si accumula oltre il tetto")
	var peak: float = 0.0
	for i: int in 120:
		Vfx._process(STEP)
		peak = maxf(peak, _camera.offset.distance_to(Vector2(3, -5)))
	_check(peak > 1.0, "la scossa non si vede")
	_check(peak < VfxShake.MAX_OFFSET * 2.0 * 2.5, "scossa troppo forte: %.1f" % peak)
	_check(_camera.offset == Vector2(3, -5), "la camera non torna al suo posto: %s" % _camera.offset)
	_check(_camera.rotation == 0.0, "la camera resta inclinata")


func test_hit_stop_has_a_budget() -> void:
	var frozen: float = 0.0
	for i: int in 180:
		Vfx.hit_stop(0.09)
		Vfx._process(STEP)
		if Vfx.time_scale < 1.0:
			frozen += STEP
	_check(frozen > 0.05, "il fermo immagine non parte")
	_check(frozen < 1.0, "con richieste continue il gioco resta fermo troppo: %.2f s su 3" % frozen)
	_run(0.3)
	_check(Vfx.time_scale == 1.0, "il tempo non torna normale")
	_run(1.0)
	Vfx.hit_stop(0.09)
	Vfx.clear()
	_check(Vfx.time_scale == 1.0, "clear() non sblocca il fermo immagine")


func test_flash_rate_is_safe() -> void:
	var starts: int = 0
	var last: float = 0.0
	for i: int in 60:
		if i % 5 == 0:      # dodici richieste in un secondo, ognuna già spenta quando arriva la successiva
			Vfx.flash(Color(1, 1, 1, 0.6), 0.04)
		Vfx._process(STEP)
		var a: float = Vfx._screen._flash_alpha
		if a > last:
			starts += 1
		last = a
	_check(starts >= 1 and starts <= 3, "lampi in un secondo: %d" % starts)


func test_emitters_follow_and_release() -> void:
	var plane := Node2D.new()
	_air.add_child(plane)
	var ids: Array[StringName] = Vfx.emitter_ids()
	for id: StringName in ids:
		Vfx.attach(id, plane)
	for i: int in 60:
		plane.position.x += 6.0
		Vfx._process(STEP)
	_check(Vfx.stats().particles > 20, "le scie non emettono")
	var nodes: int = _count(_air)
	plane.free()
	_run(3.0)
	_check(Vfx.stats().emitters == 0, "un emettitore sopravvive al suo aereo")
	await get_tree().process_frame
	_check(_count(_air) < nodes, "il nastro non viene liberato")


func test_engine_smoke_streams_backwards() -> void:
	var plane := Node2D.new()
	_air.add_child(plane)
	for id: StringName in [&"engine_smoke", &"engine_fire"]:
		for l: VfxLayer in Vfx._emitter_presets[id].layers:
			_check(l.speed.x < 0.0 and l.speed.y < 0.0 and l.cone < 45.0, "il fumo del motore non va all'indietro: %s" % id)
	plane.free()


func test_fresh_tracer_does_not_cross_the_plane() -> void:
	var t: VfxTracers = Vfx.tracers
	var style: int = t.style(&"player")
	t.begin()
	t.add(Vector2.ZERO, Vector2(0, -600), style, 1.0, 14.0)
	t.add(Vector2.ZERO, Vector2(0, -600), style)
	t.commit(0.0)
	var fresh: float = absf(t._buffer[5])
	var full: float = absf(t._buffer[VfxTracers.STRIDE + 5])
	_check(fresh < full and fresh * 2.0 <= maxf(14.0, t.styles[style].width * 2.0 * 2.2) + 0.01, "scia appena sparata troppo lunga: %.1f" % (fresh * 2.0))


func test_quality_scales_the_load() -> void:
	var counts: Array[int] = []
	for q: int in 4:
		Vfx.set_quality(q as Vfx.Quality)
		Vfx.clear()
		Vfx.play(&"explosion_bomber", Vector2.ZERO)
		counts.append(_spawned())
	_check(counts[0] < counts[1] and counts[1] < counts[2] and counts[2] < counts[3], "quantità per qualità: %s" % [counts])
	Vfx.set_quality(Vfx.Quality.LOW)
	Vfx.clear()
	Vfx.play(&"explosion_bomb", Vector2.ZERO)
	_check(Vfx.stats().waves == 0, "in qualità bassa parte la deformazione dello schermo")
	_check(Vfx._lights.all(func(l: PointLight2D) -> bool: return not l.visible), "in qualità bassa si accendono luci")


func test_reduced_motion() -> void:
	Vfx.set_reduced_motion(true)
	Vfx.play(&"explosion_boss", Vector2.ZERO)
	_check(Vfx.time_scale == 1.0, "fermo immagine con movimento ridotto")
	Vfx._process(STEP)
	_check(_camera.offset == Vector2(3, -5), "scossa con movimento ridotto")
	_check(Vfx._screen._flash_alpha < 0.2, "lampo troppo forte con movimento ridotto")


func test_hit_flash_resets() -> void:
	var a := Sprite2D.new()
	a.material = ShaderMaterial.new()
	(a.material as ShaderMaterial).shader = preload("res://shaders/vfx/sprite_fx.gdshader")
	var b: Sprite2D = a.duplicate()
	_air.add_child(a)
	_air.add_child(b)
	Vfx.hit_flash(a)
	Vfx.hit_flash(b)
	_check(a.get_instance_shader_parameter(&"hit_flash") > 0.5, "il lampo di colpo non parte")
	b.free()
	_run(0.2)
	_check(is_zero_approx(a.get_instance_shader_parameter(&"hit_flash")), "lo sprite resta bianco")
	_check(Vfx._flashing.is_empty(), "lampi non rilasciati")
	a.free()


func test_game_randomness_is_untouched() -> void:
	seed(1234)
	var expected: Array[int] = [randi(), randi(), randi()]
	seed(1234)
	var got: Array[int] = []
	for i: int in 3:
		Vfx.play(&"explosion_bomber", Vector2.ZERO)
		_run(0.1)
		got.append(randi())
	_check(got == expected, "gli effetti consumano i numeri casuali del gioco")


func test_scene_change_is_clean() -> void:
	Vfx.play(&"explosion_boss", Vector2.ZERO)
	Vfx.unbind()
	_check(not Vfx.is_bound(), "resta collegato dopo unbind")
	Vfx.play(&"explosion_fighter", Vector2.ZERO)     # senza scena non deve fare nulla né dare errori
	Vfx._process(STEP)
	var world := Node2D.new()
	add_child(world)
	Vfx.bind(world, world, null, 1.0)
	Vfx.play(&"explosion_fighter", Vector2.ZERO)
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	Vfx._process(STEP)
	_check(not Vfx.is_bound(), "resta collegato a una scena distrutta")
	Vfx.bind(_ground, _air, _camera, 2.0)
	Vfx.play(&"explosion_fighter", Vector2.ZERO)
	_check(_spawned() > 0, "dopo il cambio scena gli effetti non ripartono")


func test_density_recovers_after_long_fights() -> void:
	for i: int in 900:
		Vfx.play(&"explosion_fighter", Vector2.ZERO)
		if i % 6 == 0:
			Vfx._process(STEP)
	var plane := Node2D.new()
	_air.add_child(plane)
	Vfx.attach(&"smoke_light", plane)       # tiene occupato il campo, che così non si svuota mai
	_run(6.0)
	var pressure: float = Vfx._air.fields[VfxLayer.Field.FLIPBOOK].pressure(Vfx._now)
	_check(pressure < 0.2, "gli effetti restano diradati dopo la mischia: %.2f" % pressure)
	plane.free()


func test_calls_without_a_scene_leave_nothing_behind() -> void:
	Vfx.unbind()
	Vfx.hit_stop(0.09)
	Vfx.shake(1.0)
	_check(Vfx.time_scale == 1.0, "hit-stop senza scena: il menu resta al rallentatore")
	_check(Vfx.shake_state.trauma == 0.0, "la scossa passa al livello dopo")


func test_ground_freed_first() -> void:
	var g := Node2D.new()
	var a := Node2D.new()
	add_child(g)
	add_child(a)
	Vfx.bind(g, a, _camera, 2.0)
	Vfx.ambient(&"rain")
	Vfx.play(&"explosion_boss", Vector2.ZERO)
	_run(0.05)
	g.free()
	await get_tree().process_frame
	_check(Vfx.get_child_count() == 0, "pioggia e lampi restano dopo la scena: %d nodi" % Vfx.get_child_count())
	_check(Vfx.time_scale == 1.0 and _camera.offset == Vector2(3, -5), "tempo o camera restano alterati")
	a.free()


func test_camera_rotation_is_restored() -> void:
	Vfx.unbind()
	_camera.ignore_rotation = false
	_camera.rotation = 0.2
	Vfx.bind(_ground, _air, _camera, 2.0)
	Vfx.shake(1.0)
	_run(0.1)
	_check(not is_equal_approx(_camera.rotation, 0.2), "la camera non si inclina")
	Vfx.unbind()
	_check(is_equal_approx(_camera.rotation, 0.2), "la camera resta inclinata dopo unbind")
	_camera.rotation = 0.0
	_camera.ignore_rotation = true


func test_teleport_draws_no_streak() -> void:
	var plane := Node2D.new()
	_air.add_child(plane)
	Vfx.attach(&"vapor", plane)
	for i: int in 10:
		plane.position.x += 5.0
		Vfx._process(STEP)
	plane.visible = false
	Vfx._process(STEP)
	plane.position = Vector2(900, 900)
	plane.visible = true
	for i: int in 3:
		plane.position.x += 5.0
		Vfx._process(STEP)
	var ribbon: Line2D = Vfx._emitters[0]._ribbon
	var longest: float = 0.0
	for i: int in range(1, ribbon.get_point_count()):
		longest = maxf(longest, ribbon.get_point_position(i).distance_to(ribbon.get_point_position(i - 1)))
	_check(longest < 20.0, "striscia lunga %.0f dopo uno spostamento" % longest)
	plane.free()


func test_boss_chain_stays_where_the_boss_was() -> void:
	var boss := Node2D.new()
	_air.add_child(boss)
	Vfx.play(&"boss_death", Vector2.ZERO, 1.0, 0.0, Vector2.ZERO, boss)
	boss.position = Vector2(500, 0)
	_run(0.5)
	boss.free()
	var seen: Array[Vector2] = []
	var note: Callable = func(_id: StringName, at: Vector2, _size: float) -> void: seen.append(at)
	Vfx.played.connect(note)
	_run(2.5)
	Vfx.played.disconnect(note)
	_check(seen.size() > 5 and seen.all(func(p: Vector2) -> bool: return p.x > 200.0), "gli scoppi tornano dove è iniziata la catena")


func test_boss_chain_keeps_its_distance_from_the_node() -> void:
	# Un boss volante ha il nodo fermo nell'origine e disegna l'aereo altrove: gli scoppi restano sull'aereo.
	var boss := Node2D.new()
	_air.add_child(boss)
	var seen: Array[Vector2] = []
	var note: Callable = func(_id: StringName, at: Vector2, _size: float) -> void: seen.append(at)
	Vfx.played.connect(note)
	Vfx.play(&"boss_death", Vector2(300, 100), 1.0, 0.0, Vector2.ZERO, boss)
	_run(2.8)
	Vfx.played.disconnect(note)
	boss.free()
	_check(seen.size() > 5 and seen.all(func(p: Vector2) -> bool: return p.distance_to(Vector2(300, 100)) < 150.0), "gli scoppi del boss finiscono nell'origine del suo nodo")


func test_effects_stay_above_new_enemies() -> void:
	var a := Node2D.new()
	var b := Node2D.new()
	_air.add_child(a)
	_ground.add_child(b)
	Vfx._process(STEP)
	_check(Vfx._air.get_index() > a.get_index() and Vfx._ground.get_index() > b.get_index(), "un nemico nuovo copre le esplosioni")
	_check(Vfx.tracers.get_index() > Vfx._air.get_index(), "le esplosioni coprono i proiettili")
	a.free()
	b.free()


func test_one_shared_layer_keeps_its_order() -> void:
	Vfx.bind(_air, _air)
	var a := Node2D.new()
	_air.add_child(a)
	Vfx._process(STEP)
	_check(a.get_index() < Vfx._ground.get_index() and Vfx._ground.get_index() < Vfx._air.get_index() and Vfx._air.get_index() < Vfx.tracers.get_index(), "ordine sbagliato con un livello solo")
	a.free()
	Vfx.bind(_ground, _air, _camera, 2.0)


## Su iPhone ogni numero nuovo di pezzi per chiamata è uno scatto: il campo ne disegna sempre tanti quanti ne tiene.
func test_draw_count_is_constant() -> void:
	for f: VfxField in Vfx._air.fields.values():
		for i: int in 3:
			f.spawn(0.0, 0.0, 1.0, Vector2.ONE, Vector2.ZERO, Color.WHITE, Color.WHITE)
			_check(f.multimesh.visible_instance_count == f._capacity, "%s cambia il numero di pezzi disegnati" % f.name)
		f.clear()
		_check(f.multimesh.buffer.count(0.0) == f.multimesh.buffer.size(), "%s: dopo clear() restano particelle vecchie" % f.name)
	for n: int in [5, 2, 7]:
		Vfx.tracers.begin()
		for i: int in n:
			Vfx.tracers.add(Vector2(10, 10), Vector2.DOWN, 0)
		Vfx.tracers.commit(0.0)
		var mm := Vfx.tracers.multimesh
		_check(mm.visible_instance_count == VfxTracers.CAPACITY, "i traccianti cambiano il numero di pezzi disegnati")
		_check(mm.buffer.slice(n * VfxTracers.STRIDE).count(0.0) == mm.buffer.size() - n * VfxTracers.STRIDE, "restano traccianti di prima")


func test_clear_removes_bullets() -> void:
	Vfx.tracers.begin()
	Vfx.tracers.add(Vector2.ZERO, Vector2.DOWN, 0)
	Vfx.tracers.commit(0.0)
	Vfx.clear()
	_check(not Vfx.tracers.visible, "i proiettili restano sullo schermo dopo clear()")


func _spawned() -> int:
	var n: int = 0
	for s: VfxStage in [Vfx._ground, Vfx._air]:
		for f: VfxField in s.fields.values():
			n += f._high
	return n


func _count(root: Node) -> int:
	var n: int = 1
	for c: Node in root.get_children():
		n += _count(c)
	return n


func test_flipbook_bounds_cover_the_cloud() -> void:
	var data: Array[Vector4] = VfxFlipbookBounds.DATA
	_check(data.size() == 6 * 36 * 2, "tabella dei limiti incompleta: %d" % data.size())
	# Senza scheda grafica non si leggono i pixel della texture: si controlla il file di partenza.
	var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/effects/flipbook_light.webp"))
	var side: int = sheet.get_width() / 6
	var outside: int = 0
	for cell: int in data.size() / 2:
		var r: Vector4 = data[cell * 2]
		var s: Vector4 = data[cell * 2 + 1]
		var corner := Vector2i(cell % 6, cell / 36 * 6 + cell % 36 / 6) * side
		for y: int in range(1, side, 2):
			for x: int in range(1, side, 2):
				if sheet.get_pixel(corner.x + x, corner.y + y).a < 2.0 / 255.0:
					continue
				var p := Vector2(x + 0.5, y + 0.5) / side
				if p.x < r.x or p.y < r.y or p.x > r.z or p.y > r.w or p.x + p.y < s.x or p.x + p.y > s.y or p.x - p.y < s.z or p.x - p.y > s.w:
					outside += 1
	_check(outside == 0, "il poligono taglia la nube in %d punti: rifare tools/vfx/bake_flipbooks.py bounds" % outside)
