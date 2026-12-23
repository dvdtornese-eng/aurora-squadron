class_name ItemsLayer
extends Node2D
## Bonus, casse d'armi col paracadute, monete, razzi e bombe che cadono sugli alleati: oggetti piccoli e numerosi, disegnati insieme in un solo nodo.

const ICONS := {&"pow": &"power", &"shield": &"shield", &"med": &"med", &"bomb": &"bomb", &"msl": &"missile"}
## Premi e aiuti della modalità a ondate, con le icone che il gioco ha già. OVERKILL è un teschio disegnato qui.
const WAVE_ICONS: Dictionary[StringName, StringName] = {
	&"perk_plating": &"med", &"perk_barrels": &"power", &"perk_rounds": &"ui_star", &"perk_burn": &"shield", &"perk_scavenger": &"coin",
	&"perk_racks": &"bomb", &"perk_switch": &"ui_retry", &"payday": &"coin", &"purge": &"bomb", &"racks": &"missile",
}
const BONE := Color("f2ecd2")
## Le monete stanno un passo indietro rispetto ai colpi nemici: piccole e un poco spente.
const COIN_DIM := Color(0.86, 0.84, 0.74, 0.88)
const CRATE := Vector2(43.0, 27.0)
## La cassa d'armi: quanto la calotta sta sopra il contenitore.
const CHUTE_UP := 34.0
const CORD := Color(0.86, 0.80, 0.64, 0.95)
## Le scritte si disegnano grandi e si rimpiccioliscono: così sono nitide quanto quelle dell'HUD.
const FINE := 1.0 / 3.0

var sim: Sim
var _glow: GradientTexture2D
## Un segnaposto per ogni razzo in volo: ci si aggancia la scia.
var _trails: Dictionary[Missile, Node2D] = {}


static func sprites() -> Array[StringName]:
	var ids: Array[StringName] = [&"coin", &"rocket"]
	ids.append_array(ICONS.values())
	ids.append(&"thunder")
	for id in Arsenal.IDS:
		ids.append(StringName("crate_%s" % id))
		ids.append(StringName("chute_%s" % id))
	return ids


func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.55))
	g.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 64
	_glow.height = 64


func update() -> void:
	_sync_trails()
	queue_redraw()


func clear() -> void:
	for m in _trails:
		_trails[m].queue_free()
	_trails.clear()
	queue_redraw()


func _sync_trails() -> void:
	for m in sim.missiles:
		if not _trails.has(m):
			var n := Node2D.new()
			add_child(n)
			n.position = Vector2(m.x, m.y)
			if m.heavy:
				Vfx.attach(&"thunder_trail", n, Vector2(0.0, 15.0))
			else:
				var trail := Vfx.attach(&"rocket_trail", n, Vector2(0.0, 6.0 if m.mini else 9.0), 0.8 if m.mini else 1.2)
				# Lo sciame di una mossa lascia scie del colore del pilota.
				if trail != null and not m.mini and Specials.active(sim, &"swarm"):
					trail.tint = sim.pilot.accent.lerp(Color.WHITE, 0.25)
			_trails[m] = n
		_trails[m].position = Vector2(m.x, m.y)
		_trails[m].rotation = atan2(m.vy, m.vx) + PI / 2.0
	for m: Missile in _trails.keys():
		if m.done or not sim.missiles.has(m):
			_trails[m].queue_free()
			_trails.erase(m)


func _draw() -> void:
	if sim == null:
		return
	_draw_coins()
	for it in sim.pickups:
		if Survival.PERKS.has(it.kind):
			_draw_crate(it)
		elif Arsenal.weapon_of(it.kind) != &"":
			_draw_weapon_drop(it, Arsenal.weapon_of(it.kind))
		else:
			_draw_pickup(it)
	var rocket := SpriteLibrary.get_entry(&"rocket")
	var thunder := SpriteLibrary.get_entry(&"thunder")
	for m in sim.missiles:
		var look := thunder if m.heavy else rocket
		var k := 1.0 if m.heavy else 0.75 if m.mini else 1.15
		draw_set_transform(Vector2(m.x, m.y), atan2(m.vy, m.vx) + PI / 2.0, Vector2.ONE * k)
		draw_texture_rect(look.texture, Rect2(-look.size / 2.0, look.size), false)
	if sim.mission != null:
		for b in sim.mission.falling:
			_draw_falling(b, rocket)
	draw_set_transform(Vector2.ZERO)


## La bomba rimpicciolisce scendendo e il cerchio si stringe dove cadrà.
func _draw_falling(b: Mission.Falling, look: SpriteLibrary.Entry) -> void:
	var k := b.t / Mission.FALL_TIME
	draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2(b.prey.x, b.prey.y) + b.offset, lerpf(20.0, 6.0, k), 0.0, TAU, 28, Color(BarsLayer.THREAT, 0.9), 1.4, true)
	draw_set_transform(b.at(), PI, Vector2.ONE * lerpf(1.7, 0.7, k))
	draw_texture_rect(look.texture, Rect2(-look.size / 2.0, look.size), false)


func _draw_coins() -> void:
	var coin := SpriteLibrary.get_entry(&"coin")
	var px := coin.texture.get_height()
	for c in sim.coins:
		if c.t > 5.0 and int(c.t * 10.0) % 2 == 1:
			continue
		var f := int((c.t + c.phase) * 14.0) % coin.frames
		draw_texture_rect_region(coin.texture, Rect2(c.x - 3.8, c.y - 3.8, 7.6, 7.6), Rect2(f * px, 0, px, px), COIN_DIM)


