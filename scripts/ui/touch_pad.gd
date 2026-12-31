class_name TouchPad
extends Control
## Thumbs on glass, for a hunt on a phone: a stick comes up under the left thumb wherever it lands, and round
## buttons under the right dodge, open the map and stop the hunt. He strikes by himself at what is nearest, since
## there is no pointer to aim with. Nothing of it is there until a finger touches the screen.

## Whether fingers, not keys and a pointer, play the game. Once on, it stays on.
static var on := false

## How far the thumb goes from where it landed for a full run.
const STICK_REACH := 90.0
## A thumb this near where it landed, as a share of the reach, does not move him.
const STICK_DEAD := 0.18
## The share of the screen's width, from the left, that takes a thumb as the stick.
const STICK_SHARE := 0.5
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## The actions a pointer's press must no longer give: a finger on the stick is not a strike.
const POINTER_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2"]
const DODGE := &"dodge"
const MAP := &"map"
const STOP := &"ui_cancel"
const DODGE_WIDE := 78.0
const SMALL_WIDE := 42.0

var player: Player
## The finger on the stick, or -1.
var _thumb := -1
var _from := Vector2.ZERO
var _at := Vector2.ZERO
## The finger that holds each button down.
var _held: Dictionary[int, StringName] = {}


static func turn_on() -> void:
	if on:
		return
	on = true
	Settings.auto_fire = true
	for action: StringName in POINTER_ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventMouseButton:
				InputMap.action_erase_event(action, event)


## A phone or a tablet, in a browser or not.
static func is_handheld() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("android") or OS.has_feature("ios")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if is_handheld():
		turn_on()


func _notification(what: int) -> void:
	# A menu over the hunt takes every finger: none is left on the stick or a button.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		let_go()
		queue_redraw()
	elif what == NOTIFICATION_UNPAUSED:
		queue_redraw()


## Whether the stick and buttons are there to be touched.
func is_shown() -> bool:
	return on and player != null and not player.is_dead() and not player.won and not get_tree().paused


## Where each button stands, and how wide it is: [action, middle, half its width].
func buttons() -> Array[Array]:
	return [
		[DODGE, size - Vector2(150.0, 150.0), DODGE_WIDE],
		[MAP, size - Vector2(150.0, 320.0), SMALL_WIDE],
		[STOP, Vector2(size.x - 330.0, size.y - 110.0), SMALL_WIDE],
	]


## Where the thumb pushes him, no longer than 1.
func push() -> Vector2:
	if _thumb < 0:
		return Vector2.ZERO
	var far := (_at - _from) / STICK_REACH
	return Vector2.ZERO if far.length() < STICK_DEAD else far.limit_length(1.0)


func let_go() -> void:
	_thumb = -1
	_held.clear()
	for move: StringName in MOVES:
		Input.action_release(move)
	Input.action_release(DODGE)


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if touch == null and drag == null:
		return
	turn_on()
	if player != null:
		player.use_mouse = false
	if not is_shown():
		return
	if drag != null:
		if drag.index == _thumb:
			_at = drag.position
			_run()
		return
	if touch.pressed:
		for button: Array in buttons():
			if touch.position.distance_to(button[1]) <= float(button[2]) * 1.25:
				_press(touch.index, button[0])
				return
		if _thumb < 0 and touch.position.x < size.x * STICK_SHARE:
			_thumb = touch.index
			_from = touch.position
			_at = touch.position
			_run()
	elif touch.index == _thumb:
		_thumb = -1
		_run()
	elif _held.has(touch.index):
		if _held[touch.index] == DODGE:
			Input.action_release(DODGE)
		_held.erase(touch.index)
		queue_redraw()


func _press(finger: int, action: StringName) -> void:
	_held[finger] = action
	queue_redraw()
	if action == DODGE:
		Input.action_press(DODGE)
		return
	# The map and the stop are heard as keys are, by whoever listens for them.
	for down: bool in [true, false]:
		var key := InputEventAction.new()
		key.action = action
		key.pressed = down
		Input.parse_input_event(key)


func _run() -> void:
	var to := push()
	var each: Array[float] = [maxf(0.0, -to.x), maxf(0.0, to.x), maxf(0.0, -to.y), maxf(0.0, to.y)]
	for i: int in MOVES.size():
		if each[i] > 0.0:
			Input.action_press(MOVES[i], each[i])
		else:
			Input.action_release(MOVES[i])
	queue_redraw()


func _process(_delta: float) -> void:
	if visible != is_shown():
		visible = is_shown()
		if not visible:
			let_go()


func _draw() -> void:
	if not is_shown():
		return
	var ink := Palette.INK
	ink.a = 0.35
	var line := Palette.WOOL
	line.a = 0.55
	var lit := Palette.LIT
	lit.a = 0.8
	if _thumb >= 0:
		draw_circle(_from, STICK_REACH, ink)
		draw_arc(_from, STICK_REACH, 0.0, TAU, 48, line, 3.0, true)
		draw_circle(_from + (_at - _from).limit_length(STICK_REACH), STICK_REACH * 0.42, line)
	else:
		# Where a thumb may land, shown faintly so a first hunt knows.
		var rest := Vector2(170.0, size.y - 170.0)
		draw_arc(rest, STICK_REACH, 0.0, TAU, 48, ink, 3.0, true)
		draw_circle(rest, STICK_REACH * 0.42, ink)
	for button: Array in buttons():
		var middle: Vector2 = button[1]
		var wide: float = button[2]
		var down := _held.values().has(button[0])
		draw_circle(middle, wide, ink)
		draw_arc(middle, wide, 0.0, TAU, 48, lit if down else line, 3.0, true)
		_draw_sign(button[0], middle, wide * 0.42, lit if down else line)


func _draw_sign(action: StringName, middle: Vector2, wide: float, color: Color) -> void:
	match action:
		DODGE:
			# Two arrowheads: a dash.
			for step: float in [-0.5, 0.35]:
				var tip := middle + Vector2(wide * (step + 0.6), 0.0)
				draw_polyline([tip + Vector2(-wide * 0.7, -wide * 0.8), tip, tip + Vector2(-wide * 0.7, wide * 0.8)], color, 5.0, true)
		MAP:
			# Rooms and the ways between.
			for room: Vector2 in [Vector2(-0.6, -0.5), Vector2(0.6, -0.5), Vector2(0.0, 0.6)]:
				draw_rect(Rect2(middle + room * wide - Vector2.ONE * wide * 0.3, Vector2.ONE * wide * 0.6), color, false, 3.0)
			draw_line(middle + Vector2(-0.3, -0.5) * wide, middle + Vector2(0.3, -0.5) * wide, color, 3.0)
			draw_line(middle + Vector2(0.6, -0.2) * wide, middle + Vector2(0.2, 0.3) * wide, color, 3.0)
		STOP:
			for side: float in [-1.0, 1.0]:
				draw_rect(Rect2(middle + Vector2(side * wide * 0.45 - wide * 0.2, -wide * 0.7), Vector2(wide * 0.4, wide * 1.4)), color)
