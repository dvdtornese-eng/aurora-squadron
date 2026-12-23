class_name RigBossView
extends BossView
## Un boss fatto di pezzi: corpo, parti che si muovono (Rig), arti lunghi che seguono le parti libere, sportelli e raggi.
## Le immagini hanno il nome del tipo del boss, o quello scelto dal quadro (`boss_look`).

## Arti delle parti libere: braccio (vuoto se non c'è), punta, e quanto è spesso il braccio.
const LIMBS := {
	&"drowned_king": [&"king_arm", &"king_claw", 1.0],
	&"harvester": [&"", &"harvester_node", 1.0],
	&"magnatoll": [&"magnatoll_arm", &"magnatoll_hand", 1.0],
	# le sue braccia sono tubi disegnati da `TentacleSkin`: pelle e ventose
	&"kraken": [&"tentacle_skin", &"sucker", 1.0],
	&"octopus": [&"octopus_arm", &"octopus_claw", 1.0],
}
## Colore dei raggi, per capitolo del boss che li usa.
const BEAMS := {&"harvester": Color(0.55, 0.6, 1.0), &"hive_mind": Color(0.45, 0.95, 1.0),
		&"magnatoll": Color(0.4, 1.0, 0.8), &"octopus": Color(0.75, 0.35, 1.0)}
const BEAM_RED := Color(1.0, 0.24, 0.14)
const LIMB_POINTS := 14
## Braccio a segmenti: grossezza lungo il braccio (spalla, gomito, avambraccio, polso), dove sta il gomito e quanto la mano può
## piegarsi sul polso rispetto al braccio.
const CHAIN_PROFILE: Array[Vector2] = [Vector2(0.0, 1.3), Vector2(0.42, 0.92), Vector2(0.66, 1.06), Vector2(1.0, 0.74)]
const ELBOW_AT := 0.45
const WRIST := 0.6
## Chi sta nell'acqua: sale dal mare e ha la schiuma intorno.
const RISERS: Array[StringName] = [&"magnatoll", &"kraken"]
## Nodi di un braccio del Kraken e mezza larghezza alla spalla e in punta.
const COIL_POINTS := 18
const COIL := Vector2(15.0, 3.6)
## Ombra di chi vola e di chi cammina.
const HIGH := Vector2(22.0, 36.0)
const LOW := Vector2(5.0, 7.0)
## Quanto resta visibile un boss che va in pezzi o che si inabissa.
const DIVE_TIME := 2.6


class Limb extends RefCounted:
	var part: Boss.Part
	var arm: Line2D
	## Il braccio a segmenti pieni, al posto della striscia: il nodo che li disegna, il segmento e il gomito.
	var chain: Node2D
	var link: SpriteLibrary.Entry
	var elbow: SpriteLibrary.Entry
	var tip: Sprite2D
	## Il braccio a tubo del Kraken, al posto di striscia e punta.
	var coil: Node2D
	var spine := PackedVector2Array()
	var phase := 0.0


## Un raggio disegnato: alone largo e anima chiara.
class Ray extends RefCounted:
	var halo: Line2D
	var core: Line2D
	var column: Sprite2D


var _rig: Rig
var _limbs: Array[Limb] = []
var _rays: Dictionary[Boss.Beam, Ray] = {}
var _shadow: Sprite2D
var _marks: Node2D
var _t := 0.0
var _walked := 0.0
var _last := Vector2.ZERO
var _foam: Node2D
var _splash := 0.0
var _aims := PackedFloat32Array()


static func images(type: StringName, look: StringName) -> Array[StringName]:
	var id := look if look != &"" else type
	var out: Array[StringName] = [id]
	for extra: StringName in LIMBS.get(type, []).slice(0, 2):
		if extra != &"":
			out.append(extra)
			var elbow := StringName(SpriteLibrary.info_of(extra).get("gomito", ""))
			if elbow != &"":
				out.append(elbow)
	for extra: StringName in [StringName(id + "_beam"), StringName(id + "_dead")]:
		if SpriteLibrary.has(extra):
			out.append(extra)
	for tip: Array in LIMBS.values():
		var dead := StringName(tip[1] + "_dead")
		if tip[1] in out and SpriteLibrary.has(dead):
			out.append(dead)
	return SpriteLibrary.with_pieces(out)


