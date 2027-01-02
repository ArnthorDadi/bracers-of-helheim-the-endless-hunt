class_name MeetView
extends ScreenFrame
## One of the dead, or a boss, that he sees for the first time: the fight stands still, and a card shows who it is, what it
## does and what to do about it. On the left stands what to do, and under it a row for each thing it does (Foe.does).
## On the right it does it, to a hunter who only stands there (ShowStage): all of it by itself, or the one thing whose
## row is marked. The mouse marks the row it is over, the arrows step through them, a tap marks one.
## Several met at once are shown one after the other.

## It does not listen at first, so a blow he was throwing does not turn the card (docs/ui/ux-rules.md).
const DEAF := 0.6
const STAGE := Vector2(640, 420)
const STAGE_AT := 480.0
const WORDS_WIDE := 432.0
## Room for what to do about it, above the rows, and how tall a row is.
const SAID_TALL := 112.0
const ROW_TALL := 84.0
const ROW_GAP := 8.0
const PICTURE := 44.0
const BOARD := Color(0.035, 0.045, 0.07)

var _level: Level
## Each is [his likeness, title, words]. The first is on the card.
var _waiting: Array[Array] = []
var _total := 0
var _stage := ShowStage.new(STAGE)
var _said := Label.new()
## A row for each thing the one on the card does, and which of them is marked: -1 is none, and he does it all.
var _rows: Array[Control] = []
var _marked := -1
var _deaf := 0.0


func _init() -> void:
	super()
	_stage.position = Vector2(STAGE_AT, 0.0)
	content.add_child(_stage)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.size = Vector2(WORDS_WIDE, STAGE.y)
	_said.add_theme_font_size_override(&"font_size", TypeScale.LEAD)
	_said.add_theme_color_override(&"font_color", Palette.TEXT)
	_said.add_theme_constant_override(&"line_spacing", 8)
	_said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_said)
	closed.connect(_stage.clear)


## One more for the card. The first opens it.
func meet(level: Level, like: ShowStage.Likeness, title: String, words: Array[String]) -> void:
	_level = level
	_waiting.append([like, title, words])
	_total += 1
	if not visible:
		_total = _waiting.size()
		open()
		_show()


func waiting() -> int:
	return _waiting.size()


func title_shown() -> String:
	return "" if _waiting.is_empty() else _waiting[0][1]


## The next one, or back to the fight.
func go_on() -> void:
	if not visible:
		return
	_waiting.pop_front()
	if _waiting.is_empty():
		UiSound.back()
		close()
	else:
		UiSound.move()
		_show()


func back() -> bool:
	go_on()
	return true


func _show() -> void:
	var now := _waiting[0]
	heading = now[1]
	var words: Array[String] = now[2]
	_said.text = "\n\n".join(words)
	var kind := "A boss" if Level.way_of(heading) != "" else "New among the dead"
	line = kind if _total <= 1 else "%s    %d of %d" % [kind, _total - _waiting.size() + 1, _total]
	_deaf = DEAF
	_age = 0.0
	_lay_rows(_does())
	hint = "Enter  go on" if _rows.size() < 2 else "Arrows  watch    Enter  go on"
	_marked = -1
	_play()


## How many things the one on the card is said to do, and which of them is marked (-1: none).
func rows() -> int:
	return _rows.size()


func marked() -> int:
	return _marked


## Marks a row, and he does that one thing on the stage.
func mark(row: int) -> void:
	if row == _marked or row < 0 or row >= _rows.size():
		return
	_marked = row
	UiSound.move()
	_play()


func _play() -> void:
	var does := _does()
	for i: int in _rows.size():
		(_rows[i].get_node(^"Name") as Label).add_theme_color_override(&"font_color", Palette.LIT if i == _marked else Palette.ICE)
	_stage.play(_waiting[0][0], _level, does[_marked][3] if _marked >= 0 else ShowStage.BY_HIMSELF)
	queue_redraw()


