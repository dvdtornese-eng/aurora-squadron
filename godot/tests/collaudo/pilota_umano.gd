extends RefCounted
## Un giocatore simulato con limiti umani: vede in ritardo, guarda solo i pericoli più vicini, ha la mano imprecisa e finita.
## Serve a misurare la difficoltà: il pilota automatico delle altre prove schiva troppo bene e non perde mai vite.

const LIVELLI := {
	# ritardo di reazione (s), quanto avanti guarda (s), pericoli seguiti insieme, errore della mano (unità), decisioni al secondo, velocità della mano
	&"novizio": {"ritardo": 0.42, "avanti": 0.55, "occhio": 5, "errore": 11.0, "ritmo": 5.0, "mano": 420.0},
	&"medio": {"ritardo": 0.30, "avanti": 0.8, "occhio": 10, "errore": 6.0, "ritmo": 8.0, "mano": 650.0},
	&"esperto": {"ritardo": 0.21, "avanti": 1.1, "occhio": 22, "errore": 3.0, "ritmo": 12.0, "mano": 1000.0},
	# riflessi medi, ma bombe e missili li spende appena servono a fare strada, senza tenerli da parte
	&"scaltro": {"ritardo": 0.26, "avanti": 0.95, "occhio": 15, "errore": 4.5, "ritmo": 10.0, "mano": 800.0, "largo": true},
}

## Velocità su cui misura gli spostamenti che prende in esame. Non è quella dell'aereo: con un aereo più pronto la mano non prova mosse
## più lunghe, altrimenti gli restano solo salti grandi e difende peggio di prima.
const PASSO := 420.0

var o: Dictionary
var rng := RandomNumberGenerator.new()
var _visto: Dictionary[Shot, float] = {}
var _raggi: Dictionary[Boss.Beam, float] = {}
var _raggi_nemici: Dictionary[FoeFire.Ray, float] = {}
var _pericoli: Dictionary[RefCounted, float] = {}
var _prossima := 0.0
var _meta := Vector2(180, 510)
var _dito := Vector2(180, 510)
var _missili_da := 0.0


func _init(livello: StringName, seme: int) -> void:
	o = LIVELLI[livello]
	rng.seed = seme


func muovi(s: Sim, dt: float) -> void:
	# i colpi nuovi stanno in fondo alla lista
	for i in range(s.enemy_shots.size() - 1, -1, -1):
		if _visto.has(s.enemy_shots[i]):
			break
		_visto[s.enemy_shots[i]] = s.time
	if _visto.size() > 600:
		_visto = _tieni(s)
	if s.boss == null or s.boss.beams.is_empty():
		_raggi.clear()
	else:
		for m in s.boss.beams:
			if not _raggi.has(m):
				_raggi[m] = s.time
	for r in s.foe.rays:
		if not _raggi_nemici.has(r):
			_raggi_nemici[r] = s.time
	if s.boss == null or s.boss.zones.is_empty() and s.boss.waves.is_empty():
		_pericoli.clear()
	else:
		for z: RefCounted in s.boss.zones + s.boss.waves:
			if not _pericoli.has(z) and z.delay <= 0.0:
				_pericoli[z] = s.time
	_prossima -= dt
	if _prossima <= 0.0:
		_prossima = 1.0 / o.ritmo * rng.randf_range(0.8, 1.2)
		_decidi(s)
	_dito = _dito.move_toward(_meta, o.mano * dt)
	s.input_target = _dito


## Distanza minima (x) e momento (y) in cui un punto passa vicino all'origine, entro `fino` secondi.
static func _passaggio(d: Vector2, v: Vector2, fino: float) -> Vector2:
	var t := clampf(-d.dot(v) / maxf(v.length_squared(), 0.01), 0.0, fino)
	return Vector2((d + v * t).length(), t)