func setup(b: Boss, shadow_layer: Node2D) -> BossView:
	boss = b
	_look = b.look if b.look != &"" else b.type
	_shadow_layer = shadow_layer
	_entry = SpriteLibrary.get_entry(_look)
	var material := ActorView.fx_material() if b.place == Boss.Place.AIR else ActorView.surface_material()
	_hull = ActorView.make_sprite(_entry, self)
	_hull.material = material
	_rig = Rig.build(_entry, self, _hull, material)
	if b.place == Boss.Place.SEA:
		if ShipWake.HULL.has(_look):
			_wake = ShipWake.new().setup(_look, 62.0)
			add_child(_wake)
	else:
		_shadow = ActorView.make_sprite(_entry, shadow_layer, false)
		_shadow.material = ActorView.shadow_material()
		if _rig != null:
			_rig.shade(_shadow)
	if LIMBS.has(b.type):
		_grow_limbs(LIMBS[b.type], material)
	if b.type in RISERS:      # sta nell'acqua: la schiuma si allarga tutto intorno
		_foam = Node2D.new()
		_foam.draw.connect(_draw_foam)
		add_child(_foam)
		move_child(_foam, 0)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_aims.resize(b.parts.size())
	_last = Vector2(b.x, b.y)
	return self


func _grow_limbs(look: Array, material: ShaderMaterial) -> void:
	for i in boss.parts.size():
		var p := boss.parts[i]
		if not p.free:
			continue
		var l := Limb.new()
		l.part = p
		l.phase = i * 1.7
		if boss.type == &"kraken":
			_coil_limb(l)
			_limbs.append(l)
			continue
		if look[0] != &"":
			var entry := SpriteLibrary.get_entry(look[0])
			var limb: CanvasItem
			if entry.info.has("anello"):
				_chain_limb(l, entry)
				limb = l.chain
			else:
				l.arm = Rig.strip(entry, look[2])
				limb = l.arm
			limb.material = material
			add_child(limb)
			move_child(limb, _hull.get_index())      # le radici stanno sotto il corpo
		var tip := SpriteLibrary.get_entry(look[1])
		l.tip = ActorView.make_sprite(tip, self)
		l.tip.material = material
		l.tip.offset = -tip.point("pivot") / tip.scale
		_limbs.append(l)


func _coil_limb(l: Limb) -> void:
	l.coil = Node2D.new()
	l.coil.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(l.coil)
	move_child(l.coil, _hull.get_index())      # la spalla sta sotto la testa
	var skin := SpriteLibrary.get_entry(&"tentacle_skin").texture
	var sucker := SpriteLibrary.get_entry(&"sucker").texture
	l.coil.draw.connect(func() -> void:
		var widths := PackedFloat32Array()
		for i in l.spine.size():
			widths.append(lerpf(COIL.x, COIL.y, pow(i / float(COIL_POINTS - 1), 0.85)))
		var side := signf(l.part.root.x)
		TentacleSkin.draw(l.coil, l.spine, widths, skin, sucker, side, 0.0, Color.WHITE, Vector2(8.0, 13.0))
		TentacleSkin.draw(l.coil, l.spine, widths, skin, sucker, side, 0.0, l.coil.self_modulate))


func _chain_limb(l: Limb, entry: SpriteLibrary.Entry) -> void:
	l.link = entry
	var elbow := StringName(entry.info.get("gomito", ""))
	if elbow != &"":
		l.elbow = SpriteLibrary.get_entry(elbow)
	l.chain = Node2D.new()
	l.chain.draw.connect(_draw_chain.bind(l))


