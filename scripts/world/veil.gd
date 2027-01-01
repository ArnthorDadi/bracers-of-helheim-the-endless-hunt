class_name Veil
extends Node2D
## Keeps the rooms he has not come into to themselves. Of one that lies next to where he has been he sees a blank sheet
## of paper in its shape, and of those further off nothing. As he steps in the sheet is taken away from the door on:
## walls fold up out of the floor as in a pop-up book, and whoever waits there stands before him.
## It only looks. Level says who can be struck.

## How fast the opening runs through a room, on the ground, and how long each cell of the sheet takes to go.
const SPEED := 2600.0
const FADE := 0.22
## Seconds a wall takes to stand up, and how far it shoots over.
const FOLD := 0.3
const OVER := 1.4
## Pieces of the floor that are laid anew in one frame, when more of the floor comes to light.
const PIECES := 1

var _level: Level
var _map: DungeonMap
## The region of every floor cell: a room by its place in the plan, a way by its own, counted down from -1.
var _region := {}
## And the cells of each region.
var _cells := {}
## The regions that lie open, and those that show as a sheet.
var _open := {}
var _sheets := {}
## What stands in the dark: each with the regions it can be seen from, and what its process mode was.
var _hidden: Array[Array] = []
## By their ids: those not on the screen yet.
var _dark := {}
## The sheets that are being taken away: [region, from where, seconds, seconds until all of it is gone].
var _going: Array[Array] = []
## What is still to appear: [the thing, seconds until then, how tall it is drawn, or 0 for one that does not fold up].
var _coming: Array[Array] = []
var _pieces: Array[FloorTiles] = []
## The sheet that is being taken away, apart from those that lie still: they are drawn once.
var _leaving := Node2D.new()


static func create(level: Level) -> Veil:
	var veil := Veil.new()
	veil._level = level
	veil._leaving.draw.connect(veil._draw_leaving)
	veil.add_child(veil._leaving)
	return veil


## A new map, all of it in the dark.
func cover(map: DungeonMap) -> void:
	_map = map
	for old: Variant in [_region, _cells, _dark, _open, _sheets, _hidden, _going, _coming, _pieces]:
		old.clear()
	for i: int in map.plan.rooms.size():
		var room := map.plan.rooms[i]
		_claim(Rect2i(room.at - room.half, room.half * 2 + Vector2i.ONE), i, func(cell: Vector2i) -> bool: return map.room_at(cell) == room)
	for i: int in map.plan.ways.size():
		# With the bays to each side of it.
		_claim(map.plan.cut_of(map.plan.ways[i]).grow(1), -1 - i, func(cell: Vector2i) -> bool: return not _region.has(cell))
	queue_redraw()
	_leaving.queue_redraw()


func _claim(blocks: Rect2i, region: int, takes: Callable) -> void:
	for x: int in range(blocks.position.x * DungeonMap.BLOCK, blocks.end.x * DungeonMap.BLOCK):
		for y: int in range(blocks.position.y * DungeonMap.BLOCK, blocks.end.y * DungeonMap.BLOCK):
			var cell := Vector2i(x, y)
			if _map.is_floor(cell) and takes.call(cell):
				_region[cell] = region
				_cells.get_or_add(region, []).append(cell)


## Whether the floor is laid here for him to see, be it under a sheet.
func shows(cell: Vector2i) -> bool:
	var region: Variant = _region.get(cell)
	return region == null or _open.has(region) or _sheets.has(region)


func is_open(room: RoomPlan.Room) -> bool:
	return _open.has(_map.plan.rooms.find(room))


## Puts all that stands in the dark out of sight. What was put there before stays as it is.
func hide_things() -> void:
	var held := {}
	for one: Array in _hidden:
		held[one[0]] = true
	for node: Node in _level.actors.get_children():
		if node == _level.player or not node is Node2D or held.has(node) or node.is_queued_for_deletion():
			continue
		var thing := node as Node2D
		var from := _regions_at(DungeonMap.to_cell(Iso.to_ground(thing.position)))
		if from.is_empty() or from.any(func(region: int) -> bool: return _open.has(region)):
			continue
		_hidden.append([thing, from, thing.process_mode])
		_show(thing, false)
		# A light says itself whether it is seen. The dead must hear when they are called.
		if not thing is Draugr:
			thing.process_mode = Node.PROCESS_MODE_DISABLED


## Whether this stands in the dark.
func hides(thing: Node) -> bool:
	return _dark.has(thing.get_instance_id())


## Off the screen, though it counts as visible: so it is drawn with the rest of the stage as that begins, and costs nothing
## when a whole room comes to light at once.
func _show(thing: Node2D, on: bool) -> void:
	RenderingServer.canvas_item_set_visible(thing.get_canvas_item(), on)
	if on:
		_dark.erase(thing.get_instance_id())
	else:
		_dark[thing.get_instance_id()] = true


## The regions a cell belongs to: its own, or for a wall those of the floor around it.
func _regions_at(cell: Vector2i) -> Array:
	if _region.has(cell):
		return [_region[cell]]
	var found := {}
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			var near := cell + Vector2i(dx, dy)
			if _region.has(near):
				found[_region[near]] = true
	return found.keys()


