class_name OmenView
extends Control
## An omen on the hunt's map: no fight. Something waits by the road and he chooses what to do with it, each
## choice a trade; then the way goes on. Cards as at a rest site, as many as the omen has choices.

signal chosen(card: int)

const CARD := Vector2(640, 84)
const GAP := 12.0
## No key or click chooses sooner than this, in real seconds.
const DEAF := 0.4

var title := ""
var line := ""
## Each: title, says, color, picture, and can (false where he cannot pay what it asks).
var cards: Array[Dictionary] = []
var _cursor := 0
var _opened_at := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(omen: Dictionary) -> void:
	title = omen.title
	line = omen.line
	cards.assign(omen.cards)
	_cursor = 0
	_opened_at = Time.get_ticks_msec()
	show()
	queue_redraw()


func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= DEAF * 1000.0


func handle(event: InputEvent) -> void:
	if not is_listening():
		return
	if event is InputEventMouse:
		for card: int in cards.size():
			if card_rect(card).has_point((event as InputEventMouse).position):
				if _cursor != card:
					_cursor = card
					Sound.play(&"ui_move")
				if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					take(card)
		return
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			var next := clampi(_cursor + way, 0, cards.size() - 1)
			if next != _cursor:
				_cursor = next
				Sound.play(&"ui_move")
			return
	if event.is_action_pressed(&"ui_accept"):
		take(_cursor)


## False, and nothing happens, where he cannot pay what the card asks.
func take(card: int) -> bool:
	if not visible or card < 0 or card >= cards.size() or not cards[card].can:
		return false
	hide()
	chosen.emit(card)
	return true


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func card_rect(card: int) -> Rect2:
	return Rect2((size.x - CARD.x) / 2.0, size.y * 0.38 + card * (CARD.y + GAP), CARD.x, CARD.y)


func _draw() -> void:
	var age := (Time.get_ticks_msec() - _opened_at) / 1000.0
	var fade := minf(1.0, age / 0.15)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.DARK, Palette.DIM_ALPHA * fade))
	var font := get_theme_default_font()
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	draw_string(font, Vector2((size.x - width) / 2.0, size.y * 0.22), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(MapOffer.OMEN_COLOR, fade))
	var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, Vector2((size.x - line_width) / 2.0, size.y * 0.22 + 42.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(LevelView.QUIET, fade))
	for card: int in cards.size():
		var rect := card_rect(card)
		var one := cards[card]
		var color: Color = one.color
		var dim := 1.0 if one.can else 0.4
		var marked := card == _cursor and is_listening()
		Paper.sheet(self, rect, fade)
		draw_rect(rect, Color(LevelView.PANEL, fade))
		draw_rect(rect, Color(color, fade * dim * (1.0 if marked else 0.55)), false, 4.0 if marked else 2.0)
		if marked:
			draw_rect(rect.grow(7.0), Color(1, 1, 1, 0.8), false, 2.0)
		var mark := Rect2(rect.position, Vector2(CARD.y, CARD.y))
		draw_rect(mark, Color(color, fade * 0.16 * dim))
		draw_texture_rect(RuneArt.picture(one.picture, color), Rect2(mark.get_center() - Vector2(24, 24), Vector2(48, 48)), false, Color(1, 1, 1, fade * dim))
		draw_string(font, Vector2(mark.end.x + 20.0, rect.position.y + 32.0), one.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(color, fade * dim))
		draw_string(font, Vector2(mark.end.x + 20.0, rect.position.y + 60.0), one.says, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - mark.end.x - 36.0, 16, Color(1, 1, 1, fade * dim))
