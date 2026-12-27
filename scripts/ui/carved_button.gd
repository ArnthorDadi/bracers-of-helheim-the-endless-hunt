class_name CarvedButton
extends Button
## A button whose label is cut in the title's letters, for any screen. Marked, it steps out, lights up and wears
## the diamond and the band of docs/ui/style.md. It makes the menus' sounds itself.
##
## A choice he cannot take is not `disabled`: it stays in the list so the keys can reach it, is drawn dimmed with
## a word that says why, and refuses with a sound. Set `locked` for that, never `disabled`.

signal chosen
## He pressed it while it was locked.
signal refused

const MARGIN := 14.0
## How far the marked button steps out, and how fast it follows, in shares a second.
const STEP := 14.0
const FOLLOW := 18.0
const GLOW := 0.13
## A press lights the band fully; the light is gone in a third of a second.
const FLASH_FADE := 3.0
## From the diamond's middle to the words.
const DIAMOND_GAP := 18.0

## Height of the letters. One of TypeScale's carved heights.
var height := TypeScale.CARVED_BUTTON:
	set(value):
		height = value
		_fit()
		queue_redraw()
## Its colours at rest and marked. One that destroys something is tinted red.
var idle_color := Palette.IDLE
var lit_color := Palette.LIT
## Why he cannot take it, shown after the label, such as "Need 4 more souls". Empty when he can.
var locked := "":
	set(value):
		locked = value
		_fit()
		queue_redraw()
## Plain words at the right end of the row: a price, a count.
var trailing := "":
	set(value):
		trailing = value
		_fit()
		queue_redraw()
var trailing_color := Palette.TEXT
## Plain words in a column of their own, `note_at` from the left: what the row gives. With a note, the reason it
## is locked stands at the right end, where the price was.
var note := "":
	set(value):
		note = value
		_fit()
		queue_redraw()
var note_at := 0.0:
	set(value):
		note_at = value
		_fit()
		queue_redraw()
## The colour of a locked row. One he owns in full is locked too, and keeps its own colour.
var locked_color := Palette.DIMMED
## False for one that takes focus by itself, as the first of a list does when a screen opens.
var sounds := true

var _step := 0.0
var _flash := 0.0


func _init(label := "") -> void:
	text = label
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	focus_mode = Control.FOCUS_ALL
	# Menus are open while the game is paused, and the mark must still move.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, empty)
	# The engine's own words stay, unseen, for anyone reading the tree.
	for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color", "font_outline_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	# One mark for mouse and keys.
	mouse_entered.connect(grab_focus)
	focus_entered.connect(func() -> void:
		if sounds:
			UiSound.move())
	focus_exited.connect(queue_redraw)
	pressed.connect(_on_pressed)
	_fit()


## Takes the mark without the sound of a move.
func mark_quietly() -> void:
	var before := sounds
	sounds = false
	grab_focus()
	sounds = before


func is_locked() -> bool:
	return locked != ""


func _on_pressed() -> void:
	if is_locked():
		UiSound.deny()
		refused.emit()
		return
	_flash = 1.0
	queue_redraw()
	UiSound.accept()
	chosen.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var goal := 1.0 if has_focus() else 0.0
	var before := _step + _flash
	_step = lerpf(_step, goal, 1.0 - exp(-FOLLOW * delta))
	if absf(_step - goal) < 0.01:
		_step = goal
	_flash = maxf(0.0, _flash - delta * FLASH_FADE)
	if not is_equal_approx(before, _step + _flash):
		queue_redraw()


