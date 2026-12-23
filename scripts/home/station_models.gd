class_name StationModels
extends RefCounted
## What the stations at home are built from, block by block.

const BLOCK := 3.0
## In line with the walls of the hall.
const ANGLE := -PI / 4.0
const NOTHING := Color.TRANSPARENT
const OAK := Color(0.42, 0.26, 0.15)
const PLANK := Color(0.52, 0.33, 0.18)
const STEEL := Color("8fa3b8")
const DARK_STEEL := Color("5b7089")
const BRASS := Color(1.0, 0.82, 0.42)
const STONE := Color(0.47, 0.5, 0.56)
const PAPER := Color(0.74, 0.66, 0.48)
const INK := Color(0.45, 0.32, 0.2)
const RED := Color(0.78, 0.16, 0.1)
const WAX := Color(0.93, 0.9, 0.8)

const STASH := Vector3i(26, 16, 17)
const STASH_BODY := 11
const FORGE := Vector3i(24, 22, 24)
## Slices up to the coals, and then the chimney at the back.
const FORGE_TOP := 15
const TABLE := Vector3i(28, 18, 17)
const TABLE_TOP := 12
## The candle on the table, in blocks from the corner.
const CANDLE := Vector2i(24, 3)

static var _built: Dictionary[Station.Kind, Slices] = {}


## Null when it is not built from slices.
static func of(kind: Station.Kind) -> Slices:
	if not _built.has(kind):
		match kind:
			Station.Kind.STASH:
				_built[kind] = Slices.build(STASH, BLOCK, ANGLE, _stash)
			Station.Kind.FORGE:
				_built[kind] = Slices.build(FORGE, BLOCK, ANGLE, _forge)
			Station.Kind.MAPS:
				_built[kind] = Slices.build(TABLE, BLOCK, ANGLE, _table)
	return _built.get(kind)


## Where a block is on the screen, from the middle of the model's foot.
static func screen_at(model: Slices, x: float, y: float, z: float) -> Vector2:
	var from_middle := Vector2(x + 0.5, y + 0.5) - Vector2(model.size.x, model.size.y) / 2.0
	return Iso.to_screen(from_middle.rotated(ANGLE) * model.block) - Vector2(0, z * model.lift)


## A large chest of dark oak with steel bands.
static func _stash(x: int, y: int, z: int) -> Color:
	var inset: int = 0 if z < STASH_BODY else [0, 0, 1, 2, 4, 6][z - STASH_BODY]
	if y < inset or y >= STASH.y - inset:
		return NOTHING
	var on_front := y == STASH.y - 1 - inset
	if on_front and x >= 11 and x <= 14 and z >= STASH_BODY - 3 and z <= STASH_BODY + 1:
		return Color(0.1, 0.07, 0.05) if (x == 12 or x == 13) and z == STASH_BODY - 2 else BRASS
	if x in [4, 5, 20, 21]:
		# Rivets along the bands.
		return STEEL if (z if z < STASH_BODY else y) % 4 == 1 else DARK_STEEL
	if x == 0 or x == STASH.x - 1:
		if on_front or y == inset:
			return DARK_STEEL
		if y >= 5 and y <= 10 and (z == 7 or (z == 6 and (y == 5 or y == 10))):
			# A handle.
			return STEEL
	if z == 0 or z == STASH_BODY - 1 or z == STASH_BODY:
		return DARK_STEEL
	return OAK.darkened(0.25) if (z if z < STASH_BODY else y) % 4 == 3 else OAK


## Bricks around a bed of coals, with a chimney at the back.
static func _forge(x: int, y: int, z: int) -> Color:
	if z >= FORGE_TOP:
		var narrow := (z - FORGE_TOP) / 3
		if y > 5 - narrow / 2 or x < narrow or x >= FORGE.x - narrow:
			return NOTHING
	elif x >= 3 and x < FORGE.x - 3 and y >= 6 and y < FORGE.y - 3:
		if z >= FORGE_TOP - 1:
			return NOTHING
		return Color(0.11, 0.07, 0.06) if (x * 5 + y * 3) % 7 != 0 else Color(0.45, 0.16, 0.06)
	# The rim is one steel band.
	if z == FORGE_TOP - 1:
		return DARK_STEEL
	# Every other row of bricks is moved half a brick.
	var row := z / 3
	var along := x + y + (row % 2) * 3
	if z % 3 == 2 or along % 6 == 5:
		return STONE.darkened(0.45)
	return STONE.darkened(0.12 * float((row * 7 + along / 6 * 3) % 3))


## Planks on four legs, with a map and a candle.
static func _table(x: int, y: int, z: int) -> Color:
	if z < TABLE_TOP - 2:
		var at_leg := (x in [1, 2, 3] or x in [24, 25, 26]) and (y in [1, 2, 3] or y in [14, 15, 16])
		return OAK if at_leg else NOTHING
	if z < TABLE_TOP:
		return PLANK.darkened(0.25) if y % 5 == 4 or z == TABLE_TOP - 2 else PLANK
	if absi(x - CANDLE.x) <= 1 and absi(y - CANDLE.y) <= 1:
		return (BRASS if z == TABLE_TOP else NOTHING) if x != CANDLE.x or y != CANDLE.y else WAX
	if z > TABLE_TOP or x < 3 or x > 21 or y < 3 or y > 14:
		return NOTHING
	return _map(x - 3, y - 3)


## 19 by 12: hills, a trail and where to dig.
static func _map(x: int, y: int) -> Color:
	const ROWS: Array[String] = [
		"                   ",
		"    r         i    ",
		"   r r       i i   ",
		"      i     i   i  ",
		"  i     ii         ",
		"   i   i  i   x x  ",
		"    iii    ii  x   ",
		"             ix x  ",
		"  ww               ",
		"    www   ww       ",
		"       www  www    ",
		"                   ",
	]
	return {" ": PAPER, "i": INK, "r": INK.lightened(0.2), "x": RED, "w": Color(0.35, 0.5, 0.62)}[ROWS[y][x]]
