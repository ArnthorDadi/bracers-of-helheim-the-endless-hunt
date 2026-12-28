class_name Chest
extends Node2D
## Rattles when the player touches it, then bursts open.
## One on each map is a hoard: golden, larger, and opened with a ceremony (HoardView).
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
## A hoard is wholly of gold, and larger.
const HOARD_WOOD := Color(0.86, 0.6, 0.18)
const HOARD_METAL := Color(1.0, 0.9, 0.55)
const HOARD_SCALE := 1.3
## How rich a hoard is. Most are plain; a king's is rare, so it is a small feast.
enum Tier { PLAIN, RICH, KINGLY }
const RICH_ODDS := 0.27
const KINGLY_ODDS := 0.08
## How many a chest offers, by tier: three, and he takes one. A king's are all rare gear or better.
const PRIZES: Array[int] = [3, 3, 3]

## One for each angle, since the light falls differently. A hoard's are kept under its angle plus ten.
static var _built: Dictionary[float, Slices] = {}

## The one golden chest of the map.
var hoard := false
## It stands in a shrine of Hel: whoever opens it pays with a share of his health (Bare.shrine_price).
var wants_blood := false
const BLOOD := Color(1.0, 0.16, 0.3)
## He was told that he has too little, and is not told again until he has stepped back.
var _refused := false
## A tier to open with whatever the dice say, or -1. For tests and pictures.
var forced_tier := -1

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
## The copies that are its paper edge, when the paper look is on.
var _edges: Array[Node2D] = []


## What a roll between 0 and 1 makes of a hoard.
static func tier_of(roll: float) -> Tier:
	if roll < KINGLY_ODDS:
		return Tier.KINGLY
	return Tier.RICH if roll < KINGLY_ODDS + RICH_ODDS else Tier.PLAIN


static func create(level: Level, at: Vector2, p_hoard := false) -> Chest:
	var chest := Chest.new()
	chest.hoard = p_hoard
	if p_hoard:
		chest.scale = Vector2.ONE * HOARD_SCALE
	chest._level = level
	level.chests_here += 1
	chest.ground = at
	chest.position = Iso.to_screen(at)
	chest._light.material = Iso.glow()
	chest._light.draw.connect(chest._draw_light)
	chest.add_child(chest._light)
	chest.material = Paper.card()
	if Paper.on:
		# Cut from paper: four flat copies of it lie behind it, one to each side, and show as its pale edge.
		for way: Vector2 in Paper.AROUND:
			var copy := Node2D.new()
			copy.position = way * Paper.DRAWN_EDGE / chest.scale.x
			copy.show_behind_parent = true
			copy.material = Paper.flat()
			copy.draw.connect(chest._paint.bind(copy))
			chest.add_child(copy)
			chest._edges.append(copy)
	return chest


func _ready() -> void:
	# From its place, so the map's own dice are left alone. Hashed, since places on the grid
	# are all multiples of the same number.
	_angle = ANGLES[absi(hash(Vector2i(ground))) % ANGLES.size()]
	var key := _angle + (10.0 if hoard else 0.0)
	if not _built.has(key):
		_built[key] = Slices.build(Vector3i(SIZE.x, SIZE.y, BODY + LID_INSETS.size()), BLOCK, _angle, _golden_block if hoard else _block)
	_slices = _built[key]


func _process(delta: float) -> void:
	if not opened:
		if hoard or wants_blood:
			_light.queue_redraw()
		if _level.player.is_dead() or ground.distance_to(_level.player.ground) > REACH:
			_refused = false
			return
		if wants_blood and not _pay():
			return
		opened = true
		_level.chests_opened += 1
		Sound.play(&"rattle")
	_age += delta
	if not _burst and _age >= RATTLE:
		_burst_open()
	queue_redraw()
	for copy: Node2D in _edges:
		copy.queue_redraw()
	_light.queue_redraw()
	if _age > RATTLE + LIGHT_TIME:
		set_process(false)


## Hel drinks, but never his last breath: who has too little keeps it, and her chest stays shut.
func _pay() -> bool:
	var player := _level.player
	var price := player.max_health() * Bare.shrine_price / 100.0
	if player.health <= price + 1.0:
		if not _refused:
			_level.message.emit("Hel wants %d health. You have too little." % ceili(price), BLOOD.lightened(0.3))
		_refused = true
		return false
	player.health -= price
	_level.message.emit("Hel drinks %d health" % roundi(price), BLOOD.lightened(0.3))
	_level.add_effect(Burst.create(ground, 110.0, BLOOD))
	Sound.play(&"shrine")
	return true


func _draw() -> void:
	_paint(self)


## The chest as it is now, on itself or on one of the copies that are its paper edge.
func _paint(on: CanvasItem) -> void:
	on.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	on.draw_circle(Vector2.ZERO, 32.0, Color(0, 0, 0, 0.35))
	var shake := 0.0 if _burst else sin(_age * 75.0) * _age / RATTLE
	var at := Vector2(shake * 3.0, 0)
	var angle := _angle + shake * 0.06
	if _burst:
		# The lid is thrown up, spins, and lands on the floor behind.
		var flown := minf(1.0, (_age - RATTLE) / LID_TIME)
		var behind := Iso.to_screen(Vector2(0, -SIZE.y * BLOCK * 1.15 * flown).rotated(_angle))
		var height := lerpf(BODY * _slices.lift, 0.0, flown) + sin(flown * PI) * 34.0
		_slices.draw_on(on, behind - Vector2(0, height), _angle + flown * TAU, BODY, LID_INSETS.size())
	_slices.draw_on(on, at, angle, 0, BODY)
	if not _burst:
		_slices.draw_on(on, at - Vector2(0, BODY * _slices.lift + absf(shake) * 4.0), angle, BODY, LID_INSETS.size())


## Leaks out under the lid while it rattles, then shoots up.
func _draw_light() -> void:
	if not opened:
		if hoard or wants_blood:
			var shine := BLOOD if wants_blood else GOLD
			# It shines before it is touched, so it is known from afar for what it is.
			var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 400.0)
			_light.draw_polygon([Vector2(-9, -26), Vector2(9, -26), Vector2(16, -120), Vector2(-16, -120)],
				[Color(shine, 0.22 * pulse), Color(shine, 0.22 * pulse), Color(shine, 0.0), Color(shine, 0.0)])
		if wants_blood:
			# A ring of blood on the floor: he sees where the price begins.
			_light.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
			_light.draw_arc(Vector2.ZERO, REACH, 0.0, TAU, 40, Color(BLOOD, 0.8), 3.0)
			_light.draw_set_transform(Vector2.ZERO)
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
	# Every chest offers three and he takes one. Only the map's hoard can be rich or a king's.
	_level.open_hoard(ground, forced_tier if hoard else int(Tier.PLAIN), hoard)
	_level.add_effect(Burst.create(ground, 70.0, GOLD))
	_level.add_effect(Shards.create(ground, 22, BITS, Vector2.ZERO, 34.0))


static func _golden_block(x: int, y: int, slice: int) -> Color:
	var color := _block(x, y, slice)
	if color.is_equal_approx(WOOD):
		return HOARD_WOOD
	if color.is_equal_approx(WOOD.darkened(0.25)):
		return HOARD_WOOD.darkened(0.2)
	return HOARD_METAL if color.is_equal_approx(METAL) else color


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
