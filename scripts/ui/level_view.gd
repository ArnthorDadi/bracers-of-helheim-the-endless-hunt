class_name LevelView
extends Control
## A level reached: the fight stands still and he chooses one of three small rises. They stand as a column
## of cards, as the prizes of a chest do. The mouse or up and down mark a card, a click or the accept key takes it. There is no way out but to choose.

signal chosen(rise: int)

const GOLD := Color(1.0, 0.85, 0.4)
const QUIET := Color(0.62, 0.69, 0.77)
const PANEL := Color(0.05, 0.07, 0.11)
const CARD := Vector2(600, 88)
const GAP := 12.0
## No key or click chooses sooner than this, in real seconds: he was in the middle of a fight, hammering.
const DEAF := 0.6

var _growth: Growth
var _offers: Array[int] = []
var _cursor := 1
var _opened_at := 0
var _age := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(growth: Growth) -> void:
	_growth = growth
	_offers = growth.offer()
	_cursor = 1
	_opened_at = Time.get_ticks_msec()
	_age = 0.0
	show()
	queue_redraw()


func offers() -> Array[int]:
	return _offers


## Whether a key or click would choose now.
func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= DEAF * 1000.0


## Every key and the mouse come here while it is open.
func handle(event: InputEvent) -> void:
	if not is_listening():
		return
	if event is InputEventMouse:
		for card: int in _offers.size():
			if _card(card).has_point((event as InputEventMouse).position):
				if _cursor != card:
					_cursor = card
					Sound.play(&"ui_move")
				if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					take(card)
		return
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			var next := clampi(_cursor + way, 0, _offers.size() - 1)
			if next != _cursor:
				_cursor = next
				Sound.play(&"ui_move")
			return
		# Left and right walk them too, round and round, as when they stood side by side.
		if event.is_action_pressed(&"ui_left" if way < 0 else &"ui_right") or event.is_action_pressed(&"move_left" if way < 0 else &"move_right"):
			_cursor = posmod(_cursor + way, _offers.size())
			Sound.play(&"ui_move")
			return
	if event.is_action_pressed(&"ui_accept"):
		take(_cursor)


func take(card: int) -> void:
	if not visible or card < 0 or card >= _offers.size():
		return
	hide()
	chosen.emit(_offers[card])


func _process(delta: float) -> void:
	if visible:
		# Real time: a kill may have slowed the world.
		_age = (Time.get_ticks_msec() - _opened_at) / 1000.0
		queue_redraw()


func _card(card: int) -> Rect2:
	return Rect2((size.x - CARD.x) / 2.0, size.y * 0.36 + card * (CARD.y + GAP), CARD.x, CARD.y)


## The foot of a card: what he has of this rise now and what choosing it makes it, in the rise's own number ("Now +6, with this +12.").
static func held_text(rise: int, held: int, worth := -1.0) -> String:
	if Growth.is_side(rise):
		return "New side weapon." if held == 0 else "Level %d, with this %d of %d." % [held, held + 1, Growth.SIDE_MOST]
	if held == 0:
		return "New to this hunt."
	var words: String = Growth.RISES[Growth.kind(rise)][1]
	if StatMod.times(words, held) == "":
		return "Chosen %d time%s." % [held, "" if held == 1 else "s"]
	var has := float(held) if worth < 0.0 else worth
	return "Now %s, with this %s." % [StatMod.times(words, has), StatMod.times(words, has + Growth.tier_times(rise))]


func _draw() -> void:
	var fade := minf(1.0, _age / 0.15)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, 0.78 * fade))
	var font := get_theme_default_font()
	# A ring of light that runs out from the middle, once.
	var ring := minf(1.0, _age / 0.5)
	draw_arc(Vector2(size.x / 2.0, size.y * 0.2), 40.0 + 420.0 * ring, 0.0, TAU, 64, Color(GOLD, 0.5 * (1.0 - ring)), 6.0)
	var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - _age / 0.2)
	var title := "Level %d" % _growth.level()
	var title_size := roundi(48 * pop)
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	draw_string(font, Vector2((size.x - width) / 2.0, size.y * 0.2 + title_size * 0.35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, GOLD)
	var line := "Choose one. It is yours until the hunt ends."
	var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, Vector2((size.x - line_width) / 2.0, size.y * 0.2 + 58.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, QUIET)
	for card: int in _offers.size():
		# They come up one after the other.
		var risen := clampf((_age - 0.08 * card) / 0.22, 0.0, 1.0)
		var rect := _card(card)
		rect.position.y += (1.0 - risen) * (1.0 - risen) * 60.0
		var side := Growth.side_rune(_offers[card])
		var color := Growth.color(_offers[card])
		var marked := card == _cursor and is_listening()
		Paper.sheet(self, rect, risen)
		draw_rect(rect, Color(PANEL, risen))
		draw_rect(rect, Color(color, risen * (1.0 if marked else 0.55)), false, 4.0 if marked else 2.0)
		if marked:
			var beat := 0.5 + 0.5 * sin(_age * 6.0)
			draw_rect(rect.grow(6.0 + 2.0 * beat), Color(1, 1, 1, 0.8), false, 2.0)
		# Its mark stands at the left end, as a prize's picture does: a rise, in the rise's own colour.
		var mark := Rect2(rect.position, Vector2(CARD.y, CARD.y))
		draw_rect(mark, Color(color, risen * 0.16))
		draw_line(Vector2(mark.end.x, mark.position.y), mark.end, Color(color, risen * (1.0 if marked else 0.55)), 2.0)
		var middle := mark.get_center()
		if side != null:
			# A side weapon shows its rune's picture where a rise shows its arrow.
			draw_texture_rect(RuneArt.texture(side), Rect2(middle - Vector2(28, 28), Vector2(56, 56)), false, Color(1, 1, 1, risen))
		else:
			draw_colored_polygon([middle + Vector2(0, -22), middle + Vector2(20, 2), middle + Vector2(8, 2), middle + Vector2(8, 22), middle + Vector2(-8, 22), middle + Vector2(-8, 2), middle + Vector2(-20, 2)], Color(color, risen))
		var left := mark.end.x + 20.0
		var held := _growth.held(_offers[card])
		draw_string(font, Vector2(left, rect.position.y + 33.0), Growth.title(_offers[card]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(color, risen))
		# A rise rarer than common says so beside its name, and wears a second frame in the rarity's colour.
		var rarity := Growth.tier(_offers[card])
		if side == null and rarity > 0:
			var rare: Color = Growth.TIERS[rarity][2]
			var name_wide := font.get_string_size(Growth.title(_offers[card]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string(font, Vector2(left + name_wide + 14.0, rect.position.y + 32.0), String(Growth.TIERS[rarity][0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(rare, risen))
			draw_rect(rect.grow(-5.0), Color(rare, risen * 0.9), false, 2.0)
		draw_string(font, Vector2(rect.end.x - 276.0, rect.position.y + 30.0), held_text(_offers[card], held, _growth.worth(_offers[card])), HORIZONTAL_ALIGNMENT_RIGHT, 260.0, 14, Color(QUIET, risen))
		draw_multiline_string(font, Vector2(left, rect.position.y + 60.0), _growth.words(_offers[card]), HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - left - 16.0, 16, 1, Color(1, 1, 1, risen))
