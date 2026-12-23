class_name BracerTile
extends Control
## A stash slot. Left click wears the bracer, right click breaks it down.

signal equip_requested(slot: int)
signal salvage_requested(slot: int)

var slot := 0
var bracer: Bracer:
	set(value):
		bracer = value
		tooltip_text = "" if bracer == null else bracer.describe()
		queue_redraw()


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.09, 0.11, 0.15))
	if bracer == null:
		draw_rect(rect, Color(0.2, 0.25, 0.32), false, 2.0)
	else:
		Drop.draw_bracer(self, rect, bracer)
	if rect.has_point(get_local_mouse_position()):
		draw_rect(rect, Color(1, 1, 1, 0.12))


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or bracer == null:
		return
	if button.button_index == MOUSE_BUTTON_LEFT:
		equip_requested.emit(slot)
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		salvage_requested.emit(slot)
