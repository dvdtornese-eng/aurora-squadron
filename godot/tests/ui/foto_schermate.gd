extends SceneTree
## Fotografa le schermate dell'interfaccia nella scena vera, senza bisogno di uno schermo.
## xvfb-run -a godot --path . --script res://tests/ui/foto_schermate.gd -- viste=main,hangar misura=1080x1920 cartella=/tmp/foto
## comando=2 mostra i suggerimenti della tastiera, comando=3 quelli del controller, sito=http://… la classifica, volo=5 i secondi dopo la ripartenza dal boss (retry).
## famiglia=1 i pulsanti PlayStation (0 Xbox, 2 Nintendo). amico=waiting il collegamento col secondo telefono (vedi InviteScreen.WORDS); vicino=1 come nel gioco installato, col QR.
## punti=390 finge un telefono alto 390 punti (menu ingranditi in orizzontale).
## grado=5 il grado del potere di Vega (powers).
## voce=doc chi parla nella vista radio (nova doc bolt octopus shadow).
## Officina: vernice=paint:crimson,pattern:flames (allestimento del pilota), scheda=0…5, carriera=punti, flotta=chiusa.
## Viste: cover main hangar workshop upgrades powers settings controls credits licenses privacy records pause confirm difficulty lost fallen won finale title alarm clear card fight corner boss retry tutorial wait survival overrun story radio scene sorties starred short duo duet apart
## scena=8 il luogo della vista scene (o end), battuta=2 quale delle sue battute.

const SAVE := "user://foto_profilo.json"

var _opt := {"viste": "main", "misura": "1080x1920", "cartella": "/tmp/foto", "quadro": "3", "pilota": "vega", "attesa": "1.6", "comando": "", "sito": "", "volo": "1.0", "voce": "nova", "sortita": "22", "vinti": "6",
		"vernice": "", "scheda": "0", "carriera": "0", "flotta": "aperta", "punti": "0", "scena": "8", "battuta": "1", "coppia": "904", "famiglia": "", "amico": "", "vicino": ""}
var _main: Node


## Un sito che manda mezzo MB al secondo, per la schermata d'attesa.
class SlowPage extends RefCounted:
	func status(_pack: String) -> int: return 0
	func want(_pack: String) -> void: pass
	func size(_pack: String) -> float: return 20.3e6
	func received(_pack: String) -> float: return 6.1e6 + Time.get_ticks_msec() * 500.0


## La pagina che tiene il collegamento con l'amico (platforms/web/due.js).
class FriendPage extends RefCounted:
	var now: String

	func _init(at: String) -> void: now = at
	func can() -> bool: return true
	func guest() -> bool: return false
	func read() -> String: return "x" if now == "linked" else ""
	func state() -> String: return "%s|%s" % ["" if now in ["idle", "error"] else "4827", now]
	func screen(_menu: bool, _own: bool) -> void: pass


## Lo stesso nel gioco installato (scripts/native/lan_duo.gd): amico=waiting vicino=1.
class NearFriend extends Node:
	var now: String

	func _init(at: String) -> void: now = at
	func can() -> bool: return true
	func guest() -> bool: return false
	func read() -> String: return "x" if now == "linked" else ""
	func state() -> String: return "%s|%s" % ["" if now in ["idle", "error"] else "K7QX", now]
	func link() -> String: return "" if now in ["idle", "error"] else "HTTP://192.168.100.123:8042/K7QX"
	func screen(_menu: bool, _own: bool) -> void: pass


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(_opt.cartella)
	_run.call_deferred()


