class_name PlayerView
extends Node2D
## L'aereo del giocatore: assetto, vampate delle armi, scie delle ali, bolla dello scudo, lampeggio dopo un colpo.

const SHIELD := preload("res://shaders/view/shield.gdshader")

var sim: Sim
var plane: AircraftView
var _guns: Array[Vector3] = []
var _gun_side := 0
var _shield: ColorRect
var _shield_energy := 0.0
var _smoke: VfxEmitter
var _vapor: Array[VfxEmitter] = []
var _trail := Color(0, 0, 0, 0)


func setup(s: Sim, shadow_layer: Node2D) -> PlayerView:
	sim = s
	plane = AircraftView.new().setup(s.pilot.sprite, shadow_layer)
	add_child(plane)
	var setup := Profile.setup_of(s.pilot.id)
	var paint := PaintJob.material(s.pilot.sprite, setup)
	if paint != null:
		plane.sprite.material = paint
		# Chi cade dopo essere stato abbattuto tiene la stessa vernice su ogni foglio (vedi FallingLayer).
		plane.paint = {"": paint, "roll": PaintJob.material(s.pilot.sprite, setup, "roll"), "debris": PaintJob.material(s.pilot.sprite, setup, "debris")}
	_guns = plane.entry.points("guns")
	for tip in plane.entry.points("wingtips"):
		var e := Vfx.attach(&"vapor", plane, Vector2(tip.x, tip.y), 0.7)
		if e != null:
			e.intensity = 0.0
			_vapor.append(e)
	var trail := Garage.choice(setup, &"trail")
	if trail != &"factory":
		_trail = Garage.item(&"trail", trail)[3]
		for e in _vapor:
			e.tint = _trail
	var mat := ShaderMaterial.new()
	mat.shader = SHIELD
	_shield = ColorRect.new()
	_shield.material = mat
	_shield.size = Vector2(76, 76)
	_shield.position = -_shield.size / 2.0
	_shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plane.add_child(_shield)
	return self




func update(delta: float) -> void:
	var p := sim.player
	plane.place(Vector2(p.x, p.y), p.bank * 0.12, p.bank * 36.0, delta)
	var blink := sim.inv > 0.0 and sim.bomb_t <= 0.0 and sim.phase != Sim.Phase.TUTORIAL and int(sim.inv * 12.0) % 2 == 0
	plane.sprite.modulate.a = 0.45 if blink else 1.0
	for e in _vapor:
		# Con la scia dell'officina si vede sempre; di fabbrica solo in virata stretta.
		e.intensity = 1.0 if _trail.a > 0.0 else clampf(absf(p.bank) * 1.6 - 0.5, 0.0, 1.0)
	var target := 0.0
	if sim.shield > 0.0:
		target = 1.0 if sim.shield > 3.0 else 0.45 + 0.55 * absf(sin(sim.shield * 6.0))
	_shield_energy = lerpf(_shield_energy, target, 1.0 - exp(-delta * 9.0))
	_shield.visible = _shield_energy > 0.02
	(_shield.material as ShaderMaterial).set_shader_parameter(&"energy", _shield_energy)
	var hurt := sim.lives <= 1 and sim.playing
	if hurt and _smoke == null:
		_smoke = Vfx.attach(&"engine_smoke", plane, Vector2(2.0, -8.0), 1.2)
	elif not hurt and _smoke != null:
		_smoke.stop()
		_smoke = null


## Le canne sparano a turno, una per ala: la vampata resta leggibile anche a cadenza alta.
func muzzle_flash(gun: int) -> void:
	if _guns.is_empty():
		return
	var size := 1.3 if gun >= 5 else 1.0
	for i in _guns.size():
		if i % 2 == _gun_side % 2 or _guns.size() <= 2:
			Vfx.play(&"muzzle_flash", plane.point(_guns[i]), size, plane.rotation)
	_gun_side += 1


func destroy() -> void:
	Vfx.play(&"explosion_player", plane.position)
	remove()


func remove() -> void:
	for e in _vapor:
		e.stop()
	_vapor.clear()
	if _smoke != null:
		_smoke.stop()
		_smoke = null
	if is_instance_valid(plane) and plane.visible:
		plane.visible = false
		plane.shadow.visible = false
		plane.remove()