func _draw() -> void:
	var weight := TypeScale.weight_of(height)
	var at := Vector2(MARGIN + STEP * _step + 2.0, (size.y - height) / 2.0)
	var marked := has_focus()
	var color := locked_color if is_locked() else lit_color if marked else idle_color
	if marked:
		draw_mark(self, locked_color if is_locked() else lit_color, lerpf(GLOW * _step, 1.0 / 2.2, _flash), at.x, height)
	RuneTitle.carve(self, text.to_upper(), at, height, weight, color)
	var font := ThemeDB.fallback_font
	var words_size := TypeScale.BODY
	var baseline := size.y / 2.0 + words_size * 0.36
	var at_end := trailing
	var end_color := locked_color if is_locked() else trailing_color
	if note != "":
		var place := Vector2(maxf(note_at, at.x + RuneTitle.width_of(text.to_upper(), height) + 16.0), baseline)
		draw_string_outline(font, place, note, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size, TypeScale.outline_of(words_size), Palette.outline())
		draw_string(font, place, note, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size, locked_color if is_locked() else Palette.TEXT if marked else Palette.QUIET)
		if is_locked():
			at_end = locked
	elif is_locked():
		draw_string_outline(font, Vector2(at.x + RuneTitle.width_of(text.to_upper(), height) + 16.0, baseline), locked, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size, TypeScale.outline_of(words_size), Palette.outline())
		draw_string(font, Vector2(at.x + RuneTitle.width_of(text.to_upper(), height) + 16.0, baseline), locked, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size, locked_color)
	if at_end != "":
		var wide := font.get_string_size(at_end, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size).x
		var place := Vector2(size.x - wide - MARGIN, baseline)
		draw_string_outline(font, place, at_end, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size, TypeScale.outline_of(words_size), Palette.outline())
		draw_string(font, place, at_end, HORIZONTAL_ALIGNMENT_LEFT, -1, words_size, end_color)


## Its words, changed after it was made. Setting `text` itself leaves the row as wide as it was.
func set_label(label: String) -> void:
	text = label
	_fit()
	queue_redraw()


## Makes the row at least as large as all it shows needs. It never shrinks: a screen may have set it wider.
func _fit() -> void:
	var wide := MARGIN + STEP + 2.0 + RuneTitle.width_of(text.to_upper(), height) + MARGIN
	var font := ThemeDB.fallback_font
	if note != "":
		# The note has its own column, and only one of the two others is shown at the end.
		wide = maxf(note_at, wide - MARGIN + 16.0) + font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x + MARGIN
		var at_end := locked if is_locked() else trailing
		if at_end != "":
			wide += 16.0 + font.get_string_size(at_end, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
	else:
		for words: String in [locked, trailing]:
			if words != "":
				wide += 16.0 + font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, wide), maxf(custom_minimum_size.y, height + 25.0))


## The mark of the chosen row in a column, on any canvas item of `size`: a band of light that fades to the right,
## a cut diamond before the words and a line under them. `glow` is the band's strength, 0 to 1 / 2.2.
## The diamond stands at half the height, or at `diamond_at` for words that are not in the middle.
static func draw_mark(canvas: Control, color: Color, glow: float, words_at: float, letters: float, diamond_at := -1.0) -> void:
	var box := canvas.size
	var near := Color(color, minf(1.0, glow * 2.2))
	var far := Color(color, 0.0)
	canvas.draw_polygon([Vector2.ZERO, Vector2(box.x, 0), box, Vector2(0, box.y)], [near, far, far, near])
	var middle := Vector2(words_at - DIAMOND_GAP, box.y / 2.0 if diamond_at < 0.0 else diamond_at)
	var reach := letters * 0.3
	var diamond: PackedVector2Array = [middle + Vector2(0, -reach), middle + Vector2(reach, 0), middle + Vector2(0, reach), middle + Vector2(-reach, 0), middle + Vector2(0, -reach)]
	RuneTitle.stroke_on(canvas, diamond, letters * 0.16 + 3.0, Palette.outline())
	RuneTitle.stroke_on(canvas, diamond, letters * 0.14, color)
	canvas.draw_polygon([Vector2(0, box.y - 2.0), Vector2(box.x, box.y - 2.0), box, Vector2(0, box.y)], [color, far, far, color])


## The mark on a row of a list: the same light under each of them.
static func light_row(row: Control) -> void:
	row.draw_rect(Rect2(Vector2.ZERO, row.size), Color(Palette.LIT, GLOW))
	row.draw_rect(Rect2(0.0, row.size.y - 1.0, row.size.x, 1.0), Color(Palette.LIT, 0.7))
