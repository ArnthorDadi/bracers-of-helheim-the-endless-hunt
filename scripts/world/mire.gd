class_name Mire
extends Node2D
## A patch of mud, ice, water or lava on the floor: a place to lead the dead through, and one not to be caught in.
## Mud slows whoever walks in it. In a bare run it sticks to his boots: he stays slow and his dodge short for a while
## after (Player). On ice he slides the way he came until he is off it. Water slows a little, carries lightning, and soaks
## whoever was in it: for a while lightning does more to him and fire less (Bare.soaked).
## Lava slows, and burns whoever stands in it, him (Player) and the dead (Draugr).
## A dodge begun outside crosses any of them at full speed.
## It covers whole tiles of the floor and is cut from paper like the rest of the world: a sheet laid on the stones,
## with a pale cut edge and a thrown shadow, and sheets sunk into it that get darker toward the middle. The joints
## of the floor run on through all of them.

## Mud lies in barrows and forges and holds hard. Meltwater lies in the ice caves: wider, and holds less.
## Ice lies there too, but only in a bare run, and so does lava in the forges.
enum Kind { MUD, WATER, ICE, LAVA }

## The share of his speed anyone keeps in mud, and in water.
const SLOW := 0.55
const WADE := 0.75
## How much wider a pool of water is than a patch of mud.
const WATER_WIDE := 1.35
const WATER_LIGHT := Color(0.3, 0.55, 0.72, 0.45)
## How far it reaches from its middle, on the ground.
const REACH := 105.0
const WET := Color(0.3, 0.22, 0.14, 0.75)
## The sheets from the outermost in, and how far each lies inside the edge, in pixels of the screen.
const MUD_SHEETS: Array[Color] = [Color(0.37, 0.25, 0.15), Color(0.27, 0.175, 0.105), Color(0.185, 0.118, 0.075)]
const WATER_SHEETS: Array[Color] = [Color(0.36, 0.6, 0.74), Color(0.2, 0.41, 0.58), Color(0.11, 0.26, 0.43)]
const ICE_SHEETS: Array[Color] = [Color(0.72, 0.88, 0.95), Color(0.58, 0.79, 0.9), Color(0.5, 0.72, 0.86)]
## A crust that has cooled, and the hotter the further in.
const LAVA_SHEETS: Array[Color] = [Color(0.36, 0.09, 0.06), Color(0.86, 0.27, 0.07), Color(1.0, 0.53, 0.13)]
const LAVA_LIGHT := Color(1.0, 0.42, 0.12)
const LAVA_HOT := Color(1.0, 0.86, 0.42)
## Bubbles that swell in it and burst, and the seconds one takes.
const BUBBLES := 5
const BUBBLE_TIME := 1.5
const DROP := Color(0.45, 0.8, 1.0)
const ICE_LIGHT := Color(0.9, 0.97, 1.0, 0.85)
const CRACKS := 6
const SUNK: Array[float] = [2.0, 12.0, 25.0]
## The edge when the paper look is off, and the shadow it throws on the stones.
const RIM := Color(0.08, 0.055, 0.035)
const SHADOW := Color(0.0, 0.0, 0.02, 0.42)
const FALLS := Vector2(4.0, 6.0)
## The joint between two tiles, as a share of a tile, and how much one tile's colour differs from the next.
const JOINT := 0.018
const UNEVEN := 0.07
## The cut along one side of a tile: where the knife turns, and how far it strays, in tiles.
const TURNS: Array[float] = [0.17, 0.5, 0.83]
const STRAY := 0.055
const GLINTS := 5
## Chances that a tile is part of it: the four corners around the middle, and the tiles one further out.
const CORNER := 0.85
const OUTER_MUD := 0.25
const OUTER_WATER := 0.55

## Lightning that strikes one of the dead in water runs through the pool: every other one standing in it takes
## this share of the blow's lightning, and he himself a small share if he stands in it, never more than ARC_CAP of
## his health. A pool carries one such charge every ARC_WAIT seconds.
const ARC_SHARE := 0.6
const ARC_HIM := 0.15
const ARC_CAP := 0.06
const ARC_WAIT := 0.8
const ARC_FLASH := 0.3
const ARC_COLOR := Color(1.0, 0.95, 0.55)

