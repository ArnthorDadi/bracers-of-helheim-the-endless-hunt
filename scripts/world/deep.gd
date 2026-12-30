class_name Deep
extends CanvasLayer
## What the rooms of a map lie on: dark paint in slow whirls, and pairs of eyes in it that watch the hunter: the gods, who
## look on. The one with a patch is Odin. All of it is part of the map and lies still under the rooms.
## Behind everything, and only looks.

const PAINT: Shader = preload("res://shaders/deep.gdshader")
const EYES: Shader = preload("res://shaders/deep_eyes.gdshader")
## Pixels of the map to one block of the paint, as in its shader. It is drawn small and laid out large, which costs next
## to nothing however large the window is.
const BLOCK := 4.0
## As many pairs at once as the shader draws.
const MOST := 8
## A pair is never further from a floor than this, in blocks, or nobody would see it. And how far pairs are from each other.
const NEAR := 3.2
const APART := 2.3
## The dark there is at least between a pair and the rooms, in pixels of the screen.
const SPACE := 20.0
## How far a pair reaches from its middle, in sizes of its own, up to its far corner and down: as shaders/deep_eyes.gdshader
## draws it. And Odin's, with the band of his patch.
const PAIR := Rect2(-2.5, -0.65, 5.0, 1.3)
const PATCHED := Rect2(-3.1, -1.5, 6.2, 2.6)
## At most this share of the pairs on a map are Odin.
const ODIN := 0.1
## They look him in the chest, this far above his feet.
const CHEST := 40.0
const SMALLEST := 11.0
const BIGGEST := 21.0
## How much more of it there is than the view shows: for a view that has moved back, and blocks to each side for one
## that moves on.
const WIDER := 1.15
const SPARE := 20
## The two paints and the dark between them, by place.
const COLORS: Dictionary[Biome.Kind, Array] = {
	Biome.Kind.BARROW: [Color(0.27, 0.08, 0.42), Color(0.03, 0.34, 0.31), Color(0.03, 0.025, 0.07)],
	Biome.Kind.FORGE: [Color(0.42, 0.06, 0.1), Color(0.44, 0.2, 0.03), Color(0.06, 0.015, 0.03)],
	Biome.Kind.ICE: [Color(0.06, 0.17, 0.46), Color(0.3, 0.1, 0.42), Color(0.02, 0.025, 0.08)],
}

var level: Level
## Each pair on this map: [place on the ground, how big, its own time, whether it is Odin].
var pairs: Array[Array] = []
var _of: DungeonMap
var _time := 0.0
var _sheet := ColorRect.new()
var _look := ShaderMaterial.new()
var _small := SubViewport.new()
var _small_sheet := ColorRect.new()
var _small_look := ShaderMaterial.new()


static func create(p_level: Level) -> Deep:
	var deep := Deep.new()
	deep.level = p_level
	deep.layer = -10
	# It moves with the view exactly as the floor does.
	deep.follow_viewport_enabled = true
	return deep


func _ready() -> void:
	# The eyes open and blink over a stopped fight too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_small_look.shader = PAINT
	_small_sheet.material = _small_look
	_small.add_child(_small_sheet)
	_small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_small)
	_look.shader = EYES
	_look.set_shader_parameter(&"paint", _small.get_texture())
	_sheet.material = _look
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)


## Finds the pairs of a map their places, in the rock beside its rooms. By the map's own seed, and only looks.
func _place(map: DungeonMap) -> void:
	_of = map
	pairs.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = level.map_seed_used * 19 + 83
	var spots := _know_rock(map)
	while not spots.is_empty():
		var at := dice.randi() % spots.size()
		var spot := spots[at]
		spots[at] = spots[-1]
		spots.pop_back()
		var big := dice.randf_range(SMALLEST, BIGGEST)
		var own_time := dice.randf() * 60.0
		# Anywhere in the block will do, and a small pair where a big one has no room.
		for tried: int in 8:
			var cell := Vector2(spot * DungeonMap.BLOCK) + Vector2(tried % 2, tried / 2 % 2)
			var size := big if tried < 4 else SMALLEST
			var ground := DungeonMap.to_ground(cell)
			if _is_clear(ground, size, PAIR) and not pairs.any(func(pair: Array) -> bool: return (pair[0] as Vector2).distance_to(ground) < APART * DungeonMap.BLOCK * DungeonMap.SIDE):
				pairs.append([ground, size, own_time, false])
				break
	# The places came in no order, so the first with room for the band are as good as any.
	var left := floori(pairs.size() * ODIN)
	for pair: Array in pairs:
		if left > 0 and _is_clear(pair[0], pair[1], PATCHED):
			pair[3] = true
			left -= 1


## The cells that something of the rooms is drawn over: floors, the walls around them, and what a wall hides behind it,
## for it stands up to the height of two cells on the screen.
var _drawn := {}


