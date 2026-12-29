extends Node
## Salvataggio del giocatore (autoload «Profile»): pilota scelto, progressi, primati e punto di ripresa.
## Scrive prima su un file provvisorio e poi lo sostituisce: un'interruzione non rovina i dati già salvati.

signal changed

const PATH := "user://profile.json"
## 2: i primati dei quadri sono i punti del solo quadro (prima era il totale della partita).
## 3: la campagna ha pochi quadri per posto, con numeri nuovi (`Sorties`); prima erano dieci voli brevi per posto, numerati da 1.
## 4: i poteri della stella hanno sette gradi e il primo si compra; prima erano tre e il primo era di tutti.
## 5: la difficoltà è stata ritarata contando ciò che si compra: il passo imparato prima non vale più. I potenziamenti
##    sono di ogni aereo e hanno cinque livelli (prima tre, uguali per tutti); gli aerei speciali si comprano.
## 6: i gradi della stella si comprano con l'esperienza del singolo aereo; prima con i punti di tutta la carriera, che bastavano per tutto.
const VERSION := 6
## I posti nell'ordine in cui erano numerati i voli fino alla versione 2.
const OLD_PLACES: Array[int] = [1, 2, 21, 12, 3, 4, 5, 13, 22, 6, 7, 23, 8, 14, 9, 10, 24, 25, 15, 11, 26, 27]
const OLD_PER_PLACE := 10
const NO_SURVIVAL := {"wave": 0, "score": 0, "kills": 0, "runs": 0}
const RUN_NUMBERS: Array[String] = ["score", "distance", "gun", "stage", "combo", "coins"]
const CHECKPOINT_NUMBERS: Array[String] = ["points", "distance", "bombs", "missiles", "coins", "combo"]
const BOSS_NUMBERS: Array[String] = ["points", "bombs", "missiles", "coins", "combo", "gun", "second"]

var pilot: StringName = &"vega"
var difficulty: StringName = &"normal"
## Quadro più alto raggiunto: da qui in giù si può scegliere da dove partire.
var stage_reached := 1
var tutorial_done := false
var campaign_won := false
var best_score := 0
var best_distance := 0
var best_combo := 0
var runs_played := 0
## Monete raccolte da sempre e quelle già spese nell'hangar: la differenza è il borsellino.
var total_coins := 0
var coins_spent := 0
## Potenziamenti di ogni aereo: { «pilota/nome» (`Upgrades.key`): livello }.
var upgrades: Dictionary[StringName, int] = {}
## Gli aerei speciali che si hanno (`Garage.SPECIAL`).
var planes: Array[StringName] = []
## Quello che si ha senza averlo pagato in monete, come i livelli di chi giocava prima della versione 5.
var upgrade_gifts: Dictionary[StringName, int] = {}
var plane_gifts: Array[StringName] = []
## Esperienza fatta volando con ogni aereo: { pilota: punti }. Non scende mai; quella da spendere è `xp_free`.
var xp: Dictionary[StringName, int] = {}
## Esperienza avuta senza volare: quella dei gradi già comprati prima della versione 6. A parte, perché fra due dispositivi non si somma.
var xp_gifts: Dictionary[StringName, int] = {}
## Gradi della mossa speciale comprati con l'esperienza: { pilota: da 1 a 7 }.
var powers: Dictionary[StringName, int] = {}
## Gli aerei che hanno avuto il primo grado senza pagarlo, oltre a `Powers.FIRST`: chi giocava prima della versione 4, o col gioco tutto aperto.
var power_gifts: Array[StringName] = []
## Miglior punteggio fatto dentro ogni quadro: { quadro: punti }.
var stage_best: Dictionary[int, int] = {}
## Alleati salvati al meglio in ogni missione: { quadro: quanti }.
var mission_best: Dictionary[int, int] = {}
## Migliori partite, dalla più alta: { score, distance, gun, stage, pilot, combo, mode, won }.
var top_runs: Array[Dictionary] = []
## Stato all'inizio dell'ultimo quadro raggiunto, per «riprendi»; vuoto se non c'è nulla da riprendere.
## Se si è arrivati al suo boss, sotto «boss» c'è lo stato a quel punto.
var checkpoint: Dictionary = {}
## Primati della modalità a ondate, separati da quelli della campagna: ondata più alta, punti, zombie abbattuti in tutto, partite.
var survival := NO_SURVIVAL.duplicate()
## Quadri della campagna, a parte anche questi: { quadro: stelle da 1 a 3 } e { quadro: punti }. Non scendono mai.
var sortie_stars: Dictionary[int, int] = {}
var sortie_best: Dictionary[int, int] = {}
## Le partite per due (`DuoBook`): a parte, così non contano come missioni della campagna.
var duo_stars: Dictionary[int, int] = {}
var duo_best: Dictionary[int, int] = {}
## Che cosa ha imparato `Pacer` di chi gioca, per ogni difficoltà scelta.
var pace: Dictionary[StringName, Dictionary] = {}
## Le scene fra i luoghi già viste (`SceneBook`): ognuna parte da sola una volta.
var scenes_seen: Array[StringName] = []
## Punti fatti in tutta la carriera, in ogni modalità: da qui il grado dell'officina.
var career := 0
## Vero per chi aveva già un salvataggio quando gli aerei erano tutti aperti: li tiene.
var fleet_all := false
## Finché il gioco è in prova è tutto aperto, senza lucchetti: quadri, missioni, bonus, aerei e officina. I progressi si
## salvano lo stesso. Nelle versioni per i negozi, esportate con la parola «store», è spento (project.godot, docs/PIATTAFORME.md).
var everything_open: bool = ProjectSettings.get_setting_with_override("game/everything_open")
## Allestimento di ogni aereo, per pilota (vedi `Garage`).
var garage: Dictionary[StringName, Dictionary] = {}
## Il legame con l'account del sito, vuoto finché non ci si collega: lo scrive `CloudSave`. Sta qui dentro perché progressi e legame si
## salvano sempre insieme: { device, who, era, base }.
var cloud: Dictionary = {}

