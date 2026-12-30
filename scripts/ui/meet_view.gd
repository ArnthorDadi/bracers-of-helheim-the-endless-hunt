class_name MeetView
extends ScreenFrame
## One of the dead, or a boss, that he sees for the first time: the fight stands still, and a card shows who it is, what it
## does and what to do about it. On the card it does it, to a hunter who only stands there (ShowStage).
## Several met at once are shown one after the other.

## It does not listen at first, so a blow he was throwing does not turn the card (docs/ui/ux-rules.md).
const DEAF := 0.6
const STAGE := Vector2(640, 420)
const WORDS_AT := 688.0
const WORDS_WIDE := 432.0
const BOARD := Color(0.035, 0.045, 0.07)

var _level: Level
## Each is [enemy, title, words]. The first is on the card.
var _waiting: Array[Array] = []
var _total := 0
var _stage := ShowStage.new(STAGE)
var _said := Label.new()
var _deaf := 0.0


func _init() -> void:
	super()
	hint = "Enter  go on"
	_stage.position = Vector2.ZERO
	content.add_child(_stage)
	_said.position = Vector2(WORDS_AT, 24.0)
	_said.size = Vector2(WORDS_WIDE, STAGE.y)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.add_theme_font_size_override(&"font_size", TypeScale.LEAD)
	_said.add_theme_color_override(&"font_color", Palette.TEXT)
	_said.add_theme_constant_override(&"line_spacing", 8)
	content.add_child(_said)
	closed.connect(_stage.clear)


## One more for the card. The first opens it.
func meet(level: Level, enemy: Draugr, title: String, words: Array[String]) -> void:
	_level = level
	_waiting.append([enemy, title, words])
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
	# One who fell while his card waited is still told of, but cannot be shown.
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
	var enemy: Draugr = now[0] if is_instance_valid(now[0]) else null
	heading = now[1]
	var words: Array[String] = now[2]
	_said.text = "\n\n".join(words)
	var kind := "A boss" if Level.way_of(heading) != "" else "New among the dead"
	line = kind if _total <= 1 else "%s    %d of %d" % [kind, _total - _waiting.size() + 1, _total]
	_deaf = DEAF
	_age = 0.0
	if enemy != null:
		_stage.play(enemy, _level)
	else:
		_stage.clear()


func _process(delta: float) -> void:
	super(delta)
	_deaf = maxf(0.0, _deaf - delta)


func _input(event: InputEvent) -> void:
	if not visible or top() != self or _deaf > 0.0:
		return
	if event.is_action_pressed(&"ui_accept") or (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		go_on()


func _draw() -> void:
	super()
	# The board the stage stands on: a dark sheet with a cut edge, and the floor as a paler round under them.
	var board := Rect2(content.position, STAGE)
	draw_rect(board.grow(4.0), Color(Paper.EDGE, 0.55))
	draw_rect(board, BOARD)
	var middle := board.get_center() + Vector2(0, 40)
	var round: PackedVector2Array = []
	for i: int in 40:
		round.append(middle + Vector2(cos(TAU * i / 40.0) * STAGE.x * 0.44, sin(TAU * i / 40.0) * STAGE.y * 0.3))
	draw_colored_polygon(round, Color(1, 1, 1, 0.045))
