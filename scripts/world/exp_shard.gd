class_name ExpShard
extends Node2D
## What some kills leave behind instead of handing it over: a shard on the ground, pale gold from the many,
## and of another color the more it is worth. It is his when he walks to it. Near him it flies the rest
## of the way. It lies there until the map is left.

## From this far it comes to him. A longer reach on his gear reaches further.
const PULL := 90.0
const TAKE := 14.0
const START_SPEED := 120.0
const PULL_GAIN := 900.0
const COLOR := Color(1.0, 0.85, 0.4)
## By what a shard is worth. Any other worth is pale gold.
const COLORS := {Growth.RARE: Color(0.4, 0.78, 1.0), Growth.ELITE: Color(0.82, 0.5, 1.0), Growth.BOSS: Color(1.0, 0.42, 0.32)}

var ground: Vector2
var worth := 1
var _level: Level
var _pulled := false
## How many times what a shard of its worth gives: more from one of the dead who rose plain or mint.
var times := 1.0
var _speed := START_SPEED
var _age := 0.0


## `flying` shards come to him from anywhere: a boss's.
static func create(level: Level, at: Vector2, p_worth: int, flying := false, p_times := 1.0) -> ExpShard:
	var shard := ExpShard.new()
	shard.times = p_times
	shard._level = level
	shard.ground = at
	shard.worth = p_worth
	shard._pulled = flying
	shard.position = Iso.to_screen(at)
	shard.material = Iso.glow()
	var halo := Glow.halo(shard.color(), 13.0 + 2.0 * sqrt(float(p_worth)), 0.55)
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


## From wherever it lies.
func come() -> void:
	_pulled = true


func color() -> Color:
	return COLORS.get(worth, COLOR)


func take() -> void:
	Sound.play(&"pickup", -12.0, 1.5)
	var bag := _level.player.inventory
	if bag.growth.earn(bag.growth.scaled(Growth.pays(worth), bag.stat(&"shard_worth", 1.0) * times)) > 0:
		_level.leveled.emit()
	queue_free()


func _draw() -> void:
	var size := 4.0 + 1.6 * sqrt(float(worth))
	var lift := Vector2(0, -8.0 - 2.5 * sin(_age * 4.0 + ground.x))
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, size * 1.1, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([lift + Vector2(0, -size * 1.5), lift + Vector2(size, 0), lift + Vector2(0, size * 1.5), lift + Vector2(-size, 0)]), color())
	draw_colored_polygon(PackedVector2Array([lift + Vector2(0, -size * 1.5), lift + Vector2(size, 0), lift]), color().lerp(Color.WHITE, 0.8))
