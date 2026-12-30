class_name DungeonMap
extends RefCounted
## A generated floor on a grid of cells: rooms, and the ways between them.
## The same seed always gives the same dungeon.

const SIZE := BLOCKS * BLOCK
## Half the diagonal of a cell on the ground.
const HALF := 44.0
## Length of a cell's side on the ground.
const SIDE := HALF * 1.41421356
const UNREACHED := -1

## Shapes are laid out in blocks of 2x2 cells, so nothing is ever too thin to walk through.
const BLOCK := 2
## Blocks along each side of the grid.
const BLOCKS := 103
## Blocks around the edge that always stay solid.
const RIM := 2
## Radius of the boss's arena, and of the solid ring around it. In blocks, like all sizes below.
const ARENA := 5.4
const ARENA_WALL := 2.0
## How far things that stand on the floor keep the player from their middle.
const PROP_RADIUS := 40.0
## Room for a walker beside one of them.
const PROP_BERTH := 16.0

## Cells.
var start: Vector2i
var arena: Vector2i
## Round things that stand on the floor, by their middle on the ground.
var props: PackedVector2Array = []
## The cells whose middle nobody can stand on for one of them, and how many of them that was gathered from.
var _propped := {}
var _props_known := 0
var plan: RoomPlan
var _floor: PackedByteArray = []


func _init(map_seed: int, side_rooms := 2, fights := 5) -> void:
	_floor.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	_cut_rooms(rng, side_rooms, fights)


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


func start_at() -> Vector2:
	return to_ground(Vector2(start))


func boss_at() -> Vector2:
	return to_ground(Vector2(arena))


func in_arena(cell: Vector2i) -> bool:
	return is_floor(cell) and Vector2(cell / BLOCK - arena / BLOCK).length() <= ARENA


## The floor cells just outside the arena that touch it: its gates.
func gates() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var reach := int((ARENA + ARENA_WALL + 1.0) * BLOCK)
	for x: int in range(arena.x - reach, arena.x + reach + 1):
		for y: int in range(arena.y - reach, arena.y + reach + 1):
			var cell := Vector2i(x, y)
			if not is_floor(cell) or in_arena(cell):
				continue
			for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				if in_arena(cell + side):
					found.append(cell)
					break
	return found


## Pushes a circle out of any walls it touches.
func constrain(ground: Vector2, radius: float) -> Vector2:
	for prop: Vector2 in props:
		if ground.distance_to(prop) < PROP_RADIUS + radius:
			ground = prop + prop.direction_to(ground) * (PROP_RADIUS + radius)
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


## Every cell the line crosses is looked at, so it cannot slip past a wall's corner
## that an arrow or a hammer on the same line would hit.
func has_line(from: Vector2, to: Vector2) -> bool:
	# Cells are centred on whole numbers; shifted by half, each is one unit square.
	var at := to_grid(from) + Vector2(0.5, 0.5)
	var end := to_grid(to) + Vector2(0.5, 0.5)
	var cell := Vector2i(at.floor())
	var last := Vector2i(end.floor())
	var way := end - at
	var step := Vector2i(signi(int(signf(way.x))), signi(int(signf(way.y))))
	# How far along the line, from 0 to 1, the next crossing of each kind lies, and the gap between them.
	var gap := Vector2(absf(1.0 / way.x) if way.x != 0.0 else INF, absf(1.0 / way.y) if way.y != 0.0 else INF)
	var next := Vector2(
		((cell.x + 1.0 - at.x) if step.x > 0 else (at.x - cell.x)) * gap.x if way.x != 0.0 else INF,
		((cell.y + 1.0 - at.y) if step.y > 0 else (at.y - cell.y)) * gap.y if way.y != 0.0 else INF)
	for crossing: int in SIZE * 2:
		if not is_floor(cell):
			return false
		if cell == last or minf(next.x, next.y) > 1.0:
			return true
		if next.x < next.y:
			cell.x += step.x
			next.x += gap.x
		else:
			cell.y += step.y
			next.y += gap.y
	return false


## Whether something round stands in the middle of this cell.
func _is_propped(cell: Vector2i) -> bool:
	if _props_known != props.size():
		_props_known = props.size()
		_propped.clear()
		for prop: Vector2 in props:
			var middle := to_cell(prop)
			for dx: int in range(-1, 2):
				for dy: int in range(-1, 2):
					var near := middle + Vector2i(dx, dy)
					if to_ground(Vector2(near)).distance_to(prop) < PROP_RADIUS + PROP_BERTH:
						_propped[near] = true
	return _propped.has(cell)