## Quanto costa trovarsi sulla strada di un raggio, che sia ancora la linea sottile dell'avviso o che bruci già.
func _bruciature(s: Sim, qui: Vector2, va: Vector2, ta: float) -> float:
	var peggio := 0.0
	var fino: float = o.avanti + 0.5
	for m: Boss.Beam in _raggi:
		var acceso := maxf(m.warn, 0.0)
		if m not in s.boss.beams or s.time - _raggi[m] < o.ritardo or acceso > fino:
			continue
		var prima := NAN      # da che parte era un momento fa: chi lo attraversa si brucia anche se nessun istante lo coglie sopra
		for k in 8:
			var t := lerpf(acceso, minf(acceso + m.live, fino), k / 7.0)
			var me := qui + va * minf(t, ta) - Vector2(s.boss.x, s.boss.y) - m.at
			var verso := Vector2.from_angle(m.angle + m.turn * (t - acceso))
			var largo: float = m.width * (0.3 if m.pull else 0.5) + s.pilot.hit_radius + (40.0 if m.pull else 6.0)
			var lato := me.cross(verso)
			if me.dot(verso) > 0.0 and (absf(lato) < largo or not is_nan(prima) and prima * lato < 0.0):
				peggio = maxf(peggio, 900.0 * (1.2 - t / fino))
			prima = lato
	return peggio


## Come sopra, per i raggi dei nemici comuni.
func _bruciature_nemiche(s: Sim, qui: Vector2, va: Vector2, ta: float) -> float:
	var peggio := 0.0
	var fino: float = o.avanti + 0.5
	for m: FoeFire.Ray in _raggi_nemici.keys():
		if m not in s.foe.rays:
			_raggi_nemici.erase(m)
			continue
		var acceso := maxf(m.warn, 0.0)
		if s.time - _raggi_nemici[m] < o.ritardo or acceso > fino:
			continue
		var prima := NAN
		for k in 8:
			var t := lerpf(acceso, minf(acceso + m.live, fino), k / 7.0)
			var me := qui + va * minf(t, ta) - m.origin()
			var verso := Vector2.from_angle(m.angle + m.turn * (t - acceso))
			var lato := me.cross(verso)
			var largo := FoeFire.RAY_WIDTH * 0.5 + s.pilot.hit_radius + 6.0
			if me.dot(verso) > 0.0 and (absf(lato) < largo or not is_nan(prima) and prima * lato < 0.0):
				peggio = maxf(peggio, 900.0 * (1.2 - t / fino))
			prima = lato
	return peggio


## Bombe col mirino e fronti col varco, per chi li ha già visti.
func _minacce(s: Sim, qui: Vector2, va: Vector2, ta: float) -> float:
	var peggio := 0.0
	if s.boss == null:
		return peggio
	var fino: float = o.avanti + 0.6
	var r := s.pilot.hit_radius + 6.0
	for z in s.boss.zones:
		if not _pericoli.has(z) or s.time - _pericoli[z] < o.ritardo:
			continue
		var t := maxf(z.warn, 0.0)
		for k in 3:
			var tt := t + z.live * k / 2.0
			if tt <= fino and (qui + va * minf(tt, ta)).distance_to(z.at) < z.r + r:
				peggio += 900.0 * (1.2 - t / fino)
				break
	for w in s.boss.waves:
		if not _pericoli.has(w) or s.time - _pericoli[w] < o.ritardo:
			continue
		var parte := maxf(w.warn, 0.0)
		var prima := 0.0
		for k in 10:
			var t := parte + k * fino / 9.0
			if t > fino + 0.4:
				break
			var p := qui + va * minf(t, ta)
			var avanti: float = w.speed * (t - parte)
			var lato: float
			var varco: bool
			if w.wall:
				lato = p.y - (w.y + avanti)
				varco = absf(p.x - w.gap_x) < w.gap_w / 2.0 - r
			else:
				lato = p.distance_to(w.center) - (w.radius + avanti)
				varco = absf(angle_difference(w.gap, (p - w.center).angle())) < w.half - r / maxf(p.distance_to(w.center), 1.0)
			if not varco and (absf(lato) < w.thick / 2.0 + r or lato * prima < 0.0):
				peggio += 900.0 * (1.2 - t / (fino + 0.4))
				break
			prima = lato
	return peggio


