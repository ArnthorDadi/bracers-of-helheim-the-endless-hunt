class_name PowerView
extends Control
## The build's attack power. It counts to a new value and shows the difference.

const COUNT_TIME := 0.55
const GAIN_TIME := 1.6
const BETTER := Palette.BETTER
const WORSE := Palette.WORSE

var _power := 0
## What the number reads right now.
var _shown := 0.0
var _change := 0
## Seconds since the last change.
var _age := GAIN_TIME


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Counts to `power`, or jumps there when nobody is looking.
func show_power(power: int) -> void:
	if power == _power:
		return
	_change = power - _power
	_power = power
	_age = 0.0
	if not is_visible_in_tree():
		settle()
	elif _change > 0:
		Sound.play(&"power_up")


## Ends the count at once.
func settle() -> void:
	_shown = _power
	_age = GAIN_TIME
	queue_redraw()


func _process(delta: float) -> void:
	if _age >= GAIN_TIME:
		return
	_age += delta
	var left := maxf(0.0, COUNT_TIME - _age)
	# Fast at first, and exactly there when the time is up.
	_shown = lerpf(_shown, _power, 1.0 if left <= 0.0 else 1.0 - exp(-9.0 * delta))
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 14), "Attack power", HORIZONTAL_ALIGNMENT_RIGHT, size.x, TypeScale.SMALL, Palette.QUIET)
	var tint := BETTER if _change > 0 else WORSE
	var fresh := clampf(1.0 - _age / COUNT_TIME, 0.0, 1.0)
	# Grows from its right end, which stays in line with the caption.
	var swell := 1.0 + 0.25 * fresh * (1.0 if _change > 0 else 0.0)
	draw_set_transform(Vector2(size.x, 50), 0.0, Vector2.ONE * swell)
	draw_string(font, Vector2(-size.x, 0), str(roundi(_shown)), HORIZONTAL_ALIGNMENT_RIGHT, size.x, TypeScale.HEADING, Palette.TEXT.lerp(tint, fresh))
	draw_set_transform(Vector2.ZERO)
	if _age < GAIN_TIME:
		var alpha := clampf((GAIN_TIME - _age) / 0.5, 0.0, 1.0)
		draw_string(font, Vector2(0, 75 - 6.0 * fresh), "%+d" % _change, HORIZONTAL_ALIGNMENT_RIGHT, size.x, TypeScale.LIST, Color(tint, alpha))