var _path := PATH


func _ready() -> void:
	load_from(PATH)


## Carica da un percorso dato (le prove usano un file a parte).
func load_from(path: String) -> void:
	_path = path
	var d := _read(path)
	if d.is_empty():
		d = _read(path + ".bak")
	_fill(d)
	cloud = d.cloud if d.get("cloud") is Dictionary else {}


## Prende i valori da un salvataggio, senza fidarsi di niente: ciò che manca o è rovinato torna com'era all'inizio.
func _fill(d: Dictionary) -> void:
	pilot = StringName(str(d.get("pilot", "vega")))
	if not pilot in Campaign.PILOT_IDS:
		pilot = &"vega"
	difficulty = _mode(d, "difficulty")
	stage_reached = clampi(_count(d, "stage_reached"), 1, Campaign.STAGE_COUNT)
	tutorial_done = d.get("tutorial_done") is bool and d.tutorial_done
	campaign_won = d.get("campaign_won") is bool and d.campaign_won
	best_score = _count(d, "best_score")
	best_distance = _count(d, "best_distance")
	best_combo = _count(d, "best_combo")
	runs_played = _count(d, "runs_played")
	total_coins = _count(d, "total_coins")
	coins_spent = mini(_count(d, "coins_spent"), total_coins)
	powers.clear()
	var ranks: Variant = d.get("powers")
	if ranks is Dictionary:
		for id in Campaign.PILOT_IDS:
			var rank := mini(_count(ranks, id), Powers.MAX)
			if rank > 0:
				powers[id] = rank
	power_gifts.clear()
	var given: Variant = d.get("power_gifts")
	for id in Campaign.PILOT_IDS:
		if (d.has("version") and _count(d, "version") < 4) or (given is Array and String(id) in given):
			power_gifts.append(id)
	xp = _per_pilot(d.get("xp"))
	xp_gifts = _per_pilot(d.get("xp_gifts"))
	if _count(d, "version") < 6:
		xp_gifts.clear()
		for id in powers:
			var cost := Powers.spent(id, powers[id], id in power_gifts)
			if cost > 0:
				xp_gifts[id] = cost
	stage_best = _per_stage(d.get("stage_best") if _count(d, "version") >= 2 else null)
	mission_best = _per_stage(d.get("mission_best"))
	top_runs.clear()
	var runs: Variant = d.get("top_runs")
	if runs is Array:
		for r: Variant in runs:
			if r is Dictionary and _count(r, "score") > 0:
				top_runs.append(_numbers(r, RUN_NUMBERS))
				top_runs[-1].pilot = str(r.get("pilot", ""))
				top_runs[-1].mode = String(_mode(r, "mode"))
				top_runs[-1].won = r.get("won") is bool and r.won
				if r.has("sortie"):
					top_runs[-1].sortie = _count(r, "sortie")
	var waves: Variant = d.get("survival")
	survival = NO_SURVIVAL.duplicate()
	if waves is Dictionary:
		for key: String in survival:
			survival[key] = _count(waves, key)
	var old_flights := _count(d, "version") < 3
	sortie_stars = _stars_before_3(d.get("sortie_stars")) if old_flights else _per_sortie(d.get("sortie_stars"), 3)
	sortie_best = _per_sortie(null if old_flights else d.get("sortie_best"))
	_fill_shop(d)
	duo_stars = _per_duet(d.get("duo_stars"), StarRow.MAX)
	duo_best = _per_duet(d.get("duo_best"))
	scenes_seen.clear()
	var seen: Variant = d.get("scenes_seen")
	if seen is Array:
		for scene in SceneBook.all():
			if String(scene) in seen:
				scenes_seen.append(scene)
	pace.clear()
	# Il passo imparato prima della versione 5 era misurato su una campagna molto più facile: riparte da zero.
	var learnt: Variant = d.get("pace") if _count(d, "version") >= 5 else null
	if learnt is Dictionary:
		for id: StringName in Difficulty.IDS + [DuoBook.TYPE]:
			if learnt.get(String(id)) is Dictionary:
				pace[id] = Pacer.clean(learnt[String(id)])
	garage.clear()
	var setups: Variant = d.get("garage")
	if setups is Dictionary:
		for id in Campaign.PILOT_IDS:
			var setup := Garage.clean(setups.get(String(id)))
			if not setup.is_empty():
				garage[id] = setup
	# Un salvataggio di prima dell'officina: gli aerei restano tutti e la carriera parte dai punti già registrati.
	var old := not d.has("fleet") and (runs_played > 0 or tutorial_done or stage_reached > 1)
	fleet_all = old or str(d.get("fleet", "")) == "all"
	career = _count(d, "career")
	if not d.has("career"):
		var logged := 0
		for r in top_runs:
			logged += int(r.score)
		var by_stage := 0
		for points: int in stage_best.values():
			by_stage += points
		var by_sortie := 0
		if d.get("sortie_best") is Dictionary:
			for key: String in d.sortie_best:
				by_sortie += _count(d.sortie_best, key)
		career = maxi(logged, by_stage) + by_sortie + int(survival.score)
	if not can_fly(pilot):
		pilot = &"vega"
	checkpoint = {}
	var ck: Variant = d.get("checkpoint")
	if ck is Dictionary and _count(ck, "stage") >= 1 and _count(ck, "stage") <= Campaign.STAGE_COUNT:
		checkpoint = _numbers(ck, CHECKPOINT_NUMBERS)
		checkpoint.stage = _count(ck, "stage")
		checkpoint.mode = String(_mode(ck, "mode"))
		if ck.get("boss") is Dictionary:
			checkpoint.boss = _numbers(ck.boss, BOSS_NUMBERS)


