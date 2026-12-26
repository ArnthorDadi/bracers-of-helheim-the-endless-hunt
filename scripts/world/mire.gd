class_name Mire
extends Node2D
## A patch of mud or water on the floor. Whoever walks in it walks slower, he and the dead alike: a place to lead
## them through, and a place not to be caught in. A dodge crosses it at full speed.

## Mud lies in barrows and forges and holds hard. Meltwater lies in the ice caves: wider, and holds less.
enum Kind { MUD, WATER }

## The share of his speed anyone keeps in mud, and in water.
const SLOW := 0.55
const WADE := 0.75
## How much wider a pool of water is than a patch of mud.
const WATER_WIDE := 1.35
const WATER := Color(0.04, 0.11, 0.2, 0.82)
const WATER_LIGHT := Color(0.3, 0.55, 0.72, 0.45)
const WATER_RIM := Color(0.8, 0.93, 1.0, 0.75)
## How far it reaches from its middle, on the ground.
const REACH := 105.0
const MUD := Color(0.17, 0.115, 0.07, 0.9)
const WET := Color(0.3, 0.22, 0.14, 0.75)
const RIM := Color(0.08, 0.055, 0.035, 0.9)
const POINTS := 22
const POOLS := 4

var kind := Kind.MUD
var ground := Vector2.ZERO
var reach := REACH
var _edge: PackedFloat32Array = []
var _pools: Array[Vector3] = []


## `dice_seed` shapes its edge and pools: looks only.
static func create(at: Vector2, dice_seed: int, p_reach := REACH, p_kind := Kind.MUD) -> Mire:
	var mire := Mire.new()
	mire.kind = p_kind
	if p_kind == Kind.WATER:
		p_reach *= WATER_WIDE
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


## What lies in a biome: water in the ice, mud elsewhere.
static func kind_in(biome: Biome) -> Kind:
	return Kind.WATER if biome != null and biome.kind == Biome.Kind.ICE else Kind.MUD


## The share of his speed whoever stands in it keeps.
func slow() -> float:
	return WADE if kind == Kind.WATER else SLOW


## The colour of what he kicks up in it.
func splash() -> Color:
	return Color(WATER_LIGHT, 0.8) if kind == Kind.WATER else Color(WET, 0.9)


func holds(at: Vector2) -> bool:
	return ground.distance_squared_to(at) <= reach * reach


func _ring(scale_by: float, middle := Vector2.ZERO, size := -1.0) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in POINTS:
		var far := (reach * _edge[i] if size < 0.0 else size) * scale_by
		points.append(Iso.to_screen(middle + Vector2.from_angle(TAU * i / POINTS) * far))
	return points


func _draw() -> void:
	var water := kind == Kind.WATER
	draw_colored_polygon(_ring(1.06), WATER_RIM if water else RIM)
	draw_colored_polygon(_ring(1.0), WATER if water else MUD)
	for pool: Vector3 in _pools:
		draw_colored_polygon(_ring(1.0, Vector2(pool.x, pool.y), pool.z), WATER_LIGHT if water else WET)
