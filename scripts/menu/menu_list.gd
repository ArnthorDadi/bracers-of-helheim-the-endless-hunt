class_name MenuList
extends VBoxContainer
## Column of text buttons. Works with the mouse, or arrow keys and Enter.

const IDLE := Color(0.7, 0.8, 0.88)
const LIT := Color(1.0, 0.76, 0.4)
const NOTE := Color(0.62, 0.72, 0.8)
## The longest heading, in characters, that is drawn in cut letters.
const HEADING_WORDS := 20
## Rows fade in one after another, and buttons also glide in from the right. They can be used from the start.
const ROW_DELAY := 0.045
const ROW_TIME := 0.22
const ROW_GLIDE := 46.0
const MARGIN := 14.0
## How far the chosen button steps out.
const STEP := 14.0
const GLOW := 0.13
const PRESS_GLOW := 0.6

var row_height := 46.0
## Of the rows added from now on.
var font_size := 26
## True to draw the rows added from now on in the title's hand-cut letters.
var carved := false
## For each button with colours of its own: [idle, lit].
var _tints: Dictionary[Button, Array] = {}
## True while focus moves by itself, which should make no sound.
var _quiet := false
var _age := 0.0
## For each button, 0 to 1: how far it has stepped out, and what is left of the flash from a press.
var _steps: Dictionary[Button, float] = {}
var _flashes: Dictionary[Button, float] = {}


func _init() -> void:
	add_theme_constant_override("separation", 6)


func _process(delta: float) -> void:
	# The pause menu stays around, hidden, while the game runs.
	if not is_visible_in_tree():
		return
	_age += delta
	for i: int in get_child_count():
		(get_child(i) as Control).modulate.a = _entered(i)
	for button: Button in _steps:
		var goal := 1.0 if button.has_focus() else 0.0
		_steps[button] = lerpf(_steps[button], goal, 1.0 - exp(-18.0 * delta))
		if absf(_steps[button] - goal) < 0.01:
			_steps[button] = goal
		_flashes[button] = maxf(0.0, _flashes[button] - delta * 3.0)
		_place(button)


## 0 to 1, slowing down at the end.
func _entered(row: int) -> float:
	return 1.0 - pow(1.0 - clampf((_age - row * ROW_DELAY) / ROW_TIME, 0.0, 1.0), 3.0)


## The container owns the position of a button, so its text is moved by the margin instead.
func _place(button: Button) -> void:
	var margin := MARGIN + STEP * _steps[button] + ROW_GLIDE * (1.0 - _entered(button.get_index()))
	var glow := lerpf(GLOW * _steps[button], PRESS_GLOW, _flashes[button])
	var plain := button.get_theme_stylebox(&"normal")
	var lit := button.get_theme_stylebox(&"focus") as StyleBoxFlat
	# Every write redraws the button, even with the same value.
	if not is_equal_approx(plain.content_margin_left, margin):
		plain.content_margin_left = margin
	if not is_equal_approx(lit.bg_color.a, glow):
		lit.bg_color.a = glow


func add_heading(text: String, font_size: int = 30) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	# A sentence stays in the plain letters: the cut ones are for a few words.
	if carved and text.length() <= HEADING_WORDS:
		_carve_label(label, font_size * 0.8, func() -> Color: return Color.WHITE)
	add_child(label)
	label.modulate.a = 0.0
	return label


## Draws a label in the title's hand-cut letters. Its own words stay, unseen, for its size.
func _carve_label(label: Label, height: float, color: Callable) -> void:
	for state: String in ["font_color", "font_outline_color"]:
		label.add_theme_color_override(state, Color.TRANSPARENT)
	label.draw.connect(func() -> void:
		RuneTitle.carve(label, label.text.to_upper(), Vector2(2.0, (label.size.y - height) / 2.0), height, height * 0.16, color.call()))
	label.custom_minimum_size.x = maxf(label.custom_minimum_size.x, RuneTitle.width_of(label.text.to_upper(), height) + 8.0)


