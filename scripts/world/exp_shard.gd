class_name ExpShard
extends Node2D
## What a kill leaves behind instead of handing it over: a shard of pale gold on the ground. It is his
## when he walks to it. Near him it flies the rest of the way. It lies there until the map is left.

## From this far it comes to him. A longer reach on his gear reaches further.
const PULL := 90.0
const TAKE := 14.0
const START_SPEED := 120.0
const PULL_GAIN := 900.0
const COLOR := Color(1.0, 0.85, 0.4)

var ground: Vector2
var worth := 1
var _level: Level
var _pulled := false
var _speed := START_SPEED
var _age := 0.0


## `flying` shards come to him from anywhere: a boss's.
static func create(level: Level, at: Vector2, p_worth: int, flying := false) -> ExpShard:
	var shard := ExpShard.new()
	shard._level = level
	shard.ground = at
	shard.worth = p_worth
	shard._pulled = flying
	shard.position = Iso.to_screen(at)
	shard.material = Iso.glow()
	var halo := Glow.halo(COLOR, 13.0 + 2.0 * sqrt(float(p_worth)), 0.55)
	halo.position = Vector2(0, -8)
	shard.add_child(halo)
	return shard


func _process(delta: float) -> void:
	_age += delta
	var player := _level.player
	if not player.is_dead():
		var gap := ground.distance_to(player.ground)
		if gap <= maxf(PULL, player.pickup_range):
			_pulled = true
		if _pulled:
			_speed += PULL_GAIN * delta
			ground = ground.move_toward(player.ground, _speed * delta)
		if ground.distance_to(player.ground) <= TAKE:
			take()
			return
	position = Iso.to_screen(ground)
	queue_redraw()


func take() -> void:
	Sound.play(&"pickup", -12.0, 1.5)
	var bag := _level.player.inventory
	if bag.growth.earn(bag.growth.scaled(worth, bag.stat(&"shard_worth", 1.0))) > 0:
		_level.leveled.emit()
	queue_free()


func _draw() -> void:
	var size := 4.0 + 1.6 * sqrt(float(worth))
	var lift := Vector2(0, -8.0 - 2.5 * sin(_age * 4.0 + ground.x))
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, size * 1.1, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([lift + Vector2(0, -size * 1.5), lift + Vector2(size, 0), lift + Vector2(0, size * 1.5), lift + Vector2(-size, 0)]), COLOR)
	draw_colored_polygon(PackedVector2Array([lift + Vector2(0, -size * 1.5), lift + Vector2(size, 0), lift]), Color(1.0, 0.98, 0.88))
