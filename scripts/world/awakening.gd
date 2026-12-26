class_name Awakening
extends Node2D
## The bracer wakes on his arm: the plate cracks in lines of light, a pillar stands over him, and it bursts.
## In real seconds: time runs slow around it (Main._wake_bracer), and it must not crawl with the rest.

## Until the burst.
const CRACK := 0.5
const FADE := 0.7
const CRACKS := 9
const HEIGHT := 34.0
const PILLAR := 300.0
const COLOR := Color(0.55, 0.85, 1.0)
const BITS: Array[Color] = [Color(0.55, 0.85, 1.0), Color(0.85, 0.96, 1.0), Color(0.45, 0.5, 0.58)]

var _level: Level
var _age := 0.0
var _burst := false
## How long until the burst, and how large it all is: a socket that opens later is the same light, smaller.
var _crack := CRACK
var _size := 1.0


## `small` for a socket that opens for a new support: quicker and smaller than the waking itself.
static func create(level: Level, small := false) -> Awakening:
	var waking := Awakening.new()
	waking._level = level
	waking.material = Iso.glow()
	if small:
		waking._crack = CRACK * 0.6
		waking._size = 0.6
	return waking


func _process(_delta: float) -> void:
	_age += _level.hit_stop.real_delta
	# It is on his arm, and he may walk.
	position = Iso.to_screen(_level.player.ground)
	if not _burst and _age >= _crack:
		_burst = true
		_level.add_effect(Burst.create(_level.player.ground, 210.0 * _size, COLOR))
		_level.add_effect(Burst.create(_level.player.ground, 120.0 * _size, Color.WHITE))
		_level.add_effect(Shards.create(_level.player.ground, roundi(26 * _size), BITS, Vector2.ZERO, HEIGHT))
		_level.player.camera.shake(9.0 * _size)
	if _age >= _crack + FADE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var grown := minf(1.0, _age / _crack)
	var left := 1.0 - clampf((_age - _crack) / FADE, 0.0, 1.0)
	# The pillar: thin while it cracks, wide at the burst, then gone.
	var wide := lerpf(4.0, 44.0, grown * grown) * left * _size
	var top := -PILLAR * grown * _size
	var bright := Color(COLOR, 0.6 * left)
	var clear := Color(COLOR, 0.0)
	# A sliver has no area to fill.
	if wide >= 1.0 and top <= -1.0:
		draw_polygon([Vector2(-wide, 0.0), Vector2(wide, 0.0), Vector2(wide * 0.4, top), Vector2(-wide * 0.4, top)], [bright, bright, clear, clear])
		draw_polygon([Vector2(-wide * 0.3, 0.0), Vector2(wide * 0.3, 0.0), Vector2(wide * 0.12, top), Vector2(-wide * 0.12, top)], [Color(1, 1, 1, 0.7 * left), Color(1, 1, 1, 0.7 * left), clear, clear])
	# A ring on the ground closes in on him while it cracks.
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	if grown < 1.0:
		draw_arc(Vector2.ZERO, lerpf(190.0 * _size, 26.0, grown), 0.0, TAU, 48, Color(COLOR, 0.75 * grown), 3.0)
	draw_set_transform(Vector2(0.0, -HEIGHT))
	for i: int in CRACKS:
		# One crack after the other runs out from the plate, each with a kink in it.
		var length := clampf(grown * 1.7 - 0.7 * i / CRACKS, 0.0, 1.0) * (64.0 + 44.0 * (i * 3 % 5) / 5.0) * _size
		if length <= 0.0:
			continue
		var angle := TAU * (i * 4 % CRACKS) / CRACKS + 0.4
		var knee := Vector2.from_angle(angle) * length * 0.55
		var tip := knee + Vector2.from_angle(angle + (0.6 if i % 2 == 0 else -0.6)) * length * 0.45
		draw_polyline([Vector2.ZERO, knee, tip], Color(COLOR, 0.45 * left), 7.0)
		draw_polyline([Vector2.ZERO, knee, tip], Color(1.0, 1.0, 1.0, 0.9 * left), 2.5)
	draw_circle(Vector2.ZERO, 22.0 * grown * left, Color(0.9, 0.97, 1.0, 0.85 * left))
