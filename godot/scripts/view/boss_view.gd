class_name BossView
extends Node2D
## Un boss che è un grande aereo tutto d'un pezzo: quelli della modalità a ondate. Gli altri sono fatti di pezzi (RigBossView).

## Aspetto di base di ogni tipo (`look` ne sceglie un altro) e che cosa copre una parte rotta: vuoto, solo fuoco.
const LOOKS := {&"hive": &"mother_rot", &"carrion": &"carrion_king"}
const WHOLE := {&"hive": &"mother_rot_sac_dead", &"carrion": &""}
const SINK_TIME := 5.6

var boss: Boss
var _look: StringName
var _hull: Sprite2D
var _entry: SpriteLibrary.Entry
var _shadow_layer: Node2D
var _plane: AircraftView
var _fires: Array[VfxEmitter] = []
var _wake: ShipWake
var _lean := 0.0


## La vista giusta per questo boss.
static func make(b: Boss) -> BossView:
	return RigBossView.new() if RigBossView.fits(b.type, b.look) else BossView.new()


static func look_of(type: StringName, look: StringName) -> StringName:
	return look if look != &"" else LOOKS[type]


## Immagini che servono a un boss, per averle pronte prima che arrivi.
static func sprites(type: StringName, look: StringName) -> Array[StringName]:
	if RigBossView.fits(type, look):
		return RigBossView.images(type, look)
	var out: Array[StringName] = [look_of(type, look)]
	if WHOLE[type] != &"":
		out.append(WHOLE[type])
	return out


func setup(b: Boss, shadow_layer: Node2D) -> BossView:
	boss = b
	_look = look_of(b.type, b.look)
	_shadow_layer = shadow_layer
	_plane = AircraftView.new().setup(_look, _shadow_layer, 1.8)
	add_child(_plane)
	return self


## Si inclina da dove si sposta.
func update(delta: float) -> void:
	var side := (boss.x - _plane.position.x) / maxf(delta, 0.001)
	_lean = lerpf(_lean, clampf(-side * 0.35, -24.0, 24.0), 1.0 - exp(-delta * 5.0))
	_plane.place(Vector2(boss.x, boss.y), PI, _lean, delta)
	# Il lampo pieno abbaglierebbe e ne cancellerebbe i colori: basta un accenno.
	_plane.sprite.set_instance_shader_parameter(&"hit_flash", 0.16 if boss.flash > 0.0 else 0.0)
	_plane.sprite.set_instance_shader_parameter(&"damage", clampf((1.0 - boss.hp / boss.max_hp) * 0.7, 0.0, 0.7))


func enrage() -> void:
	_plane.tear()


## Su cosa scoppia il boss.
func body() -> Node2D:
	return _plane


## Gondola bruciata sul motore colpito e la sua elica ferma, oppure una sacca scoppiata. L'aereo è girato di 180 gradi: la x si inverte.
## La posizione esatta la dà il manifest, perché il punto da colpire e il disegno non coincidono sempre.
func break_part(p: Boss.Part) -> void:
	var at := Vector2(-p.ox, -p.oy)
	for e in _plane.entry.points("engines"):
		if absf(e.x + p.ox) < 6.0:
			at = Vector2(e.x, e.y)
	if WHOLE[boss.type] != &"":
		ActorView.make_sprite(SpriteLibrary.get_entry(WHOLE[boss.type]), _plane, false).position = at
	var props := _plane.entry.points("props")
	for i in props.size():
		if absf(props[i].x - at.x) < 6.0:
			_plane.stop_propeller(i)
	_burn(_plane, at, 1.6)


func _burn(on: Node2D, at: Vector2, size: float) -> void:
	for id: StringName in [&"fire", &"smoke_heavy"]:
		var e := Vfx.attach(id, on, at, size)
		if e != null:
			_fires.append(e)


## Il boss è distrutto: va in pezzi nello strato `falling`. Le navi affondano nello strato `wrecks` (RigBossView).
func sink(_wrecks: WrecksLayer, falling: FallingLayer) -> void:
	falling.add(_plane, Vector2(0.0, 45.0), false)
	remove()


func remove() -> void:
	for e in _fires:
		e.stop()
	if is_instance_valid(_plane) and _plane.visible:
		_plane.remove()
	queue_free()
