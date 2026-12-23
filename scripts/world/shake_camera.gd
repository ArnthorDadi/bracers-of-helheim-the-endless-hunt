class_name ShakeCamera
extends Camera2D

var _strength := 0.0


func shake(strength: float) -> void:
	_strength = maxf(_strength, strength)


func _process(delta: float) -> void:
	_strength *= exp(-12.0 * delta)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength * Settings.screen_effects
