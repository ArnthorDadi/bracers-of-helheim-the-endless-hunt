class_name RoomTemplate
extends RefCounted
## A room drawn by hand, as in Hades and The Binding of Isaac: the dice choose which drawing a room gets, how it is turned
## and mirrored, and which of its sets of the dead wait in it. Everything else is as it was drawn.
## A drawing is a file in FOLDER: rows of marks, one mark a block of the floor (docs/rooms.md).

## Blocks along a side of a drawing, and from its middle to its edge. A long room is two of them and the rock between.
const SIZE := 11
const HALF := 5
const LONG := 25
const FOLDER := "res://data/rooms"
## The ways a drawing can lie: four turns, and the same four mirrored.
const TURNS := 8
## North is the top row of a drawing, west its first column.
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SIDE_NAMES := "NESW"
const SIZES: Array[StringName] = [&"start", &"side", &"fight", &"great", &"long", &"boss"]
## Who a group is made of (StageBuilder.muster).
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
const GROUPS := "1234"
## Marks a drawing gives a meaning of its own: each stands for one of THINGS, by the drawing's `things`.
const THING_MARKS := "ABCDEFGH"
## What can stand on the floor of a room where it is drawn, to walk around (StageBuilder.THINGS).
const THINGS: Array[StringName] = [&"urn", &"pillar", &"rune_stone", &"ice_spikes", &"boulder", &"anvil", &"brazier",
	&"skull", &"prow", &"sword", &"tree", &"statue", &"ribs", &"furnace", &"stones"]
const MARKS := "#o.~^gp*" + GROUPS + THING_MARKS
## Blocks between a door and the nearest mud, spikes or thing, and the nearest group: he comes back through doors, and
## he sees the dead only as he steps in. How far each of the dead keeps from the door is Level.ENTRY_FREE.
const HAZARD_FREE := 2
const GROUP_FREE := 2
## Groups in a set, at least.
const GROUPS_IN: Dictionary[StringName, int] = {&"start": 0, &"side": 0, &"fight": 2, &"great": 3, &"long": 4, &"boss": 0}
## Blocks around the middle of an arena where nothing stands: its boss fights as in an open ring.
const ARENA_FREE := 4


## The marks of a drawing as it lies after a turn.
class Drawn:
	var marks: PackedByteArray = []
	## Blocks from its middle to its edge, each way.
	var half := Vector2i.ZERO

	func at(point: Vector2i) -> String:
		if absi(point.x) > half.x or absi(point.y) > half.y:
			return RoomTemplate.ROCK
		return char(marks[(point.y + half.y) * (half.x * 2 + 1) + point.x + half.x])

	func points_of(wanted: String) -> Array[Vector2i]:
		var found: Array[Vector2i] = []
		for y: int in range(-half.y, half.y + 1):
			for x: int in range(-half.x, half.x + 1):
				if wanted.contains(at(Vector2i(x, y))):
					found.append(Vector2i(x, y))
		return found


var name := ""
var biomes: Array[Biome.Kind] = []
## The first round it comes in, and the last.
var rounds := Vector2i(1, 99)
var size := &"fight"
## How often the dice choose it, beside one of 1.
var weight := 1.0
## A room of the first hunt's lessons: the same for everyone, so many rooms from the start. 0 for any other.
var teaches := 0
## Where a way may come in, as it is drawn: the middle block of each, on its edge.
var doors: Array[Vector2i] = []
var rows: PackedStringArray = []
## Each says who stands at which group's mark: {"1": &"horde", "2": &"ranged"}.
var sets: Array[Dictionary] = []
## What its own marks stand for: {"A": &"anvil"}.
var things: Dictionary[String, StringName] = {}
## What is wrong with the file itself. More in `problems`.
var unread: Array[String] = []
var _doors_given := SIDE_NAMES

static var _all: Array[RoomTemplate] = []


## Every drawing in FOLDER, by name.
static func all() -> Array[RoomTemplate]:
	if _all.is_empty():
		var files := Array(DirAccess.get_files_at(FOLDER)).filter(func(file: String) -> bool: return file.ends_with(".json"))
		files.sort()
		for file: String in files:
			_all.append(read(file.get_basename(), FileAccess.get_file_as_string(FOLDER.path_join(file))))
	return _all


static func named(wanted: String) -> RoomTemplate:
	for one: RoomTemplate in all():
		if one.name == wanted:
			return one
	return null


