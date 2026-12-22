extends SceneTree
## Crea data/pilots e data/stages dai dati della campagna JavaScript. Usato una volta, per la migrazione: rilanciarlo cancellerebbe
## armi, nazioni e abilità scritte dopo nelle schede dei piloti.
## godot --headless --path . --script res://tools/dati/genera_dati.gd -- /percorso/campagna.json
## I copioni non li tocca: dal 22/12/2026 quelli buoni sono in data/stages, scritti per una campagna in crescendo.

const SPRITES := {"vega": "wildcat", "marco": "warhawk", "kofi": "dauntless", "zyx": "lightning", "aiko": "airacobra", "rafael": "devastator"}
## Navi e assi diversi da quello di base del loro tipo, per numero di quadro.
const BOSS_LOOKS := {1: &"carrier_shoho", 5: &"reaper_ace_lunga", 6: &"carrier_shokaku", 8: &"carrier_zuikaku", 9: &"cruiser", 10: &"reaper_ace_ki43"}


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	for id: String in d.PILOTS:
		var s: Dictionary = d.PILOTS[id]
		var p := PilotData.new()
		p.id = StringName(id)
		p.pilot_name = s.name
		p.tag = s.tag
		p.bio = s.bio
		p.perk = s.perk
		p.plane_name = s.plane
		p.role = s.role
		p.sprite = StringName(SPRITES[id])
		p.accent = Color(s.accent)
		p.bolt_color = Color(s.bolt[1])
		p.speed = s.spd
		p.fire_rate = s.fire
		p.damage = s.dmg
		p.armor = ceili(s.armor)
		p.hit_radius = s.hit
		p.stats = PackedInt32Array(s.stats)
		p.start_bombs = 3 if id == "marco" else 2
		p.max_bombs = 4 if id == "marco" else 3
		p.start_missiles = 4 if id == "kofi" else 3
		p.magnet = 150.0 if id == "vega" else 70.0
		p.shield_mult = 1.5 if id == "kofi" else 1.0
		p.boost_mult = 1.4 if id == "zyx" else 1.0
		ResourceSaver.save(p, "res://data/pilots/%s.tres" % id)
	var themes := {"islands": StageData.World.ISLANDS, "jungle": StageData.World.JUNGLE, "ocean": StageData.World.OCEAN, "river": StageData.World.RIVER}
	for i: int in d.STAGES.size():
		var s: Dictionary = d.STAGES[i]
		var g := StageData.new()
		g.number = i + 1
		g.title = s.name
		g.brief = s.brief
		g.world = themes[s.th]
		g.boss_type = StringName(s.bossType)
		g.boss_name = s.boss
		g.boss_look = BOSS_LOOKS.get(i + 1, &"")
		var path := "res://data/stages/stage_%02d.tres" % (i + 1)
		g.screenplay = (load(path) as StageData).screenplay if ResourceLoader.exists(path) else String(d.SCREENPLAY[i])
		ResourceSaver.save(g, path)
	quit()
