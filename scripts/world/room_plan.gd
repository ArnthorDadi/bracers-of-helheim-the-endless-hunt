class_name RoomPlan
extends RefCounted
## Which rooms a floor has and which lead to which, grown anew each time as in The Binding of Isaac: from the start, one
## room at a time, each beside just one that stands. So the floor branches, and its branches end. The boss waits at the end that
## lies furthest in, the side rooms are other ends, and DungeonMap cuts it all into the rock.

enum Kind { START, FIGHT, SIDE, BOSS }


class Room:
	var kind: Kind
	## Where it stands on the coarse grid, and how many rooms he goes through from the start to come here. A long room
	## stands on two places: `place` is the first of them.
	var place: Vector2i
	var places: Array[Vector2i] = []
	var far := 0
	## The middle of each of its places, its own middle, and how many blocks its drawing reaches from there to each side.
	var centres: Array[Vector2i] = []
	var at: Vector2i
	var half := Vector2i.ONE * RoomTemplate.HALF
	## The great room of the floor: more of the dead, and more waves of them.
	var great := false
	## The drawing it is laid from, and its marks as it lies here, turned.
	var template: RoomTemplate
	var drawn: RoomTemplate.Drawn
	## Which of the eight ways it lies (RoomTemplate.turned).
	var turn := 0
	## Where the ways come in: the middle block of each on the edge of its drawing, from its middle.
	var doors: Array[Vector2i] = []
	## The rock of its drawing that the ways into it are cut through, from its middle.
	var opened := {}
	## The first block of floor each way comes to, by its door.
	var mouths := {}
	## Where each group of the dead waits, and who they are: [cell, role].
	var groups: Array[Array] = []
	## What stands on its floor where it was drawn: [cell, name].
	var things: Array[Array] = []
	var _heart: Vector2i
	## How far from the first cell of its corner block what a room is known by stands: 2.4 cells from both walls.
	const CORNER_IN := 1.9
	var _corner := Vector2.INF

	## Its middle, in cells. It may be rock: `heart` never is.
	func middle() -> Vector2i:
		return at * DungeonMap.BLOCK

	func is_long() -> bool:
		return places.size() > 1

	## The mark of its drawing at this block. Rock all around it.
	func mark(block: Vector2i) -> String:
		return RoomTemplate.ROCK if drawn == null else drawn.at(block - at)

	func has_block(block: Vector2i) -> bool:
		var x := block.x - at.x + half.x
		var y := block.y - at.y + half.y
		return drawn != null and x >= 0 and y >= 0 and x <= half.x * 2 and y <= half.y * 2 and drawn.marks[y * (half.x * 2 + 1) + x] != RoomTemplate.ROCK_BYTE

	## Whether a way may be cut through this block: any outside its drawing, and inside it only the rock before a door.
	func lets_way(block: Vector2i) -> bool:
		var point := block - at
		return absi(point.x) > half.x or absi(point.y) > half.y or opened.has(point)

	## The drawing of `from`, turned so, with ways in at its doors.
	func lay(from: RoomTemplate, turned: int) -> void:
		template = from
		turn = turned
		drawn = from.grid(turn)
		half = drawn.half
		for door: Vector2i in doors:
			var way := RoomTemplate.way_in(drawn, door)
			for point: Vector2i in way.rock:
				opened[point] = true
			# Along the middle line of the three.
			mouths[door] = way.mouth[way.mouth.size() / 2] if not way.mouth.is_empty() else Vector2i.ZERO
		for mark: String in from.things:
			for point: Vector2i in drawn.points_of(mark):
				things.append([(at + point) * DungeonMap.BLOCK, from.things[mark]])
		var best := INF
		var back := INF
		for y: int in range(-half.y, half.y + 1):
			for x: int in range(-half.x, half.x + 1):
				var point := Vector2i(x, y)
				var mark := drawn.at(point)
				if mark == RoomTemplate.FLOOR and point.length_squared() < best:
					best = point.length_squared()
					_heart = (at + point) * DungeonMap.BLOCK
				if mark != RoomTemplate.FLOOR and mark != RoomTemplate.PROP:
					continue
				# In a corner at the back, out of every way: rock on both sides behind it, and open floor before it, so that
				# whoever walks there gets around what stands in it.
				var tucked := not RoomTemplate.is_floor(drawn.at(point + Vector2i.LEFT)) and not RoomTemplate.is_floor(drawn.at(point + Vector2i.UP))
				var open := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE].all(func(side: Vector2i) -> bool: return drawn.at(point + side) == RoomTemplate.FLOOR)
				var in_lane := doors.any(func(door: Vector2i) -> bool:
					var side := RoomTemplate.side_of(door, half)
					return absi((point.x - door.x) * absi(side.y) + (point.y - door.y) * absi(side.x)) <= RoomPlan.WAY / 2)
				if tucked and open and not in_lane and x + y + absi(x - y) * 0.01 < back:
					back = x + y + absi(x - y) * 0.01
					_corner = Vector2((at + point) * DungeonMap.BLOCK) + Vector2.ONE * CORNER_IN

	## The cells of the blocks that have one of these marks: the first of each block's four.
	func cells_of(marks: String) -> Array[Vector2i]:
		var found: Array[Vector2i] = []
		for point: Vector2i in drawn.points_of(marks) if drawn != null else []:
			found.append((at + point) * DungeonMap.BLOCK)
		return found

	## The middle of each way's mouth, where he first stands in the room. In cells, with fractions.
	func mouths_at() -> Array[Vector2]:
		var found: Array[Vector2] = []
		for door: Vector2i in mouths:
			found.append(Vector2((at + mouths[door]) * DungeonMap.BLOCK) + Vector2(0.5, 0.5))
		return found

	## Open floor as near its middle as there is, in cells.
	func heart() -> Vector2i:
		return middle() if drawn == null else _heart

	## Where what a side room holds lies.
	func holds() -> Vector2i:
		var lies := cells_of(RoomTemplate.HOLDS)
		return heart() if lies.is_empty() else lies[0]

	## Whether it has a corner at the back for something to know it by.
	func has_corner() -> bool:
		return _corner != Vector2.INF

	## In its far corner, the one at the top of the screen: what stands there hides nothing, and no way leads in.
	func far_corner() -> Vector2:
		return _corner


