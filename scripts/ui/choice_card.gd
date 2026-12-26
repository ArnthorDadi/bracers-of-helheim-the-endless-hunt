class_name ChoiceCard
extends Button
## One thing he may choose, as a card: a rise, a blessing, a ware, a prize. Every choice screen deals these.
## Its picture and name wear the colour of the thing it shows; its frame is the palette's. Marked, the edge turns
## lit and the diamond stands before the name, as on a carved button. Laid out by docs/ui/style.md.
##
## A card he cannot take is `locked` with the word why, or `sold`: it stays in the list for the keys, is drawn
## dimmed, and refuses with a sound. Never `disabled`.

signal chosen
signal refused

## Room for a name and two lines under it. A card never grows to fit its words: they are cut with "…".
const SIZE := Vector2(800, 88)
## How high a low card is.
const LOW := 44.0
const EDGE := 3.0
## How far the name steps out when the card is marked, and how fast it follows.
const STEP := 14.0
const FOLLOW := 18.0
const FLASH_FADE := 3.0
## The foot of the name's letters, from the card's top.
const NAME_AT := 32.0
## Rows arrive gliding this far from the right.
const GLIDE := 46.0
## The least width the body keeps, whatever stands at the bottom right.
const BODY_LEAST := 200.0

## Its name, and one or two lines under it.
var title := "":
	set(value):
		title = value
		# For anyone reading the tree. It is not drawn, and does not widen the card.
		text = value
		queue_redraw()
var body := "":
	set(value):
		body = value
		queue_redraw()
## A small second line under the body, in a colour of its own: what kind of thing it is, what it leads to.
## With one, the body keeps to a single line.
var note := "":
	set(value):
		note = value
		queue_redraw()
var note_color := Palette.QUIET
## A low card says it all in one line: the name at the left, the body at the right. For a screen with more
## choices than whole cards fit.
var low := false:
	set(value):
		low = value
		custom_minimum_size.y = LOW if low else SIZE.y
		queue_redraw()
## The colour of the thing it shows.
var color := Palette.TEXT:
	set(value):
		color = value
		queue_redraw()
## Drawn in the square at its left end.
var picture: Texture2D:
	set(value):
		picture = value
		queue_redraw()
## For a picture that is drawn and not a texture: called with this card, the square's middle and the colour.
var draw_picture := Callable()
## A word beside the name, such as a rarity, with a second frame in its colour. Empty for none.
var tag := "":
	set(value):
		tag = value
		queue_redraw()
var tag_color := Palette.TEXT
## A quiet line at the top right: what he holds of it already.
var held := "":
	set(value):
		held = value
		queue_redraw()
## What it costs, at the bottom right, and its colour: gold for gold.
var cost := "":
	set(value):
		cost = value
		queue_redraw()
var cost_color := Palette.GOLD
## A word before the cost that sets this card apart, such as "Bargain" or "Given twice".
var mark := "":
	set(value):
		mark = value
		queue_redraw()
var mark_color := Palette.GOLD
## Why he cannot take it, such as "Need 40 more gold". Empty when he can.
var locked := "":
	set(value):
		locked = value
		queue_redraw()
## Taken already, and the word that says so in place of the cost.
var sold := false:
	set(value):
		sold = value
		queue_redraw()
var sold_word := "Sold"
## 0 to 1 as it arrives: it fades in and glides from the right. A screen deals its cards by raising this.
var reveal := 1.0:
	set(value):
		reveal = clampf(value, 0.0, 1.0)
		modulate.a = reveal
		queue_redraw()
var sounds := true

var _step := 0.0
var _flash := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	clip_text = true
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


## Takes the mark without the sound of a move.
func mark_quietly() -> void:
	var before := sounds
	sounds = false
	grab_focus()
	sounds = before


## True while he can take it.
func is_open() -> bool:
	return locked == "" and not sold


