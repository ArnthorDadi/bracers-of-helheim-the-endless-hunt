class_name TitleGate
extends Control
## The living picture of the title: the gate of Helheim, him small in front of it, and the choices in a row
## under it. The gate answers the chosen row.

## He is through the gate and the light has taken the screen: time to start the game.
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
## Between two lines of rows.
const LINE_GAP := 44.0
## Seconds between his practice strokes on the sparring row.
const STROKE_REST := 1.5
## Seconds from the press to the game starting.
const ENTER_TIME := 2.4
## Where pages opened over the picture are read: the left of it goes dark.
const VEIL := 0.62
const NAME := "BRACERS OF HELHEIM"
const UNDER_NAME := "THE ENDLESS HUNT"
const NAME_HEIGHT := 50.0
const UNDER_HEIGHT := 15.0
const LEADS_HEIGHT := 58.0
## The light takes the screen at the end and the words are cut dark in it. With screen effects turned down
## the screen goes dark instead of flashing white, and the words are pale.
const AFTER_DARK := Color(0.02, 0.07, 0.1)
const FLOOD_LIGHT := Color(0.93, 1.0, 1.0)
const FLOOD_DARK := Color(0.0, 0.01, 0.03)

## How deep the saved game is. That many marks stay lit up the sides of the doorway.
var depth := 0

var _rows: Array[Row] = []
var _lines := 1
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
## Drawn over the flooded screen at the end: where he is going.
var _after := Control.new()
var _note := Label.new()
var _leads_to := ""
var _leads_width := 0.0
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
var _name_width := RuneTitle.width_of(NAME, NAME_HEIGHT)
var _under_width := RuneTitle.width_of(UNDER_NAME, UNDER_HEIGHT)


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
	_viking.scale = Vector2(3.4, 3.4)
	_holder.add_child(_viking)
	for layer: Control in [_over, _after]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(layer)
	_over.draw.connect(_draw_over)
	_after.draw.connect(_draw_after)
	_note.add_theme_font_size_override("font_size", 15)
	_note.add_theme_constant_override("outline_size", 5)
	_note.add_theme_color_override("font_outline_color", Palette.outline())
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(_note)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_rows()


## A choice in the row under the picture. `note` is the quiet line shown while it is the chosen one, and
## `lit_color` the colour of its words then.
func add_row(text: String, action: Callable, answer: Mood, note := "", note_color := MenuList.NOTE, lit_color := MenuList.LIT) -> Button:
	var row := Row.new()
	row.button = Button.new()
	row.button.text = text
	row.button.flat = true
	# The words are cut by _draw_over. The button is only there to be chosen and pressed.
	for color: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		row.button.add_theme_color_override(color, Color.TRANSPARENT)
	for box: String in ["normal", "focus", "hover", "pressed"]:
		row.button.add_theme_stylebox_override(box, StyleBoxEmpty.new())
	row.button.focus_entered.connect(_pick.bind(_rows.size()))
	row.button.mouse_entered.connect(row.button.grab_focus)
	row.button.pressed.connect(func() -> void:
		UiSound.accept()
		action.call())
	row.button.visible = _rows_shown
	row.mood = answer
	row.note = note
	row.note_color = note_color
	row.lit_color = lit_color
	row.width = RuneTitle.width_of(text.to_upper(), ROW_HEIGHT)
	row.line = _lines - 1
	add_child(row.button)
	_rows.append(row)
	_place_rows()
	_link_rows()
	return row.button


## The rows added from here on stand on a line of their own, under those before.
func next_line() -> void:
	_lines += 1


## Left and right walk a line, round at its ends. Up and down go to the nearest on the other line, or walk too
## when there is one line only.
func _link_rows() -> void:
	for row: Row in _rows:
		var own := _rows.filter(func(other: Row) -> bool: return other.line == row.line)
		var at := own.find(row)
		var before: NodePath = (own[wrapi(at - 1, 0, own.size())] as Row).button.get_path()
		var after: NodePath = (own[wrapi(at + 1, 0, own.size())] as Row).button.get_path()
		row.button.focus_neighbor_left = before
		row.button.focus_neighbor_right = after
		row.button.focus_neighbor_top = before if _lines == 1 else _nearest(row, row.line - 1)
		row.button.focus_neighbor_bottom = after if _lines == 1 else _nearest(row, row.line + 1)
		var all := _rows.find(row)
		row.button.focus_previous = _rows[wrapi(all - 1, 0, _rows.size())].button.get_path()
		row.button.focus_next = _rows[wrapi(all + 1, 0, _rows.size())].button.get_path()


