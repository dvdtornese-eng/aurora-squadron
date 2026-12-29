extends SceneTree
## Il cielo non resta mai vuoto a lungo e nessun nemico cade dietro la striscia dei punti: due difetti da recensione che si vedono solo misurando.
## Un giocatore medio simulato vola alcuni quadri della campagna e si cronometrano i vuoti: nessun nemico in campo né in arrivo.
##   godot --headless --path . --script res://tests/collaudo/prova_ritmo.gd [-- voli=11,41 | passo=1]     passo=1 li vola tutti

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0
const FLIGHTS: Array[int] = [11, 21, 41, 71, 111, 151]
## Secondi di vuoto ammessi: all'inizio si legge il titolo, poi mai così tanto.
const LONGEST := 4.5
const OPENING := 8.0
## Parte massima del volo passata senza nessuno in campo né in arrivo.
const SHARE := 0.27
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var flights := FLIGHTS.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("voli="):
			flights.assign(Array(a.trim_prefix("voli=").split(",")).map(func(v: String) -> int: return int(v)))
		elif a == "passo=1":
			flights.assign(range(1, Sorties.COUNT + 1).map(func(n: int) -> int: return Sorties.at(n)))
	for id in flights:
		_fly(id)
	print("RITMO: %s" % ("TUTTO OK" if _failed == 0 else "%d ERRORI" % _failed))
	quit(mini(_failed, 1))


func _fly(id: int) -> void:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.terrain_factory = SceneryTerrain.for_stage
	s.start_sortie(id)
	s.rng.seed = 100
	var pilot := Umano.new(&"medio", 100)
	var seen := {"over": false, "fallen": 0, "hidden": 0}
	s.finished.connect(func(_won: bool) -> void: seen.over = true)
	s.enemy_destroyed.connect(func(e: Enemy) -> void:
		# Bomba e fulmini arrivano ovunque, e le rocce non sono avversari.
		if e.kind != Enemy.Kind.ROCK and s.bomb_t <= 0.0 and s.boss == null and s.twist.kind != Twist.BOLTS:
			seen.fallen += 1
			seen.hidden += 1 if e.y < Combat.REACH_TOP - e.r - 6.0 else 0)
	var time := 0.0
	var road := 0.0
	var empty := 0.0
	var gap := 0.0
	var longest := 0.0
	var where := 0.0
	while not seen.over and time < 260.0 and s.phase != Sim.Phase.CLEAR:
		pilot.muovi(s, DT)
		s.step(DT)
		time += DT
		if s.phase != Sim.Phase.RUN or s.boss != null or time < OPENING \
				or (1.0 - s.progress()) * s.stage_length / s.speed < Filler.ENDING:      # la quiete prima dell'allarme è voluta
			continue
		road += DT
		gap = 0.0 if s.filler.anyone(s) else gap + DT
		empty += DT if gap > 0.0 else 0.0
		if gap > longest:
			longest = gap
			where = s.progress()
	print("  quadro %d: vuoto %d%%, il più lungo %.1f s al %d%% della strada, %d abbattuti, %d nascosti, %d squadriglie in più" % [
			id, roundi(100.0 * empty / road), longest, roundi(where * 100.0), seen.fallen, seen.hidden, s.filler.calls])
	_check(longest <= LONGEST, "quadro %d: %.1f secondi senza nessuno al %d%% della strada" % [id, longest, roundi(where * 100.0)])
	_check(empty / road <= SHARE, "quadro %d: cielo vuoto per il %d%% del volo" % [id, roundi(100.0 * empty / road)])
	_check(seen.hidden <= seen.fallen * 0.03, "quadro %d: %d nemici caduti dietro la striscia dei punti" % [id, seen.hidden])


func _check(good: bool, words: String) -> void:
	if not good:
		_failed += 1
		print("  ERRORE %s" % words)
