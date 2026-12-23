class_name TitleArt
extends Control
## The living picture behind the title menu.

## Painted small and scaled up, which gives the backdrop its pixels.
const SHRINK := 3
const VIKING_AT := Vector2(0.46, 0.866)
const SKY: Shader = preload("res://shaders/title_sky.gdshader")
## What the picture does about the row that is chosen.
enum Mood { CALM, READY, SPAR, LEAVE }

## Seconds from his first practice stroke to the second, and from the second to the next pair.
const STROKE_GAP := 0.45
const STROKE_REST := 1.7
const VIKING: PackedScene = preload("res://scenes/viking_body.tscn")

var _sky := ShaderMaterial.new()
var _painting := ColorRect.new()
var _ledge := Node2D.new()
var _viking: VikingBody
var _drift := Vector2.ZERO
var _flash := 0.0
## A strike on demand. It flashes once and fades, without beats.
var _glow := 0.0
var _next_flash := 4.0
var _mood := Mood.CALM
## 0 to 1: how far the sparks and the shade's eyes have risen to a row that starts the hunt.
var _wake := 0.0
var _embers: CPUParticles2D
## While the sparring row is chosen: seconds to his next practice stroke, and how many he has made.
var _stroke_left := 0.0
var _strokes := 0


func _ready() -> void:
	_sky.shader = SKY
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.stretch_shrink = SHRINK
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	var viewport := SubViewport.new()
	frame.add_child(viewport)
	_painting.material = _sky
	_painting.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(_painting)

	add_child(_ledge)
	_viking = VIKING.instantiate()
	_viking.scale = Vector2(6, 6)
	_ledge.add_child(_viking)
	_embers = _make_embers()
	_ledge.add_child(_embers)


func _process(delta: float) -> void:
	var mouse := (get_local_mouse_position() / size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_drift = _drift.lerp(mouse, 1.0 - exp(-2.5 * delta))
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(5.0, 11.0)
		_flash = 1.0
	_flash *= exp(-4.5 * delta)
	_glow *= exp(-4.5 * delta)
	_sky.set_shader_parameter(&"size", _painting.size)
	_sky.set_shader_parameter(&"drift", _drift)
	_wake = move_toward(_wake, 1.0 if _mood == Mood.READY else 0.0, delta * 2.5)
	_sky.set_shader_parameter(&"flash", _light())
	_sky.set_shader_parameter(&"wake", _wake)
	_embers.speed_scale = 1.0 + _wake * 1.4
	_embers.modulate = Color.WHITE.lerp(Color(1.6, 1.6, 1.6), _wake)
	_ledge.position = viking_at()
	if _mood == Mood.SPAR:
		_practise(delta)
	# About to leave, he turns to the shade: up the screen, which is up and left on the ground.
	_viking.animate(delta, Vector2.ZERO, Vector2(-1, -1) if _mood == Mood.LEAVE else Vector2.LEFT)


func _light() -> float:
	# Two quick beats, like real lightning.
	return maxf(_flash * (0.6 + 0.4 * sin(_flash * 14.0)), _glow) * Settings.screen_effects


## Lightning on demand. Left out right after other lightning, because more than three flashes a second can harm.
func strike() -> void:
	if maxf(_flash, _glow) < 0.01:
		_glow = 1.0
	_next_flash = randf_range(5.0, 11.0)


func mood() -> Mood:
	return _mood


## The chosen row changed.
func set_mood(mood: Mood) -> void:
	if mood == Mood.SPAR and _mood != Mood.SPAR:
		_stroke_left = 0.0
		_strokes = 0
	_mood = mood


## One stroke is over in a blink, so he practises: two strokes close together, a breath, and again.
func _practise(delta: float) -> void:
	_stroke_left -= delta
	if _stroke_left > 0.0:
		return
	var second := _strokes % 2 == 1
	_viking.swing(Rune.Shape.PROJECTILE if second else Rune.Shape.SLAM, Vector2.RIGHT if second else Vector2.LEFT)
	_stroke_left = STROKE_REST if second else STROKE_GAP
	_strokes += 1


func viking_at() -> Vector2:
	return Vector2(size.x / 2.0 + VIKING_AT.x * size.y, VIKING_AT.y * size.y)


## Sparks rising from the bracer hand.
func _make_embers() -> CPUParticles2D:
	var embers := CPUParticles2D.new()
	embers.position = Vector2(30, -82)
	embers.amount = 26
	embers.lifetime = 2.6
	embers.preprocess = 2.6
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 9.0
	embers.direction = Vector2(0.3, -1)
	embers.spread = 28.0
	embers.gravity = Vector2(14, -26)
	embers.initial_velocity_min = 14.0
	embers.initial_velocity_max = 48.0
	embers.scale_amount_min = 2.0
	embers.scale_amount_max = 5.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.7, 1.0, 1.0))
	fade.set_color(1, Color(0.2, 0.7, 1.0, 0.0))
	embers.color_ramp = fade
	return embers
