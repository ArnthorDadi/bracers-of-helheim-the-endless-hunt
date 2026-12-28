class_name VikingBody
extends Node2D
## The hunter, cut out of paper and pinned together at his joints: legs stride, arms swing, scarf and cloak trail.
## The whole body leans and stretches on springs. Looks only: moving itself has no delay.

## His pieces are pictures made by tools/make_hunter_pieces.gd, each with its pin in the middle. Here is where each is
## pinned, in the numbers they are drawn in: his feet at 0, 0 and his hood near -296.
const PINS: Dictionary[StringName, Vector2] = {
	&"cloak": Vector2(0, -214), &"cloak_back": Vector2(0, -214), &"scarf_a": Vector2(-6, -225), &"scarf_b": Vector2(-76, -221),
	&"arm_upper": Vector2(-20, -204), &"arm_fore": Vector2(-32, -174), &"bracer": Vector2(-32, -174), &"bracer_rims": Vector2(-32, -174),
	&"far_upper": Vector2(22, -204), &"far_fore": Vector2(34, -163),
	&"thigh": Vector2(-7, -124), &"shin": Vector2(-15, -68), &"far_thigh": Vector2(11, -124), &"far_shin": Vector2(19, -68),
	&"torso": Vector2(0, -126), &"knot": Vector2(0, -218), &"head": Vector2(2, -224), &"head_back": Vector2(2, -224), &"eyes": Vector2(2, -224),
}
const FOLDER := "res://assets/sprites/hunter/%s.png"
## His height in the body's own pixels, of which one is three on the screen: about 1.3 times one of the dead.
const SIZE := 0.142
## The pale paper around him, and where it is widest, in pixels of the screen at the size he has in a fight.
const EDGE := 3.6
const FULL := 3.0
const MUDDY: Shader = preload("res://shaders/muddy_boots.gdshader")
const ATTACK_ROWS := {Rune.Shape.PROJECTILE: 0, Rune.Shape.SLAM: 1, Rune.Shape.NOVA: 2, Rune.Shape.BOLT: 0}
## When each pose ends. The first is short, since the attack itself comes at once.
const POSE_ENDS: Array[float] = [0.04, 0.14, 0.23]
## How his arms are held: the bracer arm at the shoulder and the elbow, the other arm the same, and how far he bends
## forward. Below 0 is forward and up.
const REST: Array[float] = [0.1, -0.12, -0.08, -0.12, 0.0]
## The three poses of each row: a throw, a slam and a nova.
const POSES: Array[Array] = [
	[[2.5, -0.5, -0.6, -0.5, -0.12], [-1.5, -0.05, 0.6, -0.3, 0.2], [-0.9, -0.25, 0.4, -0.2, 0.12]],
	[[2.45, 0.1, -2.45, -0.1, -0.18], [-0.75, -0.1, -0.6, -0.2, 0.42], [-0.5, -0.1, -0.4, -0.1, 0.3]],
	[[-0.3, -1.7, 0.3, 1.5, 0.1], [1.45, 0.1, -1.5, -0.1, -0.08], [1.0, 0.1, -1.0, -0.1, 0.0]],
]
## How fast an arm comes into a pose, and back to rest, a second.
const POSE_SPEED := 45.0
const REST_SPEED := 14.0
## Radians of the stride: how fast it goes, how far a leg swings, and how far a knee bends.
const STRIDE_SPEED := 12.0
const STRIDE := 0.72
const KNEE := 1.1
const BLINK_TIME := 0.12
## How fast his cloth waves when he stands and when he runs, in radians a second.
const FLUTTER_REST := 2.0
const FLUTTER_RUN := 9.0
## The light of the bracer around it, in the body's own pixels, and how strong it is: more in an attack.
const GLOW_REACH := 11.0
const GLOW_STEPS := 12
const GLOW := 0.05
const GLOW_ATTACK := 0.09
## Of a bracer with no skill in it.
const GLOW_COLOR := Color("52cfff")
## How far he leans into a run.
const RUN_LEAN := 0.13
const STIFFNESS := 260.0
## A dodge: how far he is drawn out along its way, how he leans into it, and his colour as he kicks off.
const SMEAR := 0.42
const DASH_LEAN := 0.5
const DASH_LIGHT := Color(1.5, 2.3, 2.8)
## Low enough to swing past once before it settles.
const DAMPING := 17.0
## Longest step the springs stay steady with.
const SPRING_STEP := 1.0 / 60.0
## Of the sprites, above the feet.
const MIDDLE := Vector2(0, -20)
## On his knees his hips are this much lower, in the numbers of PINS.
const KNEEL_DROP := 58.0

