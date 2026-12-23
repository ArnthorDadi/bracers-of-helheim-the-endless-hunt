class_name Triangles
extends RefCounted
## Collects colored shapes, to draw them all with a single draw call.

var _points: PackedVector2Array = []
var _colors: PackedColorArray = []
var _indices: PackedInt32Array = []


## Corners in order around the shape.
func add_quad(corners: PackedVector2Array, color: Color) -> void:
	var first := _points.size()
	_points.append_array(corners)
	for i: int in 4:
		_colors.append(color)
	for i: int in [0, 1, 2, 0, 2, 3]:
		_indices.append(first + i)


## Call this from the item's _draw.
func draw_on(item: CanvasItem) -> void:
	if not _points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), _indices, _points, _colors)
