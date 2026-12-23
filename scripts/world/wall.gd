class_name Wall
extends Node2D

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
	shape.add_quad([left, front, front + up, left + up], Color(0.3 + _tint, 0.36 + _tint, 0.45 + _tint))
	shape.add_quad([front, right, right + up, front + up], Color(0.2 + _tint, 0.25 + _tint, 0.33 + _tint))
	shape.add_quad([left + up, front + up, right + up, back + up], Color(0.13, 0.16, 0.22))
	_add_line(shape, _height, Color(0.5, 0.58, 0.68))
	# Brick lines.
	for i: int in range(1, int(_height / 24.0)):
		_add_line(shape, 24.0 * i, Color(0.1, 0.12, 0.17, 0.7))
	shape.draw_on(self)


## Around both faces, this far above the floor.
func _add_line(shape: Triangles, above: float, color: Color) -> void:
	var left := Vector2(-DungeonMap.HALF, -above)
	var right := Vector2(DungeonMap.HALF, -above)
	var front := Vector2(0, DungeonMap.HALF * 0.5 - above)
	# Two pixels thick, measured across the slope.
	var half := Vector2(0, 1.118)
	shape.add_quad([left - half, front - half, front + half, left + half], color)
	shape.add_quad([front - half, right - half, right + half, front + half], color)