static func read(p_name: String, text: String) -> RoomTemplate:
	var made := RoomTemplate.new()
	made.name = p_name
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		made.unread.append("not a JSON object")
		return made
	var given: Dictionary = data
	made.size = StringName(str(given.get("size", "fight")))
	made.weight = float(given.get("weight", 1.0))
	made.teaches = int(given.get("teaches", 0))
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
	for row: Variant in given.get("rows", []):
		made.rows.append(str(row))
	made._doors_given = str(given.get("doors", SIDE_NAMES))
	made._read_doors()
	for given_set: Variant in given.get("sets", []):
		var one := {}
		for mark: Variant in given_set if given_set is Dictionary else {}:
			one[str(mark)] = StringName(str(given_set[mark]))
		made.sets.append(one)
	var named_things: Variant = given.get("things", {})
	for mark: Variant in named_things if named_things is Dictionary else {}:
		made.things[str(mark)] = StringName(str(named_things[mark]))
	return made


## Blocks from the middle of the drawing to its edge, as it is drawn.
func half() -> Vector2i:
	return Vector2i((rows[0].length() if not rows.is_empty() else SIZE) / 2, maxi(rows.size(), 1) / 2)


## The same after a turn: a quarter turn lays a long room the other way.
func half_turned(turn: int) -> Vector2i:
	var lying := half()
	return Vector2i(lying.y, lying.x) if turn % 2 == 1 else lying


## The doors of one side of a drawing this large: one for every room's width of it.
static func doors_on(side: Vector2i, lying: Vector2i) -> Array[Vector2i]:
	var along := lying.x if side.x == 0 else lying.y
	var count := (along * 2 + 1 + RoomPlan.STEP - SIZE) / RoomPlan.STEP
	var found: Array[Vector2i] = []
	for i: int in count:
		var offset := (i * 2 - (count - 1)) * RoomPlan.STEP / 2
		found.append(Vector2i(offset, side.y * lying.y) if side.x == 0 else Vector2i(side.x * lying.x, offset))
	return found


## "NESW", and in a long room "N1" for the first door of that side and "N2" for the second: "N" alone is both.
func _read_doors() -> void:
	var at := 0
	while at < _doors_given.length():
		var letter := _doors_given[at]
		at += 1
		if not SIDE_NAMES.contains(letter):
			unread.append("no side is called %s" % letter)
			continue
		var on := doors_on(SIDES[SIDE_NAMES.find(letter)], half())
		if at < _doors_given.length() and _doors_given[at].is_valid_int():
			var which := int(_doors_given[at]) - 1
			at += 1
			if which < 0 or which >= on.size():
				unread.append("side %s has no door %d" % [letter, which + 1])
				continue
			on = [on[which]]
		for door: Vector2i in on:
			if not doors.has(door):
				doors.append(door)


## A place counted from the middle of a drawing, as it lies after this turn.
static func turned(point: Vector2i, turn: int) -> Vector2i:
	if turn >= TURNS / 2:
		point.x = -point.x
	for quarter: int in turn % (TURNS / 2):
		point = Vector2i(-point.y, point.x)
	return point


static func is_floor(mark: String) -> bool:
	return mark != ROCK and mark != INNER


## The marks of the drawing turned so.
func grid(turn := 0) -> Drawn:
	var made := Drawn.new()
	var lying := half()
	made.half = half_turned(turn)
	made.marks.resize((made.half.x * 2 + 1) * (made.half.y * 2 + 1))
	for y: int in rows.size():
		for x: int in rows[y].length():
			var point := turned(Vector2i(x, y) - lying, turn)
			made.marks[(point.y + made.half.y) * (made.half.x * 2 + 1) + point.x + made.half.x] = rows[y].unicode_at(x)
	return made


func doors_turned(turn: int) -> Array[Vector2i]:
	var made: Array[Vector2i] = []
	for door: Vector2i in doors:
		made.append(turned(door, turn))
	return made


## The turns in which it lies this large, and a way can come in at each of these doors.
func turns_for(needed: Array[Vector2i], lying := Vector2i.ONE * HALF) -> Array[int]:
	var found: Array[int] = []
	for turn: int in TURNS:
		var open := doors_turned(turn)
		if half_turned(turn) == lying and needed.all(func(door: Vector2i) -> bool: return open.has(door)):
			found.append(turn)
	return found


func fits(biome: Biome.Kind, in_round: int) -> bool:
	return biomes.has(biome) and in_round >= rounds.x and in_round <= rounds.y


## The side of a drawing a door is on.
static func side_of(door: Vector2i, lying: Vector2i) -> Vector2i:
	return Vector2i(signi(door.x), 0) if absi(door.x) == lying.x else Vector2i(0, signi(door.y))


