class_name Duo
extends Sortie
## Una partita per due in volo (docs/DUO.md). Aggiunge a un quadro della campagna quello che serve per giocare insieme:
##   la bolla     chi finisce i colpi non esce: resta in una bolla finché l'altro non la tocca. Si perde solo se si cade tutti e due
##   la regola    il gioco della partita (`DuoRule`)
##   il copilota  senza un secondo telefono l'altro aereo lo guida il computer (`Copilot`)
## I due aerei valgono uguale: stessi colpi da reggere, stesse mitragliatrici, e i nemici mirano un po' all'uno e un po' all'altro.

signal fell(who: int)
signal freed(who: int)
## Un momento del gioco della partita, per suoni ed effetti: `zap`, `key`, `open`, `pass`, `tick`, `boom`, `launch`, `block`, `swap`, `catch`, `miss`,
## `crown`, `link`, `cut`, `duet`, `back`.
signal happened(what: StringName, at: Vector2)

enum { ONE, TWO, BOTH }

const NAMES: Array[String] = ["P1", "P2"]
const TINTS: Array[Color] = [Color("6fd3ff"), Color("ffb05c")]
## La tinta che distingue l'aereo dell'amico.
const MATE := Color(1.0, 0.86, 0.58)
## Colpi che ogni aereo regge, e quanti ne ha chi esce dalla bolla.
const ARMOR := 3
const RESCUED := 2
## Quanto vicini per toccarsi, e quanto piano va la bolla verso il compagno.
const TOUCH := 36.0
const DRIFT := 34.0
## Contro due aerei i nemici reggono di più e sparano più fitto.
const HIDE := 2.6
const HEAT := 1.5
const SAVE_POINTS := 1000

var rule: DuoRule
## Vero finché l'aereo del secondo giocatore lo guida il computer: lo decide `RemotePad`.
var auto := true
## Vero se in questa partita ha guidato, almeno per un po', un amico.
var friend := false
var copilot: Copilot
## Chi è nella bolla, e da quanto.
var down: Array[bool] = [false, false]
var down_t: Array[float] = [0.0, 0.0]
var falls := 0
## Di chi è il colpo che si sta contando.
var hand := BOTH
## Come è andata a ognuno.
var kills: Array[int] = [0, 0]
var coins: Array[int] = [0, 0]
var saves: Array[int] = [0, 0]


func _init(number: int) -> void:
	super(number)
	rule = DuoRule.of(DuoBook.row(number).rule)
	copilot = Copilot.new(TWO, number * 31)


func watch(s: Sim) -> void:
	super(s)
	Wingman.join(s)
	s.lives = ARMOR
	s.max_lives = ARMOR
	s.enemy_added.connect(func(e: Enemy) -> void: _added.append(e))
	s.enemy_destroyed.connect(func(e: Enemy) -> void: _fallen.append([e, hand]))


## Chi è entrato e chi è caduto da quando si è guardato l'ultima volta: i segnali non portano con sé la partita.
var _added: Array[Enemy] = []
var _fallen: Array[Array] = []


func count(n := 1) -> void:
	if state == State.FLYING:
		goal.orders[0].done = clampi(goal.orders[0].done + n, 0, goal.orders[0].amount)


func at(s: Sim, who: int) -> Vector2:
	return Vector2(s.player.x, s.player.y) if who == ONE else Vector2(s.mate.x, s.mate.y)


func gap(s: Sim) -> float:
	return at(s, ONE).distance_to(at(s, TWO))


func anyone_down() -> bool:
	return down[ONE] or down[TWO]


# ================= a ogni passo =================

## Prima che gli aerei si muovano: guida il copilota e porta le bolle verso il compagno.
func steer(s: Sim, dt: float) -> void:
	if auto:
		s.mate_goal = at(s, TWO) + copilot.steer(s, self, dt) * Player.STICK_SPEED * s.pilot.speed * dt
	else:
		friend = true
	for who in 2:
		if not down[who]:
			continue
		down_t[who] += dt
		var p := s.player if who == ONE else s.mate
		var to := (at(s, 1 - who) - Vector2(p.x, p.y)).limit_length(DRIFT)
		p.x = clampf(p.x + to.x * dt, 24.0, K.W - 24.0)
		p.y = clampf(p.y + to.y * dt + sin(down_t[who] * 2.0) * 6.0 * dt, 150.0, s.field_h - 60.0)
		p.bank = sin(down_t[who] * 1.7) * 0.5
		_shelter(s, who)
	if down[TWO]:
		s.mate_goal = Vector2.INF


## Dopo che si sono mossi e hanno sparato.
func tick(s: Sim, dt: float) -> void:
	for e in _added:
		rule.enemy_added(s, self, e)
	_added.clear()
	for f in _fallen:
		if f[1] != BOTH:
			kills[f[1]] += 1
		rule.enemy_down(s, self, f[0])
	_fallen.clear()
	if state != State.FLYING:
		return
	if anyone_down() and gap(s) < TOUCH:
		_free(s, ONE if down[ONE] else TWO)
	rule.step(s, self, dt)
	_boss_hurts_mate(s)


## Nella bolla non arriva niente.
func _shelter(s: Sim, who: int) -> void:
	if who == ONE:
		s.inv = maxf(s.inv, 0.5)
	else:
		s.mate_inv = maxf(s.mate_inv, 0.5)


