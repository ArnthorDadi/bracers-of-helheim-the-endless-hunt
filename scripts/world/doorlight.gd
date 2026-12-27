class_name Doorlight
extends Node2D
## A light on the floor of a way, in the color of what lies behind it: red before the boss, and before a side room
## that of what it holds. He knows what a door is worth before he goes through it.

const TALL := 62.0

var ground: Vector2
## Goes out when this says there is nothing behind the door any more.
var _holds: Callable
var _color: Color
## Along the threshold, on the ground.
var _across: Vector2
var _age := 0.0
var _left := 1.0
var _halo: Sprite2D


## `across` reaches from the middle of the way to its wall.
static func create(at: Vector2, across: Vector2, color: Color, holds: Callable) -> Doorlight:
	var light := Doorlight.new()
	light.ground = at
	light.position = Iso.to_screen(at)
	light._across = across
	light._color = color
	light._holds = holds
	light.material = Iso.glow()
	light._halo = Glow.halo(color, across.length() * 1.5, 0.45)
	light.add_child(light._halo)
	return light


func color() -> Color:
	return _color


func is_lit() -> bool:
	return _holds.call()


func _process(delta: float) -> void:
	_age += delta
	_left = move_toward(_left, 1.0 if is_lit() else 0.0, delta)
	visible = _left > 0.0
	_halo.modulate.a = _left * (0.4 + 0.08 * sin(_age * 2.0))
	queue_redraw()


func _draw() -> void:
	var from := Iso.to_screen(-_across)
	var to := Iso.to_screen(_across)
	draw_line(from, to, Color(_color, 0.3 * _left), 12.0)
	draw_line(from, to, Color(_color.lerp(Color.WHITE, 0.4), 0.75 * _left), 2.5)
	# Flames at both ends, and sparks that rise from the line between them.
	for end: Vector2 in [from * 0.94, to * 0.94]:
		var lick := 1.0 + 0.12 * sin(_age * 7.0 + end.x)
		draw_colored_polygon([end + Vector2(-9, 2), end + Vector2(-6, -TALL * 0.45), end + Vector2(sin(_age * 5.0) * 3.0, -TALL * lick), end + Vector2(6, -TALL * 0.45), end + Vector2(9, 2)], Color(_color, 0.5 * _left))
		draw_colored_polygon([end + Vector2(-4, 1), end + Vector2(0, -TALL * 0.55 * lick), end + Vector2(4, 1)], Color(_color.lerp(Color.WHITE, 0.6), 0.85 * _left))
	for i: int in 7:
		var share := fposmod(_age * 0.45 + i * 0.37, 1.0)
		draw_circle(from.lerp(to, (i + 0.5) / 7.0) - Vector2(0, 46.0 * share), 2.4 * (1.0 - share) + 0.5, Color(_color, 0.8 * _left * (1.0 - share)))
