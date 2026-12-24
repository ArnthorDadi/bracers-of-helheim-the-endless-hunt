class_name TitleGate
extends Control
## The living picture of the title: the gate of Helheim, him small in front of it, and the choices in a row
## under it. The gate answers the chosen row.

## He is through the gate and the screen is white: time to start the game.
signal entered

## Painted small and scaled up, which gives the picture its pixels.
const SHRINK := 3
const GATE: Shader = preload("res://shaders/title_gate.gdshader")
const VIKING: PackedScene = preload("res://scenes/viking_body.tscn")
## What the picture does about the row that is chosen. CALM is for when another page is open.
enum Mood { CALM, READY, SPAR, MARKS, LEAVE }
## How far the doors stand open in each mood. Rows that start the hunt open them, Quit shuts them.
const OPEN := {Mood.CALM: 0.26, Mood.READY: 0.62, Mood.SPAR: 0.34, Mood.MARKS: 0.26, Mood.LEAVE: 0.03}
const STANDS := Vector2(0.0, 0.8)
const ROW_HEIGHT := 21.0
const ROW_GAP := 54.0
## Seconds between his practice strokes on the sparring row.
const STROKE_REST := 1.5
## Seconds from the press to the white screen being done with.
const ENTER_TIME := 2.4
## Where pages opened over the picture are read: the left of it goes dark.
const VEIL := 0.62

## How deep the saved game is. That many marks stay lit up the sides of the doorway.
var depth := 0

var _rows: Array[Button] = []
var _moods: Array[Mood] = []
var _notes: Array[String] = []
var _note_colors: Array[Color] = []
var _dangers: Array[bool] = []
var _lit: Array[float] = []
var _picked := 0
var _rows_shown := true
var _mood := Mood.CALM
var _age := 0.0
var _open := 0.0
var _flood := 0.0
## Seconds since he set off through the gate, or -1.
var _entering := -1.0
var _gate := ShaderMaterial.new()
var _painting := ColorRect.new()
var _frame := SubViewportContainer.new()
var _holder := Node2D.new()
var _viking: VikingBody
var _over := Control.new()
## Drawn over the white at the end: where he is going.
var _after := Control.new()
var _note := Label.new()
var _leads_to := ""
var _drift := Vector2.ZERO
var _stroke_left := 0.0
var _strokes := 0
var _fires := 0.0
var _shade := 0.0
var _marks := 0.0
## Seconds the chosen row has stayed chosen.
var _waited := 0.0
var _shake := 0.0
var _slammed := true
var _roared := false
var _opened := false
var _veil := 0.0
var _zoom := 1.0
## Lightning over the wall: the natural kind in two beats, and a strike on demand that flashes once.
var _flash := 0.0
var _glow := 0.0
var _next_flash := 2.6
var _bolt_x := 0.35


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gate.shader = GATE
	_frame.stretch = true
	_frame.stretch_shrink = SHRINK
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	var viewport := SubViewport.new()
	_frame.add_child(viewport)
	_painting.material = _gate
	_painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(_painting)
	add_child(_holder)
	_viking = VIKING.instantiate()
	_viking.scale = Vector2(4, 4)
	_holder.add_child(_viking)
	for layer: Control in [_over, _after]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(layer)
	_over.draw.connect(_draw_over)
	_after.draw.connect(_draw_after)
	_note.add_theme_font_size_override("font_size", 15)
	_note.add_theme_constant_override("outline_size", 5)
	_note.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(_note)