var kind := Kind.MUD
## Seconds until it carries lightning again.
var _arc_left := 0.0
var _bolts: Array[PackedVector2Array] = []
var ground := Vector2.ZERO
var reach := REACH
## The tiles it covers, counted from its middle one.
var tiles: Array[Vector2i] = []
## What is drawn, from the bottom up, and the cut edge around it.
var _sheets: Array[PackedVector2Array] = []
var _colors: PackedColorArray = []
var _outline: PackedVector2Array = []
var _cracks: Array[PackedVector2Array] = []
## Lava moves: its bubbles are drawn on their own, so that the sheets need not be drawn again.
var _bubbles: Node2D
var _halo: Sprite2D
var _age := 0.0


## `dice_seed` says which tiles it covers and how it is cut. With a `map`, only floor outside the boss's arena.
static func create(at: Vector2, dice_seed: int, p_reach := REACH, p_kind := Kind.MUD, map: DungeonMap = null) -> Mire:
	var mire := Mire.new()
	mire.kind = p_kind
	if p_kind == Kind.WATER or p_kind == Kind.ICE:
		p_reach *= WATER_WIDE
	mire.ground = at
	mire.reach = p_reach
	mire.position = Iso.to_screen(at)
	# On the floor, under bodies and attack warnings.
	mire.z_index = -3
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
	mire._choose_tiles(dice, map)
	mire._cut(dice)
	return mire


## The middle and its four neighbours always, so it is one piece without holes.
func _choose_tiles(dice: RandomNumberGenerator, map: DungeonMap) -> void:
	var water := kind == Kind.WATER or kind == Kind.ICE
	for x: int in range(-2, 3):
		for y: int in range(-2, 3):
			var far := absi(x) + absi(y)
			var chance := 1.0
			if maxi(absi(x), absi(y)) == 2:
				# Mud reaches out only straight from the middle, water beside that too.
				chance = 0.0 if far == 4 else OUTER_WATER if water else OUTER_MUD if far == 2 else 0.0
			elif far == 2:
				chance = 1.0 if water else CORNER
			if dice.randf() >= chance:
				continue
			var cell := DungeonMap.to_cell(ground) + Vector2i(x, y)
			if map == null or (map.is_floor(cell) and not map.in_arena(cell)):
				tiles.append(Vector2i(x, y))


## Everything that is drawn, worked out once.
func _cut(dice: RandomNumberGenerator) -> void:
	_outline = _trace(dice)
	var colors: Array[Color] = [MUD_SHEETS, WATER_SHEETS, ICE_SHEETS, LAVA_SHEETS][kind]
	_lay(Transform2D(0.0, FALLS) * _outline, SHADOW)
	_lay(_outline, Paper.EDGE if Paper.on else RIM)
	var shades: Dictionary[Vector2i, float] = {}
	for tile: Vector2i in tiles:
		shades[tile] = dice.randf_range(-UNEVEN, UNEVEN)
	for i: int in colors.size():
		for sheet: PackedVector2Array in Geometry2D.offset_polygon(_outline, -SUNK[i]):
			# The upper sheet's thickness, seen as a dark line around the hole in it. It shows in the joints too.
			_lay(sheet, colors[i].darkened(0.45))
			for inner: PackedVector2Array in Geometry2D.offset_polygon(sheet, -1.5) if i > 0 else [sheet]:
				for tile: Vector2i in tiles:
					var color := colors[i].lightened(shades[tile]) if shades[tile] > 0.0 else colors[i].darkened(-shades[tile])
					for piece: PackedVector2Array in Geometry2D.intersect_polygons(inner, _tile(tile)):
						_lay(piece, color)
	# Slips of light, all cut the same way.
	for i: int in GLINTS:
		var tile: Vector2i = tiles[dice.randi() % tiles.size()]
		var at := _place(Vector2(tile) + Vector2(dice.randf_range(-0.2, 0.2), dice.randf_range(-0.2, 0.2)))
		var long := dice.randf_range(7.0, 13.0)
		_lay([at + Vector2(-long, 0.0), at + Vector2(-long * 0.2, -1.8), at + Vector2(long, 0.0), at + Vector2(long * 0.2, 1.4)], LAVA_HOT if kind == Kind.LAVA else colors[0].lightened(0.18))
	if kind == Kind.ICE:
		_crack(dice)


