class_name StreakView
extends RefCounted
## The running count of a kill streak. Jumps with every kill and falls away at the end.

## Fewer kills are not worth showing.
const LEAST := 3
const POP_TIME := 0.16
const TIER_TIME := 0.45
const END_TIME := 0.7
const BAR := 130.0

var _count := 0
var _left_share := 0.0
var _pop := 0.0
var _tier_pop := 0.0
var _ended := END_TIME


func clear() -> void:
	_count = 0
	_ended = END_TIME
	_pop = 0.0
	_tier_pop = 0.0


func update(streak: KillStreak, delta: float) -> void:
	_pop = maxf(0.0, _pop - delta / POP_TIME)
	_tier_pop = maxf(0.0, _tier_pop - delta / TIER_TIME)
	if streak.count < LEAST:
		# The first kills of a new streak don't cut the end of the last one short.
		_ended += delta
		return
	var before := _count if _ended == 0.0 and streak.count >= _count else 0
	if streak.count != before:
		_pop = 1.0
		if KillStreak.tier_of(streak.count) > KillStreak.tier_of(before):
			_tier_pop = 1.0
	_count = streak.count
	_ended = 0.0
	_left_share = streak.left / KillStreak.WINDOW


func is_shown() -> bool:
	return _ended < END_TIME


## `corner` is where the number ends, at its baseline.
func draw(canvas: CanvasItem, corner: Vector2) -> void:
	if not is_shown():
		return
	var gone := _ended / END_TIME
	var color := KillStreak.color_of(_count)
	color.a = 1.0 - gone
	corner.y += 40.0 * gone * gone
	var tier := KillStreak.tier_of(_count)
	var size := 1.0 + 0.1 * (tier + 1) + 0.25 * _pop * _pop + 0.6 * _tier_pop * _tier_pop
	_text(canvas, str(_count), corner, TypeScale.BANNER, size, color.lerp(Color(1, 1, 1, color.a), _pop * 0.6))
	var name := KillStreak.name_of(_count)
	_text(canvas, "kills" if name == "" else name, corner + Vector2(0, 26), TypeScale.LEAD, 1.0 + 0.4 * _tier_pop * _tier_pop, color)
	if _ended == 0.0:
		canvas.draw_rect(Rect2(corner + Vector2(-BAR, 38), Vector2(BAR, 4)), Color(0, 0, 0, 0.6))
		canvas.draw_rect(Rect2(corner + Vector2(-BAR * _left_share, 38), Vector2(BAR * _left_share, 4)), color)


## Grows from its right end.
static func _text(canvas: CanvasItem, text: String, end: Vector2, font_size: int, scale: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var at := Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0)
	canvas.draw_set_transform(end, 0.0, Vector2.ONE * scale)
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(Palette.DARK, Palette.OUTLINE_ALPHA * color.a))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	canvas.draw_set_transform(Vector2.ZERO)
