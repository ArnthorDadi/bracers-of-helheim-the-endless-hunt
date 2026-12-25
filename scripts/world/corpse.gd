class_name Corpse
extends Node2D
## A dead enemy's body. The killing blow throws it, it lies a while, then burns away like paper.
## Looks only: nothing in the game reacts to it.

const GRAVITY := 900.0
## Enemies can die this close to a wall.
const START_GAP := 14.0
const GAP_TIME := 0.7
const BOUNCE := 0.3
const DEAD_TINT := Color(0.5, 0.52, 0.58)
## How long it lies before it burns, and how long the burning takes. A swarm's dead would else cover
## the floor and be hundreds of things to draw.
const LIE_TIME := 12.0
const BURN_TIME := 1.1
## Glowing at its edges first, then char.
const EMBER := Color(2.4, 1.15, 0.4)
const CHAR := Color(0.08, 0.07, 0.07, 0.0)
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _map: DungeonMap
var _ground: Vector2
var _velocity: Vector2
## Of the middle of the body above the ground.
var _height: float
var _rest_height: float
var _rise: float
## Kept from walls once it lies still, or the wall behind would cover it.
var _wall_gap: float
var _turn_from: float
var _turn_to: float
var _air_time: float
var _age := 0.0
var _bounced := false
var _width: float
var _tint: Color
var _body: Node2D
var _pivot := Node2D.new()
## Since it caught fire, or under 0 while it has not.
var _burning := -1.0
var _halo: Sprite2D


## Takes over `body`, whose origin is at its feet. `fling` is ground speed.
static func create(map: DungeonMap, at: Vector2, body: Node2D, fling: Vector2, tint: Color, middle := 16.0, lies_at := PI / 2.0) -> Corpse:
	var corpse := Corpse.new()
	corpse._map = map
	corpse._ground = at
	corpse.position = Iso.to_screen(at)
	corpse._velocity = fling
	corpse._tint = tint * DEAD_TINT
	corpse._take(body, middle, lies_at)
	return corpse


func _process(delta: float) -> void:
	if _burning >= 0.0:
		_burn_on(delta)
		return
	_age += delta
	# The gap grows over time, so a body next to a wall slides out instead of jumping.
	var gap := lerpf(START_GAP, _wall_gap, minf(1.0, _age / GAP_TIME))
	# Small steps, so a slow frame can't carry the body through a wall.
	_ground = _map.constrain(_ground + (_velocity * delta).limit_length(30.0), gap)
	_rise -= GRAVITY * delta
	_height += _rise * delta
	if _height <= _rest_height:
		_height = _rest_height
		_rise = 0.0 if _bounced else -_rise * BOUNCE
		_bounced = true
		_velocity *= 0.5
	var turned := minf(1.0, _age / _air_time)
	_pivot.rotation = lerpf(_turn_from, _turn_to, turned)
	_body.modulate = _body.modulate.lerp(_tint, 1.0 - exp(-8.0 * delta))
	position = Iso.to_screen(_ground)
	_pivot.position = Vector2(_pivot.position.x * exp(-8.0 * delta), -_height)
	queue_redraw()
	if _bounced and _height <= _rest_height and _velocity.length() < 8.0 and _age > 1.0:
		_settle()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, _width, Color(0, 0, 0, 0.35 * (1.0 - maxf(0.0, _burning) / BURN_TIME)))


func _take(body: Node2D, half: float, lies_at: float) -> void:
	_body = body
	# The boss can die in the middle of a leap.
	var lifted := -body.position.y
	# A draugr can die in the middle of a lunge.
	_pivot.position.x = body.position.x
	var size := absf(body.scale.y)
	var middle := half * size
	_width = 9.0 * size
	_rest_height = 6.0 * size
	# At most one cell, because the map only checks walls that close.
	_wall_gap = minf(20.0 * size, DungeonMap.SIDE)
	_height = middle + lifted
	_turn_from = body.rotation
	body.get_parent().remove_child(body)
	body.position = Vector2(0, middle)
	body.rotation = 0.0
	# White from the killing blow, then fading to the dead tint.
	body.modulate = Color(4, 4, 4)
	_pivot.add_child(body)
	_pivot.position.y = -_height
	_pivot.rotation = _turn_from
	add_child(_pivot)
	var speed := _velocity.length()
	_rise = 60.0 + speed * 0.65
	var side := signf(_velocity.x) if absf(_velocity.x) > 1.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
	var flips := 1.0 if speed > 300.0 else 0.0
	_turn_to = side * (lies_at + flips * TAU + _rng.randf_range(-0.25, 0.25))
	# Time until it lands, so the turn ends with the body lying flat.
	_air_time = (_rise + sqrt(_rise * _rise + 2.0 * GRAVITY * (_height - _rest_height))) / GRAVITY


## Under everything that still matters, and no more work per frame.
func _settle() -> void:
	z_index = -1
	_body.modulate = _tint
	var edge := _body.get_node_or_null(^"Edge") as PaperEdge
	if edge != null:
		edge.rest()
	set_process(false)
	# Not in a test that holds one in its hand.
	if is_inside_tree():
		get_tree().create_timer(LIE_TIME * _rng.randf_range(0.85, 1.15), false).timeout.connect(burn)


func is_burning() -> bool:
	return _burning >= 0.0


## Catches fire: embers at once, scraps of ash rising, and gone in BURN_TIME.
func burn() -> void:
	if is_burning():
		return
	_burning = 0.0
	_halo = Glow.halo(Color(1.0, 0.5, 0.15), _width * 3.2, 0.0)
	_halo.position = Vector2(0, -_rest_height)
	add_child(_halo)
	if get_parent() != null:
		get_parent().add_child(Ash.create(position + Vector2(0, -_rest_height), _width * 1.3, 7))
		get_parent().add_child(Scorch.create(position, _width))
	set_process(true)


func _burn_on(delta: float) -> void:
	_burning += delta
	var share := minf(1.0, _burning / BURN_TIME)
	# A third of the time to glow, the rest to char and thin out.
	var lit := minf(1.0, share * 3.0)
	var gone := clampf((share - 0.33) / 0.67, 0.0, 1.0)
	_body.modulate = _tint.lerp(EMBER, lit).lerp(CHAR, gone)
	_pivot.scale = Vector2.ONE * (1.0 - 0.18 * gone)
	_halo.modulate.a = 0.5 * sin(share * PI)
	queue_redraw()
	if share >= 1.0:
		queue_free()