## He comes into this room at `at`: it opens from there, with the ways out of it, and beyond each lies a sheet.
## `at_once` for the one he begins in.
func open(room: RoomPlan.Room, at: Vector2, at_once := false) -> void:
	var index := _map.plan.rooms.find(room)
	if _open.has(index):
		return
	var shown := _open.merged(_sheets)
	var opened := [index]
	for i: int in _map.plan.ways.size():
		var way := _map.plan.ways[i]
		if way.x == index or way.y == index:
			if not _open.has(-1 - i):
				opened.append(-1 - i)
			var beyond := way.y if way.x == index else way.x
			if not _open.has(beyond):
				_sheets[beyond] = true
	for region: int in opened:
		_open[region] = true
	if _sheets.erase(index) and not at_once:
		# It is gone when its furthest cell is.
		var furthest := 0.0
		for cell: Vector2i in _cells.get(index, []):
			furthest = maxf(furthest, DungeonMap.to_ground(Vector2(cell)).distance_to(at))
		_going.append([index, at, 0.0, FADE + furthest / SPEED])
		_leaving.queue_redraw()
	for i: int in range(_hidden.size() - 1, -1, -1):
		if not (_hidden[i][1] as Array).any(func(region: int) -> bool: return opened.has(region)):
			continue
		var gone: Array = _hidden.pop_at(i)
		if not is_instance_valid(gone[0]):
			continue
		var thing: Node2D = gone[0]
		thing.process_mode = gone[2]
		if at_once:
			_show(thing, true)
		else:
			_coming.append([thing, Iso.to_ground(thing.position).distance_to(at) / SPEED, thing.scale.y if thing is Wall or thing is Prop or thing is Landmark else 0.0])
	var changed := {}
	for cell: Vector2i in _region:
		if shows(cell) and not shown.has(_region[cell]):
			changed[cell / FloorTiles.CELLS] = true
	for piece: FloorTiles in _level.floor_pieces():
		if changed.has(piece.place()) and not _pieces.has(piece):
			_pieces.append(piece)
	_pieces.sort_custom(func(a: FloorTiles, b: FloorTiles) -> bool: return a.middle().distance_squared_to(at) > b.middle().distance_squared_to(at))
	queue_redraw()


## It is awake, wherever it stands: he sees it.
func show_thing(thing: Node2D) -> void:
	for i: int in _hidden.size():
		if is_same(_hidden[i][0], thing):
			_hidden.remove_at(i)
			_show(thing, true)
			return


func _process(delta: float) -> void:
	if _map == null:
		return
	for i: int in mini(PIECES, _pieces.size()):
		var piece: FloorTiles = _pieces.pop_back()
		if is_instance_valid(piece):
			piece.queue_redraw()
	for i: int in range(_coming.size() - 1, -1, -1):
		var one := _coming[i]
		if not is_instance_valid(one[0]):
			_coming.remove_at(i)
			continue
		one[1] -= delta
		var thing: Node2D = one[0]
		if one[1] > 0.0:
			continue
		_show(thing, true)
		if one[2] == 0.0:
			_coming.remove_at(i)
			continue
		var share := minf(1.0, -one[1] / FOLD)
		var back := share - 1.0
		thing.scale.y = one[2] * maxf(0.02, 1.0 + (OVER + 1.0) * back * back * back + OVER * back * back)
		if share >= 1.0:
			thing.scale.y = one[2]
			_coming.remove_at(i)
	if not _going.is_empty():
		_leaving.queue_redraw()
		for i: int in range(_going.size() - 1, -1, -1):
			_going[i][2] += delta
			if _going[i][2] > _going[i][3]:
				_going.remove_at(i)


func _draw() -> void:
	if _map == null:
		return
	var sheet := Triangles.new()
	var rim: PackedVector2Array = []
	var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for region: int in _sheets:
		for cell: Vector2i in _cells.get(region, []):
			var corners := _corners(cell)
			sheet.add_quad(corners, _paper())
			for i: int in 4:
				if _region.get(cell + sides[i]) != region:
					rim.append(corners[i])
					rim.append(corners[(i + 1) % 4])
	sheet.draw_on(self)
	if not rim.is_empty():
		draw_multiline(rim, Color(Paper.EDGE, 0.55), 3.0)


func _draw_leaving() -> void:
	var sheet := Triangles.new()
	for one: Array in _going:
		for cell: Vector2i in _cells[one[0]]:
			var left := 1.0 - clampf((float(one[2]) - DungeonMap.to_ground(Vector2(cell)).distance_to(one[1]) / SPEED) / FADE, 0.0, 1.0)
			if left > 0.0:
				sheet.add_quad(_corners(cell), Color(_paper(), left))
	sheet.draw_on(_leaving)


func _paper() -> Color:
	return _level.biome.floor_low.darkened(0.4)


func _corners(cell: Vector2i) -> PackedVector2Array:
	var made: PackedVector2Array = []
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		made.append(Iso.to_screen(DungeonMap.to_ground(Vector2(cell) + corner)))
	return made
