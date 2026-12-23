class_name RuneMark
extends Node2D
## The rune of a skill, burnt into the floor under the player as he uses it.

const LIFE := 0.5
const SNAP := 0.09
## Half the width on the ground. Large enough to show around his feet.
const REACH := 105.0

var _strokes: PackedVector2Array = []
var _color: Color
var _age := 0.0


static func create(at: Vector2, rune: Rune) -> RuneMark:
	var mark := RuneMark.new()
	mark.position = Iso.to_screen(at)
	mark.material = Iso.glow()
	# Under the warnings of enemy attacks.
	mark.z_index = -2
	mark._color = rune.color
	# Along the floor tiles, or it would seem to stand upright.
	for point: Vector2 in rune.glyph:
		mark._strokes.append((point - Vector2(0.5, 0.5)).rotated(PI / 4.0) * 2.0 * REACH)
	return mark


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	# Stamped down at once, then it cools from white to its color and fades.
	var stamped := minf(1.0, _age / SNAP)
	var left := 1.0 - minf(1.0, _age / LIFE)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH * lerpf(1.5, 1.0, stamped))
	draw_multiline(_strokes, Color(_color, 0.2 * left * stamped), 28.0)
	draw_multiline(_strokes, Color(_color.lerp(Color.WHITE, left * left * 0.8), 0.85 * left * stamped), 9.0)
