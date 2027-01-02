class_name Curse
extends Node2D
## A rune the Bone Seer lays under the player. It goes off once its circle is full.

const RADIUS := 72.0
const FUSE := 0.9

var _level: Fight
var _ground: Vector2
var _damage: float
var _name: String
var _fuse := FUSE
var _age := 0.0


static func create(level: Fight, at: Vector2, damage: float, laid_by: String, fuse := FUSE) -> Curse:
	var curse := Curse.new()
	curse._level = level
	curse._ground = at
	curse._damage = damage
	curse._name = laid_by
	curse._fuse = fuse
	curse.position = Iso.to_screen(at)
	curse.material = Iso.glow()
	curse.z_index = -1
	return curse


func _ready() -> void:
	add_child(_circle())


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age < _fuse:
		return
	queue_free()
	_level.add_effect(Burst.create(_ground, RADIUS, Seer.COLOR))
	_level.sound(&"frost", _ground)
	var player := _level.player
	if player.ground.distance_to(_ground) <= RADIUS and not player.is_dead():
		player.take_damage(_damage, true, _name)
	_level.strike_covers(_ground, RADIUS * 0.6)


## The same red as every other danger on the ground.
func _circle() -> Telegraph:
	var circle := Telegraph.create(Vector2.ZERO, RADIUS, _fuse)
	circle.z_index = 0
	return circle


func _draw() -> void:
	var turn := Transform2D(_age * 1.5, Vector2.ZERO)
	var squash := Transform2D(0.0, Iso.SQUASH, 0.0, Vector2.ZERO)
	draw_set_transform_matrix(squash * turn)
	var color := Color(Seer.COLOR, 0.35 + 0.6 * _age / _fuse)
	for i: int in 3:
		var way := Vector2.from_angle(TAU * i / 3.0) * RADIUS * 0.8
		var next := Vector2.from_angle(TAU * (i + 1) / 3.0) * RADIUS * 0.8
		draw_line(way, next, color, 3.0)
		draw_line(-way, -next, color, 3.0)
