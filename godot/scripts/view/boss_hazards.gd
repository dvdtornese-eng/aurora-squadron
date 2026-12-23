class_name BossHazards
extends RefCounted
## Bombe a bersaglio e fronti col varco di un boss. Solo figura: legge `Boss.zones` e `Boss.waves`, non tocca niente.
## Tre strati: per terra (ombre e mirini), in aria (proiettili, creste, spruzzi) e luce (bagliori in additivo).

## Colore del «di qui si passa», uguale per ogni boss: si impara una volta.
const SAFE := Color(0.55, 1.0, 0.72)
const DANGER := Color(1.0, 0.2, 0.1)
## Ogni quante unità c'è uno sbuffo lungo il fronte.
const BILLOW_STEP := 10.0
## Proiettile di ogni boss: immagine degli effetti (vuota = globo), ingrandimento, quanto sale.
const SHOTS := {&"flagship": [&"bomb", 2.3, 46.0], &"zeppelin": [&"bomb", 2.3, 70.0], &"land_cruiser": [&"bomb", 2.6, 130.0],
		&"hammerhead": [&"rocket", 2.3, 80.0], &"octopus": [&"", 1.0, 110.0]}


## Un tratto continuo di fronte: punti sulla linea, direzione in cui avanza, quanto è pieno (0 ai bordi del varco), strada lungo la linea.
class Front extends RefCounted:
	var at := PackedVector2Array()
	var ahead := PackedVector2Array()
	var full := PackedFloat32Array()
	var along := PackedFloat32Array()


var under := Node2D.new()
var over := Node2D.new()
var light := Node2D.new()

var _boss: Boss
var _field_h := 640.0
var _t := 0.0
var _kind := BossArt.Kind.FIRE
var _batch := BossBatch.new()
var _spray := 0.0
var _jets: Array[Vector2] = []
## Vero se sugli strati c'è disegnato qualcosa: va ridisegnato anche quando il boss ha appena tolto tutto.
var _drawn := false


func _init() -> void:
	under.draw.connect(_draw_under)
	over.draw.connect(_draw_over)
	light.draw.connect(_draw_light)
	light.material = Rig.light()
	for n: Node2D in [under, over, light]:
		n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func clear() -> void:
	_boss = null
	for n: Node2D in [under, over, light]:
		n.queue_redraw()


func update(delta: float, sim: Sim) -> void:
	_boss = sim.boss
	_field_h = sim.field_h
	_t += delta
	if _boss != null:
		_kind = BossArt.theme_of(_boss.type)
		_splashes(delta)
	var busy := _boss != null and (not _boss.zones.is_empty() or not _boss.waves.is_empty())
	if busy or _drawn:
		_drawn = busy
		for n: Node2D in [under, over, light]:
			n.queue_redraw()


## Ogni tanto dalla cresta salta un po' d'acqua o di terra vera, con gli effetti di sempre.
func _splashes(delta: float) -> void:
	_spray -= delta
	if _spray > 0.0:
		return
	_spray = 0.11
	if _jets.is_empty() or _kind != BossArt.Kind.WATER and _kind != BossArt.Kind.DUST:
		return
	var at: Vector2 = _jets.pick_random()
	Vfx.play(&"impact_water" if _kind == BossArt.Kind.WATER else &"impact_ground", at, 1.3)


# ================= bombe =================

## Quanto è avanti il volo, da 0 a 1.
func _flight(z: Boss.Zone) -> float:
	return clampf(1.0 - z.warn / maxf(0.01, z.flight), 0.0, 1.0)


func _shot() -> Array:
	return SHOTS.get(_boss.type, [&"", 1.0, 100.0])


## Dove sta il proiettile sullo schermo: segue un arco.
func _shot_at(z: Boss.Zone, k: float) -> Vector2:
	var swerve := (BossArt.hash01(int(z.at.x), int(z.at.y)) - 0.5) * 76.0
	return z.from.lerp(z.at, k) + Vector2(swerve, -float(_shot()[2])) * sin(k * PI)


