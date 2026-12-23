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
	draw_colored_polygon([left, front, front + up, left + up], Color(0.3 + _tint, 0.36 + _tint, 0.45 + _tint))
	draw_colored_polygon([front, right, right + up, front + up], Color(0.2 + _tint, 0.25 + _tint, 0.33 + _tint))
	draw_colored_polygon([left + up, front + up, right + up, back + up], Color(0.13, 0.16, 0.22))
	draw_polyline([left + up, front + up, right + up], Color(0.5, 0.58, 0.68), 2.0)
	# Brick lines.
	for i: int in range(1, int(_height / 24.0)):
		var row := Vector2(0, -24.0 * i)
		draw_polyline([left + row, front + row, right + row], Color(0.1, 0.12, 0.17, 0.7), 2.0)