## Segmenti ogni `anello` unità lungo la spina, quanti ne servono: il braccio piega e si allunga senza aprirsi né stirarsi.
func _draw_chain(l: Limb) -> void:
	var far := PackedFloat32Array([0.0])
	for i in range(1, l.spine.size()):
		far.append(far[i - 1] + l.spine[i - 1].distance_to(l.spine[i]))
	if far.size() < 2:
		return
	var flip := signf(l.part.root.x)      # a sinistra sono specchiati: la luce resta in alto
	var n := maxi(2, ceili(far[-1] / float(l.link.info.anello)))
	for k in range(n, -1, -1):      # dalla punta: l'anello verso la spalla copre quello dopo
		var u := k / float(n)
		var j := 1
		while j < CHAIN_PROFILE.size() - 1 and u > CHAIN_PROFILE[j].x:
			j += 1
		var wide := remap(u, CHAIN_PROFILE[j - 1].x, CHAIN_PROFILE[j].x, CHAIN_PROFILE[j - 1].y, CHAIN_PROFILE[j].y)
		_stamp(l, l.link, far, u, Vector2(wide, wide * flip))
	if l.elbow != null:
		_stamp(l, l.elbow, far, ELBOW_AT, Vector2(1.0, flip))


func _stamp(l: Limb, e: SpriteLibrary.Entry, far: PackedFloat32Array, u: float, size: Vector2) -> void:
	var d := u * far[-1]
	var i := clampi(far.bsearch(d), 1, far.size() - 1)
	var a := l.spine[i - 1]
	var b := l.spine[i]
	var at := a.lerp(b, clampf((d - far[i - 1]) / maxf(far[i] - far[i - 1], 0.001), 0.0, 1.0))
	l.chain.draw_set_transform(at, (b - a).angle(), size * e.scale)
	l.chain.draw_texture(e.texture, -e.texture.get_size() / 2.0)


func update(delta: float) -> void:
	_t += delta
	var at := Vector2(boss.x, boss.y)
	var moved := at - _last
	_last = at
	position = at
	if _foam != null:
		_emerge(delta)
		_foam.queue_redraw()
	if boss.place == Boss.Place.LAND:
		# a terra il suolo scorre: i passi e i cingoli seguono anche quello
		_walked += moved.length() * 0.8 + delta * 9.0
	elif delta > 0.0:
		_lean = lerpf(_lean, clampf(-moved.x / delta * 0.0011, -0.13, 0.13), 1.0 - exp(-delta * 4.0))
		rotation = _lean if boss.place == Boss.Place.AIR else _lean * 0.3
	if boss.phase == Boss.Phase.DYING:
		_founder()
	if _shadow != null:
		_shadow.position = at + (HIGH if boss.place == Boss.Place.AIR else LOW)
		_shadow.rotation = rotation
	for i in boss.parts.size():
		_aims[i] = boss.parts[i].aim
	if _rig != null:
		_rig.update(delta, 0.0, rotation, boss.aim, _walked, 0.0, 0.0, _aims)
		_rig.open(boss.open)
	for l in _limbs:
		_move_limb(l)
	_show_hits()
	var worn := clampf((1.0 - boss.hp / boss.max_hp) * 0.7, 0.0, 0.7)
	_hull.set_instance_shader_parameter(&"damage", worn)
	_update_rays()
	_marks.queue_redraw()


## Colpito a morte: si piega sempre di più, e in volo perde quota.
func _founder() -> void:
	var k := clampf(boss.death_t / BossShow.DEATH, 0.0, 1.0)
	var air := boss.place == Boss.Place.AIR
	rotation = (_lean if air else 0.0) + (0.26 if air else 0.07) * k * k * (1.0 if int(boss.max_hp) % 2 == 0 else -1.0)
	if air:
		scale = Vector2.ONE * (1.0 - 0.1 * k * k)
	if not Settings.reduced_motion:
		position += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * (0.6 + 2.2 * k)


## Fuoco e fumo che restano sullo scafo, dove è saltata la corazza.
func scorch(at: Vector2, size: float) -> void:
	_burn(self, at, size)


