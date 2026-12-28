class_name HelsHands
extends Node2D
## How a bare run ends him. The colour goes out of the world, he drops to his knees, the ground opens under him, and
## the hands of Hel's dead pull him down through it. It shuts, and his bracer is all that is left lying there.
## Looks only, and in real seconds: the fight around it goes on in slow motion.

const DRAINED: Shader = preload("res://shaders/drained.gdshader")
## When each thing happens, in real seconds since he fell.
const KNEEL := 0.12
const OPENS := 0.5
const OPEN_TIME := 0.24
const FIRST_GRIP := 0.92
## Each heave pulls him this much of the way under.
const HEAVES: Array[Vector2] = [Vector2(1.28, 0.16), Vector2(1.6, 0.46), Vector2(1.94, 1.0)]
const HEAVE_TIME := 0.17
const BRACER_FLIES := 1.9
const SHUTS := 2.28
const SHUT_TIME := 0.09
## The words come when it has shut.
const DONE := 2.5
## Half the width and half the height of the hole, on the screen.
const HOLE := Vector2(66.0, 31.0)
## How far down he must go for his raised hands to be gone too.
const DEEP := 122.0
## Over everything in the world, the names and numbers too.
const OVER := 30
## Who stands closer than this on the ground is thrown back when it opens.
const CLEAR := 82.0
const BEFORE := 230.0
const SHOVE := 460.0

const COLD := Color(0.36, 1.0, 0.84)
const LAYERS: Array[Color] = [Color(0.2, 0.24, 0.29), Color(0.09, 0.16, 0.19), Color(0.05, 0.3, 0.31), Color(0.12, 0.6, 0.54), Color(0.5, 1.0, 0.86)]
const ABYSS := Color(0.03, 0.1, 0.12)
const SKIN := Color(0.46, 0.62, 0.64)
const SKIN_DARK := Color(0.27, 0.4, 0.45)
## The red of the blow, as every blow leaves on him.
const STRUCK := Color(3.0, 0.6, 0.6)
const NAIL := Color(0.12, 0.17, 0.2)
const STONE: Array[Color] = [Color(0.5, 0.56, 0.63), Color(0.36, 0.42, 0.5), Color(0.24, 0.29, 0.36)]

## The hands: where each comes out of the hole, where on him it takes hold (from his feet, up is less), when it comes,
## how large it is, how its arm bends, and whether it is in front of him.
const HANDS: Array[Dictionary] = [
	{"from": Vector2(-26, 15), "to": Vector2(-15, -6), "at": 0.76, "size": 0.95, "bend": -14.0, "front": true},
	{"from": Vector2(34, 12), "to": Vector2(21, -20), "at": 0.98, "size": 1.0, "bend": 18.0, "front": true},
	{"from": Vector2(-46, 2), "to": Vector2(-27, -36), "at": 1.08, "size": 1.0, "bend": -18.0, "front": true},
	{"from": Vector2(42, -9), "to": Vector2(29, -62), "at": 1.18, "size": 1.0, "bend": 20.0, "front": false},
	{"from": Vector2(-30, -14), "to": Vector2(-26, -76), "at": 1.3, "size": 1.0, "bend": -24.0, "front": false},
	{"from": Vector2(8, 19), "to": Vector2(15, -58), "at": 1.62, "size": 1.1, "bend": 26.0, "front": true},
]
## Hands that only hold on to the edge and hoist themselves: where along it, and when.
const CLIMBERS: Array[Vector2] = [Vector2(2.5, 0.7), Vector2(0.55, 0.82), Vector2(3.5, 0.9), Vector2(5.9, 1.0)]

## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _player: Player
var _body: VikingBody
var _age := 0.0
## How many of the moments have been heard and felt.
var _told := 0
## How far each point of the hole's edge is out, against a clean one.
var _jags: PackedFloat32Array = []
var _scar: Array[PackedVector2Array] = []
var _sheet := ColorRect.new()
var _paint := ShaderMaterial.new()
var _behind := Node2D.new()
var _light := Glow.halo(COLD, 150.0, 0.0)
var _before := Node2D.new()
var _bracer_color := Color.WHITE
var _bracer_side := 1.0


## Takes him where he stands. `killer` keeps its colour while the rest of the world loses it.
static func take(player: Player, body: VikingBody) -> HelsHands:
	var hands := HelsHands.new()
	hands._player = player
	hands._body = body
	hands.position = Iso.to_screen(player.ground)
	hands.z_index = OVER
	hands._bracer_color = player.inventory.bracer.main_rune().color if player.inventory.bracer.main_rune() != null else COLD
	# Away from whoever struck him, and to the side with more room.
	var right := player.level.map.has_line(player.ground, player.ground + Vector2(120, 0))
	hands._bracer_side = 1.0 if right else -1.0
	for i: int in 26:
		hands._jags.append(_rng.randf_range(0.93, 1.1))
	hands._make_scar()
	player.z_index = OVER + 2
	# His shadow goes: there is no floor under him.
	player.self_modulate.a = 0.0
	player.last_killer_shown(OVER + 1)
	return hands


func is_done() -> bool:
	return _age >= DONE


## Straight to the end, unheard: he has seen it before.
func finish() -> void:
	_told = 5
	_age = maxf(_age, DONE)
	_pose()


func _ready() -> void:
	# What is under the sheet must be copied after all of it is drawn.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	_paint.shader = DRAINED
	_sheet.material = _paint
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.position = Vector2(-2400, -2400)
	_sheet.size = Vector2(4800, 4800)
	add_child(_sheet)
	_behind.z_index = 1
	_behind.material = Iso.glow()
	_behind.draw.connect(_draw_behind)
	# Its light falls on the floor and the dead around it, not on what comes up out of it.
	_light.z_index = 1
	_light.position = Vector2(0, -26)
	add_child(_light)
	add_child(_behind)
	_before.z_index = 3
	_before.material = Iso.glow()
	_before.draw.connect(_draw_before)
	add_child(_before)
	_pose()


func _process(_delta: float) -> void:
	if not _player.is_dead():
		queue_free()
		return
	_age += _player.level.hit_stop.real_delta
	_tell()
	if _open() > 0.0:
		_clear(_player.level.hit_stop.real_delta)
	_pose()


## The dead are thrown back from the edge as it opens, and none walks over it while it is there. One who stands before
## it goes to the side: he would hide what happens in it.
func _clear(delta: float) -> void:
	var level := _player.level
	for enemy: Draugr in level.enemies:
		var away := enemy.ground - _player.ground
		var way := away.normalized() if away.length() > 1.0 else Vector2.DOWN
		if away.y > -10.0 and away.y < BEFORE and absf(away.x) < CLEAR + enemy.radius:
			way = Vector2(1.0 if away.x >= 0.0 else -1.0, 0.25).normalized()
		elif away.length() >= CLEAR + enemy.radius:
			continue
		enemy.ground = level.map.constrain(enemy.ground + way * SHOVE * delta, enemy.radius)


## What is heard and felt, each once.
func _tell() -> void:
	var level := _player.level
	var moments: Array[float] = [OPENS, FIRST_GRIP, HEAVES[1].x, HEAVES[2].x, SHUTS]
	while _told < moments.size() and _age >= moments[_told]:
		match _told:
			0:
				Sound.play(&"hel_opens")
				_player.camera.shake(9.0)
				level.add_effect(_over(Shards.create(_player.ground, 18, STONE, Vector2.ZERO, 8.0)))
			4:
				Sound.play(&"hel_shuts")
				_player.camera.shake(13.0)
				level.add_effect(_over(Shards.create(_player.ground, 12, STONE, Vector2.ZERO, 4.0)))
			_:
				_player.camera.shake(4.0 + 2.0 * _told)
				Sound.play(&"grave", 0.0, 0.8 - 0.1 * _told)
		_told += 1


