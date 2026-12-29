extends SceneTree
## Rifà le immagini della pagina di avvio web (platforms/web/avvio) dalla copertina del gioco: il cielo in piedi e di lato, leggeri, e il titolo
## su fondo trasparente. Da rilanciare se cambiano `menu_sky_*` o `MainMenu.Logo`; poi si copiano nel progetto.
## xvfb-run -a godot --path . --script res://tools/avvio_web.gd -- cartella=/tmp/avvio

const HEIGHTS := {"v": 1280, "h": 810}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp/avvio"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cartella="):
			out = a.trim_prefix("cartella=")
	DirAccess.make_dir_recursive_absolute(out)
	for side: String in HEIGHTS:
		var sky := Image.load_from_file("res://assets/ui/art/menu_sky_%s.webp" % side)
		sky.resize(roundi(sky.get_width() * HEIGHTS[side] / float(sky.get_height())), HEIGHTS[side], Image.INTERPOLATE_LANCZOS)
		sky.convert(Image.FORMAT_RGB8)
		# Lo stesso contrasto di shaders/ui/sea.gdshader: ogni colore moltiplicato per sé stesso.
		var data := sky.get_data()
		for i in data.size():
			data[i] = data[i] * data[i] / 255
		sky.set_data(sky.get_width(), sky.get_height(), false, Image.FORMAT_RGB8, data)
		sky.save_webp("%s/cielo_%s.webp" % [out, side], true, 0.62)
	var view := SubViewport.new()
	view.size = Vector2i(960, 372)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# Per nome di file e non di classe: le classi dell'interfaccia usano gli autoload, che in uno script così nascono dopo.
	var logo: Control = load("res://scripts/ui/main_menu.gd").Logo.new()
	logo.size = view.size
	view.add_child(logo)
	for i in 4:
		await process_frame
	view.get_texture().get_image().save_webp(out + "/titolo.webp", true, 0.86)
	quit()