## Sale dal mare: piccola e scura sott'acqua, poi a galla fra gli spruzzi.
func _emerge(delta: float) -> void:
	if boss.phase != Boss.Phase.ENTER:
		if boss.phase == Boss.Phase.FIGHT:
			scale = Vector2.ONE
			modulate = Color.WHITE
		return
	var up := smoothstep(0.05, 0.9, boss.t / 3.0)
	scale = Vector2.ONE * lerpf(0.55, 1.0, up)
	modulate = Color(0.08, 0.3, 0.38, 0.2).lerp(Color.WHITE, up)
	_splash -= delta
	if _splash <= 0.0 and up > 0.08:
		_splash = 0.22
		var off := Vector2(randf_range(-110.0, 110.0), randf_range(-70.0, 100.0))
		Vfx.play(&"splash_large", position + off * scale.x, 1.1)


func _draw_foam() -> void:
	_foam.draw_set_transform(Vector2(0.0, 8.0), 0.0, Vector2(1.0, 0.92))
	for i in 3:
		var k := fposmod(_t * 0.33 + i / 3.0, 1.0)
		_foam.draw_arc(Vector2.ZERO, lerpf(96.0, 148.0, k), 0.0, TAU, 48, Color(0.86, 0.98, 1.0, 0.42 * (1.0 - k)), 3.0 + 4.0 * k, true)


## Il braccio parte dallo scafo, si gonfia di lato e arriva alla punta: quando colpisce si tende.
func _move_limb(l: Limb) -> void:
	var p := l.part
	if not p.alive:
		return
	var tip := (Vector2(p.x, p.y) - position).rotated(-rotation)
	if l.coil != null:
		_bend_coil(l, tip)
		return
	if l.arm == null and l.chain == null:
		l.tip.position = tip
		l.tip.rotation = p.aim + PI / 2.0
		return
	var way := tip - p.root
	var slack := clampf(1.0 - way.length() / 260.0, 0.15, 1.0)
	var bow := way.orthogonal().normalized() * signf(p.root.x) * 34.0 * slack
	var points := PackedVector2Array()
	for i in LIMB_POINTS:
		var u := i / float(LIMB_POINTS - 1)
		var wave := sin(_t * 2.4 + l.phase - u * 5.0) * 9.0 * slack * u
		points.append(p.root + way * u + (bow * sin(u * PI)) + way.orthogonal().normalized() * wave)
	l.tip.position = points[LIMB_POINTS - 1]
	var along := (points[LIMB_POINTS - 1] - points[LIMB_POINTS - 3]).angle()
	var want := p.aim - rotation if p.aim != PI / 2.0 else along
	if l.chain != null:      # la mano resta attaccata: il polso piega solo fin lì
		want = along + clampf(angle_difference(along, want), -WRIST, WRIST)
		l.spine = points
		l.chain.queue_redraw()
	else:
		l.arm.points = points
	l.tip.rotation = want + PI / 2.0
	# prima di colpire si accende
	var warm := 1.0 + 0.55 * (0.5 + 0.5 * sin(_t * 26.0)) if p.strike >= 0.0 and p.strike < BossBrain.WINDUP else 1.0
	l.tip.self_modulate = Color(warm, warm, warm)


## La spina va dalla spalla alla punta, gonfia di lato e ondeggiante; a riposo la punta si arriccia e prima di colpire si accende.
func _bend_coil(l: Limb, tip: Vector2) -> void:
	var p := l.part
	var way := tip - p.root
	var slack := clampf(1.0 - way.length() / 250.0, 0.12, 1.0)
	var side := signf(p.root.x)
	var mid := p.root + way * 0.5 + way.orthogonal().normalized() * side * 52.0 * slack * (1.0 if way.y * side < 0.0 else -1.0)
	var pts := PackedVector2Array()
	pts.resize(COIL_POINTS)
	for i in COIL_POINTS:
		var u := i / float(COIL_POINTS - 1)
		var at := p.root.lerp(mid, u).lerp(mid.lerp(tip, u), u)
		pts[i] = at + way.orthogonal().normalized() * sin(_t * 2.6 + l.phase - u * 6.0) * 10.0 * slack * sin(u * PI)
	l.spine = pts
	var warm := p.strike >= 0.0 and p.strike < BossBrain.WINDUP
	var glow := 1.0 + 0.5 * (0.5 + 0.5 * sin(_t * 26.0)) if warm else 1.0
	l.coil.self_modulate = Color(2.0, 1.6, 1.5) if p.flash > 0.0 else Color(glow, glow, glow)
	l.coil.queue_redraw()