## Potenziamenti e aerei speciali.
func _fill_shop(d: Dictionary) -> void:
	upgrades.clear()
	upgrade_gifts.clear()
	planes.clear()
	plane_gifts.clear()
	var bought: Dictionary = d.upgrades if d.get("upgrades") is Dictionary else {}
	if _count(d, "version") < 5:      # erano uguali per tutti gli aerei: passano a quello che si stava usando, e le monete spese tornano nel borsellino
		for id in Upgrades.IDS:
			var level := Upgrades.BEFORE_5[mini(_count(bought, id), Upgrades.BEFORE_5.size() - 1)]
			if level > 0:
				upgrades[Upgrades.key(pilot, id)] = level
		upgrade_gifts = upgrades.duplicate()
		coins_spent = 0
		for who in Garage.SPECIAL_BEFORE_5:
			if missions_cleared() >= Garage.SPECIAL_BEFORE_5[who]:
				planes.append(who)
		plane_gifts = planes.duplicate()
		return
	var given: Dictionary = d.upgrade_gifts if d.get("upgrade_gifts") is Dictionary else {}
	for who in Campaign.PILOT_IDS:
		for id in Upgrades.IDS:
			var one := Upgrades.key(who, id)
			var level := mini(_count(bought, one), Upgrades.MAX)
			if level > 0:
				upgrades[one] = level
				if _count(given, one) > 0:
					upgrade_gifts[one] = mini(_count(given, one), level)
	for who: StringName in Garage.SPECIAL:
		if d.get("planes") is Array and String(who) in d.planes:
			planes.append(who)
			if d.get("plane_gifts") is Array and String(who) in d.plane_gifts:
				plane_gifts.append(who)


