class_name FallScreen
extends Control
## The end of a hunt as a screen of its own: what `FallView` sums up, and under a fall the ways on
## from it as carved buttons, so the keys and the mouse both have something to choose.

## He goes back to the hall.
signal home
## He hunts again at once, through the quiet door.
signal again

## Seconds after a fall before its buttons hear anything: the keys he was fighting with choose nothing.
const DEAF := 1.0
## From the bottom of the screen up to the buttons. `FallView.FOOT` keeps the last line clear of them: the two go together.
const FOOT := 76.0
const GAP := 56

var player: Player
## The real seconds of this frame, which slow motion does not stretch.
var clock := func() -> float: return 0.0
var view := FallView.new()
var _ending := false
var _buttons := HBoxContainer.new()
var _armed := false
## A menu lies over this: it is not seen, and its buttons are no stops, so no key of the menu's presses one.
var covered := false:
	set(value):
		covered = value
		modulate.a = 0.0 if covered else 1.0
		if covered:
			_disarm()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Only its buttons take the mouse.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_buttons.add_theme_constant_override("separation", GAP)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
	visible = false


## He fell. A sparring bout has one way on: again.
func fell(level: Level, killer: String, sparring: bool) -> void:
	_ending = false
	view.show(level, killer)
	if Bare.on:
		_offer([["Fight again", &"use", again], ["Back to the title", &"restart", home]])
		return
	_offer([["Again", &"restart", home]] if sparring else [["Back to the hall", &"restart", home], ["Hunt again at once", &"use", again]])


## The hunt is won. Any key goes on, so it has no button.
func show_ending(below: bool, hint: bool, gifts: Array[int] = [], road: Dictionary[int, int] = {}, reached := 1, relics: Array[StringName] = []) -> void:
	_ending = true
	view.show_win(player.inventory, below, hint, gifts, road, reached, relics)
	_offer([])


## A bare run is won. Any key fights it again.
func show_bare_ending(level: Level, seconds: float) -> void:
	_ending = true
	view.show_bare_win(level, seconds)
	_offer([])


func close_ending() -> void:
	_ending = false
	_shut()


func is_ending() -> bool:
	return _ending


## Seconds the ending has been up.
func ending_age() -> float:
	return view.age() if _ending else 0.0


## The buttons under a fall, in order.
func buttons() -> Array[CarvedButton]:
	var all: Array[CarvedButton] = []
	for child: Node in _buttons.get_children():
		if not child.is_queued_for_deletion():
			all.append(child as CarvedButton)
	return all


func is_armed() -> bool:
	return _armed


func _offer(ways: Array) -> void:
	for old: Node in _buttons.get_children():
		_buttons.remove_child(old)
		old.queue_free()
	for way: Array in ways:
		var button := CarvedButton.new(way[0])
		# The key that does the same, as before there were buttons.
		button.trailing = FallView.key_of(way[1])
		button.trailing_color = Palette.QUIET
		# Until the screen is armed it is no stop and hears no click.
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var told: Signal = way[2]
		button.chosen.connect(func() -> void:
			_shut()
			told.emit())
		_buttons.add_child(button)
	_buttons.modulate.a = 0.0
	_armed = false
	visible = true


func _shut() -> void:
	visible = false
	_disarm()


## The buttons hear nothing and hold no mark, until `_process` arms them again.
func _disarm() -> void:
	_armed = false
	for button: CarvedButton in buttons():
		if button.has_focus():
			button.release_focus()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if not visible:
		return
	# He stands again: a key took him on.
	if not _ending and not player.is_dead():
		_shut()
		return
	view.update(clock.call())
	_buttons.reset_size()
	_buttons.position = Vector2((size.x - _buttons.size.x) / 2.0, size.y - FOOT)
	# Not while the key that chooses is still down from the fight: it must be let go first.
	if not _armed and not covered and view.age() >= DEAF and not buttons().is_empty() and not Input.is_action_pressed(&"ui_accept"):
		_armed = true
		for button: CarvedButton in buttons():
			button.focus_mode = Control.FOCUS_ALL
			button.mouse_filter = Control.MOUSE_FILTER_STOP
	_buttons.modulate.a = move_toward(_buttons.modulate.a, 1.0 if _armed else 0.0, clock.call() * 4.0)
	# The mark is on the first way on, and comes back to it when a menu over this has closed.
	if _armed and get_viewport().gui_get_focus_owner() == null:
		buttons()[0].mark_quietly()
	queue_redraw()


func _draw() -> void:
	view.draw(self, size)
