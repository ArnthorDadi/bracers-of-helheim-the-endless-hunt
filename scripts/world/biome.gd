class_name Biome
extends RefCounted
## What a map is made of: its floor and walls, its light and its air.

enum Kind { BARROW, ICE, FORGE }
## How the floor is laid.
enum Ground { FLAGSTONES, ICE }
## How a wall is built: even courses, stones of all sizes as they were found, one sheer face, or upright staves between beams.
enum Masonry { COURSES, FIELDSTONE, SHEER, TIMBER }
## Small things that lie flat on the floor.
enum Litter { BONES, RUBBLE, SNOW, SHARDS, EMBERS }

var kind: Kind
## In the name of a map: "Quiet barrow".
var noun: String
var ground: Ground
## The floor, from its darkest stone to its lightest.
var floor_low: Color
var floor_high: Color
## Bare ground where the floor has worn through, from dark to light. None when clear.
var earth_low := Color(0, 0, 0, 0)
var earth_high := Color(0, 0, 0, 0)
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
var masonry := Masonry.COURSES
## The floor where the boss waits is stained with this, this strongly.
var arena := Color(0.55, 0.22, 0.2)
var arena_strength := 0.45
## Hang from the upper edge of a wall. None when clear.
var icicles := Color(0, 0, 0, 0)
var roots := Color(0, 0, 0, 0)
## Barred openings low in some walls with fire behind them, soot above. None when clear.
var vents := Color(0, 0, 0, 0)
## Chains that hang down some walls. None when clear.
var chains := Color(0, 0, 0, 0)
## Round shields hung on some walls, each painted in two of these. None when empty.
var shields: Array[Color] = []
## Fire that shows in the joints of the floor where it runs hot, and in coals. None when clear.
var fire := Color(0, 0, 0, 0)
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
static var _hall: Biome


static func of(wanted: Kind) -> Biome:
	if _all.is_empty():
		_all = [_barrow(), _ice(), _forge()]
	return _all[wanted]


## The hall between maps: a longhouse of upright staves between beams, shields on its walls, smoke under the roof. Never on the map table.
static func hall() -> Biome:
	if _hall == null:
		_hall = Biome.new()
		_hall.noun = "hall"
		_hall.floor_low = Color(0.27, 0.33, 0.4)
		_hall.floor_high = Color(0.42, 0.48, 0.54)
		_hall.patch = Color(0.2, 0.14, 0.1)
		_hall.masonry = Masonry.TIMBER
		_hall.wall_left = Color(0.5, 0.37, 0.25)
		_hall.wall_right = Color(0.33, 0.24, 0.17)
		_hall.wall_top = Color(0.13, 0.09, 0.07)
		# Turf on the wall heads, as on the roof.
		_hall.wall_slab = Color(0.2, 0.27, 0.15)
		_hall.wall_line = Color(0.66, 0.48, 0.28)
		_hall.shields = [Color(0.62, 0.16, 0.13), Color(0.82, 0.74, 0.56), Color(0.16, 0.3, 0.46), Color(0.78, 0.58, 0.18), Color(0.12, 0.12, 0.14)]
		_hall.props = [Prop.Kind.BARREL, Prop.Kind.BARREL, Prop.Kind.FURS, Prop.Kind.SACKS]
		_hall.mist = Color(0.62, 0.52, 0.42)
		_hall.mist_strength = 0.22
	return _hall


## A burial mound: old flagstones that the earth is taking back, between walls of stacked fieldstone with roots coming through.
static func _barrow() -> Biome:
	var biome := Biome.new()
	biome.kind = Kind.BARROW
	biome.noun = "barrow"
	biome.ground = Ground.FLAGSTONES
	biome.floor_low = Color(0.3, 0.3, 0.31)
	biome.floor_high = Color(0.47, 0.45, 0.42)
	biome.earth_low = Color(0.2, 0.15, 0.11)
	biome.earth_high = Color(0.33, 0.25, 0.17)
	biome.patch = Color(0.3, 0.42, 0.24)
	biome.masonry = Masonry.FIELDSTONE
	biome.wall_left = Color(0.4, 0.37, 0.34)
	biome.wall_right = Color(0.27, 0.25, 0.24)
	biome.wall_top = Color(0.14, 0.11, 0.09)
	biome.wall_slab = Color(0.2, 0.16, 0.12)
	biome.wall_line = Color(0.5, 0.46, 0.4)
	biome.roots = Color(0.24, 0.16, 0.1)
	# Torchlight on earth, not moonlight on stone.
	biome.light = Color(1.1, 0.98, 0.86)
	biome.mist = Color(0.72, 0.68, 0.6)
	biome.mist_strength = 0.24
	biome.map_floor = Color(0.6, 0.54, 0.46, 0.85)
	biome.litter = [Litter.BONES, Litter.BONES, Litter.RUBBLE]
	biome.props = [Prop.Kind.URN, Prop.Kind.URN, Prop.Kind.PILLAR, Prop.Kind.RUNE_STONE]
	return biome


## Black basalt with fire in its joints, drifts of ash, smoke low down and sparks rising.
static func _forge() -> Biome:
	var biome := Biome.new()
	biome.kind = Kind.FORGE
	biome.noun = "ember forge"
	biome.ground = Ground.FLAGSTONES
	# Dark, but not so dark that a draugr is lost on it.
	biome.floor_low = Color(0.2, 0.18, 0.2)
	biome.floor_high = Color(0.35, 0.31, 0.32)
	biome.patch = Color(0.52, 0.49, 0.47)
	biome.fire = Color(1.0, 0.45, 0.1)
	biome.wall_left = Color(0.32, 0.27, 0.28)
	biome.wall_right = Color(0.2, 0.16, 0.18)
	biome.wall_top = Color(0.1, 0.08, 0.09)
	biome.wall_slab = Color(0.16, 0.12, 0.12)
	biome.wall_line = Color(0.8, 0.42, 0.2)
	biome.vents = Color(1.0, 0.5, 0.14)
	biome.chains = Color(0.5, 0.49, 0.55)
	biome.arena = Color(0.75, 0.16, 0.1)
	biome.arena_strength = 0.5
	biome.light = Color(1.22, 0.98, 0.84)
	biome.mist = Color(0.42, 0.33, 0.3)
	biome.mist_strength = 0.4
	biome.mote = Color(1.0, 0.62, 0.2)
	# Sparks go up faster than dust.
	biome.mote_drift = Vector2(1.4, 2.6)
	biome.map_floor = Color(0.62, 0.42, 0.34, 0.85)
	biome.litter = [Litter.EMBERS, Litter.EMBERS, Litter.RUBBLE, Litter.SNOW, Litter.BONES]
	biome.props = [Prop.Kind.ANVIL, Prop.Kind.BRAZIER, Prop.Kind.BRAZIER, Prop.Kind.PILLAR]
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
	biome.masonry = Masonry.SHEER
	# Blood frozen into the ice. Stone takes a dull red; ice needs a clear one or it goes grey.
	biome.arena = Color(0.7, 0.1, 0.17)
	biome.arena_strength = 0.54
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
