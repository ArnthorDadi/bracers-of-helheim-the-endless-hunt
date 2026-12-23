class_name Minimap
extends Control
## Shows the parts of the dungeon the player has been near.

const SIGHT := 12
const CELL := 2.3

@export var level: Level

var _map: DungeonMap
var _image: Image
var _texture: ImageTexture
var _cell := Vector2i(-1, -1)
## In cells. A helmet can add to it.
var _sight := SIGHT


func _process(_delta: float) -> void:
	visible = not level.is_home
	if level.map == null or level.is_home:
		return
	if level.map != _map:
		_map = level.map
		_cell = Vector2i(-1, -1)
		_image = Image.create(DungeonMap.SIZE, DungeonMap.SIZE, false, Image.FORMAT_RGBA8)
		_texture = ImageTexture.create_from_image(_image)
	var cell := DungeonMap.to_cell(level.player.ground)
	var sight := roundi(level.player.inventory.stat(&"sight", SIGHT))
	if cell != _cell or sight != _sight:
		_cell = cell
		_sight = sight
		_reveal()
	queue_redraw()


func is_seen(ground: Vector2) -> bool:
	var cell := DungeonMap.to_cell(ground)
	return Rect2i(0, 0, DungeonMap.SIZE, DungeonMap.SIZE).has_point(cell) and _image.get_pixelv(cell).a > 0.0


func _draw() -> void:
	if _texture == null:
		return
	# Centred on the player, tilted the same way as the world.
	var center := size / 2.0
	var at := DungeonMap.to_grid(level.player.ground)
	var tilt := Transform2D(Vector2(CELL, CELL / 2.0), Vector2(-CELL, CELL / 2.0), Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.04, 0.55))
	tilt.origin = center - tilt.basis_xform(at + Vector2(0.5, 0.5))
	draw_set_transform_matrix(tilt)
	draw_texture(_texture, Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for node: Node in level.actors.get_children():
		if node is Chest and not (node as Chest).opened and is_seen((node as Chest).ground):
			_mark(center, (node as Chest).ground, Color(1.0, 0.8, 0.3))
		elif node is Drop and (node as Drop).visible and (node as Drop).loot.is_special():
			_mark(center, (node as Drop).ground, (node as Drop).loot.color())
	if level.player.inventory.stat(&"warn", 0.0) > 0.0:
		for spot: Vector2 in level.ambushes:
			if is_seen(spot):
				_mark(center, spot, Color(0.3, 0.9, 0.45), 3.5)
	if level.boss != null and is_seen(level.boss.ground):
		_mark(center, level.boss.ground, Color(1.0, 0.25, 0.2), 4.5)
	if level.portal != null:
		_mark(center, level.portal.ground, Color(0.4, 0.8, 1.0), 4.5)
	draw_circle(center, 3.0, Color.WHITE)


func _mark(center: Vector2, ground: Vector2, color: Color, radius: float = 3.0) -> void:
	var offset := (ground - level.player.ground) / DungeonMap.HALF * CELL * Vector2(1.0, 0.5)
	# Things off the map sit on its edge, so they still show the way.
	draw_circle((center + offset).clamp(Vector2(5, 5), size - Vector2(5, 5)), radius, color)


func _reveal() -> void:
	for dx: int in range(-_sight, _sight + 1):
		for dy: int in range(-_sight, _sight + 1):
			var cell := _cell + Vector2i(dx, dy)
			if dx * dx + dy * dy <= _sight * _sight and _map.is_floor(cell):
				var boss_floor := _map.in_arena(cell)
				_image.set_pixelv(cell, Color(0.65, 0.32, 0.3, 0.85) if boss_floor else Color(0.45, 0.55, 0.68, 0.85))
	_texture.update(_image)
