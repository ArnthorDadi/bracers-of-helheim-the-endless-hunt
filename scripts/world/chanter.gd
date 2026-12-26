class_name Chanter
extends Draugr
## Never attacks. He stands back and chants, and the others near him take far less damage until
## he is dead. A ring on the ground shows how far his chant reaches.

const REACH_OF_CHANT := 210.0
## What is left of a blow to someone he wards.
const WARD := 0.4
## How long a ward lasts once his chant no longer reaches.
const WARD_TIME := 0.35
const RENEW := 0.15
const COMFORT := 280.0
const TOO_CLOSE := 190.0
const BACK_OFF := 0.8
const FRAILER := 0.9
const COLOR := Color(0.35, 0.95, 0.85)

var _renew_left := 0.0
var _ring := Node2D.new()
var _age := 0.0


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Chanters"
	tip = "They shield the draugr inside their ring. Kill them first."
	kind_name = "Chanter"
	shard_worth = Growth.RARE
	max_health *= FRAILER
	health = max_health
	_ring.z_index = -1
	_ring.material = Iso.glow()
	_ring.draw.connect(_draw_ring)
	add_child(_ring)


func wake() -> void:
	super()
	level.sound(&"chant", ground)


func _process(delta: float) -> void:
	super(delta)
	_age += delta
	_ring.queue_redraw()


func _think(delta: float) -> void:
	var target := level.player
	_renew_left -= delta
	if _renew_left <= 0.0:
		_renew_left = RENEW
		for enemy: Draugr in level.awake:
			if not (enemy is Chanter or enemy is Boss) and enemy.ground.distance_to(ground) <= REACH_OF_CHANT:
				enemy.ward_left = WARD_TIME
	if target.is_dead():
		return
	var gap := target.ground.distance_to(ground)
	_look(delta)
	if not _sees_player or gap > COMFORT:
		_walk_to_player(delta)
	elif gap < TOO_CLOSE:
		_walk_along(target.ground.direction_to(ground), delta * BACK_OFF)


## Arms up, always.
func _pose() -> Pose:
	return Pose.LIFT


func _thrust() -> float:
	return 0.0


func _animate() -> void:
	super()
	_stretch_body(0.04 * sin(_age * 5.0))


func _draw_ring() -> void:
	if _asleep or health <= 0.0 or _rising > 0.0:
		return
	_ring.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	_ring.draw_circle(Vector2.ZERO, REACH_OF_CHANT, Color(COLOR, 0.05))
	_ring.draw_arc(Vector2.ZERO, REACH_OF_CHANT, 0.0, TAU, 64, Color(COLOR, 0.45), 2.5)
	# His chant, going out.
	var out := fposmod(_age * 0.6, 1.0)
	_ring.draw_arc(Vector2.ZERO, REACH_OF_CHANT * out, 0.0, TAU, 48, Color(COLOR, 0.35 * (1.0 - out)), 2.0)
