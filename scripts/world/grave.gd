class_name Grave
extends Node2D
## The floor breaks open, and a draugr climbs out.

## The warning before he is there.
const OPEN_TIME := 0.55
const FADE := 1.2
const DIRT: Array[Color] = [Color(0.3, 0.33, 0.38), Color(0.2, 0.23, 0.28), Color(0.35, 0.7, 0.45)]
const LIGHT := Color(0.35, 1.0, 0.6)

var _level: Level
var _ground: Vector2
var _wait: float
var _age := 0.0
var _dug := false
var _glow := Node2D.new()


## `wait` is the time before the floor starts to break.
static func create(level: Level, at: Vector2, wait: float) -> Grave:
	var grave := Grave.new()
	grave._level = level
	grave._ground = at
	grave._wait = wait
	grave.position = Iso.to_screen(at)
	# On the floor, under bodies and attack warnings.
	grave.z_index = -2
	grave._glow.material = Iso.glow()
	grave._glow.draw.connect(grave._draw_glow)
	grave.add_child(grave._glow)
	return grave


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		_level.sound(&"grave", _ground)
		_level.add_effect(Dust.create(_ground, 4, Vector2.ZERO))
	_age += delta
	if _age >= OPEN_TIME and not _dug:
		_dug = true
		_level.add_effect(Shards.create(_ground, 9, DIRT, Vector2.ZERO, 8.0))
		_level.add_effect(Dust.create(_ground, 6, Vector2.ZERO))
		_level.dig_up(_ground)
	if _age >= OPEN_TIME + FADE:
		queue_free()
	modulate.a = clampf((OPEN_TIME + FADE - _age) / FADE, 0.0, 1.0)
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 30.0 * _opened(), Color(0.03, 0.04, 0.05, 0.85))
	for i: int in 7:
		var way := Vector2.from_angle(TAU * i / 7.0 + _ground.x)
		draw_line(way * 18.0 * _opened(), way * (34.0 + 9.0 * (i % 3)) * _opened(), Color(0.03, 0.04, 0.05, 0.8), 4.0)


func _draw_glow() -> void:
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	_glow.draw_circle(Vector2.ZERO, 26.0 * _opened(), Color(LIGHT, 0.5 * _opened()))


func _opened() -> float:
	return minf(1.0, _age / OPEN_TIME)