func _over(effect: Node2D) -> Node2D:
	effect.z_index = OVER + 3
	return effect


## How open the hole is, 0 to 1.
func _open() -> float:
	if _age >= SHUTS:
		return 1.0 - clampf((_age - SHUTS) / SHUT_TIME, 0.0, 1.0)
	var share := clampf((_age - OPENS) / OPEN_TIME, 0.0, 1.0)
	return 1.0 - pow(1.0 - share, 3.0)


## How far under he is, 0 to 1. Between two heaves he wins a little back.
func _sunk() -> float:
	var sunk := 0.0
	for i: int in HEAVES.size():
		var share := clampf((_age - HEAVES[i].x) / HEAVE_TIME, 0.0, 1.0)
		if share <= 0.0:
			break
		var from := sunk
		sunk = lerpf(from, HEAVES[i].y, 1.0 - pow(1.0 - share, 2.0))
		if i < HEAVES.size() - 1:
			sunk -= 0.05 * smoothstep(0.0, HEAVES[i + 1].x - HEAVES[i].x - HEAVE_TIME, _age - HEAVES[i].x - HEAVE_TIME)
	return sunk


## Leans to where he is pulled, more with each heave.
func _tilt() -> float:
	if _age < FIRST_GRIP:
		return 0.0
	return sin((_age - FIRST_GRIP) * 11.0) * 0.1 - 0.06


func _pose() -> void:
	var drained := smoothstep(0.05, 0.7, _age)
	_paint.set_shader_parameter(&"share", drained)
	if is_inside_tree():
		var screen := get_viewport_rect().size
		_paint.set_shader_parameter(&"middle", get_global_transform_with_canvas().origin / screen)
		_paint.set_shader_parameter(&"wide", screen.x / screen.y)
	var open := _open()
	_light.modulate.a = open * (0.55 + 0.08 * sin(_age * 17.0)) if _age < SHUTS else open
	var sunk := _sunk()
	if _age >= SHUTS:
		_body.visible = false
	else:
		# Once they have him his arms go up, and stay up to the last.
		_body.taken_down(smoothstep(KNEEL, KNEEL + 0.2, _age), sunk * DEEP, _tilt(), _age > FIRST_GRIP + 0.1,
			Vector4(position.x, position.y, HOLE.x * 0.92, HOLE.y * 0.9 * open) if open > 0.0 else Vector4.ZERO)
		_body.modulate = Color.WHITE.lerp(Color(0.75, 1.0, 1.02), smoothstep(OPENS, 1.4, _age)).lerp(STRUCK, 1.0 - smoothstep(0.1, 0.35, _age))
	_behind.queue_redraw()
	_before.queue_redraw()


## A line that breaks across the floor where the hole was.
func _make_scar() -> void:
	for side: float in [-1.0, 1.0]:
		var line: PackedVector2Array = [Vector2.ZERO]
		for i: int in range(1, 7):
			line.append(Vector2(side * HOLE.x * i / 5.4, _rng.randf_range(-6.0, 6.0)))
			if i == 3 or i == 5:
				_scar.append(PackedVector2Array([line[-1], line[-1] + Vector2(side * _rng.randf_range(8.0, 18.0), _rng.randf_range(8.0, 15.0) * (1.0 if i == 3 else -1.0))]))
		_scar.append(line)


func _hole(share: float, open: float, down := 0.0) -> PackedVector2Array:
	var points: PackedVector2Array = []
	# First a crack, then a hole.
	var half := Vector2(HOLE.x * minf(1.0, open * 1.7), HOLE.y * open) * share
	for i: int in _jags.size():
		points.append(Vector2.from_angle(TAU * i / _jags.size()) * half * _jags[i] + Vector2(0, down * open))
	return points


