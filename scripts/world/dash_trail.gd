class_name DashTrail
extends Node2D
## What a dodge leaves in the air and on the floor: a crescent where he kicks off, a streak cut from paper behind him
## that catches up when he stops, lines of wind, sparks that hang a while, and a smaller crescent where he lands.
## Only looks. He moves it with `follow` and lets go of it with `land`.

const DEEP := Color(0.07, 0.24, 0.6)
const BRIGHT := Color(0.24, 0.72, 1.0)
const CORE := Color(0.88, 0.99, 1.0)
const DUST := Color(0.8, 0.86, 0.92)
## The streak: how long at most, how wide at its head, how many cuts along it, and how high over the floor.
const LONGEST := 190.0
const WIDTH := 17.0
const CUTS := 9
const HEIGHT := 30.0
## Seconds from the landing until the streak has caught up, and until everything is gone.
const CATCH_UP := 0.16
const LIFE := 0.55
const KICK_TIME := 0.24
const KICK_REACH := 62.0
const LAND_REACH := 40.0
const WINDS := 7
const WIND_TIME := 0.2
const SPARK_TIME := 0.42
## Pixels between two sparks.
const SPARK_GAP := 13.0
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _from := Vector2.ZERO
var _head := Vector2.ZERO
var _tail := Vector2.ZERO
var _way := Vector2.RIGHT
## The same on the ground, for what lies on the floor.
var _ground_way := Vector2.RIGHT
var _age := 0.0
var _landed := -1.0
var _landed_at := Vector2.ZERO
var _tail_then := Vector2.ZERO
var _cuts: PackedFloat32Array = []
## Each line of wind: where along the way it begins, how far beside it, how long, and when.
var _winds: Array[Vector4] = []
## Each spark: [where, how it drifts, how big, when].
var _sparks: Array[Array] = []
var _sparked := 0.0


## `at` is on the ground, and so is `way`.
static func create(at: Vector2, way: Vector2) -> DashTrail:
	var trail := DashTrail.new()
	trail.z_index = -1
	trail.material = Iso.glow()
	trail._from = Iso.to_screen(at)
	trail._head = trail._from
	trail._tail = trail._from
	trail._ground_way = way
	trail._way = Iso.to_screen(way).normalized()
	for i: int in CUTS * 2:
		trail._cuts.append(_rng.randf_range(0.62, 1.0) if i % 2 == 0 else _rng.randf_range(0.3, 0.7))
	for i: int in WINDS:
		trail._winds.append(Vector4(_rng.randf_range(-10.0, 120.0), _rng.randf_range(-34.0, 34.0), _rng.randf_range(34.0, 92.0), i * 0.02))
	return trail


func follow(at: Vector2) -> void:
	var now := Iso.to_screen(at)
	_sparked += now.distance_to(_head)
	_head = now
	_tail = _from if _from.distance_to(_head) < LONGEST else _head - (_head - _from).normalized() * LONGEST
	while _sparked >= SPARK_GAP:
		_sparked -= SPARK_GAP
		_sparks.append([_head + _way * -_rng.randf_range(0.0, 14.0) + Vector2(0, -_rng.randf_range(8.0, 52.0)),
			_way * -_rng.randf_range(20.0, 90.0) + Vector2(0, -_rng.randf_range(4.0, 34.0)), float(_rng.randi_range(1, 2)) * 2.0, _age])


## He goes on after he landed: the streak stays at his back until it has caught up.
func hold_to(at: Vector2) -> void:
	if _age - _landed < CATCH_UP:
		_head = Iso.to_screen(at)


func land() -> void:
	_landed = _age
	_landed_at = _head
	_tail_then = _tail


func _process(delta: float) -> void:
	_age += delta
	if _landed >= 0.0:
		var share := minf(1.0, (_age - _landed) / CATCH_UP)
		_tail = _tail_then.lerp(_head, share * share)
		if _age - _landed >= LIFE:
			queue_free()
	queue_redraw()