## Il varco del fronte in arrivo: chi lo vede ci si mette davanti per tempo. INF se non c'è.
func _varco(s: Sim, qui: Vector2) -> Vector2:
	if s.boss == null:
		return Vector2.INF
	for w in s.boss.waves:
		if not _pericoli.has(w) or s.time - _pericoli[w] < o.ritardo:
			continue
		if w.wall:
			if w.y < qui.y:
				return Vector2(w.gap_x, qui.y)
		else:
			var d := qui.distance_to(w.center)
			if (w.speed > 0.0 and w.radius < d) or (w.speed < 0.0 and w.radius > d):
				return w.center + Vector2.from_angle(w.gap) * maxf(d, 90.0)
	return Vector2.INF


func _tieni(s: Sim) -> Dictionary[Shot, float]:
	var d: Dictionary[Shot, float] = {}
	for b in s.enemy_shots:
		d[b] = _visto.get(b, s.time)
	return d


func _decidi(s: Sim) -> void:
	var qui := Vector2(s.player.x, s.player.y)
	# --- pericoli visti: posizione, velocità, raggio
	var vicini: Array = []
	for b in s.enemy_shots:
		if s.time - _visto.get(b, s.time) < o.ritardo:
			continue
		var d := Vector2(b.x, b.y) - qui
		var v := Vector2(b.vx, b.vy)
		var t := clampf(-d.dot(v) / maxf(v.length_squared(), 1.0), 0.0, o.avanti)
		var passa := (d + v * t).length()
		if passa < 110.0:
			vicini.append([passa + t * 40.0, Vector2(b.x, b.y), v, b.r])
	for e in s.air:
		if e.dead or e.y < -20.0 or e.born < 0.0 or s.time - e.born < o.ritardo or _al_buio(s, e, qui):
			continue
		if e.kind == Enemy.Kind.TENTACLE:      # chi guarda evita il cerchio rosso e il braccio alzato
			if e.stance >= TentacleAI.State.AIM and e.stance <= TentacleAI.State.HOLD or e.stance == TentacleAI.State.RISE and e.stance_t > o.ritardo:
				vicini.append([5.0, e.to, Vector2.ZERO, 22.0])
				vicini.append([8.0, e.spine[TentacleAI.HEART], Vector2.ZERO, 14.0])
			continue
		var v := Vector2(0, 60)
		if not is_nan(e.prev_x):
			v = Vector2(cos(e.heading), sin(e.heading)) * maxf(60.0, e.v0) if not is_nan(e.heading) else v
		var d := Vector2(e.x, e.y) - qui
		if d.length() < 190.0:
			vicini.append([d.length() * 0.5, Vector2(e.x, e.y), v, e.r + 3.0])
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
		for p in s.boss.parts:
			if p.alive and Vector2(p.x, p.y).distance_to(qui) < 160.0:
				vicini.append([10.0, Vector2(p.x, p.y), Vector2.ZERO, p.r + 6.0])
			if p.alive and p.strike > o.ritardo and p.strike < BossBrain.WINDUP + BossBrain.STRIKE:      # il mirino di un arto che si carica
				vicini.append([5.0, p.to, Vector2.ZERO, p.r + 8.0])
	vicini.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if vicini.size() > o.occhio:
		vicini.resize(o.occhio)

	# --- dove vorrebbe stare
	var voglia := Vector2(qui.x, s.field_h - 120.0)
	var peso := 0.35
	var basso := INF
	for lista: Array[Enemy] in [s.air, s.ground]:
		for e in lista:
			if e.dead or e.under or e.y < 10.0 or e.y > qui.y - 50.0 or _al_buio(s, e, qui):
				continue
			var c := absf(e.x - qui.x) + (qui.y - e.y) * 0.25
			if s.sortie != null and _serve(s, e):
				c = c * 0.5 - 30.0
			if c < basso:
				basso = c
				voglia.x = e.x
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
		voglia.x = s.boss.x
		for p in s.boss.parts:
			if p.alive:
				voglia.x = p.x
				break
		voglia.y = s.field_h - 100.0
	var varco := _varco(s, qui)
	if varco.is_finite():
		voglia = varco
		peso = 1.6
	var premio := Vector2.INF
	for it in s.pickups:
		if it.y > 60.0 and (not premio.is_finite() or qui.distance_to(Vector2(it.x, it.y)) < qui.distance_to(premio)):
			premio = Vector2(it.x, it.y)
	if not premio.is_finite() and s.sortie != null:
		premio = _da_prendere(s, qui)
	if premio.is_finite() and not varco.is_finite():
		voglia = premio
		peso = 0.6

	# --- sceglie tra qualche spostamento possibile
	var r := s.pilot.hit_radius
	var corsa: float = minf(o.mano, PASSO * s.pilot.speed) * o.avanti * 0.6
	var meglio := INF
	var scelta := voglia
	var candidati: Array[Vector2] = [qui, voglia.clamp(qui - Vector2(corsa, corsa), qui + Vector2(corsa, corsa))]
	for i in 8:
		var a := i * TAU / 8.0
		candidati.append(qui + Vector2(cos(a), sin(a)) * corsa)
		candidati.append(qui + Vector2(cos(a), sin(a)) * corsa * 0.35)
	for c in candidati:
		c = c.clamp(Vector2(Player.MARGIN, 150.0), Vector2(K.W - Player.MARGIN, s.field_h - Player.BOTTOM))
		var costo := c.distance_to(voglia) * peso + absf(c.x - K.W / 2.0) * 0.05
		# va verso c alla sua velocità, poi sta fermo: due tratti rettilinei
		var ta := clampf(qui.distance_to(c) / minf(o.mano, Player.FOLLOW_SPEED * s.pilot.speed), 0.02, o.avanti)
		var va := (c - qui) / ta
		for p: Array in vicini:
			var rel: Vector2 = p[1] - qui
			var lato: float = p[3] + r
			var g1 := _passaggio(rel, p[2] - va, ta)
			var g2 := _passaggio(p[1] + p[2] * ta - c, p[2], o.avanti - ta)
			for g: Vector2 in [g1, Vector2(g2.x, g2.y + ta)]:
				var gap := g.x - lato
				if gap < 0.0:
					costo += 900.0 * (1.2 - g.y / o.avanti)
				elif gap < 14.0:
					costo += (14.0 - gap) * 9.0
		costo += _bruciature(s, qui, va, ta) + _bruciature_nemiche(s, qui, va, ta) + _minacce(s, qui, va, ta) + _fulmini(s, c)
		if costo < meglio:
			meglio = costo
			scelta = c
	_meta = scelta + Vector2(rng.randfn(0.0, o.errore), rng.randfn(0.0, o.errore * 0.7))

	# --- armi speciali: la bomba quando si sente chiuso, i missili quando c'è da colpire
	if o.has("largo"):
		_spara_tutto(s, meglio)
		return
	if s.inv <= 0.0 and s.shield <= 0.0 and s.bombs > 0 and meglio > 450.0 and rng.randf() < (0.5 if s.lives <= 1 else 0.25):
		s.use_bomb()
	if s.twist.kind == Twist.JAM and s.missile_stock > 0 and s.air.size() >= 2 and s.time - _missili_da > 1.6:      # con le mitragliatrici ferme restano quelli
		_missili_da = s.time
		s.use_missiles()
	var grosso := s.boss != null and s.boss.phase == Boss.Phase.FIGHT
	for e in s.air:
		grosso = grosso or (e.max_hp >= 7.0 and e.y > 20.0)
	if grosso and s.missile_stock > 0 and s.time - _missili_da > 6.0 and rng.randf() < 0.15:
		_missili_da = s.time
		s.use_missiles()
	# la mossa speciale: appena c'è qualcosa che la merita, o per tirarsi fuori da un guaio
	if s.charge >= 1.0 and (grosso or s.air.size() >= 5 or s.lives <= 1 and s.enemy_shots.size() > 4):
		s.use_special()


