extends Node
## Dentro il browser vero: ogni arma raccolta e ogni mossa speciale, una dopo l'altra, in un volo vero. Dice alla console che cosa sta succedendo
## e quali suoni si devono sentire; chi ascolta l'uscita è prova_armi.cjs. Lo aggiunge prova_armi.sh a una copia del gioco: in quella pubblicata non c'è.

const HEARD := {
	&"laser": [&"arma_presa", &"arma_laser", &"arma_sfrigolio", &"arma_finita"], &"flame": [&"arma_presa", &"arma_fiamma", &"arma_sfrigolio", &"arma_finita"],
	&"tesla": [&"arma_presa", &"arma_tesla", &"arma_finita"], &"rockets": [&"arma_presa", &"arma_razzo", &"esplosione_razzo", &"arma_finita"],
	&"wings": [&"arma_presa", &"arma_gregari", &"arma_finita"],
}
const SECONDS := 6.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Profile.load_from("user://armi_browser.json")
	Profile.tutorial_done = true
	while Audio.lettore_musica.corrente() == &"" or not Input.is_anything_pressed():      # il primo tocco sblocca l'audio del browser
		await get_tree().process_frame
	for id in Arsenal.IDS:
		await _take_off(&"vega")
		await _say(id, HEARD[id])
		Arsenal.take(Game.sim, id)
		await _fly(SECONDS)
		Game.sim.weapon_t = 0.5
		await _fly(1.5)
	for kind in Specials.KINDS:
		var who := Campaign.PILOT_IDS.filter(func(p: StringName) -> bool: return Campaign.pilot(p).special == kind)
		await _take_off(who[0])
		Game.sim.charge = 0.99
		var heard := [&"arma_carica_pronta", StringName("arma_mossa_%s" % kind), &"arma_mossa_ritorno" if kind == &"chrono" else &"arma_mossa_fine"]
		await _say(kind, heard + ([&"arma_saetta"] if kind == &"storm" else []))
		Specials.gain(Game.sim, 0.1)
		await _fly(1.2)
		Specials.use(Game.sim)
		await _fly(Specials.seconds(kind) + 1.5)
	print("ARMI fine")


## Una partita nuova, con nemici medi e grandi davanti all'aereo.
func _take_off(pilot: StringName) -> void:
	Game.to_menu()
	await get_tree().process_frame
	get_tree().current_scene.ui.play_requested.emit(1, pilot)
	while Game.state != Game.State.PLAY or Game.sim.fade > 0.0:
		await get_tree().process_frame
	await _fly(1.0)


func _say(what: StringName, sounds: Array) -> void:
	var lengths := {}
	for id: StringName in sounds + [&"impatto_tonfo", &"impatto_abbattuto"]:
		lengths[id] = Audio.catalogo.eventi[id].varianti.map(func(v: AudioStream) -> float: return v.get_length())
	print("ARMI ", JSON.stringify({"cosa": what, "suoni": lengths}))
	await _fly(0.8)      # chi ascolta chiude la registrazione di prima


func _fly(seconds: float) -> void:
	var t := 0.0
	var next := 0.0
	while t < seconds:
		var s: Sim = Game.sim
		s.lives = s.max_lives
		s.inv = 9.0
		if t >= next:
			next += 1.1
			var e := Spawner.new_enemy(Enemy.Kind.HELI, &"gunship", 14, 16.0, 200)
			e.x = s.player.x
			e.y = s.player.y - 150.0
			s.add_air(e)
		t += get_process_delta_time()
		await get_tree().process_frame
