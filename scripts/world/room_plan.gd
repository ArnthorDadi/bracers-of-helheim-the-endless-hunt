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
	## Its middle, and how many blocks its drawing reaches from there to each side. The boss's arena has none.
	var at: Vector2i
	var half: Vector2i
	## The great room of the floor: more of the dead, and more waves of them.
	var great := false
	## The drawing it is laid from, and its marks as it lies here, turned.
	var template: RoomTemplate
	var grid: PackedByteArray = []
	## The rock of its drawing that the ways into it are cut through, from its middle.
	var opened := {}
	## How far its floor reaches along the middle of each side a way comes in from, in blocks.
	var reach := {}
	## Where each group of the dead waits, and who they are: [cell, role].
	var groups: Array[Array] = []
	var _heart: Vector2i
	## How far from the first cell of its corner block what a room is known by stands: 2.4 cells from both walls.
	const CORNER_IN := 1.9
	var _corner := Vector2.INF

	## Its middle, in cells. It may be rock: `heart` never is.
	func middle() -> Vector2i:
		return at * DungeonMap.BLOCK

	## The mark of its drawing at this block. Rock all around it.
	func mark(block: Vector2i) -> String:
		return RoomTemplate.ROCK if grid.is_empty() else RoomTemplate.at(grid, block - at)

	func has_block(block: Vector2i) -> bool:
		if grid.is_empty():
			return block == at
		var point := block - at
		return maxi(absi(point.x), absi(point.y)) <= RoomTemplate.HALF and grid[(point.y + RoomTemplate.HALF) * RoomTemplate.SIZE + point.x + RoomTemplate.HALF] != RoomTemplate.ROCK_BYTE

	## Whether a way may be cut through this block: any outside its drawing, and inside it only the rock before a door.
	func lets_way(block: Vector2i) -> bool:
		if grid.is_empty():
			return block != at
		var point := block - at
		return maxi(absi(point.x), absi(point.y)) > RoomTemplate.HALF or opened.has(point)

	## The drawing of `from`, turned so, with ways in from these sides.
	func lay(from: RoomTemplate, turn: int, needed: Array[Vector2i]) -> void:
		template = from
		grid = from.grid(turn)
		half = Vector2i.ONE * RoomTemplate.HALF
		for side: Vector2i in needed:
			var way := RoomTemplate.way_in(grid, side)
			for point: Vector2i in way.rock:
				opened[point] = true
			# Along the middle line of the three.
			var mouth: Vector2i = way.mouth[way.mouth.size() / 2] if not way.mouth.is_empty() else Vector2i.ZERO
			reach[side] = maxi(absi(mouth.x), absi(mouth.y))
		var best := INF
		var back := INF
		for y: int in range(-RoomTemplate.HALF, RoomTemplate.HALF + 1):
			for x: int in range(-RoomTemplate.HALF, RoomTemplate.HALF + 1):
				var point := Vector2i(x, y)
				var drawn := RoomTemplate.at(grid, point)
				if drawn == RoomTemplate.FLOOR and point.length_squared() < best:
					best = point.length_squared()
					_heart = (at + point) * DungeonMap.BLOCK
				if drawn != RoomTemplate.FLOOR and drawn != RoomTemplate.PROP:
					continue
				# In a corner at the back, out of every way: rock on both sides behind it, and open floor before it, so that
				# whoever walks there gets around what stands in it.
				var tucked := not RoomTemplate.is_floor(RoomTemplate.at(grid, point + Vector2i.LEFT)) and not RoomTemplate.is_floor(RoomTemplate.at(grid, point + Vector2i.UP))
				var open := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE].all(func(side: Vector2i) -> bool: return RoomTemplate.at(grid, point + side) == RoomTemplate.FLOOR)
				if tucked and open and mini(absi(x), absi(y)) > RoomPlan.WAY / 2 and x + y + absi(x - y) * 0.01 < back:
					back = x + y + absi(x - y) * 0.01
					_corner = Vector2((at + point) * DungeonMap.BLOCK) + Vector2.ONE * CORNER_IN

	## The cells of the blocks that have one of these marks: the first of each block's four.
	func cells_of(marks: String) -> Array[Vector2i]:
		var found: Array[Vector2i] = []
		for i: int in grid.size():
			if marks.contains(char(grid[i])):
				found.append((at + Vector2i(i % RoomTemplate.SIZE, i / RoomTemplate.SIZE) - Vector2i.ONE * RoomTemplate.HALF) * DungeonMap.BLOCK)
		return found

	## Open floor as near its middle as there is, in cells.
	func heart() -> Vector2i:
		return middle() if grid.is_empty() else _heart

	## Where what a side room holds lies.
	func holds() -> Vector2i:
		var drawn := cells_of(RoomTemplate.HOLDS)
		return heart() if drawn.is_empty() else drawn[0]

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
## The drawings laid on this floor: none comes twice while there are others.
var _used: Array[RoomTemplate] = []
var _realm := Biome.Kind.BARROW
var _round := 1

var rooms: Array[Room] = []
## Pairs of rooms that a way joins.
var ways: Array[Vector2i] = []


## `side_rooms` is how many ends hold something, `fights` how many rooms hold the dead. The realm and the round say which
## drawings its rooms are laid from.
func _init(rng: RandomNumberGenerator, side_rooms := 2, fights := 5, realm := Biome.Kind.BARROW, in_round := 1) -> void:
	_realm = realm
	_round = in_round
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
		room.great = place == great
		var needed: Array[Vector2i] = []
		needed.assign(SIDES.filter(func(side: Vector2i) -> bool: return places.has(place + side)))
		_shape(room, needed, rng)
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


## Which drawing a room is laid from, how it is turned, and which of its sets of the dead wait in it. The arena is round,
## and DungeonMap's.
func _shape(room: Room, needed: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	if room.kind == Kind.BOSS:
		return
	var size: StringName = {Kind.START: &"start", Kind.SIDE: &"side", Kind.FIGHT: &"great" if room.great else &"fight"}[room.kind]
	var fitting := RoomTemplate.all().filter(func(one: RoomTemplate) -> bool: return one.size == size and one.fits(_realm, _round) and not one.turns_for(needed).is_empty())
	if fitting.is_empty():
		fitting = RoomTemplate.all().filter(func(one: RoomTemplate) -> bool: return one.size == size and not one.turns_for(needed).is_empty())
	var fresh := fitting.filter(func(one: RoomTemplate) -> bool: return not _used.has(one))
	var pool := fitting if fresh.is_empty() else fresh
	var drawing: RoomTemplate = RoomTemplate.plain(size) if pool.is_empty() else pool[rng.randi() % pool.size()]
	_used.append(drawing)
	var turns := drawing.turns_for(needed)
	var turn := turns[rng.randi() % turns.size()]
	room.lay(drawing, turn, needed)
	if drawing.sets.is_empty():
		return
	var dead: Dictionary = drawing.sets[rng.randi() % drawing.sets.size()]
	var marks := dead.keys()
	marks.sort()
	for mark: String in marks:
		room.groups.append([room.cells_of(mark)[0], dead[mark]])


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
			var step := Vector2i.ZERO
			step[along] = toward
			door[along] = (other.at[along] + toward * int(other.reach.get(step, 0)) + side.at[along] - toward * int(side.reach.get(-step, 0))) * DungeonMap.BLOCK / 2.0 + 0.5
			return door
	return Vector2(side.middle())
