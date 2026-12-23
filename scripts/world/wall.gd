class_name Wall
extends Node2D

## Height of a row of stones, about.
const COURSE := 18.0
## Half the gap between two stones, as a share of the face.
const JOINT := 0.018
## Of the top that is a slab, inside its rim.
const SLAB := 0.86

var _height: float
var _tint: float


static func create(cell: Vector2i, height: float) -> Wall:
	var wall := Wall.new()
	wall.position = Iso.to_screen(DungeonMap.to_ground(Vector2(cell)))
	wall._height = height
	wall._tint = float(posmod(cell.x * 7 + cell.y * 13, 5)) * 0.012
	return wall


func _draw() -> void:
	var w := DungeonMap.HALF
	var h := DungeonMap.HALF * 0.5
	var up := Vector2(0, -_height)
	var left := Vector2(-w, 0)
	var right := Vector2(w, 0)
	var front := Vector2(0, h)
	var back := Vector2(0, -h)
	# In one go, because every polygon and line would be a draw call of its own.
	var shape := Triangles.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(Vector2i(position))
	_add_face(shape, left, front, Color(0.3 + _tint, 0.36 + _tint, 0.45 + _tint), dice)
	_add_face(shape, front, right, Color(0.2 + _tint, 0.25 + _tint, 0.33 + _tint), dice)
	shape.add_quad([left + up, front + up, right + up, back + up], Color(0.13, 0.16, 0.22))
	shape.add_quad([(left + up) * SLAB + up * (1.0 - SLAB), (front + up) * SLAB + up * (1.0 - SLAB), (right + up) * SLAB + up * (1.0 - SLAB), (back + up) * SLAB + up * (1.0 - SLAB)], Color(0.16 + _tint, 0.19 + _tint, 0.26 + _tint))
	_add_line(shape, _height, Color(0.5, 0.58, 0.68))
	shape.draw_on(self)


## Courses of stones from `from` to `to`, where every other course is moved half a stone.
func _add_face(shape: Triangles, from: Vector2, to: Vector2, color: Color, dice: RandomNumberGenerator) -> void:
	var courses := maxi(1, roundi(_height / COURSE))
	var tall := _height / courses
	shape.add_quad([from, to, to + Vector2(0, -_height), from + Vector2(0, -_height)], color.darkened(0.55))
	for course: int in courses:
		var ends: PackedFloat32Array = [0.0, 0.5, 1.0]
		if course % 2 == 1:
			ends = [0.0, 0.25, 0.75, 1.0]
		var low := Vector2(0, -tall * course - 1.0)
		var high := Vector2(0, -tall * (course + 1) + 1.0)
		# Damp and dark near the floor.
		var base := color.darkened(0.16 * (1.0 - float(course) / courses))
		for i: int in ends.size() - 1:
			var a := from.lerp(to, ends[i] + (0.0 if ends[i] == 0.0 else JOINT))
			var b := from.lerp(to, ends[i + 1] - (0.0 if ends[i + 1] == 1.0 else JOINT))
			var stone := base.lightened(dice.randf_range(0.0, 0.1)) if dice.randf() < 0.5 else base.darkened(dice.randf_range(0.0, 0.14))
			if course == 0 and dice.randf() < 0.3:
				stone = stone.lerp(FloorTiles.MOSS, 0.35)
			shape.add_quad([a + low, b + low, b + high, a + high], stone)
			# The upper edge catches the light.
			shape.add_quad([a + high + Vector2(0, 2.5), b + high + Vector2(0, 2.5), b + high, a + high], stone.lightened(0.14))


## Around both faces, this far above the floor.
func _add_line(shape: Triangles, above: float, color: Color) -> void:
	var left := Vector2(-DungeonMap.HALF, -above)
	var right := Vector2(DungeonMap.HALF, -above)
	var front := Vector2(0, DungeonMap.HALF * 0.5 - above)
	# Two pixels thick, measured across the slope.
	var half := Vector2(0, 1.118)
	shape.add_quad([left - half, front - half, front + half, left + half], color)
	shape.add_quad([front - half, right - half, right + half, front + half], color)
