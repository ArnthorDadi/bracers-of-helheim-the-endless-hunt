class_name HitStop
extends Node
## Freezes time for a moment on big impacts, so they land harder.
## Small hits never use it: in a crowd that would only feel like stutter.

const FROZEN := 0.05
const SLOW := 0.2
const HELD := 0.16
## Real seconds after a stop before the next plain freeze, so chain kills don't stutter.
const REST := 0.35

## Real length of this frame. Dividing by the time scale later in the frame goes wrong when a stop starts in between.
var real_delta := 0.0
## On a stage that only shows something off, time is left alone.
var muted := false
## All in real seconds.
var _freeze_left := 0.0
var _slow_left := 0.0
var _slow_time := 0.0
var _rest_left := 0.0
var _hold_left := 0.0


func _init() -> void:
	# Runs while paused, and before anything that could start a new stop this frame.
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100


## Time freezes, then speeds back up over `slow` seconds.
## Call it from _process or a timer. Earlier in the frame, the freeze comes out too short.
func strike(freeze: float, slow: float = 0.0) -> void:
	if muted or (slow <= 0.0 and _rest_left > 0.0):
		return
	_freeze_left = maxf(_freeze_left, freeze)
	_slow_left = maxf(_slow_left, slow)
	_slow_time = _slow_left
	_rest_left = REST
	Engine.time_scale = FROZEN


## After the freeze time stays nearly still for so long, before it speeds up again.
func hold(seconds: float) -> void:
	_hold_left = seconds


func cancel() -> void:
	_hold_left = 0.0
	_freeze_left = 0.0
	_slow_left = 0.0
	_rest_left = 0.0
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	# Menus open at full speed. The rest of the stop waits for the game.
	if get_tree().paused:
		Engine.time_scale = 1.0
		return
	real_delta = delta / Engine.time_scale
	if _freeze_left > 0.0:
		_freeze_left -= real_delta
	elif _hold_left > 0.0:
		_hold_left -= real_delta
	elif _slow_left > 0.0:
		_slow_left -= real_delta
	else:
		_rest_left = maxf(0.0, _rest_left - real_delta)
	Engine.time_scale = _scale()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _scale() -> float:
	if _freeze_left > 0.0:
		return FROZEN
	if _hold_left > 0.0:
		return HELD
	if _slow_left > 0.0:
		var progress := 1.0 - _slow_left / _slow_time
		return lerpf(SLOW, 1.0, progress * progress)
	return 1.0
