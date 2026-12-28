class_name RoomPlan
extends RefCounted
## Which rooms a floor has and which lead to which, grown anew each time as in The Binding of Isaac: from the start, one
## room at a time, each beside just one that stands. So the floor branches, and its branches end. The boss waits at the end that
## lies furthest in, the side rooms are other ends, and DungeonMap cuts it all into the rock.

enum Kind { START, FIGHT, SIDE, BOSS }


class Room:
	var kind: Kind
	## Where it stands on the coarse grid, and how many rooms he goes through from the start to come here.
	var place: Vector2i
	var far := 0
	## Its middle, and how many blocks it reaches from there to each side.
	var at: Vector2i
	var half: Vector2i
	## How many blocks each corner is cut off.
	var cut: int
	## Blocks of rock on its floor, from its middle.
	var rocks: Array = []

	## Its middle, in cells.
	func middle() -> Vector2i:
		return at * DungeonMap.BLOCK

	func has_block(block: Vector2i) -> bool:
		var in_from := half - (block - at).abs()
		return in_from.x >= 0 and in_from.y >= 0 and in_from.x + in_from.y >= cut

	## Before its far corner, the one at the top of the screen: what stands there hides nothing, and no way leads in.
	func far_corner() -> Vector2:
		return Vector2((at - half) * DungeonMap.BLOCK) + Vector2.ONE * (cut + 2.4)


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
## Rocks to fight around, clear of the ways in and of the far corner.
const ROCKS: Array[Array] = [
	[], [Vector2i(0, 0)], [Vector2i(2, 2)], [Vector2i(2, -2), Vector2i(-2, 2)], [Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)],
]

var rooms: Array[Room] = []
## Pairs of rooms that a way joins.
var ways: Array[Vector2i] = []


## `side_rooms` is how many ends hold something, `fights` how many rooms hold the dead.
func _init(rng: RandomNumberGenerator, side_rooms := 2, fights := 5) -> void:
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
	for place: Vector2i in places:
		var room := Room.new()
		room.place = place
		room.far = steps[place]
		room.at = corner + (place - low) * STEP
		room.kind = kinds.get(place, Kind.FIGHT)
		rooms.append(room)
		_shape(room, place == great, rng)
	for i: int in places.size():
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var other := places.find(places[i] + side)
			if other >= 0:
				ways.append(Vector2i(i, other))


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


## How large a room is, where exactly it lies, and what stands on its floor. About a screen, whatever it is.
func _shape(room: Room, great: bool, rng: RandomNumberGenerator) -> void:
	match room.kind:
		Kind.BOSS:
			# The arena is round, and DungeonMap's.
			return
		Kind.SIDE:
			room.half = Vector2i(3, 3)
			room.cut = rng.randi_range(1, 2)
		Kind.START:
			room.half = Vector2i(4, 4)
			room.cut = rng.randi_range(2, 3)
		Kind.FIGHT:
			room.half = Vector2i(5, 5) if great else [Vector2i(4, 4), Vector2i(5, 4), Vector2i(4, 5)][rng.randi() % 3]
			room.cut = rng.randi_range(0, 3)
			room.rocks = ROCKS[ROCKS.size() - 1 if great else rng.randi() % ROCKS.size()]
	# The smaller ones have room to lie a little out of line.
	if room.half.x < 5 and room.half.y < 5:
		room.at += Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))


func of_kind(kind: Kind) -> Array[Room]:
	return rooms.filter(func(room: Room) -> bool: return room.kind == kind)


## The blocks a way is cut from: straight, from the middle of one room to the middle of the other.
func cut_of(way: Vector2i) -> Rect2i:
	var from := rooms[way.x].at
	var to := rooms[way.y].at
	var along := Vector2i.AXIS_X if absi(to.x - from.x) > absi(to.y - from.y) else Vector2i.AXIS_Y
	var across := 1 - along
	# A gate stands square before the arena. Between two rooms the way lies halfway between their middles.
	var line := (from[across] + to[across]) / 2
	if rooms[way.x].kind == Kind.BOSS:
		line = from[across]
	elif rooms[way.y].kind == Kind.BOSS:
		line = to[across]
	var cut := Rect2i()
	cut.position[along] = mini(from[along], to[along])
	cut.size[along] = absi(to[along] - from[along]) + 1
	cut.position[across] = line - WAY / 2
	cut.size[across] = WAY
	return cut


## The middle of the way from a side room to the room it hangs on: in the rock between them. In cells.
func door_of(side: Room) -> Vector2:
	for way: Vector2i in ways:
		if rooms[way.x] == side or rooms[way.y] == side:
			var other := rooms[way.y] if rooms[way.x] == side else rooms[way.x]
			var cut := cut_of(way)
			var along := 0 if cut.size.x > cut.size.y else 1
			var toward := signi(side.at[along] - other.at[along])
			var door := Vector2(cut.get_center() * DungeonMap.BLOCK) + Vector2(0.5, 0.5)
			# Halfway between the two walls it goes through.
			door[along] = (other.at[along] + toward * other.half[along] + side.at[along] - toward * side.half[along]) * DungeonMap.BLOCK / 2.0 + 0.5
			return door
	return Vector2(side.middle())
