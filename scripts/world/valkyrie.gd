class_name Valkyrie
extends LastScene
## How a won bare run ends. Light falls on him from above, a valkyrie comes down it on wide wings, takes him by both
## wrists and lifts him out of there. A feather is all that is left lying where he stood.

## When each thing happens, in real seconds.
const LIGHT := 0.15
const COMES := 0.5
const HERE := 1.75
const GRIPS := 2.05
## She gathers herself, and then they are gone.
const LIFTS := 2.45
const GONE := 3.35
const DONE := 3.7
## Her waist above his feet as she holds him, and how high up she comes from.
const HOVER := 178.0
const HIGH := 470.0
## His wrists when his arms are up, from his feet: the left on the screen, then the right.
const WRISTS: Array[Vector2] = [Vector2(-22, -118), Vector2(26, -120)]
const FEATHERS := 34

const GOLD := Color(1.0, 0.84, 0.46)
const WHITE := Color(0.97, 0.95, 0.89)
const CREAM := Color(0.86, 0.82, 0.74)
const GREY := Color(0.68, 0.66, 0.66)
const BRASS := Color(0.82, 0.62, 0.28)
const STEEL := Color(0.66, 0.72, 0.8)
const STEEL_DARK := Color(0.4, 0.46, 0.56)
const BLUE := Color(0.2, 0.29, 0.52)
const BLUE_LIT := Color(0.32, 0.44, 0.7)
const NIGHT := Color(0.09, 0.1, 0.17)
const HAIR := Color(0.94, 0.74, 0.36)
const FACE := Color(0.9, 0.74, 0.62)
const LEATHER := Color(0.36, 0.25, 0.18)
const WARM := Vector3(1.1, 1.0, 0.82)


static func take(player: Player, body: VikingBody) -> Valkyrie:
	var valkyrie := Valkyrie.new()
	valkyrie._begin(player, body, GOLD, 190.0)
	valkyrie._paint.set_shader_parameter(&"tone", WARM)
	return valkyrie


func lasts() -> float:
	return DONE


func _is_clearing() -> bool:
	return _age > LIGHT


func _tell() -> void:
	var level := _player.level
	var moments: Array[float] = [LIGHT, COMES + 0.35, GRIPS, LIFTS, LIFTS + 0.4]
	while _told < moments.size() and _age >= moments[_told]:
		match _told:
			0:
				Sound.play(&"valkyrie_comes")
			2:
				Sound.play(&"valkyrie_grips")
				_player.camera.shake(3.0)
			3:
				Sound.play(&"valkyrie_wing")
				_player.camera.shake(9.0)
				_player.camera.look(position + Vector2(0, -90) * Player.TALL, near(0.3), 60.0)
				level.add_effect(_over(Shards.create(_player.ground, 12, [WHITE, CREAM, GOLD] as Array[Color], Vector2.ZERO, 10.0)))
			_:
				Sound.play(&"valkyrie_wing", 5.0)
		_told += 1


## How far above the floor he is.
func _risen() -> float:
	var up := maxf(0.0, _age - LIFTS)
	return -7.0 * sin(PI * clampf((_age - GRIPS) / (LIFTS - GRIPS), 0.0, 1.0)) + 950.0 * up * up


## Her waist, from where he stood.
func _her() -> Vector2:
	var share := clampf((_age - COMES) / (HERE - COMES), 0.0, 1.0)
	var down := HIGH * pow(1.0 - share, 2.4)
	return Vector2(sin(_age * 2.1) * 3.0 * (1.0 - smoothstep(HERE, GRIPS, _age)), -HOVER - down - _risen() + sin(_age * 5.0) * 2.0)


## Wings up is 1, down is -1. She holds them wide to brake, draws them up, and beats down to rise.
func _flap() -> float:
	if _age < LIFTS:
		return lerpf(0.25 + 0.4 * sin(_age * 7.5), 1.0, smoothstep(GRIPS, LIFTS, _age))
	return cos((_age - LIFTS) * 11.0)