## The three lines of blocks a way comes in along at this door, each from the edge to the middle line of the room.
static func lane(door: Vector2i, lying: Vector2i) -> Array[Array]:
	var side := side_of(door, lying)
	var across := Vector2i(absi(side.y), absi(side.x))
	var lines: Array[Array] = []
	for beside: int in range(-RoomPlan.WAY / 2, RoomPlan.WAY / 2 + 1):
		var line: Array[Vector2i] = []
		for inward: int in absi(side.x) * lying.x + absi(side.y) * lying.y + 1:
			line.append(door - side * inward + across * beside)
		lines.append(line)
	return lines


## The rock a way at this door is cut through, and the first blocks of the room it comes to: its mouth.
static func way_in(drawn: Drawn, door: Vector2i) -> Dictionary:
	var rock: Array[Vector2i] = []
	var mouth: Array[Vector2i] = []
	for line: Array in lane(door, drawn.half):
		for point: Vector2i in line:
			if drawn.at(point) != ROCK:
				mouth.append(point)
				break
			rock.append(point)
	return {&"rock": rock, &"mouth": mouth}


func points_of(marks: String, turn := 0) -> Array[Vector2i]:
	return grid(turn).points_of(marks)


## Everything that would make a bad room of it. Empty for a drawing that can be played.
func problems() -> Array[String]:
	var found := unread.duplicate()
	if not SIZES.has(size):
		found.append("no size is called %s" % size)
		return found
	var wide := LONG if size == &"long" else SIZE
	if rows.size() != SIZE or Array(rows).any(func(row: String) -> bool: return row.length() != wide):
		found.append("a %s drawing is %d rows of %d marks" % [size, SIZE, wide])
		return found
	for row: String in rows:
		for mark: String in row:
			if not MARKS.contains(mark):
				found.append("no mark is %s" % mark)
				return found
	if biomes.is_empty():
		found.append("it lies in no biome")
	if doors.is_empty():
		found.append("no way leads in")
	if weight <= 0.0:
		found.append("its weight is more than nothing")
	var drawn := grid()
	var lying := drawn.half
	var open := drawn.points_of(MARKS.replace(ROCK, "").replace(INNER, ""))
	if open.is_empty():
		found.append("it has no floor")
		return found
	if _reached(open[0], func(point: Vector2i) -> bool: return is_floor(drawn.at(point))).size() != open.size():
		found.append("a part of its floor cannot be reached")
	# Rock that the rock around the room does not reach stands in the room: it is drawn as INNER, so no way is cut through it.
	var outer := _reached(-lying - Vector2i.ONE, func(point: Vector2i) -> bool: return absi(point.x) <= lying.x + 1 and absi(point.y) <= lying.y + 1 and drawn.at(point) == ROCK)
	for point: Vector2i in drawn.points_of(ROCK):
		if not outer.has(point):
			found.append("rock inside the room is drawn as %s, not %s: %s" % [INNER, ROCK, point + lying])
			break
	var mouths: Array[Vector2i] = []
	for door: Vector2i in doors:
		var way := way_in(drawn, door)
		var side := side_of(door, lying)
		var name_of := "%s at %s" % [SIDE_NAMES[SIDES.find(side)], door + lying] if size == &"long" else SIDE_NAMES[SIDES.find(side)]
		if way.mouth.size() != RoomPlan.WAY or way.mouth.any(func(point: Vector2i) -> bool: return not is_floor(drawn.at(point))):
			found.append("the way in from %s does not come to floor" % name_of)
		mouths.append_array(way.mouth)
		# The rock a way is cut through has rock beside it, or the way would lie open to the room along its side.
		var across := Vector2i(absi(side.y), absi(side.x))
		var lines: Array = lane(door, lying).reduce(func(every: Array, line: Array) -> Array: return every + line, [])
		for point: Vector2i in way.rock:
			for beside: Vector2i in [point + across, point - across]:
				if not lines.has(beside) and drawn.at(beside) != ROCK:
					found.append("the way in from %s has floor beside it before it comes to the room" % name_of)
					break
	var fights := GROUPS_IN[size] > 0
	for point: Vector2i in drawn.points_of(MIRE + PLATE):
		if not fights or teaches > 0:
			found.append("mud and spikes lie only where the dead wait, and not in a lesson")
			break
		if mouths.any(func(mouth: Vector2i) -> bool: return _apart(mouth, point) < HAZARD_FREE):
			found.append("mud or spikes within %d blocks of a door: %s" % [HAZARD_FREE, point + lying])
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				if not is_floor(drawn.at(point + Vector2i(x, y))):
					found.append("mud or spikes against rock: %s" % [point + lying])
	for point: Vector2i in drawn.points_of(THING_MARKS):
		var mark := drawn.at(point)
		if not things.has(mark):
			found.append("%s stands for nothing: name it in things" % mark)
			break
		if mouths.any(func(mouth: Vector2i) -> bool: return _apart(mouth, point) < HAZARD_FREE):
			found.append("a thing stands within %d blocks of a door: %s" % [HAZARD_FREE, point + lying])
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				if not is_floor(drawn.at(point + Vector2i(x, y))) or Vector2i(x, y) != Vector2i.ZERO and THING_MARKS.contains(drawn.at(point + Vector2i(x, y))):
					found.append("a thing has open floor all around it: %s" % [point + lying])
	for mark: String in things:
		if not THING_MARKS.contains(mark) or mark.length() != 1:
			found.append("a thing's mark is one of %s" % THING_MARKS)
		if not THINGS.has(things[mark]):
			found.append("no thing is called %s" % things[mark])
	for mark: String in GROUPS:
		var spots := drawn.points_of(mark)
		if spots.size() > 1:
			found.append("group %s stands in two places" % mark)
		if not spots.is_empty() and mouths.any(func(mouth: Vector2i) -> bool: return _apart(mouth, spots[0]) < GROUP_FREE):
			found.append("group %s stands within %d blocks of a door" % [mark, GROUP_FREE])
	if not fights and (not sets.is_empty() or not drawn.points_of(GROUPS + GRAVE).is_empty()):
		found.append("nobody waits in a room of this size")
	if fights and sets.is_empty():
		found.append("it has no set of the dead")
	for one: Dictionary in sets:
		if one.size() < GROUPS_IN[size]:
			found.append("a set of a %s room has %d groups at least" % [size, GROUPS_IN[size]])
		for mark: String in one:
			if not GROUPS.contains(mark) or drawn.points_of(mark).is_empty():
				found.append("a set names group %s, which is not drawn" % mark)
			if not ROLES.has(one[mark]):
				found.append("no group is called %s" % one[mark])
	if size == &"side" and drawn.points_of(HOLDS).size() != 1:
		found.append("a side room has one %s, where what it holds lies" % HOLDS)
	if teaches > 0 and size != &"fight":
		found.append("a lesson is a fight room")
	if size == &"boss":
		for x: int in range(-ARENA_FREE, ARENA_FREE + 1):
			for y: int in range(-ARENA_FREE, ARENA_FREE + 1):
				if Vector2(x, y).length() <= ARENA_FREE and drawn.at(Vector2i(x, y)) != FLOOR:
					found.append("the middle of an arena is open floor, %d blocks around: %s" % [ARENA_FREE, Vector2i(x, y) + lying])
					return found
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