## How far up the screen he must look to show his back, and to keep showing it.
const BACK_AT := 0.35
const BACK_UNTIL := 0.15

var _side := 1.0
var _turn := 1.0
var _time := 0.0
var _walk := 0.0
var _swing := 0.0
var _bump := 0.0
var _lean := 0.0
var _lean_speed := 0.0
## Above 0 is taller and thinner, below 0 is lower and wider.
var _stretch := 0.0
var _stretch_speed := 0.0
## Offset towards an attack, in pixels.
var _lunge := Vector2.ZERO
var _was_moving := false
var _from_behind := false
## Seconds into an attack, or -1.
var _attack := -1.0
var _attack_row := 0
var _pose_now := 0
var _arm_swing := 0.0
var _mud := 0.0
var _dashing := false
var _glow := GLOW_COLOR
var _arms: Array[float] = REST.duplicate()
## How far the scarf has risen behind him: 0 hangs, 1 streams.
var _stream := 0.0
## How far the flutter of his cloth has come, in radians. Counted on, not worked out from the time: its speed changes,
## and the longer he had lived the further each change would throw it.
var _flutter := 0.0
## Every piece by its name.
var _pieces: Dictionary[StringName, Sprite2D] = {}
## All of him, and the two halves of what turns at his hips: what is behind his legs and what is before them.
var _rig := Node2D.new()
var _behind := Node2D.new()
var _torso := Node2D.new()
var _legs := Node2D.new()

@onready var _base_scale := scale
@onready var _base_position := position
@onready var _torso_at: Vector2 = PINS[&"torso"]


func _ready() -> void:
	_rig.scale = Vector2(SIZE, SIZE)
	add_child(_rig)
	for half: Node2D in [_behind, _torso]:
		half.position = _torso_at
	_rig.add_child(_behind)
	_pin(&"cloak", _behind, &"torso")
	_pin(&"scarf_a", _behind, &"torso")
	_pin(&"scarf_b", _pieces[&"scarf_a"], &"scarf_a")
	_pin(&"far_upper", _behind, &"torso")
	_pin(&"far_fore", _pieces[&"far_upper"], &"far_upper")
	_rig.add_child(_legs)
	for thigh: Array in [[&"far_thigh", &"far_shin"], [&"thigh", &"shin"]]:
		_pin(thigh[0], _legs)
		_pin(thigh[1], _pieces[thigh[0]], thigh[0])
	_rig.add_child(_torso)
	_pin(&"torso", _torso, &"torso")
	_pin(&"cloak_back", _torso, &"torso")
	_pin(&"arm_upper", _torso, &"torso")
	_pin(&"arm_fore", _pieces[&"arm_upper"], &"arm_upper")
	_pin(&"bracer", _pieces[&"arm_fore"], &"arm_fore")
	_pin(&"bracer_rims", _pieces[&"arm_fore"], &"arm_fore")
	_pin(&"head", _torso, &"torso")
	_pin(&"head_back", _torso, &"torso")
	_pin(&"eyes", _pieces[&"head"], &"head")
	_pin(&"knot", _torso, &"torso")
	for boot: StringName in [&"shin", &"far_shin"]:
		var paint := ShaderMaterial.new()
		paint.shader = MUDDY
		_pieces[boot].material = paint
	_wear()
	light_bracer(_glow)
	_hold()
	Paper.wrap(self)
	if has_node(^"Paper"):
		var share := absf(scale.y) / FULL
		var paper := (get_node(^"Paper") as CanvasGroup)
		paper.fit_margin = 20.0 * share
		paper.clear_margin = 20.0 * share
		(paper.material as ShaderMaterial).set_shader_parameter(&"width", EDGE * share)


## Puts a piece on another by its pin. `on` is whose pin `to` stands at, nothing for the ground under him.
func _pin(piece: StringName, to: Node2D, on := &"") -> void:
	var sprite := Sprite2D.new()
	sprite.name = piece
	sprite.texture = load(FOLDER % piece)
	sprite.material = Draugr.unlit()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = PINS[piece] - (PINS[on] if on != &"" else Vector2.ZERO)
	to.add_child(sprite)
	_pieces[piece] = sprite


## The bracer glows in the colour of the skill in it.
func light_bracer(color: Color) -> void:
	_glow = color
	# A little deeper than the rune's own colour, so the light on the metal still shows.
	_pieces[&"bracer"].self_modulate = Color(pow(color.r, 1.5), pow(color.g, 1.5), pow(color.b, 1.5))
	queue_redraw()


