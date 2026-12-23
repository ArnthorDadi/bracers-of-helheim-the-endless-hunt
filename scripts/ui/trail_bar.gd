class_name TrailBar
extends RefCounted
## A health bar where lost health stays pale for a moment, then drains away.

const HOLD := 0.35
## Share of the bar per second.
const DRAIN := 0.7
const SHAKE_TIME := 0.25
## Share of the bar that counts as a real hit. Burn takes less than this each frame.
const HIT := 0.04

var _maximum := 0.0
var _share := 1.0
var _trail := 1.0
var _hold_left := 0.0
var _shake_left := 0.0


func update(health: float, maximum: float, delta: float) -> void:
	var share := maxf(0.0, health) / maximum
	if maximum != _maximum:
		# Another bracer or another boss, not a hit.
		_maximum = maximum
		_share = share
		_trail = share
	if _share - share > HIT:
		_hold_left = HOLD
		_shake_left = SHAKE_TIME
	elif share < _share and _trail <= _share:
		_hold_left = HOLD
	_share = share
	_hold_left -= delta
	_shake_left = maxf(0.0, _shake_left - delta)
	if _hold_left <= 0.0:
		_trail -= DRAIN * delta
	_trail = maxf(_trail, share)


## `filled` below 1 cuts the bar short, for one that fills up when it appears.
## Returns where the bar was drawn, so text can move with it.
func draw(canvas: CanvasItem, bar: Rect2, fill: Color, frame: Color, filled: float = 1.0) -> Rect2:
	bar.position.x += sin(_shake_left * 70.0) * 5.0 * _shake_left / SHAKE_TIME * Settings.screen_effects
	canvas.draw_rect(bar, Color(0, 0, 0, 0.75))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(_trail, filled), bar.size.y)), Color(1.0, 0.82, 0.7))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(_share, filled), bar.size.y)), fill)
	canvas.draw_rect(bar, frame, false, 2.0)
	return bar