func _draw_pickup(it: Pickup) -> void:
	if not it.supply and it.t > 11.0 and int(it.t * 8.0) % 2 == 1:
		return
	var at := Vector2(it.x, it.y + sin(it.t * 3.0 + it.phase) * 3.0)
	var power := Survival.POWERS.has(it.kind)
	var color: Color = Survival.COLOR if power else K.ITEM_COLORS[it.kind]
	var pulse := 1.0 + sin(it.t * 7.0) * 0.07
	draw_texture_rect(_glow, Rect2(at - Vector2.ONE * 30.0 * pulse, Vector2.ONE * 60.0 * pulse), false, color)
	draw_arc(at, 15.5 * pulse, it.t * 2.0, it.t * 2.0 + PI * 1.3, 28, Color(color, 0.85), 1.1, true)
	if power:
		draw_circle(at, 13.0, Color(0.04, 0.1, 0.05, 0.85), true, -1.0, true)
		if it.kind == &"overkill":
			_draw_skull(at)
		else:
			_draw_icon(WAVE_ICONS[it.kind], at, 20.0)
		_write(Survival.POWERS[it.kind].title, at + Vector2(0.0, 27.0), 30, color)
	else:
		_draw_icon(ICONS[it.kind], at, 26.0 * pulse)


func _draw_icon(id: StringName, at: Vector2, side: float) -> void:
	var icon := SpriteLibrary.get_entry(id)
	var h := icon.texture.get_height()      # la moneta è una fila di fotogrammi quadrati
	draw_texture_rect_region(icon.texture, Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side), Rect2(0, 0, minf(icon.texture.get_width(), h), h))


func _write(words: String, at: Vector2, body: int, color: Color) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * FINE)
	UiStyle.text(self, UiStyle.BOLD, Vector2.ZERO, words, body, color, HORIZONTAL_ALIGNMENT_CENTER, 9)
	draw_set_transform(Vector2.ZERO)


## Un'arma che scende col paracadute: la calotta a spicchi del suo colore, i fili, il contenitore con la lettera e il nome sotto.
## Dondola come appesa: si distingue dai bonus a colpo d'occhio, per grandezza, forma e movimento.
func _draw_weapon_drop(it: Pickup, id: StringName) -> void:
	var color: Color = Arsenal.COLORS[id]
	var swing := 0.0 if Settings.reduced_motion else sin(it.t * 2.3 + it.phase) * 0.17
	var top := Vector2(it.x, it.y - CHUTE_UP)
	var at := top + Vector2(0.0, CHUTE_UP).rotated(swing)
	var pulse := 1.0 + sin(it.t * 6.0) * 0.08
	draw_texture_rect(_glow, Rect2(at - Vector2.ONE * 38.0 * pulse, Vector2.ONE * 76.0 * pulse), false, color)
	for i in 3:
		var from := it.t * 1.6 + TAU * i / 3.0
		draw_arc(at, 22.0 * pulse, from, from + 1.25, 14, Color(color.lerp(Color.WHITE, 0.35), 0.95), 1.6, true)
	var cloth := SpriteLibrary.get_entry(StringName("chute_%s" % id))
	var canopy := top + Vector2(0.0, -1.0)
	for x: float in [-18.0, -7.0, 7.0, 18.0]:
		var hang := canopy + Vector2(x, 7.0 - absf(x) * 0.12).rotated(swing * 0.5)
		draw_line(hang, at + Vector2(signf(x) * 9.0, -9.0).rotated(swing), Color(0.05, 0.08, 0.1, 0.55), 1.4, true)
		draw_line(hang, at + Vector2(signf(x) * 9.0, -9.0).rotated(swing), CORD, 0.6, true)
	var box := SpriteLibrary.get_entry(StringName("crate_%s" % id))
	draw_set_transform(at, swing)
	draw_texture_rect(box.texture, Rect2(-box.size / 2.0, box.size), false)
	draw_set_transform(canopy, swing * 0.5 + sin(it.t * 3.7) * 0.02)
	draw_texture_rect(cloth.texture, Rect2(-cloth.size / 2.0, cloth.size), false)
	draw_set_transform(Vector2.ZERO)
	_write(Arsenal.NAMES[id], at + Vector2(0.0, 26.0), 28, color.lerp(Color.WHITE, 0.3))


## Un premio della pausa: una cassa con scritto che cosa dà.
func _draw_crate(it: Pickup) -> void:
	var at := Vector2(it.x, it.y)
	var box := Rect2(at - CRATE, CRATE * 2.0)
	draw_texture_rect(_glow, box.grow(26.0), false, Color(Survival.COLOR, 0.7))
	draw_rect(box, Color("14211b"))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 5.0)), Color("2b4632"))
	draw_rect(box, Survival.COLOR, false, 1.4)
	_draw_icon(WAVE_ICONS[it.kind], at + Vector2(0.0, -10.0), 24.0)
	var kit: Dictionary = Survival.PERKS[it.kind]
	_write(kit.title, at + Vector2(0.0, 12.5), UiStyle.fit(UiStyle.BOLD, kit.title, CRATE.x * 6.0 - 18.0, 32), BONE)
	_write(kit.note, at + Vector2(0.0, 22.0), 25, Survival.COLOR)


func _draw_skull(at: Vector2) -> void:
	draw_circle(at + Vector2(0.0, -2.0), 7.5, BONE, true, -1.0, true)
	draw_rect(Rect2(at + Vector2(-4.0, 3.0), Vector2(8.0, 5.5)), BONE)
	for x: float in [-3.0, 3.0]:
		draw_circle(at + Vector2(x, -2.0), 2.1, Color("16301a"), true, -1.0, true)
	for x: float in [-1.4, 1.4]:
		draw_line(at + Vector2(x, 5.0), at + Vector2(x, 8.5), Color("16301a"), 0.8)