## Where the middle of the bracer is, from his feet, in the body's own pixels.
func bracer_at() -> Vector2:
	return _within(_pieces[&"arm_fore"], Vector2(-5, 20))


## Where a hand is, the bracer's or the other: the same way.
func hand_at(bracer: bool) -> Vector2:
	return _within(_pieces[&"arm_fore"], Vector2(-10, 58)) if bracer else _within(_pieces[&"far_fore"], Vector2(3, 58))


func _within(piece: Node2D, spot: Vector2) -> Vector2:
	return global_transform.affine_inverse() * (piece.global_transform * spot)


## The light of the bracer, behind him: it falls on what is around his arm.
func _draw() -> void:
	var at := bracer_at()
	var strength := (GLOW if _attack < 0.0 else GLOW_ATTACK) * (1.0 + 0.2 * sin(_time * 2.4))
	for i: int in GLOW_STEPS:
		draw_circle(at, GLOW_REACH * (1.0 - float(i) / GLOW_STEPS), Color(_glow, strength))


## Mud on his boots, from none at 0 to the most at 1.
func muddy(share: float) -> void:
	if share != _mud:
		_mud = share
		for boot: StringName in [&"shin", &"far_shin"]:
			(_pieces[boot].material as ShaderMaterial).set_shader_parameter(&"mud", share)


## Throws the body into an attack. `toward` is a direction on the screen.
func swing(shape: Rune.Shape, toward: Vector2) -> void:
	if ATTACK_ROWS.has(shape):
		_attack = 0.0
		_attack_row = ATTACK_ROWS[shape]
	match shape:
		Rune.Shape.PROJECTILE, Rune.Shape.BOLT:
			_swing = 1.0
			_lunge = toward * 9.0
			_stretch_speed += 1.5
		Rune.Shape.SLAM:
			_swing = 1.3
			_lunge = toward * 12.0
			_stretch_speed -= 5.0
		Rune.Shape.NOVA:
			_stretch_speed += 5.0


## Upright and still, for a new map.
func reset() -> void:
	visible = true
	_sit(0.0)
	if has_node(^"Paper"):
		(get_node(^"Paper").material as ShaderMaterial).set_shader_parameter(&"hole", Vector4.ZERO)
	_show_back(false)
	_rest()
	rotation = 0.0
	modulate = Color.WHITE


func fall() -> void:
	_rest()
	rotation = PI / 2.0


## The hands of Hel have him. `knees` goes from 0, on his feet, to 1. He is `down` pixels under the floor and leans by
## `tilt`. `hole` is where he goes through it, see the paper's shader.
func taken_down(knees: float, down: float, tilt: float, arms_up: bool, hole: Vector4) -> void:
	_rest()
	_show_back(false)
	(Paper.hold(self).material as ShaderMaterial).set_shader_parameter(&"hole", hole)
	_sit(knees)
	if arms_up:
		_arms.assign(POSES[ATTACK_ROWS[Rune.Shape.SLAM]][0])
		_arms[4] = 0.0
	_hold()
	scale = _base_scale * Vector2(_side * (1.0 + 0.05 * knees), 1.0)
	rotation = tilt + _side * 0.12 * knees * float(not arms_up)
	position = _base_position + Vector2(0, down)
	queue_redraw()


## Pulled thin and spun into `middle`. `share` goes from 0 to 1. Ends with `reset`.
func vanish(share: float, middle: Vector2) -> void:
	var left := 1.0 - share * share
	rotation = _side * share * share * TAU
	scale = _base_scale * Vector2(_side * left * (1.0 - 0.5 * share), left)
	# Turns around the middle of the body, not the feet.
	var at := (_base_position + MIDDLE * _base_scale).lerp(middle, smoothstep(0.0, 0.8, share))
	position = at - (MIDDLE * scale).rotated(rotation)
	modulate = Color.WHITE.lerp(Color(1.6, 2.6, 3.4), share)


## Drawn out along the way of a dodge, pale at first, with one long stride. `left` goes from 1 to 0. Call after `animate`.
func dash(way: Vector2, left: float) -> void:
	if left <= 0.0:
		if _dashing:
			_dashing = false
			modulate = Color.WHITE
		return
	_dashing = true
	var drawn := SMEAR * left
	scale *= Vector2(1.0 + drawn * (absf(way.x) - 0.4 * absf(way.y)), 1.0 + drawn * (0.6 * absf(way.y) - 0.6 * absf(way.x)))
	rotation = way.x * DASH_LEAN * (0.5 + 0.5 * left)
	position = _base_position + Vector2(0, -5.0 * sin(left * PI))
	_step(1.0, 0.35)
	_stream = 1.0
	modulate = Color.WHITE.lerp(DASH_LIGHT, left * left)