func _run() -> void:
	var m: PackedStringArray = _opt.misura.split("x")
	root.size = Vector2i(int(m[0]), int(m[1]))
	WebPage.tall_as = float(_opt.punti)
	var profile := root.get_node("Profile")
	for f in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + f))
	profile.load_from(SAVE)
	profile.fleet_all = _opt.flotta != "chiusa"
	profile.everything_open = profile.fleet_all
	profile.career = 3000000
	for piece: String in _opt.vernice.split(",", false):
		var kv := piece.split(":")
		if kv[0] in ["engine", "guns", "frame"]:
			profile.tune(StringName(_opt.pilota), StringName(kv[0]), int(kv[1]))
		else:
			profile.fit(StringName(_opt.pilota), StringName(kv[0]), StringName(kv[1]))
	profile.career = int(_opt.carriera)
	profile.pilot = StringName(_opt.pilota)
	profile.tutorial_done = true
	profile.stage_reached = int(_opt.quadro)
	profile.best_score = 48250
	profile.best_distance = 41200
	profile.best_combo = 37
	profile.runs_played = 6
	profile.total_coins = 6200
	profile.survival = {"wave": 14, "score": 61350, "kills": 872, "runs": 5}
	profile.upgrades.assign({&"vega/guns": 3, &"vega/bombs": 4, &"vega/shield": 1})
	profile.powers.assign({&"vega": int(_opt.get("grado", "2"))})
	profile.xp.assign({&"vega": Powers.spent(&"vega", int(_opt.get("grado", "2"))) + int(_opt.get("esperienza", "540")), &"kofi": 180})
	for n in int(_opt.quadro):
		profile.stage_best[n + 1] = 12500 + n * 4200
	for i in 4:
		profile.top_runs.append({"score": 48250 - i * 7300, "pilot": Campaign.PILOT_IDS[i], "stage": 4 - i, "mode": Difficulty.IDS[i % 3]})
	if int(_opt.quadro) > 1:
		profile.checkpoint = {"stage": int(_opt.quadro), "points": 21000}
	_main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	if _opt.comando != "":
		_main.ui.device = int(_opt.comando)
		_main.ui.device_changed.emit(_main.ui.device)
	if _opt.famiglia != "":
		Glyph._pad = Bindings.pad
		Glyph._family = int(_opt.famiglia) as Glyph.Family
	if _opt.amico != "":
		_main.ui.mate_page = NearFriend.new(_opt.amico) if _opt.vicino != "" else FriendPage.new(_opt.amico)
	if _opt.sito != "":
		_main.ui.board.start(_opt.sito)
		await create_timer(0.6).timeout
	for v: String in _opt.viste.split(","):
		await _show(v)
		await create_timer(float(_opt.attesa)).timeout
		root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_opt.cartella, v, _opt.misura], 0.92)
		print("foto ", v)
	quit()


