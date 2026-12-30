class_name Ambience
extends Node2D
## Mist low in the dungeon, dust in the air, and the choice of which torches shine.

## Dust wraps around in a box of this size. It fades out before the edge.
const DUST_BOX := Vector2(1500, 900)
## More than the camera can move in a frame.
const MIST_MARGIN := 100.0
## The renderer takes 16 lights on one item, and the whole floor is one item.
## This leaves room for the player's light and for torches still fading out.
const MOST_TORCHES := 12
const MOST_LIGHTS := 15
const CHOOSE_TIME := 0.2
const MOTES := 34
const MIST: Shader = preload("res://shaders/mist.gdshader")
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

@export var player: Player
@export var level: Level

var _time := 0.0
var _choose_left := 0.0
var _mist := ColorRect.new()
var _motes := Node2D.new()
## Each is [place, drift, phase]. Places wrap around the view.
var _specks: Array[Array] = []
## The mist starts out as this one's.
var _biome := Biome.of(Biome.Kind.BARROW)


func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.seamless = true
	texture.width = 256
	texture.height = 256
	var material_ := ShaderMaterial.new()
	material_.shader = MIST
	material_.set_shader_parameter(&"noise", texture)
	_mist.material = material_
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Right above the floor, under cracks, warnings and bodies.
	_mist.z_index = 1
	add_child(_mist)
	# Above everything that moves.
	_motes.z_index = 6
	_motes.draw.connect(_draw_motes)
	add_child(_motes)
	for i: int in MOTES:
		_specks.append([Vector2(_rng.randf(), _rng.randf()) * DUST_BOX, Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-10, -3)), _rng.randf() * TAU])


func _process(delta: float) -> void:
	_time += delta
	position = player.position
	if level.biome != _biome:
		_biome = level.biome
		(_mist.material as ShaderMaterial).set_shader_parameter(&"tint", _biome.mist)
		(_mist.material as ShaderMaterial).set_shader_parameter(&"strength", _biome.mist_strength)
	var seen := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(MIST_MARGIN)
	_mist.global_position = seen.position
	_mist.size = seen.size
	_choose_left -= delta
	if _choose_left <= 0.0:
		_choose_left = CHOOSE_TIME
		_choose_torches()
	(_mist.material as ShaderMaterial).set_shader_parameter(&"time", _time)
	_motes.queue_redraw()


## The nearest ones shine.
func _choose_torches() -> void:
	# Not those on walls he does not see yet.
	var nearest := level.torches.filter(func(torch: Torch) -> bool: return level.sees(torch.get_parent()))
	nearest.sort_custom(func(a: Torch, b: Torch) -> bool:
		return a.global_position.distance_squared_to(position) < b.global_position.distance_squared_to(position))
	# Those that still fade out take their place in the light too: a room that opens brings many at once.
	var room := MOST_LIGHTS - nearest.filter(func(torch: Torch) -> bool: return torch.shines()).size()
	for i: int in nearest.size():
		var torch: Torch = nearest[i]
		var chosen := i < MOST_TORCHES
		if chosen and not torch.shines() and not torch.lit:
			chosen = room > 0
			room -= 1
		torch.lit = chosen


func _draw_motes() -> void:
	for speck: Array in _specks:
		var place: Vector2 = speck[0] + (speck[1] as Vector2) * _biome.mote_drift * _time - position
		var at := place.posmodv(DUST_BOX) - DUST_BOX / 2.0
		# Brightest near the player's light.
		var near := clampf(1.0 - (at / Vector2(560, 360)).length(), 0.0, 1.0)
		var alpha := near * (0.35 + 0.25 * sin(_time * 1.3 + float(speck[2])))
		if alpha > 0.01:
			_motes.draw_rect(Rect2(at, Vector2(2, 2)), Color(_biome.mote, alpha))
