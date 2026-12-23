class_name Blast
extends Node2D
## Goes off after a warning. It hurts the player and every enemy inside.

const COLOR := Color(0.75, 1.0, 0.3)

var _level: Level
var _ground: Vector2
var _radius: float
## To the player and to enemies.
var _damage: float
var _enemy_damage: float
var _name: String
var _fuse: float
var _warning: Telegraph
## Dies in the blast, if he still lives.
var _source: Bloated
## What is left of him once he is killed. It lies there and swells until it bursts.
var _body: Node2D
var _body_scale: Vector2
var _body_left: float
var _color := COLOR
var _gore: Array[Color] = Bloated.GORE


static func create(source: Bloated, fuse: float) -> Blast:
	var blast := create_at(source.level, source.ground, Bloated.BLAST_RADIUS, source.damage, source.blast_damage, source.spoken_name(), fuse)
	blast._source = source
	return blast


## A blast that belongs to no living enemy.
static func create_at(level: Level, ground: Vector2, radius: float, damage: float, enemy_damage: float, name: String, fuse: float, color := COLOR, gore: Array[Color] = Bloated.GORE) -> Blast:
	var blast := Blast.new()
	blast._level = level
	blast._ground = ground
	blast._radius = radius
	blast._damage = damage
	blast._enemy_damage = enemy_damage
	blast._name = name
	blast._fuse = fuse
	blast._color = color
	blast._gore = gore
	blast.position = Iso.to_screen(ground)
	blast._warning = Telegraph.create(ground, radius, fuse)
	return blast


func _ready() -> void:
	_level.add_effect(_warning)


func _process(delta: float) -> void:
	_fuse -= delta
	if _body != null:
		var swollen := 1.0 - maxf(0.0, _fuse) / _body_left
		_body.scale = _body_scale * (1.0 + 0.35 * swollen + 0.06 * sin(swollen * swollen * 40.0))
		# He lies on his side, with his middle in the middle of the circle.
		_body.position = Vector2(-16.0 * _body.scale.y * signf(_body.scale.x), -6.0)
		_body.modulate = Color.WHITE.lerp(Color(1.7, 2.1, 0.8), swollen)
	if _fuse <= 0.0:
		_go_off()
		queue_free()


func take_body(body: Node2D) -> void:
	_body = body
	_body.rotation = PI / 2.0 * signf(_body.scale.x)
	_body_scale = _body.scale
	_body_left = maxf(0.01, _fuse)
	_body.get_parent().remove_child(_body)
	add_child(_body)


func cancel() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	queue_free()


func _go_off() -> void:
	_level.sound(&"bloat_burst", _ground)
	_level.add_effect(Burst.create(_ground, _radius, _color))
	_level.add_effect(Shards.create(_ground, 24, _gore, Vector2.ZERO, 30.0))
	GroundCrack.smash(_level, _ground, _radius * 0.7, _color)
	_level.player.camera.shake(5.0)
	var player := _level.player
	if player.ground.distance_to(_ground) <= _radius and not player.is_dodging() and not player.is_dead():
		player.take_damage(_damage, true, _name)
	if is_instance_valid(_source) and _source.health > 0.0:
		_source.burst()
	for enemy: Draugr in _level.enemies_within(_ground, _radius):
		var away := _ground.direction_to(enemy.ground)
		enemy.take_hit({&"physical": _enemy_damage}, away * 260.0)
