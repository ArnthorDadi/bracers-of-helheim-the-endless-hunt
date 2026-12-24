class_name Keys
extends RefCounted
## What key or mouse button does what, and the player's own choice of it.
## The project's input map holds the keys the game ships with. A choice is laid over it here and kept
## in the settings file, so the map in the project never has to change.

## Every action he can give a key to, in the order the Controls screen lists them: [action, what it does].
const ACTIONS: Array[Array] = [
	[&"move_up", "Move up"],
	[&"move_down", "Move down"],
	[&"move_left", "Move left"],
	[&"move_right", "Move right"],
	[&"skill_1", "Attack"],
	[&"dodge", "Dodge"],
	[&"use", "Use what you stand at"],
	[&"bracer", "Gear and bag"],
	[&"stats", "Stats"],
	# He casts one skill, so the keys of a third and fourth are the menus' alone. (The project's input
	# map still names them skill_3 and skill_4, and a skill_2 on right click that nothing listens to.)
	[&"skill_3", "In a menu: tab to the left"],
	[&"skill_4", "In a menu: tab to the right"],
	[&"map", "Map"],
	[&"restart", "After a fall: to the hall"]]
const MOUSE_LONG := {MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click"}
const MOUSE_SHORT := {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB"}
## The wheel turns, it is not held, so it cannot be a key.
const WHEEL: Array[int] = [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]

## The keys the game ships with, by action, as codes. Read from the input map before anything is laid over it.
static var _shipped: Dictionary[StringName, String] = {}


static func _remember() -> void:
	if not _shipped.is_empty():
		return
	for row: Array in ACTIONS:
		_shipped[row[0]] = code_of(row[0])


## One input as a short word for the settings file: "k:81" for a key, "m:2" for a mouse button, "" for neither.
static func code(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		return "k:%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton:
		return "m:%d" % (event as InputEventMouseButton).button_index
	return ""


static func event_of(coded: String) -> InputEvent:
	var number := int(coded.substr(2))
	if coded.begins_with("k:") and number > 0:
		var key := InputEventKey.new()
		key.physical_keycode = number as Key
		return key
	if coded.begins_with("m:") and number > 0 and not WHEEL.has(number):
		var button := InputEventMouseButton.new()
		button.button_index = number as MouseButton
		return button
	return null


## The code of what an action answers to now.
static func code_of(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if code(event) != "":
			return code(event)
	return ""


## Whether this input may be given to an action: a key or mouse button going down. Esc is kept for menus.
static func usable(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo and key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed and not WHEEL.has((event as InputEventMouseButton).button_index)
	return false


static func _give(action: StringName, coded: String) -> void:
	var event := event_of(coded)
	if event == null or not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


## Gives an action a new key. If another action had that key, the two change places, so nothing is left
## without one: that other action is returned, or &"" when none was touched.
static func bind(action: StringName, event: InputEvent) -> StringName:
	_remember()
	var wanted := code(event)
	var before := code_of(action)
	if wanted == "" or wanted == before:
		return &""
	var other := &""
	for row: Array in ACTIONS:
		if row[0] != action and code_of(row[0]) == wanted:
			other = row[0]
	_give(action, wanted)
	if other != &"":
		_give(other, before)
	return other


## Back to the keys the game ships with.
static func reset() -> void:
	_remember()
	for action: StringName in _shipped:
		_give(action, _shipped[action])


## True when every action has the key it shipped with.
static func is_default() -> bool:
	return chosen().is_empty()


## His own choices, for the settings file: only the actions that differ from what was shipped.
static func chosen() -> Dictionary:
	_remember()
	var own := {}
	for action: StringName in _shipped:
		if code_of(action) != _shipped[action]:
			own[String(action)] = code_of(action)
	return own


## Lays choices read from the settings file over the shipped keys. Words it does not know are left out.
static func apply(own: Dictionary) -> void:
	reset()
	for action: String in own:
		if _shipped.has(StringName(action)):
			_give(StringName(action), String(own[action]))


## What is written on the key of an action: "Q", "Space", "Left click". `short` for the small labels: "LMB".
static func name_of(action: StringName, short := false) -> String:
	return name_of_code(code_of(action), short)


static func name_of_code(coded: String, short := false) -> String:
	var number := int(coded.substr(2))
	if coded.begins_with("m:"):
		var names: Dictionary = MOUSE_SHORT if short else MOUSE_LONG
		return names.get(number, ("M%d" if short else "Mouse button %d") % number)
	if coded.begins_with("k:"):
		# The letter on his own keyboard for that place, where the system can tell.
		# A run without a screen has no keyboard to ask, and says so loudly.
		var label := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_label_from_physical(number as Key)
		return OS.get_keycode_string(label if label != KEY_NONE else number as Key)
	return "No key"
