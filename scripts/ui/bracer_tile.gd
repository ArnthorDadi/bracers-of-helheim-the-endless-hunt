class_name BracerTile
extends Control
## A stash slot. Left click wears the bracer, right click breaks it down.

signal equip_requested(slot: int)
signal salvage_requested(slot: int)

const BETTER := Color(0.55, 0.94, 0.55)
const WORSE := Color(1.0, 0.54, 0.45)

var slot := 0
var bracer: Bracer:
	set(value):
		bracer = value
		queue_redraw()


## Attack power with this one on, compared with now. In percent.
var change := 0:
	set(value):
		change = value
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
		Drop.draw_bracer(self, rect, bracer, 17.0)
		draw_rect(Rect2(2, size.y - 19, size.x - 4, 17), Color(0.05, 0.07, 0.1))
		var text := "same" if change == 0 else "%+d%%" % change
		var color := Color(0.6, 0.66, 0.74) if change == 0 else (BETTER if change > 0 else WORSE)
		TitleCard.draw_text(self, text, Vector2((size.x - TitleCard.width_of(text, 13)) / 2.0, size.y - 6), 13, color, 3)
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
