class_name AllyView
extends ActorView
## Una nave del convoglio o un edificio della base da proteggere, con la bandiera del pilota. Gli edifici sono ritagli dell'atlante dello scenario, già in memoria.

const PROPS := {&"hangar": "hangar_02_r000", &"fuel": "serbatoio_01", &"barracks": "baracca_02_r000"}
const SHADOW_COLOR := Color(0.01, 0.03, 0.06, 0.36)
const BURNT := Color(0.34, 0.30, 0.28)
## La stella alleata: dove sta e quanto è grande.
const STARS := {&"transport": Vector3(0.0, 27.0, 5.0), &"hangar": Vector3(0.0, 4.0, 9.0), &"fuel": Vector3(-1.5, 0.0, 6.0),
	&"barracks": Vector3(-1.5, 0.0, 5.0)}
const STAR_BLUE := Color("23406e")
const STAR_WHITE := Color("f1efe4")

var ally: Ally
var _flag: FlagView


## `nation` è quella del pilota scelto: sugli edifici sventola la sua bandiera.
func setup(a: Ally, nation: StringName) -> AllyView:
	ally = a
	if a.is_ship():
		sprite = make_sprite(SpriteLibrary.get_entry(a.id), self)
		add_child(ShipWake.new().setup(a.id, 34.0))
	else:
		shadow = _building(PROPS[a.id])
		shadow.position = Vector2(5.0, 6.0)
		shadow.modulate = SHADOW_COLOR
		sprite = _building(PROPS[a.id])
	sprite.material = surface_material()
	if STARS.has(a.id):
		var star := Node2D.new()
		star.position = Vector2(STARS[a.id].x, STARS[a.id].y)
		star.draw.connect(_draw_star.bind(star, STARS[a.id].z))
		sprite.add_sibling(star)
	if not a.is_ship():
		_flag = FlagView.new().setup(nation, a.wy * 0.05)
		# Verso il centro del campo, così ai bordi non esce dallo schermo.
		var side := a.half.x + 2.0 if a.x < K.W / 2.0 else -a.half.x - FlagView.CLOTH.x - 2.0
		_flag.position = Vector2(side, a.half.y * 0.6)
		add_child(_flag)
	update()
	return self


func _building(prop: String) -> Sprite2D:
	var e: Array = (load(SceneryChunks.PROPS + "props.json") as JSON).data[prop]
	var s := Sprite2D.new()
	s.texture = load(SceneryChunks.PROPS + "props.webp")
	s.region_enabled = true
	s.region_rect = Rect2(e[1], e[2], e[3], e[4])
	s.scale = Vector2.ONE * SceneryChunks.PX
	add_child(s)
	return s


func _draw_star(on: Node2D, r: float) -> void:
	on.draw_circle(Vector2.ZERO, r, STAR_BLUE, true, -1.0, true)
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.from_angle(i * PI / 5.0 - PI / 2.0) * r * (0.94 if i % 2 == 0 else 0.37))
	on.draw_colored_polygon(points, STAR_WHITE)


func update() -> void:
	position = Vector2(ally.x, ally.y)
	if ally.is_ship():
		rotation = ally.dir + PI / 2.0
	modulate = Color.WHITE.lerp(GroundView.DARK, night())
	if ally.dead:
		modulate *= BURNT
		if _flag != null:
			_flag.lower()


## Fumo dopo il primo colpo, fiamme quando è perso.
func hurt() -> void:
	flash()
	show_damage(ally.hp / ally.max_hp, ally.half.x)
