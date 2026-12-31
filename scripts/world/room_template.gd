class_name RoomTemplate
extends RefCounted
## A room drawn by hand, as in Hades and The Binding of Isaac: the dice choose which drawing a room gets, how it is turned
## and mirrored, and which of its sets of the dead wait in it. Everything else is as it was drawn.
## A drawing is a file in FOLDER: eleven rows of eleven marks, one mark a block of the floor (docs/rooms.md).

## Blocks along a side of a drawing, and from its middle to its edge.
const SIZE := 11
const HALF := 5
const FOLDER := "res://data/rooms"
## The ways a square can lie: four turns, and the same four mirrored.
const TURNS := 8
## North is the top row of a drawing, west its first column.
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SIDE_NAMES := "NESW"
const SIZES: Array[StringName] = [&"start", &"side", &"fight", &"great"]
## Who a group is made of (Level._muster).
const ROLES: Array[StringName] = [&"horde", &"ranged", &"shields", &"wolves", &"bloated"]
const BIOMES: Dictionary[String, Biome.Kind] = {"barrow": Biome.Kind.BARROW, "forge": Biome.Kind.FORGE, "ice": Biome.Kind.ICE}
## Rock that is not of the room, and rock that stands in it.
const ROCK := "#"
const ROCK_BYTE := 35
const INNER := "o"
const FLOOR := "."
## Mud, water, ice or lava, as the realm has it. A plate of spikes, in a barrow.
const MIRE := "~"
const PLATE := "^"
## Where more of the dead rise, something to look at stands, and what a side room holds lies.
const GRAVE := "g"
const PROP := "p"
const HOLDS := "*"
const GROUPS := "123"
const MARKS := "#o.~^gp*123"
## Blocks between a door and the nearest mud or spikes, and the nearest group: he comes back through doors, and he sees
## the dead only as he steps in.
const HAZARD_FREE := 2
const GROUP_FREE := 2
## Groups in a set, at least.
const GROUPS_IN: Dictionary[StringName, int] = {&"start": 0, &"side": 0, &"fight": 2, &"great": 3}

var name := ""
var biomes: Array[Biome.Kind] = []
## The first round it comes in, and the last.
var rounds := Vector2i(1, 99)
var size := &"fight"
## The sides a way may come in from, as it is drawn.
var doors: Array[Vector2i] = []
var rows: PackedStringArray = []
## Each says who stands at which group's mark: {"1": &"horde", "2": &"ranged"}.
var sets: Array[Dictionary] = []
## What is wrong with the file itself. More in `problems`.
var unread: Array[String] = []

static var _all: Array[RoomTemplate] = []


## Every drawing in FOLDER, by name.
static func all() -> Array[RoomTemplate]:
	if _all.is_empty():
		var files := Array(DirAccess.get_files_at(FOLDER)).filter(func(file: String) -> bool: return file.ends_with(".json"))
		files.sort()
		for file: String in files:
			_all.append(read(file.get_basename(), FileAccess.get_file_as_string(FOLDER.path_join(file))))
	return _all


static func read(p_name: String, text: String) -> RoomTemplate:
	var made := RoomTemplate.new()
	made.name = p_name
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		made.unread.append("not a JSON object")
		return made
	var given: Dictionary = data
	made.size = StringName(str(given.get("size", "fight")))
	for biome: Variant in given.get("biomes", BIOMES.keys()):
		if BIOMES.has(biome):
			made.biomes.append(BIOMES[biome])
		else:
			made.unread.append("no biome is called %s" % biome)
	var span: Array = given.get("rounds", [1, 99])
	if span.size() == 2:
		made.rounds = Vector2i(int(span[0]), int(span[1]))
	else:
		made.unread.append("rounds is the first and the last, two numbers")
	for letter: String in str(given.get("doors", SIDE_NAMES)):
		if SIDE_NAMES.contains(letter):
			made.doors.append(SIDES[SIDE_NAMES.find(letter)])
		else:
			made.unread.append("no side is called %s" % letter)
	for row: Variant in given.get("rows", []):
		made.rows.append(str(row))
	for given_set: Variant in given.get("sets", []):
		var one := {}
		for mark: Variant in given_set if given_set is Dictionary else {}:
			one[str(mark)] = StringName(str(given_set[mark]))
		made.sets.append(one)
	return made


## A place counted from the middle of a drawing, as it lies after this turn.
static func turned(point: Vector2i, turn: int) -> Vector2i:
	if turn >= TURNS / 2:
		point.x = -point.x
	for quarter: int in turn % (TURNS / 2):
		point = Vector2i(-point.y, point.x)
	return point