## Squashed by hitting the ground.
func land() -> void:
	_stretch_speed -= 9.0


func bump() -> void:
	_bump = 1.0


## `move` is where the feet go, `facing` is where he looks. Both on the ground.
func animate(delta: float, move: Vector2, facing: Vector2) -> void:
	var moving := move != Vector2.ZERO
	if moving != _was_moving:
		_was_moving = moving
		# Springs up into a run and sinks into a stop.
		_stretch_speed += 1.6 if moving else -2.2
	_spring(delta, move.x * RUN_LEAN)
	_lunge *= exp(-11.0 * delta)
	_time += delta
	_swing = maxf(0.0, _swing - delta * 6.0)
	if absf(facing.x) > 0.01:
		_side = signf(facing.x)
	var up := -facing.normalized().y
	_show_back(up > (BACK_UNTIL if _from_behind else BACK_AT))
	_turn = lerpf(_turn, _side, 1.0 - exp(-16.0 * delta))
	# Longer strides when `move` is more than a walk.
	_walk = _walk + delta * maxf(1.0, move.length()) if moving else 0.0
	_bump = maxf(0.0, _bump - delta * 6.0)
	var pulse := 1.0 + sin(_time * 3.0) * 0.025 + _bump * 0.12
	scale = Vector2(_base_scale.x * _turn * (pulse - _stretch * 0.7), _base_scale.y * (pulse + _stretch))
	rotation = sin(_walk * 12.0) * 0.08 + _swing * 0.3 * _side + _lean
	position = _base_position + _lunge + Vector2(0, -absf(sin(_walk * 12.0)) * 3.0)
	_step(sin(_walk * STRIDE_SPEED), cos(_walk * STRIDE_SPEED), float(moving))
	_stream = lerpf(_stream, minf(1.0, move.length()), 1.0 - exp(-6.0 * delta))
	_flutter = fmod(_flutter + delta * lerpf(FLUTTER_REST, FLUTTER_RUN, _stream), TAU)
	# By his own clock: a roll of the game's dice here would change what a seeded hunt finds.
	_pieces[&"eyes"].visible = fmod(_time, 3.7) < 3.7 - BLINK_TIME and fmod(_time + 1.0, 5.3) < 5.3 - BLINK_TIME
	_pose(delta)
	_hold()
	queue_redraw()


## Which pose of an attack his arms are in: how far it has come, counted on from the front's three when he is seen from
## behind, and the row of POSES. Below zero when they rest.
func attack_pose() -> Vector2i:
	if _attack < 0.0:
		return Vector2i(-1, -1)
	return Vector2i(_pose_now + (POSE_ENDS.size() if _from_behind else 0), _attack_row)


## Brings his arms towards the pose of an attack, or back to his sides.
func _pose(delta: float) -> void:
	_pose_now = POSE_ENDS.filter(func(end: float) -> bool: return end <= _attack).size()
	var wanted := REST.duplicate()
	var speed := REST_SPEED
	if _attack < 0.0 or _pose_now == POSE_ENDS.size():
		_attack = -1.0
	else:
		wanted.assign(POSES[_attack_row][_pose_now])
		if _from_behind and _attack_row != ATTACK_ROWS[Rune.Shape.NOVA]:
			# The rig is turned about: what goes forward from the front would go back. Raised arms are raised either way.
			for i: int in wanted.size():
				if _pose_now > 0 or i == wanted.size() - 1:
					wanted[i] = -wanted[i]
		speed = POSE_SPEED
		_attack += delta
	for i: int in _arms.size():
		_arms[i] = lerpf(_arms[i], wanted[i], 1.0 - exp(-speed * delta))


## His legs in a stride: `swing` is how far the near one is ahead, from -1 to 1, and `lift` which one is in the air.
func _step(swing: float, lift: float, share := 1.0) -> void:
	_pieces[&"thigh"].rotation = -swing * STRIDE * share
	_pieces[&"far_thigh"].rotation = swing * STRIDE * share
	_pieces[&"shin"].rotation = (0.15 + KNEE * maxf(0.0, lift)) * share
	_pieces[&"far_shin"].rotation = (0.15 + KNEE * maxf(0.0, -lift)) * share
	# The arms go against the legs.
	_arm_swing = swing * 0.45 * share


