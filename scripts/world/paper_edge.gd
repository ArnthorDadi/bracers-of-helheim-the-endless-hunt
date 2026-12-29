class_name PaperEdge
extends Node2D
## The paper look for the many: the pale edge and thrown shadow of a body made of sprites. Behind each sprite
## lies a copy of its frame, a margin wider, painted by shaders/paper_edge.gdshader. It looks like Paper.wrap's
## cut paper but needs no copy of the screen, which is what a wrapped body costs: with a swarm awake that was
## nearly twice the time of a frame.

const EDGE: Shader = preload("res://shaders/paper_edge.gdshader")
## In pixels of the screen, as the wrapped look has them.
const WIDTH := 1.5
const DROP := Vector2(5.0, 6.0)

## Paint shared by every body that lies the same way on the screen, so their copies are drawn together.
static var _paints := {}

var _parts: Array[Sprite2D] = []
var _copies: Array[Sprite2D] = []
var _frames: Array[int] = []
## How many pixels of the pictures go to one of the body's own: the finer they are, the wider the edge is in them.
var _fine := 1.0
var _margin := 4.0
var _frame := Vector2(32, 32)
## How the body lay on the screen when the shadow's way was last worked out.
var _lay := NAN
## The colour of the edge that faces the light: the paper's own for the many, their own for elites and bosses.
var _rim := Paper.EDGE


func _ready() -> void:
	for part: Node in get_parent().get_children():
		var sprite := part as Sprite2D
		if sprite == null or sprite.texture == null or not sprite.centered:
			continue
		var copy := Sprite2D.new()
		copy.texture = sprite.texture
		copy.region_enabled = true
		add_child(copy)
		_parts.append(sprite)
		_copies.append(copy)
		_frames.append(-1)
		_frame = sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
		_fine = 1.0 / maxf(absf(sprite.scale.y), 0.01)
	_margin = clampf(ceilf(maxf(DROP.x, DROP.y) / maxf(absf(global_scale.y), 0.5)) + 1.0, 2.0, 12.0) * _fine
	_process(0.0)


func _process(_delta: float) -> void:
	for i: int in _parts.size():
		var part := _parts[i]
		var copy := _copies[i]
		copy.transform = part.transform
		copy.visible = part.visible
		if part.frame != _frames[i]:
			_frames[i] = part.frame
			var frame := part.texture.get_size() / Vector2(part.hframes, part.vframes)
			copy.region_rect = Rect2(Vector2(part.frame_coords) * frame, frame).grow(_margin)
			copy.offset = part.offset
	var lay := global_rotation * 7.0 + global_scale.x + global_scale.y * 3.0
	# A body still rising out of the ground has no height yet, and nothing to throw a shadow.
	if lay != _lay and absf(global_scale.x) > 0.01 and absf(global_scale.y) > 0.01:
		_lay = lay
		var paint := _paint_for()
		for copy: Sprite2D in _copies:
			copy.material = paint


## Lights the edge that faces the light in this colour: how an elite or a boss stands out of the crowd.
func light(color: Color) -> void:
	_rim = color
	_lay = NAN
	if is_inside_tree():
		_process(0.0)


## The body has come to rest for good (a corpse): the copies are right once more and are left alone.
func rest() -> void:
	_lay = NAN
	_process(0.0)
	set_process(false)


func _paint_for() -> ShaderMaterial:
	var key := "%.2f %.2f %.2f %s %s %s %s" % [global_rotation, global_scale.x, global_scale.y, _frame, _margin, _fine, _rim.to_html(false)]
	var paint: ShaderMaterial = _paints.get(key)
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = EDGE
		paint.set_shader_parameter(&"margin", _margin)
		paint.set_shader_parameter(&"edge", Paper.EDGE)
		paint.set_shader_parameter(&"rim", _rim)
		paint.set_shader_parameter(&"frame", _frame)
		# The shadow falls down and to the right on the screen however the body is turned or mirrored.
		paint.set_shader_parameter(&"drop", global_transform.affine_inverse().basis_xform(DROP) * _fine)
		paint.set_shader_parameter(&"width", WIDTH * _fine / maxf(absf(global_scale.y), 0.01))
		# A falling body turns through many angles: those paints are not worth keeping.
		if absf(global_rotation) < 0.005 and _paints.size() < 256:
			_paints[key] = paint
	return paint
