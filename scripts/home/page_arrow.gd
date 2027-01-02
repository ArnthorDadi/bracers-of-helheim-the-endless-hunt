class_name PageArrow
extends Control
## Beside the book: turns a page back or on. A cut arrow of paper. Not there when there is no page that way.

signal chosen
var way := 1


func _init(to: int) -> void:
	way = to
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size = Vector2(40, 64)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()


func _draw() -> void:
	var over := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	var tip := size.x if way > 0 else 0.0
	var back := 0.0 if way > 0 else size.x
	var shape := PackedVector2Array([Vector2(back, 0), Vector2(tip, size.y / 2.0), Vector2(back, size.y), Vector2(lerpf(back, tip, 0.3), size.y / 2.0)])
	draw_colored_polygon(Transform2D(0.0, Vector2(4, 5)) * shape, Palette.faded(Palette.INK, 0.5))
	draw_colored_polygon(shape, Palette.LIT if over else Palette.PAGE)
	shape.append(shape[0])
	draw_polyline(shape, Palette.INK, 2.0)