## Ha finito i colpi. Vero se resta in gioco nella bolla, falso se con l'altro già a terra la partita è persa.
func fall(s: Sim, who: int) -> bool:
	if down[who]:
		return false
	falls += 1
	down[who] = true
	down_t[who] = 0.0
	fell.emit(who)
	if down[1 - who]:
		state = State.LOST
		return false
	_shelter(s, who)
	s.hurt_t = 0.5
	var p := at(s, who)
	s.pop(p.x, p.y - 40.0, "%s IS DOWN" % NAMES[who], TINTS[who], 16, 1.6)
	s.say("TOUCH THE BUBBLE TO SAVE %s" % NAMES[who], 3.0)
	rule.grounded(s, self, who)
	return true


func _free(s: Sim, who: int) -> void:
	down[who] = false
	saves[1 - who] += 1
	if who == ONE:
		s.lives = RESCUED
		s.inv = 2.5
	else:
		s.mate_lives = RESCUED
		s.mate_inv = 2.5
	var p := at(s, who)
	s.pop(p.x, p.y - 40.0, "SAVED! +%s" % K.fmt_int(s.add_points(SAVE_POINTS)), Color("8dffb0"), 17, 1.4)
	freed.emit(who)
	rule.grounded(s, self, who)


## Urti, bombe, fronti e raggi del boss valgono anche per il secondo aereo.
func _boss_hurts_mate(s: Sim) -> void:
	var b := s.boss
	if b == null or b.phase != Boss.Phase.FIGHT or down[TWO] or s.mate_inv > 0.0:
		return
	var me := at(s, TWO)
	var r := s.pilot.hit_radius
	var hit := b.core_r > 0.0 and me.distance_to(Vector2(b.x, b.y + b.core_y)) < b.core_r + 10.0
	for p in b.parts:
		hit = hit or p.alive and me.distance_to(Vector2(p.x, p.y)) < p.r + 8.0
	for z in b.zones:
		hit = hit or z.delay <= 0.0 and z.warn <= 0.0 and me.distance_to(z.at) < z.r + r
	for w in b.waves:
		hit = hit or w.delay <= 0.0 and w.warn <= 0.0 and w.clearance(me) < r
	for m in b.beams:
		var from := me - Vector2(b.x, b.y) - m.at
		var way := Vector2.from_angle(m.angle)
		hit = hit or m.burning() and from.dot(way) > 0.0 and from.dot(way) < m.length and absf(from.cross(way)) < m.width * (0.3 if m.pull else 0.5) + r
	if hit:
		Wingman.hurt(s)


# ================= per i sistemi =================

## A chi mira questo nemico (nullo: il boss). Chi è nella bolla non interessa a nessuno.
func prey(s: Sim, e: Enemy) -> Player:
	if anyone_down():
		return s.mate if down[ONE] else s.player
	var turn := e.uid if e != null else int(s.boss.t / 3.5)
	return s.player if turn % 2 == 0 else s.mate


func guns(who: int) -> float:
	return 0.0 if down[who] or state != State.FLYING else rule.guns(who)


func force(s: Sim, who: int, e: Enemy) -> float:
	return rule.force(s, self, who, e)


## Una moneta presa: quante ne valgono per chi l'ha presa.
func coin(who: int) -> int:
	var n := rule.coin(self, who)
	coins[who] += n
	return n


## Uno scoppio di squadra: ferisce chi è vicino e, se si vuole, lascia monete.
func burst(s: Sim, p: Vector2, radius: float, damage: float, prize := 0) -> void:
	hand = BOTH
	s.explosion.emit(p, 1.6, Sim.Blast.MISSILE)
	s.rocket_burst.emit(p, radius)
	for e in Arsenal.targets(s):
		if p.distance_to(Vector2(e.x, e.y)) < radius + e.r:
			Combat.hit_enemy(s, e, damage * s.hide)
	for i in range(s.enemy_shots.size() - 1, -1, -1):
		if p.distance_to(Vector2(s.enemy_shots[i].x, s.enemy_shots[i].y)) < radius:
			s.enemy_shots.remove_at(i)
	Combat.spawn_coins(s, p.x, p.y, prize)


## Quanto è lontano un punto dalla linea tesa fra i due aerei (x), e a che punto della linea, da 0 a 1 (y).
func from_line(s: Sim, p: Vector2) -> Vector2:
	var a := at(s, ONE)
	var b := at(s, TWO)
	var k := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1.0), 0.0, 1.0)
	return Vector2(p.distance_to(a.lerp(b, k)), k)


# ================= esito =================

func reach_end(s: Sim) -> void:
	if rule.may_end():
		super(s)


func win(s: Sim) -> void:
	super(s)
	down = [false, false]
	s.say("", 0.0)


func ace_name(e: Enemy = null) -> String:
	return (rule as TwinsRule).title(e) if rule is TwinsRule else super(e)


func why_lost() -> String:
	return "BOTH PLANES DOWN"


func lost_title() -> String:
	return "SO CLOSE" if _far > 0.8 else "TRY AGAIN, TOGETHER"


var _far := 0.0


func step(s: Sim) -> void:
	_far = s.progress()
	super(s)


func marks(_s: Sim) -> Array[bool]:
	return [state == State.WON, goal.orders_done(), falls <= goal.hits]


## Per la schermata del risultato.
func report() -> Dictionary:
	return {"kills": kills, "coins": coins, "saves": saves, "falls": falls, "friend": friend, "medals": medals() if state == State.WON else []}


## Le medaglie di fine partita: a chi vanno, e per che cosa. Una sola per tipo; in parità a nessuno.
func medals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Array in [["SHARPSHOOTER", kills], ["COIN KING", coins], ["GUARDIAN ANGEL", saves]]:
		var by: Array[int] = m[1]
		if by[ONE] != by[TWO]:
			out.append({"title": m[0], "who": ONE if by[ONE] > by[TWO] else TWO})
	if falls == 0:
		out.append({"title": "UNSINKABLE PAIR", "who": BOTH})
	return out
