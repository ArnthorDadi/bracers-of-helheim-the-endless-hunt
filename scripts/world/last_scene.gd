class_name LastScene
extends Node2D
## What a bare run ends in, lost or won: he and whoever comes for him stand out in colour over a world that has lost
## its own. Looks only, and in real seconds: the fight around it goes on in slow motion.

const DRAINED: Shader = preload("res://shaders/drained.gdshader")
## Over everything in the world, the names and numbers too.
const OVER := 30
## Who stands closer than this on the ground is thrown back.
const CLEAR := 82.0
const BEFORE := 230.0
const SHOVE := 460.0

## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _player: Player
var _body: VikingBody
var _age := 0.0
## How many of the moments have been heard and felt.
var _told := 0
var _sheet := ColorRect.new()
var _paint := ShaderMaterial.new()
## What is drawn behind him, the light on the floor under that, and what is drawn in front of him.
var _behind := Node2D.new()
var _light: Sprite2D
var _before := Node2D.new()


func _begin(player: Player, body: VikingBody, light: Color, wide: float) -> void:
	_player = player
	_body = body
	_light = Glow.halo(light, wide, 0.0)
	position = Iso.to_screen(player.ground)
	# Drawn around him at the size his pieces were cut for.
	scale = Vector2.ONE * Player.TALL
	z_index = OVER
	player.z_index = OVER + 2
	# His shadow goes: he does not stay on this floor.
	player.self_modulate.a = 0.0


## How much closer the view comes for him to fill as much of it as `closer` would show of him at full size.
static func near(closer: float) -> float:
	return (1.0 + closer) / Player.TALL - 1.0


## Real seconds until the words come.
func lasts() -> float:
	return 0.0


## Straight to the end, unheard: he has seen it before.
func finish() -> void:
	_told = 100
	_age = maxf(_age, lasts())
	_pose()


func is_done() -> bool:
	return _age >= lasts()


func _ready() -> void:
	# What is under the sheet must be copied after all of it is drawn.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	_paint.shader = DRAINED
	_sheet.material = _paint
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.position = Vector2(-3800, -3800)
	_sheet.size = Vector2(7600, 7600)
	add_child(_sheet)
	# The light falls on the floor and the dead around him, not on what comes for him.
	_light.z_index = 1
	_light.position = Vector2(0, -26)
	add_child(_light)
	_behind.z_index = 1
	_behind.material = Iso.glow()
	_behind.draw.connect(_draw_behind)
	add_child(_behind)
	_before.z_index = 3
	_before.material = Iso.glow()
	_before.draw.connect(_draw_before)
	add_child(_before)
	_pose()


func _process(_delta: float) -> void:
	# A new run has begun.
	if not _player.is_dead() and not _player.won:
		queue_free()
		return
	_age += _player.level.hit_stop.real_delta
	_tell()
	if _is_clearing():
		_clear(_player.level.hit_stop.real_delta)
	_pose()


## What is heard and felt, each once.
func _tell() -> void:
	pass


func _is_clearing() -> bool:
	return false


func _draw_behind() -> void:
	pass


func _draw_before() -> void:
	pass


## Everything as it is at this age.
func _pose() -> void:
	if is_inside_tree():
		var screen := get_viewport_rect().size
		_paint.set_shader_parameter(&"middle", get_global_transform_with_canvas().origin / screen)
		_paint.set_shader_parameter(&"wide", screen.x / screen.y)
	_behind.queue_redraw()
	_before.queue_redraw()


## The dead are thrown back from him, and none walks up to him while it lasts. One who stands before him goes to the
## side: he would hide what happens.
func _clear(delta: float) -> void:
	var level := _player.level
	for enemy: Draugr in level.enemies:
		var away := enemy.ground - _player.ground
		var way := away.normalized() if away.length() > 1.0 else Vector2.DOWN
		if away.y > -10.0 and away.y < BEFORE and absf(away.x) < CLEAR + enemy.radius:
			way = Vector2(1.0 if away.x >= 0.0 else -1.0, 0.25).normalized()
		elif away.length() >= CLEAR + enemy.radius:
			continue
		enemy.ground = level.map.constrain(enemy.ground + way * SHOVE * delta, enemy.radius)


func _over(effect: Node2D) -> Node2D:
	effect.z_index = OVER + 3
	return effect
