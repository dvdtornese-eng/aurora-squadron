class_name LivingBattlePlaces
extends RefCounted
## Che cosa succede sotto, posto per posto. Ogni posto ha le sue scene di terra o di mare ("surface", ancorate al terreno) e
## di mezz'aria ("air"); "art" e "air_art" sono le immagini da mettere in pila, dal basso verso l'alto, così gli esemplari
## dello stesso disegno partono in una chiamata sola.
##
## Stage 1 (Mar dei Coralli) ha solo il pacco del volo, e la sopravvivenza (20) il volo e gli zombi: lì non si usano
## immagini dei capitoli (prova_pacchi lo controlla).

const RED := Color(0.86, 0.34, 0.24, 0.66)
const TEAL := Color(0.40, 0.72, 0.66, 0.62)
const VIOLET := Color(0.70, 0.42, 0.90, 0.64)
const CYAN := Color(0.36, 0.70, 0.95, 0.64)
const GREEN := Color(0.50, 0.78, 0.30, 0.62)

## Le mandrie dei mondi inventati hanno il loro colore.
const ALIEN_HIDE := Color(1.55, 1.2, 1.9)


static func make(kind: StringName) -> LivingBattleScene:
	match kind:
		&"fleet":
			return LivingBattleSea.Fleet.new()
		&"torpedoes":
			return LivingBattleSea.TorpedoRun.new()
		&"derelicts":
			return LivingBattleSea.Derelicts.new()
		&"whales":
			return LivingBattleSea.Whales.new()
		&"swimmers":
			return LivingBattleSea.Swimmers.new()
		&"jellies":
			return LivingBattleSea.Jellies.new()
		&"kraken":
			return LivingBattleSea.Kraken.new()
		&"rafts":
			return LivingBattleSea.Rafts.new()
		&"clash":
			return LivingBattleLand.Clash.new()
		&"column":
			return LivingBattleLand.Column.new()
		&"fires":
			return LivingBattleLand.Fires.new()
		&"siege":
			return LivingBattleLand.Siege.new()
		&"herd":
			return LivingBattleLand.Herd.new()
		&"eruption":
			return LivingBattleLand.Eruption.new()
		&"bombing":
			return LivingBattleLand.Bombing.new()
		&"convoy":
			return LivingBattleLand.Convoy.new()
		&"dogfight":
			return LivingBattleAir.Dogfight.new()
		&"flak":
			return LivingBattleAir.Flak.new()
		&"swarm":
			return LivingBattleAir.Swarm.new()
		&"lights":
			return LivingBattleAir.Searchlights.new()
		&"meteors":
			return LivingBattleAir.Meteors.new()
	return null


static func _r(kind: StringName, ground: StringName, half: Vector2, params: Dictionary = {}) -> Dictionary:
	params.merge({kind = kind, ground = ground, size = half})
	return params


static func _sea(kind: StringName, params: Dictionary, half := Vector2(34, 46)) -> Dictionary:
	return _r(kind, &"sea", half, params)


static func _land(kind: StringName, params: Dictionary, half := Vector2(46, 54)) -> Dictionary:
	return _r(kind, &"land", half, params)


static func _any(kind: StringName, params: Dictionary = {}) -> Dictionary:
	return _r(kind, &"any", Vector2(30, 40), params)


## Il duello classico: nostri contro i loro.
static func _duel(hunter: StringName = &"wildcat", prey: StringName = &"hornet") -> Dictionary:
	return _any(&"dogfight", {hunter = [hunter], prey = [prey]})