## I progressi, come si scrivono su file: chiavi di testo e numeri con la virgola, così due salvataggi si confrontano.
func snapshot() -> Dictionary:
	return JSON.parse_string(JSON.stringify({
		"version": VERSION, "pilot": String(pilot), "difficulty": String(difficulty), "stage_reached": stage_reached, "tutorial_done": tutorial_done,
		"campaign_won": campaign_won, "best_score": best_score, "best_distance": best_distance, "best_combo": best_combo,
		"runs_played": runs_played, "total_coins": total_coins, "coins_spent": coins_spent,
		"upgrades": upgrades, "upgrade_gifts": upgrade_gifts, "planes": planes, "plane_gifts": plane_gifts, "powers": powers, "power_gifts": power_gifts, "xp": xp, "xp_gifts": xp_gifts,
		"stage_best": stage_best, "mission_best": mission_best,
		"top_runs": top_runs, "checkpoint": checkpoint, "survival": survival,
		"sortie_stars": sortie_stars, "sortie_best": sortie_best, "duo_stars": duo_stars, "duo_best": duo_best, "pace": pace, "scenes_seen": scenes_seen,
		"career": career, "fleet": "all" if fleet_all else "earned", "garage": garage,
	}))


## Lo stesso salvataggio, ripulito e portato alla versione di oggi. Uno vuoto dà i progressi di chi comincia.
func cleaned(d: Dictionary) -> Dictionary:
	var other: Node = get_script().new()
	other._fill(d)
	var out: Dictionary = other.snapshot()
	other.free()
	return out


## I progressi arrivati da un altro dispositivo, già uniti a quelli di qui.
func adopt(d: Dictionary) -> void:
	_fill(d)
	save()


## Entra un'altra persona: i progressi di chi c'era prima restano da parte e si prendono i suoi, se ha già giocato qui.
func hand_over(who: String) -> void:
	save()
	DirAccess.remove_absolute(_path + ".bak")
	DirAccess.rename_absolute(_path, _aside(cloud.who))
	if FileAccess.file_exists(_aside(who)):
		DirAccess.rename_absolute(_aside(who), _path)
	load_from(_path)
	changed.emit()


func _aside(who: String) -> String:
	return "%s-%s.json" % [_path.get_basename(), who]


func save() -> void:
	var all := snapshot()
	all.cloud = cloud
	var text := JSON.stringify(all, "\t")
	var tmp := _path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Profilo non salvato: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(_path):
		DirAccess.copy_absolute(_path, _path + ".bak")
	DirAccess.rename_absolute(tmp, _path)
	changed.emit()


## Azzera tutto: progressi, primati e punto di ripresa. Le impostazioni restano. Se il dispositivo è collegato all'account comincia un'era nuova
## e si azzera anche lì; se non lo è mai stato, di là ci possono essere progressi che qui nessuno ha visto: restano.
func erase() -> void:
	var link := cloud
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(_path + end):
			DirAccess.remove_absolute(_path + end)
	load_from(_path)
	if not link.is_empty():
		cloud = link.merged({"era": int(link.era) + 1, "base": {"settings": link.base.settings}}, true)
		save()
	changed.emit()


func select_pilot(id: StringName) -> void:
	if id in Campaign.PILOT_IDS and id != pilot and can_fly(id):
		pilot = id
		save()


## L'aereo di un pilota è aperto?
func can_fly(id: StringName) -> bool:
	return everything_open or fleet_all or (id in planes if Garage.SPECIAL.has(id) else missions_cleared() >= Garage.fleet_need(id))


## Un aereo speciale che ci si può permettere?
func can_hire(id: StringName) -> bool:
	return Garage.SPECIAL.has(id) and not can_fly(id) and wallet() >= Garage.SPECIAL[id]


## Compra un aereo speciale. Falso se non bastano le monete o si ha già.
func hire(id: StringName) -> bool:
	if not can_hire(id):
		return false
	coins_spent += Garage.SPECIAL[id]
	planes.append(id)
	save()
	return true


func grade() -> int:
	return Garage.grade(career)


