class_name Torch
extends Node2D
## A burning torch on a wall. Its light flickers, and embers rise from it.

const FIRE := Color(1.0, 0.58, 0.22)
## In the boss's room.
const COLD_FIRE := Color(0.3, 0.95, 0.75)
## How far its light reaches past the edge of the view, with room for a leaning camera.
const REACH := Vector2(320, 260)
const FADE_TIME := 0.4
const ENERGY := 0.75
const HEIGHT := 44.0
const EMBERS := 4
const EMBER_TIME := 1.4
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()
static var _glow_texture: GradientTexture2D

## Only some torches shine at once, see Ambience.
var lit := false

var _player: Player
var _color: Color
var _time: float
## Of the light, from 0 to 1.
var _strength := 0.0
var _light := PointLight2D.new()
## Drawn at full strength in the dark.
var _flame := Node2D.new()
## The glow around the flame.
var _halo: Sprite2D
const HALO := 66.0
const HALO_STRENGTH := 0.46


## A child of its wall, so it sorts with it. `side` is -1 for the wall's left face and 1 for the right.
static func create(player: Player, side: float, color: Color) -> Torch:
	var torch := Torch.new()
	torch._player = player
	torch._color = color
	# Middle of the face, a little out from the wall.
	torch.position = Vector2(side * (DungeonMap.HALF * 0.5 + 3.0), DungeonMap.HALF * 0.25 + 3.0 - HEIGHT)
	torch._time = _rng.randf() * 100.0
	torch._light.texture = _texture()
	torch._light.color = color
	torch._light.enabled = false
	# On the floor in front of the wall.
	torch._light.position = Vector2(side * 14.0, HEIGHT * 0.6)
	torch._light.scale = Vector2(3.4, 2.2)
	torch.add_child(torch._light)
	torch._halo = Glow.halo(color, HALO, HALO_STRENGTH)
	torch._halo.position = Vector2(0, -12)
	torch.add_child(torch._halo)
	torch._flame.material = Iso.glow()
	torch._flame.draw.connect(torch._draw_flame)
	torch.add_child(torch._flame)
	torch.material = Paper.card()
	Paper.copies(torch, torch._paint)
	return torch


func _process(delta: float) -> void:
	var away := (global_position - _player.global_position).abs()
	var seen := get_viewport_rect().size / 2.0 + REACH
	visible = away.x < seen.x and away.y < seen.y
	_strength = move_toward(_strength, 1.0 if lit else 0.0, delta / FADE_TIME)
	_light.enabled = _strength > 0.0
	if not visible:
		return
	_time += delta
	_light.energy = ENERGY * _flicker() * _strength
	_halo.modulate.a = HALO_STRENGTH * _flicker()
	_flame.queue_redraw()


## Whether it gives any light, be it on its way out.
func shines() -> bool:
	return _light.enabled


func _draw() -> void:
	_paint(self)


## The handle and its cup, on itself or on one of the copies that are its paper edge. The flame is light.
func _paint(on: CanvasItem) -> void:
	on.draw_line(Vector2(0, 14), Vector2(0, 0), Color(0.36, 0.25, 0.16), 5.0)
	on.draw_rect(Rect2(-6, -3, 12, 5), Color(0.42, 0.45, 0.5))


## Around 1. Small and slow, never a flash.
func _flicker() -> float:
	return 1.0 + 0.07 * sin(_time * 7.0) + 0.05 * sin(_time * 11.3 + 1.0) + 0.04 * sin(_time * 3.1)


func _draw_flame() -> void:
	var sway := sin(_time * 5.0) * 1.6 + sin(_time * 8.7) * 1.0
	var size := _flicker()
	_flame.draw_circle(Vector2(0, -9), 17.0 * size, Color(_color, 0.16))
	for layer: Array in [[7.0, 23.0, _color], [4.5, 15.0, _color.lerp(Color(1.0, 0.95, 0.6), 0.55)], [2.2, 8.0, Color(1.0, 1.0, 0.9)]]:
		var width: float = layer[0]
		var tall: float = layer[1] * size
		_flame.draw_colored_polygon([Vector2(-width, -5), Vector2(-width * 0.6, -3), Vector2(width * 0.6, -3), Vector2(width, -5),
			Vector2(width * 0.55 + sway * 0.4, -3 - tall * 0.55), Vector2(sway, -3 - tall), Vector2(-width * 0.55 + sway * 0.4, -3 - tall * 0.5)], layer[2])
	for i: int in EMBERS:
		var age := fposmod(_time / EMBER_TIME + float(i) / EMBERS, 1.0)
		var at := Vector2(sin(_time * 1.7 + i * 2.4) * 9.0 * age + sway * 0.5, -20.0 - 46.0 * age)
		_flame.draw_rect(Rect2(at, Vector2(2, 2)), Color(_color.lightened(0.3), 0.9 * (1.0 - age)))


static func _texture() -> GradientTexture2D:
	if _glow_texture == null:
		var fade := Gradient.new()
		fade.offsets = [0.0, 0.4, 1.0]
		fade.colors = [Color.WHITE, Color(0.42, 0.42, 0.42), Color.BLACK]
		_glow_texture = GradientTexture2D.new()
		_glow_texture.gradient = fade
		_glow_texture.width = 128
		_glow_texture.height = 128
		_glow_texture.fill = GradientTexture2D.FILL_RADIAL
		_glow_texture.fill_from = Vector2(0.5, 0.5)
		_glow_texture.fill_to = Vector2(1.0, 0.5)
	return _glow_texture