## Down on his knees: from 0, standing, to 1.
func _sit(knees: float) -> void:
	var sag := Vector2(0, KNEEL_DROP * knees)
	_torso.position = _torso_at + sag
	_behind.position = _torso_at + sag
	for leg: Array in [[&"thigh", &"shin", 0.1], [&"far_thigh", &"far_shin", -0.25]]:
		_pieces[leg[0]].position = PINS[leg[0]] + sag
		_pieces[leg[0]].rotation = leg[2] * knees
		_pieces[leg[1]].rotation = (PI / 2.0 - leg[2]) * knees


## Puts every piece above his hips where the numbers say it is.
func _hold() -> void:
	var breath := sin(_time * 2.2)
	_torso.rotation = _arms[4]
	_behind.rotation = _arms[4]
	# At rest he looks out from under his hood, his head a little down.
	for hood: StringName in [&"head", &"head_back"]:
		_pieces[hood].rotation = 0.06 + 0.02 * breath - _arms[4] * 0.6
		_pieces[hood].position.y = PINS[hood].y - _torso_at.y + breath * 1.2
	var resting := float(_attack < 0.0)
	_pieces[&"arm_upper"].rotation = _arms[0] + (_arm_swing + 0.03 * breath) * resting
	var bend := 0.5 * _stream * resting * (-1.0 if _from_behind else 1.0)
	_pieces[&"arm_fore"].rotation = _arms[1] - bend
	_pieces[&"far_upper"].rotation = _arms[2] - (_arm_swing + 0.03 * breath) * resting
	_pieces[&"far_fore"].rotation = _arms[3] - bend
	# Cloth hangs when he stands and trails when he runs, and is never quite still.
	var wave := sin(_flutter)
	var late := sin(_flutter - 1.3)
	# From behind the rig is turned about, and the scarf with it: it would fly ahead of him.
	var trail := lerpf(-0.95, -0.08, _stream) + wave * lerpf(0.05, 0.16, _stream)
	_pieces[&"scarf_a"].rotation = (-trail if _from_behind else trail) - _arms[4]
	_pieces[&"scarf_b"].rotation = lerpf(-0.3, 0.05, _stream) + late * lerpf(0.08, 0.26, _stream)
	for cloth: StringName in [&"cloak", &"cloak_back"]:
		_pieces[cloth].rotation = 0.3 * _stream * (-1.0 if _from_behind else 1.0) + late * lerpf(0.012, 0.05, _stream)
		_pieces[cloth].skew = -0.1 * _stream * (-1.0 if _from_behind else 1.0)


## What is seen of him from the front and what from behind. From there the bracer is on his other side.
func _wear() -> void:
	_rig.scale = Vector2(-SIZE if _from_behind else SIZE, SIZE)
	# His legs still run the way he goes.
	_legs.scale.x = -1.0 if _from_behind else 1.0
	for piece: StringName in [&"head", &"cloak"]:
		_pieces[piece].visible = not _from_behind
	for piece: StringName in [&"head_back", &"cloak_back"]:
		_pieces[piece].visible = _from_behind
	# The scarf still trails behind him.
	var scarf := _pieces[&"scarf_a"]
	var pin := PINS[&"scarf_a"] - _torso_at
	scarf.scale.x = -1.0 if _from_behind else 1.0
	scarf.position = Vector2(-pin.x if _from_behind else pin.x, pin.y)


func _show_back(from_behind: bool) -> void:
	if from_behind == _from_behind:
		return
	_from_behind = from_behind
	# Narrow for a moment, as when he turns to the other side.
	_turn *= 0.3
	_wear()


func _spring(delta: float, lean: float) -> void:
	while delta > 0.0:
		var step := minf(delta, SPRING_STEP)
		delta -= step
		_lean_speed += ((lean - _lean) * STIFFNESS - _lean_speed * DAMPING) * step
		_lean += _lean_speed * step
		_stretch_speed += (-_stretch * STIFFNESS - _stretch_speed * DAMPING) * step
		_stretch = clampf(_stretch + _stretch_speed * step, -0.3, 0.3)


func _rest() -> void:
	_attack = -1.0
	_arms.assign(REST)
	_stream = 0.0
	_step(0.0, 0.0, 0.0)
	_pieces[&"eyes"].visible = true
	_turn = _side
	_swing = 0.0
	_bump = 0.0
	_lean = 0.0
	_lean_speed = 0.0
	_stretch = 0.0
	_stretch_speed = 0.0
	_lunge = Vector2.ZERO
	_was_moving = false
	scale = Vector2(_base_scale.x * _side, _base_scale.y)
	position = _base_position
	_hold()
	queue_redraw()