## Aggiunge punti alla carriera. Il salvataggio lo fa chi chiama, insieme alle monete.
func add_career(points: int) -> void:
	career += maxi(0, points)


## Basta il grado per una scelta dell'officina che ne chiede `need`?
func allows(need: int) -> bool:
	return everything_open or need <= grade()


func setup_of(id: StringName) -> Dictionary:
	return garage.get(id, {})


## Monta una scelta dell'officina su un aereo. Falso se il grado non basta.
func fit(id: StringName, slot: StringName, value: StringName) -> bool:
	var entry := Garage.item(slot, value)
	if entry[0] != value or not allows(int(entry[2])):
		return false
	var setup := setup_of(id).duplicate()
	setup[String(slot)] = String(value)
	_keep(id, setup)
	return true


## Sposta una regolazione dell'assetto. Falso se il grado non basta.
func tune(id: StringName, tuning: StringName, value: int) -> bool:
	for t: Array in Garage.TUNING:
		if t[0] == tuning and allows(int(t[1])):
			var setup := setup_of(id).duplicate()
			setup[String(tuning)] = clampi(value, -Garage.REACH, Garage.REACH)
			_keep(id, setup)
			return true
	return false


func _keep(id: StringName, setup: Dictionary) -> void:
	var kept := Garage.clean(setup)
	if kept.is_empty():
		garage.erase(id)
	else:
		garage[id] = kept
	save()


func select_difficulty(id: StringName) -> void:
	if id in Difficulty.IDS and id != difficulty:
		difficulty = id
		save()


## Registra una partita finita. Restituisce true se è un nuovo primato di punti. Le monete le conta `add_coins`.
## `line` è la riga dello stesso volo, se questa partita è ripartita dal boss: delle due resta la migliore.
func record_run(run: Dictionary, line: Dictionary = {}) -> bool:
	var record: bool = run.score > best_score
	best_score = maxi(best_score, run.score)
	best_distance = maxi(best_distance, run.distance)
	best_combo = maxi(best_combo, run.combo)
	# Vinta e punto di ripresa riguardano solo il volo lungo, non una missione della campagna.
	var won_long: bool = run.get("won", false) and not run.has("sortie")
	campaign_won = campaign_won or won_long
	if line.is_empty():
		runs_played += 1
	if line.is_empty() or run.score >= line.score:
		top_runs.erase(line)
		top_runs.append(run)
	top_runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	if top_runs.size() > 10:
		top_runs.resize(10)
	if won_long:
		checkpoint = {}
	save()
	return record


## Registra una partita a ondate. Vero se è un nuovo primato di ondate o di punti. Non tocca i primati della campagna.
func record_survival(run: Dictionary) -> bool:
	var record: bool = run.wave > survival.wave or run.score > survival.score
	survival.wave = maxi(survival.wave, run.wave)
	survival.score = maxi(survival.score, run.score)
	survival.kills += int(run.kills)
	survival.runs += 1
	save()
	return record


## Registra una sortita; `stars` è 0 se è persa. Restituisce quante stelle sono nuove. Della campagna non tocca niente.
func record_sortie(id: int, stars: int, points: int) -> int:
	var won := duo_stars if DuoBook.has(id) else sortie_stars
	var best := duo_best if DuoBook.has(id) else sortie_best
	var had: int = won.get(id, 0)
	if stars > 0:
		won[id] = maxi(had, stars)
		best[id] = maxi(best.get(id, 0), points)
	save()
	return maxi(0, stars - had)


## Stelle e primato di un quadro, della campagna o per due.
func stars_of(id: int) -> int:
	return (duo_stars if DuoBook.has(id) else sortie_stars).get(id, 0)


func best_of(id: int) -> int:
	return (duo_best if DuoBook.has(id) else sortie_best).get(id, 0)


func see_scene(scene: StringName) -> void:
	if scene not in scenes_seen:
		scenes_seen.append(scene)
		save()


## Di quanti gradi spostare la campagna per chi gioca, alla difficoltà scelta. Le partite per due hanno il loro passo: si vola in un altro modo.
func pace_offset(key := difficulty) -> float:
	return pace.get(key, {}).get("offset", 0.0)


## Un quadro è finito: il gioco impara da com'è andato. Il salvataggio lo fa chi chiama, insieme alle stelle.
func learn_pace(n: int, won: bool, grade_got: float, key := difficulty) -> void:
	pace[key] = Pacer.learn(pace.get(key, {}), n, won, grade_got)