static func at(grid: PackedByteArray, point: Vector2i) -> String:
	if maxi(absi(point.x), absi(point.y)) > HALF:
		return ROCK
	return char(grid[(point.y + HALF) * SIZE + point.x + HALF])


static func is_floor(mark: String) -> bool:
	return mark != ROCK and mark != INNER


## The marks of the drawing turned so, row after row.
func grid(turn := 0) -> PackedByteArray:
	var made: PackedByteArray = []
	made.resize(SIZE * SIZE)
	for y: int in SIZE:
		for x: int in SIZE:
			var point := turned(Vector2i(x, y) - Vector2i.ONE * HALF, turn)
			made[(point.y + HALF) * SIZE + point.x + HALF] = rows[y].unicode_at(x)
	return made


func doors_turned(turn: int) -> Array[Vector2i]:
	var made: Array[Vector2i] = []
	for side: Vector2i in doors:
		made.append(turned(side, turn))
	return made


## The turns in which a way can come in from each of these sides.
func turns_for(needed: Array[Vector2i]) -> Array[int]:
	var found: Array[int] = []
	for turn: int in TURNS:
		var open := doors_turned(turn)
		if needed.all(func(side: Vector2i) -> bool: return open.has(side)):
			found.append(turn)
	return found


func fits(biome: Biome.Kind, in_round: int) -> bool:
	return biomes.has(biome) and in_round >= rounds.x and in_round <= rounds.y


## The three lines of blocks a way comes in along from this side, each from the edge to the middle.
static func lane(side: Vector2i) -> Array[Array]:
	var across := Vector2i(absi(side.y), absi(side.x))
	var lines: Array[Array] = []
	for beside: int in range(-RoomPlan.WAY / 2, RoomPlan.WAY / 2 + 1):
		var line: Array[Vector2i] = []
		for out: int in range(HALF, -1, -1):
			line.append(side * out + across * beside)
		lines.append(line)
	return lines


## The rock a way from this side is cut through, and the first blocks of the room it comes to: its mouth.
static func way_in(grid: PackedByteArray, side: Vector2i) -> Dictionary:
	var rock: Array[Vector2i] = []
	var mouth: Array[Vector2i] = []
	for line: Array in lane(side):
		for point: Vector2i in line:
			if at(grid, point) != ROCK:
				mouth.append(point)
				break
			rock.append(point)
	return {&"rock": rock, &"mouth": mouth}


func points_of(marks: String, turn := 0) -> Array[Vector2i]:
	var turned_grid := grid(turn)
	var found: Array[Vector2i] = []
	for y: int in range(-HALF, HALF + 1):
		for x: int in range(-HALF, HALF + 1):
			if marks.contains(at(turned_grid, Vector2i(x, y))):
				found.append(Vector2i(x, y))
	return found