## Il cerchio rosso dice dove cadrà un arto.
func _draw_marks() -> void:
	for l in _limbs:
		var p := l.part
		if not p.alive or p.strike < 0.0 or p.strike > BossBrain.WINDUP + BossBrain.STRIKE:
			continue
		var k := clampf(p.strike / BossBrain.WINDUP, 0.0, 1.0)
		var at := (p.to - position).rotated(-rotation)
		var r := lerpf(p.r * 2.4, p.r + 4.0, k)
		var c := Color(BEAM_RED, 0.35 + 0.5 * k)
		_marks.draw_arc(at, r, 0.0, TAU, 28, c, 1.6, true)
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2.0 + _t * 2.0)
			_marks.draw_line(at + d * r * 0.72, at + d * r * 1.25, c, 1.6, true)


# ================= raggi =================

func _update_rays() -> void:
	for m: Boss.Beam in _rays.keys():
		if m not in boss.beams:
			_drop_ray(m)
	for m in boss.beams:
		if not _rays.has(m):
			_rays[m] = _make_ray(m)
		var ray := _rays[m]
		var from := m.at.rotated(-rotation)
		var to := from + Vector2.from_angle(m.angle - rotation) * m.length
		var burning := m.warn <= 0.0
		var flicker := 0.85 + 0.15 * sin(_t * 61.0)
		var fade := clampf(m.live * 5.0, 0.0, 1.0) if burning else 1.0
		ray.halo.points = PackedVector2Array([from, to])
		ray.core.points = PackedVector2Array([from, to])
		if ray.column != null:
			ray.column.visible = burning
			ray.column.position = from + Vector2(0.0, ray.column.texture.get_height() * ray.column.scale.y * 0.5)
			ray.column.modulate.a = fade * (0.8 + 0.2 * sin(_t * 9.0))
			ray.halo.visible = not burning
			ray.core.visible = not burning
		if burning:
			ray.halo.width = m.width * 2.3 * flicker
			ray.core.width = m.width * 0.8 * flicker
			ray.halo.modulate.a = 0.6 * fade
			ray.core.modulate.a = fade
		else:
			var on := 0.35 + 0.3 * sin(_t * 24.0)
			ray.halo.width = m.width if m.pull else 5.0
			ray.core.width = 1.2
			ray.halo.modulate.a = 0.22 * on
			ray.core.modulate.a = on + 0.25


func _make_ray(m: Boss.Beam) -> Ray:
	var color: Color = BEAMS.get(boss.type, BEAM_RED)
	var ray := Ray.new()
	ray.halo = _line(color)
	ray.core = _line(color.lerp(Color.WHITE, 0.65))
	var id := StringName(_look + "_beam")
	if m.pull and SpriteLibrary.has(id):
		var e := SpriteLibrary.get_entry(id)
		ray.column = Sprite2D.new()
		ray.column.texture = e.texture
		ray.column.material = Rig.light()
		var wide := m.width * 1.6 / float(e.info.get("span", e.size.x)) * e.scale
		ray.column.scale = Vector2(wide, 560.0 / e.texture.get_height())
		add_child(ray.column)
	return ray


func _line(color: Color) -> Line2D:
	var l := Line2D.new()
	l.default_color = color
	l.material = Rig.light()
	add_child(l)
	return l


func _drop_ray(m: Boss.Beam) -> void:
	var ray := _rays[m]
	for n: Node in [ray.halo, ray.core, ray.column]:
		if n != null:
			n.queue_free()
	_rays.erase(m)


# ================= colpi e fine =================

