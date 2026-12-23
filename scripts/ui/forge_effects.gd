class_name ForgeEffects
extends Control
## Flashes and sparks drawn over the bracer screen. Clicks go through it.

const FLASH_TIME := 0.4
const FLOW_TIME := 0.35
const GLOW_TIME := 0.7
const GLOW := Color(1.0, 0.8, 0.35)
const SPARKS := 10
## Its own dice, so looks never change what the forge rolls.
static var _rng := RandomNumberGenerator.new()

## Each is [middle, size, color, age, spark ends].
var _flashes: Array[Array] = []
## Each is [from, to, age]. The age starts below 0 for one that waits.
var _flows: Array[Array] = []
## Each is [place, age].
var _glows: Array[Array] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over runes that are dropping in.
	z_index = 2


## A ring and sparks around something of this size.
func flash(middle: Vector2, side: float, color: Color) -> void:
	var ends: PackedVector2Array = []
	for i: int in SPARKS:
		ends.append(Vector2.from_angle(TAU * (i + _rng.randf_range(-0.35, 0.35)) / SPARKS) * side * _rng.randf_range(0.85, 1.35))
	_flashes.append([middle, side, color, 0.0, ends])


## Light that runs along a link, after `wait` seconds. One at a time for each link.
func flow(from: Vector2, to: Vector2, wait: float) -> void:
	if _flows.any(func(one: Array) -> bool: return one[0] == from and one[1] == to and one[2] < 0.0):
		return
	_flows.append([from, to, -wait])


## A golden light over changed text, fading to the right.
func glow(place: Rect2) -> void:
	_glows.append([place, 0.0])


func clear() -> void:
	_flashes.clear()
	_glows.clear()
	_flows.clear()
	queue_redraw()


func is_idle() -> bool:
	return _flashes.is_empty() and _flows.is_empty() and _glows.is_empty()


func _process(delta: float) -> void:
	if is_idle():
		return
	for flash_: Array in _flashes:
		flash_[3] += delta
	for flow_: Array in _flows:
		flow_[2] += delta
	for glow_: Array in _glows:
		glow_[1] += delta
	_glows = _glows.filter(func(one: Array) -> bool: return one[1] < GLOW_TIME)
	_flashes = _flashes.filter(func(one: Array) -> bool: return one[3] < FLASH_TIME)
	_flows = _flows.filter(func(one: Array) -> bool: return one[2] < FLOW_TIME)
	queue_redraw()


func _draw() -> void:
	for one: Array in _glows:
		_draw_glow(one[0], one[1] / GLOW_TIME)
	for one: Array in _flashes:
		_draw_flash(one[0], one[1], one[2], one[3] / FLASH_TIME, one[4])
	for one: Array in _flows:
		if one[2] >= 0.0:
			_draw_flow(one[0], one[1], one[2] / FLOW_TIME)


func _draw_flash(middle: Vector2, side: float, color: Color, progress: float, ends: PackedVector2Array) -> void:
	var left := 1.0 - progress
	var out := 1.0 - left * left
	draw_circle(middle, side * 0.55, Color(color.lightened(0.6), 0.55 * maxf(0.0, 1.0 - progress * 3.0)))
	draw_arc(middle, side * (0.55 + 0.45 * out), 0.0, TAU, 40, Color(color, left), 1.0 + 4.0 * left)
	for end: Vector2 in ends:
		draw_line(middle + end * lerpf(0.5, 0.95, out), middle + end * lerpf(0.55, 1.0, out) * (1.0 + 0.12 * left), Color(color.lightened(0.4), left), 3.0)


func _draw_glow(place: Rect2, progress: float) -> void:
	var bright := Color(GLOW, 0.5 * (1.0 - progress) * (1.0 - progress))
	var clear := Color(GLOW, 0.0)
	draw_polygon([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)], [bright, clear, clear, bright])


func _draw_flow(from: Vector2, to: Vector2, progress: float) -> void:
	var head := from.lerp(to, minf(1.0, progress * 1.5))
	var tail := from.lerp(to, maxf(0.0, progress * 1.5 - 0.5))
	draw_line(tail, head, Color(1.0, 0.97, 0.8, 1.0 - progress * 0.6), 10.0)
	draw_circle(head, 11.0, Color(1.0, 0.95, 0.7, 1.0 - progress))
