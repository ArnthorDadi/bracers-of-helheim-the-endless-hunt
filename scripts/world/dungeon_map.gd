class_name DungeonMap
extends RefCounted
## A generated dungeon: rooms joined by corridors, on a grid of cells.
## The same seed always gives the same dungeon.

const SIZE := 76
## Half the diagonal of a cell on the ground.
const HALF := 44.0
## Length of a cell's side on the ground.
const SIDE := HALF * 1.41421356
const UNREACHED := -1

var rooms: Array[Rect2i] = []
var start_room := 0
var boss_room := 0
var _floor: PackedByteArray = []


func _init(map_seed: int, room_count: int = 11) -> void:
	_floor.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	_place_rooms(rng, room_count)
	for room: Rect2i in rooms:
		_carve(room)
		_add_pillars(room)
	_connect_rooms(rng)
	_choose_ends()


static func to_ground(cell: Vector2) -> Vector2:
	return Vector2((cell.x - cell.y) * HALF, (cell.x + cell.y) * HALF)


## Cell position with fractions. Whole numbers are cell centres.
static func to_grid(ground: Vector2) -> Vector2:
	return Vector2(ground.x + ground.y, ground.y - ground.x) / (2.0 * HALF)


static func to_cell(ground: Vector2) -> Vector2i:
	return Vector2i(to_grid(ground).round())


