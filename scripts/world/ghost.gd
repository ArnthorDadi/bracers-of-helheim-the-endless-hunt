class_name Ghost
extends Node2D
## An image of a body, left behind by a dodge: pale at first, then deep blue, and it crumbles away pixel by pixel.

const LIFE := 0.3
const FRESH := Color(0.78, 0.97, 1.0, 0.95)
const OLD := Color(0.1, 0.36, 0.78, 0.8)
const SHADER: Shader = preload("res://shaders/ghost.gdshader")

var _paint := ShaderMaterial.new()
var _age := 0.0


static func create(at: Vector2, body: Node2D) -> Ghost:
	var ghost := Ghost.new()
	ghost.position = at
	# Never in front of the one who leaves it.
	ghost.z_index = -1
	ghost._paint.shader = SHADER
	# Only the sprites themselves. What cuts him out of paper around them fills a whole square: painted over, it was a blue box.
	var copy := Node2D.new()
	copy.transform = body.transform
	for part: Node in body.find_children("*", "Sprite2D", true, false):
		var sprite := part as Sprite2D
		if sprite.get_parent() is PaperEdge or not sprite.is_visible_in_tree():
			continue
		var twin := Sprite2D.new()
		twin.texture = sprite.texture
		twin.hframes = sprite.hframes
		twin.vframes = sprite.vframes
		twin.frame = sprite.frame
		twin.transform = body.global_transform.affine_inverse() * sprite.global_transform
		twin.material = ghost._paint
		copy.add_child(twin)
	ghost.add_child(copy)
	ghost._fade()
	return ghost


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	_fade()


func _fade() -> void:
	var share := minf(1.0, _age / LIFE)
	_paint.set_shader_parameter(&"tint", FRESH.lerp(OLD, minf(1.0, share * 2.2)))
	_paint.set_shader_parameter(&"gone", smoothstep(0.25, 1.0, share))
