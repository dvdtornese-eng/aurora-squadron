extends SceneTree
## Crea il secondo pacco della versione web con tutto ciò che l'esportazione «Web» lascia fuori dalle cartelle assets/.
## godot --headless --path . --script res://tools/secondo_pacco.gd -- <file di arrivo>

func _initialize() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var patterns: Array[String] = []
	for section in presets.get_sections():
		if presets.get_value(section, "name", "") == "Web":
			for p: String in String(presets.get_value(section, "exclude_filter")).split(","):
				if p.strip_edges().begins_with("assets/"):
					patterns.append("res://" + p.strip_edges())
	var pack := PCKPacker.new()
	var used := {}
	var ok := not patterns.is_empty() and pack.pck_start(OS.get_cmdline_user_args()[0]) == OK
	for file in _files("res://assets"):
		for p in patterns:
			if file.trim_suffix(".import").match(p):
				used[p] = true
				ok = _add(pack, file) and ok
				break
	for p in patterns:
		if not used.has(p):
			ok = false
			printerr("Nessun file per ", p)
	ok = pack.flush() == OK and ok
	print("SECONDO PACCO PRONTO" if ok else "SECONDO PACCO NON RIUSCITO")
	quit(0 if ok else 1)


## Di una risorsa importata servono il file .import e i suoi file pronti; l'originale resta fuori.
func _add(pack: PCKPacker, file: String) -> bool:
	if not file.ends_with(".import"):
		return true if FileAccess.file_exists(file + ".import") else pack.add_file(file, file) == OK
	if pack.add_file(file, file) != OK:
		return false
	var info := ConfigFile.new()
	info.load(file)
	for made: String in info.get_value("deps", "dest_files", []):
		if pack.add_file(made, made) != OK:
			return false
	return true


func _files(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(folder):
		if not f.ends_with(".uid"):
			out.append(folder.path_join(f))
	for d in DirAccess.get_directories_at(folder):
		out.append_array(_files(folder.path_join(d)))
	return out