## A choice in the row under the picture. `note` is the quiet line shown while it is the chosen one.
func add_row(text: String, action: Callable, mood: Mood, note := "", note_color := MenuList.NOTE, danger := false) -> Button:
	var row := Button.new()
	row.text = text
	row.flat = true
	# The words are cut by _draw_over. The button is only there to be chosen and pressed.
	for name: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		row.add_theme_color_override(name, Color.TRANSPARENT)
	for name: String in ["normal", "focus", "hover", "pressed"]:
		row.add_theme_stylebox_override(name, StyleBoxEmpty.new())
	var at := _rows.size()
	row.focus_entered.connect(_pick.bind(at))
	row.mouse_entered.connect(row.grab_focus)
	row.pressed.connect(func() -> void:
		Sound.play(&"ui_press")
		action.call())
	row.visible = _rows_shown
	add_child(row)
	_rows.append(row)
	_moods.append(mood)
	_notes.append(note)
	_note_colors.append(note_color)
	_dangers.append(danger)
	_lit.append(0.0)
	# Left and right walk the row, and so do up and down. It goes round at the ends.
	for i: int in _rows.size():
		var before := _rows[wrapi(i - 1, 0, _rows.size())].get_path()
		var after := _rows[wrapi(i + 1, 0, _rows.size())].get_path()
		_rows[i].focus_neighbor_left = before
		_rows[i].focus_neighbor_top = before
		_rows[i].focus_previous = before
		_rows[i].focus_neighbor_right = after
		_rows[i].focus_neighbor_bottom = after
		_rows[i].focus_next = after
	_place_rows()
	return row


func clear_rows() -> void:
	for row: Button in _rows:
		# At once: a row on its way out could still be found and pressed.
		row.free()
	_rows.clear()
	_moods.clear()
	_notes.clear()
	_note_colors.clear()
	_dangers.clear()
	_lit.clear()


## The row of choices gives way to a page opened over the picture, and comes back when the page shuts.
func show_rows(shown: bool) -> void:
	_rows_shown = shown
	for row: Button in _rows:
		row.visible = shown
	if shown and not _rows.is_empty():
		_picked = clampi(_picked, 0, _rows.size() - 1)
		_rows[_picked].grab_focus()
	_set_mood(_moods[_picked] if shown and not _rows.is_empty() else Mood.CALM)
	_tell()


func mood() -> Mood:
	return _mood


## How much nearer the picture has come: 1 at rest.
func zoom() -> float:
	return _zoom


func _pick(row: int) -> void:
	if row != _picked:
		_waited = 0.0
		Sound.play(&"ui_move")
	_picked = row
	_set_mood(_moods[row])
	_tell()


func _set_mood(mood: Mood) -> void:
	if mood == Mood.SPAR and _mood != Mood.SPAR:
		_stroke_left = 0.0
		_strokes = 0
	_mood = mood


## The quiet line under the row says what the chosen one is.
func _tell() -> void:
	var shown := _rows_shown and _picked < _notes.size()
	_note.text = _notes[_picked] if shown else ""
	_note.add_theme_color_override("font_color", _note_colors[_picked] if shown else MenuList.NOTE)


## Through the gate: the doors swing wide, he walks in and the light takes the screen. `leads_to` is cut
## into the white.
func enter(leads_to: String) -> void:
	if _entering >= 0.0:
		return
	show_rows(false)
	strike()
	_entering = 0.0
	_leads_to = leads_to.to_upper()
	_shake = 0.8
	_viking.swing(Rune.Shape.SLAM, Vector2.UP)
	Sound.play(&"portal_enter")
	Sound.play(&"power_up")
	Sound.play(&"howl", 4.0)


func _light() -> float:
	# Two quick beats, like real lightning.
	return maxf(_flash * (0.6 + 0.4 * sin(_flash * 14.0)), _glow) * Settings.screen_effects


## Lightning on demand. Left out right after other lightning, because more than three flashes a second can harm.
func strike() -> void:
	if maxf(_flash, _glow) < 0.01:
		_glow = 1.0
		_aim_bolt()
	_next_flash = randf_range(5.0, 11.0)


func _aim_bolt() -> void:
	_bolt_x = randf_range(0.3, 0.75) * (1.0 if randf() < 0.5 else -1.0)