## La prima è sempre aperta, ogni altra si apre vincendo quella prima sulla mappa. Una già vinta non si richiude mai.
func sortie_open(id: int) -> bool:
	if everything_open:
		return true
	if DuoBook.has(id):
		return id == DuoBook.FIRST or duo_stars.has(id - 1) or duo_stars.has(id)
	var prior := Sorties.before(id)
	return prior == 0 or sortie_stars.get(prior, 0) > 0 or sortie_stars.get(id, 0) > 0


## La prima ancora da vincere; finite tutte, l'ultima.
func next_sortie() -> int:
	for n in range(1, Sorties.COUNT):
		if sortie_stars.get(Sorties.at(n), 0) == 0:
			return Sorties.at(n)
	return Sorties.last()


func sortie_total() -> int:
	return sortie_stars.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


## La prima partita per due ancora da vincere; finite tutte, la prima.
func next_duo() -> int:
	for id in DuoBook.ids():
		if not duo_stars.has(id):
			return id
	return DuoBook.FIRST


func duo_total() -> int:
	return duo_stars.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


## Quanti quadri diversi della campagna sono stati vinti: apre gli aerei e l'officina (docs/OFFICINA.md).
func missions_cleared() -> int:
	return sortie_stars.size()


## Il punto di ripresa va solo avanti: rifare un quadro vecchio non cancella quello più lontano, né uno uguale con più punti,
## né, a parità di punti, il boss già raggiunto.
func reach_stage(n: int, state: Dictionary) -> void:
	stage_reached = maxi(stage_reached, n)
	var kept: int = checkpoint.get("stage", 0)
	var more := int(state.points) - int(checkpoint.get("points", 0))
	if n > kept or (n == kept and (more > 0 or (more == 0 and (state.has("boss") or not checkpoint.has("boss"))))):
		checkpoint = state.duplicate(true)
	save()


## Un capitolo è finito quando si è arrivati oltre il suo ultimo quadro; l'ultimo, vincendo la campagna.
func chapter_done(n: int) -> bool:
	return campaign_won or stage_reached > Campaign.chapter(n).last()


## Si può scegliere dalla mappa: i quadri raggiunti e i bonus dei capitoli finiti.
func is_open(stage: int) -> bool:
	if everything_open:
		return true
	return chapter_done(Campaign.chapter_of(stage)) if Campaign.is_bonus(stage) else stage <= stage_reached


func add_coins(n: int) -> void:
	total_coins += n


## Monete che si possono spendere.
func wallet() -> int:
	return total_coins - coins_spent


## I livelli dei potenziamenti di un aereo.
func levels(who := pilot) -> Dictionary:
	return Upgrades.of(upgrades, who)


func can_buy(id: StringName, who := pilot) -> bool:
	var cost := Upgrades.price(id, upgrades.get(Upgrades.key(who, id), 0))
	return cost > 0 and can_fly(who) and wallet() >= cost and rank_for(id, who) <= power_rank(who)


## Il grado del potere che serve per montare il prossimo livello: dal secondo in poi, lo stesso numero. Così un aereo cresce tutto insieme e un
## mucchio di monete non compra tutto subito.
func rank_for(id: StringName, who := pilot) -> int:
	var next: int = upgrades.get(Upgrades.key(who, id), 0) + 1
	return next if next > 1 else 0


func can_upgrade(who := pilot) -> bool:
	return Upgrades.IDS.any(can_buy.bind(who))


## Compra il prossimo livello per un aereo. Falso se non bastano le monete o non c'è altro da comprare.
func buy_upgrade(id: StringName, who := pilot) -> bool:
	if not can_buy(id, who):
		return false
	var one := Upgrades.key(who, id)
	coins_spent += Upgrades.price(id, upgrades.get(one, 0))
	upgrades[one] = upgrades.get(one, 0) + 1
	save()
	return true


## Il grado della mossa speciale di un pilota, da 0 (non ce l'ha) a 7.
func power_rank(id: StringName) -> int:
	return maxi(powers.get(id, 0), 1 if id == Powers.FIRST or everything_open or id in power_gifts else 0)