## Steps from every cell to `target`, as far out as `limit`: around what stands on the floor wherever there is a way around.
func distance_field(target: Vector2i, limit: int = 100000) -> PackedInt32Array:
	var field: PackedInt32Array = []
	field.resize(SIZE * SIZE)
	field.fill(UNREACHED)
	if not is_floor(target):
		return field
	field[target.y * SIZE + target.x] = 0
	var queue: Array[Vector2i] = [target]
	# Through these only once everything else is reached.
	var last: Array[Vector2i] = []
	var head := 0
	while head < queue.size() or not last.is_empty():
		if head == queue.size():
			queue.append_array(last)
			last.clear()
		var cell := queue[head]
		head += 1
		var next := field[cell.y * SIZE + cell.x] + 1
		if next > limit:
			break
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var other := cell + side
			if is_floor(other) and field[other.y * SIZE + other.x] == UNREACHED:
				field[other.y * SIZE + other.x] = next
				if _is_propped(other):
					last.append(other)
				else:
					queue.append(other)
	return field


## Direction to walk to get closer to the field's target. Zero when there is no way.
func follow(field: PackedInt32Array, ground: Vector2) -> Vector2:
	var cell := to_cell(ground)
	if not is_floor(cell) or field[cell.y * SIZE + cell.x] == UNREACHED:
		return Vector2.ZERO
	var best := cell
	var best_steps := field[cell.y * SIZE + cell.x]
	# The best of those something stands in: only when there is no other.
	var behind := cell
	var behind_steps := best_steps
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			var other := cell + Vector2i(dx, dy)
			# Both side cells must be open, or walkers clip the corner.
			if not is_floor(other) or not is_floor(cell + Vector2i(dx, 0)) or not is_floor(cell + Vector2i(0, dy)):
				continue
			var steps := field[other.y * SIZE + other.x]
			if steps > 0 and steps < behind_steps and _is_propped(other):
				behind = other
				behind_steps = steps
			elif steps != UNREACHED and steps < best_steps and not (steps > 0 and _is_propped(other)):
				best = other
				best_steps = steps
	return ground.direction_to(to_ground(Vector2(best if best != cell else behind)))


## The rooms of a plan, the ways between them, and the arena last, so its ring closes on all but its gates.
func _cut_rooms(rng: RandomNumberGenerator, side_rooms: int, fights: int) -> void:
	plan = RoomPlan.new(rng, side_rooms, fights)
	for room: RoomPlan.Room in plan.rooms:
		for x: int in range(room.at.x - room.half.x, room.at.x + room.half.x + 1):
			for y: int in range(room.at.y - room.half.y, room.at.y + room.half.y + 1):
				if room.has_block(Vector2i(x, y)):
					_set_block(Vector2i(x, y), 1)
		for rock: Vector2i in room.rocks:
			_set_block(room.at + rock, 0)
		if room.kind == RoomPlan.Kind.START:
			start = room.middle()
		elif room.kind == RoomPlan.Kind.BOSS:
			arena = room.middle()
			_close_ring(Vector2(room.at))
	for way: Vector2i in plan.ways:
		# Only the rock between two rooms: what stands on their floors stays.
		var cut := plan.cut_of(way)
		for x: int in range(cut.position.x, cut.end.x):
			for y: int in range(cut.position.y, cut.end.y):
				if not plan.rooms[way.x].has_block(Vector2i(x, y)) and not plan.rooms[way.y].has_block(Vector2i(x, y)):
					_set_block(Vector2i(x, y), 1)


## The room a cell lies in. Null in the ways between them.
func room_at(cell: Vector2i) -> RoomPlan.Room:
	for room: RoomPlan.Room in plan.rooms:
		if room.kind == RoomPlan.Kind.BOSS:
			if in_arena(cell):
				return room
		elif room.has_block(cell / BLOCK):
			return room
	return null


