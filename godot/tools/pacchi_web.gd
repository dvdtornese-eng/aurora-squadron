extends SceneTree
## Crea i pacchi che la versione web scarica a gioco avviato: tutto ciò che l'esportazione «Web» lascia fuori dalle
## cartelle assets/. Un file va nel primo pacco di platforms/web/pacchi.json che lo nomina, altrimenti in «flight».
## «never» è l'elenco di ciò che sul web non serve proprio. Una voce che non trova file è un errore, a meno che non cominci con «~».
## godot --headless --path . --script res://tools/pacchi_web.gd -- <cartella di arrivo>

const REST := "flight"
const NEVER := "never"


func _initialize() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var excluded: Array[String] = []
	for section in presets.get_sections():
		if presets.get_value(section, "name", "") == "Web":
			for p: String in String(presets.get_value(section, "exclude_filter")).split(","):
				if p.strip_edges().begins_with("assets/"):
					excluded.append(p.strip_edges())
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://platforms/web/pacchi.json"))
	plan[REST] = excluded
	var ok := not excluded.is_empty()
	var packs: Dictionary[String, PCKPacker] = {}
	var used := {}
	for file in _files("res://assets"):
		var name := file.trim_prefix("res://").trim_suffix(".import")
		if not _matches(name, excluded, used):
			for id: String in plan:
				if id != REST and _matches(name, plan[id], used):
					ok = false
					printerr("%s è in «%s» ma resta anche nel primo pacco: manca in exclude_filter" % [name, id])
			continue
		for id: String in plan:
			if _matches(name, plan[id], used):
				if id == NEVER:
					break
				if not packs.has(id):
					packs[id] = PCKPacker.new()
					ok = packs[id].pck_start(OS.get_cmdline_user_args()[0].path_join(id + ".pck")) == OK and ok
				ok = _add(packs[id], file) and ok
				break
	for id: String in plan:
		for p: String in plan[id]:
			if not used.has(p) and not p.begins_with("~"):
				ok = false
				printerr("Nessun file per ", p)
	for pack: PCKPacker in packs.values():
		ok = pack.flush() == OK and ok
	print("PACCHI PRONTI" if ok else "PACCHI NON RIUSCITI")
	quit(0 if ok else 1)


func _matches(file: String, patterns: Array, used: Dictionary) -> bool:
	for p: String in patterns:
		if file.match(p.trim_prefix("~")):
			used[p] = true
			return true
	return false


## Di una risorsa importata servono il file .import e i suoi file pronti; l'originale resta fuori. Fanno eccezione quelle segnate «keep»,
## che si leggono così come sono.
func _add(pack: PCKPacker, file: String) -> bool:
	var info := ConfigFile.new()
	var imported := file.ends_with(".import")
	if info.load(file if imported else file + ".import") == OK and (info.get_value("remap", "importer", "") == "keep") == imported:
		return true
	if pack.add_file(file, file) != OK:
		return false
	if not imported:
		return true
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
