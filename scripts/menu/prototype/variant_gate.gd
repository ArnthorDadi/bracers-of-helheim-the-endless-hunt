extends Control
## PROTOTYPE variant A. One picture built round one light: the gate of Helheim, and him small in front of it.
## The rows lie in a line under the picture, and the gate answers the chosen one.

signal chose(what: String)

const SHRINK := 3
const GATE: Shader = preload("res://shaders/title_gate.gdshader")
const VIKING: PackedScene = preload("res://scenes/viking_body.tscn")
## How far the doors stand open for each row. Rows that start the hunt open them, Quit shuts them.
const OPEN: Array[float] = [0.62, 0.62, 0.34, 0.26, 0.03]
const STANDS := Vector2(0.0, 0.8)
const ROW_HEIGHT := 21.0
const ROW_GAP := 54.0

var options: Array = []
var _picked := 0
var _age := 0.0
var _open := 0.0
var _flood := 0.0
## Seconds since Enter, or -1.
var _entering := -1.0
var _gate := ShaderMaterial.new()
var _painting := ColorRect.new()
var _holder := Node2D.new()
var _viking: VikingBody
var _over := Control.new()
var _drift := Vector2.ZERO
var _lit: Array[float] = []
var _stroke_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gate.shader = GATE
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.stretch_shrink = SHRINK
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	var viewport := SubViewport.new()
	frame.add_child(viewport)
	_painting.material = _gate
	_painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(_painting)
	add_child(_holder)
	_viking = VIKING.instantiate()
	_viking.scale = Vector2(4, 4)
	_holder.add_child(_viking)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	add_child(_over)
	for option: Dictionary in options:
		_lit.append(0.0)