func _pose() -> void:
	super()
	_paint.set_shader_parameter(&"share", smoothstep(0.0, 0.7, _age) * 0.92)
	var beam := _beam()
	_light.modulate.a = 0.5 * beam
	if _age >= GONE:
		_body.visible = false
	else:
		var held := smoothstep(GRIPS, GRIPS + 0.1, _age)
		_body.taken_down(0.0, -_risen() * Player.TALL, sin(_age * 6.0) * 0.05 * held, _age > HERE, Vector4.ZERO)
		_body.modulate = Color.WHITE.lerp(Color(1.25, 1.15, 0.95), beam)


## The shaft of light: it opens, stands, and closes behind them.
func _beam() -> float:
	return smoothstep(LIGHT, LIGHT + 0.5, _age) * (1.0 - smoothstep(GONE - 0.1, DONE + 0.5, _age))


func _draw_behind() -> void:
	_draw_beam(_behind)
	if _age < COMES or _age > GONE:
		return
	var her := _her()
	_draw_rays(_behind, her + Vector2(0, -40))
	_behind.draw_set_transform(her)
	_draw_wings(_behind)
	_draw_her(_behind)
	_behind.draw_set_transform(Vector2.ZERO)


func _draw_before() -> void:
	if _age >= COMES and _age <= GONE:
		_draw_arms(_before)
	_draw_feathers(_before)


func _draw_beam(canvas: Node2D) -> void:
	var beam := _beam()
	if beam <= 0.0:
		return
	for i: int in 4:
		var wide := (1.0 - i * 0.2) * lerpf(0.25, 1.0, beam)
		var faint := Color(GOLD.lerp(Color.WHITE, i * 0.2), 0.1 * beam)
		canvas.draw_set_transform(Vector2.ZERO)
		canvas.draw_polygon(PackedVector2Array([Vector2(-46, -760) * Vector2(wide, 1), Vector2(46, -760) * Vector2(wide, 1), Vector2(92 * wide, 0), Vector2(-92 * wide, 0)]),
			PackedColorArray([faint, faint, faint, faint]))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
		canvas.draw_circle(Vector2.ZERO, 92.0 * wide, Color(faint, 0.15 * beam))
	canvas.draw_set_transform(Vector2.ZERO)


## Slow rays turning behind her.
func _draw_rays(canvas: Node2D, middle: Vector2) -> void:
	var seen := smoothstep(COMES + 0.4, HERE, _age) * (1.0 - smoothstep(LIFTS + 0.4, GONE, _age))
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0 + _age * 0.25)
		var long := 170.0 + 40.0 * (i % 2)
		var side := way.orthogonal() * 15.0
		canvas.draw_polygon(PackedVector2Array([middle, middle + way * long + side, middle + way * long - side]),
			PackedColorArray([Color(GOLD, 0.3 * seen), Color(GOLD, 0.0), Color(GOLD, 0.0)]))


## Cut paper: the pale edge of every piece first, then the pieces, so they are one sheet. Each is [shape, colour].
func _cut(canvas: Node2D, pieces: Array[Array]) -> void:
	if Paper.on:
		for piece: Array in pieces:
			var shape: PackedVector2Array = piece[0]
			for i: int in shape.size():
				canvas.draw_line(shape[i], shape[(i + 1) % shape.size()], Paper.EDGE, 3.6)
				canvas.draw_circle(shape[i], 1.8, Paper.EDGE)
	for piece: Array in pieces:
		canvas.draw_colored_polygon(piece[0], piece[1])


## A feather from its root along `way`, broad near its end.
static func feather(root: Vector2, way: Vector2, long: float, wide: float) -> PackedVector2Array:
	var side := way.orthogonal() * wide
	return PackedVector2Array([root + side * 0.35, root + way * long * 0.55 + side, root + way * long * 0.88 + side * 0.75, root + way * long,
		root + way * long * 0.82 - side * 0.8, root + way * long * 0.5 - side * 0.85, root - side * 0.35])