func _draw_behind() -> void:
	var open := _open()
	# The floor splits along a line before it gives way, and is left with it after.
	var reach := smoothstep(OPENS - 0.16, OPENS, _age)
	if reach > 0.0:
		var heat := 1.0 if _age < SHUTS else exp(-(_age - SHUTS) * 0.9)
		for line: PackedVector2Array in _scar:
			var part: PackedVector2Array = []
			for point: Vector2 in line:
				part.append(point * reach)
			_behind.draw_polyline(part, Color(ABYSS, 0.95), 6.0)
			_behind.draw_polyline(part, Color(COLD, heat), 2.0)
	if open <= 0.02:
		return
	# Sheets of paper, each cut smaller and lying deeper than the one before, down to the light.
	if Paper.on:
		_behind.draw_colored_polygon(_hole(1.07, open), Paper.EDGE)
	for i: int in LAYERS.size():
		_behind.draw_colored_polygon(_hole(1.0 - 0.15 * i, open, 2.6 * i), LAYERS[i])
	for hand: Dictionary in HANDS:
		if not hand["front"]:
			_draw_hand(_behind, hand)
	_draw_motes(_behind, 0)


func _draw_before() -> void:
	if _open() > 0.02:
		for climber: Vector2 in CLIMBERS:
			_draw_climber(climber)
		for hand: Dictionary in HANDS:
			if hand["front"]:
				_draw_hand(_before, hand)
		_draw_motes(_before, 1)
	_draw_bracer()


## Where a point of him is now: he sinks, and leans as he does.
func _on_him(at: Vector2) -> Vector2:
	return at.rotated(_tilt()) + Vector2(0, _sunk() * DEEP + 8.0)


## An arm that shoots out, closes on him and goes down with him.
func _draw_hand(canvas: Node2D, hand: Dictionary) -> void:
	var out := clampf((_age - float(hand["at"])) / 0.17, 0.0, 1.0)
	if out <= 0.0:
		return
	# Past him a little, then back onto him.
	var swung := 1.0 + 2.2 * pow(out - 1.0, 3.0) + 1.2 * pow(out - 1.0, 2.0)
	var from: Vector2 = hand["from"]
	var hold := _on_him(hand["to"])
	var wrist := from.lerp(hold, swung)
	# Down with him into the hole, and never out through its near side.
	wrist.y = minf(wrist.y, from.y + 10.0)
	var gone := smoothstep(0.0, 14.0, hold.y - from.y)
	if gone >= 1.0:
		return
	var grip := smoothstep(0.75, 1.0, out)
	var toward := -signf((hand["to"] as Vector2).x) if absf((hand["to"] as Vector2).x) > 5.0 else signf(hand["bend"])
	var way := Vector2(toward * lerpf(0.3, 1.0, grip), lerpf(-1.0, -0.6, grip)).normalized()
	_paint_arm(canvas, from + Vector2(0, 7), wrist, hand["bend"] * (1.0 - 0.5 * _sunk()), way, toward, hand["size"], grip, 1.0 - gone)


## One who only got as far as the edge. When it shuts he is still there.
func _draw_climber(climber: Vector2) -> void:
	var out := smoothstep(climber.y, climber.y + 0.22, _age)
	if out <= 0.0:
		return
	var edge := Vector2.from_angle(climber.x) * HOLE * Vector2(1.0, _open())
	var from := edge * 0.55 + Vector2(0, 5)
	var strain := sin(_age * 13.0 + climber.x * 3.0) * 1.6
	var wrist := from.lerp(edge * 0.86 + Vector2(0, -9.0 + strain), out)
	var way := (Vector2(edge.x / HOLE.x, edge.y / HOLE.y) + Vector2(0, 0.45)).normalized()
	_paint_arm(_before, from, wrist, 7.0 * signf(edge.x), way, signf(edge.x), 0.85, out * 0.75, minf(1.0, _open() * 2.0))


