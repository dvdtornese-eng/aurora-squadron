class_name CaptiveView
extends Node2D
## La gabbia di un prigioniero: una zattera o una piazzola, chi chiama aiuto guardando in su e la gabbia d'acciaio sopra.
## Sono immagini modellate in 3D (strumenti/bestiario/prigionieri.py). Aperta, la gabbia vola via e il prigioniero salta di
## gioia. Il cerchio del tempo lo disegna BarsLayer, sopra agli aerei.

const SPRITES: Array[StringName] = [&"raft", &"stone", &"cage", &"captive_a", &"captive_b", &"captive_free_a", &"captive_free_b"]
const HALF := 15.0
const SHADOW := Color(0.01, 0.03, 0.06, 0.36)
## Secondi in cui la gabbia vola via.
const OPENING := 0.5
## La persona si vede un po' più grande del vero, per riconoscerla su un telefono.
const PERSON := 1.15

var captive: Captive

var _person: Sprite2D
var _cage: Sprite2D
var _cage_scale := Vector2.ONE


func setup(c: Captive) -> CaptiveView:
	captive = c
	var ground := SpriteLibrary.get_entry(&"raft" if c.afloat else &"stone")
	var shade := ActorView.make_sprite(ground, self, false)
	shade.self_modulate = SHADOW
	shade.position = Vector2(4.0, 5.0)
	ActorView.make_sprite(ground, self, false).material = ActorView.surface_material()
	_person = ActorView.make_sprite(SpriteLibrary.get_entry(&"captive_a"), self, false)
	_person.material = ActorView.surface_material()
	_person.scale *= PERSON
	_cage = ActorView.make_sprite(SpriteLibrary.get_entry(&"cage"), self, false)
	_cage.material = ActorView.surface_material()
	_cage_scale = _cage.scale
	update()
	return self


func update() -> void:
	position = Vector2(captive.x, captive.y)
	var t := captive.t
	var pose: StringName = &"captive_free_a" if captive.freed else &"captive_a"
	if fmod(t, 0.36) >= 0.18:
		pose = &"captive_free_b" if captive.freed else &"captive_b"
	_person.texture = SpriteLibrary.get_entry(pose).texture
	_person.position = Vector2(0.0, -absf(sin(t * 9.0)) * 4.0 if captive.freed else 0.0)
	# Intera finché è chiusa, poi sale, si allarga e svanisce.
	var open := clampf(captive.freed_t / OPENING, 0.0, 1.0) if captive.freed else 0.0
	_cage.visible = open < 1.0
	_cage.position = Vector2(0.0, -open * 22.0)
	_cage.rotation = open * 0.5
	_cage.scale = _cage_scale * (1.0 + open * 0.6)
	_cage.self_modulate.a = 1.0 - open
	if captive.afloat:
		queue_redraw()


## La schiuma attorno alla zattera.
func _draw() -> void:
	if captive.afloat:
		draw_arc(Vector2.ZERO, HALF * 1.6 + sin(captive.t * 2.0) * 1.5, 0.0, TAU, 32, Color(0.9, 0.97, 1.0, 0.35), 1.4, true)