func _draw_wings(canvas: Node2D) -> void:
	var flap := _flap()
	for side: float in [-1.0, 1.0]:
		var turned := func(at: Vector2) -> Vector2: return Vector2(at.x * side, at.y)
		# From her shoulder out to the bend of the wing, and from there to its tip.
		var root := Vector2(9, -36)
		var bend := root + Vector2.from_angle(lerpf(0.15, -0.95, (flap + 1.0) / 2.0)) * 52.0
		var tip := bend + Vector2.from_angle(lerpf(0.5, -0.5, (flap + 1.0) / 2.0)) * 58.0
		var pieces: Array[Array] = []
		# The long ones at the tip nearly lie along it, those by her side hang down.
		for i: int in 9:
			var t := i / 8.0
			var at := bend.lerp(tip, (t - 0.35) / 0.65) if t > 0.35 else root.lerp(bend, 0.35 + t / 0.35 * 0.65)
			var way := Vector2.from_angle(lerpf(1.75, 0.28, t) - flap * 0.32 * t)
			pieces.append([feather(at, way, lerpf(52.0, 84.0, t), 8.5), CREAM if i % 2 == 0 else GREY])
		_cut(canvas, _mirrored(pieces, turned))
		pieces = []
		for i: int in 8:
			var t := i / 7.0
			var at := bend.lerp(tip, (t - 0.45) / 0.55 * 0.9) if t > 0.45 else root.lerp(bend, t / 0.45)
			pieces.append([feather(at, Vector2.from_angle(lerpf(1.8, 0.5, t) - flap * 0.28 * t), lerpf(34.0, 48.0, t), 7.5), WHITE if i % 2 == 0 else CREAM])
		_cut(canvas, _mirrored(pieces, turned))
		pieces = []
		for i: int in 7:
			var t := i / 6.0
			var at := bend.lerp(tip, (t - 0.5) / 0.5 * 0.75) if t > 0.5 else root.lerp(bend, t / 0.5)
			pieces.append([feather(at, Vector2.from_angle(lerpf(1.8, 0.7, t) - flap * 0.25 * t), 22.0, 6.5), GOLD if i % 2 == 0 else BRASS])
		_cut(canvas, _mirrored(pieces, turned))
		var arm := PackedVector2Array([root + Vector2(0, -5), bend + Vector2(0, -6), tip, bend + Vector2(-1, 5), root + Vector2(0, 6)])
		_cut(canvas, _mirrored([[arm, WHITE]] as Array[Array], turned))


static func _mirrored(pieces: Array[Array], turned: Callable) -> Array[Array]:
	var made: Array[Array] = []
	for piece: Array in pieces:
		var shape: PackedVector2Array = []
		for point: Vector2 in piece[0]:
			shape.append(turned.call(point))
		made.append([shape, piece[1]])
	return made


## Her body over the wings. What flows of her trails after the way she moves.
func _draw_her(canvas: Node2D) -> void:
	var sway := sin(_age * 4.2)
	var trail := 1.0 if _age < HERE else 0.0
	trail = lerpf(trail, -1.0, smoothstep(LIFTS, LIFTS + 0.15, _age)) if _age > LIFTS else 1.0 - smoothstep(HERE - 0.5, HERE, _age)
	# Coming down her skirt is blown up and wide; going up it streams under her.
	var hem := 50.0 - 13.0 * maxf(0.0, trail) + 24.0 * maxf(0.0, -trail)
	var wide := 25.0 + 9.0 * maxf(0.0, trail) - 8.0 * maxf(0.0, -trail)
	# A braid on each side, behind her.
	for side: float in [-1.0, 1.0]:
		var pieces: Array[Array] = []
		for i: int in 5:
			var at := Vector2(side * (10.0 + i * (1.6 + 2.0 * maxf(0.0, trail))) + sway * i * 0.7, -54.0 + i * (8.5 - 6.0 * maxf(0.0, trail)))
			pieces.append([PackedVector2Array([at + Vector2(0, -6), at + Vector2(4.5, 0), at + Vector2(0, 7), at + Vector2(-4.5, 0)]), HAIR if i % 2 == 0 else BRASS])
		_cut(canvas, pieces)
	_cut(canvas, [
		# Boots, their points down.
		[PackedVector2Array([Vector2(-11, hem - 12), Vector2(-3, hem - 12), Vector2(-4, hem + 6), Vector2(-7, hem + 15), Vector2(-10, hem + 5)]), LEATHER],
		[PackedVector2Array([Vector2(3, hem - 12), Vector2(11, hem - 12), Vector2(10, hem + 3), Vector2(7, hem + 11), Vector2(4, hem + 3)]), LEATHER],
		[PackedVector2Array([Vector2(-11, -3), Vector2(11, -3), Vector2(wide + sway * 2.0, hem - 5), Vector2(wide * 0.55, hem - 9), Vector2(wide * 0.3 + sway, hem + 1), Vector2(-wide * 0.15, hem - 7), Vector2(-wide * 0.5 + sway, hem + 1), Vector2(-wide + sway * 2.0, hem - 6)]), BLUE],
	])
	_cut(canvas, [
		[PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(9 + sway, hem - 14), Vector2(1 + sway, hem - 8), Vector2(-8 + sway, hem - 14)]), BLUE_LIT],
		# Plates over her hips, the breastplate and the belt.
		[PackedVector2Array([Vector2(-12, -3), Vector2(-3, -1), Vector2(-7, 13), Vector2(-16, 9)]), STEEL_DARK],
		[PackedVector2Array([Vector2(12, -3), Vector2(3, -1), Vector2(7, 13), Vector2(16, 9)]), STEEL_DARK],
		[PackedVector2Array([Vector2(-15, -37), Vector2(-6, -41), Vector2(6, -41), Vector2(15, -37), Vector2(12, -19), Vector2(9, -4), Vector2(-9, -4), Vector2(-12, -19)]), STEEL],
	])
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1, -40), Vector2(14, -36), Vector2(11, -19), Vector2(8, -5), Vector2(1, -5)]), STEEL_DARK)
	canvas.draw_polyline(PackedVector2Array([Vector2(-13, -25), Vector2(-6, -20), Vector2(0, -25), Vector2(6, -20), Vector2(13, -25)]), BRASS, 2.4)
	canvas.draw_rect(Rect2(-10, -7, 20, 4.5), BRASS)
	canvas.draw_circle(Vector2(0, -33), 3.0, GOLD)
	_draw_head(canvas, Vector2(0, -54))


