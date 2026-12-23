class_name DamageNumber
extends Node2D

const DURATION := 0.65

var _text: String
var _color: Color
var _size: float
var _age := 0.0


static func create(at: Vector2, amount: float, color: Color, size: float = 1.0) -> DamageNumber:
	var number := DamageNumber.new()
	number.visible = Settings.damage_numbers
	number.position = at + Vector2(randf_range(-10, 10), randf_range(-6, 6))
	number.material = Iso.glow()
	number.z_index = 10
	number._text = str(roundi(amount))
	number._color = color
	number._size = size
	return number


func _process(delta: float) -> void:
	_age += delta
	position.y -= 55.0 * delta
	modulate.a = minf(1.0, (DURATION - _age) / 0.25)
	if _age >= DURATION:
		queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var size := roundi(20.0 * _size)
	draw_string_outline(font, Vector2(-30, 0), _text, HORIZONTAL_ALIGNMENT_CENTER, 60, size, 6, Color(0, 0, 0, 0.85))
	draw_string(font, Vector2(-30, 0), _text, HORIZONTAL_ALIGNMENT_CENTER, 60, size, _color)
