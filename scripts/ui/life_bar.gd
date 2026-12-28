class_name LifeBar
extends RefCounted
## The player's health in the corner. A hit makes it shake, flash and swell. The bar slides down,
## and what was lost stays for a moment as a pale chunk. Healing sparkles at the edge.

## How fast the bar follows the real health, and the chunk follows the bar.
const DRAIN := 10.0
const CHUNK_WAIT := 0.4
const CHUNK_DRAIN := 7.0
const CHUNK := Color("fff0e0")
const SHAKE := 4.0
const SHAKE_TIME := 0.15
const FLASH_FADE := 9.0
const PUNCH := 0.3
const STIFFNESS := 420.0
const DAMPING := 20.0
## Longest step the spring stays steady with.
const SPRING_STEP := 1.0 / 60.0
const NUMBER_TIME := 0.8
const NUMBER_SPEED := -55.0
const SPARK_TIME := 0.5
## Share of the bar healed for each sparkle.
const SPARK_EVERY := 0.015
## He must have been this low for "Full!" to mean something.
const FULL_FROM := 0.6
const PARTS := 5
const COLORS: Array[Array] = [[0.1, Color("e0483c")], [0.35, Color("f09a3e")], [0.6, Color("d0c94c")], [0.75, Color("5fd36b")]]

## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _health := 0.0
var _maximum := 0.0
## What the bar and the chunk show, as shares.
var _shown := 1.0
var _chunk := 1.0
var _chunk_wait := 0.0
var _shake_left := 0.0
var _flash := 0.0
var _swell := 0.0
var _swell_speed := 0.0
var _healed := 0.0
var _was_low := false
## Each is [text, color, share of the bar, age].
var _numbers: Array[Array] = []
## Each is [offset from the edge, speed, share of the bar, age].
var _sparks: Array[Array] = []


## Red when almost dead, then orange and yellow, and green from three quarters up.
static func color_at(share: float) -> Color:
	for i: int in range(1, COLORS.size()):
		if share < COLORS[i][0]:
			return (COLORS[i - 1][1] as Color).lerp(COLORS[i][1], clampf(inverse_lerp(COLORS[i - 1][0], COLORS[i][0], share), 0.0, 1.0))
	return COLORS[-1][1]


func update(health: float, maximum: float, delta: float) -> void:
	health = maxf(0.0, health)
	var share := health / maximum
	if maximum != _maximum:
		# Other gear, not a hit.
		_maximum = maximum
		_shown = share
		_chunk = share
	elif health < _health:
		_hit(_health - health)
	elif health > _health:
		_heal((health - _health) / maximum, share)
	_health = health
	_was_low = _was_low or share < FULL_FROM
	_shown = lerpf(_shown, share, 1.0 - exp(-DRAIN * delta))
	_chunk_wait -= delta
	if _chunk_wait <= 0.0:
		_chunk = lerpf(_chunk, _shown, 1.0 - exp(-CHUNK_DRAIN * delta))
	_chunk = maxf(_chunk, _shown)
	_shake_left = maxf(0.0, _shake_left - delta)
	_flash = maxf(0.0, _flash - FLASH_FADE * delta)
	var sprung := spring(_swell, _swell_speed, delta)
	_swell = sprung.x
	_swell_speed = sprung.y
	for one: Array in _numbers + _sparks:
		one[3] += delta
	_numbers = _numbers.filter(func(one: Array) -> bool: return one[3] < NUMBER_TIME)
	_sparks = _sparks.filter(func(one: Array) -> bool: return one[3] < SPARK_TIME)


func draw(canvas: CanvasItem, bar: Rect2) -> void:
	var color := color_at(_health / _maximum)
	var font := ThemeDB.fallback_font
	if _shake_left > 0.0:
		bar.position += jolt() * SHAKE * Settings.screen_effects
	_write(canvas, "HP", bar.position + Vector2(1, -8), TypeScale.SMALL, Palette.QUIET)
	var count := "%d / %d" % [ceili(_health), int(_maximum)]
	var width := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LIST).x
	_write(canvas, count, bar.position + Vector2(bar.size.x - width - 1, -8), TypeScale.LIST, Palette.TEXT if color == COLORS[-1][1] else color.lightened(0.2))
	bar = bar.grow_side(SIDE_TOP, bar.size.y * _swell / 2.0).grow_side(SIDE_BOTTOM, bar.size.y * _swell / 2.0)
	canvas.draw_rect(bar, Color(Palette.DARK, 0.85))
	var inner := bar.grow(-2.0)
	canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * _chunk, inner.size.y)), CHUNK)
	var filled := Rect2(inner.position, Vector2(inner.size.x * _shown, inner.size.y))
	canvas.draw_rect(filled, color)
	canvas.draw_rect(Rect2(filled.position, Vector2(filled.size.x, filled.size.y * 0.3)), Color(1, 1, 1, 0.18))
	for i: int in range(1, PARTS):
		var x := inner.position.x + inner.size.x * i / PARTS
		canvas.draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0, 0, 0, 0.25), 1.0)
	canvas.draw_rect(filled, Color(1, 1, 1, _flash))
	canvas.draw_rect(bar, Palette.IDLE, false, 2.0)
	for one: Array in _sparks:
		var at: Vector2 = Vector2(inner.position.x + inner.size.x * one[2], inner.get_center().y) + one[0] + one[1] * one[3]
		canvas.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.85, 1.0, 0.8, 1.0 - one[3] / SPARK_TIME))
	for one: Array in _numbers:
		var fade := 1.0 - pow(one[3] / NUMBER_TIME, 2.0)
		_write(canvas, one[0], Vector2(inner.position.x + inner.size.x * one[2] - 12, bar.position.y - 26 + NUMBER_SPEED * one[3]), TypeScale.LIST, Color(one[1], fade))


func _hit(lost: float) -> void:
	# From the end of the chunk, so quick hits add up to one.
	_chunk_wait = CHUNK_WAIT
	_shake_left = SHAKE_TIME
	_flash = 1.0
	_swell = PUNCH * Settings.screen_effects
	_swell_speed = 0.0
	if Settings.damage_numbers:
		_numbers.append(["-%d" % roundi(lost), COLORS[0][1].lightened(0.2), _health / _maximum - lost / _maximum, 0.0])


func _heal(gained: float, share: float) -> void:
	_healed += gained
	while _healed >= SPARK_EVERY:
		_healed -= SPARK_EVERY
		_sparks.append([Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-9, 9)), Vector2(_rng.randf_range(5, 45), _rng.randf_range(-45, 10)), share, 0.0])
	if share >= 1.0 and _was_low:
		_was_low = false
		_numbers.append(["Full!", COLORS[-1][1], 0.9, 0.0])


## A swelling and its speed, this much later: it springs back and settles.
static func spring(swell: float, speed: float, delta: float) -> Vector2:
	while delta > 0.0:
		var step := minf(delta, SPRING_STEP)
		delta -= step
		speed += (-swell * STIFFNESS - speed * DAMPING) * step
		swell += speed * step
	return Vector2(swell, speed)


## Where a bar that shakes stands this frame, from -1 to 1 each way.
static func jolt() -> Vector2:
	return Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1))


func _write(canvas: CanvasItem, text: String, at: Vector2, size: int, color: Color) -> void:
	canvas.draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(Palette.DARK, Palette.OUTLINE_ALPHA * color.a))
	canvas.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
