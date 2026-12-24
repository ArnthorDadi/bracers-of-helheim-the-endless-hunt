class_name Flourish
extends RefCounted
## A glint that sweeps over something rare, so the eye finds it: the Norns' card, a meeting's tag on a door.

const WAIT := 0.25
const SWEEP := 0.7
const REST := 2.6


## A soft band of `color` crosses `over` from left to right, now and again for as long as it is shown.
static func glint(over: Control, color: Color, width := 60.0) -> TextureRect:
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.0))
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.5, Color(color, 0.5 * color.a))
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 32
	picture.height = 4
	var band := TextureRect.new()
	band.name = "Glint"
	band.texture = picture
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.anchor_bottom = 1.0
	band.offset_right = width
	band.position.x = -width
	over.clip_contents = true
	over.add_child(band)
	var sweep := band.create_tween().set_loops()
	sweep.tween_interval(WAIT)
	# Read at each step, so it still crosses all of it once a label has found its size.
	sweep.tween_method(func(along: float) -> void: band.position.x = lerpf(-width, over.size.x, along), 0.0, 1.0, SWEEP)
	sweep.tween_interval(REST)
	return band