## The floor cells just outside a room that touch it: where the ways into it begin.
func doors_of(room: RoomPlan.Room) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var low := (room.at - room.half) * BLOCK - Vector2i.ONE
	var high := (room.at + room.half + Vector2i.ONE) * BLOCK
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			var cell := Vector2i(x, y)
			if is_floor(cell) and not room.has_block(cell / BLOCK) and [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN].any(func(side: Vector2i) -> bool: return is_floor(cell + side) and room.has_block((cell + side) / BLOCK)):
				found.append(cell)
	return found


## Where the dead wait in each room: two groups in a room of the way, three in a great one. None where he
## starts, nor in the arena, nor in a side room: what that holds is his for the walk. And away from the doors, for he sees them only
## as he steps in.
func room_spots(rng: RandomNumberGenerator) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for room: RoomPlan.Room in plan.rooms:
		if room.kind == RoomPlan.Kind.FIGHT:
			var count := 3 if room.half.x == 5 and room.half.y == 5 else 2
			var turn := _clear_turn(room, count, rng.randf() * TAU)
			for i: int in count:
				var way := Vector2.from_angle(turn + TAU * i / count) * (mini(room.half.x, room.half.y) - 1.0) * BLOCK
				spots.append(_nearest_floor(room.middle() + Vector2i(way.round())) if not is_floor(room.middle() + Vector2i(way.round())) else room.middle() + Vector2i(way.round()))
	return spots


## From `turn` on, the first way to stand `count` groups in a circle that keeps them all this far from every door, or the best.
const DOOR_CLEAR := 5.5


func _clear_turn(room: RoomPlan.Room, count: int, turn: float) -> float:
	var doors := doors_of(room)
	var best := turn
	var most := 0.0
	for i: int in 24:
		var tried := turn + TAU * i / 24.0
		var nearest := INF
		for group: int in count:
			var spot := Vector2(room.middle()) + Vector2.from_angle(tried + TAU * group / count) * (mini(room.half.x, room.half.y) - 1.0) * BLOCK
			for door: Vector2i in doors:
				nearest = minf(nearest, spot.distance_to(Vector2(door)))
		if nearest > most:
			most = nearest
			best = tried
		if most >= DOOR_CLEAR:
			break
	return best


## Whether mud or spikes may lie here: not in a way everyone must pass, nor where a side room keeps what it holds.
func takes_litter(cell: Vector2i) -> bool:
	var room := room_at(cell)
	return room != null and room.kind == RoomPlan.Kind.FIGHT


## The cells of a room and of the half of each way out of it that is nearer to it.
func cells_of(room: RoomPlan.Room) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var reach := Vector2i.ONE * RoomPlan.STEP
	var low := (room.at - reach) * BLOCK
	var high := (room.at + reach + Vector2i.ONE) * BLOCK
	for x: int in range(low.x, high.x):
		for y: int in range(low.y, high.y):
			var cell := Vector2i(x, y)
			if not is_floor(cell):
				continue
			var holds := room_at(cell)
			if holds == room or holds == null and _nearest_room(cell) == room:
				found.append(cell)
	return found


## By the grid the rooms stand on, so a way is parted in its middle.
func _nearest_room(cell: Vector2i) -> RoomPlan.Room:
	var best: RoomPlan.Room = null
	for room: RoomPlan.Room in plan.rooms:
		if best == null or (cell - room.middle()).length_squared() < (cell - best.middle()).length_squared():
			best = room
	return best


func _close_ring(center: Vector2) -> void:
	for x: int in range(RIM, BLOCKS - RIM):
		for y: int in range(RIM, BLOCKS - RIM):
			var gap := center.distance_to(Vector2(x, y))
			if gap <= ARENA + ARENA_WALL:
				_set_block(Vector2i(x, y), 1 if gap <= ARENA else 0)


func _set_block(block: Vector2i, value: int) -> void:
	if block.x < 1 or block.y < 1 or block.x >= BLOCKS - 1 or block.y >= BLOCKS - 1:
		return
	for x: int in BLOCK:
		for y: int in BLOCK:
			_floor[(block.y * BLOCK + y) * SIZE + block.x * BLOCK + x] = value


func _nearest_floor(cell: Vector2i) -> Vector2i:
	for reach: int in range(1, SIZE):
		for dx: int in range(-reach, reach + 1):
			for dy: int in range(-reach, reach + 1):
				if maxi(absi(dx), absi(dy)) == reach and is_floor(cell + Vector2i(dx, dy)):
					return cell + Vector2i(dx, dy)
	return cell
