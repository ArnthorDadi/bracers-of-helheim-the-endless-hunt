class_name Minimap
extends Control
## Shows the parts of the dungeon the player has been near. Sits in a corner, or large and see-through over the whole screen.

const SIGHT := 12
## With this many enemies or fewer left, each is marked.
const LAST_FEW := 5
## On a map of rooms he knows what lies one way from where he has been: this strongly.
const KNOWN := 0.3
const CELL := 2.3
## Smaller on a map of rooms: there the plan as a whole says where to go.
const ROOMS_CELL := 1.6
const LARGE_CELL := 7.0
## A floor of rooms is wide: this much smaller, all of it is on the screen from its middle.
const LARGE_ROOMS_CELL := 4.0
const LARGE_ALPHA := 0.75
## The floor nearly vanishes on the large map, where lines show the walls.
const LARGE_FLOOR := 0.3
const WALL := Palette.ICE
const FOE := Color(1.0, 0.55, 0.3)
const ARENA_FLOOR := Color(0.65, 0.32, 0.3, 0.85)
## Seconds to move between the corner and the middle.
const MOVE_TIME := 0.16

@export var level: Level

var large := false
## 0 in the corner, 1 over the whole screen.
var _grown := 0.0
var _corner: Rect2
var _map: DungeonMap
var _image: Image
## Pairs of points on the grid, along the walls he has been near.
var _walls: PackedVector2Array = []
## The rooms that are drawn, and whether he has been in each.
var _shown := {}
var _texture: ImageTexture
var _cell := Vector2i(-1, -1)
## In cells. A helmet can add to it.
var _sight := SIGHT


func _ready() -> void:
	add_to_group(ScreenFrame.HUD_GROUP)
	_corner = Rect2(offset_left, offset_top, offset_right - offset_left, offset_bottom - offset_top)


func _process(delta: float) -> void:
	_move(delta)
	# A screen over the game puts the HUD away, and this must not bring itself back.
	visible = not level.is_home and not ScreenFrame.any_open() and not DevMenu.shown
	if level.map == null or level.is_home:
		return
	if level.map != _map:
		_map = level.map
		_cell = Vector2i(-1, -1)
		_walls.clear()
		_image = Image.create(DungeonMap.SIZE, DungeonMap.SIZE, false, Image.FORMAT_RGBA8)
		_shown.clear()
		_texture = ImageTexture.create_from_image(_image)
	var cell := DungeonMap.to_cell(level.player.ground)
	var sight := roundi(level.player.inventory.stat(&"sight", SIGHT))
	if _map.plan != null:
		if _shown.size() != level.known.size() or _shown.values().count(true) != level.been.size():
			_know_rooms()
	elif cell != _cell or sight != _sight:
		_cell = cell
		_sight = sight
		_reveal()
	queue_redraw()


## Out of the way when he falls, so the summary can be read.
func _move(delta: float) -> void:
	_grown = move_toward(_grown, float(large and not level.player.is_dead()), delta / MOVE_TIME)
	var room := get_parent_area_size()
	var share := smoothstep(0.0, 1.0, _grown)
	position = Vector2(room.x + _corner.position.x, _corner.position.y).lerp(Vector2.ZERO, share)
	size = _corner.size.lerp(room, share)
	modulate.a = lerpf(1.0, LARGE_ALPHA, share)


func _cell_size() -> float:
	var in_rooms := _map != null and _map.plan != null
	return lerpf(ROOMS_CELL if in_rooms else CELL, LARGE_ROOMS_CELL if in_rooms else LARGE_CELL, smoothstep(0.0, 1.0, _grown))


func is_seen(ground: Vector2) -> bool:
	var cell := DungeonMap.to_cell(ground)
	return Rect2i(0, 0, DungeonMap.SIZE, DungeonMap.SIZE).has_point(cell) and _image.get_pixelv(cell).a > KNOWN + 0.05


