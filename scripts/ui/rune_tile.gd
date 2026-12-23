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
		queue_redraw()

## A support in the bracer that helps nothing.
var idle := false:
	set(value):
		idle = value
		queue_redraw()

## A socket this bracer does not have.
var closed := false:
	set(value):
		closed = value
		queue_redraw()

var _pressed := false
var _settling: Tween


static func create(p_index: int, p_in_bracer: bool, side: float) -> RuneTile:
	var tile := RuneTile.new()
	tile.index = p_index
	tile.in_bracer = p_in_bracer
	tile.custom_minimum_size = Vector2(side, side)
	tile.size = Vector2(side, side)
	return tile


## Skills are bright squares, supports are dark with cut corners.
static func draw_rune(canvas: CanvasItem, rect: Rect2, p_rune: Rune) -> void:
	if p_rune.is_skill():
		canvas.draw_rect(rect, p_rune.color)
		canvas.draw_rect(rect.grow(-rect.size.x * 0.05), p_rune.color.darkened(0.78))
	else:
		canvas.draw_colored_polygon(_cut(rect), p_rune.color.darkened(0.3))
		canvas.draw_colored_polygon(_cut(rect.grow(-maxf(1.0, rect.size.x * 0.03))), Color(0.07, 0.09, 0.13))
	# Whole pixels, so the picture stays sharp.
	var side := maxf(1.0, roundf(rect.size.x * 0.78 / RuneArt.SIDE)) * RuneArt.SIDE
	var middle := rect.get_center()
	canvas.draw_texture_rect(RuneArt.texture(p_rune), Rect2((middle - Vector2(side, side) / 2.0).round(), Vector2(side, side)), false)
	if p_rune.level > 1:
		var font_size := maxi(10, int(rect.size.x * 0.24))
		var text := str(p_rune.level)
		TitleCard.draw_text(canvas, text, Vector2(rect.end.x - TitleCard.width_of(text, font_size) - 6.0, rect.end.y - 6.0), font_size, Color.WHITE, 6)


static func _cut(rect: Rect2) -> PackedVector2Array:
	var cut := rect.size.x * 0.2
	return [rect.position + Vector2(cut, 0), Vector2(rect.end.x - cut, rect.position.y), Vector2(rect.end.x, rect.position.y + cut), rect.end - Vector2(0, cut),
		rect.end - Vector2(cut, 0), Vector2(rect.position.x + cut, rect.end.y), Vector2(rect.position.x, rect.end.y - cut), rect.position + Vector2(0, cut)]


## The rune drops into place.
func settle() -> void:
	rest()
	pivot_offset = size / 2.0
	scale = Vector2.ONE * 1.4
	# Over its neighbours while it is larger than its place.
	z_index = 1
	_settling = create_tween()
	_settling.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_settling.tween_callback(rest)


func rest() -> void:
	if _settling != null:
		_settling.kill()
	scale = Vector2.ONE
	z_index = 0


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if closed:
		draw_rect(rect, Color(0.05, 0.07, 0.11))
		draw_line(rect.position + rect.size * 0.35, rect.position + rect.size * 0.65, Color(0.25, 0.32, 0.42), 4.0)
		draw_line(rect.position + rect.size * Vector2(0.65, 0.35), rect.position + rect.size * Vector2(0.35, 0.65), Color(0.25, 0.32, 0.42), 4.0)
		return
	if rune != null:
		draw_rune(self, rect, rune)
		if idle:
			draw_rect(rect, Color(0.03, 0.04, 0.07, 0.6))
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
	# Over the effects of the last move.
	preview.z_index = 3
	set_drag_preview(preview)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is RuneTile and not closed


func _drop_data(_at: Vector2, data: Variant) -> void:
	rune_dropped.emit(data as RuneTile, self)
