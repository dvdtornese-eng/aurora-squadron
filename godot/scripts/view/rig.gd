class_name Rig
extends RefCounted
## Le parti che si muovono di un nemico o di un boss: rotori, ali, zampe, code, torrette, luci. Ogni pezzo è un'immagine piccola
## che il gioco gira o piega da solo; quali sono e dove stanno lo dice il campo `rig` del manifest (docs/NEMICI.md).

## Strada che un mezzo fa in un ciclo di passi.
const STRIDE := 15.0
## Tratti di una striscia flessibile.
const JOINTS := 9
## Sotto questa misura un pezzo non fa ombra: non si vedrebbe.
const SHADE_FROM := 13.0
const RECOIL := 1.6
## Quante immagini diverse stanno al massimo sotto a un corpo piccolo (rank).
const UNDER := 4
## Grossezza di una frusta a segmenti, dalla radice alla punta.
const WHIP_PROFILE: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 0.65)]

static var _light: CanvasItemMaterial


class Piece extends RefCounted:
	var node: Node2D
	var shade: Sprite2D
	var at: Vector2
	## Altezza sopra il corpo: quando si inclina, chi sta in alto si sposta di più.
	var z := 0.0
	var size := 1.0
	var turn := 0.0
	var flip := 1.0
	var move: StringName
	var rate := 1.0
	var phase := 0.0
	var amount := 0.0
	var length := 0.0
	## La curva di una frusta a segmenti (la striscia piatta tiene la sua nel Line2D).
	var spine := PackedVector2Array()
	## Parte del boss a cui è legato, -1 se a nessuna, e che cosa ne resta.
	var part := -1
	var dead: StringName
	## Sportello che il boss apre (Boss.open).
	var door := false
	var glow := false


## Velocità di tutto ciò che si muove da solo: un boss infuriato accelera.
var pace := 1.0
var pieces: Array[Piece] = []
var _t := randf() * 10.0
var _unit := 1.0


## Le immagini che servono ai pezzi di un soggetto.
static func sprites(info: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for d: Dictionary in info.get("rig", []):
		for key: String in ["sprite", "morto"]:
			var id := StringName(d.get(key, ""))
			if id != &"" and id not in out:
				out.append(id)
	return out


## Attacca i pezzi a `host`, sotto o sopra `body`, che ne è figlio. Null se il soggetto è tutto d'un pezzo.
static func build(entry: SpriteLibrary.Entry, host: Node2D, body: Sprite2D, material: ShaderMaterial) -> Rig:
	if not entry.info.has("rig"):
		return null
	var rig := Rig.new()
	rig._unit = entry.scale
	for d: Dictionary in entry.info.rig:
		rig._add(d, host, body, material)
	return rig


## Un soggetto fermo con tutti i suoi pezzi, per disegnarlo a mano (la scheda del nemico nuovo): per ognuno la voce e dove va, in unità
## logiche. Prima quelli che stanno sotto al corpo.
static func still(entry: SpriteLibrary.Entry) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"entry": entry, "at": Transform2D.IDENTITY}]
	var under := 0
	for d: Dictionary in entry.info.get("rig", []):
		if d.get("somma", false) or d.get("moto", "") in ["frusta", "scorre"]:
			continue
		var piece := SpriteLibrary.get_entry(StringName(d.sprite))
		var flip := -1.0 if d.get("specchio", false) else 1.0
		var turn := PI if d.get("moto", "") == "mira" else deg_to_rad(d.get("angolo", 0.0)) * flip
		var size: float = d.get("scala", 1.0)
		var at := Transform2D(turn, Vector2(size * flip, size), 0.0, Vector2(d.get("x", 0.0), d.get("y", 0.0)))
		out.insert(under if d.get("sotto", false) else out.size(), {"entry": piece, "at": at})
		under += 1 if d.get("sotto", false) else 0
	return out


## Una striscia flessibile (tentacolo, coda, braccio): radice a sinistra dell'immagine, punta a destra.
static func strip(entry: SpriteLibrary.Entry, scale: float) -> Line2D:
	var line := Line2D.new()
	line.texture = entry.texture
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.width = entry.size.y * scale
	return line


## Un arto a segmenti pieni (`anello` nel manifest: passo in unità): quanti ne servono lungo la spina, così piega e si allunga
## senza aprirsi né stirarsi. `profile` è la grossezza lungo l'arto, `flip` -1 per specchiarlo (la luce resta in alto).
static func draw_chain(on: CanvasItem, link: SpriteLibrary.Entry, spine: PackedVector2Array, profile: Array[Vector2], flip := 1.0, size := 1.0) -> void:
	var far := along(spine)
	if far.size() < 2:
		return
	var n := maxi(2, ceili(far[-1] / (float(link.info.anello) * size)))
	for k in range(n, -1, -1):      # dalla punta: l'anello verso la radice copre quello dopo
		var u := k / float(n)
		var j := 1
		while j < profile.size() - 1 and u > profile[j].x:
			j += 1
		var wide := size * remap(u, profile[j - 1].x, profile[j].x, profile[j - 1].y, profile[j].y)
		stamp(on, link, spine, far, u, Vector2(wide, wide * flip))


