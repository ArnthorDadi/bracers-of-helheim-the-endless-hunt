class_name Biome
extends RefCounted
## What a map is made of: its floor and walls, its light and its air.

enum Kind { BARROW, ICE }
## How the floor is laid.
enum Ground { FLAGSTONES, ICE }
## Small things that lie flat on the floor.
enum Litter { BONES, RUBBLE, SNOW, SHARDS }

var kind: Kind
## In the name of a map: "Quiet barrow".
var noun: String
var ground: Ground
## The floor, from its darkest stone to its lightest.
var floor_low: Color
var floor_high: Color
## What grows or gathers on the floor and at the foot of walls: moss, snow.
var patch: Color
## The two faces of a wall, its top, the slab on the top, and the line along its upper edge.
var wall_left: Color
var wall_right: Color
var wall_top: Color
var wall_slab: Color
var wall_line: Color
## What lies about on the floor, and what stands at the foot of walls.
var litter: Array[Litter] = []
var props: Array[Prop.Kind] = []
## Hang from the upper edge of a wall. None when clear.
var icicles := Color(0, 0, 0, 0)
## Multiplies the light away from the player.
var light := Color.WHITE
var mist := Color(0.62, 0.72, 0.85)
var mist_strength := 0.3
## Specks in the air, and how they drift: 1 is dust rising slowly.
var mote := Color(1.0, 0.96, 0.85)
var mote_drift := Vector2.ONE
## On the small map.
var map_floor := Color(0.45, 0.55, 0.68, 0.85)

static var _all: Array[Biome] = []


static func of(wanted: Kind) -> Biome:
	if _all.is_empty():
		_all = [_barrow(), _ice()]
	return _all[wanted]


## Worn grey flagstones with moss in the damp.
static func _barrow() -> Biome:
	var biome := Biome.new()
	biome.kind = Kind.BARROW
	biome.noun = "barrow"
	biome.ground = Ground.FLAGSTONES
	biome.floor_low = Color(0.27, 0.33, 0.4)
	biome.floor_high = Color(0.42, 0.48, 0.54)
	biome.patch = Color(0.3, 0.42, 0.3)
	biome.wall_left = Color(0.3, 0.36, 0.45)
	biome.wall_right = Color(0.2, 0.25, 0.33)
	biome.wall_top = Color(0.13, 0.16, 0.22)
	biome.wall_slab = Color(0.16, 0.19, 0.26)
	biome.wall_line = Color(0.5, 0.58, 0.68)
	biome.litter = [Litter.BONES, Litter.BONES, Litter.RUBBLE]
	biome.props = [Prop.Kind.URN, Prop.Kind.URN, Prop.Kind.PILLAR, Prop.Kind.RUNE_STONE]
	return biome


## Sheets of ice under drifted snow, between walls of ice with snow on top.
static func _ice() -> Biome:
	var biome := Biome.new()
	biome.kind = Kind.ICE
	biome.noun = "ice cave"
	biome.ground = Ground.ICE
	biome.floor_low = Color(0.2, 0.38, 0.5)
	biome.floor_high = Color(0.36, 0.58, 0.7)
	# Not white: the player's light would burn it out.
	biome.patch = Color(0.64, 0.75, 0.86)
	biome.wall_left = Color(0.42, 0.62, 0.76)
	biome.wall_right = Color(0.26, 0.44, 0.6)
	biome.wall_top = Color(0.62, 0.72, 0.82)
	biome.wall_slab = Color(0.76, 0.84, 0.92)
	biome.wall_line = Color(0.95, 0.98, 1.0)
	biome.icicles = Color(0.78, 0.9, 0.98)
	biome.light = Color(0.92, 1.06, 1.16)
	biome.mist = Color(0.8, 0.9, 1.0)
	biome.mist_strength = 0.36
	biome.mote = Color(0.95, 0.98, 1.0)
	# Snow falls, and faster than dust rises.
	biome.mote_drift = Vector2(1.6, -3.2)
	biome.map_floor = Color(0.5, 0.74, 0.86, 0.85)
	biome.litter = [Litter.SNOW, Litter.SNOW, Litter.SHARDS, Litter.BONES]
	biome.props = [Prop.Kind.ICE_SPIKES, Prop.Kind.ICE_SPIKES, Prop.Kind.BOULDER]
	return biome