## A bare room of this size, for when no drawing can be used: open floor, and as many hordes as a set has at least.
## An arena is round, as it always was.
static func plain(p_size: StringName) -> RoomTemplate:
	var made := RoomTemplate.new()
	made.name = "plain"
	made.size = p_size
	made.biomes.assign(BIOMES.values())
	var wide := LONG if p_size == &"long" else SIZE
	var edge := 2 if p_size == &"start" or p_size == &"side" else 0
	for y: int in SIZE:
		var row := ""
		for x: int in wide:
			var inside := mini(mini(x, y), mini(wide - 1 - x, SIZE - 1 - y)) >= edge
			# A way's width around each door stays open, whatever is cut off the corners.
			var in_lane := absi(y - HALF) <= 1 or range(HALF, wide, RoomPlan.STEP).any(func(door: int) -> bool: return absi(x - door) <= 1)
			if p_size == &"boss":
				inside = Vector2(x - HALF, y - HALF).length() <= DungeonMap.ARENA
			var mark := FLOOR if inside or in_lane else ROCK
			if p_size == &"side" and x == HALF and y == HALF:
				mark = HOLDS
			row += mark
		made.rows.append(row)
	made._read_doors()
	var one := {}
	for i: int in GROUPS_IN[p_size]:
		var spot: Vector2i = [Vector2i(2, 2), Vector2i(wide - 3, 8), Vector2i(wide - 3, 2), Vector2i(2, 8)][i]
		made.rows[spot.y] = made.rows[spot.y].substr(0, spot.x) + GROUPS[i] + made.rows[spot.y].substr(spot.x + 1)
		one[GROUPS[i]] = &"horde"
	if not one.is_empty():
		made.sets.append(one)
	return made
