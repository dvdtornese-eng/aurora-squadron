class_name SortieMap
extends ChapterView
## La mappa del capitolo 1 per le sortite: gli stessi posti e la stessa rotta, con sotto ogni posto le stelle delle sue cinque.

const DOT := 15.0
const DOT_STEP := 58.0


func _stops() -> Array[int]:
	return Sorties.PLACES


func _open(place: int) -> bool:
	return Profile.sortie_open(Sorties.of_place(place)[0])


func _pin(place: int) -> void:
	super(place)
	if not _open(place):
		return
	var at := pin_at(place) + Vector2(0.0, PIN + 82.0)
	var half := DOT_STEP * (Sorties.PER_PLACE - 1) / 2.0
	at.x = clampf(at.x, half + 40.0, size.x - half - 40.0)
	_route.draw_style_box(_plate(), Rect2(at.x - half - 34.0, at.y - 26.0, half * 2.0 + 68.0, 66.0))
	for i in Sorties.PER_PLACE:
		var id: int = Sorties.of_place(place)[i]
		var stars: int = Profile.sortie_stars.get(id, 0)
		var p := at + Vector2(i * DOT_STEP - half, 0.0)
		_route.draw_circle(p, DOT, UiStyle.YELLOW if stars > 0 else (UiStyle.CREAM if Profile.sortie_open(id) else UiStyle.INK_SOFT), true, -1.0, true)
		if stars == 0:
			_route.draw_circle(p, DOT - 4.0, UiStyle.NAVY, true, -1.0, true)
		StarRow.paint(_route, p + Vector2(0.0, 27.0), stars, 15.0)


static var _box: StyleBoxFlat


static func _plate() -> StyleBoxFlat:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.bg_color = Color(UiStyle.NAVY, 0.72)
		_box.set_corner_radius_all(20)
	return _box