## Thin pale cracks from tile to tile: ice, and not water.
func _crack(dice: RandomNumberGenerator) -> void:
	for i: int in CRACKS:
		var at := Vector2(tiles[dice.randi() % tiles.size()]) + Vector2(dice.randf_range(-0.3, 0.3), dice.randf_range(-0.3, 0.3))
		var way := Vector2.from_angle(dice.randf() * TAU)
		var line: PackedVector2Array = [_place(at)]
		for step: int in 4:
			way = way.rotated(dice.randf_range(-0.7, 0.7))
			var next := at + way * dice.randf_range(0.12, 0.3)
			# Never past its own tiles.
			if not tiles.has(Vector2i(next.round())):
				break
			at = next
			line.append(_place(at))
		if line.size() > 1:
			_cracks.append(line)


func _lay(sheet: PackedVector2Array, color: Color) -> void:
	# Slivers too thin to be cut into triangles are left out.
	if sheet.size() >= 3 and not Geometry2D.triangulate_polygon(sheet).is_empty():
		_sheets.append(sheet)
		_colors.append(color)


## On the screen from its middle, for a place counted in tiles.
static func _place(at: Vector2) -> Vector2:
	return Iso.to_screen(DungeonMap.to_ground(at))


static func _tile(tile: Vector2i) -> PackedVector2Array:
	var half := 0.5 - JOINT
	var middle := Vector2(tile)
	return [_place(middle + Vector2(-half, -half)), _place(middle + Vector2(half, -half)), _place(middle + Vector2(half, half)), _place(middle + Vector2(-half, half))]


## Around the outside of its tiles, as a knife would: short straight cuts that stray a little, and no sharp corners.
func _trace(dice: RandomNumberGenerator) -> PackedVector2Array:
	# The sides with no tile beyond them, each from corner to corner, all the same way round.
	var sides: Dictionary[Vector2i, Vector2i] = {}
	for tile: Vector2i in tiles:
		var corners: Array[Vector2i] = [tile, tile + Vector2i(1, 0), tile + Vector2i(1, 1), tile + Vector2i(0, 1)]
		var beyond: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for i: int in 4:
			if not tiles.has(tile + beyond[i]):
				sides[corners[i]] = corners[(i + 1) % 4]
	var points: PackedVector2Array = []
	var first: Vector2i = sides.keys()[0]
	var at := first
	for i: int in sides.size():
		var next := sides[at]
		var along := Vector2(next - at)
		for turn: float in TURNS:
			points.append(_place(Vector2(at) - Vector2(0.5, 0.5) + along * turn + along.orthogonal() * dice.randf_range(-STRAY, STRAY)))
		at = next
		if at == first:
			break
	return points


## What lies in a biome: water in the ice, mud elsewhere.
static func kind_in(biome: Biome) -> Kind:
	return Kind.WATER if biome != null and biome.kind == Biome.Kind.ICE else Kind.MUD


## What the next patch of a bare stage is: `at` counts them. Water lies among the mud and among the ice, and mud among
## the lava of the forges.
static func kind_of(biome: Biome, at: int) -> Kind:
	if not Bare.on:
		return kind_in(biome)
	if biome.kind == Biome.Kind.FORGE:
		return Kind.MUD if at % 3 == 2 else Kind.LAVA
	if at % 3 == 2:
		return Kind.WATER
	return Kind.ICE if biome.kind == Biome.Kind.ICE else Kind.MUD


## The share of his speed whoever stands in it keeps. Ice slows nobody.
func slow() -> float:
	match kind:
		Kind.WATER:
			return WADE
		Kind.ICE:
			return 1.0
		Kind.LAVA:
			return Bare.lava_speed / 100.0
	return Bare.mud_speed / 100.0 if Bare.on else SLOW