func _nearest(row: Row, line: int) -> NodePath:
	var best := row
	for other: Row in _rows:
		if other.line == wrapi(line, 0, _lines) and other != row and (best == row or absf(other.at + other.width / 2.0 - row.at - row.width / 2.0) < absf(best.at + best.width / 2.0 - row.at - row.width / 2.0)):
			best = other
	return best.button.get_path()


func clear_rows() -> void:
	for row: Row in _rows:
		# At once: a row on its way out could still be found and pressed.
		row.button.free()
	_rows.clear()
	_lines = 1


## The row of choices gives way to a page opened over the picture, and comes back when the page shuts.
func show_rows(shown: bool) -> void:
	_rows_shown = shown
	for row: Row in _rows:
		row.button.visible = shown
	if shown and not _rows.is_empty():
		# The wait for what is inside starts over.
		_waited = 0.0
		_picked = clampi(_picked, 0, _rows.size() - 1)
		_rows[_picked].button.grab_focus()
	_set_mood(_rows[_picked].mood if shown and not _rows.is_empty() else Mood.CALM)
	_tell()


func mood() -> Mood:
	return _mood


## How much nearer the picture has come: 1 at rest.
func zoom() -> float:
	return _zoom


func _pick(row: int) -> void:
	if row != _picked:
		_waited = 0.0
		UiSound.move()
	_picked = row
	_set_mood(_rows[row].mood)
	_tell()


func _set_mood(to: Mood) -> void:
	if to == Mood.SPAR and _mood != Mood.SPAR:
		_stroke_left = 0.0
		_strokes = 0
	_mood = to


## The quiet line under the row says what the chosen one is.
func _tell() -> void:
	var shown := _rows_shown and _picked < _rows.size()
	_note.text = _rows[_picked].note if shown else ""
	_note.add_theme_color_override("font_color", _rows[_picked].note_color if shown else MenuList.NOTE)


## Through the gate: the doors swing wide, he walks in and the light takes the screen. `leads_to` is cut
## into the flooded screen.
func enter(leads_to: String) -> void:
	if _entering >= 0.0:
		return
	show_rows(false)
	strike()
	_entering = 0.0
	_leads_to = leads_to.to_upper()
	_leads_width = RuneTitle.width_of(_leads_to, LEADS_HEIGHT)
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
	_gate.set_shader_parameter(&"flood", _flood)
	_gate.set_shader_parameter(&"flood_color", FLOOD_DARK.lerp(FLOOD_LIGHT, Settings.screen_effects))
	_gate.set_shader_parameter(&"fires", _fires)
	_gate.set_shader_parameter(&"shade", smoothstep(0.0, 1.0, _shade))
	_gate.set_shader_parameter(&"marks", _marks)
	_gate.set_shader_parameter(&"depth", float(depth))
	_gate.set_shader_parameter(&"flash", _light())
	_gate.set_shader_parameter(&"bolt_x", _bolt_x)
	_gate.set_shader_parameter(&"pointer", Vector2((pointer.x - size.x / 2.0) / size.y, pointer.y / size.y))
	# The eyes in the dark open one by one once the name is cut, and shut when he goes in.
	_gate.set_shader_parameter(&"watchers", clampf((_age - 2.0) / 2.5, 0.0, 1.0) * (1.0 - clampf(_entering * 3.0, 0.0, 1.0)))
	for i: int in _rows.size():
		_rows[i].lit = lerpf(_rows[i].lit, 1.0 if i == _picked else 0.0, 1.0 - exp(-14.0 * delta))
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
	_over.modulate.a = 1.0 - _flood
	_note.modulate.a = clampf((_age - 2.0) / 0.4, 0.0, 1.0) * (1.0 - _veil) * (0.0 if going else 1.0)
	_over.queue_redraw()
	if going:
		_after.queue_redraw()


func _row_y(line: int) -> float:
	return size.y - 112.0 - LINE_GAP * (_lines - 1) / 2.0 + LINE_GAP * line


## Each row's words in a line across the middle, and its button on them with room round for the pointer.
func _place_rows() -> void:
	for line: int in _lines:
		var own := _rows.filter(func(row: Row) -> bool: return row.line == line)
		var total := -ROW_GAP
		for row: Row in own:
			total += row.width + ROW_GAP
		var at := (size.x - total) / 2.0
		for row: Row in own:
			row.at = at
			row.button.position = Vector2(at - 14.0, _row_y(line) - 10.0)
			row.button.size = Vector2(row.width + 28.0, ROW_HEIGHT + 20.0)
			at += row.width + ROW_GAP
	_note.position = Vector2(0.0, _row_y(_lines - 1) + 40.0)
	_note.size = Vector2(size.x, 22.0)