func _process(delta: float) -> void:
	_age += delta
	var mouse := (get_local_mouse_position() / size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_drift = _drift.lerp(mouse, 1.0 - exp(-2.5 * delta))
	var goal := OPEN[_picked]
	var walked := 0.0
	if _entering >= 0.0:
		_entering += delta
		goal = 1.0
		walked = clampf((_entering - 0.25) / 1.3, 0.0, 1.0)
		_flood = smoothstep(0.7, 1.5, _entering)
		if _entering > 2.1:
			_entering = -1.0
			_flood = 0.0
	# The doors are heavy: they start slowly.
	_open = lerpf(_open, goal, 1.0 - exp(-(1.6 if _age > 1.0 else 0.9) * delta))
	_gate.set_shader_parameter(&"size", _painting.size)
	_gate.set_shader_parameter(&"drift", _drift)
	_gate.set_shader_parameter(&"open", _open)
	_gate.set_shader_parameter(&"flood", _flood * Settings.screen_effects)
	for i: int in _lit.size():
		_lit[i] = lerpf(_lit[i], 1.0 if i == _picked else 0.0, 1.0 - exp(-14.0 * delta))
	# He walks up the causeway into the light, smaller as he goes.
	var at := STANDS.lerp(Vector2(0.0, 0.69), walked)
	_holder.position = Vector2(size.x / 2.0 + at.x * size.y, at.y * size.y)
	_holder.scale = Vector2.ONE * lerpf(1.0, 0.55, walked)
	_holder.modulate = Color(1, 1, 1, 1.0 - smoothstep(0.75, 1.0, walked))
	var quitting := _picked == options.size() - 1 and _entering < 0.0
	if _picked == 2 and _entering < 0.0:
		_stroke_left -= delta
		if _stroke_left <= 0.0:
			_viking.swing(Rune.Shape.SLAM, Vector2.UP)
			_stroke_left = 1.5
	# Quit: he turns his back on the gate and looks at you.
	_viking.animate(delta, Vector2.UP * 1.2 if walked > 0.0 and walked < 1.0 else Vector2.ZERO, Vector2.DOWN if quitting else Vector2(0.2, -1))
	_over.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _entering >= 0.0:
		return
	if event.is_action_pressed(&"ui_accept"):
		_choose()
	elif event is InputEventMouseMotion:
		_hover((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _hover((event as InputEventMouseButton).position):
			_choose()
	else:
		for step: Array in [[&"ui_left", -1], [&"ui_up", -1], [&"ui_right", 1], [&"ui_down", 1]]:
			if event.is_action_pressed(step[0]):
				_pick(wrapi(_picked + (step[1] as int), 0, options.size()))


func _pick(row: int) -> void:
	if row != _picked:
		_picked = row
		Sound.play(&"ui_move")


func _choose() -> void:
	Sound.play(&"ui_press")
	chose.emit(options[_picked]["name"])
	# Only the rows that start the hunt take him through.
	if _picked < 3:
		_entering = 0.0
		Sound.play(&"portal_enter")


func _hover(at: Vector2) -> bool:
	var places := _row_places()
	for i: int in places.size():
		if Rect2(places[i].x - 14.0, _row_y() - 16.0, places[i].y + 28.0, ROW_HEIGHT + 32.0).has_point(at):
			_pick(i)
			return true
	return false


func _row_y() -> float:
	return size.y - 112.0


## For each row, where its words start and how wide they are.
func _row_places() -> Array[Vector2]:
	var widths: Array[float] = []
	var total := -ROW_GAP
	for option: Dictionary in options:
		widths.append(RuneTitle.width_of((option["name"] as String).to_upper(), ROW_HEIGHT))
		total += widths.back() + ROW_GAP
	var places: Array[Vector2] = []
	var at := (size.x - total) / 2.0
	for width: float in widths:
		places.append(Vector2(at, width))
		at += width + ROW_GAP
	return places


func _draw_over() -> void:
	var c := _over
	var shown := clampf((_age - 0.6) / 1.2, 0.0, 1.0) * (1.0 - _flood)
	c.modulate.a = shown
	var name_width := RuneTitle.width_of("BRACERS OF HELHEIM", 50.0)
	RuneTitle.carve(c, "BRACERS OF HELHEIM", Vector2((size.x - name_width) / 2.0, 34.0), 50.0, 7.5, RuneTitle.ICE)
	var under_width := RuneTitle.width_of("THE ENDLESS HUNT", 15.0)
	RuneTitle.carve(c, "THE ENDLESS HUNT", Vector2((size.x - under_width) / 2.0, 101.0), 15.0, 2.4, RuneTitle.AMBER)
	for end: float in [-1.0, 1.0]:
		var from := size.x / 2.0 + end * (under_width / 2.0 + 18.0)
		c.draw_line(Vector2(from, 109.0), Vector2(from + end * 150.0, 109.0), Color(RuneTitle.AMBER, 0.5), 2.0)
		c.draw_rect(Rect2(from + end * 150.0 - 3.0, 106.0, 6.0, 6.0), Color(RuneTitle.AMBER, 0.8))

	var places := _row_places()
	var y := _row_y()
	for i: int in places.size():
		var lit := _lit[i]
		var danger := i == options.size() - 1
		var color := MenuList.IDLE.darkened(0.25).lerp(Title.DANGER if danger else MenuList.LIT, lit)
		RuneTitle.carve(c, (options[i]["name"] as String).to_upper(), Vector2(places[i].x, y - 3.0 * lit), ROW_HEIGHT, 3.4, color)
		if lit > 0.05:
			# A cut line under the chosen row, growing out from its middle, with a diamond on each end.
			var middle := places[i].x + places[i].y / 2.0
			var half := (places[i].y / 2.0 + 10.0) * lit
			c.draw_line(Vector2(middle - half, y + 31.0), Vector2(middle + half, y + 31.0), Color(color, lit), 2.0)
			for end: float in [-1.0, 1.0]:
				var tip := Vector2(middle + end * half, y + 31.0)
				c.draw_colored_polygon([tip + Vector2(0, -5), tip + Vector2(5, 0), tip + Vector2(0, 5), tip + Vector2(-5, 0)], Color(color, lit))
	var font := ThemeDB.fallback_font
	var option: Dictionary = options[_picked]
	var note: String = option["note"] + ("      %s" % option["more"] if option.has("more") else "")
	var note_width := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	c.draw_string_outline(font, Vector2((size.x - note_width) / 2.0, y + 60.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.01, 0.02, 0.05, 0.9))
	c.draw_string(font, Vector2((size.x - note_width) / 2.0, y + 60.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MenuList.NOTE)