## Blocks from the middle of a room to the middle of the next.
const STEP := 14
## How wide the way between two rooms is, in blocks: a crowd has to get through.
const WAY := 3
## The most rooms side by side that the rock has space for.
const GRID := 7
## The boss is at least this many rooms from the start.
const BOSS_FAR := 3
## Fewer fights than this leave no branches to end in anything.
const LEAST_FIGHTS := 4
## Floors grown before one side room is given up. Nearly all are good within ten.
const TRIES := 400
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
## Of the floors that have two fights side by side for it, the share where the two are one long room.
const LONG_SHARE := 0.6
## A long room is not among the first he comes to.
const LONG_FAR := 2
## The rooms of the first hunt's lessons are the same for everyone as far in as this.
const TEACH_FAR := 3
## The roles every floor shows, where its drawings can: a stage is not without those who shoot because of the dice.
const SHOWN: Array[StringName] = [&"ranged", &"shields", &"wolves", &"bloated"]

## For the tool that takes pictures of one drawing: every room of its size is laid from it, turned so.
static var only: RoomTemplate
static var only_turn := -1

## The drawings laid on this floor: none comes twice while there are others.
var _used: Array[RoomTemplate] = []
## The names of those this hunt has had already: others come first.
var _seen: Array[String] = []
var _realm := Biome.Kind.BARROW
var _round := 1
var _teaching := false

var rooms: Array[Room] = []
## Pairs of rooms that a way joins.
var ways: Array[Vector2i] = []
## The blocks each way is cut from, and the door of each of its two rooms.
var _cuts: Array[Rect2i] = []
var _way_doors: Array[Array] = []
## The drawing each way is widened by. Null for a plain one.
var way_drawings: Array[WayTemplate] = []
## Blocks beside the ways that are floor too, and those of them where something stands against the wall.
var bays: Array[Vector2i] = []
var way_props: Array[Vector2i] = []
var _set_of := {}