func _draw_over() -> void:
	var c := _over
	RuneTitle.carve(c, NAME, Vector2((size.x - _name_width) / 2.0, 34.0), NAME_HEIGHT, 7.5, RuneTitle.ICE, (_age - 0.6) / 0.8)
	RuneTitle.carve(c, UNDER_NAME, Vector2((size.x - _under_width) / 2.0, 101.0), UNDER_HEIGHT, 2.4, RuneTitle.AMBER, (_age - 1.1) / 0.45)
	var ruled := clampf((_age - 1.3) / 0.4, 0.0, 1.0)
	for end: float in [-1.0, 1.0]:
		var from := size.x / 2.0 + end * (_under_width / 2.0 + 18.0)
		c.draw_line(Vector2(from, 109.0), Vector2(from + end * 150.0 * ruled, 109.0), Color(RuneTitle.AMBER, 0.5 * ruled), 2.0)
		c.draw_rect(Rect2(from + end * 150.0 * ruled - 3.0, 106.0, 6.0, 6.0), Color(RuneTitle.AMBER, 0.8 * ruled))
	# A page is read on the dark of the left wall, and the rows wait behind it.
	if _veil > 0.0:
		var dark := Color(0.0, 0.01, 0.03, 0.88 * _veil)
		var clear := Color(0.0, 0.01, 0.03, 0.0)
		c.draw_polygon([Vector2(0, 124), Vector2(size.x * VEIL, 124), Vector2(size.x * VEIL, size.y), Vector2(0, size.y)], [dark, clear, clear, dark])
	for i: int in _rows.size():
		var row := _rows[i]
		var y := _row_y(row.line)
		# One after another, rising into place.
		var arrived := (1.0 - pow(1.0 - clampf((_age - 1.5 - i * 0.06) / 0.3, 0.0, 1.0), 3.0)) * (1.0 - _veil)
		if arrived <= 0.0:
			continue
		var color := MenuList.IDLE.darkened(0.25).lerp(row.lit_color, row.lit)
		RuneTitle.carve(c, row.button.text.to_upper(), Vector2(row.at, y - 3.0 * row.lit + 14.0 * (1.0 - arrived)), ROW_HEIGHT, 3.4, color, 1.0, arrived)
		if row.lit > 0.02:
			# A cut line under the chosen row, with a mark at each end.
			var line := y + ROW_HEIGHT + 9.0
			var reach := (row.width / 2.0 + 8.0) * row.lit
			var middle := row.at + row.width / 2.0
			c.draw_line(Vector2(middle - reach, line), Vector2(middle + reach, line), Color(color, row.lit * arrived), 2.0)
			for end: float in [-1.0, 1.0]:
				c.draw_rect(Rect2(middle + end * reach - 2.5, line - 2.5, 5.0, 5.0), Color(color, row.lit * arrived))


## Cut into the screen once the light has taken it: where the gate has led him.
func _draw_after() -> void:
	if _entering < 1.1:
		return
	var shown := smoothstep(1.1, 1.4, _entering)
	var height := LEADS_HEIGHT
	var width := _leads_width
	var at := Vector2((size.x - width) / 2.0, size.y / 2.0 - height / 2.0 - 10.0)
	# Dark on the lighter half of what the screen can flood to, pale on the darker.
	var color := AFTER_DARK if Settings.screen_effects >= 0.5 else RuneTitle.ICE
	RuneTitle.carve(_after, _leads_to, at, height, 8.5, color, (_entering - 1.1) / 0.6, shown)
	var rule := width * 0.5 * clampf((_entering - 1.5) / 0.4, 0.0, 1.0)
	_after.draw_line(Vector2(size.x / 2.0 - rule, at.y + height + 22.0), Vector2(size.x / 2.0 + rule, at.y + height + 22.0), Color(color, 0.8 * shown), 3.0)


## The cut letters have no figures, and these suit them better anyway.
static func roman(number: int) -> String:
	var out := ""
	var values: Array[int] = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var letters: Array[String] = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	for i: int in values.size():
		while number >= values[i]:
			out += letters[i]
			number -= values[i]
	return out


## One choice in the row under the picture.
class Row:
	var button: Button
	var mood: TitleGate.Mood
	var note: String
	var note_color: Color
	## Of its words while it is the chosen one.
	var lit_color: Color
	## 0 to 1: how far it has lit up as the chosen one.
	var lit := 0.0
	## Where its words start, and how wide they are.
	var at := 0.0
	var width := 0.0
	## Which line of the rows it stands on, from the top.
	var line := 0
