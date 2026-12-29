extends "res://tests/prova_visiva.gd"
## Registra l'audio di una partita vera giocata dal pilota automatico, un file per bus, in user://mix/.
## Uso: godot --headless --audio-driver Dummy --path . --script res://tests/audio/registra_partita.gd -- quadro=1 secondi=90 [salto=0.5] [boss]
## Con arma=laser (o flame, tesla, rockets, wings) si vola sempre con quell'arma, con mossa=8 il pilota lancia la sua mossa ogni 8 secondi.

const REGISTRATI: Array[StringName] = [&"Master", &"Musica", &"Effetti", &"Interfaccia"]

var _registratori: Dictionary[StringName, AudioEffectRecord] = {}
var _passati: float = 0.0


func _initialize() -> void:
	_opt["secondi"] = "90"
	_opt["ogni"] = "99999"
	super._initialize()
	for bus: StringName in REGISTRATI:
		var r := AudioEffectRecord.new()
		r.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), r)
		r.set_recording_active(true)
		_registratori[bus] = r


func _process(delta: float) -> bool:
	super._process(delta)
	_passati += delta
	var sim: Sim = _game().sim if _started else null
	if sim != null and _opt.has("arma") and sim.weapon == &"" and sim.playing:
		Arsenal.take(sim, StringName(_opt["arma"]))
	if sim != null and _opt.has("mossa") and fmod(_passati, float(_opt["mossa"])) < delta:
		sim.charge = 1.0
		Specials.use(sim)
	if _passati < float(String(_opt["secondi"])):
		return false
	DirAccess.make_dir_recursive_absolute("user://mix")
	for bus: StringName in REGISTRATI:
		_registratori[bus].set_recording_active(false)
		_registratori[bus].get_recording().save_to_wav("user://mix/%s.wav" % bus)
	print("Registrazione in ", ProjectSettings.globalize_path("user://mix"))
	return true