func _draw() -> void:
	if _texture == null:
		return
	# Centred on the player, tilted the same way as the world.
	var center := size / 2.0
	var at := DungeonMap.to_grid(level.player.ground)
	var cell := _cell_size()
	var tilt := Transform2D(Vector2(cell, cell / 2.0), Vector2(-cell, cell / 2.0), Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.DARK, 0.55 * (1.0 - _grown)))
	# A cut paper edge, so the small map reads as a thing on the screen and not as a hole in the floor.
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), Color(Paper.EDGE, 0.5 * (1.0 - _grown)), false, 2.0)
	tilt.origin = center - tilt.basis_xform(at + Vector2(0.5, 0.5))
	draw_set_transform_matrix(tilt)
	draw_texture(_texture, Vector2.ZERO, Color(1, 1, 1, lerpf(1.0, LARGE_FLOOR, _grown)))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _grown > 0.0 and not _walls.is_empty():
		draw_multiline(tilt * _walls, Color(WALL, _grown), 2.0)
	for node: Node in level.actors.get_children():
		if node is Chest and not (node as Chest).opened and level.knows((node as Chest).ground) and (_map.plan != null or is_seen((node as Chest).ground)):
			# The hoard shows larger, so it can be told from afar which chest is worth the walk.
			if _map.plan != null:
				_sign(center, (node as Chest).ground, &"blood" if (node as Chest).wants_blood else &"chest", Chest.BLOOD if (node as Chest).wants_blood else Artifacts.COLOR)
			else:
				_mark(center, (node as Chest).ground, Palette.GOLD, 4.5 if (node as Chest).hoard else 3.0)
		elif node is Drop and (node as Drop).visible and (node as Drop).loot.is_special():
			_mark(center, (node as Drop).ground, (node as Drop).loot.color())
	if level.player.inventory.stat(&"warn", 0.0) > 0.0:
		for spot: Vector2 in level.ambushes:
			if is_seen(spot):
				_mark(center, spot, Color(0.3, 0.9, 0.45), 3.5)
	if level.left() <= LAST_FEW:
		# The last ones show wherever they are, so nobody combs the whole map for one draugr.
		for enemy: Draugr in level.enemies:
			if not level.is_guard(enemy):
				_mark(center, enemy.ground, FOE, 2.5)
	if level.shut_room != null:
		var here := level.foes_in(level.shut_room)
		for enemy: Draugr in here if here.size() <= LAST_FEW else []:
			_mark(center, enemy.ground, FOE, 2.5)
	for spring: Wellspring in level.springs:
		if is_instance_valid(spring) and not spring.spent and level.knows(spring.ground):
			_sign(center, spring.ground, &"spring", Wellspring.COLOR)
	if _map.plan != null and level.is_guarded() and not level.sealed and level.knows(_map.boss_at()):
		_sign(center, _map.boss_at(), &"boss", Palette.DANGER)
	elif level.boss != null and level.knows(level.boss.ground) and (_map.plan != null or is_seen(level.boss.ground)):
		_mark(center, level.boss.ground, Palette.DANGER, 4.5)
	for guard: Draugr in level.guards:
		if level.sealed if _map.plan != null else is_seen(guard.ground):
			_mark(center, guard.ground, Palette.DANGER, 4.5 if guard is Boss else 3.0)
	if level.portal != null:
		_mark(center, level.portal.ground, Color(0.4, 0.8, 1.0), 4.5)
	draw_circle(center, lerpf(3.0, 6.0, _grown), Palette.TEXT)


func _sign(center: Vector2, ground: Vector2, what: StringName, color: Color) -> void:
	var at := center + (ground - level.player.ground) / DungeonMap.HALF * _cell_size() * Vector2(1.0, 0.5)
	var edge := Vector2.ONE * lerpf(8.0, 20.0, _grown)
	Doorlight.draw_sign(self, what, at.clamp(edge, size - edge), lerpf(6.0, 13.0, _grown), color)


func _mark(center: Vector2, ground: Vector2, color: Color, radius: float = 3.0) -> void:
	var offset := (ground - level.player.ground) / DungeonMap.HALF * _cell_size() * Vector2(1.0, 0.5)
	# Things off the map sit on its edge, so they still show the way.
	var edge := Vector2.ONE * lerpf(5.0, 14.0, _grown)
	draw_circle((center + offset).clamp(edge, size - edge), radius * lerpf(1.0, 2.0, _grown), color)


## The rooms he has been in, and faint those one way from them. The rest of the floor is his to find.
func _know_rooms() -> void:
	for room: RoomPlan.Room in level.known:
		var strong := level.been.has(room)
		if _shown.get(room, false) == strong and _shown.has(room):
			continue
		for cell: Vector2i in _map.cells_of(room):
			if not _shown.has(room):
				_add_walls(cell)
			var color := ARENA_FLOOR if _map.in_arena(cell) else level.biome.map_floor
			if not strong:
				color.a = KNOWN
			_image.set_pixelv(cell, color)
		_shown[room] = strong
	_texture.update(_image)


func _reveal() -> void:
	for dx: int in range(-_sight, _sight + 1):
		for dy: int in range(-_sight, _sight + 1):
			var cell := _cell + Vector2i(dx, dy)
			if dx * dx + dy * dy <= _sight * _sight and _map.is_floor(cell):
				if _image.get_pixelv(cell).a == 0.0:
					_add_walls(cell)
				var boss_floor := _map.in_arena(cell)
				_image.set_pixelv(cell, ARENA_FLOOR if boss_floor else level.biome.map_floor)
	_texture.update(_image)


## The sides of a floor cell that have no floor behind them.
func _add_walls(cell: Vector2i) -> void:
	var corner := Vector2(cell)
	for side: Array in [[Vector2i.UP, Vector2.ZERO, Vector2.RIGHT], [Vector2i.DOWN, Vector2.DOWN, Vector2.ONE],
			[Vector2i.LEFT, Vector2.ZERO, Vector2.DOWN], [Vector2i.RIGHT, Vector2.RIGHT, Vector2.ONE]]:
		if not _map.is_floor(cell + side[0]):
			_walls.append(corner + side[1])
			_walls.append(corner + side[2])