## `side_rooms` is how many ends hold something, `fights` how many rooms hold the dead. The realm and the round say which
## drawings its rooms are laid from, `seen` which of them the hunt has had, and `teaching` that it is the first floor of
## one who is still taught.
func _init(rng: RandomNumberGenerator, side_rooms := 2, fights := 5, realm := Biome.Kind.BARROW, in_round := 1, seen: Array[String] = [], teaching := false) -> void:
	_realm = realm
	_round = in_round
	_seen = seen
	_teaching = teaching
	fights = maxi(fights, LEAST_FIGHTS)
	var places: Array[Vector2i] = []
	var kinds := {}
	for attempt: int in TRIES * (side_rooms + 1):
		if attempt > 0 and attempt % TRIES == 0:
			side_rooms -= 1
		places = _grow(rng, 2 + fights + side_rooms)
		kinds = _deal(places, side_rooms, rng)
		if not kinds.is_empty():
			break
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for place: Vector2i in places:
		low = low.min(place)
		high = high.max(place)
	var corner := (Vector2i.ONE * DungeonMap.BLOCKS - (high - low) * STEP) / 2
	var steps := _steps(places)
	var great := _busiest(places, kinds)
	var long := _long_pair(places, kinds, steps, great, rng)
	var room_of := {}
	for place: Vector2i in places:
		if room_of.has(place):
			continue
		var room := Room.new()
		room.place = place
		room.places = long.duplicate() if long.has(place) else ([place] as Array[Vector2i])
		room.far = steps[place]
		room.at = Vector2i.ZERO
		for part: Vector2i in room.places:
			room_of[part] = rooms.size()
			room.centres.append(corner + (part - low) * STEP)
			room.at += room.centres.back()
			room.far = mini(room.far, steps[part])
		room.at /= room.places.size()
		room.half = Vector2i.ONE * RoomTemplate.HALF + (room.centres.back() - room.centres[0]).abs() / 2
		room.kind = kinds.get(place, Kind.FIGHT)
		room.great = place == great
		rooms.append(room)
	for place: Vector2i in places:
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not room_of.has(place + side) or room_of[place + side] == room_of[place]:
				continue
			var one := rooms[room_of[place]]
			var other := rooms[room_of[place + side]]
			var from := corner + (place - low) * STEP
			var across := Vector2i(side.y, side.x)
			ways.append(Vector2i(room_of[place], room_of[place + side]))
			_cuts.append(Rect2i(from - across * (WAY / 2), side * STEP + Vector2i.ONE + across * (WAY - 1)))
			_way_doors.append([from - one.at + side * RoomTemplate.HALF, from + side * STEP - other.at - side * RoomTemplate.HALF])
			one.doors.append(_way_doors.back()[0])
			other.doors.append(_way_doors.back()[1])
	for room: Room in rooms:
		_shape(room, rng)
	_spread(rng)
	_widen(rng)


