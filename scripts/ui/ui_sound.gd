class_name UiSound
extends RefCounted
## The four sounds every menu makes, so that a move, a choice, a step back and a refusal sound the same on every
## screen. The step back and the refusal are the move and the press, lower: there is no recording of their own yet.

## The last few sounds made, by name, newest last. For tests: two of the four share a recording.
static var heard: Array[StringName] = []


static func move() -> void:
	_note(&"move")
	Sound.play(&"ui_move")


static func accept() -> void:
	_note(&"accept")
	Sound.play(&"ui_press")


static func back() -> void:
	_note(&"back")
	Sound.play(&"ui_move", 0.0, 0.7)


## He asked for what he cannot have.
static func deny() -> void:
	_note(&"deny")
	Sound.play(&"ui_press", 4.0, 0.55)


static func _note(sound: StringName) -> void:
	heard.append(sound)
	if heard.size() > 16:
		heard.pop_front()
