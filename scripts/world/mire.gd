class_name Mire
extends Node2D
## A patch of mud on the floor. Whoever walks in it walks slower, he and the dead alike: a place to lead
## them through, and a place not to be caught in. A dodge crosses it at full speed.

## The share of his speed anyone keeps in it.
const SLOW := 0.55
## How far it reaches from its middle, on the ground.
const REACH := 105.0
const MUD := Color(0.17, 0.115, 0.07, 0.9)
const WET := Color(0.3, 0.22, 0.14, 0.75)
const RIM := Color(0.08, 0.055, 0.035, 0.9)
const POINTS := 22
const POOLS := 4

var ground := Vector2.ZERO
var reach := REACH
var _edge: PackedFloat32Array = []
var _pools: Array[Vector3] = []


## `dice_seed` shapes its edge and pools: looks only.
static func create(at: Vector2, dice_seed: int, p_reach := REACH) -> Mire:
	var mire := Mire.new()
	mire.ground = at
	mire.reach = p_reach
	mire.position = Iso.to_screen(at)
	# On the floor, under bodies and attack warnings.
	mire.z_index = -3
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
	for i: int in POINTS:
		mire._edge.append(dice.randf_range(0.86, 1.08))
	for i: int in POOLS:
		var way := Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.1, 0.55) * p_reach
		mire._pools.append(Vector3(way.x, way.y, dice.randf_range(0.14, 0.26) * p_reach))
	return mire


func holds(at: Vector2) -> bool:
	return ground.distance_squared_to(at) <= reach * reach


func _ring(scale_by: float, middle := Vector2.ZERO, size := -1.0) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in POINTS:
		var far := (reach * _edge[i] if size < 0.0 else size) * scale_by
		points.append(Iso.to_screen(middle + Vector2.from_angle(TAU * i / POINTS) * far))
	return points


func _draw() -> void:
	draw_colored_polygon(_ring(1.06), RIM)
	draw_colored_polygon(_ring(1.0), MUD)
	for pool: Vector3 in _pools:
		draw_colored_polygon(_ring(1.0, Vector2(pool.x, pool.y), pool.z), WET)