func _draw_under() -> void:
	if _boss == null:
		return
	var glow := BossArt.glow()
	var falling := _boss.zones.filter(func(z: Boss.Zone) -> bool: return z.delay <= 0.0 and z.warn > 0.0)
	# Un giro per ogni tipo di segno, non per ogni bomba: quelli uguali, in fila, costano un disegno solo.
	# la conca di pericolo: si scurisce e si arrossa mentre la bomba scende
	for z: Boss.Zone in falling:
		var k := _flight(z)
		var beat := 1.0 if Settings.reduced_flashes else 0.8 + 0.2 * sin(_t * (9.0 + 14.0 * k))
		_blot(under, glow, z.at, z.r * 1.7, Color(0.12, 0.0, 0.0, 0.25 + 0.3 * k))
		_blot(under, glow, z.at, z.r * 1.35, Color(DANGER, (0.2 + 0.4 * k) * beat))
	for z: Boss.Zone in falling:
		Stamps.disc(under, z.at, z.r * _flight(z), Color(DANGER, 0.16))
	# orlo in rilievo: ombra sotto, filo chiaro sopra
	for z: Boss.Zone in falling:
		Stamps.ring(under, z.at + Vector2(1.0, 1.8), z.r, Color(0.1, 0.0, 0.0, 0.55), 3.2)
	for z: Boss.Zone in falling:
		Stamps.ring(under, z.at, z.r, Color(1.0, 0.34, 0.2, 0.55 + 0.45 * _flight(z)), 2.2)
	for z: Boss.Zone in falling:
		Stamps.glint(under, z.at, z.r - 1.8, Color(1.0, 0.85, 0.6, 0.7), 0.9)
	var arrows := Shapes.new()
	for z: Boss.Zone in falling:
		var k := _flight(z)
		var close := lerpf(z.r * 1.65, z.r, k)
		var turn := 0.0 if Settings.reduced_motion else _t * 1.6
		for i in 4:
			var d := Vector2.from_angle(turn + i * PI / 2.0)
			var side := d.orthogonal() * 4.0
			var tip := z.at + d * (close - 7.0)
			var wing := z.at + d * (close + 2.0)
			arrows.polygon([tip + Vector2(1.0, 1.8), wing + side + Vector2(1.0, 1.8), wing - side + Vector2(1.0, 1.8)], Color(0.12, 0.02, 0.0, 0.5))
			arrows.polygon([tip, wing + side, wing], Color(1.0, 0.88, 0.42, 0.4 + 0.55 * k))
			arrows.polygon([tip, wing, wing - side], Color(0.9, 0.55, 0.12, 0.4 + 0.55 * k))
	arrows.flush(under)
	# l'ombra del proiettile corre per terra
	for z: Boss.Zone in falling:
		var k := _flight(z)
		_blot(under, glow, z.from.lerp(z.at, k), (7.0 + 11.0 * k) * 1.5, Color(0.0, 0.0, 0.02, 0.3 + 0.45 * k))
	_wave_shadows()


func _draw_over() -> void:
	_jets.clear()
	if _boss == null:
		return
	for w in _boss.waves:
		if w.delay <= 0.0:
			_draw_wave(w)
	_draw_blasts()
	var shot := _shot()
	var orbs := BossArt.puff(BossArt.Kind.INK if _boss.type == &"octopus" else BossArt.theme_of(_boss.type))
	for z in _boss.zones:
		if z.delay > 0.0 or z.warn <= 0.0:
			continue
		var k := _flight(z)
		var at := _shot_at(z, k)
		var near := 1.0 + 0.7 * sin(k * PI)
		var way := at - _shot_at(z, maxf(0.0, k - 0.05))
		if way.length_squared() < 0.01:
			way = z.at - z.from
		if shot[0] == &"":
			for i in range(4, 0, -1):      # la scia di gocce
				var back := _shot_at(z, maxf(0.0, k - 0.045 * i))
				_batch.puff(back + Vector2(sin(_t * 17.0 + i * 2.0), cos(_t * 13.0 + i)) * 2.0, (7.0 - i) * near, Color(1, 1, 1, 0.95 - i * 0.18), i)
			var wob := 1.0 + 0.1 * sin(_t * 23.0 + z.at.x)
			_batch.puff(at, 11.0 * near * wob, Color.WHITE, int(z.at.x))
			_batch.puff(at + Vector2(-3.0, -3.0) * near, 5.0 * near, Color.WHITE, int(z.at.y))
			_batch.flush(over, orbs)
			continue
		var smoke := BossArt.puff(BossArt.Kind.DUST)
		for i in range(5, 0, -1):
			var back := _shot_at(z, maxf(0.0, k - 0.035 * i))
			_batch.puff(back, (2.0 + i * 1.3) * near, Color(0.62, 0.6, 0.62, 0.55 - i * 0.08), i)
		_batch.flush(over, smoke)
		var e := SpriteLibrary.get_entry(shot[0])
		var size: float = e.scale * float(shot[1]) * near
		over.draw_set_transform(at, way.angle() + PI / 2.0, Vector2.ONE * size)
		var tone := Color(0.7, 0.68, 0.66) if _boss.type == &"land_cruiser" else Color.WHITE
		over.draw_texture(e.texture, -e.texture.get_size() / 2.0, tone)
		over.draw_set_transform(Vector2.ZERO)