## Chi non risparmia: bomba su un cielo pieno o addosso al boss, missili a ogni gruppo, mossa speciale appena è carica.
func _spara_tutto(s: Sim, pericolo: float) -> void:
	var boss := s.boss != null and s.boss.phase == Boss.Phase.FIGHT
	var folla := 0
	for lista: Array[Enemy] in [s.air, s.ground]:
		for e in lista:
			folla += 1 if not e.dead and e.y > 10.0 and e.y < s.field_h - 80.0 else 0
	if s.bombs > 0 and s.bomb_t <= 0.0 and s.shield <= 0.0 and (pericolo > 450.0 or folla >= 6 or s.enemy_shots.size() >= 14 or boss and s.bombs > 1):
		s.use_bomb()
	if s.missile_stock > 0 and s.time - _missili_da > 2.0 and (boss or folla >= 3):
		_missili_da = s.time
		s.use_missiles()
	if s.charge >= 1.0 and (boss or folla >= 3 or pericolo > 450.0):
		s.use_special()


## Al buio si vede solo vicino all'aereo; i colpi invece si vedono sempre.
func _al_buio(s: Sim, e: Enemy, qui: Vector2) -> bool:
	return s.twist.kind == Twist.DARK and Vector2(e.x, e.y).distance_to(qui) > Twist.SIGHT