func _process(delta: float) -> void:
	_age += delta
	_waited += delta
	var pointer := get_local_mouse_position()
	var mouse := (pointer / size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_drift = _drift.lerp(mouse, 1.0 - exp(-2.5 * delta))
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(5.0, 11.0)
		_flash = 1.0
		_aim_bolt()
	_flash *= exp(-4.5 * delta)
	_glow *= exp(-4.5 * delta)
	var going := _entering >= 0.0
	# First the fires, then the doors, then the name, then the rows.
	_fires = clampf((_age - 0.1) / 0.5, 0.0, 1.0)
	var goal: float = OPEN[_mood] if _age > 0.4 else 0.0
	if _age > 0.4 and not _opened:
		_opened = true
		Sound.play(&"open", 0.0, 0.6)
	var hunting := _mood == Mood.READY and not going and _age > 2.0
	if going:
		# It does not step aside for him.
		_shade = move_toward(_shade, 1.0, delta * 2.5)
	else:
		# Stay on a row that starts the hunt, and what waits inside comes to look.
		_shade = move_toward(_shade, clampf((_waited - 2.2) * 0.5, 0.0, 1.0) if hunting else 0.0, delta * (0.45 if hunting else 1.6))
	_marks = move_toward(_marks, 1.0 if _mood == Mood.MARKS or going else 0.0, delta * 1.8)
	if _shade > 0.55 and not _roared:
		_roared = true
		Sound.play(&"boss_roar", 9.0, 0.7)
	var quits := _mood == Mood.LEAVE and not going
	if not quits:
		_slammed = false
	elif _open < 0.07 and not _slammed:
		_slammed = true
		_shake = 1.0
		Sound.play(&"slam", 0.0, 0.7)
	_shake *= exp(-8.0 * delta)
	var walked := 0.0
	if going:
		var before := _entering
		_entering += delta
		goal = 1.0
		walked = clampf((_entering - 0.2) / 1.1, 0.0, 1.0)
		_flood = smoothstep(0.7, 1.3, _entering)
		if before < ENTER_TIME and _entering >= ENTER_TIME:
			entered.emit()
	# The doors are heavy: they start slowly. Quit slams them, and the first opening is brisk.
	_open = lerpf(_open, goal, 1.0 - exp(-(5.0 if quits else (3.2 if _age < 2.5 else 1.6)) * delta))
	_gate.set_shader_parameter(&"size", _painting.size)
	_gate.set_shader_parameter(&"drift", _drift)
	_gate.set_shader_parameter(&"open", _open)
	_gate.set_shader_parameter(&"flood", _flood * Settings.screen_effects)
	_gate.set_shader_parameter(&"fires", _fires)
	_gate.set_shader_parameter(&"shade", smoothstep(0.0, 1.0, _shade))
	_gate.set_shader_parameter(&"marks", _marks)
	_gate.set_shader_parameter(&"depth", float(depth))
	_gate.set_shader_parameter(&"flash", _light())
	_gate.set_shader_parameter(&"bolt_x", _bolt_x)
	_gate.set_shader_parameter(&"pointer", Vector2((pointer.x - size.x / 2.0) / size.y, pointer.y / size.y))
	# The eyes in the dark open one by one once the name is cut, and shut when he goes in.
	_gate.set_shader_parameter(&"watchers", clampf((_age - 2.0) / 2.5, 0.0, 1.0) * (1.0 - clampf(_entering * 3.0, 0.0, 1.0)))
	for i: int in _lit.size():
		_lit[i] = lerpf(_lit[i], 1.0 if i == _picked else 0.0, 1.0 - exp(-14.0 * delta))
	# He walks up the causeway into the light, smaller as he goes, and gives a little ground when the shade
	# comes to look.
	var at := (STANDS + Vector2(0.0, 0.014) * smoothstep(0.3, 1.0, _shade) * (1.0 - walked)).lerp(Vector2(0.0, 0.69), walked)
	_gate.set_shader_parameter(&"him", at)
	_holder.modulate = Color(1, 1, 1, 1.0 - smoothstep(0.75, 1.0, walked))
	if _mood == Mood.SPAR and not going:
		_stroke_left -= delta
		if _stroke_left <= 0.0:
			_viking.swing(Rune.Shape.SLAM, Vector2.UP)
			_stroke_left = STROKE_REST
			_strokes += 1
	# The picture leans in while he waits at a row that starts the hunt, and rushes the gate when he goes.
	var push := 0.035 * smoothstep(1.0, 9.0, _waited) if hunting else 0.0
	if going:
		push = 0.035 + 0.5 * pow(clampf(_entering / 1.3, 0.0, 1.0), 2.5)
	_zoom = 1.0 + push * Settings.screen_effects
	var middle := Vector2(size.x / 2.0, size.y * 0.5)
	_frame.pivot_offset = middle
	_frame.scale = Vector2.ONE * _zoom
	_frame.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * _shake * Settings.screen_effects
	_holder.position = middle + (Vector2(size.x / 2.0 + at.x * size.y, at.y * size.y) - middle) * _zoom
	_holder.scale = Vector2.ONE * _zoom * lerpf(1.0, 0.55, walked)
	# Quit: he turns his back on the gate and looks at you. Else he keeps an eye on the pointer.
	var facing := Vector2(0.2, -1)
	var toward := pointer - (_holder.position + Vector2(0, -40))
	if quits:
		facing = Vector2.DOWN
	elif not going and toward.length() > 30.0:
		facing = toward.normalized()
	_viking.animate(delta, Vector2.UP * 1.2 if walked > 0.0 and walked < 1.0 else Vector2.ZERO, facing)
	_veil = move_toward(_veil, 1.0 if not _rows_shown and not going else 0.0, delta * 4.0)
	_place_rows()
	_note.modulate.a = clampf((_age - 2.0) / 0.4, 0.0, 1.0) * (1.0 - _veil) * (0.0 if going else 1.0)
	_over.queue_redraw()
	_after.queue_redraw()


func _row_y() -> float:
	return size.y - 112.0


## For each row, where its words start and how wide they are.
func _row_places() -> Array[Vector2]:
	var widths: Array[float] = []
	var total := -ROW_GAP
	for row: Button in _rows:
		widths.append(RuneTitle.width_of(row.text.to_upper(), ROW_HEIGHT))
		total += widths.back() + ROW_GAP
	var places: Array[Vector2] = []
	var at := (size.x - total) / 2.0
	for width: float in widths:
		places.append(Vector2(at, width))
		at += width + ROW_GAP
	return places


## Each button lies on its own words, with room round them for the pointer.
func _place_rows() -> void:
	var places := _row_places()
	for i: int in _rows.size():
		_rows[i].position = Vector2(places[i].x - 14.0, _row_y() - 16.0)
		_rows[i].size = Vector2(places[i].y + 28.0, ROW_HEIGHT + 32.0)
	_note.position = Vector2(0.0, _row_y() + 44.0)
	_note.size = Vector2(size.x, 22.0)


func _draw_over() -> void:
	var c := _over
	c.modulate.a = 1.0 - _flood
	var name_width := RuneTitle.width_of("BRACERS OF HELHEIM", 50.0)
	_carve_in(c, "BRACERS OF HELHEIM", Vector2((size.x - name_width) / 2.0, 34.0), 50.0, 7.5, RuneTitle.ICE, (_age - 0.6) / 0.8)
	var under_width := RuneTitle.width_of("THE ENDLESS HUNT", 15.0)
	_carve_in(c, "THE ENDLESS HUNT", Vector2((size.x - under_width) / 2.0, 101.0), 15.0, 2.4, RuneTitle.AMBER, (_age - 1.1) / 0.45)
	var ruled := clampf((_age - 1.3) / 0.4, 0.0, 1.0)
	for end: float in [-1.0, 1.0]:
		var from := size.x / 2.0 + end * (under_width / 2.0 + 18.0)
		c.draw_line(Vector2(from, 109.0), Vector2(from + end * 150.0 * ruled, 109.0), Color(RuneTitle.AMBER, 0.5 * ruled), 2.0)
		c.draw_rect(Rect2(from + end * 150.0 * ruled - 3.0, 106.0, 6.0, 6.0), Color(RuneTitle.AMBER, 0.8 * ruled))
	# A page is read on the dark of the left wall, and the rows wait behind it.
	if _veil > 0.0:
		var dark := Color(0.0, 0.01, 0.03, 0.88 * _veil)
		var clear := Color(0.0, 0.01, 0.03, 0.0)
		c.draw_polygon([Vector2(0, 124), Vector2(size.x * VEIL, 124), Vector2(size.x * VEIL, size.y), Vector2(0, size.y)], [dark, clear, clear, dark])
	var places := _row_places()
	var y := _row_y()
	for i: int in places.size():
		var lit := _lit[i]
		# One after another, rising into place.
		var arrived := (1.0 - pow(1.0 - clampf((_age - 1.5 - i * 0.06) / 0.3, 0.0, 1.0), 3.0)) * (1.0 - _veil)
		if arrived <= 0.0:
			continue
		var color := Color(MenuList.IDLE.darkened(0.25).lerp(Title.DANGER if _dangers[i] else MenuList.LIT, lit), arrived)
		_carve_in(c, _rows[i].text.to_upper(), Vector2(places[i].x, y - 3.0 * lit + 14.0 * (1.0 - arrived)), ROW_HEIGHT, 3.4, color, 1.0, arrived)
		if lit > 0.02:
			# A cut line under the chosen row, with a mark at each end.
			var line := y + ROW_HEIGHT + 9.0
			var reach := (places[i].y / 2.0 + 8.0) * lit
			var middle := places[i].x + places[i].y / 2.0
			c.draw_line(Vector2(middle - reach, line), Vector2(middle + reach, line), Color(color, lit * arrived), 2.0)
			for end: float in [-1.0, 1.0]:
				c.draw_rect(Rect2(middle + end * reach - 2.5, line - 2.5, 5.0, 5.0), Color(color, lit * arrived))


## In the white, cut dark: where the gate has taken him.
func _draw_after() -> void:
	if _entering < 1.1:
		return
	var shown := smoothstep(1.1, 1.4, _entering)
	var height := 58.0
	var width := RuneTitle.width_of(_leads_to, height)
	var at := Vector2((size.x - width) / 2.0, size.y / 2.0 - height / 2.0 - 10.0)
	_carve_in(_after, _leads_to, at, height, 8.5, Color(0.02, 0.07, 0.1), (_entering - 1.1) / 0.6, shown)
	var rule := width * 0.5 * clampf((_entering - 1.5) / 0.4, 0.0, 1.0)
	_after.draw_line(Vector2(size.x / 2.0 - rule, at.y + height + 22.0), Vector2(size.x / 2.0 + rule, at.y + height + 22.0), Color(0.02, 0.07, 0.1, 0.8 * shown), 3.0)


## Cut letters whose strokes are still being cut: `progress` of each, 0 to 1.
func _carve_in(c: CanvasItem, text: String, at: Vector2, height: float, weight: float, color: Color, progress: float, alpha: float = 1.0) -> void:
	if progress <= 0.0:
		return
	var strokes: Array[PackedVector2Array] = []
	for stroke: PackedVector2Array in RuneTitle.strokes_of(text, at, height):
		strokes.append(RuneTitle._part_of(stroke, minf(progress, 1.0)))
	for stroke: PackedVector2Array in strokes:
		RuneTitle.stroke_on(c, stroke, weight + 5.0, Color(0.01, 0.03, 0.06, 0.92 * alpha))
	for stroke: PackedVector2Array in strokes:
		RuneTitle.stroke_on(c, stroke, weight, Color(color.darkened(0.42), alpha * color.a))
	for stroke: PackedVector2Array in strokes:
		var lifted := stroke.duplicate()
		for i: int in lifted.size():
			lifted[i] -= Vector2(weight, weight) * 0.14
		RuneTitle.stroke_on(c, lifted, weight * 0.55, Color(color, alpha * color.a))


## The cut letters have no figures, and these suit them better anyway.
static func roman(number: int) -> String:
	var out := ""
	for step: Array in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while number >= (step[0] as int):
			out += step[1]
			number -= step[0]
	return out