func _show(v: String) -> void:
	var ui: CanvasLayer = _main.ui
	var game := root.get_node("Game")
	ui.greeted = v != "cover"
	var run := {"score": 36480, "distance": 18250, "gun": 4, "stage": int(_opt.quadro), "pilot": _opt.pilota, "combo": 31, "coins": 84, "mode": "normal", "boss": v == "fallen", "won": v == "won", "record": true}
	match v:
		"cover", "main":
			ui.show_menu()
		"upgrades", "star":
			ui.show_menu()
			ui.open(&"hangar", {"stage": int(_opt.quadro), "tab": StringName(v)})
		"settings", "controls", "records", "credits", "difficulty", "survival", "invite":
			ui.show_menu()
			ui.open(StringName(v))
		"licenses", "privacy":
			ui.show_menu()
			ui.open(&"credits", {"page": StringName(v)})
		"hangar":
			ui.show_menu()
			ui.open(&"hangar", {"stage": 1})
		"workshop":
			ui.show_menu()
			var bench: Control = ui.open(&"workshop", {"pilot": StringName(_opt.pilota)})
			bench._open_tab(bench.TABS[int(_opt.scheda)][0])
		"finale":
			ui.show_victory(run)
		"scene":
			ui.open(&"scene", {"scene": StringName(_opt.scena)})
			var page: Control = ui.top()
			var said := 0
			while said < int(_opt.battuta):
				page._step()
				if page._sky._cut != null: page._sky._cut.custom_step(1.0)
				said += 1 if page._beats[page._at].kind in [&"say", &"card"] else 0
			page._shown = INF
			page._wait = INF
		"story":      # la fine del capitolo del quadro scelto
			ui.show_menu()
			var from := Campaign.chapter(Campaign.chapter_of(int(_opt.quadro))).last()
			ui.show_story(Campaign.story(from, from + 1))
			ui.top()._shown = INF
		"wait":
			var packs := root.get_node("ExtraPack")
			packs._page = SlowPage.new()
			packs._missing.assign([packs.FLIGHT])
			ui.show_menu()
			packs.wait([packs.FLIGHT] as Array[StringName], int(_opt.quadro))
		"sorties", "starred", "short":      # la mappa, un volo vinto e uno perso per poco
			profile_sorties(root.get_node("Profile"))
			var goal := Sorties.goal(23 if v == "starred" else 22)
			goal.orders[0].done = goal.orders[0].amount
			goal.orders[-1].done = goal.orders[-1].amount
			run.merge({"sortie": 23 if v == "starred" else 22, "stage": 2, "won": v == "starred", "stars": 2 if v == "starred" else 0, "new_stars": 2, "close": true,
				"short": "" if v == "starred" else "SHOT DOWN", "marks": [v == "starred", false, true], "hits": 1,
				"orders": goal.orders.map(func(t: Sorties.Task) -> Dictionary: return {"text": t.result(), "done": t.left() == 0}), "stage_points": 8240, "boss": false}, true)
			if v == "sorties":
				ui.show_menu()
				ui.open(&"sorties", {"sortie": int(_opt.sortita)})
			else:
				ui.show_sortie(run)
		"duo", "how", "duet", "apart":      # la scelta delle partite per due (coppia=901…910), la sua scenetta, una vinta e una persa
			var id := int(_opt.coppia)
			var kept := root.get_node("Profile")
			kept.duo_stars.assign({901: 3, 902: 2, 903: 1})
			kept.duo_best.assign({901: 12450, 902: 9120, 903: 7300, id: 9860})
			var goal := DuoBook.goal(id)
			goal.orders[0].done = goal.orders[0].amount if v == "duet" else 1
			run.merge({"sortie": id, "stage": Sorties.place_of(id), "won": v == "duet", "stars": 3 if v == "duet" else 0, "new_stars": 3, "close": v == "apart", "short": "" if v == "duet" else "BOTH PLANES DOWN",
				"marks": [v == "duet", v == "duet", v == "duet"], "hits": 1, "orders": goal.orders.map(func(k: Sorties.Task) -> Dictionary: return {"text": k.result(), "done": k.left() == 0}), "stage_points": 9860, "boss": false,
				"duet": {"kills": [34, 41], "coins": [28, 19], "saves": [2, 0], "falls": 1 if v == "duet" else 5, "friend": v == "duet",
					"medals": [{"title": "SHARPSHOOTER", "who": 1}, {"title": "COIN KING", "who": 0}, {"title": "GUARDIAN ANGEL", "who": 0}] if v == "duet" else []}}, true)
			if v in ["duo", "how"]:
				ui.show_menu()
				ui.open(&"duo", {"sortie": id})
				if v == "how":      # con la scenetta aperta
					ui.top()._watch_scene()
			else:
				ui.show_sortie(run)
		"overrun":
			run.merge({"stage": Survival.STAGE, "wave": 14, "kills": 236}, true)
			ui.show_game_over(run)
		"lost", "fallen", "won":
			ui.show_game_over(run)
		"retry":
			game.start(int(_opt.quadro))
			game.sim._meet_boss()
			game.retry_boss()
			await _fly(float(_opt.volo))
		_:
			if v == "tutorial":
				game.start_training()
			else:
				game.start(int(_opt.quadro))
			var s: Sim = game.sim
			s.rng.seed = 7
			await _fly(0.4)
			s.fade = 0.0
			s.fade_dir = 0
			match v:
				"title", "tutorial":
					pass
				"pause", "confirm":
					game.pause()
					if v == "confirm":
						ui.open(&"confirm", {"title": "RESTART STAGE?", "text": "You go back to the start of this stage with the weapons you had then.", "yes": "RESTART", "action": func() -> void: pass})
				_:
					s.banner_t = 0.0
					s.scroll = s.stage_length * (0.35 if v != "boss" and v != "alarm" else 0.995)
					while s.next_cue < s.script_cues.size() and s.script_cues[s.next_cue].at < 0.33:
						s.next_cue += 1
					await _fly(3.0 if v != "boss" else 9.0)
					s.boost = 3
					s.boost_t = 9.0
					s.combo = 23
					s.combo_t = 1.5
					s.multiplier = 2.5
					s.lives = 2
					s.shield = 7.0
					s.coin_count = 64
					s.points = 26480
					if v == "alarm":
						s.scroll = s.stage_length * 1.001
					elif v == "card":
						s.new_threat.emit(&"gunship")
					elif v == "radio":
						ui.hud.radio.say(StringName(_opt.voce), "Take out its engines first, then the gondola underneath!")
					elif v == "corner":
						s.lives = s.max_lives
						s.points = 1236480
						s.input_target = Vector2(0, s.field_h)
					elif v == "clear":
						s.show_banner("STAGE CLEAR", "+5,000 POINTS", 4.2)
						s.set_phase(Sim.Phase.CLEAR)


func profile_sorties(profile: Node) -> void:
	for n in range(1, mini(int(_opt.vinti), Sorties.COUNT) + 1):
		profile.sortie_stars[Sorties.at(n)] = [3, 2, 3, 1, 2, 3][(n - 1) % 6]
		profile.sortie_best[Sorties.at(n)] = 8240 + n * 310


## Lascia andare avanti la partita senza disegnare: senza scheda grafica disegnare è lento.
func _fly(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	var s: Sim = root.get_node("Game").sim
	var until := s.time + seconds
	while s.time < until and s.playing:
		s.lives = s.max_lives
		s.inv = 1.0
		s.input_target = Vector2(180.0 + 120.0 * sin(s.time * 1.3), s.field_h - 150.0)
		await process_frame
	RenderingServer.render_loop_enabled = true