func is_floor(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < SIZE and cell.y < SIZE and _floor[cell.y * SIZE + cell.x] == 1


func is_blocked(ground: Vector2) -> bool:
	return not is_floor(to_cell(ground))


func room_center(index: int) -> Vector2:
	return to_ground(Vector2(rooms[index].get_center()))


## Random spot on open floor in a room.
func random_spot(index: int, rng: RandomNumberGenerator) -> Vector2:
	var room := rooms[index]
	for attempt: int in 30:
		var cell := Vector2i(rng.randi_range(room.position.x + 1, room.end.x - 2), rng.randi_range(room.position.y + 1, room.end.y - 2))
		if is_floor(cell):
			return to_ground(Vector2(cell))
	return room_center(index)


## Pushes a circle out of any walls it touches.
func constrain(ground: Vector2, radius: float) -> Vector2:
	var at := to_grid(ground)
	var reach := radius / SIDE
	for attempt: int in 2:
		var cell := Vector2i(at.round())
		if not is_floor(cell):
			return to_ground(Vector2(_nearest_floor(cell)))
		for dx: int in range(-1, 2):
			for dy: int in range(-1, 2):
				var other := cell + Vector2i(dx, dy)
				if is_floor(other):
					continue
				var corner := Vector2(other) - Vector2(0.5, 0.5)
				var closest := at.clamp(corner, corner + Vector2.ONE)
				var gap := at - closest
				if gap.length() < reach and gap != Vector2.ZERO:
					at = closest + gap.normalized() * reach
	return to_ground(at)


func has_line(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / (SIDE * 0.3))
	for i: int in range(1, steps + 1):
		if is_blocked(from.lerp(to, float(i) / steps)):
			return false
	return true


## Steps from every cell to `target`, as far out as `limit`.
func distance_field(target: Vector2i, limit: int = 100000) -> PackedInt32Array:
	var field: PackedInt32Array = []
	field.resize(SIZE * SIZE)
	field.fill(UNREACHED)
	if not is_floor(target):
		return field
	field[target.y * SIZE + target.x] = 0
	var queue: Array[Vector2i] = [target]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		var next := field[cell.y * SIZE + cell.x] + 1
		if next > limit:
			break
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var other := cell + side
			if is_floor(other) and field[other.y * SIZE + other.x] == UNREACHED:
				field[other.y * SIZE + other.x] = next
				queue.append(other)
	return field


## Direction to walk to get closer to the field's target. Zero when there is no way.
func follow(field: PackedInt32Array, ground: Vector2) -> Vector2:
	var cell := to_cell(ground)
	if not is_floor(cell) or field[cell.y * SIZE + cell.x] == UNREACHED:
		return Vector2.ZERO
	var best := cell
	var best_steps := field[cell.y * SIZE + cell.x]
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			var other := cell + Vector2i(dx, dy)
			# Both side cells must be open, or walkers clip the corner.
			if not is_floor(other) or not is_floor(cell + Vector2i(dx, 0)) or not is_floor(cell + Vector2i(0, dy)):
				continue
			var steps := field[other.y * SIZE + other.x]
			if steps != UNREACHED and steps < best_steps:
				best = other
				best_steps = steps
	return ground.direction_to(to_ground(Vector2(best)))


func _place_rooms(rng: RandomNumberGenerator, count: int) -> void:
	for attempt: int in 600:
		if rooms.size() >= count:
			return
		var size := Vector2i(rng.randi_range(7, 11), rng.randi_range(7, 11))
		var at := Vector2i(rng.randi_range(4, SIZE - size.x - 5), rng.randi_range(4, SIZE - size.y - 5))
		var room := Rect2i(at, size)
		if not rooms.any(func(other: Rect2i) -> bool: return other.grow(4).intersects(room)):
			rooms.append(room)


func _carve(area: Rect2i) -> void:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			_floor[y * SIZE + x] = 1


func _add_pillars(room: Rect2i) -> void:
	if mini(room.size.x, room.size.y) < 9:
		return
	for x: int in [room.position.x + 2, room.end.x - 3]:
		for y: int in [room.position.y + 2, room.end.y - 3]:
			_floor[y * SIZE + x] = 0


## Joins every room to its nearest joined neighbour, then adds a few loops.
func _connect_rooms(rng: RandomNumberGenerator) -> void:
	var joined: Array[int] = [0]
	while joined.size() < rooms.size():
		var best := Vector2i(-1, -1)
		var best_distance := INF
		for a: int in joined:
			for b: int in rooms.size():
				var distance := Vector2(rooms[a].get_center()).distance_to(rooms[b].get_center())
				if not joined.has(b) and distance < best_distance:
					best = Vector2i(a, b)
					best_distance = distance
		joined.append(best.y)
		_dig(rooms[best.x].get_center(), rooms[best.y].get_center(), rng.randf() < 0.5)
	for i: int in 2:
		_dig(rooms[rng.randi() % rooms.size()].get_center(), rooms[rng.randi() % rooms.size()].get_center(), true)


func _dig(from: Vector2i, to: Vector2i, x_first: bool) -> void:
	var turn := Vector2i(to.x, from.y) if x_first else Vector2i(from.x, to.y)
	for leg: Array in [[from, turn], [turn, to]]:
		var a: Vector2i = leg[0]
		var b: Vector2i = leg[1]
		_carve(Rect2i(mini(a.x, b.x), mini(a.y, b.y), absi(a.x - b.x) + 1, absi(a.y - b.y) + 1).grow(1))


## Start and boss go as far apart as the dungeon allows.
func _choose_ends() -> void:
	start_room = _farthest_room(0)
	boss_room = _farthest_room(start_room)
	var bounds := Rect2i(3, 3, SIZE - 6, SIZE - 6)
	rooms[boss_room] = rooms[boss_room].grow(2).intersection(bounds)
	_carve(rooms[boss_room])


func _farthest_room(from: int) -> int:
	var field := distance_field(rooms[from].get_center())
	var best := from
	var best_steps := 0
	for i: int in rooms.size():
		var center := rooms[i].get_center()
		var steps := field[center.y * SIZE + center.x]
		if steps > best_steps:
			best = i
			best_steps = steps
	return best


func _nearest_floor(cell: Vector2i) -> Vector2i:
	for reach: int in range(1, SIZE):
		for dx: int in range(-reach, reach + 1):
			for dy: int in range(-reach, reach + 1):
				if maxi(absi(dx), absi(dy)) == reach and is_floor(cell + Vector2i(dx, dy)):
					return cell + Vector2i(dx, dy)
	return cell
