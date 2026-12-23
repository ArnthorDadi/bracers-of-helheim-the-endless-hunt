class_name RuneTile
extends Control
## One place a rune can sit: a bracer socket or a satchel slot.

signal clicked(tile: RuneTile)
signal rune_dropped(from: RuneTile, to: RuneTile)

## Socket number, or satchel slot number when `in_bracer` is false.
var index := 0
var in_bracer := false
var rune: Rune:
	set(value):
		rune = value
		tooltip_text = "" if rune == null else "%s (%s)\n%s" % [
			rune.title, "skill" if rune.is_skill() else "support", rune.description]
		queue_redraw()

var _pressed := false


static func create(p_index: int, p_in_bracer: bool, side: float) -> RuneTile:
	var tile := RuneTile.new()
	tile.index = p_index
	tile.in_bracer = p_in_bracer
	tile.custom_minimum_size = Vector2(side, side)
	tile.size = Vector2(side, side)
	return tile


## Skills get a bright frame, supports a dark one with a round face.
static func draw_rune(canvas: CanvasItem, rect: Rect2, p_rune: Rune) -> void:
	var stone := Color(0.17, 0.22, 0.29)
	canvas.draw_rect(rect, stone)
	if p_rune.is_skill():
		canvas.draw_rect(rect.grow(-3.0), p_rune.color, false, 3.0)
	else:
		canvas.draw_circle(rect.get_center(), rect.size.x * 0.44, stone.darkened(0.45))
		canvas.draw_arc(rect.get_center(), rect.size.x * 0.44, 0.0, TAU, 32, Color(p_rune.color, 0.55), 2.0)
	var face := rect.grow(-rect.size.x * 0.22)
	for i: int in range(0, p_rune.glyph.size(), 2):
		canvas.draw_line(face.position + p_rune.glyph[i] * face.size,
			face.position + p_rune.glyph[i + 1] * face.size, p_rune.color, maxf(2.0, rect.size.x * 0.07))


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rune != null:
		draw_rune(self, rect, rune)
	elif not in_bracer:
		draw_rect(rect, Color(0.09, 0.11, 0.15))
		draw_rect(rect, Color(0.2, 0.25, 0.32), false, 2.0)
	if rect.has_point(get_local_mouse_position()):
		draw_rect(rect, Color(1, 1, 1, 0.12))


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_pressed = true
	elif _pressed:
		_pressed = false
		clicked.emit(self)


func _get_drag_data(_at: Vector2) -> Variant:
	if rune == null:
		return null
	_pressed = false
	var preview := RuneTile.create(0, false, size.x)
	preview.rune = rune
	preview.modulate.a = 0.8
	set_drag_preview(preview)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is RuneTile


func _drop_data(_at: Vector2, data: Variant) -> void:
	rune_dropped.emit(data as RuneTile, self)