## Stare nella colonna di luce costa, da quando la si è notata.
func _fulmini(s: Sim, c: Vector2) -> float:
	var peggio := 0.0
	for b in s.twist.bolts:
		if b.t > o.ritardo and absf(c.x - b.x) < Twist.HALF + s.pilot.hit_radius + 8.0:
			peggio = 700.0
	return peggio


## Nella campagna cerca prima quello che chiedono gli ordini: chi gioca lo legge sullo schermo.
func _serve(s: Sim, e: Enemy) -> bool:
	for t: Sorties.Task in s.sortie.goal.orders + [s.sortie.goal.main]:
		if t.kind == Sorties.Goal.ACE and e.ace or t.kind == Sorties.Goal.DOWN and e.id == t.what and t.left() > 0 or t.kind == Sorties.Goal.ROCKS and e.kind == Enemy.Kind.ROCK \
				or e.payload > 0 and t.kind in [Sorties.Goal.ESCORT, Sorties.Goal.DEFEND]:
			return true
	return false


## Le gabbie in vista e, se l'obiettivo sono le monete, quella più comoda. INF se non c'è niente.
func _da_prendere(s: Sim, qui: Vector2) -> Vector2:
	if s.rescue != null:
		for c in s.rescue.captives:
			if c.seen and not c.freed and c.y > 60.0 and c.y < s.field_h - 60.0:
				return Vector2(c.x, maxf(c.y, 200.0) + 30.0)
	var meglio := Vector2.INF
	if s.sortie.goal.orders.any(func(t: Sorties.Task) -> bool: return t.kind == Sorties.Goal.COINS and t.left() > 0):
		for c in s.coins:
			var qua := Vector2(c.x, c.y)
			if c.y > 180.0 and c.y < s.field_h - 40.0 and (not meglio.is_finite() or qui.distance_to(qua) < qui.distance_to(meglio)):
				meglio = qua
	return meglio