## What the one on the card does (Foe.does). Nothing for a lord: his words say it.
func _does() -> Array:
	var foe := Foes.titled(heading)
	return foe.does if foe != null else []


## A row for each thing he does: its picture, its name, and a sentence.
func _lay_rows(does: Array) -> void:
	for row: Control in _rows:
		row.queue_free()
	_rows.clear()
	for i: int in does.size():
		var row := Control.new()
		row.position = Vector2(0.0, SAID_TALL + i * (ROW_TALL + ROW_GAP))
		row.size = Vector2(WORDS_WIDE, ROW_TALL)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.texture = RuneArt.picture(does[i][0], Palette.ICE)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.position = Vector2(16.0, (ROW_TALL - PICTURE) / 2.0)
		picture.size = Vector2.ONE * PICTURE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(picture)
		var title := Label.new()
		title.name = "Name"
		title.text = does[i][1]
		title.position = Vector2(76.0, 8.0)
		title.add_theme_font_size_override(&"font_size", TypeScale.LIST)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(title)
		var words := Label.new()
		words.text = does[i][2]
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.max_lines_visible = 2
		words.position = Vector2(76.0, 34.0)
		words.size = Vector2(WORDS_WIDE - 88.0, ROW_TALL - 38.0)
		words.add_theme_font_size_override(&"font_size", TypeScale.BODY)
		words.add_theme_color_override(&"font_color", Palette.TEXT)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(words)
		content.add_child(row)
		_rows.append(row)


## The row this place on the screen lies in, or -1.
func _row_at(at: Vector2) -> int:
	for i: int in _rows.size():
		var row := _rows[i]
		if Rect2(Vector2.ZERO, row.size).has_point(row.get_global_transform_with_canvas().affine_inverse() * at):
			return i
	return -1


func _process(delta: float) -> void:
	super(delta)
	_deaf = maxf(0.0, _deaf - delta)


func _input(event: InputEvent) -> void:
	if not visible or top() != self:
		return
	# Only looking turns nothing, so it is heard from the first moment.
	if event is InputEventMouseMotion:
		mark(_row_at((event as InputEventMouseMotion).position))
	if _deaf > 0.0:
		return
	var click := event as InputEventMouseButton
	if click != null and click.is_pressed() and click.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		# A tap on a row marks it: a finger has no other way to be over one. Anywhere else goes on.
		if _row_at(click.position) >= 0:
			mark(_row_at(click.position))
		else:
			go_on()
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		go_on()
	elif _rows.size() > 1:
		# The arrows and the keys he moves with, as on every screen. A key held down does not run through them.
		for step: int in [-1, 1]:
			if event.is_action_pressed(&"ui_up" if step < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if step < 0 else &"move_down"):
				get_viewport().set_input_as_handled()
				mark(posmod((_marked if _marked >= 0 else (-1 if step > 0 else 0)) + step, _rows.size()))
				return


func _draw() -> void:
	super()
	# The marked row: a sheet under it, and a bar at its edge, for colour is never the only sign.
	if _marked >= 0 and _marked < _rows.size():
		var under := Rect2(content.position + _rows[_marked].position, _rows[_marked].size)
		draw_rect(under, Palette.PANEL)
		draw_rect(Rect2(under.position, Vector2(4.0, under.size.y)), Palette.LIT)
	# The board the stage stands on: a dark sheet with a cut edge, and the floor as a paler round under them.
	var board := Rect2(content.position + _stage.position, STAGE)
	draw_rect(board.grow(4.0), Color(Paper.EDGE, 0.55))
	draw_rect(board, BOARD)
	var middle := board.get_center() + Vector2(0, 40)
	var round: PackedVector2Array = []
	for i: int in 40:
		round.append(middle + Vector2(cos(TAU * i / 40.0) * STAGE.x * 0.44, sin(TAU * i / 40.0) * STAGE.y * 0.3))
	draw_colored_polygon(round, Color(1, 1, 1, 0.045))