func _draw() -> void:
	_draw_crescent(_from, -_ground_way, _age / KICK_TIME, KICK_REACH, 1.15)
	if _landed >= 0.0:
		_draw_crescent(_landed_at, _ground_way, (_age - _landed) / KICK_TIME, LAND_REACH, 0.8)
	_draw_winds()
	var thin := 1.0 if _landed < 0.0 else 1.0 - clampf((_age - _landed) / CATCH_UP, 0.0, 1.0)
	if thin > 0.0 and _tail.distance_to(_head) > 6.0:
		_draw_streak(WIDTH * thin, DEEP, 0.0, 0.85)
		_draw_streak(WIDTH * 0.66 * thin, BRIGHT, 0.12, 0.95)
		_draw_streak(WIDTH * 0.26 * thin, CORE, 0.34, 1.0)
	for spark: Array in _sparks:
		var share: float = (_age - spark[3]) / SPARK_TIME
		if share < 1.0:
			var eased := 1.0 - (1.0 - share) * (1.0 - share)
			var big: float = spark[2] * (1.0 if share < 0.6 else 0.5)
			draw_rect(Rect2((spark[0] + spark[1] * eased * SPARK_TIME).snappedf(2.0), Vector2(big, big)), CORE.lerp(BRIGHT, minf(1.0, share * 1.6)))


## One layer of the streak: a point at its tail, ragged edges, and widest behind him. `later` begins it nearer to him.
func _draw_streak(wide: float, color: Color, later: float, alpha: float) -> void:
	var lift := Vector2(0, -HEIGHT)
	var from := _tail.lerp(_head, later)
	var side := _way.orthogonal()
	var one: PackedVector2Array = [from + lift]
	var other: PackedVector2Array = []
	for i: int in range(1, CUTS):
		var along := i / float(CUTS)
		var at := from.lerp(_head, along) + lift
		one.append(at + side * wide * sqrt(along) * _cuts[i])
		other.append(at - side * wide * sqrt(along) * _cuts[i + CUTS - 1])
	one.append(_head + lift + side * wide * 0.5)
	one.append(_head + lift - side * wide * 0.5)
	other.reverse()
	one.append_array(other)
	if not Geometry2D.triangulate_polygon(one).is_empty():
		draw_colored_polygon(one, Color(color, alpha))


## Air and dust thrown over the floor: thick in the middle, thin at its ends, and thinner as it spreads.
func _draw_crescent(at: Vector2, way: Vector2, share: float, reach: float, spread: float) -> void:
	if share >= 1.0:
		return
	var far := reach * (0.3 + 0.7 * (1.0 - pow(1.0 - share, 3.0)))
	var thick := reach * 0.3 * (1.0 - share)
	var outer: PackedVector2Array = []
	var inner: PackedVector2Array = []
	for i: int in 13:
		var part := i / 6.0 - 1.0
		var ray := way.rotated(part * spread)
		outer.append(at + Iso.to_screen(ray * far))
		inner.append(at + Iso.to_screen(ray * (far - maxf(0.6, thick * (1.0 - part * part)))))
	inner.reverse()
	outer.append_array(inner)
	draw_colored_polygon(outer, Color(DUST, 0.75 * (1.0 - share * share)))


func _draw_winds() -> void:
	var side := _way.orthogonal()
	for wind: Vector4 in _winds:
		var share := (_age - wind.w) / WIND_TIME
		if share <= 0.0 or share >= 1.0:
			continue
		# It shoots forward and its tail follows.
		var start := _from + _way * wind.x + side * wind.y + Vector2(0, -HEIGHT)
		var tip := start + _way * wind.z * (1.0 - pow(1.0 - share, 3.0))
		draw_line(start + _way * wind.z * share * share, tip, Color(CORE, 0.7 * (1.0 - share)), 2.0)