## A dead arm of cut paper, all bone and long fingers: the pale edge of all of it first, then its skin, then the light on it.
func _paint_arm(canvas: Node2D, from: Vector2, wrist: Vector2, bend: float, way: Vector2, side: float, size: float, grip: float, seen: float) -> void:
	var elbow := (from + wrist) / 2.0 + Vector2(bend, 0)
	var arm: PackedVector2Array = [from, from.lerp(elbow, 0.5), elbow, elbow.lerp(wrist, 0.35), wrist]
	var thick: PackedFloat32Array = [6.4, 5.4, 5.0, 5.4, 3.3]
	var across := -way.orthogonal()
	# The palm is a plate, wider at the knuckles than at the wrist.
	var knuckles := wrist + way * 11.0 * size
	var palm: PackedVector2Array = [wrist + across * 3.4 * size, wrist - across * 3.4 * size, knuckles - across * 8.0 * size, knuckles + way * 1.5 * size, knuckles + across * 8.0 * size]
	var fingers: Array[PackedVector2Array] = []
	for i: int in 4:
		# Spread wide as it reaches, closer and hooked once it holds.
		var fan := (i - 1.5) * lerpf(0.36, 0.3, grip)
		var root := knuckles + across * (i - 1.5) * 4.6 * size
		var long := (13.5 - absf(i - 1.4) * 1.8) * size
		var joint := root + way.rotated(fan) * long
		var tip := joint + way.rotated(fan + side * lerpf(0.1, 0.55, grip)) * long * 0.9
		fingers.append(PackedVector2Array([root, joint, tip]))
	var thumb_way := way.rotated(side * lerpf(1.15, 0.8, grip))
	var thumb := wrist + way * 4.0 * size + across * 4.0 * size * side
	fingers.append(PackedVector2Array([thumb, thumb + thumb_way * 9.0 * size, thumb + thumb_way * 9.0 * size + thumb_way.rotated(-side * 0.6) * 8.0 * size]))
	for layer: int in 3:
		if layer == 0 and not Paper.on:
			continue
		var grown := 1.6 if layer == 0 else 0.0
		var thin := 0.5 if layer == 2 else 1.0
		var lift := Vector2(-1.2, -1.0) * size if layer == 2 else Vector2.ZERO
		for i: int in arm.size() - 1:
			var share := (i + 1.0) / (arm.size() - 1.0)
			# It fades into the light it comes from.
			var tint := Paper.EDGE.lerp(LAYERS[2], 1.0 - smoothstep(0.0, 0.5, share)) if layer == 0 else _skin(layer, share)
			_bone(canvas, arm[i] + lift, arm[i + 1] + lift, thick[i] * size * thin + grown, thick[i + 1] * size * thin + grown, Color(tint, seen), 0.0 if i == 0 else 1.0)
		var hand := Color(Paper.EDGE if layer == 0 else _skin(layer, 1.0), seen)
		if layer == 0:
			for i: int in palm.size():
				canvas.draw_line(palm[i], palm[(i + 1) % palm.size()], hand, grown * 2.0)
		canvas.draw_colored_polygon(palm if layer < 2 else _shrunk(palm, 0.7, lift), hand)
		for finger: PackedVector2Array in fingers:
			_bone(canvas, finger[0] + lift * 0.4, finger[1] + lift * 0.4, 2.2 * size * thin + grown, 2.0 * size * thin + grown, hand)
			_bone(canvas, finger[1] + lift * 0.4, finger[2] + lift * 0.4, 2.0 * size * thin + grown, 0.9 * size * thin + grown, hand)
	# The cords on the back of the hand, and black nails.
	for i: int in 4:
		canvas.draw_line(wrist.lerp(fingers[i][0], 0.4), fingers[i][0], Color(SKIN_DARK, 0.7 * seen), 1.0)
	for finger: PackedVector2Array in fingers:
		canvas.draw_line(finger[1].lerp(finger[2], 0.62), finger[2], Color(NAIL, seen), 1.9 * size)


