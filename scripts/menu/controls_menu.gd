class_name ControlsMenu
extends MenuList
## What every key does, and the place to change it. Reached from the settings, so the game screen need not say it.
## Choose a row, then press the key or mouse button it should have. A key another row had changes places with it.

signal closed

const ASK := "Press a key or mouse button.  Esc: keep %s"
const HINT := "Choose a row to change its key."
## How wide a row of two columns is, on paper.
const COLUMNS := 440.0
## What is drawn as the mouse itself, and which of its buttons is inked: -1 the left, 1 the right, 0 neither.
const MICE: Dictionary[String, int] = {"Left click": -1, "Right click": 1, "Mouse": 0}
## Rows that are told, not chosen: [what is done, with what].
const FIXED: Array[Array] = [["Aim", "Mouse"], ["Menu, or back", "Esc"]]

## The action whose row waits for a key, or &"".
var _waiting := &""
var _rows: Dictionary[StringName, Button] = {}
var _note: Label


func _ready() -> void:
	row_height = 26.0
	font_size = 18
	add_theme_constant_override("separation", 0)
	add_heading("Controls")
	if inked:
		font_size = 17
		add_note("").custom_minimum_size.y = 4
	# Plain letters for these rows also on the title: a key can be any sign, and the cut letters have only some.
	var cut := carved
	carved = false
	for row: Array in Keys.ACTIONS:
		var action: StringName = row[0]
		_rows[action] = add_item("", wait_for.bind(action))
		if inked:
			_two_columns(_rows[action], false)
	for told: Array in FIXED:
		var line := add_note("%s:  %s" % [told[0], told[1]])
		line.add_theme_font_size_override("font_size", 18)
		line.custom_minimum_size.y = row_height
		if inked:
			_two_columns(line, true)
	_note = add_note(HINT, MenuList.ink_red() if inked else MenuList.LIT)
	_note.add_theme_font_size_override("font_size", 16)
	_note.custom_minimum_size = Vector2(430, 30)
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	carved = cut
	row_height = 30.0 if inked else 38.0
	font_size = 19 if inked else 26
	add_item("Reset to defaults", _reset)
	add_item("Back", closed.emit)
	_show()


