class_name FloorTiles
extends Node2D
## A square piece of the floor: worn flagstones of different sizes in the dungeon, planks at home.
## Everything about a cell follows from its place, so it looks the same each time it is drawn.

## Along each side of a piece.
const CELLS := 8
## How a cell is split into stones: corners from 0 to 1.
const SPLITS: Array[Array] = [
	[Rect2(0, 0, 1, 1)],
	[Rect2(0, 0, 1, 1)],
	[Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)],
	[Rect2(0, 0, 1, 0.5), Rect2(0, 0.5, 1, 0.5)],
	[Rect2(0, 0, 0.6, 0.5), Rect2(0.6, 0, 0.4, 0.5), Rect2(0, 0.5, 0.35, 0.5), Rect2(0.35, 0.5, 0.65, 0.5)],
	[Rect2(0, 0, 0.55, 1), Rect2(0.55, 0, 0.45, 0.45), Rect2(0.55, 0.45, 0.45, 0.55)],
]
const PLANKS := 3
## Of a cell: the gap between stones, and the lit and shaded edges inside it.
const GAP := 0.014
const EDGE := 0.026
const MOSS := Color(0.3, 0.42, 0.3)
const CRACKED := 0.13

var _map: DungeonMap
var _from: Vector2i
var _noise: FastNoiseLite
var _is_home: bool


static func create(map: DungeonMap, from: Vector2i, noise: FastNoiseLite, is_home: bool) -> FloorTiles:
	var tiles := FloorTiles.new()
	tiles._map = map
	tiles._from = from
	tiles._noise = noise
	tiles._is_home = is_home
	# Under everything else in the level.
	tiles.show_behind_parent = true
	return tiles


func _draw() -> void:
	# All stones in one go. One polygon each would cost the renderer thousands of draw calls a frame.
	var shape := Triangles.new()
	for x: int in range(_from.x, mini(_from.x + CELLS, DungeonMap.SIZE)):
		for y: int in range(_from.y, mini(_from.y + CELLS, DungeonMap.SIZE)):
			var cell := Vector2i(x, y)
			if not _map.is_floor(cell):
				continue
			if _is_home:
				var grain := clampf(0.5 + _noise.get_noise_2d(x * 9.0, y) * 0.9, 0.0, 1.0)
				_add_planks(shape, cell, Color(0.34, 0.22, 0.14).lerp(Color(0.5, 0.34, 0.21), grain))
				continue
			var shade := clampf(0.5 + _noise.get_noise_2d(x, y) * 0.8, 0.0, 1.0)
			var color := Color(0.27, 0.33, 0.4).lerp(Color(0.42, 0.48, 0.54), shade)
			var damp := _noise.get_noise_2d(x * 0.6 + 200.0, y * 0.6) * 1.4
			if _map.in_arena(cell):
				color = color.lerp(Color(0.55, 0.22, 0.2), 0.45)
				damp = 0.0
			# Between the stones.
			shape.add_quad(_quad(cell, Vector2.ZERO, Vector2.ONE), color.darkened(0.62))
			_add_stones(shape, cell, color, damp)
	shape.draw_on(self)


static func _add_stones(shape: Triangles, cell: Vector2i, color: Color, damp: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell)
	for part: Rect2 in SPLITS[dice.randi() % SPLITS.size()]:
		var stone := color.lightened(dice.randf_range(0.0, 0.07)) if dice.randf() < 0.5 else color.darkened(dice.randf_range(0.0, 0.1))
		# Moss grows in patches, on some of the stones there.
		if damp > 0.15 and dice.randf() < 0.7:
			stone = stone.lerp(MOSS, minf(0.32, damp))
		_add_block(shape, cell, part, stone)
		if part.get_area() > 0.4 and dice.randf() < CRACKED:
			_add_crack(shape, cell, part, stone.darkened(0.45), dice)


static func _add_planks(shape: Triangles, cell: Vector2i, color: Color) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell)
	for i: int in PLANKS:
		var part := Rect2(0, float(i) / PLANKS, 1, 1.0 / PLANKS)
		# They run on over several cells, and end in a different place in each row.
		var row := cell.y * PLANKS + i
		var ends := posmod(cell.x + row * 2, 5) == 0
		var plank := color.lightened(0.05 * float(posmod(row * 7 + (cell.x + row * 2) / 5 * 3, 4)))
		_add_block(shape, cell, part, plank, ends)


## Lit along the far edges and shaded along the near ones.
static func _add_block(shape: Triangles, cell: Vector2i, part: Rect2, color: Color, has_ends := true) -> void:
	var gap := Vector2(GAP if has_ends else 0.0, GAP)
	var from := part.position + gap
	var to := part.end - gap
	var edge := Vector2(EDGE if has_ends else 0.0, EDGE)
	var lit := color.lightened(0.13)
	var shaded := color.darkened(0.22)
	# Side by side and not on top of each other, because every light is worked out again for each layer.
	shape.add_quad(_quad(cell, from + edge, to - edge), color)
	shape.add_quad(_quad(cell, from, Vector2(to.x - edge.x, from.y + edge.y)), lit)
	shape.add_quad(_quad(cell, Vector2(from.x, to.y - edge.y), Vector2(to.x - edge.x, to.y)), shaded)
	if has_ends:
		shape.add_quad(_quad(cell, Vector2(from.x, from.y + edge.y), Vector2(from.x + edge.x, to.y - edge.y)), lit)
		shape.add_quad(_quad(cell, Vector2(to.x - edge.x, from.y), to), shaded)


static func _add_crack(shape: Triangles, cell: Vector2i, part: Rect2, color: Color, dice: RandomNumberGenerator) -> void:
	var at := part.position + part.size * Vector2(dice.randf_range(0.1, 0.4), 0.06)
	for i: int in 4:
		var next := at + part.size * Vector2(dice.randf_range(-0.12, 0.22), 0.21)
		next = next.clamp(part.position, part.end)
		var width := Vector2(0.012, 0) * (1.0 - i * 0.2)
		shape.add_quad([_point(cell, at - width), _point(cell, at + width), _point(cell, next + width), _point(cell, next - width)], color)
		at = next


static func _quad(cell: Vector2i, from: Vector2, to: Vector2) -> PackedVector2Array:
	return [_point(cell, from), _point(cell, Vector2(to.x, from.y)), _point(cell, to), _point(cell, Vector2(from.x, to.y))]


## On the screen, for a place in the cell from 0 to 1.
static func _point(cell: Vector2i, at: Vector2) -> Vector2:
	return Iso.to_screen(DungeonMap.to_ground(Vector2(cell) + at - Vector2(0.5, 0.5)))
