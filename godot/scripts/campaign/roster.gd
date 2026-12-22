class_name Roster
extends RefCounted
## Elenco dei nemici: nome mostrato, tipo e quadro in cui compaiono per la prima volta.

const INFO := {
	&"hornet": ["E7K ALF", "Recon floatplane", 1],
	&"raptor": ["A6M2 ZERO", "Carrier fighter", 1],
	&"tank": ["TYPE 95 HA-GO", "Light tank", 1],
	&"truck": ["TYPE 94 TRUCK", "Supply truck", 1],
	&"gunboat": ["IJN GUNBOAT", "Patrol craft", 5],
	&"torpedo_boat": ["TORPEDO BOAT", "Fast attack craft", 5],
	&"destroyer": ["FUBUKI CLASS", "Destroyer", 5],
	&"submarine": ["I-CLASS SUBMARINE", "Submarine", 5],
	&"gunship": ["F1M PETE", "Recon floatplane", 2],
	&"flak": ["TYPE 96 AA", "Anti-aircraft battery", 2],
	&"train": ["ARMOURED TRAIN", "Rail convoy", 2],
	&"wasp": ["A6M3 ZERO", "Carrier fighter", 3],
	&"viper": ["KI-43 HAYABUSA", "Army fighter", 3],
	&"lancer": ["B5N KATE", "Torpedo bomber", 4],
	&"titan": ["G4M BETTY", "Medium bomber", 5],
	&"ghost": ["H6K MAVIS", "Flying boat", 6],
	&"hammer": ["E13A JAKE", "Recon floatplane", 6],
	&"tank_heavy": ["TYPE 97 CHI-HA", "Medium tank", 6],
	&"reaper": ["A6M5 ZERO", "Late-war fighter", 8],
}


static func display_name(id: StringName) -> String:
	return INFO[id][0] if INFO.has(id) else ""


static func kind(id: StringName) -> String:
	return INFO[id][1] if INFO.has(id) else ""


static func first_stage(id: StringName) -> int:
	return INFO[id][2] if INFO.has(id) else 1


static func available(id: StringName, stage: int) -> bool:
	return INFO.has(id) and first_stage(id) <= stage
