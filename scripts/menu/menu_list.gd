class_name MenuList
extends VBoxContainer
## Column of text buttons. Works with the mouse, or arrow keys and Enter.

const IDLE := Palette.IDLE
const LIT := Palette.LIT
const NOTE := Palette.QUIET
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
## How far the leaf under a list reaches past it, and which of the book's leaves it is stained as.
const SHEET_PAD := Vector2(42.0, 18.0)
const SHEET_PAGE := 31
const PRESS_GLOW := 0.6

var row_height := 46.0
## Of the rows added from now on.
var font_size := 26
## True to draw the rows added from now on in the title's hand-cut letters.
var carved := false
## True for a list that lies on paper: its words are ink. With `carved` the rows are written large with a pen;
## without, they are plain small letters, as a form is filled in.
var inked := false
## True to lay an old leaf of the saga under the whole list, a little larger than it.
var sheet := false
var _sheet_art: BookArt
## The row the hand in the margin points at, on a leaf. Null for none.
var _pointed: Control
## In place of a slider's knob on paper, where a tally is drawn instead: nothing.
static var _no_knob: ImageTexture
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
	resized.connect(queue_redraw)


func _draw() -> void:
	if not sheet:
		return
	if _sheet_art == null:
		_sheet_art = BookArt.new()
	var box := sheet_rect()
	_sheet_art.cut(Vector2(box.size.x + BookArt.EDGE, box.size.y + BookArt.EDGE * 2.0))
	_sheet_art.draw_leaf(self, box.position - Vector2(0.0, BookArt.EDGE), 1.0, SHEET_PAGE)
	if is_instance_valid(_pointed):
		var row: Control = _pointed if _pointed.get_parent() == self else _pointed.get_parent()
		_draw_hand(Vector2(7.0, row.position.y + row.size.y / 2.0 - 3.0))


## A small hand drawn in the margin, its finger at `tip`: how readers of old books marked a line worth finding
## again. It is the mark of the chosen row on a leaf.
func _draw_hand(tip: Vector2) -> void:
	var ink := ink_red()
	var size_of := 1.15
	var lines: Array[PackedVector2Array] = [
		# The finger, and the knuckles curled under it.
		[Vector2(-13, -3), Vector2(-1, -2.2), Vector2(0.5, 0), Vector2(-1, 2.2), Vector2(-9, 2.6), Vector2(-7, 5), Vector2(-10, 6), Vector2(-7.5, 8.4), Vector2(-11, 9.4), Vector2(-9, 11.6), Vector2(-15, 12)],
		# The thumb and the back of the hand.
		[Vector2(-13, -3), Vector2(-15.5, -6), Vector2(-19, -4.5), Vector2(-19, 12), Vector2(-15, 12)],
		# The cuff.
		[Vector2(-19, -5.5), Vector2(-25, -6.5), Vector2(-26, 13.5), Vector2(-19, 12.5)],
		[Vector2(-22, -6), Vector2(-22.6, 13)]]
	for line: PackedVector2Array in lines:
		var drawn := PackedVector2Array()
		for point: Vector2 in line:
			drawn.append(tip + point * size_of)
		draw_polyline(drawn, ink, 1.4, true)


## Where the leaf under the list lies, from the list's own corner.
func sheet_rect() -> Rect2:
	return Rect2(-SHEET_PAD, size + SHEET_PAD * 2.0)


static func ink_red() -> Color:
	return Palette.inked(Palette.MADDER, Palette.PAGE)


## Letters drawn with a pen.
static func _pen(canvas: CanvasItem, words: String, at: Vector2, tall: float, ink: Color, wide: float) -> void:
	for stroke: PackedVector2Array in RuneTitle.strokes_of(words, at, tall):
		if stroke.size() >= 2:
			canvas.draw_polyline(stroke, ink, wide, true)