static func of(place: StringName) -> Dictionary:
	var navy_a: Array = [&"destroyer"]
	var navy_b: Array = [&"destroyer_akizuki", &"gunboat"]
	var fleet := _sea(&"fleet", {a = navy_a, b = navy_b, scale = 0.54, n = 2, gap = 128.0}, Vector2(42, 74))
	var guns := {a = [&"aa_base"], b = [&"tank_hull"], scale = 0.56}
	var tanks := {a = [&"tank_hull"], b = [&"tank_hull"], scale = 0.56, speed = 6.0, color_b = TEAL}
	var trucks: Array = [&"truck", &"truck", &"tank_hull"]
	match place:
		&"coral_sea":
			return {art = [&"gunboat", &"torpedo_boat", &"destroyer_akizuki", &"destroyer", &"whale"], air_art = [&"wildcat", &"hornet"],
				surface = [fleet, _sea(&"torpedoes", {ship = &"destroyer_akizuki", plane = &"wildcat"}), _sea(&"whales", {art = &"whale"}), fleet],
				air = [_duel(), _any(&"flak", {})]}
		&"port_moresby":
			return {art = [&"truck", &"tank_hull", &"tank_turret", &"aa_base", &"aa_top"], air_art = [&"wildcat", &"hornet"],
				surface = [_land(&"clash", guns.merged({fires = 2})), _land(&"column", {a = trucks, dust = Color(0.66, 0.55, 0.40)}, Vector2(24, 60)),
					_land(&"fires", {smoke = 0.14}), _land(&"clash", tanks.duplicate())],
				air = [_duel(), _any(&"flak")]}
		&"midway":
			return {art = [&"gunboat", &"torpedo_boat", &"destroyer_akizuki", &"destroyer", &"aa_base", &"aa_top"], air_art = [&"wildcat", &"raptor", &"hornet"],
				surface = [_sea(&"fleet", {a = navy_a, b = navy_b, scale = 0.54, n = 3, gap = 132.0}, Vector2(40, 66)),
					_sea(&"torpedoes", {ship = &"destroyer_akizuki", plane = &"wildcat"}), fleet, _land(&"clash", guns.duplicate(), Vector2(38, 46))],
				air = [_duel(&"wildcat", &"raptor"), _any(&"flak"), _duel()]}
		&"volcano":
			var crater := _land(&"eruption", {rock = &"rock_lava"}, Vector2(40, 46))
			return {art = [&"rock_lava", &"truck", &"tank_hull", &"tank_turret"], air_art = [&"wildcat", &"hornet"],
				surface = [crater, _land(&"column", {a = [&"truck"], scale = 0.66, speed = 18.0, hit = 3.0, dust = Color(0.34, 0.30, 0.28)}, Vector2(24, 60)),
					crater.duplicate(), _land(&"fires", {smoke = 0.10}), crater.duplicate()],
				air = [_duel(), _any(&"flak")], gap = 0.8}
		&"guadalcanal":
			return {art = [&"gunboat", &"destroyer_akizuki", &"truck", &"tank_hull", &"tank_turret", &"aa_base", &"aa_top"], air_art = [&"wildcat", &"raptor", &"hornet"],
				surface = [_land(&"clash", tanks.merged({fires = 2})), _r(&"bombing", &"land", Vector2(30, 30), {plane = &"wildcat"}),
					_land(&"column", {a = trucks, dust = Color(0.60, 0.50, 0.36)}, Vector2(24, 60)),
					_sea(&"fleet", {a = [&"destroyer_akizuki"], b = [&"gunboat"], scale = 0.54, n = 2, gap = 110.0}), _land(&"clash", guns.duplicate())],
				air = [_duel(), _duel(&"wildcat", &"raptor"), _any(&"flak")]}
		&"castle":
			return {art = [&"siege_tower", &"trebuchet", &"soldier", &"truck"], air_art = [&"hornet", &"wildcat"],
				surface = [_land(&"siege", {}, Vector2(80, 60)), _land(&"fires", {smoke = 0.10}),
					_land(&"column", {a = [&"soldier"], scale = 1.1, n = 12, spacing = 16.0, tint = Color(1.4, 0.85, 0.62), speed = 8.0, hit = 0.0, dust = Color(0.56, 0.48, 0.36)}, Vector2(14, 66)),
					_land(&"siege", {}, Vector2(80, 60))],
				air = [_duel(), _any(&"flak")], gap = 0.85}
		&"toxic_bay":
			var wakes := {a = [&"gunboat"], b = [&"torpedo_boat"], scale = 0.56, n = 2, color = GREEN}
			return {art = [&"gunboat", &"torpedo_boat", &"manta", &"serpent", &"jelly"], air_art = [&"stinger", &"hornet"],
				surface = [_sea(&"swimmers", {beast = &"manta", n = 4, scale = 0.42, boat = &"gunboat", spit = GREEN}), _sea(&"fleet", wakes),
					_sea(&"swimmers", {beast = &"serpent", n = 2, scale = 0.5, boat = &"gunboat", spit = GREEN}), _sea(&"jellies", {art = &"jelly"})],
				air = [_any(&"swarm", {flyer = &"stinger", scale = 0.34, glow = Color(0.3, 0.8, 0.2, 0.18)}),
					_any(&"dogfight", {hunter = [&"stinger"], prey = [&"hornet"], color = GREEN})]}
		&"mutant_jungle":
			return {art = [&"crawler", &"beast", &"gunboat", &"manta"], air_art = [&"stinger", &"spore", &"wildcat"],
				surface = [_land(&"herd", {beast = &"beast", n = 6, scale = 0.6, tint = Color(0.62, 1.0, 0.55), dust = Color(0.34, 0.46, 0.26)}),
					_land(&"herd", {beast = &"crawler", n = 5, scale = 0.62, speed = 9.0}), _land(&"fires", {smoke = 0.18}),
					_sea(&"swimmers", {beast = &"manta", n = 3, scale = 0.38, boat = &"gunboat", spit = GREEN})],
				air = [_any(&"swarm", {flyer = &"stinger", glow = Color(0.3, 0.8, 0.2, 0.16)}), _any(&"swarm", {flyer = &"spore", scale = 0.27, speed = 24.0, n = 9, tint = Color(0.55, 0.50, 0.62, 0.9)}),
					_any(&"dogfight", {hunter = [&"wildcat"], prey = [&"stinger"]})]}
		&"glacier":
			return {art = [&"gunboat", &"tank_hull", &"tank_turret", &"truck", &"beast", &"whale"], air_art = [&"wildcat", &"raptor"],
				surface = [_land(&"herd", {beast = &"beast", n = 7, scale = 0.55, tint = Color(1.35, 1.3, 1.25), dust = Color(0.92, 0.96, 1.0)}),
					_land(&"column", {a = [&"tank_hull", &"truck"], dust = Color(0.90, 0.94, 1.0)}, Vector2(24, 60)),
					_sea(&"whales", {art = &"whale"}, Vector2(24, 36)), _land(&"clash", tanks.duplicate())],
				air = [_duel(&"wildcat", &"raptor"), _any(&"flak")]}
		&"ironbottom_sound":
			return {art = [&"torpedo_boat", &"destroyer_akizuki", &"destroyer"], air_art = [&"raptor", &"wildcat"],
				surface = [_sea(&"derelicts", {ships = [&"destroyer", &"destroyer_akizuki"], scale = 0.54, quiet = true}, Vector2(36, 70)),
					_sea(&"fleet", {a = navy_a, b = [&"destroyer_akizuki"], scale = 0.56, n = 2, gap = 132.0}, Vector2(40, 60)),
					_sea(&"torpedoes", {ship = &"destroyer"})],
				air = [_any(&"lights"), _any(&"flak"), _duel(&"wildcat", &"raptor")]}
		&"eastern_solomons":
			var pirates := {a = [&"galleon"], b = [&"sloop"], scale = 0.44, n = 2, gap = 104.0, speed = 8.0, powder = true,
					color = Color(0.06, 0.05, 0.05)}
			return {art = [&"sloop", &"galleon", &"tentacle"], air_art = [&"hornet", &"wildcat"],
				surface = [_sea(&"fleet", pirates.duplicate(), Vector2(34, 58)), _sea(&"kraken", {ship = &"galleon"}, Vector2(30, 40)),
					_sea(&"fleet", pirates.duplicate(), Vector2(34, 58))],
				air = [_duel(), _any(&"flak")], gap = 0.85}
		&"dead_fleet":
			return {art = [&"torpedo_boat", &"destroyer_akizuki", &"destroyer", &"jelly", &"serpent"], air_art = [&"spore", &"raptor", &"wildcat"],
				surface = [_sea(&"derelicts", {ships = [&"destroyer", &"destroyer_akizuki", &"torpedo_boat"], scale = 0.56}, Vector2(36, 70)),
					_sea(&"jellies", {art = &"jelly"}), _sea(&"swimmers", {beast = &"serpent", n = 3, scale = 0.56}),
					_sea(&"derelicts", {ships = [&"destroyer_akizuki", &"destroyer"], scale = 0.54}, Vector2(36, 70))],
				air = [_any(&"swarm", {flyer = &"spore", scale = 0.26, n = 8, speed = 22.0, tint = Color(0.45, 0.68, 0.70, 0.8), glow = Color(0.4, 0.9, 0.8, 0.2)}),
					_duel(&"wildcat", &"raptor")]}
		&"scrap_desert":
			var walkers := {a = [&"walker"], b = [&"tank_hull"], scale = 0.56, speed = 5.0, color = CYAN, bolts = false}
			return {art = [&"walker", &"tank_hull", &"tank_turret", &"skimmer"], air_art = [&"drone", &"hornet", &"wildcat"],
				surface = [_land(&"clash", walkers.duplicate()), _land(&"column", {a = [&"skimmer"], scale = 0.5, speed = 34.0, hit = 0.0, dust = Color(0.78, 0.60, 0.36)}, Vector2(24, 60)),
					_land(&"fires", {smoke = 0.12}), _land(&"clash", walkers.duplicate())],
				air = [_any(&"swarm", {flyer = &"drone", scale = 0.32}), _duel()]}
		&"aleutians":
			return {art = [&"submarine", &"gunboat", &"destroyer_akizuki", &"destroyer", &"whale"], air_art = [&"wildcat", &"raptor"],
				surface = [_sea(&"fleet", {a = navy_a, b = [&"submarine"], scale = 0.56, n = 2, gap = 120.0}, Vector2(40, 60)),
					_sea(&"whales", {art = &"whale"}), _sea(&"torpedoes", {ship = &"destroyer"}), _sea(&"whales", {art = &"whale"}), fleet],
				air = [_duel(&"wildcat", &"raptor"), _any(&"flak")]}
		&"ruined_city":
			var street := {a = [&"tank_hull"], b = [&"walker"], scale = 0.54, speed = 4.0, color_b = CYAN, fires = 3}
			return {art = [&"tank_hull", &"tank_turret", &"walker", &"truck"], air_art = [&"drone", &"wildcat", &"hornet"],
				surface = [_land(&"clash", street.duplicate()), _land(&"fires", {smoke = 0.12}),
					_land(&"column", {a = trucks, dust = Color(0.45, 0.43, 0.42)}, Vector2(24, 60)), _land(&"clash", street.duplicate())],
				air = [_any(&"swarm", {flyer = &"drone", scale = 0.32}), _any(&"flak"), _any(&"dogfight", {hunter = [&"wildcat"], prey = [&"drone"]})]}
		&"moon":
			return {art = [&"truck", &"walker", &"tank_hull", &"tank_turret", &"rock_moon"], air_art = [&"drone", &"wildcat"],
				surface = [_any(&"meteors", {rock = &"rock_moon"}),
					_land(&"column", {a = [&"truck"], hit = 6.0, road = false, dust = Color(0.66, 0.66, 0.70)}, Vector2(30, 60)),
					_land(&"clash", {a = [&"walker"], b = [&"tank_hull"], scale = 0.54, color = CYAN, color_b = RED, bolts = true, fires = 0, dust = false}),
					_any(&"meteors", {rock = &"rock_moon"})],
				air = [_any(&"swarm", {flyer = &"drone", scale = 0.32}), _any(&"dogfight", {hunter = [&"drone"], prey = [&"wildcat"], color = CYAN, scale = 0.34})]}
		&"machine_core":
			return {art = [&"drone", &"gyro", &"skimmer", &"walker"], air_art = [&"drone", &"gyro", &"wildcat"],
				surface = [_land(&"convoy", {a = [&"drone", &"gyro"]}, Vector2(34, 44)), _land(&"convoy", {a = [&"skimmer", &"walker"]}, Vector2(34, 44)),
					_land(&"convoy", {a = [&"gyro", &"skimmer"]}, Vector2(34, 44))],
				air = [_any(&"swarm", {flyer = &"gyro", scale = 0.34, speed = 34.0, n = 8}), _any(&"dogfight", {hunter = [&"drone"], prey = [&"wildcat"], color = CYAN, scale = 0.34}),
					_any(&"swarm", {flyer = &"drone", scale = 0.32})], gap = 0.8}
		&"alien_shore":
			return {art = [&"strider", &"walker", &"beast", &"manta", &"jelly"], air_art = [&"saucer", &"lance", &"wisp", &"wildcat"],
				surface = [_land(&"herd", {beast = &"beast", n = 7, scale = 0.72, tint = ALIEN_HIDE, dust = Color(0.60, 0.46, 0.70)}),
					_land(&"clash", {a = [&"strider"], b = [&"walker"], scale = 0.54, color = VIOLET, color_b = CYAN, bolts = true, flash = Color(0.7, 0.4, 1.0)}),
					_sea(&"swimmers", {beast = &"manta", n = 4, scale = 0.4}), _sea(&"jellies", {art = &"jelly"})],
				air = [_any(&"dogfight", {hunter = [&"saucer"], prey = [&"wildcat"], color = VIOLET, scale = 0.34}),
					_any(&"swarm", {flyer = &"lance", scale = 0.4, speed = 62.0, n = 9, glow = Color(0.55, 0.3, 0.9, 0.2)}),
					_any(&"swarm", {flyer = &"wisp", speed = 28.0, n = 8, glow = Color(0.4, 0.8, 0.9, 0.18)})]}
		&"santa_cruz":
			return {art = [&"torpedo_boat", &"destroyer_akizuki", &"destroyer"], air_art = [&"wildcat", &"raptor", &"hornet"],
				surface = [_sea(&"derelicts", {ships = [&"destroyer"], scale = 0.56}, Vector2(30, 50)),
					_sea(&"fleet", {a = [&"destroyer", &"torpedo_boat"], b = [&"destroyer_akizuki"], scale = 0.54, n = 3, gap = 130.0, speed = 9.0}, Vector2(40, 66)),
					_sea(&"torpedoes", {ship = &"destroyer"}), fleet],
				air = [_duel(&"wildcat", &"raptor"), _any(&"flak"), _duel()]}
		&"cape_esperance":
			return {art = [&"gunboat", &"destroyer_akizuki", &"destroyer", &"aa_base", &"aa_top"], air_art = [&"hornet", &"wildcat"],
				surface = [_sea(&"fleet", {a = navy_a, b = [&"destroyer_akizuki"], scale = 0.54, n = 3, gap = 140.0}, Vector2(42, 66)),
					fleet, _sea(&"torpedoes", {ship = &"destroyer_akizuki"}), _land(&"clash", guns.duplicate(), Vector2(38, 46))],
				air = [_any(&"lights"), _any(&"flak"), _any(&"lights"), _duel()]}
		&"deep_space":
			var line := {a = [&"saucer"], b = [&"orbiter"], scale = 0.56, n = 3, gap = 124.0, speed = 4.0, space = true,
					color = VIOLET, color_b = CYAN, beam = VIOLET, sinks = 2}
			return {art = [&"saucer", &"orbiter", &"rock_space"], air_art = [&"lance", &"wisp", &"saucer", &"wildcat"],
				surface = [_any(&"fleet", line.duplicate()), _any(&"meteors", {rock = &"rock_space"}), _any(&"fleet", line.duplicate())],
				air = [_any(&"swarm", {flyer = &"lance", speed = 70.0, n = 9, glow = Color(0.55, 0.3, 0.9, 0.22)}),
					_any(&"dogfight", {hunter = [&"wildcat"], prey = [&"saucer"], color = CYAN, scale = 0.34}),
					_any(&"swarm", {flyer = &"wisp", speed = 30.0, n = 10, glow = Color(0.4, 0.8, 0.9, 0.2)})], gap = 0.85}
		&"hive_world":
			return {art = [&"orbiter", &"crawler", &"strider", &"beast", &"jelly"], air_art = [&"lance", &"wisp", &"stinger", &"saucer", &"wildcat"],
				surface = [_land(&"herd", {beast = &"crawler", n = 7, scale = 0.56, speed = 11.0, tint = Color(1.0, 0.7, 1.15)}),
					_land(&"clash", {a = [&"strider"], b = [&"crawler"], scale = 0.54, speed = 6.0, color = VIOLET, color_b = GREEN, bolts = true, flash = Color(0.7, 0.4, 1.0), dust = false}),
					_land(&"herd", {beast = &"beast", n = 6, scale = 0.6, tint = ALIEN_HIDE, dust = Color(0.5, 0.3, 0.6)}), _sea(&"jellies", {art = &"jelly"})],
				air = [_any(&"swarm", {flyer = &"lance", speed = 58.0, n = 10, glow = Color(0.55, 0.3, 0.9, 0.2)}),
					_any(&"swarm", {flyer = &"stinger", n = 12, glow = Color(0.3, 0.8, 0.2, 0.15)}),
					_any(&"dogfight", {hunter = [&"saucer"], prey = [&"wildcat"], color = VIOLET, scale = 0.34})], gap = 0.85}
		&"rotten_skies":
			return {art = [&"torpedo_boat", &"destroyer", &"raft", &"captive_free_a", &"captive_free_b", &"truck", &"shrieker"],
				air_art = [&"husk", &"shrieker", &"hornet", &"wildcat"],
				surface = [_sea(&"rafts", {flyer = &"shrieker", boat = &"torpedo_boat"}, Vector2(34, 40)),
					_sea(&"derelicts", {ships = [&"destroyer", &"torpedo_boat"], scale = 0.54}, Vector2(36, 66)),
					_land(&"fires", {smoke = 0.12}), _land(&"column", {a = [&"truck"], hit = 3.0, scale = 0.6, dust = Color(0.40, 0.44, 0.32)}, Vector2(24, 60)),
					_sea(&"rafts", {flyer = &"shrieker", boat = &"torpedo_boat"}, Vector2(34, 40))],
				air = [_any(&"swarm", {flyer = &"husk", scale = 0.3, speed = 22.0, n = 9}), _duel(),
					_any(&"swarm", {flyer = &"shrieker", scale = 0.38, speed = 34.0, n = 8})], gap = 0.85}
	# un posto nuovo senza scheda ha comunque duelli e contraerea
	return {art = [], air_art = [&"wildcat", &"hornet"], surface = [], air = [_duel(), _any(&"flak")]}
