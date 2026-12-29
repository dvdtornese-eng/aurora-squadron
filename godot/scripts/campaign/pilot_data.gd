class_name PilotData
extends Resource
## Scheda di un pilota e del suo aereo. I file stanno in data/pilots/, uno per pilota. Come si aggiunge un pilota: docs/PILOTI.md.

@export var id: StringName
@export var pilot_name: String
@export var tag: String
## Bandiera in assets/ui/art/hangar_flags/.
@export var nation: StringName
@export_multiline var bio: String
## L'arma e l'abilità come si leggono nell'hangar: nome, trattino, che cosa fa.
@export var weapon: String
@export var perk: String
@export_group("Aereo")
@export var plane_name: String
@export var role: String
## Nome dello sprite in assets/aircraft/ e assets/hangar/.
@export var sprite: StringName
@export var accent := Color.WHITE
## Colore dei traccianti.
@export var bolt_color := Color.WHITE
## Pacco della versione web con le immagini dell'aereo in volo (vedi ExtraPack); vuoto per il pilota di partenza, che sta con il quadro 1.
@export var pack: StringName
@export_group("Valori di gioco")
## Come sparano le mitragliatrici: un nome di `Gun.IDS`.
@export var gun := &"standard"
@export var speed := 1.0
@export var fire_rate := 1.0
@export var damage := 1.0
@export var armor := 3
@export var hit_radius := 6.0
@export var start_bombs := 2
@export var max_bombs := 3
@export var start_missiles := 3
@export var max_missiles := 6
## Distanza da cui i bonus vengono attirati.
@export var magnet := 70.0
@export var shield_mult := 1.0
@export var boost_mult := 1.0
@export var combo_mult := 1.0
## La mossa speciale: un nome di `Specials.KINDS`, e come la chiama questo pilota.
@export var special: StringName = &"strike"
@export var special_name := "SKY SQUADRON"
## Il grado della mossa, da 0 (non ce l'ha) a 7: si compra (`Powers`) e si scrive sulla copia della scheda prima del decollo.
@export var special_rank := 1
## Quanti livelli di potenziamenti ha montati, tutti insieme: lo scrive `Upgrades.fitted`.
var upgrades := 0
@export_group("Abilità")
## Secondi senza danni per riavere un punto di corazza, fino a quella di partenza. 0 = mai. Le regole di tutte: `Perks`.
@export var regen := 0.0
## Secondi per ricaricare un colpo che passa attraverso l'aereo senza fare danni. 0 = mai.
@export var phase_shift := 0.0
## Razzi per ogni lancio di missili, e secondi per riavere un lancio, fino a quelli del decollo. 0 = mai.
@export var salvo := 10
@export var rocket_reload := 0.0
## Quanto valgono i colpi contro chi sta a terra o in acqua, boss esclusi.
@export var ground_mult := 1.0
## Ondate di ogni bomba: quelle dopo la prima arrivano poco dopo e fanno `Combat.ECHO` del danno.
@export var bomb_waves := 1
## Quanto sale la cadenza, al massimo, sfiorando i colpi nemici.
@export var graze := 0.0
## Voti da 1 a 5 mostrati nella scelta del pilota: velocità, cadenza, potenza, corazza.
@export var stats := PackedInt32Array([3, 3, 3, 3])
