extends SceneTree
## Vietato ai minori di 13 anni: con ogni risposta di Apple si entra nel menu solo se è giusto, e di un «no» non resta traccia.
## La risposta arriva come su iPhone, in `AURORA_AGE`. Uso: godot --headless --path . --script res://tests/ui/prova_eta.gd

var ui: Node
var settings: Node
var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _frames(n := 4) -> void:
	for i in n:
		await process_frame


## Si apre il gioco: `passed` se il controllo era già passato un'altra volta.
func _open(word: String, passed := false) -> void:
	OS.set_environment("AURORA_AGE", word)
	settings.age_confirmed = passed
	ui.old_enough = passed
	ui.show_menu()
	await _frames()


func _in_menu() -> bool:
	return ui.top().id == &"main"


func _button(words: String) -> BaseButton:
	for b: Node in ui.top().find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and words in str(b.get("text")):
			return b
	return null


func _run() -> void:
	settings = root.get_node("Settings")
	root.get_node("Profile").load_from("user://prova_eta.json")
	var main: Node = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(20)
	ui = main.ui
	_check(_in_menu(), "fuori da iPhone e iPad il menu si apre come sempre")

	await _open("ok")
	_check(_in_menu() and settings.age_confirmed, "Apple dice almeno 13: si entra, e si ricorda solo che il controllo è passato")

	await _open("under")
	_check(ui.top().id == &"age" and _button("I AM") == null and not settings.age_confirmed, "Apple dice meno di 13: fermo, senza pulsanti")
	ui.back()
	ui._go_back(true)
	await _frames()
	_check(ui.top().id == &"age", "da lì non si torna indietro")

	await _open("wait")
	_check(ui.top().id == &"age" and _button("I AM") == null, "mentre Apple risponde si aspetta")
	OS.set_environment("AURORA_AGE", "ask")
	await _frames()
	_check(_button("OR OLDER") != null and _button("UNDER 13") != null, "Apple non lo dice: lo chiede il gioco")
	_button("OR OLDER").pressed.emit()
	await _frames()
	_check(_in_menu() and settings.age_confirmed, "13 o più: si entra")

	await _open("ask")
	_button("UNDER 13").pressed.emit()
	await _frames()
	_check(ui.top().id == &"age" and _button("I AM") == null and not settings.age_confirmed, "meno di 13: fermo, e non si salva")

	await _open("ask", true)
	_check(_in_menu(), "alla prossima apertura non si richiede, anche senza rete")
	OS.set_environment("AURORA_AGE", "under")
	await _frames()
	_check(ui.top().id == &"age" and not settings.age_confirmed, "ma se Apple dice meno di 13 ci si ferma lo stesso")

	settings.age_confirmed = true
	root.get_node("Profile").erase()
	_check(settings.age_confirmed and not settings.shared().has("age_confirmed"), "ERASE PROGRESS non lo tocca, e non va in iCloud")
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))
