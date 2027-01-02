class_name ControlsMenu
extends MenuList
## What every key does, and the place to change it. Reached from the settings, so the game screen need not say it.
## Choose a row, then press the key or mouse button it should have. A key another row had changes places with it.

signal closed

const ASK := "Press a key or mouse button.  Esc: keep %s"
const HINT := "Choose a row to change its key."
## How wide a row of two columns is, on paper.
const COLUMNS := 440.0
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
		var wide := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var box := Rect2(row.size.x - 10.0 - wide - 16.0, 3.0, wide + 16.0, row.size.y - 6.0)
		row.draw_rect(box, Palette.faded(ink, 0.08))
		row.draw_rect(box, Palette.faded(ink, 0.55), false, 1.0)
		row.draw_string(font, Vector2(box.position.x + 8.0, line - 1.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink))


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