func _show_hits() -> void:
	# Su un boss tutto d'un pezzo il lampo pieno abbaglierebbe: basta un accenno.
	var lit := 0.16 if boss.flash > 0.0 else 0.0
	if boss.phase == Boss.Phase.DYING and not Settings.reduced_flashes:      # scoppi dentro lo scafo
		lit = 0.55 * maxf(0.0, sin(boss.death_t * (14.0 + 9.0 * boss.death_t)) - 0.55)
	_hull.set_instance_shader_parameter(&"hit_flash", lit)
	for i in boss.parts.size():
		if boss.parts[i].flash > 0.0 and boss.parts[i].alive and _rig != null:
			_rig.flash(i)
	for l in _limbs:
		if l.part.flash > 0.0 and l.part.alive and l.tip != null:
			Vfx.hit_flash(l.tip)


func enrage() -> void:
	if _rig != null:
		_rig.pace = 1.45
	for k: Vector2 in [Vector2(-0.4, -0.35), Vector2(0.45, 0.2)]:
		_burn(self, Vector2(boss.half_w * k.x, boss.half_h * k.y), 1.1)


func body() -> Node2D:
	return _hull


func break_part(p: Boss.Part) -> void:
	if _rig != null:
		_rig.break_part(boss.parts.find(p))
	for l in _limbs:
		if l.part != p:
			continue
		if l.coil != null:      # il moncherino resta, scuro e fermo
			l.spine = l.spine.slice(0, 6)
			l.coil.self_modulate = Color(0.6, 0.45, 0.5)
			l.coil.queue_redraw()
			_burn(self, l.spine[5], 0.7)
			return
		var dead := StringName(LIMBS[boss.type][1] + "_dead")
		if SpriteLibrary.has(dead):
			l.tip.texture = SpriteLibrary.get_entry(dead).texture
		else:
			l.tip.visible = false
		if l.chain != null:      # il moncherino si ritira
			l.spine = l.spine.slice(0, LIMB_POINTS / 2)
			l.elbow = null
			l.chain.self_modulate = Color(0.55, 0.5, 0.5)
			l.chain.queue_redraw()
			if not l.spine.is_empty():      # la mano bruciata penzola in fondo al moncherino
				l.tip.position = l.spine[-1]
				_burn(self, l.spine[-1], 0.7)
			return
		if l.arm != null:      # il moncherino si ritira
			var stump := l.arm
			var points := stump.points.slice(0, 5)
			stump.points = points
			stump.modulate = Color(0.55, 0.5, 0.5)
			_burn(self, points[4], 0.7)
			return
	if not p.free:
		_burn(self, Vector2(p.ox, p.oy), 0.9)


## In mare affonda o si inabissa, a terra resta la carcassa, in volo va in pezzi.
func sink(wrecks: WrecksLayer, falling: FallingLayer) -> void:
	for m: Boss.Beam in _rays.keys():
		_drop_ray(m)
	var dead := StringName(_look + "_dead")
	if boss.place == Boss.Place.LAND and SpriteLibrary.has(dead):
		wrecks.lay(SpriteLibrary.get_entry(dead), position, rotation)
	elif boss.place != Boss.Place.SEA:
		falling.scatter(_entry, position, rotation, Vector2(0.0, 45.0))
	elif ShipWake.HULL.has(_look):
		var ship := SinkingShip.new().setup(SpriteLibrary.get_entry(dead) if SpriteLibrary.has(dead) else _entry, ShipWake.HULL[_look], SINK_TIME)
		ship.position = position
		ship.add_wake(_wake)
		wrecks.add_sinking(ship)
	else:
		_go_under()
		return
	remove()


## Una bestia di mare non si spezza: si ritira sott'acqua.
func _go_under() -> void:
	for e in _fires:
		e.stop()
	_fires.clear()
	Vfx.play(&"splash_large", position, 1.4)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, ^"modulate", Color(0.12, 0.3, 0.34, 0.0), DIVE_TIME).set_ease(Tween.EASE_IN)
	t.tween_property(self, ^"scale", Vector2.ONE * 0.72, DIVE_TIME)
	t.chain().tween_callback(remove)


func remove() -> void:
	if _shadow != null:
		_shadow.queue_free()
		_shadow = null
	super()
