class_name TitleCard
extends RefCounted
## Big words across the screen for a boss's entrance and end. They land, stay, and fade.

const TIME := 2.6
const LAND := 0.18
const FADE := 0.6
const FONT_SIZE := TypeScale.BANNER
const LINE_SIZE := TypeScale.LIST

var _title := ""
var _line := ""
var _color := Palette.TEXT
var _age := TIME


func show(title: String, line: String, color: Color) -> void:
	_title = title
	_line = line
	_color = color
	_age = 0.0


func clear() -> void:
	_age = TIME


func is_shown() -> bool:
	return _age < TIME


func update(delta: float) -> void:
	_age += delta


func draw(canvas: CanvasItem, middle: Vector2) -> void:
	if not is_shown():
		return
	var landed := minf(1.0, _age / LAND)
	var alpha := landed * clampf((TIME - _age) / FADE, 0.0, 1.0)
	var width := width_of(_title, FONT_SIZE)
	canvas.draw_set_transform(middle, 0.0, Vector2.ONE * lerpf(1.7, 1.0, landed * landed))
	draw_text(canvas, _title, Vector2(-width / 2.0, 0), FONT_SIZE, Color(_color, alpha), 10)
	canvas.draw_set_transform(middle)
	# A line grows out from the middle once the words have landed.
	var reach := (width / 2.0 + 40.0) * smoothstep(LAND, LAND + 0.35, _age)
	canvas.draw_line(Vector2(-reach, 18), Vector2(reach, 18), Color(_color, 0.8 * alpha), 2.0)
	var shown := smoothstep(LAND + 0.2, LAND + 0.5, _age)
	draw_text(canvas, _line, Vector2(-width_of(_line, LINE_SIZE) / 2.0, 44), LINE_SIZE, Color(Palette.TEXT, alpha * shown), 5)
	canvas.draw_set_transform(Vector2.ZERO)


static func width_of(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func draw_text(canvas: CanvasItem, text: String, at: Vector2, font_size: int, color: Color, outline: int) -> void:
	var font := ThemeDB.fallback_font
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(Palette.DARK, Palette.OUTLINE_ALPHA * color.a))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
