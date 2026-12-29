class_name DuoScreen
extends SortiesScreen
## La mappa delle dieci partite per due (docs/DUO.md): la stessa della campagna, con gli stessi nomi, pulsanti e comandi. In più c'è INVITE,
## e il pulsante della scena fa vedere due aerei che giocano la partita scelta.
## Argomento facoltativo: sortie, la partita da mostrare. Senza, la prima ancora da vincere.

## Quanto spesso si guarda se l'amico si è collegato.
const LOOK_EVERY := 0.5

var _invite: UiButton
## La scenetta: nasce la prima volta che la si guarda.
var _demo: DuoDemo
var _look_t := 0.0


func build() -> void:
	super()
	_invite = UiButton.create("", ui.open.bind(&"invite"))
	_invite.two_lines("INVITE", "PLAYER 2")
	_invite.small_lines()
	_row.add_child(_invite)
	_row.move_child(_invite, 1)
	ExtraPack.hurry(ExtraPack.FLIGHT)
	ExtraPack.mounted.connect(_show.bind(true).unbind(1))
	_look_for_mate()


func _new_map() -> SortieTrail:
	return SortieTrail.new(true)


func _next() -> int:
	return Profile.next_duo()


func _flights() -> Array:
	return DuoBook.ids()


func _chapters() -> int:
	return _map.pages.size()


func _chapter_of(id: int) -> int:
	return _map.page_of(id) + 1


func _chapter_title(_n: int) -> String:
	return "TWO PLAYERS"


func _star_total() -> int:
	return Profile.duo_total()


## Con chi si volerà: un amico già collegato, o il computer.
func _under_title() -> String:
	return "P2 IS READY TO FLY" if ui.mate_ready() else "NO FRIEND? THE COMPUTER FLIES"


func _story() -> String:
	return " ".join(DuoBook.row(sortie).how)


## Le immagini del volo sul web arrivano dopo il menu: prima non c'è niente da mostrare.
func _has_scene() -> bool:
	return ExtraPack.has(ExtraPack.FLIGHT)


## La scenetta si apre sopra la mappa e si chiude con lo stesso pulsante, o toccandola.
func _watch_scene() -> void:
	if _demo == null:
		_demo = DuoDemo.new()
		_demo.hide()
		add_child(_demo)
		move_child(_demo, _map.get_index() + 1)
		_demo.mouse_filter = Control.MOUSE_FILTER_STOP
		_demo.gui_input.connect(_on_demo)
	_demo.visible = not _demo.visible
	_map.quiet = _demo.visible
	_demo.show_match(sortie)
	_relayout()


func _on_demo(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_watch_scene()


func _show(at_once: bool) -> void:
	super(at_once)
	if _demo != null and _demo.visible:
		_demo.show_match(sortie)


func arrange() -> void:
	super()
	if _demo != null:
		place(_demo, _map.clear_area)


func _look_for_mate() -> void:
	var here := ui.mate_ready()
	_invite.visible = ui.can_invite()
	_invite.two_lines("ON BOARD" if here else "INVITE", "PLAYER 2")
	_places.text = _under_title()
	_places.add_theme_color_override(&"font_color", UiStyle.GREEN if here else UiStyle.CREAM)


func _process(delta: float) -> void:
	_look_t += delta
	if _look_t > LOOK_EVERY:
		_look_t = 0.0
		_look_for_mate()