func _on_pressed() -> void:
	if not is_open():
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
	if low:
		_draw_low()
		return
	var font := ThemeDB.fallback_font
	# Fast, then slowing, as every row arrives.
	draw_set_transform(Vector2(GLIDE * pow(1.0 - reveal, 3.0), 0.0))
	var whole := Rect2(Vector2.ZERO, size)
	var marked := has_focus()
	var open := is_open()
	var thing := color if open else Palette.DIMMED
	draw_rect(whole, Palette.PANEL)
	# The square at the left end, washed in the thing's colour.
	var square := Rect2(Vector2.ZERO, Vector2(size.y, size.y))
	draw_rect(square, Color(thing, 0.16))
	if picture != null:
		var side := minf(56.0, size.y - 16.0)
		draw_texture_rect(picture, Rect2(square.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false, Color(1, 1, 1, 1.0 if open else 0.45))
	elif draw_picture.is_valid():
		draw_picture.call(self, square.get_center(), thing)
	var left := square.end.x + 20.0 + STEP * _step
	var edge := Palette.BORDER
	if marked:
		# The mark of every chosen row: band, diamond, line under it. The name makes room for the diamond.
		edge = Palette.LIT if open else Palette.DIMMED
		left += CarvedButton.DIAMOND_GAP + 4.0
		CarvedButton.draw_mark(self, edge, lerpf(CarvedButton.GLOW * _step, 1.0 / 2.2, _flash), left, TypeScale.LEAD * 0.7, NAME_AT - TypeScale.LEAD * 0.36)
	if tag != "":
		draw_rect(whole.grow(-EDGE - 2.0), Color(tag_color if open else Palette.DIMMED, 0.9), false, 2.0)
	draw_rect(whole.grow(-EDGE / 2.0), edge, false, EDGE)
	# First line: name, tag, and at the right what he holds. The name gives way.
	var right := size.x - 18.0
	var held_shown := fit(held, TypeScale.SMALL, size.x * 0.45)
	var held_wide := _wide(font, held_shown, TypeScale.SMALL)
	var tag_wide := _wide(font, tag.to_upper(), TypeScale.SMALL)
	var name_room := right - left - (held_wide + 16.0 if held != "" else 0.0) - (tag_wide + 14.0 if tag != "" else 0.0)
	var name_shown := fit(title, TypeScale.LEAD, name_room)
	_words(font, name_shown, Vector2(left, NAME_AT), TypeScale.LEAD, thing)
	if tag != "":
		_words(font, tag.to_upper(), Vector2(left + _wide(font, name_shown, TypeScale.LEAD) + 14.0, NAME_AT - 1.0), TypeScale.SMALL, tag_color if open else Palette.DIMMED)
	if held != "":
		_words(font, held_shown, Vector2(right - held_wide, NAME_AT - 4.0), TypeScale.SMALL, Palette.QUIET if open else Palette.DIMMED)
	# Bottom right, from the edge inwards: the cost (or that it is taken), why he cannot have it, its mark.
	var foot := size.y - 16.0
	var end := right
	var last := sold_word if sold else cost
	if last != "":
		end -= _wide(font, last, TypeScale.BODY)
		_words(font, last, Vector2(end, foot), TypeScale.BODY, Palette.DIMMED if sold else Palette.WORSE if locked != "" else cost_color)
		end -= 14.0
	if locked != "" and not sold:
		var why := fit(locked, TypeScale.SMALL, size.x * 0.4)
		end -= _wide(font, why, TypeScale.SMALL)
		_words(font, why, Vector2(end, foot - 1.0), TypeScale.SMALL, Palette.DIMMED)
		end -= 14.0
	if mark != "" and not sold:
		end -= _wide(font, mark, TypeScale.SMALL)
		_words(font, mark, Vector2(end, foot - 1.0), TypeScale.SMALL, mark_color if open else Palette.DIMMED)
		end -= 14.0
	# The body: two lines at most, cut with "…", clear of whatever stands at the bottom right.
	var body_left := square.end.x + 20.0
	var lines := TextParagraph.new()
	lines.width = maxf(BODY_LEAST, (end if end < right else right) - body_left)
	lines.max_lines_visible = 1 if note != "" else 2
	lines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_string(body, font, TypeScale.BODY)
	var body_at := Vector2(body_left, NAME_AT + 9.0) + Vector2(GLIDE * pow(1.0 - reveal, 3.0), 0.0)
	lines.draw_outline(get_canvas_item(), body_at, TypeScale.outline_of(TypeScale.BODY), Palette.outline())
	lines.draw(get_canvas_item(), body_at, Palette.TEXT if open else Palette.DIMMED)
	# Not where the words at the bottom right leave it no room.
	if note != "" and (end if end < right else right) - body_left >= BODY_LEAST:
		var note_shown := fit(note, TypeScale.SMALL, lines.width)
		_words(font, note_shown, Vector2(body_left, NAME_AT + 9.0 + 38.0), TypeScale.SMALL, note_color if open else Palette.DIMMED)


func _draw_low() -> void:
	var font := ThemeDB.fallback_font
	draw_set_transform(Vector2(GLIDE * pow(1.0 - reveal, 3.0), 0.0))
	var whole := Rect2(Vector2.ZERO, size)
	var marked := has_focus()
	var open := is_open()
	var thing := color if open else Palette.DIMMED
	draw_rect(whole, Palette.PANEL)
	var square := Rect2(Vector2.ZERO, Vector2(size.y, size.y))
	draw_rect(square, Color(thing, 0.16))
	if picture != null:
		var side := size.y - 12.0
		draw_texture_rect(picture, Rect2(square.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false, Color(1, 1, 1, 1.0 if open else 0.45))
	elif draw_picture.is_valid():
		draw_picture.call(self, square.get_center(), thing)
	var left := square.end.x + 16.0 + STEP * _step
	var edge := Palette.BORDER
	var baseline := size.y / 2.0 + TypeScale.LIST * 0.36
	if marked:
		edge = Palette.LIT if open else Palette.DIMMED
		left += CarvedButton.DIAMOND_GAP + 4.0
		CarvedButton.draw_mark(self, edge, lerpf(CarvedButton.GLOW * _step, 1.0 / 2.2, _flash), left, TypeScale.LIST * 0.7)
	draw_rect(whole.grow(-EDGE / 2.0), edge, false, EDGE)
	var right := size.x - 16.0
	# At the very end its cost, or that it is taken; red where he cannot pay it.
	var last := sold_word if sold else cost
	if last != "":
		right -= _wide(font, last, TypeScale.BODY)
		_words(font, last, Vector2(right, baseline), TypeScale.BODY, Palette.DIMMED if sold else Palette.WORSE if locked != "" else cost_color)
		right -= 16.0
	# A cost in red says why by itself; without one, the reason stands where the body would.
	var said := locked if locked != "" and last == "" else body
	var name_shown := fit(title, TypeScale.LIST, (right - left) * 0.5)
	_words(font, name_shown, Vector2(left, baseline), TypeScale.LIST, thing)
	var said_shown := fit(said, TypeScale.SMALL, right - left - _wide(font, name_shown, TypeScale.LIST) - 20.0)
	_words(font, said_shown, Vector2(right - _wide(font, said_shown, TypeScale.SMALL), baseline - 1.0), TypeScale.SMALL, Palette.TEXT if open else Palette.DIMMED)


## `words` cut to fit `room` at `font_size`, ending in "…" when cut.
static func fit(words: String, font_size: int, room: float) -> String:
	var font := ThemeDB.fallback_font
	if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= room:
		return words
	var kept := words
	while kept != "" and font.get_string_size(kept.strip_edges() + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		kept = kept.left(-1)
	return kept.strip_edges() + "…"


func _wide(font: Font, words: String, font_size: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _words(font: Font, words: String, at: Vector2, font_size: int, tint: Color) -> void:
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TypeScale.outline_of(font_size), Palette.outline())
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