## She looks down at him from under a winged helmet.
func _draw_head(canvas: Node2D, at: Vector2) -> void:
	canvas.draw_arc(at + Vector2(0, -3), 21.0, 0.0, TAU, 32, Color(GOLD, 0.8), 2.0)
	var pieces: Array[Array] = [
		[PackedVector2Array([at + Vector2(-9, -6), at + Vector2(9, -6), at + Vector2(8.5, 5), at + Vector2(4, 12), at + Vector2(-4, 12), at + Vector2(-8.5, 5)]), FACE],
	]
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			pieces.append([feather(at + Vector2(side * 9.0, -7.0 + i * 3.0), Vector2(side * (0.62 + i * 0.2), -1.0 + i * 0.28).normalized(), 21.0 - i * 4.0, 3.2), WHITE if i != 1 else CREAM])
	pieces.append([PackedVector2Array([at + Vector2(-10.5, -2), at + Vector2(-9.5, -11), at + Vector2(-4, -17), at + Vector2(0, -20), at + Vector2(4, -17), at + Vector2(9.5, -11), at + Vector2(10.5, -2), at + Vector2(2, -3), at + Vector2(0, 4), at + Vector2(-2, -3)]), STEEL])
	_cut(canvas, pieces)
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -18), at + Vector2(9, -11), at + Vector2(10, -3), at + Vector2(3, -4)]), STEEL_DARK)
	canvas.draw_line(at + Vector2(-10, -4), at + Vector2(10, -4), BRASS, 2.6)
	canvas.draw_line(at + Vector2(0, -19), at + Vector2(0, 3), BRASS, 2.4)
	for side: float in [-1.0, 1.0]:
		canvas.draw_rect(Rect2(at + Vector2(side * 4.8 - 2.0, 0.0), Vector2(4.0, 3.0)), NIGHT)
		canvas.draw_rect(Rect2(at + Vector2(side * 4.8 - 1.0, 0.5), Vector2(2.0, 2.0)), Color.WHITE)


