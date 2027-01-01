class_name DangerView
extends ColorRect
## Reddens the screen edges on a hit, and beats like a heart at low health.
## The heartbeat is a warning, so it is heard even with screen effects off.

## Share of health below which the heart is heard.
const LOW := 0.35
## Seconds between beats, from just low to nearly dead.
const CALM_BEAT := 1.05
const FAST_BEAT := 0.6
const BEAT_FLASH := 0.4
## Shortest time between two flashes, whatever causes them. More than three a second can harm.
const FLASH_GAP := 0.4
const STRONGEST := 0.85

@export var player: Player

## Jumps up on a hit or a beat, then falls to 0.
var _flash := 0.0
## The strongest flash waiting for its turn.
var _next_flash := 0.0
var _gap_left := 0.0
var _beat_left := 0.0
## Steady red while health is low.
var _steady := 0.0


func _ready() -> void:
	player.hurt.connect(func(share: float) -> void: _ask_flash(clampf(0.35 + share * 2.5, 0.0, 1.0)))


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if player.is_dead():
		# The red of the last blow does not hang there through the slow motion of his fall.
		delta /= Engine.time_scale
		_next_flash = 0.0
	var danger := _danger()
	Sound.set_danger(danger)
	_beat_left = maxf(0.0, _beat_left - delta)
	if danger > 0.0 and _beat_left <= 0.0:
		_beat_left = lerpf(CALM_BEAT, FAST_BEAT, danger)
		_ask_flash(BEAT_FLASH)
		Sound.play(&"heartbeat")
	_flash = maxf(0.0, _flash - delta * 2.5)
	_gap_left -= delta
	if _next_flash > 0.0 and _gap_left <= 0.0:
		_flash = maxf(_flash, _next_flash)
		_next_flash = 0.0
		_gap_left = FLASH_GAP
	_steady = move_toward(_steady, 0.3 + 0.25 * danger if danger > 0.0 else 0.0, delta)
	(material as ShaderMaterial).set_shader_parameter(&"strength", lerpf(_steady, STRONGEST, _flash) * Settings.screen_effects)


func _ask_flash(size: float) -> void:
	_next_flash = maxf(_next_flash, size)


## 0 while health is fine, up to 1 when nearly dead.
func _danger() -> float:
	if player.is_dead() or player.won:
		return 0.0
	return clampf(1.0 - player.health / player.max_health() / LOW, 0.0, 1.0)