## Un volo è finito: l'aereo che l'ha fatto impara. Quello che ha meno di metà dell'esperienza del migliore impara una volta e mezza, così cambiare aereo
## a metà campagna non costa tutto da capo. Restituisce quanta ne ha presa davvero. Il salvataggio lo fa chi chiama.
func earn_xp(who: StringName, n: int) -> int:
	var best := 0
	for one in Campaign.PILOT_IDS:
		best = maxi(best, _xp_all(one))
	if _xp_all(who) * 2 < best:
		n = roundi(n * 1.5)
	if n > 0:
		xp[who] = xp.get(who, 0) + n
	return n


func _xp_all(who: StringName) -> int:
	return xp.get(who, 0) + xp_gifts.get(who, 0)


## L'esperienza che un aereo può ancora spendere.
func xp_free(who := pilot) -> int:
	return maxi(0, _xp_all(who) - Powers.spent(who, powers.get(who, 0), who in power_gifts))


func can_buy_power(id := pilot) -> bool:
	var cost := Powers.price(power_rank(id))
	return cost > 0 and id in Campaign.PILOT_IDS and can_fly(id) and xp_free(id) >= cost


## Compra il grado dopo della mossa di un pilota. Falso se non basta l'esperienza o non c'è altro da comprare.
func buy_power(id: StringName) -> bool:
	if not can_buy_power(id):
		return false
	if power_rank(id) == 1 and not powers.has(id) and id not in power_gifts:      # l'aveva solo perché il gioco è tutto aperto: resta suo
		power_gifts.append(id)
	powers[id] = power_rank(id) + 1
	save()
	return true


func record_stage(n: int, points: int) -> void:
	if points > stage_best.get(n, 0):
		stage_best[n] = points
		save()


func record_mission(n: int, saved: int) -> void:
	if saved > mission_best.get(n, 0):
		mission_best[n] = saved
		save()


func finish_tutorial() -> void:
	if not tutorial_done:
		tutorial_done = true
		save()


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or _count(json.data, "stage_reached") < 1:
		return {}
	return json.data


## Numero intero da 0 in su; 0 se il valore manca o è rovinato.
static func _count(d: Dictionary, key: String) -> int:
	var v: Variant = d.get(key)
	return int(clampf(v, 0.0, 1e12)) if (v is float and is_finite(v)) or v is int else 0


## Un numero per quadro, senza le voci rovinate.
static func _per_stage(from: Variant) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	if from is Dictionary:
		for k: String in from:
			if int(k) in Campaign.ORDER:
				out[int(k)] = _count(from, k)
	return out


## Le vittorie di prima della versione 3 nei quadri di oggi: chi aveva vinto metà dei voli di un posto ne trova vinta la prima metà, con una stella.
static func _stars_before_3(from: Variant) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	if not from is Dictionary:
		return out
	var won: Dictionary[int, int] = {}
	for k: String in from:
		var block := (int(k) - 1) / OLD_PER_PLACE
		if int(k) >= 1 and block < OLD_PLACES.size() and _count(from, k) > 0:
			won[OLD_PLACES[block]] = won.get(OLD_PLACES[block], 0) + 1
	for place in won:
		var flights := Sorties.of_place(place)
		for i in ceili(won[place] * flights.size() / float(OLD_PER_PLACE)):
			out[flights[i]] = 1
	return out


## Un numero per quadro della campagna, senza le voci rovinate.
static func _per_sortie(from: Variant, most := 1 << 40) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	if from is Dictionary:
		for k: String in from:
			if Sorties.has(int(k)) and _count(from, k) > 0:
				out[int(k)] = mini(_count(from, k), most)
	return out


## Un numero per pilota, senza le voci rovinate.
static func _per_pilot(from: Variant) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if from is Dictionary:
		for id in Campaign.PILOT_IDS:
			if _count(from, id) > 0:
				out[id] = _count(from, id)
	return out


## Lo stesso per le partite per due.
static func _per_duet(from: Variant, most := 1 << 40) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	if from is Dictionary:
		for id in DuoBook.ids():
			if _count(from, str(id)) > 0:
				out[id] = mini(_count(from, str(id)), most)
	return out


## Nome di una difficoltà; «normal» se manca, come nei salvataggi di prima.
static func _mode(d: Dictionary, key: String) -> StringName:
	return Difficulty.of(StringName(str(d.get(key, "")))).id


static func _numbers(d: Dictionary, keys: Array[String]) -> Dictionary:
	var out := {}
	for k in keys:
		out[k] = _count(d, k)
	return out
