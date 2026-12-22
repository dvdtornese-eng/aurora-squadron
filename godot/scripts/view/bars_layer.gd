class_name BarsLayer
extends Node2D
## Vita dei bersagli robusti e delle parti dei boss: una linea sottile, solo dopo il primo colpo.

var sim: Sim


func _draw() -> void:
	if sim == null:
		return
	for list: Array[Enemy] in [sim.air, sim.ground]:
		for e in list:
			if e.max_hp >= 6.0 and e.hp < e.max_hp and not e.under:
				_bar(Vector2(e.x, e.y - e.r - 9.0), minf(44.0, e.r * 2.0), e.hp / e.max_hp)
	var b := sim.boss
	if b != null and b.phase == Boss.Phase.FIGHT:
		for p in b.parts:
			if p.alive and p.hp < p.max_hp:
				_bar(Vector2(p.x, p.y - p.r - 8.0), clampf(p.r * 2.0, 20.0, 60.0), p.hp / p.max_hp)


func _bar(at: Vector2, width: float, k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	var box := Rect2(at - Vector2(width / 2.0, 1.2), Vector2(width, 2.4))
	draw_rect(box.grow(0.8), Color(0.02, 0.04, 0.06, 0.62))
	draw_rect(Rect2(box.position, Vector2(width * k, 2.4)), Color("ff5a48").lerp(Color("ffd36b"), k))