## Returns the blocks of rock that lie near a floor.
func _know_rock(map: DungeonMap) -> Array[Vector2i]:
	_drawn.clear()
	# What one cell of floor covers, itself and its walls and their height, and what is near one block of it.
	var covers := {}
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			for up: int in 3:
				covers[Vector2i(x - up, y - up)] = true
	var beside: Array[Vector2i] = []
	for x: int in range(-ceili(NEAR), ceili(NEAR) + 1):
		for y: int in range(-ceili(NEAR), ceili(NEAR) + 1):
			if Vector2(x, y).length() <= NEAR:
				beside.append(Vector2i(x, y))
	var near := {}
	for x: int in DungeonMap.BLOCKS:
		for y: int in DungeonMap.BLOCKS:
			# A block is floor or rock as a whole.
			var block := Vector2i(x, y)
			if not map.is_floor(block * DungeonMap.BLOCK):
				continue
			for by: Vector2i in beside:
				near[block + by] = true
			for part: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				for by: Vector2i in covers:
					_drawn[block * DungeonMap.BLOCK + part + by] = true
	var spots: Array[Vector2i] = []
	for block: Vector2i in near:
		if not map.is_floor(block * DungeonMap.BLOCK):
			spots.append(block)
	return spots


## Whether a pair of this size and shape stands here with SPACE around it.
func _is_clear(ground: Vector2, big: float, shape: Rect2) -> bool:
	var box := Rect2(shape.position * big, shape.size * big).grow(SPACE)
	box.position += Iso.to_screen(ground)
	# Close enough together that no corner of a cell fits between them.
	var steps := Vector2i((box.size / Vector2(16.0, 9.0)).ceil())
	for x: int in steps.x + 1:
		for y: int in steps.y + 1:
			if _drawn.has(DungeonMap.to_cell(Iso.to_ground(box.position + box.size * Vector2(x, y) / Vector2(steps)))):
				return false
	return true


## How far open a pair is at its own time: a while open with a blink now and then, and a while gone.
static func lids(age: float) -> float:
	var blink := absf(fposmod(fposmod(age, 14.0), 3.7) - 3.0)
	return there(age) * clampf(blink * 9.0, 0.0, 1.0)


## How far a pair has come out of the dark at its own time. A patch does not blink with the eye beside it.
static func there(age: float) -> float:
	var round := fposmod(age, 14.0)
	return clampf(minf(round, 11.0 - round) * 3.0, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	if level.map != null and level.map != _of:
		_place(level.map)
	var shown := PackedVector4Array()
	var patches := PackedFloat32Array()
	var view := get_viewport()
	var to_map := view.canvas_transform.affine_inverse()
	_lay_under(view.get_visible_rect().size, to_map)
	var frame := (to_map * Rect2(Vector2.ZERO, view.get_visible_rect().size)).grow(60.0)
	for pair: Array in pairs:
		var at := Iso.to_screen(pair[0])
		if frame.has_point(at) and shown.size() < MOST:
			shown.append(Vector4(at.x, at.y, pair[1], lids(_time + float(pair[2]))))
			patches.append(there(_time + float(pair[2])) if pair[3] else 0.0)
	shown.resize(MOST)
	patches.resize(MOST)
	_look.set_shader_parameter(&"eyes", shown)
	_look.set_shader_parameter(&"patches", patches)
	_look.set_shader_parameter(&"hunter", level.player.position - Vector2(0, CHEST))
	_small_look.set_shader_parameter(&"pace", Settings.screen_effects)
	if level.biome != null:
		var colors: Array = COLORS.get(level.biome.kind, COLORS[Biome.Kind.BARROW])
		for look: ShaderMaterial in [_look, _small_look]:
			look.set_shader_parameter(&"low", colors[0])
			look.set_shader_parameter(&"high", colors[1])
		_small_look.set_shader_parameter(&"dark", colors[2])


## Lays the sheet under what the view shows. It moves in whole blocks and draws what lies at that place of the map, so
## the paint itself never moves.
func _lay_under(seen: Vector2, to_map: Transform2D) -> void:
	var half := Vector2i((seen * WIDER / BLOCK / 2.0).ceil()) + Vector2i.ONE * SPARE
	var blocks := half * 2
	if _small.size != blocks:
		_small.size = blocks
		_small_sheet.size = blocks
		_small_look.set_shader_parameter(&"blocks", Vector2(blocks))
		_sheet.size = Vector2(blocks) * BLOCK
	_sheet.position = ((to_map * (seen / 2.0) / BLOCK).floor() - Vector2(half)) * BLOCK
	_small_look.set_shader_parameter(&"begins", _sheet.position)
	_look.set_shader_parameter(&"begins", _sheet.position)