## The name of a few rows that belong together, small, with a thin line under it. Only on paper.
func add_group(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(0, 22)
	for state: String in ["font_color", "font_outline_color"]:
		label.add_theme_color_override(state, Color.TRANSPARENT)
	label.draw.connect(func() -> void:
		_pen(label, label.text.to_upper(), Vector2(MARGIN, 9.0), 10.0, Palette.faded(Palette.INK, 0.85), 1.3)
		label.draw_line(Vector2(MARGIN, label.size.y - 3.0), Vector2(label.size.x, label.size.y - 3.0), Palette.faded(Palette.INK, 0.3), 1.0, true))
	add_child(label)
	label.modulate.a = 0.0
	return label


func _process(delta: float) -> void:
	# The pause menu stays around, hidden, while the game runs.
	if not is_visible_in_tree():
		return
	_age += delta
	if sheet:
		var now := get_viewport().gui_get_focus_owner()
		if now != null and not is_ancestor_of(now):
			now = null
		if now != _pointed:
			_pointed = now
			queue_redraw()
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
	label.add_theme_color_override("font_outline_color", Palette.outline())
	if inked:
		var tall := font_size * 0.7
		for state: String in ["font_color", "font_outline_color"]:
			label.add_theme_color_override(state, Color.TRANSPARENT)
		label.draw.connect(func() -> void: _pen(label, label.text.to_upper(), Vector2(MARGIN, (label.size.y - tall) / 2.0), tall, Palette.INK, tall * 0.12))
		label.custom_minimum_size.x = RuneTitle.width_of(text.to_upper(), tall) + MARGIN + 8.0
	# A sentence stays in the plain letters: the cut ones are for a few words.
	elif carved and text.length() <= HEADING_WORDS:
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


## The chosen row, marked as every carved button is.
func _mark(button: Button, color: Color, glow: float, words_at: float, height: float) -> void:
	CarvedButton.draw_mark(button, color, glow, words_at, height)


## A row of a list on paper: its words with a pen, and under the chosen one a stroke of the same ink.
func _write(button: Button, ink: Color, at: Vector2, height: float) -> void:
	var words := button.text.to_upper()
	if button.has_focus():
		var middle := Vector2(at.x - 13.0, button.size.y / 2.0)
		var reach := height * 0.3
		button.draw_colored_polygon([middle + Vector2(0, -reach), middle + Vector2(reach, 0), middle + Vector2(0, reach), middle + Vector2(-reach, 0)], ink)
		var under := at.y + height + 6.0
		button.draw_line(Vector2(at.x, under), Vector2(at.x + RuneTitle.width_of(words, height), under), Palette.faded(ink, 0.7), 1.5, true)
	for stroke: PackedVector2Array in RuneTitle.strokes_of(words, at, height):
		if stroke.size() >= 2:
			button.draw_polyline(stroke, ink, height * 0.13, true)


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
	label.add_theme_color_override("font_color", Palette.faded(Palette.INK, 0.75) if inked and color == NOTE else color)
	label.add_theme_constant_override("outline_size", 0 if inked else 5)
	label.add_theme_color_override("font_outline_color", Palette.outline())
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
		UiSound.accept())
	if action.is_valid():
		button.pressed.connect(action)
	_style(button)
	# A list is walked up and down. Left and right stay on the row: the engine's own search would
	# find a stop of the screen behind the menu, and Enter would then press that.
	button.focus_neighbor_left = NodePath(".")
	button.focus_neighbor_right = NodePath(".")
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
	if inked and not carved:
		_circle_choice(button, text)
	return button


