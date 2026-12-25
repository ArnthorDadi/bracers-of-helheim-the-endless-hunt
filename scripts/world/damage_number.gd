class_name DamageNumber
extends Node2D
## Pops in large, settles, rises and falls.

const DURATION := 0.7
const POP_TIME := 0.12
const RISE := 135.0
const GRAVITY := 340.0
const CRIT_COLOR := Color(1.0, 0.93, 0.45)
const CRIT_SIZE := 1.5
## Two numbers born this near each other, within a few frames, would lie on one another: one blast into a pack.
const CROWD := Vector2(26.0, 15.0)
const CROWD_FRAMES := 8
## How far the later one steps up, and how many steps it may take.
const CROWD_STEP := 17.0
const CROWD_STEPS := 5

## Where the last few were born: x, y, and the frame.
static var _born: Array[Vector3] = []

var _text: String
var _color: Color
var _size: float
var _velocity: Vector2
var _age := 0.0


## A critical hit is larger, brighter and marked.
static func create(at: Vector2, amount: float, color: Color, size: float = 1.0, crit := false) -> DamageNumber:
	var number := DamageNumber.new()
	var offset := Vector2(randf_range(-10, 10), randf_range(-6, 6))
	number.visible = Settings.damage_numbers
	var frame := Engine.get_process_frames()
	_born = _born.filter(func(one: Vector3) -> bool: return one.z > frame - CROWD_FRAMES and one.z <= frame)
	var taken: Array[Vector2] = []
	for one: Vector3 in _born:
		taken.append(Vector2(one.x, one.y))
	number.position = spread(at + offset, taken)
	_born.append(Vector3(number.position.x, number.position.y, frame))
	number.material = Iso.glow()
	number.z_index = 10
	number._text = "%d!" % roundi(amount) if crit else str(roundi(amount))
	number._color = CRIT_COLOR if crit else color
	number._size = size * CRIT_SIZE if crit else size
	number._velocity = Vector2(offset.x * 3.0, -RISE)
	number.scale = Vector2.ONE * _pop(0.0)
	return number


func _process(delta: float) -> void:
	_age += delta
	_velocity.y += GRAVITY * delta
	position += _velocity * delta
	scale = Vector2.ONE * _pop(_age)
	modulate.a = clampf((DURATION - _age) / 0.25, 0.0, 1.0)
	if _age >= DURATION:
		queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var size := roundi(20.0 * _size)
	draw_string_outline(font, Vector2(-80, 0), _text, HORIZONTAL_ALIGNMENT_CENTER, 160, size, 6, Color(0, 0, 0, 0.85))
	draw_string(font, Vector2(-80, 0), _text, HORIZONTAL_ALIGNMENT_CENTER, 160, size, _color)


## A place for a number that would be born at `at`, clear of those just born at `taken`: it steps up until it is,
## or until it has stepped far enough from the enemy it belongs to.
static func spread(at: Vector2, taken: Array[Vector2]) -> Vector2:
	var spot := at
	for step: int in CROWD_STEPS:
		if not taken.any(func(other: Vector2) -> bool: return absf(other.x - spot.x) < CROWD.x and absf(other.y - spot.y) < CROWD.y):
			break
		spot.y -= CROWD_STEP
	return spot


static func _pop(age: float) -> float:
	return lerpf(1.45, 1.0, minf(1.0, age / POP_TIME))
