class_name LastLight
extends Node2D
## A dying boss: light breaks out of the body, then it bursts.

## Until the burst. The boss's loot comes out with it.
const GATHER := 0.55
const FADE := 0.5
const RAYS := 9
const HEIGHT := 60.0
const GOLD := Color(1.0, 0.82, 0.45)
const BITS: Array[Color] = [Color(1.0, 0.85, 0.4), Color(1.0, 0.95, 0.75), Color(0.86, 0.84, 0.74)]

var _level: Level
var _ground: Vector2
var _age := 0.0
var _burst := false


static func create(level: Level, at: Vector2) -> LastLight:
	var light := LastLight.new()
	light._level = level
	light._ground = at
	light.position = Iso.to_screen(at)
	light.material = Iso.glow()
	return light


func _process(delta: float) -> void:
	_age += delta
	if not _burst and _age >= GATHER:
		_burst_out()
	if _age >= GATHER + FADE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var grown := minf(1.0, _age / GATHER)
	var left := 1.0 - clampf((_age - GATHER) / FADE, 0.0, 1.0)
	draw_set_transform(Vector2(0, -HEIGHT * 0.5))
	for i: int in RAYS:
		# One ray after the other breaks out.
		var length := clampf(grown * 1.6 - 0.6 * i / RAYS, 0.0, 1.0) * (130.0 + 60.0 * (i * 5 % 7) / 7.0)
		if length <= 0.0:
			continue
		var angle := TAU * (i * 4 % RAYS) / RAYS + _age * 0.7
		var bright := Color(GOLD, 0.55 * left)
		var clear := Color(GOLD, 0.0)
		draw_polygon([Vector2.ZERO, Vector2.from_angle(angle - 0.09) * length, Vector2.from_angle(angle + 0.09) * length], [bright, clear, clear])
	draw_circle(Vector2.ZERO, 26.0 * grown * left, Color(1.0, 0.95, 0.8, 0.8 * left))


func _burst_out() -> void:
	_burst = true
	_level.add_effect(Burst.create(_ground, 240.0, GOLD))
	_level.add_effect(Shards.create(_ground, 40, BITS, Vector2.ZERO, HEIGHT))
	_level.player.camera.shake(10.0)
	Sound.play(&"boss_fall")
