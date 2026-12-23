class_name GroundCrack
extends Node2D
## Cracks a slam leaves in the floor. They shoot out, glow, cool down and fade.

const GROW := 0.09
const COOL := 0.6
const LIFE := 2.6
const FADE := 0.9
const ARMS := 8
const JOINTS := 5
const DARK := Color(0.04, 0.05, 0.08, 0.75)
const STONE: Array[Color] = [Color(0.5, 0.56, 0.63), Color(0.36, 0.42, 0.5), Color(0.24, 0.29, 0.36)]
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

## Pairs of points on the ground, from the middle outwards.
var _lines: PackedVector2Array = []
var _widths: PackedFloat32Array = []
var _radius: float
var _glow: Color
var _age := 0.0
var _cold := false
## The glowing part, at full strength in the dark.
var _heat := Node2D.new()


## Adds the cracks and flying stones for a slam of this size.
static func smash(level: Level, at: Vector2, radius: float, glow: Color) -> void:
	var crack := GroundCrack.new()
	crack.position = Iso.to_screen(at)
	# On the floor, under corpses and attack warnings.
	crack.z_index = -2
	crack._radius = radius
	crack._glow = glow
	crack._heat.material = Iso.glow()
	crack._heat.draw.connect(crack._draw_heat)
	crack.add_child(crack._heat)
	for i: int in ARMS:
		crack._add_arm(level.map, at, TAU * (i + _rng.randf_range(-0.3, 0.3)) / ARMS)
	level.add_effect(crack)
	level.add_effect(Shards.create(at, 14, STONE, Vector2.ZERO, 6.0))


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	modulate.a = clampf((LIFE - _age) / FADE, 0.0, 1.0)
	# Once cold, only the fade changes.
	if not _cold:
		_cold = _age >= COOL
		queue_redraw()
		_heat.queue_redraw()


func _draw() -> void:
	_draw_lines(self, DARK, 1.0)


func _draw_heat() -> void:
	var heat := 1.0 - _age / COOL
	if heat > 0.0:
		_draw_lines(_heat, Color(_glow.lerp(Color.WHITE, 0.5 * heat * heat), heat), 0.7)


func _draw_lines(canvas: Node2D, color: Color, width: float) -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	var reach := _radius * minf(1.0, _age / GROW)
	for i: int in _widths.size():
		if _lines[i * 2].length() <= reach:
			canvas.draw_line(_lines[i * 2], _lines[i * 2 + 1], color, _widths[i] * width)


## A jagged line to the edge of the slam. Stops at walls and splits on the way.
func _add_arm(map: DungeonMap, center: Vector2, angle: float) -> void:
	var from := Vector2.ZERO
	for joint: int in range(1, JOINTS + 1):
		var share := float(joint) / JOINTS
		var bend := _rng.randf_range(-0.22, 0.22)
		var to := Vector2.from_angle(angle + bend) * _radius * share * _rng.randf_range(0.88, 1.0)
		if not map.has_line(center + from, center + to):
			return
		_add_line(from, to, lerpf(8.0, 2.5, share))
		if joint > 1 and joint < JOINTS:
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			var tip := to + Vector2.from_angle(angle + side * 0.8) * _radius * 0.2
			if tip.length() < _radius and map.has_line(center + to, center + tip):
				_add_line(to, tip, 2.5)
		from = to


func _add_line(from: Vector2, to: Vector2, width: float) -> void:
	_lines.append(from)
	_lines.append(to)
	_widths.append(width)
