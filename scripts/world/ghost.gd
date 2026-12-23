class_name Ghost
extends Node2D
## A fading image of a body, left behind by a dodge.

const LIFE := 0.28
const COLOR := Color(0.32, 0.81, 1.0, 0.55)
const SHADER: Shader = preload("res://shaders/ghost.gdshader")

var _paint := ShaderMaterial.new()
var _age := 0.0


static func create(at: Vector2, body: Node2D) -> Ghost:
	var ghost := Ghost.new()
	ghost.position = at
	# Never in front of the one who leaves it.
	ghost.z_index = -1
	ghost._paint.shader = SHADER
	# Without its script, so the copy stays as it is.
	var copy := body.duplicate(0) as Node2D
	copy.modulate = Color.WHITE
	for part: Node in copy.get_children():
		(part as CanvasItem).material = ghost._paint
	ghost.add_child(copy)
	ghost._fade()
	return ghost


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	_fade()


func _fade() -> void:
	_paint.set_shader_parameter(&"tint", Color(COLOR, COLOR.a * maxf(0.0, 1.0 - _age / LIFE)))
