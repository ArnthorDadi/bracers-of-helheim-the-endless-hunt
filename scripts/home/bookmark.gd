class_name Bookmark
extends Control
## A tab of the book: a ribbon that lies between its leaves with only its end showing, and on its end a sign of
## what it is. With the pointer on it, it alone comes out (`out`, 0 to 1) and says its name. The open one shows a
## little more of itself.

signal chosen
const OUT := 152.0
const SHY := 128.0
const TIP := 36.0
const TIP_OPEN := 52.0
enum Sign { UPGRADES, MAINS, SUPPORTS, ARTIFACTS, SECONDARIES, ENEMIES, RISES, SOULS }
var sign := Sign.UPGRADES
## Seconds it stays out with no pointer on it: after its tab was stepped to by key.
var held := 0.0
var _slid := 0.0
const TALL := 34.0
var words := ""
var ribbon := Palette.LIT
var open := false:
	set(value):
		open = value
		out = out
var out := 0.0:
	set(value):
		out = value
		size = Vector2(lerpf(TIP_OPEN if open else TIP, OUT if open else SHY, out), TALL)
		queue_redraw()
## Said small at its end: how many of the tab's things are his. And whether one of them is new.
var count := "":
	set(value):
		count = value
		queue_redraw()
var fresh := false:
	set(value):
		fresh = value
		queue_redraw()


func _init(said: String, color: Color, shown: Sign) -> void:
	words = said
	ribbon = color
	sign = shown
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	out = 0.0
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		UiSound.move()
		chosen.emit()


func _process(delta: float) -> void:
	held = maxf(0.0, held - delta)
	var over := is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	_slid = move_toward(_slid, 1.0 if over or held > 0.0 else 0.0, delta * 6.0)
	var eased := smoothstep(0.0, 1.0, _slid)
	if not is_equal_approx(eased, out):
		out = eased


## The sign at the ribbon's end, cut plain in one colour, about `r` to each side of `at`.
static func draw_sign(on: CanvasItem, sign: int, at: Vector2, r: float, ink: Color, under: Color) -> void:
	match sign:
		Sign.UPGRADES:
			for step: float in [-0.45, 0.45]:
				on.draw_polyline(PackedVector2Array([at + Vector2(-r * 0.8, r * (step + 0.35)), at + Vector2(0, r * (step - 0.45)), at + Vector2(r * 0.8, r * (step + 0.35))]), ink, 2.4, true)
		Sign.MAINS:
			# A sword, point up.
			on.draw_line(at + Vector2(-r * 0.75, r * 0.75), at + Vector2(r * 0.8, -r * 0.8), ink, 2.6, true)
			on.draw_line(at + Vector2(-r * 0.75, -r * 0.05), at + Vector2(0.0, r * 0.7), ink, 2.4, true)
		Sign.SUPPORTS:
			# A rune: a stave with two arms.
			on.draw_line(at + Vector2(-r * 0.3, -r), at + Vector2(-r * 0.3, r), ink, 2.4, true)
			on.draw_line(at + Vector2(-r * 0.3, -r * 0.2), at + Vector2(r * 0.7, -r), ink, 2.2, true)
			on.draw_line(at + Vector2(-r * 0.3, r * 0.5), at + Vector2(r * 0.7, -r * 0.3), ink, 2.2, true)
		Sign.ARTIFACTS:
			# A ring with a stone.
			on.draw_arc(at + Vector2(0.0, r * 0.3), r * 0.65, 0.0, TAU, 20, ink, 2.4, true)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -r * 1.05), at + Vector2(r * 0.45, -r * 0.55), at + Vector2(0.0, -r * 0.05), at + Vector2(-r * 0.45, -r * 0.55)]), ink)
		Sign.SECONDARIES:
			# An axe.
			on.draw_line(at + Vector2(-r * 0.6, r), at + Vector2(r * 0.25, -r), ink, 2.4, true)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(r * 0.05, -r * 0.85), at + Vector2(r * 0.95, -r * 0.9), at + Vector2(r * 0.9, r * 0.15), at + Vector2(-r * 0.15, -r * 0.25)]), ink)
		Sign.ENEMIES:
			# A skull.
			on.draw_circle(at + Vector2(0.0, -r * 0.2), r * 0.8, ink)
			on.draw_rect(Rect2(at + Vector2(-r * 0.45, r * 0.3), Vector2(r * 0.9, r * 0.6)), ink)
			for side: float in [-1.0, 1.0]:
				on.draw_circle(at + Vector2(side * r * 0.34, -r * 0.2), r * 0.22, under)
		Sign.RISES:
			# A star of four points: what a level gives.
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(r * 0.28, -r * 0.28), at + Vector2(r, 0.0), at + Vector2(r * 0.28, r * 0.28),
				at + Vector2(0.0, r), at + Vector2(-r * 0.28, r * 0.28), at + Vector2(-r, 0.0), at + Vector2(-r * 0.28, -r * 0.28)]), ink)
		Sign.SOULS:
			# A drop, as souls are shown.
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(r * 0.7, r * 0.2), at + Vector2(r * 0.45, r * 0.8), at + Vector2(0.0, r), at + Vector2(-r * 0.45, r * 0.8), at + Vector2(-r * 0.7, r * 0.2)]), ink)


func _draw() -> void:
	var over := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	var fill := ribbon.lightened(0.16) if open or over else ribbon
	# A ribbon with a notch cut in its end.
	var cut := 10.0
	var shape := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - cut, size.y / 2.0), size, Vector2(0, size.y)])
	draw_colored_polygon(shape, fill)
	draw_polyline(shape, Palette.INK, 2.0)
	# Pale on a dark dye, ink on a pale one.
	var plain := Palette.INK if fill.get_luminance() > 0.42 else Palette.WOOL
	var sign_room := 24.0
	draw_sign(self, sign, Vector2(size.x - cut - sign_room / 2.0, size.y / 2.0), 7.5, plain, fill)
	if fresh:
		draw_circle(Vector2(size.x - cut - 2.0, 5.0), 5.5, Palette.INK)
		draw_circle(Vector2(size.x - cut - 2.0, 5.0), 3.5, Palette.GOLD)
	if out < 0.7:
		return
	var ink := Palette.faded(plain, (out - 0.7) / 0.3)
	var letters := TypeScale.SMALL
	var font := ThemeDB.fallback_font
	var small := TypeScale.SMALLEST
	var counted := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + (6.0 if count != "" else 0.0)
	var room := size.x - cut - 14.0 - counted - sign_room
	var said := words if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x <= room else words.split(" ")[0]
	var line := (size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2.0
	draw_string(font, Vector2(8.0, line), said, HORIZONTAL_ALIGNMENT_LEFT, room + 2.0, letters, ink)
	draw_string(font, Vector2(size.x - cut - sign_room - counted, line - 1.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)