## A switch on paper: both answers are written at its right, and a ring is drawn by hand around the one that
## holds. Its own words stay, unseen, for anyone reading the tree.
func _circle_choice(button: Button, named: String) -> void:
	for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	button.custom_minimum_size.x = 490
	var letters := font_size
	button.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		var ink := ink_red() if button.has_focus() else Palette.INK
		var line := button.size.y / 2.0 + letters * 0.36
		button.draw_string(font, Vector2(button.get_theme_stylebox(&"normal").content_margin_left, line), named, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)
		var at := button.size.x - 100.0
		for answer: Array in [["on", button.button_pressed], ["off", not button.button_pressed]]:
			var wide := font.get_string_size(answer[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			button.draw_string(font, Vector2(at, line), answer[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.INK if answer[1] else Palette.faded(Palette.INK, 0.4))
			if answer[1]:
				# Once round and a little more, not quite meeting itself: nobody draws a true ring.
				var ring := PackedVector2Array()
				var middle := Vector2(at + wide / 2.0, line - 5.5)
				for step: int in 31:
					var turn := -2.4 + (TAU + 0.55) * step / 30.0
					var reach := 1.0 + 0.09 * step / 30.0
					ring.append(middle + Vector2(cos(turn) * (wide / 2.0 + 7.0), sin(turn) * 10.5) * reach)
				button.draw_polyline(ring, ink_red(), 1.4, true)
			at += 52.0)


func add_slider(text: String, value: float, action: Callable) -> HSlider:
	var row := HBoxContainer.new()
	# Cut letters are wider, and every slider must start at the same place.
	var on_paper := inked and not carved
	row.custom_minimum_size = Vector2(560 if carved else 490, row_height)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(260 if carved else 190, 0)
	label.add_theme_font_size_override("font_size", font_size if on_paper else 24)
	label.add_theme_constant_override("outline_size", 0 if on_paper else 6)
	label.add_theme_color_override("font_outline_color", Palette.outline())
	label.add_theme_color_override("font_color", Palette.INK if on_paper else IDLE)
	var inset := Control.new()
	inset.custom_minimum_size = Vector2(10, 0)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The number beside it, so a setting can be read and told to someone, not only seen.
	var amount := Label.new()
	amount.custom_minimum_size = Vector2(58, 0)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.add_theme_font_size_override("font_size", 17 if on_paper else 20)
	amount.add_theme_constant_override("outline_size", 0 if on_paper else 5)
	amount.add_theme_color_override("font_outline_color", Palette.outline())
	# Small, and over whatever the screen behind shows: the brightest of the plain colours.
	amount.add_theme_color_override("font_color", Palette.INK if on_paper else Palette.TEXT)
	if on_paper:
		_ink_slider(slider)
	var tell := func(now: float) -> void: amount.text = "%d%%" % roundi(now * 100.0)
	tell.call(value)
	slider.value_changed.connect(tell)
	# The chosen row is marked like a chosen button: a lit bar at its left and a faint glow, not only lit words.
	row.draw.connect(func() -> void:
		if slider.has_focus():
			row.draw_rect(Rect2(Vector2.ZERO, row.size), Palette.faded(ink_red(), 0.1) if on_paper else Color(0.9, 0.55, 0.2, GLOW))
			# On paper the hand in the margin is the mark.
			if not on_paper:
				row.draw_rect(Rect2(Vector2.ZERO, Vector2(4, row.size.y)), LIT))
	for change: Signal in [slider.focus_entered, slider.focus_exited]:
		change.connect(row.queue_redraw)
		change.connect(func() -> void: amount.add_theme_color_override("font_color", (ink_red() if on_paper else LIT) if slider.has_focus() else (Palette.INK if on_paper else Palette.TEXT)))
	if carved:
		_carve_label(label, row_height * 0.5, func() -> Color: return LIT if slider.has_focus() else IDLE)
		slider.focus_entered.connect(label.queue_redraw)
		slider.focus_exited.connect(label.queue_redraw)
	else:
		slider.focus_entered.connect(func() -> void: label.add_theme_color_override("font_color", ink_red() if on_paper else LIT))
		slider.focus_exited.connect(func() -> void: label.add_theme_color_override("font_color", Palette.INK if on_paper else IDLE))
	slider.mouse_entered.connect(slider.grab_focus)
	# The whole row is the target, its name included: pointing at "Sound" picks the Sound slider.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.mouse_entered.connect(slider.grab_focus)
	slider.focus_entered.connect(_tick)
	slider.value_changed.connect(action)
	for part: Control in [inset, label, slider, amount]:
		row.add_child(part)
	add_child(row)
	row.modulate.a = 0.0
	return slider


## A slider on paper is a tally, as a man keeps count on a wall: a stroke for each step it is set to, four upright
## and the fifth struck across them, and a faint dot where a stroke is still to come. The slider itself is
## there, unseen, so the mouse and the keys move it as ever.
func _ink_slider(slider: HSlider) -> void:
	for state: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if _no_knob == null:
		_no_knob = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		slider.add_theme_icon_override(state, _no_knob)
	slider.custom_minimum_size.y = row_height
	slider.size_flags_vertical = Control.SIZE_FILL
	for change: Signal in [slider.focus_entered, slider.focus_exited]:
		change.connect(slider.queue_redraw)
	slider.draw.connect(func() -> void:
		var steps := roundi((slider.max_value - slider.min_value) / slider.step)
		var made := roundi((slider.value - slider.min_value) / slider.step)
		var ink := ink_red() if slider.has_focus() else Palette.INK
		var middle := slider.size.y / 2.0
		var apart := slider.size.x / steps
		for mark: int in steps:
			var at := (mark + 0.5) * apart
			# No two strokes of a hand are alike.
			var off := fmod(absf(sin(mark * 12.9898) * 43758.5453), 1.0) - 0.5
			if mark >= made:
				if mark % 5 != 4:
					slider.draw_circle(Vector2(at, middle + 7.0), 1.0, Palette.faded(Palette.INK, 0.35))
			elif mark % 5 == 4:
				slider.draw_line(Vector2(at - apart * 4.6, middle + 5.0 + off * 2.0), Vector2(at - apart * 0.3, middle - 6.0 + off * 2.0), ink, 1.7, true)
			else:
				slider.draw_line(Vector2(at + off * 1.6, middle - 8.0 + off), Vector2(at - off * 1.2 + 0.8, middle + 8.0 - off), ink, 1.7, true))


## Everything the keys can stop at, top to bottom.
func stops() -> Array[Control]:
	var found: Array[Control] = []
	for control: Node in find_children("*", "Control", true, false):
		if (control is Button and not (control as Button).disabled) or control is HSlider:
			found.append(control as Control)
	return found


## Down from the last row is the first, and up from the first the last, as lists in games do.
func wrap_ends() -> void:
	var all := stops()
	if all.size() > 1:
		all[0].focus_neighbor_top = all[0].get_path_to(all[-1])
		all[-1].focus_neighbor_bottom = all[-1].get_path_to(all[0])


## The item keys act on first.
func focus_first() -> void:
	wrap_ends()
	for control: Node in find_children("*", "Control", true, false):
		if (control is Button and not (control as Button).disabled) or control is HSlider:
			_quiet = true
			(control as Control).grab_focus()
			_quiet = false
			return


func _tick() -> void:
	if not _quiet:
		UiSound.move()


func _style(button: Button) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("outline_size", 6)
	button.add_theme_color_override("font_outline_color", Palette.outline())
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
	if inked and not carved:
		# Plain ink, no edge around the letters: paper is pale enough.
		button.add_theme_constant_override("outline_size", 0)
		for state: String in ["font_color", "font_pressed_color"]:
			button.add_theme_color_override(state, Palette.INK)
		for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, ink_red())
		lit.bg_color = Palette.faded(ink_red(), GLOW)
		lit.border_color = ink_red()
		# The hand in the margin is the mark.
		lit.border_width_left = 0
	if carved:
		# The words stay, unseen, for the size of the row and for anyone reading the tree.
		for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_outline_color"]:
			button.add_theme_color_override(state, Color.TRANSPARENT)
		var height := font_size * 0.8
		# The box is not drawn: its alpha only says how brightly `_mark` draws the chosen row.
		lit.draw_center = false
		lit.border_width_left = 0
		var on_paper := inked
		button.draw.connect(func() -> void:
			var tint: Array = _tints.get(button, [Palette.INK, Palette.inked(Palette.MADDER, Palette.PAGE)] if on_paper else [IDLE, LIT])
			var at := Vector2(button.get_theme_stylebox(&"normal").content_margin_left + 2.0, (button.size.y - height) / 2.0)
			if on_paper:
				_write(button, tint[1] if button.has_focus() else tint[0], at, height)
				return
			if button.has_focus():
				_mark(button, tint[1], lit.bg_color.a, at.x, height)
			RuneTitle.carve(button, button.text.to_upper(), at, height, height * 0.16, tint[1] if button.has_focus() else tint[0]))
		button.focus_exited.connect(button.queue_redraw)
		button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, RuneTitle.width_of(button.text.to_upper(), height) + MARGIN + STEP + 24.0)
