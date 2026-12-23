class_name Chest
extends Node2D
## Rattles when the player touches it, then bursts open.
## Built from thin slices, each drawn a bit above the last, so it can stand at any angle.

const REACH := 46.0
## Short, because chests are common.
const RATTLE := 0.42
const LID_TIME := 0.3
const LIGHT_TIME := 1.1
const GOLD := Color(1.0, 0.85, 0.4)
const BITS: Array[Color] = [Color(1.0, 0.85, 0.4), Color(1.0, 0.95, 0.7), Color(0.6, 0.38, 0.2)]
## Of a slice, in blocks.
const SIZE := Vector2i(18, 12)
const BODY := 8
## How far each slice of the lid is drawn in, which makes it round.
const LID_INSETS: Array[int] = [0, 0, 1, 2, 4]
## Pixels on the screen for one block.
const BLOCK := 2.8
const ANGLES: Array[float] = [-0.62, -0.3, 0.3, 0.62]
const BANDS: Array[int] = [3, 4, 13, 14]
const LOCK: Array[int] = [8, 9]
const WOOD := Color(0.6, 0.38, 0.2)
const METAL := Color(0.85, 0.65, 0.3)

## One for each angle, since the light falls differently.
static var _built: Dictionary[float, Slices] = {}

var ground: Vector2
## True from the first touch.
var opened := false
var _level: Level
## Since the first touch.
var _age := 0.0
var _burst := false
var _angle := 0.0
var _slices: Slices
## At full strength in the dark.
var _light := Node2D.new()


static func create(level: Level, at: Vector2) -> Chest:
	var chest := Chest.new()
	chest._level = level
	chest.ground = at
	chest.position = Iso.to_screen(at)
	chest._light.material = Iso.glow()
	chest._light.draw.connect(chest._draw_light)
	chest.add_child(chest._light)
	return chest


func _ready() -> void:
	# From its place, so the map's own dice are left alone. Hashed, since places on the grid
	# are all multiples of the same number.
	_angle = ANGLES[absi(hash(Vector2i(ground))) % ANGLES.size()]
	if not _built.has(_angle):
		_built[_angle] = Slices.build(Vector3i(SIZE.x, SIZE.y, BODY + LID_INSETS.size()), BLOCK, _angle, _block)
	_slices = _built[_angle]


func _process(delta: float) -> void:
	if not opened:
		if _level.player.is_dead() or ground.distance_to(_level.player.ground) > REACH:
			return
		opened = true
		Sound.play(&"rattle")
	_age += delta
	if not _burst and _age >= RATTLE:
		_burst_open()
	queue_redraw()
	_light.queue_redraw()
	if _age > RATTLE + LIGHT_TIME:
		set_process(false)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 32.0, Color(0, 0, 0, 0.35))
	var shake := 0.0 if _burst else sin(_age * 75.0) * _age / RATTLE
	var at := Vector2(shake * 3.0, 0)
	var angle := _angle + shake * 0.06
	if _burst:
		# The lid is thrown up, spins, and lands on the floor behind.
		var flown := minf(1.0, (_age - RATTLE) / LID_TIME)
		var behind := Iso.to_screen(Vector2(0, -SIZE.y * BLOCK * 1.15 * flown).rotated(_angle))
		var height := lerpf(BODY * _slices.lift, 0.0, flown) + sin(flown * PI) * 34.0
		_slices.draw_on(self, behind - Vector2(0, height), _angle + flown * TAU, BODY, LID_INSETS.size())
	_slices.draw_on(self, at, angle, 0, BODY)
	if not _burst:
		_slices.draw_on(self, at - Vector2(0, BODY * _slices.lift + absf(shake) * 4.0), angle, BODY, LID_INSETS.size())


## Leaks out under the lid while it rattles, then shoots up.
func _draw_light() -> void:
	if not opened:
		return
	if not _burst:
		# The gap under the lid, on the two sides that can be seen.
		var glow := _age / RATTLE
		var outline: PackedVector2Array = []
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
			outline.append(Iso.to_screen((corner * Vector2(SIZE) * BLOCK / 2.0).rotated(_angle)) - Vector2(0, BODY * _slices.lift))
		_light.draw_polyline(outline.slice(1, 4) if _angle > 0.0 else outline.slice(2, 5), Color(GOLD, glow), 2.0 + 3.0 * glow)
		return
	var left := maxf(0.0, 1.0 - (_age - RATTLE) / LIGHT_TIME)
	for layer: int in 3:
		var width := (10.0 + layer * 9.0) * left
		if width > 0.5:
			var clear := Color(GOLD, 0.0)
			var bright := Color(GOLD, 0.3 * left)
			_light.draw_polygon([Vector2(-width * 0.6, -28), Vector2(width * 0.6, -28),
				Vector2(width * 1.5, -190), Vector2(-width * 1.5, -190)], [bright, bright, clear, clear])


func _burst_open() -> void:
	_burst = true
	Sound.play(&"chest")
	_level.player.camera.shake(3.0)
	_level.drop_loot(Loot.Source.CHEST, ground)
	_level.add_effect(Burst.create(ground, 70.0, GOLD))
	_level.add_effect(Shards.create(ground, 22, BITS, Vector2.ZERO, 34.0))


static func _block(x: int, y: int, slice: int) -> Color:
	var in_lid := slice >= BODY
	var inset := LID_INSETS[slice - BODY] if in_lid else 0
	if y < inset or y >= SIZE.y - inset:
		return Color.TRANSPARENT
	var side := Vector2(int(x == SIZE.x - 1) - int(x == 0), int(y == SIZE.y - 1 - inset) - int(y == inset))
	if side == Vector2.ZERO:
		if not in_lid:
			# Hollow at the top, over a heap of coins.
			return Color.TRANSPARENT if slice > BODY - 3 else GOLD.darkened(0.5 * absf(sin(x * 12.99 + y * 78.23)))
		return METAL if BANDS.has(x) else WOOD
	if LOCK.has(x) and side.y > 0.0 and absi(slice - BODY) <= 1:
		return Color(1.0, 0.93, 0.6)
	if BANDS.has(x) or slice in [0, BODY - 1, BODY] or (side.x != 0.0 and side.y != 0.0):
		return METAL
	return WOOD if slice % 3 != 2 else WOOD.darkened(0.25)