## Dove fa male adesso: una palla di fuoco (o d'inchiostro) che si gonfia, grande quanto la zona.
func _draw_blasts() -> void:
	var ink := _boss.type == &"octopus"
	for z in _boss.zones:
		if z.delay > 0.0 or z.warn > 0.0:
			continue
		var on := clampf(z.live / 0.22, 0.0, 1.0)
		var grow := 1.0 - 0.45 * on * on
		var seed := int(z.at.x * 3.0 + z.at.y)
		for i in 7:
			var h := BossArt.hash01(seed, i)
			var off := Vector2.from_angle(i * TAU / 6.0 + h) * (z.r * 0.62 * grow if i < 6 else 0.0)
			_batch.puff(z.at + off + Vector2(0.0, -6.0 * (1.0 - on)), z.r * (0.4 + 0.2 * h if i < 6 else 0.62) * grow,
					Color(1, 1, 1, minf(1.0, on * 1.8)), i)
	_batch.flush(over, BossArt.puff(BossArt.Kind.INK if ink else BossArt.Kind.FIRE))


func _draw_light() -> void:
	if _boss == null:
		return
	var glow := BossArt.glow()
	for w in _boss.waves:
		if w.delay <= 0.0:
			_wave_light(w)
	var shot := _shot()
	for z in _boss.zones:
		if z.delay > 0.0:
			continue
		if z.warn <= 0.0:      # lo scoppio: un bagliore sotto la palla di fuoco
			var on := clampf(z.live / 0.22, 0.0, 1.0)
			var color := Color(0.6, 0.2, 1.0) if _boss.type == &"octopus" else Color(1.0, 0.45, 0.08)
			_blot(light, glow, z.at, z.r * 1.5, Color(color, 0.55 * on))
			continue
		var k := _flight(z)
		var at := _shot_at(z, k)
		var near := 1.0 + 0.7 * sin(k * PI)
		var hot := Color(0.62, 0.15, 1.0, 0.5) if shot[0] == &"" else Color(1.0, 0.55, 0.15, 0.85)
		var tail := at - _shot_at(z, maxf(0.0, k - 0.05))
		tail = -tail.normalized() if tail.length_squared() > 0.01 else Vector2.UP
		_blot(light, glow, at, 15.0 * near, Color(hot, 0.45))
		if shot[0] != &"":
			var flicker := 0.85 + 0.15 * sin(_t * 47.0 + z.at.x)
			_blot(light, glow, at + tail * 17.0 * near, 8.0 * near * flicker, hot)
			_blot(light, glow, at + tail * 14.0 * near, 4.0 * near, Color(1.0, 0.95, 0.75, 0.9))


