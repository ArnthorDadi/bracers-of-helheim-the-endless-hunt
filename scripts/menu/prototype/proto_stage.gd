class_name ProtoStage
extends Control
## PROTOTYPE. What the title variants share: a small canvas scaled up for its pixels, and sharp drawing over it.

signal chose(what: String)

const SHRINK := 3
const INK := Color(0.01, 0.03, 0.06)

## Each is {"name": String, "note": String}. Set before the stage enters the tree.
var options: Array = []
var picked := 0
var age := 0.0
## Seconds since a row was chosen, or -1.
var chosen_for := -1.0
var _canvas := Node2D.new()
var _over := Control.new()
var viewport := SubViewport.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.stretch_shrink = SHRINK
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	frame.add_child(viewport)
	_canvas.draw.connect(func() -> void: paint(_canvas, Vector2(viewport.size)))
	viewport.add_child(_canvas)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(func() -> void: overlay(_over))
	add_child(_over)
	built()


func _process(delta: float) -> void:
	age += delta
	if chosen_for >= 0.0:
		chosen_for += delta
		if chosen_for > 1.4:
			chosen_for = -1.0
	tick(delta)
	_canvas.queue_redraw()
	_over.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		choose()
	elif event is InputEventMouseMotion:
		hover((event as InputEventMouseMotion).position / SHRINK)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if hover((event as InputEventMouseButton).position / SHRINK):
			choose()
	else:
		for step: Array in [[&"ui_left", -1], [&"ui_up", -1], [&"ui_right", 1], [&"ui_down", 1]]:
			if event.is_action_pressed(step[0]):
				pick(wrapi(picked + (step[1] as int), 0, options.size()))


func pick(row: int) -> void:
	if row != picked:
		picked = row
		Sound.play(&"ui_move")
		picked_changed()


func choose() -> void:
	if picked < 0:
		return
	chosen_for = 0.0
	Sound.play(&"ui_press")
	chose.emit(options[picked]["name"])


## Canvas size in its own small pixels.
func small() -> Vector2:
	return Vector2(viewport.size)


func built() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func picked_changed() -> void:
	pass


## The row under a point of the small canvas becomes the picked one. True when there is one.
func hover(_at: Vector2) -> bool:
	return false


func paint(_canvas_item: CanvasItem, _size: Vector2) -> void:
	pass


func overlay(_canvas_item: CanvasItem) -> void:
	pass


## Plain small words, centred on `at`.
static func words(canvas: CanvasItem, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var from := at - Vector2(width / 2.0, 0)
	canvas.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(INK, 0.85))
	canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Cut letters, centred on `middle`.
static func carved(canvas: CanvasItem, text: String, middle: Vector2, height: float, color: Color) -> void:
	var width := RuneTitle.width_of(text, height)
	RuneTitle.carve(canvas, text, middle - Vector2(width / 2.0, height / 2.0), height, height * 0.16, color)