## Both her arms, in front of him: folded as she comes, then down to his wrists.
func _draw_arms(canvas: Node2D) -> void:
	var her := _her()
	var out := smoothstep(HERE - 0.35, GRIPS, _age)
	for side: float in [-1.0, 1.0]:
		var shoulder := her + Vector2(side * 14.0, -33.0)
		var wrist := _wrist(side)
		var hand := (her + Vector2(side * 30.0, -8.0)).lerp(wrist, out)
		var elbow := (shoulder + hand) / 2.0 + Vector2(side * lerpf(10.0, 7.0, out), 0)
		_cut(canvas, [[_limb(shoulder, elbow, 5.0, 4.0), FACE], [_limb(elbow, hand, 5.4, 3.8), BRASS],
			[PackedVector2Array([hand + Vector2(-4.5, -3), hand + Vector2(4.5, -3), hand + Vector2(5, 4), hand + Vector2(0, 8), hand + Vector2(-5, 4)]), FACE],
			[PackedVector2Array([shoulder + Vector2(-7, 3), shoulder + Vector2(-5, -6), shoulder + Vector2(4, -7), shoulder + Vector2(8, 2), shoulder + Vector2(0, 7)]), STEEL]])
		canvas.draw_line(elbow.lerp(hand, 0.25) + Vector2(-4, 0), elbow.lerp(hand, 0.25) + Vector2(4, 0), GOLD, 2.0)
	# Where they take hold it flashes.
	var flash := 1.0 - clampf((_age - GRIPS) / 0.35, 0.0, 1.0)
	if _age >= GRIPS and flash > 0.0:
		for side: float in [-1.0, 1.0]:
			for i: int in 8:
				var way := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				canvas.draw_line(_wrist(side) + way * 20.0 * (1.0 - flash), _wrist(side) + way * (8.0 + 30.0 * (1.0 - flash)), Color(1.0, 0.95, 0.75, flash), 2.4)


func _wrist(side: float) -> Vector2:
	return WRISTS[0 if side < 0.0 else 1] - Vector2(0, _risen())


static func _limb(from: Vector2, to: Vector2, thick: float, thin: float) -> PackedVector2Array:
	var across := (to - from).orthogonal().normalized()
	return PackedVector2Array([from + across * thick, to + across * thin, to - across * thin, from - across * thick])


## They come down with her, more when she beats her wings, and rock as they fall. The last lies where he stood.
func _draw_feathers(canvas: Node2D) -> void:
	for i: int in FEATHERS:
		var last := i == FEATHERS - 1
		var burst := i >= 16
		var from := LIFTS + 0.05 + (i % 6) * 0.05 if burst else COMES + 0.3 + i * 0.09
		var since := _age - from
		if since <= 0.0:
			continue
		var start := Vector2(sin(i * 12.9) * (120.0 if burst else 150.0), -150.0 - 70.0 * absf(cos(i * 4.1)))
		var floor_at := Vector2(start.x * 1.25, 34.0 * sin(i * 7.7))
		if last:
			start = Vector2(20, -190)
			floor_at = Vector2(0, 2)
		var fall := clampf(since / (1.5 if last else 1.6 + 0.12 * (i % 7)), 0.0, 1.0)
		var rock := (1.0 - fall) * sin(since * 5.0 + i)
		var at := start.lerp(floor_at, fall) + Vector2(rock * 22.0, 0)
		var seen := smoothstep(0.0, 0.15, since) * (1.0 if last else 1.0 - smoothstep(0.85, 1.0, fall))
		if seen <= 0.0:
			continue
		if last:
			var beat := 0.75 + 0.25 * sin(_age * 3.0)
			canvas.draw_set_transform(floor_at, 0.0, Iso.SQUASH)
			for ring: int in 4:
				canvas.draw_circle(Vector2.ZERO, 16.0 + ring * 10.0, Color(GOLD, 0.1 * fall * beat))
		var size := 1.35 if last else 0.75 + 0.1 * (i % 4)
		canvas.draw_set_transform(at, rock * 0.9 + i * 0.7 if not last else rock * 0.9 - 0.35, Vector2(1.0, lerpf(1.0, 0.7, fall)) * size)
		var shape := feather(Vector2(-13, 0), Vector2.RIGHT, 26.0, 4.6)
		if Paper.on:
			for k: int in shape.size():
				canvas.draw_line(shape[k], shape[(k + 1) % shape.size()], Color(Paper.EDGE.darkened(0.25), seen), 2.4)
		canvas.draw_colored_polygon(shape, Color(WHITE if i % 3 != 0 else GOLD, seen))
		canvas.draw_line(Vector2(-18, 0), Vector2(9, 0), Color(GREY, seen), 1.2)
	canvas.draw_set_transform(Vector2.ZERO)