## Two fights side by side that are laid as one long room, on some floors: not the great one, nor the first he comes to,
## nor where he is taught. Nothing on a floor without such two.
func _long_pair(places: Array[Vector2i], kinds: Dictionary, steps: Dictionary, great: Vector2i, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var pairs: Array[Array] = []
	var takes := func(place: Vector2i) -> bool: return places.has(place) and not kinds.has(place) and place != great and steps[place] >= LONG_FAR
	for place: Vector2i in places:
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if takes.call(place) and takes.call(place + side):
				pairs.append([place, place + side])
	var wanted := rng.randf() < LONG_SHARE
	var index := rng.randi()
	if pairs.is_empty() or not wanted or _teaching:
		return []
	var pair: Array[Vector2i] = []
	pair.assign(pairs[index % pairs.size()])
	return pair


## Places on the grid, the start first. A new one never closes a ring: it would touch two that stand.
static func _grow(rng: RandomNumberGenerator, count: int) -> Array[Vector2i]:
	var places: Array[Vector2i] = [Vector2i.ZERO]
	var low := Vector2i.ZERO
	var high := Vector2i.ZERO
	while places.size() < count:
		var place := places[rng.randi() % places.size()] + SIDES[rng.randi() % SIDES.size()]
		var reach := high.max(place) - low.min(place)
		if places.has(place) or _beside(place, places) != 1 or maxi(reach.x, reach.y) >= GRID:
			continue
		places.append(place)
		low = low.min(place)
		high = high.max(place)
	return places


static func _beside(place: Vector2i, places: Array[Vector2i]) -> int:
	return SIDES.filter(func(side: Vector2i) -> bool: return places.has(place + side)).size()


## Which place is what, for all but the fights. Nothing for a floor that has too few ends, or ends too near.
static func _deal(places: Array[Vector2i], side_rooms: int, rng: RandomNumberGenerator) -> Dictionary:
	var steps := _steps(places)
	var ends: Array[Vector2i] = []
	for place: Vector2i in places.slice(1):
		if _beside(place, places) == 1:
			ends.append(place)
	# He has a choice from the first step.
	if ends.size() < side_rooms + 1 or _beside(places[0], places) < 2:
		return {}
	var boss := ends[0]
	for end: Vector2i in ends:
		if steps[end] > steps[boss]:
			boss = end
	if steps[boss] < BOSS_FAR:
		return {}
	ends.erase(boss)
	var kinds := {places[0]: Kind.START, boss: Kind.BOSS}
	for i: int in side_rooms:
		kinds[ends.pop_at(rng.randi() % ends.size())] = Kind.SIDE
	return kinds


## Rooms from the start to each place.
static func _steps(places: Array[Vector2i]) -> Dictionary:
	var steps := {places[0]: 0}
	var next: Array[Vector2i] = [places[0]]
	for place: Vector2i in next:
		for side: Vector2i in SIDES:
			if places.has(place + side) and not steps.has(place + side):
				steps[place + side] = steps[place] + 1
				next.append(place + side)
	return steps


## The fight with the most ways out of it: the great room of the floor.
static func _busiest(places: Array[Vector2i], kinds: Dictionary) -> Vector2i:
	var best := places[0]
	var most := 0
	for place: Vector2i in places:
		if not kinds.has(place) and _beside(place, places) > most:
			best = place
			most = _beside(place, places)
	return best


## The rooms one way from this one.
func beside(room: Room) -> Array[Room]:
	var found: Array[Room] = []
	for way: Vector2i in ways:
		if rooms[way.x] == room:
			found.append(rooms[way.y])
		elif rooms[way.y] == room:
			found.append(rooms[way.x])
	return found


## The drawings this floor is laid from, by name.
func drawings() -> Array[String]:
	var names: Array[String] = []
	for room: Room in rooms:
		names.append(room.template.name)
	return names


## Which drawing a room is laid from, how it is turned, and which of its sets of the dead wait in it.
func _shape(room: Room, rng: RandomNumberGenerator) -> void:
	var size: StringName = {Kind.START: &"start", Kind.SIDE: &"side", Kind.BOSS: &"boss", Kind.FIGHT: &"long" if room.is_long() else &"great" if room.great else &"fight"}[room.kind]
	var lies := func(one: RoomTemplate) -> bool: return one.size == size and not one.turns_for(room.doors, room.half).is_empty()
	var any := RoomTemplate.all().filter(func(one: RoomTemplate) -> bool: return one.teaches == 0 and lies.call(one))
	var fitting := any.filter(func(one: RoomTemplate) -> bool: return one.fits(_realm, _round))
	if fitting.is_empty():
		fitting = any
	# What neither this floor nor this hunt has had, then what this floor has not, then whatever fits.
	var fresh := fitting.filter(func(one: RoomTemplate) -> bool: return not _used.has(one))
	var unseen := fresh.filter(func(one: RoomTemplate) -> bool: return not _seen.has(one.name))
	var pool := unseen if not unseen.is_empty() else fresh if not fresh.is_empty() else fitting
	var drawing: RoomTemplate = RoomTemplate.plain(size) if pool.is_empty() else _pick(pool, rng)
	var turns := drawing.turns_for(room.doors, room.half)
	var turn := turns[rng.randi() % turns.size()]
	var dead := rng.randi()
	# A lesson is the same for everyone: the first drawing made for a room so far in, as it lies first, with its first set.
	var lessons := RoomTemplate.all().filter(func(one: RoomTemplate) -> bool: return one.teaches == clampi(room.far, 1, TEACH_FAR) and lies.call(one))
	if _teaching and size == &"fight" and not lessons.is_empty():
		var untaught := lessons.filter(func(one: RoomTemplate) -> bool: return not _used.has(one))
		drawing = lessons[0] if untaught.is_empty() else untaught[0]
		turn = drawing.turns_for(room.doors, room.half)[0]
		dead = 0
	if only != null and only.size == size and lies.call(only):
		drawing = only
		turns = only.turns_for(room.doors, room.half)
		turn = only_turn if turns.has(only_turn) else turns[rng.randi() % turns.size()]
	_used.append(drawing)
	room.lay(drawing, turn)
	if not drawing.sets.is_empty():
		_seat(room, dead % drawing.sets.size())


## One of these by the dice, each as often as its weight says.
static func _pick(pool: Array, rng: RandomNumberGenerator) -> RoomTemplate:
	var whole := 0.0
	for one: RoomTemplate in pool:
		whole += one.weight
	var at := rng.randf() * whole
	for one: RoomTemplate in pool:
		at -= one.weight
		if at < 0.0:
			return one
	return pool.back()


## This set of its drawing waits in the room.
func _seat(room: Room, which: int) -> void:
	_set_of[room] = which
	room.groups.clear()
	var dead: Dictionary = room.template.sets[which]
	var marks := dead.keys()
	marks.sort()
	for mark: String in marks:
		room.groups.append([room.cells_of(mark)[0], dead[mark]])


## Every role in SHOWN waits somewhere on the floor, if a drawing that lies here has a set with it: a room takes another
## of its sets, but never one that takes the only group of another role from the floor. Not in a lesson.
func _spread(rng: RandomNumberGenerator) -> void:
	var taking := rooms.filter(func(room: Room) -> bool: return _set_of.has(room) and room.template.teaches == 0)
	var order: Array = range(taking.size())
	for i: int in range(order.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept
	for role: StringName in SHOWN:
		if _rooms_with(role) > 0:
			continue
		for i: int in order:
			var room: Room = taking[i]
			var was: Dictionary = room.template.sets[_set_of[room]]
			var given := -1
			for which: int in room.template.sets.size():
				var one: Dictionary = room.template.sets[which]
				if one.values().has(role) and SHOWN.all(func(other: StringName) -> bool: return one.values().has(other) or not was.values().has(other) or _rooms_with(other) > 1):
					given = which
					break
			if given >= 0:
				_seat(room, given)
				break


func _rooms_with(role: StringName) -> int:
	return rooms.filter(func(room: Room) -> bool: return room.groups.any(func(group: Array) -> bool: return group[1] == role)).size()


## Some of the ways between the rooms where he fights are laid from a drawing too: a bay to each side, a niche with
## something in it. Never the way to a side room or the boss: a light lies across those.
func _widen(rng: RandomNumberGenerator) -> void:
	var drawn := WayTemplate.all()
	for i: int in ways.size():
		var drawing: WayTemplate = null
		var flip := Vector2i(rng.randi() % 2, rng.randi() % 2)
		var chosen := rng.randf()
		var ends := [rooms[ways[i].x], rooms[ways[i].y]]
		if not drawn.is_empty() and ends.all(func(room: Room) -> bool: return room.kind == Kind.START or room.kind == Kind.FIGHT):
			drawing = WayTemplate.pick(drawn, chosen)
		way_drawings.append(drawing)
		if drawing == null:
			continue
		var cut := _cuts[i]
		var along := Vector2i.RIGHT if cut.size.x > cut.size.y else Vector2i.DOWN
		var across := Vector2i(along.y, along.x)
		# The first block past the drawing of the room it leaves, on the middle line.
		var from := cut.position + across * (WAY / 2) + along * (RoomTemplate.HALF + 1)
		for point: Vector2i in drawing.points_of(WayTemplate.FLOOR + WayTemplate.PROP):
			var block := from + along * (WayTemplate.LONG - 1 - point.x if flip.x == 1 else point.x) + across * (-point.y if flip.y == 1 else point.y)
			bays.append(block)
			if drawing.at(point) == WayTemplate.PROP:
				way_props.append(block)


func of_kind(kind: Kind) -> Array[Room]:
	return rooms.filter(func(room: Room) -> bool: return room.kind == kind)


## The blocks a way is cut from: straight, from the middle of one room's place to the middle of the other's.
func cut_of(way: Vector2i) -> Rect2i:
	return _cuts[ways.find(way)]


## The middle of the way into a room at an end, a side room or the boss's: in the rock between it and the room it hangs
## on. In cells.
func door_of(end: Room) -> Vector2:
	for i: int in ways.size():
		var one := rooms[ways[i].x]
		var other := rooms[ways[i].y]
		if one != end and other != end:
			continue
		var cut := _cuts[i]
		var along := 0 if cut.size.x > cut.size.y else 1
		var door := Vector2(cut.get_center() * DungeonMap.BLOCK) + Vector2(0.5, 0.5)
		# Halfway between the two walls it goes through.
		door[along] = ((one.at + one.mouths[_way_doors[i][0]])[along] + (other.at + other.mouths[_way_doors[i][1]])[along]) * DungeonMap.BLOCK / 2.0 + 0.5
		return door
	return Vector2(end.middle())


## Just outside the room at an end, in the way to it: where its bars stand. In cells.
func gate_of(end: Room) -> Vector2:
	if end.doors.is_empty():
		return Vector2(end.middle())
	var door := end.doors[0]
	return Vector2((end.at + door + RoomTemplate.side_of(door, end.half)) * DungeonMap.BLOCK) + Vector2(0.5, 0.5)