static func _shrunk(shape: PackedVector2Array, share: float, by: Vector2) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for point: Vector2 in shape:
		middle += point / shape.size()
	var made: PackedVector2Array = []
	for point: Vector2 in shape:
		made.append(middle + (point - middle) * share + by)
	return made


## Dark and cold where it comes up out of the light below, dead skin further out.
func _skin(layer: int, share: float) -> Color:
	return ABYSS.lerp(SKIN if layer == 2 else SKIN_DARK, smoothstep(0.05, 0.6, share))


## A limb between two joints, as thick as each of them at its ends. `start` is how solid it is where it begins.
func _bone(canvas: Node2D, from: Vector2, to: Vector2, thick: float, thin: float, color: Color, start := 1.0) -> void:
	var across := (to - from).orthogonal().normalized()
	var faint := Color(color, color.a * start)
	if from.distance_to(to) > 0.5:
		canvas.draw_polygon(PackedVector2Array([from + across * thick, to + across * thin, to - across * thin, from - across * thick]), PackedColorArray([faint, color, color, faint]))
	if start > 0.0:
		canvas.draw_circle(from, thick, faint)
	canvas.draw_circle(to, thin, color)


## Scraps that rise out of the hole on its light. `half` is which of them.
func _draw_motes(canvas: Node2D, half: int) -> void:
	var open := _open()
	for i: int in range(half, 26, 2):
		var life := fposmod(_age * (0.7 + 0.05 * (i % 5)) + i * 0.377, 1.0)
		var at := Vector2(sin(i * 12.9) * HOLE.x * 0.72 + sin(_age * 4.0 + i) * 5.0, cos(i * 7.7) * HOLE.y * 0.5 - life * 105.0)
		var side := (2.0 + i % 3) * (1.0 - life * 0.6)
		canvas.draw_set_transform(at, _age * 3.0 + i, Vector2.ONE)
		canvas.draw_rect(Rect2(-side, -side, side * 2.0, side * 2.0), Color(COLD.lerp(Color.WHITE, 0.3), open * (1.0 - life) * smoothstep(OPENS, OPENS + 0.4, _age)))
	canvas.draw_set_transform(Vector2.ZERO)


## Thrown clear at the last heave, it bounces twice and lies there, still lit.
func _draw_bracer() -> void:
	var time := _age - BRACER_FLIES
	if time < 0.0:
		return
	var share := clampf(time / 0.62, 0.0, 1.0)
	var height := 0.0
	if share < 0.55:
		height = 62.0 * (1.0 - pow(share / 0.275 - 1.0, 2.0)) + 14.0 * (1.0 - share / 0.55)
	elif share < 0.85:
		height = 13.0 * (1.0 - pow((share - 0.55) / 0.15 - 1.0, 2.0))
	else:
		height = 3.0 * (1.0 - pow((share - 0.85) / 0.075 - 1.0, 2.0))
	var at := Vector2(_bracer_side * lerpf(12.0, 96.0, 1.0 - pow(1.0 - share, 1.6)), lerpf(-6.0, 20.0, share))
	var beat := 0.75 + 0.25 * sin(_age * 3.2)
	_before.draw_set_transform(at, 0.0, Iso.SQUASH)
	_before.draw_circle(Vector2.ZERO, 26.0, Color(ABYSS, 0.5))
	for i: int in 4:
		_before.draw_circle(Vector2.ZERO, 22.0 + i * 9.0, Color(_bracer_color, 0.09 * beat * share))
	_before.draw_set_transform(at + Vector2(0, -10.0 - height), _bracer_side * (1.0 - share) * -9.0)
	_before.draw_texture_rect(RuneArt.picture(&"cuff", _bracer_color), Rect2(-18, -18, 36, 36), false)
	_before.draw_set_transform(Vector2.ZERO)