## Strada percorsa lungo la spina fino a ogni suo punto.
static func along(spine: PackedVector2Array) -> PackedFloat32Array:
	var far := PackedFloat32Array([0.0])
	for i in range(1, spine.size()):
		far.append(far[i - 1] + spine[i - 1].distance_to(spine[i]))
	return far


## Posa un'immagine a una frazione `u` della spina, girata come la spina in quel punto.
static func stamp(on: CanvasItem, e: SpriteLibrary.Entry, spine: PackedVector2Array, far: PackedFloat32Array, u: float, size: Vector2) -> void:
	var d := u * far[-1]
	var i := clampi(far.bsearch(d), 1, far.size() - 1)
	var a := spine[i - 1]
	var b := spine[i]
	var at := a.lerp(b, clampf((d - far[i - 1]) / maxf(far[i] - far[i - 1], 0.001), 0.0, 1.0))
	on.draw_set_transform(at, (b - a).angle(), size * e.scale)
	on.draw_texture(e.texture, -e.texture.get_size() / 2.0)


static func light() -> CanvasItemMaterial:
	if _light == null:
		_light = CanvasItemMaterial.new()
		_light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _light


func _add(d: Dictionary, host: Node2D, body: Sprite2D, material: ShaderMaterial) -> void:
	var entry := SpriteLibrary.get_entry(StringName(d.sprite))
	var p := Piece.new()
	p.at = Vector2(d.get("x", 0.0), d.get("y", 0.0))
	p.z = d.get("z", 0.0)
	p.turn = deg_to_rad(d.get("angolo", 0.0))
	p.flip = -1.0 if d.get("specchio", false) else 1.0
	p.move = StringName(d.get("moto", "fermo"))
	p.rate = d.get("ritmo", 1.0)
	p.phase = d.get("fase", 0.0)
	p.amount = d.get("ampiezza", 0.0)
	p.part = int(d.get("parte", -1))
	p.dead = StringName(d.get("morto", ""))
	p.door = d.get("porta", false)
	p.glow = d.get("somma", false)
	if p.move in [&"ondeggia", &"passo", &"frusta"]:
		p.amount = deg_to_rad(p.amount)
	var scale: float = d.get("scala", 1.0)
	if p.move == &"frusta":
		p.length = float(d.get("lungo", entry.size.x)) * scale
		if entry.info.has("anello"):
			p.node = Node2D.new()
			var side := signf(cos(p.turn) + 0.001)
			p.node.draw.connect(func() -> void: draw_chain(p.node, entry, p.spine, WHIP_PROFILE, side, scale))
		else:
			p.node = strip(entry, scale)
	else:
		var s := Sprite2D.new()
		_dress(s, entry)
		p.size = entry.scale * scale
		if p.move == &"scorre":
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.region_enabled = true
			s.region_rect = Rect2(0.0, 0.0, entry.texture.get_width(), float(d.lungo) / p.size)
		p.node = s
	p.node.material = light() if p.glow else material
	host.add_child(p.node)
	if d.get("sotto", false):
		host.move_child(p.node, body.get_index())
	pieces.append(p)


static func _dress(s: Sprite2D, entry: SpriteLibrary.Entry) -> void:
	s.texture = entry.texture
	s.offset = -entry.point("pivot") / entry.scale


## Un piano per ogni immagine diversa, sopra o sotto a `body`: i pezzi uguali di tutto lo sciame finiscono in fila (ActorView.line_up).
func rank(body: Sprite2D) -> void:
	var over: Array[Texture2D] = []
	var under: Array[Texture2D] = []
	for p in pieces:
		var side := over if p.node.get_index() > body.get_index() else under
		var image: Texture2D = p.node.get(&"texture")
		if image not in side:
			side.append(image)
		p.node.z_index = side.find(image) + 1 if side == over else side.find(image) - UNDER


## Ombre dei pezzi grandi, attaccate a quella del corpo. `below` è la scala dell'ombra rispetto al corpo.
func shade(shadow: Sprite2D) -> void:
	var images: Array[Texture2D] = []
	for p in pieces:
		var s := p.node as Sprite2D
		if s == null or p.glow or p.move == &"scorre" or s.texture.get_width() * p.size < SHADE_FROM or p.move == &"mira":
			continue
		p.shade = Sprite2D.new()
		p.shade.texture = s.texture
		p.shade.offset = s.offset
		p.shade.material = ActorView.shadow_material()
		shadow.add_child(p.shade)
		# Un piano per immagine: le ombre uguali di aerei diversi finiscono in fila. Sono tutte nere, chi sta sopra non si vede.
		if s.texture not in images:
			images.append(s.texture)
		p.shade.z_index = images.find(s.texture) + 1