func _blot(on: Node2D, texture: Texture2D, at: Vector2, radius: float, color: Color) -> void:
	on.draw_texture_rect(texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


# ================= fronti =================

## I tratti visibili di un fronte, fuori dal varco.
func _fronts(w: Boss.Wave) -> Array[Front]:
	var out: Array[Front] = []
	var ahead_sign := 1.0 if w.speed >= 0.0 else -1.0
	if w.wall:
		if w.y < -60.0 or w.y > _field_h + 40.0:
			return out
		for span: Vector2 in [Vector2(-40.0, w.gap_x - w.gap_w / 2.0), Vector2(w.gap_x + w.gap_w / 2.0, K.W + 40.0)]:
			if span.y - span.x < 6.0:
				continue
			var f := Front.new()
			var n := maxi(2, ceili((span.y - span.x) / 9.0))
			for i in n + 1:
				var x := lerpf(span.x, span.y, i / float(n))
				var edge := absf(x - w.gap_x) - w.gap_w / 2.0
				f.at.append(Vector2(x, w.y + sin(x * 0.055 + _t * 5.0) * 3.0))
				f.ahead.append(Vector2(0.0, ahead_sign))
				f.full.append(smoothstep(0.0, 22.0, edge))
				f.along.append(x)
			out.append(f)
		return out
	var open := TAU - 2.0 * w.half
	var length := open * w.radius
	var n := clampi(ceili(length / 9.0), 16, 130)
	var f := Front.new()
	for i in n + 1:
		var u := i / float(n)
		var a := w.gap + w.half + open * u
		var dir := Vector2.from_angle(a)
		var at := w.center + dir * (w.radius + sin(a * 9.0 + _t * 6.0) * 1.8)
		var seen := at.x > -70.0 and at.x < K.W + 70.0 and at.y > -70.0 and at.y < _field_h + 70.0
		if not seen:
			if f.at.size() > 1:
				out.append(f)
			f = Front.new()
			continue
		f.at.append(at)
		f.ahead.append(dir * ahead_sign)
		f.full.append(smoothstep(0.0, 20.0, minf(u, 1.0 - u) * length))
		f.along.append(u * length)
	if f.at.size() > 1:
		out.append(f)
	return out


## Quanto si vede: prima che parta è un fantasma che pulsa, poi è pieno.
func _presence(w: Boss.Wave) -> float:
	if w.warn <= 0.0:
		return 1.0
	var beat := 0.0 if Settings.reduced_flashes else 0.08 * sin(_t * 13.0)
	return (0.38 + beat) * clampf(w.t * 4.0, 0.0, 1.0)


## Una striscia a due falde lungo il fronte, con l'immagine della sezione; `shift` la sposta, `wide` la allarga.
func _strip(f: Front, w: Boss.Wave, shift: Vector2, wide: float, tone: Color, lit: bool) -> void:
	var rows: Array = [[w.thick * 0.95, 0.0], [w.thick * 0.2, 0.24], [-w.thick * 2.3, 1.0]]
	var scroll := _t * 0.5
	for i in f.at.size() - 1:
		for r in 2:
			var p: Array[Vector2] = []
			var uv: Array[Vector2] = []
			var col: Array[Color] = []
			for c: Array in [[i, r], [i + 1, r], [i + 1, r + 1], [i, r + 1]]:
				var j: int = c[0]
				var row: Array = rows[c[1]]
				var full := f.full[j]
				p.append(f.at[j] + f.ahead[j] * float(row[0]) * wide * (0.3 + 0.7 * full) + shift)
				uv.append(Vector2(f.along[j] / 90.0 + scroll, row[1]))
				var shade := clampf(0.86 + 0.24 * f.ahead[j].dot(BossArt.LIGHT), 0.6, 1.0) if lit else 1.0
				col.append(Color(tone.r * shade, tone.g * shade, tone.b * minf(1.0, shade * 1.06), tone.a * (0.25 + 0.75 * full)))
			_batch.quad(p[0], p[1], p[2], p[3], uv[0], uv[1], uv[2], uv[3], col[0], col[1], col[2], col[3])


func _wave_shadows() -> void:
	var drop := Vector2(7.0, 13.0)
	for w in _boss.waves:
		if w.delay > 0.0 or w.warn > 0.0:
			continue
		for f in _fronts(w):
			_strip(f, w, drop, 1.0, Color(0.0, 0.02, 0.05, 0.5), false)
	_batch.flush(under, BossArt.ridge(_kind))


func _draw_wave(w: Boss.Wave) -> void:
	var fronts := _fronts(w)
	var seen := _presence(w)
	for f in fronts:
		_strip(f, w, Vector2.ZERO, 1.0, Color(1, 1, 1, seen), true)
	_batch.flush(over, BossArt.ridge(_kind))
	# sbuffi uno sull'altro lungo la cresta: è ciò che dà il corpo
	var drops := 0
	for f in fronts:
		var next := f.along[0]
		for i in f.at.size() - 1:
			while next < f.along[i + 1]:
				var u := inverse_lerp(f.along[i], f.along[i + 1], next)
				var id := int(next / BILLOW_STEP)
				var h := BossArt.hash01(id, 7)
				var g := BossArt.hash01(id, 23)
				next += BILLOW_STEP
				var full := lerpf(f.full[i], f.full[i + 1], u)
				if full < 0.12:
					continue
				var ahead := f.ahead[i]
				var at := f.at[i].lerp(f.at[i + 1], u)
				var roll := sin(_t * (6.0 + 3.0 * h) + h * TAU)
				var size := w.thick * (0.36 + 0.3 * h + 0.07 * roll) * full * (0.68 if _kind == BossArt.Kind.ENERGY else 1.0)
				var shade := clampf(0.9 + 0.2 * ahead.dot(BossArt.LIGHT), 0.66, 1.0)
				var tone := Color(shade, shade, shade, seen * (0.75 if w.warn > 0.0 else 1.0))
				_batch.puff(at - ahead * (w.thick * (0.35 + 0.5 * g)) + Vector2(0.0, roll * 1.2), size * 0.82, Color(tone, tone.a * 0.6), id + 1)
				_batch.puff(at + ahead * (w.thick * 0.12 * roll) + ahead.orthogonal() * (g - 0.5) * 6.0, size, tone, id)
				if w.warn <= 0.0 and id % 2 == 0:      # schizzi che saltano davanti
					var k := fposmod(_t * (1.5 + g) + h, 1.0)
					var lift := Vector2(0.0, -sin(k * PI) * (8.0 + 9.0 * g))
					_batch.puff(at + ahead * (w.thick * 0.4 + k * 20.0) + ahead.orthogonal() * (g - 0.5) * 12.0 + lift,
							(3.6 - 2.6 * k) * full, Color(1, 1, 1, 1.0 - k), id)
					drops += 1
					if drops % 5 == 0:
						_jets.append(at)
	_batch.flush(over, BossArt.puff(_kind))
	if _kind == BossArt.Kind.ENERGY and w.warn <= 0.0:
		_draw_bolts(w, fronts)
	_draw_gap(w, seen)


## Due filamenti che saltano da un capo all'altro del fronte e cambiano forma di scatto.
func _draw_bolts(w: Boss.Wave, fronts: Array[Front]) -> void:
	var beat := 0 if Settings.reduced_flashes else int(_t * 16.0)
	for strand in 2:
		for f in fronts:
			var bolt := PackedVector2Array()
			for i in f.at.size():
				var jag := BossArt.hash01(i + strand * 977, beat) - 0.5
				bolt.append(f.at[i] + f.ahead[i] * (w.thick * (0.55 - 0.9 * strand) + jag * 19.0 * f.full[i]))
			over.draw_polyline(bolt, Color(0.6, 0.2, 1.0, 0.75), 4.2, true)
			over.draw_polyline(bolt, Color(1.0, 0.95, 1.0), 1.3, true)


## Gli estremi del varco, e le frecce che dicono di passare di lì.
func _gap_ends(w: Boss.Wave) -> Array[Vector2]:
	if w.wall:
		return [Vector2(w.gap_x - w.gap_w / 2.0, w.y), Vector2(w.gap_x + w.gap_w / 2.0, w.y)]
	return [w.center + Vector2.from_angle(w.gap - w.half) * w.radius, w.center + Vector2.from_angle(w.gap + w.half) * w.radius]


## Centro del varco e direzione in cui il fronte avanza lì.
func _gap_way(w: Boss.Wave) -> Array[Vector2]:
	if w.wall:
		return [Vector2(w.gap_x, w.y), Vector2(0.0, signf(w.speed))]
	var dir := Vector2.from_angle(w.gap)
	return [w.center + dir * w.radius, dir * signf(w.speed)]


func _draw_gap(w: Boss.Wave, seen: float) -> void:
	for p in _gap_ends(w):      # due teste piene ai lati del passaggio
		_batch.puff(p, w.thick * 0.78, Color(1, 1, 1, maxf(seen, 0.7)), 0)
		_batch.puff(p + Vector2(0.0, -w.thick * 0.45), w.thick * 0.42, Color(1, 1, 1, maxf(seen, 0.7)), 1)
	_batch.flush(over, BossArt.puff(_kind))
	var way := _gap_way(w)
	var back := -way[1]
	var side := back.orthogonal() * 9.0
	for i in 3:
		var k := 1.0 - fposmod(_t * 1.8 - i / 3.0, 1.0) if not Settings.reduced_motion else (i + 0.5) / 3.0
		var at := way[0] - back * 20.0 + back * (i * 13.0)
		var line := PackedVector2Array([at - back * 6.0 + side, at + back * 3.0, at - back * 6.0 - side])
		var shade := PackedVector2Array()
		for p in line:
			shade.append(p + Vector2(1.2, 2.2))
		var a := 0.45 + 0.55 * (1.0 - k)
		over.draw_polyline(shade, Color(0.0, 0.1, 0.06, a * 0.8), 4.4, true)
		over.draw_polyline(line, Color(SAFE, a), 3.0, true)
		over.draw_polyline(PackedVector2Array([line[0] + Vector2(0, -0.8), line[1] + Vector2(0, -0.8), line[2] + Vector2(0, -0.8)]), Color(1, 1, 1, a * 0.7), 0.9, true)


func _wave_light(w: Boss.Wave) -> void:
	var glow := BossArt.glow()
	var color := BossArt.tint(_kind)
	var strong := 0.5 if _kind == BossArt.Kind.ENERGY or _kind == BossArt.Kind.VENOM else 0.2
	var fronts := _fronts(w)
	var seen := _presence(w)
	for f in fronts:
		_strip(f, w, Vector2.ZERO, 0.75, Color(color, strong * seen), false)
	_batch.flush(light, BossArt.ridge(_kind))
	for p in _gap_ends(w):
		_blot(light, glow, p, w.thick * 1.25, Color(SAFE, 0.5))
	if w.warn > 0.0:
		_draw_lane(w)


## Prima che parta: un fascio di luce dice dove mettersi.
func _draw_lane(w: Boss.Wave) -> void:
	var a := clampf(w.t * 3.0, 0.0, 1.0) * 0.34
	var clear := Color(SAFE, 0.0)
	var soft := Color(SAFE, a)
	if w.wall:
		var top := w.y
		var bottom := _field_h
		if bottom - top < 10.0:
			return
		var half := w.gap_w / 2.0
		for side: float in [-1.0, 1.0]:
			light.draw_polygon(PackedVector2Array([Vector2(w.gap_x, top), Vector2(w.gap_x + side * half, top), Vector2(w.gap_x + side * half, bottom), Vector2(w.gap_x, bottom)]),
					PackedColorArray([Color(SAFE, a * 0.35), soft, Color(SAFE, a * 0.3), clear]))
			light.draw_line(Vector2(w.gap_x + side * half, top), Vector2(w.gap_x + side * half, bottom), Color(SAFE, a * 1.6), 1.4, true)
		return
	var near := 16.0
	var far := w.radius + (60.0 if w.speed < 0.0 else 300.0)
	var reach := lerpf(near, far, 0.45)
	# a spicchi e a due tratti: pieno nel mezzo, sfuma ai lati, al centro e in fondo
	var steps := 6
	for i in steps:
		var u0 := i / float(steps)
		var u1 := (i + 1) / float(steps)
		var p := Vector2.from_angle(w.gap - w.half + 2.0 * w.half * u0)
		var q := Vector2.from_angle(w.gap - w.half + 2.0 * w.half * u1)
		var c0 := Color(SAFE, a * sin(u0 * PI))
		var c1 := Color(SAFE, a * sin(u1 * PI))
		light.draw_polygon(PackedVector2Array([w.center + p * near, w.center + p * reach, w.center + q * reach, w.center + q * near]),
				PackedColorArray([clear, c0, c1, clear]))
		light.draw_polygon(PackedVector2Array([w.center + p * reach, w.center + p * far, w.center + q * far, w.center + q * reach]),
				PackedColorArray([c0, clear, clear, c1]))
