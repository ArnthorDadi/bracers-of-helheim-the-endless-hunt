class_name RoomPlan
extends RefCounted
## Which rooms a map has and which lead to which: a few plans, each drawn by hand, turned and mirrored so none
## is known beforehand. In every plan two ways lead from the start to the boss, and whatever does not lead
## there holds something. DungeonMap cuts the plan into the rock.

enum Kind { START, FIGHT, SIDE, BOSS }
enum Layout {
	## Two ways from the start itself. They meet at the boss.
	LOOP,
	## One room, and then the way parts.
	FORK,
	## A great room in the middle that everything hangs on.
	HUB,
}


class Room:
	var kind: Kind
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
## Every plan: [rooms by their place on a coarse grid, start first and boss last], [which lead to which],
## [places for side rooms, each with the room it hangs on].
const PLANS: Array[Array] = [
	[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[[0, 1], [1, 2], [2, 5], [0, 3], [3, 4], [4, 5]],
		[[Vector2i(1, -1), 1], [Vector2i(3, 0), 2], [Vector2i(0, 2), 3], [Vector2i(1, 2), 4]]],
	[[Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 0)],
		[[0, 1], [1, 2], [2, 3], [3, 6], [1, 4], [4, 5], [5, 6]],
		[[Vector2i(1, 2), 1], [Vector2i(0, 0), 2], [Vector2i(2, 2), 4], [Vector2i(4, 1), 5]]],
	[[Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(2, 1), Vector2i(2, 0)],
		[[0, 1], [1, 2], [1, 3], [2, 4], [3, 4]],
		[[Vector2i(1, 2), 1], [Vector2i(1, -1), 2], [Vector2i(3, 1), 3]]],
]
## Rocks to fight around, clear of the ways in and of the far corner.
const ROCKS: Array[Array] = [
	[], [Vector2i(0, 0)], [Vector2i(2, 2)], [Vector2i(2, -2), Vector2i(-2, 2)], [Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)],
]

var layout: Layout
var rooms: Array[Room] = []
## Pairs of rooms that a way joins.
var ways: Array[Vector2i] = []


## `side_rooms` is how many hang on the way, for as many as the plan has places.
func _init(rng: RandomNumberGenerator, side_rooms := 2) -> void:
	layout = rng.randi() % Layout.size() as Layout
	var plan: Array = PLANS[layout]
	var places: Array = plan[0].duplicate()
	for way: Array in plan[1]:
		ways.append(Vector2i(way[0], way[1]))
	var boss := places.size() - 1
	var sides: Array = plan[2].duplicate()
	for i: int in mini(side_rooms, sides.size()):
		var side: Array = sides.pop_at(rng.randi() % sides.size())
		ways.append(Vector2i(side[1], places.size()))
		places.append(side[0])
	var flip := Vector2i(1 if rng.randf() < 0.5 else -1, 1 if rng.randf() < 0.5 else -1)
	var swap := rng.randf() < 0.5
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for i: int in places.size():
		var place: Vector2i = places[i] * flip
		places[i] = Vector2i(place.y, place.x) if swap else place
		low = low.min(places[i])
		high = high.max(places[i])
	var corner := (Vector2i.ONE * DungeonMap.BLOCKS - (high - low) * STEP) / 2
	for i: int in places.size():
		var room := Room.new()
		room.at = corner + ((places[i] as Vector2i) - low) * STEP
		room.kind = Kind.START if i == 0 else Kind.BOSS if i == boss else Kind.SIDE if i > boss else Kind.FIGHT
		rooms.append(room)
		_shape(room, layout == Layout.HUB and i == 1, rng)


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