## Everything that would make a bad room of it. Empty for a drawing that can be played.
func problems() -> Array[String]:
	var found := unread.duplicate()
	if rows.size() != SIZE or Array(rows).any(func(row: String) -> bool: return row.length() != SIZE):
		found.append("a drawing is %d rows of %d marks" % [SIZE, SIZE])
		return found
	for row: String in rows:
		for mark: String in row:
			if not MARKS.contains(mark):
				found.append("no mark is %s" % mark)
				return found
	if not SIZES.has(size):
		found.append("no size is called %s" % size)
		return found
	if biomes.is_empty():
		found.append("it lies in no biome")
	if doors.is_empty():
		found.append("no way leads in")
	var drawn := grid()
	var floor := points_of(MARKS.replace(ROCK, "").replace(INNER, ""))
	if floor.is_empty():
		found.append("it has no floor")
		return found
	if _reached(floor[0], func(point: Vector2i) -> bool: return is_floor(at(drawn, point))).size() != floor.size():
		found.append("a part of its floor cannot be reached")
	# Rock that the rock around the room does not reach stands in the room: it is drawn as INNER, so no way is cut through it.
	var outer := _reached(Vector2i(-HALF - 1, -HALF - 1), func(point: Vector2i) -> bool: return maxi(absi(point.x), absi(point.y)) <= HALF + 1 and at(drawn, point) == ROCK)
	for point: Vector2i in points_of(ROCK):
		if not outer.has(point):
			found.append("rock inside the room is drawn as %s, not %s: %s" % [INNER, ROCK, point + Vector2i.ONE * HALF])
			break
	var mouths: Array[Vector2i] = []
	for side: Vector2i in doors:
		var way := way_in(drawn, side)
		var name_of := SIDE_NAMES[SIDES.find(side)]
		if way.mouth.size() != RoomPlan.WAY or way.mouth.any(func(point: Vector2i) -> bool: return not is_floor(at(drawn, point))):
			found.append("the way in from %s does not come to floor" % name_of)
		mouths.append_array(way.mouth)
		# The rock a way is cut through has rock beside it, or the way would lie open to the room along its side.
		var across := Vector2i(absi(side.y), absi(side.x))
		var lines: Array = lane(side).reduce(func(every: Array, line: Array) -> Array: return every + line, [])
		for point: Vector2i in way.rock:
			for beside: Vector2i in [point + across, point - across]:
				if not lines.has(beside) and at(drawn, beside) != ROCK:
					found.append("the way in from %s has floor beside it before it comes to the room" % name_of)
					break
	var fights := size == &"fight" or size == &"great"
	for point: Vector2i in points_of(MIRE + PLATE):
		if not fights:
			found.append("mud and spikes lie only where the dead wait")
			break
		if mouths.any(func(mouth: Vector2i) -> bool: return _apart(mouth, point) < HAZARD_FREE):
			found.append("mud or spikes within %d blocks of a door: %s" % [HAZARD_FREE, point + Vector2i.ONE * HALF])
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				if not is_floor(at(drawn, point + Vector2i(x, y))):
					found.append("mud or spikes against rock: %s" % [point + Vector2i.ONE * HALF])
	for mark: String in GROUPS:
		var spots := points_of(mark)
		if spots.size() > 1:
			found.append("group %s stands in two places" % mark)
		if not spots.is_empty() and mouths.any(func(mouth: Vector2i) -> bool: return _apart(mouth, spots[0]) < GROUP_FREE):
			found.append("group %s stands within %d blocks of a door" % [mark, GROUP_FREE])
	if not fights and (not sets.is_empty() or not points_of(GROUPS + GRAVE).is_empty()):
		found.append("nobody waits in a room of this size")
	if fights and sets.is_empty():
		found.append("it has no set of the dead")
	for one: Dictionary in sets:
		if one.size() < GROUPS_IN[size]:
			found.append("a set of a %s room has %d groups at least" % [size, GROUPS_IN[size]])
		for mark: String in one:
			if not GROUPS.contains(mark) or points_of(mark).is_empty():
				found.append("a set names group %s, which is not drawn" % mark)
			if not ROLES.has(one[mark]):
				found.append("no group is called %s" % one[mark])
	if size == &"side" and points_of(HOLDS).size() != 1:
		found.append("a side room has one %s, where what it holds lies" % HOLDS)
	return found


## Blocks between two places, counting a step across a corner as one.
static func _apart(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Every place that can be walked to from `from`, by steps to the four sides, through places that `passes` lets through.
static func _reached(from: Vector2i, passes: Callable) -> Dictionary:
	var seen := {from: true}
	var next: Array[Vector2i] = [from]
	for point: Vector2i in next:
		for side: Vector2i in SIDES:
			if not seen.has(point + side) and passes.call(point + side):
				seen[point + side] = true
				next.append(point + side)
	return seen


## A bare room of this size, for when no drawing can be used: open floor, and two or three hordes.
static func plain(p_size: StringName) -> RoomTemplate:
	var made := RoomTemplate.new()
	made.name = "plain"
	made.size = p_size
	made.biomes.assign(BIOMES.values())
	made.doors.assign(SIDES)
	var edge := 0 if p_size == &"fight" or p_size == &"great" else 2
	for y: int in SIZE:
		var row := ""
		for x: int in SIZE:
			var inside := mini(mini(x, y), mini(SIZE - 1 - x, SIZE - 1 - y)) >= edge
			var mark := FLOOR if inside or absi(x - HALF) <= 1 or absi(y - HALF) <= 1 else ROCK
			if p_size == &"side" and x == HALF and y == HALF:
				mark = HOLDS
			row += mark
		made.rows.append(row)
	if edge == 0:
		for i: int in GROUPS_IN[p_size]:
			var spot: Vector2i = [Vector2i(2, 2), Vector2i(8, 8), Vector2i(8, 2)][i]
			made.rows[spot.y] = made.rows[spot.y].substr(0, spot.x) + GROUPS[i] + made.rows[spot.y].substr(spot.x + 1)
		var one := {}
		for i: int in GROUPS_IN[p_size]:
			one[GROUPS[i]] = &"horde"
		made.sets.append(one)
	return made
