class_name SceneryTerrain
extends TerrainMap
## La mappa del terreno disegnata per lo scenario, vista dalla simulazione.

var map: SceneryMap


func _init(source: SceneryMap) -> void:
	map = source


static func for_stage(stage: StageData) -> TerrainMap:
	return SceneryTerrain.new(SceneryMap.open(stage.scenery_id()))


func type_at(x: float, wy: float) -> int:
	return map.type_at(x, wy)


func road_on(wy: float) -> bool:
	return map.road_on(wy)


func road_x(wy: float) -> float:
	return map.road_x(wy)


func rail_on(wy: float) -> bool:
	return map.rail_on(wy)


func rail_x(wy: float) -> float:
	return map.rail_x(wy)


func next_path(kind: StringName, wy: float, length: float, within: float) -> float:
	return map.next_path(kind, wy, length, within)
