extends SceneTree
## Scelte per dispositivo (DeviceProfile): gradino di partenza, fotogrammi al secondo, finestra.
## godot --headless --path . --script res://tests/platforms/prova_profili.gd

var _errors := 0


func _check(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		_errors += 1
	print("  %s  %s: %s" % ["ok" if got == want else "NO", what, got])


func _initialize() -> void:
	var p: GDScript = load("res://scripts/services/device_profile.gd")
	_check(p.level_for("Android", 2.8), 2, "Android da 3 GB parte leggero")
	_check(p.level_for("Android", 3.7), 1, "Android da 4 GB parte a metà")
	_check(p.level_for("Android", 7.4), 0, "Android da 8 GB parte pieno")
	_check(p.level_for("Android", -1.0), 0, "Android con memoria sconosciuta parte pieno")
	_check(p.level_for("iOS", 2.8), 0, "iPhone da 3 GB parte pieno")
	_check(p.level_for("Windows", 2.0), 0, "PC parte pieno")
	_check(p.frame_cap(60.0, false, false), 0, "schermo a 60 Hz senza limite")
	_check(p.frame_cap(90.0, false, false), 0, "schermo a 90 Hz senza limite")
	_check(p.frame_cap(120.0, false, false), 60, "schermo a 120 Hz limitato a 60")
	_check(p.frame_cap(120.0, false, true), 0, "a 120 Hz con qualità alta nessun limite")
	_check(p.frame_cap(120.0, true, true), 30, "in pausa 30")
	for s: Rect2i in [Rect2i(0, 0, 1920, 1040), Rect2i(0, 74, 3024, 1800), Rect2i(0, 0, 1280, 800), Rect2i(-1080, 0, 1080, 1920)]:
		var w: Rect2i = p.window_rect(s)
		_check(s.encloses(w) and w.size.y > s.size.y / 2, true, "finestra dentro lo schermo %s: %s" % [s.size, w])
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(0 if _errors == 0 else 1)