## On paper a row is two columns: what is done at the left, and its key in a small box at the right. Its own
## words stay, unseen, for its size and for anyone reading the tree. A `told` row cannot be chosen, and is faint.
func _two_columns(row: Control, told: bool) -> void:
	for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_outline_color"]:
		row.add_theme_color_override(state, Color.TRANSPARENT)
	row.custom_minimum_size.x = COLUMNS
	row.draw.connect(func() -> void:
		var words: String = row.get("text")
		var cut := words.find(":  ")
		if cut < 0:
			return
		var font := ThemeDB.fallback_font
		var ink := Palette.faded(Palette.INK, 0.6) if told else MenuList.ink_red() if row.has_focus() else Palette.INK
		# A told row begins where the others do: it is faint, not set in.
		var left := MARGIN if told else row.get_theme_stylebox(&"normal").content_margin_left
		var line := row.size.y / 2.0 + 6.0
		row.draw_string(font, Vector2(left, line), words.substr(0, cut), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
		var key := words.substr(cut + 3)
		var end := row.size.x - 10.0
		var middle := row.size.y / 2.0
		if MICE.has(key):
			_draw_mouse(row, Vector2(end - 9.0, middle), MICE[key], ink)
		else:
			_draw_stone(row, key, end, middle, ink, hash(words.substr(0, cut))))


## A key is a small stone with its sign cut in it: no edge of it straight, lying a little askew, thick at its
## foot. `end` is its right side.
func _draw_stone(row: Control, key: String, end: float, middle: float, ink: Color, luck: int) -> void:
	var font := ThemeDB.fallback_font
	var dice := RandomNumberGenerator.new()
	dice.seed = luck
	var wide := maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0, 26.0)
	var half := Vector2(wide / 2.0, row.size.y / 2.0 - 3.0)
	var stone := PackedVector2Array()
	# Round the stone, its corners cut off and every point a little out of place.
	var cut := 4.0
	for point: Vector2 in [Vector2(-half.x, -half.y + cut), Vector2(-half.x + cut, -half.y), Vector2(half.x - cut, -half.y), Vector2(half.x, -half.y + cut),
			Vector2(half.x, half.y - cut), Vector2(half.x - cut, half.y), Vector2(-half.x + cut, half.y), Vector2(-half.x, half.y - cut)]:
		stone.append(point + Vector2(dice.randf_range(-1.1, 1.1), dice.randf_range(-1.1, 1.1)))
	row.draw_set_transform(Vector2(end - half.x, middle), dice.randf_range(-0.06, 0.06))
	var foot := PackedVector2Array()
	for point: Vector2 in stone:
		foot.append(point + Vector2(0.5, 2.5))
	row.draw_colored_polygon(foot, Palette.faded(ink, 0.75))
	row.draw_colored_polygon(stone, Palette.PAGE.lightened(0.22))
	stone.append(stone[0])
	row.draw_polyline(stone, ink, 1.4, true)
	row.draw_string(font, Vector2(-wide / 2.0 + 8.0, 5.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	row.draw_set_transform(Vector2.ZERO)


## The mouse, drawn as the thing itself, tail and all: the button that is meant is inked in. `pressed` is -1 for
## its left one, 1 for its right, 0 for the whole of it.
func _draw_mouse(row: Control, at: Vector2, pressed: int, ink: Color) -> void:
	var body := PackedVector2Array()
	for step: int in 25:
		var turn := TAU * step / 24.0
		body.append(at + Vector2(cos(turn) * 7.5, sin(turn) * 10.5 + 1.0))
	row.draw_colored_polygon(body, Palette.PAGE.lightened(0.22))
	if pressed != 0:
		var button := PackedVector2Array([at + Vector2(0.0, -9.5), at + Vector2(0.0, -1.5)])
		for step: int in 7:
			var turn := PI + (PI / 2.0) * step / 6.0 if pressed < 0 else -(PI / 2.0) * step / 6.0
			button.append(at + Vector2(cos(turn) * 7.5, sin(turn) * 10.5 + 1.0) if pressed < 0 else at + Vector2(cos(turn) * 7.5, sin(turn) * 10.5 + 1.0))
		if pressed > 0:
			button = PackedVector2Array([at + Vector2(0.0, -1.5), at + Vector2(0.0, -9.5)])
			for step: int in 7:
				var turn := -PI / 2.0 + (PI / 2.0) * step / 6.0
				button.append(at + Vector2(cos(turn) * 7.5, sin(turn) * 10.5 + 1.0))
		row.draw_colored_polygon(button, MenuList.ink_red())
	row.draw_polyline(body, ink, 1.4, true)
	row.draw_line(at + Vector2(-7.3, -1.0), at + Vector2(7.3, -1.0), ink, 1.2, true)
	row.draw_line(at + Vector2(0.0, -9.5), at + Vector2(0.0, -1.0), ink, 1.2, true)
	# Its tail, which no mouse is without.
	row.draw_polyline([at + Vector2(0.0, -9.5), at + Vector2(-2.0, -12.0), at + Vector2(-8.0, -11.0), at + Vector2(-13.0, -6.0), at + Vector2(-17.0, -8.0), at + Vector2(-21.0, -5.0)], ink, 1.2, true)


## The row of this action now takes the next key or mouse button.
func wait_for(action: StringName) -> void:
	_waiting = action
	_say(ASK % Keys.name_of(action))
	_show()


func is_waiting() -> bool:
	return _waiting != &""


## Before anything else sees it: the next press is the new key, Esc keeps the old one.
func _input(event: InputEvent) -> void:
	if _waiting == &"" or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel"):
		_say("%s keeps %s." % [_words(_waiting), Keys.name_of(_waiting)])
		_waiting = &""
		_show()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	# Nothing else may act on a press or release while a row waits: not the row under the mouse, not the game.
	get_viewport().set_input_as_handled()
	if not Keys.usable(event):
		return
	var action := _waiting
	_waiting = &""
	var other := Keys.bind(action, event)
	var said := "%s is now %s." % [_words(action), Keys.name_of(action)]
	if other != &"":
		said += "  %s took %s." % [_words(other), Keys.name_of(other)]
	_say(said)
	Sound.play(&"socket")
	Settings.save()
	_show()


func _reset() -> void:
	_waiting = &""
	Keys.reset()
	Settings.save()
	_say("Every key is as the game came.")
	_show()


func _words(action: StringName) -> String:
	for row: Array in Keys.ACTIONS:
		if row[0] == action:
			return row[1]
	return String(action)


func _say(text: String) -> void:
	_note.text = text


func _show() -> void:
	for row: Array in Keys.ACTIONS:
		var action: StringName = row[0]
		_rows[action].text = "%s:  %s" % [row[1], "..." if action == _waiting else Keys.name_of(action)]