## Gives a row colours of its own, as for one that destroys something.
func tint(button: Button, idle: Color, lit: Color) -> void:
	_tints[button] = [idle, lit]
	if not carved:
		for state: String in ["font_color", "font_pressed_color"]:
			button.add_theme_color_override(state, idle)
		for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, lit)
	button.queue_redraw()


## Small words under the row before it, set in as far as that row's text.
func add_note(text: String, color: Color = NOTE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = MARGIN + STEP
	label.add_theme_stylebox_override("normal", inset)
	add_child(label)
	label.modulate.a = 0.0
	return label


func add_item(text: String, action: Callable = Callable()) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(360, row_height)
	button.pressed.connect(func() -> void:
		_flashes[button] = 1.0
		Sound.play(&"ui_press"))
	if action.is_valid():
		button.pressed.connect(action)
	_style(button)
	add_child(button)
	button.modulate.a = 0.0
	_place(button)
	return button


func add_switch(text: String, on: bool, action: Callable) -> Button:
	var button := add_item("")
	button.toggle_mode = true
	button.button_pressed = on
	var show_state := func(value: bool) -> void: button.text = "%s:  %s" % [text, "on" if value else "off"]
	show_state.call(on)
	button.toggled.connect(func(value: bool) -> void:
		show_state.call(value)
		action.call(value))
	return button


func add_slider(text: String, value: float, action: Callable) -> HSlider:
	var row := HBoxContainer.new()
	# Cut letters are wider, and every slider must start at the same place.
	row.custom_minimum_size = Vector2(500 if carved else 430, row_height)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(260 if carved else 190, 0)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	label.add_theme_color_override("font_color", IDLE)
	var inset := Control.new()
	inset.custom_minimum_size = Vector2(10, 0)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if carved:
		_carve_label(label, row_height * 0.5, func() -> Color: return LIT if slider.has_focus() else IDLE)
		slider.focus_entered.connect(label.queue_redraw)
		slider.focus_exited.connect(label.queue_redraw)
	else:
		slider.focus_entered.connect(func() -> void: label.add_theme_color_override("font_color", LIT))
		slider.focus_exited.connect(func() -> void: label.add_theme_color_override("font_color", IDLE))
	slider.mouse_entered.connect(slider.grab_focus)
	slider.focus_entered.connect(_tick)
	slider.value_changed.connect(action)
	for part: Control in [inset, label, slider]:
		row.add_child(part)
	add_child(row)
	row.modulate.a = 0.0
	return slider


## The item keys act on first.
func focus_first() -> void:
	for control: Node in find_children("*", "Control", true, false):
		if (control is Button and not (control as Button).disabled) or control is HSlider:
			_quiet = true
			(control as Control).grab_focus()
			_quiet = false
			return


func _tick() -> void:
	if not _quiet:
		Sound.play(&"ui_move")


func _style(button: Button) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("outline_size", 6)
	button.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	for state: String in ["font_color", "font_pressed_color"]:
		button.add_theme_color_override(state, IDLE)
	for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, LIT)
	var plain := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, plain)
	var lit := StyleBoxFlat.new()
	lit.bg_color = Color(0.9, 0.55, 0.2, 0.13)
	lit.border_color = LIT
	lit.border_width_left = 4
	button.add_theme_stylebox_override("focus", lit)
	# One highlight for mouse and keys.
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(_tick)
	_steps[button] = 0.0
	_flashes[button] = 0.0
	if carved:
		# The words stay, unseen, for the size of the row and for anyone reading the tree.
		for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_outline_color"]:
			button.add_theme_color_override(state, Color.TRANSPARENT)
		var height := font_size * 0.8
		button.draw.connect(func() -> void:
			var tint: Array = _tints.get(button, [IDLE, LIT])
			var at := Vector2(button.get_theme_stylebox(&"normal").content_margin_left + 2.0, (button.size.y - height) / 2.0)
			RuneTitle.carve(button, button.text.to_upper(), at, height, height * 0.16, tint[1] if button.has_focus() else tint[0]))
		button.focus_exited.connect(button.queue_redraw)
		button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, RuneTitle.width_of(button.text.to_upper(), height) + MARGIN + STEP + 24.0)