## Drops that run off one who is soaked, down both his sides. `age` moves them; one that stays still does not.
static func drip(on: CanvasItem, tall: float, wide: float, age := 0.0) -> void:
	for i: int in 4:
		var share := fposmod(age * 1.3 + i * 0.29, 1.0)
		var at := Vector2(wide * (1.0 if i % 2 == 0 else -1.0) * (0.75 + 0.12 * i), -tall * (0.95 - 0.6 * share))
		on.draw_colored_polygon([at + Vector2(0, -7), at + Vector2(3.2, 0), at + Vector2(0, 3.2), at + Vector2(-3.2, 0)], DROP)


## The colour of what he kicks up in it.
func splash() -> Color:
	if kind == Kind.LAVA:
		return LAVA_HOT
	return Color(WATER_LIGHT, 0.8) if kind == Kind.WATER else ICE_LIGHT if kind == Kind.ICE else Color(WET, 0.9)


func carries() -> bool:
	return kind == Kind.WATER and _arc_left <= 0.0


## Lightning runs through it now: it flashes, and carries no more for a while.
func charge() -> void:
	_arc_left = ARC_WAIT
	_bolts.clear()
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	for i: int in 5:
		var bolt: PackedVector2Array = []
		var at := Vector2.from_angle(dice.randf() * TAU) * reach * 0.8
		var to := Vector2.from_angle(dice.randf() * TAU) * reach * 0.8
		for step: int in 6:
			bolt.append(Iso.to_screen(at.lerp(to, step / 5.0) + Vector2(dice.randf_range(-14.0, 14.0), dice.randf_range(-14.0, 14.0))))
		_bolts.append(bolt)
	set_process(true)
	queue_redraw()


func _ready() -> void:
	set_process(kind == Kind.LAVA)
	if kind == Kind.LAVA:
		_halo = Glow.halo(LAVA_LIGHT, reach * 1.5, 0.3)
		# As flat as the floor it lies on.
		_halo.scale.y *= 0.55
		add_child(_halo)
		_bubbles = Node2D.new()
		_bubbles.draw.connect(_draw_bubbles)
		add_child(_bubbles)


func _process(delta: float) -> void:
	if kind == Kind.LAVA:
		_age += delta
		_halo.modulate.a = 0.3 + 0.07 * sin(_age * 1.7 + ground.x)
		_bubbles.queue_redraw()
		return
	_arc_left -= delta
	queue_redraw()
	if _arc_left <= 0.0:
		set_process(false)


## Each swells in a place of its own, bursts into a ring, and the next comes up elsewhere.
func _draw_bubbles() -> void:
	for i: int in BUBBLES:
		var turn := _age / BUBBLE_TIME + i / float(BUBBLES)
		var share := fposmod(turn, 1.0)
		var where := absi(hash([floori(turn), i, tiles.size()]))
		var tile: Vector2i = tiles[where % tiles.size()]
		var at := _place(Vector2(tile) + Vector2(where / 7 % 100 - 50, where / 701 % 100 - 50) * 0.005)
		_bubbles.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		if share < 0.75:
			var wide := 6.5 * sqrt(share / 0.75)
			_bubbles.draw_circle(Vector2.ZERO, wide + 1.5, LAVA_SHEETS[0])
			_bubbles.draw_circle(Vector2.ZERO, wide, LAVA_HOT)
		else:
			var gone := (share - 0.75) / 0.25
			_bubbles.draw_arc(Vector2.ZERO, 7.0 + 8.0 * gone, 0.0, TAU, 14, Color(LAVA_HOT, 1.0 - gone), 2.0)
	_bubbles.draw_set_transform(Vector2.ZERO)


func holds(at: Vector2) -> bool:
	return tiles.has(DungeonMap.to_cell(at - ground))


func _draw() -> void:
	for i: int in _sheets.size():
		draw_colored_polygon(_sheets[i], _colors[i])
	for crack: PackedVector2Array in _cracks:
		draw_polyline(crack, ICE_LIGHT, 1.5)
	var flash := clampf((_arc_left - (ARC_WAIT - ARC_FLASH)) / ARC_FLASH, 0.0, 1.0)
	if flash > 0.0:
		draw_colored_polygon(_outline, Color(ARC_COLOR, 0.35 * flash))
		for bolt: PackedVector2Array in _bolts:
			draw_polyline(bolt, Color(ARC_COLOR, flash), 2.0)
