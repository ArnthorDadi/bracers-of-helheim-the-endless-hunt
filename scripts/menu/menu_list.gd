class_name MenuList
extends VBoxContainer
## Column of text buttons. Works with the mouse, or arrow keys and Enter.

const IDLE := Color(0.7, 0.8, 0.88)
const LIT := Color(1.0, 0.76, 0.4)


var row_height := 46.0
## True while focus moves by itself, which should make no sound.
var _quiet := false


func _init() -> void:
	add_theme_constant_override("separation", 6)


func add_heading(text: String, font_size: int = 30) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	add_child(label)
	return label


func add_item(text: String, action: Callable = Callable()) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(330, row_height)
	button.pressed.connect(func() -> void: Sound.play(&"ui_press"))
	if action.is_valid():
		button.pressed.connect(action)
	_style(button)
	add_child(button)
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
	row.custom_minimum_size = Vector2(430, row_height)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(190, 0)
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
	slider.focus_entered.connect(func() -> void: label.add_theme_color_override("font_color", LIT))
	slider.focus_exited.connect(func() -> void: label.add_theme_color_override("font_color", IDLE))
	slider.mouse_entered.connect(slider.grab_focus)
	slider.focus_entered.connect(_tick)
	slider.value_changed.connect(action)
	for part: Control in [inset, label, slider]:
		row.add_child(part)
	add_child(row)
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
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_constant_override("outline_size", 6)
	button.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	for state: String in ["font_color", "font_pressed_color"]:
		button.add_theme_color_override(state, IDLE)
	for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, LIT)
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 14.0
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
