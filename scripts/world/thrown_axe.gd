class_name ThrownAxe
extends Node2D
## The Jarl's axe. It flies out along the lane he showed, hangs in the air while it shows the
## way back, then returns to him. It can hit once each way, and never someone who is dodging.

const TEXTURE: Texture2D = preload("res://assets/sprites/jarl_axe.png")
const SPEED := 560.0
const RADIUS := 42.0
const HANG_TIME := 0.55
const CATCH_RANGE := 30.0
const SPIN := 15.0
## Drawn above the ground, at the height of his hands.
const LIFT := Vector2(0, -44)
const SIZE := 0.66
const GHOSTS := 4
## Turned between two of the shapes that follow it.
const GHOST_TURN := 0.35

var _level: Fight
var _thrower: Jarl
var _ground: Vector2
var _target: Vector2
var _damage: float
var _hang_left := HANG_TIME
var _returning := false
var _has_hit := false
var _turned := 0.0
var _whoosh_left := 0.0
## Shows the way back.
var _lane: Lane


static func create(level: Fight, thrower: Jarl, target: Vector2, damage: float) -> ThrownAxe:
	var axe := ThrownAxe.new()
	axe._level = level
	axe._thrower = thrower
	axe._ground = thrower.ground
	axe._target = target
	axe._damage = damage
	axe.position = Iso.to_screen(axe._ground)
	axe.material = Iso.glow()
	axe.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return axe


func _process(delta: float) -> void:
	_turned += SPIN * delta
	_whoosh_left -= delta
	if _whoosh_left <= 0.0:
		_whoosh_left = TAU / SPIN
		_level.sound(&"axe_spin", _ground)
	queue_redraw()
	if _returning:
		_target = _thrower.ground
	var from := _ground
	_ground = _ground.move_toward(_target, SPEED * delta)
	position = Iso.to_screen(_ground)
	_cut(from)
	if _returning:
		if _ground.distance_to(_target) <= CATCH_RANGE:
			_thrower.catch_axe()
			queue_free()
	elif _ground == _target:
		if _hang_left == HANG_TIME:
			_level.strike_covers(_ground, 14.0)
			_lane = Lane.create(_ground, _thrower.ground, RADIUS, HANG_TIME)
			_level.add_effect(_lane)
		_hang_left -= delta
		if _hang_left <= 0.0:
			_returning = true
			_has_hit = false


## The Jarl is dead, so it goes nowhere.
func vanish() -> void:
	if is_instance_valid(_lane):
		_lane.queue_free()
	queue_free()


## The whole step counts, so a slow frame can't carry it through him.
func _cut(from: Vector2) -> void:
	var player := _level.player
	var closest := Geometry2D.get_closest_point_to_segment(player.ground, from, _ground)
	if _has_hit or closest.distance_to(player.ground) > RADIUS or player.is_dodging() or player.is_dead():
		return
	_has_hit = true
	player.take_damage(_damage, true, _thrower.spoken_name())


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, RADIUS, Color(0, 0, 0, 0.4))
	for i: int in range(GHOSTS, -1, -1):
		draw_set_transform(LIFT, _turned - i * GHOST_TURN, Vector2(SIZE, SIZE))
		var color := Color.WHITE if i == 0 else Color(1.0, 0.55, 0.35, 0.3 * (1.0 - float(i) / (GHOSTS + 1)))
		draw_texture(TEXTURE, -TEXTURE.get_size() / 2.0, color)