## `tilt` è il rollio del corpo e `turned` la sua rotazione, in radianti; `aim` dove guarda chi mira, sullo schermo; `aims` lo stesso
## per ogni parte del boss; `walked` la strada fatta; `kick` va da 1 a 0 dopo ogni sparo, `charge` sale da 0 a 1 prima.
func update(dt: float, tilt: float, turned: float, aim := PI / 2.0, walked := 0.0, kick := 0.0, charge := 0.0,
		aims := PackedFloat32Array()) -> void:
	_t += dt * pace
	var lean := cos(tilt)
	var lift := sin(tilt)
	for p in pieces:
		if not p.node.visible:
			continue
		var f := TAU * (p.rate * _t + p.phase)
		p.node.position = Vector2(p.at.x * lean + p.z * lift, p.at.y)
		if p.move == &"frusta":
			_bend(p, f)
			continue
		var a := p.turn * p.flip
		var size := Vector2(p.size, p.size)
		match p.move:
			&"gira":
				a = p.turn + f
			&"batte":
				size.x *= 1.0 - p.amount * (0.5 + 0.5 * sin(f))
			&"ondeggia":
				a += p.amount * sin(f) * p.flip
			&"passo":
				a += p.amount * sin(TAU * (walked / STRIDE + p.phase)) * p.flip
			&"pulsa":
				size *= 1.0 + p.amount * sin(f)
			&"mira":
				a = (aims[p.part] if p.part >= 0 and p.part < aims.size() else aim) + PI / 2.0 - turned
				p.node.position += Vector2(0.0, RECOIL * kick).rotated(a)
			&"scorre":
				(p.node as Sprite2D).region_rect.position.y = -fposmod(walked * p.rate / p.size, (p.node as Sprite2D).texture.get_height())
			&"spara":
				p.node.modulate.a = 0.2 + 0.8 * maxf(kick, charge)
		p.node.rotation = a
		if p.move != &"gira":      # un rotore resta tondo, il resto si accorcia con il corpo
			size.x *= lean
		p.node.scale = Vector2(size.x * p.flip, size.y)
		if p.shade != null:
			p.shade.position = p.node.position / _unit
			p.shade.rotation = a
			p.shade.scale = p.node.scale / _unit


## Una frusta è un'onda che parte dalla radice e cresce verso la punta.
func _bend(p: Piece, f: float) -> void:
	var points := PackedVector2Array()
	var at := Vector2.ZERO
	var step := p.length / JOINTS
	for i in JOINTS + 1:
		points.append(at)
		var u := i / float(JOINTS)
		at += Vector2.from_angle(p.turn + p.amount * u * sin(f - u * 4.0)) * step
	if p.node is Line2D:
		(p.node as Line2D).points = points
	else:
		p.spine = points
		p.node.queue_redraw()


## Gli sportelli del boss: quello al centro è un'iride che si apre girando, i battenti ai lati scorrono verso l'esterno.
func open(amount: float) -> void:
	for p in pieces:
		if not p.door:
			continue
		if absf(p.at.x) < 1.0:
			p.node.rotation = amount * 1.4
			p.node.scale = Vector2.ONE * p.size * (1.0 + 0.35 * amount)
			p.node.modulate.a = 1.0 - smoothstep(0.35, 1.0, amount)
		else:
			p.node.position.x = p.at.x + signf(p.at.x) * 24.0 * amount
			p.node.rotation = signf(p.at.x) * 0.45 * amount


func flash(part := -1) -> void:
	for p in pieces:
		if not p.glow and p.node.visible and (part < 0 or p.part == part):
			Vfx.hit_flash(p.node)


func set_damage(amount: float) -> void:
	for p in pieces:
		if not p.glow:
			p.node.set_instance_shader_parameter(&"damage", amount)


## I pezzi della parte distrutta spariscono, o lasciano il loro rottame.
func break_part(part: int) -> void:
	for p in pieces:
		if p.part != part:
			continue
		if p.dead == &"" or not p.node is Sprite2D:
			p.node.visible = false
			if p.shade != null:
				p.shade.visible = false
			continue
		var entry := SpriteLibrary.get_entry(p.dead)
		_dress(p.node as Sprite2D, entry)
		p.size = entry.scale
		p.turn = 0.0 if p.move == &"gira" else p.node.rotation * p.flip
		p.move = &"fermo"
