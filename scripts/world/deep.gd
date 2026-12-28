class_name Deep
extends CanvasLayer
## What the rooms of a map lie on: dark paint in slow whirls, and pairs of eyes in it that watch the pointer. All of it is
## part of the map and lies still under the rooms.
## Behind everything, and only looks.

const PAINT: Shader = preload("res://shaders/deep.gdshader")
const EYES: Shader = preload("res://shaders/deep_eyes.gdshader")
## Pixels of the map to one block of the paint, as in its shader. It is drawn small and laid out large, which costs next
## to nothing however large the window is.
const BLOCK := 4.0
## As many pairs at once as the shader draws.
const MOST := 8
## A pair keeps this far from every floor, in blocks, so no wall stands over it, and is never further from one than this,
## or nobody would see it. And how far pairs are from each other.
const CLEAR := 1.4
const NEAR := 3.2
const APART := 2.3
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
## Each pair on this map: [place on the ground, how big, its own time].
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
	# The eyes watch the pointer over a stopped fight too.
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
	if level.is_home:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = level.map_seed_used * 19 + 83
	var spots: Array[Vector2i] = []
	for x: int in range(-2, DungeonMap.BLOCKS + 2):
		for y: int in range(-2, DungeonMap.BLOCKS + 2):
			spots.append(Vector2i(x, y))
	while not spots.is_empty():
		var at := dice.randi() % spots.size()
		var spot := spots[at]
		spots[at] = spots[-1]
		spots.pop_back()
		if pairs.any(func(pair: Array) -> bool: return (pair[0] as Vector2).distance_to(Vector2(spot)) < APART):
			continue
		var gap := _gap(map, spot)
		if gap >= CLEAR and gap <= NEAR:
			pairs.append([Vector2(spot), dice.randf_range(SMALLEST, BIGGEST), dice.randf() * 60.0])
	for pair: Array in pairs:
		pair[0] = DungeonMap.to_ground((pair[0] as Vector2) * DungeonMap.BLOCK)


## Blocks from here to the nearest floor. INF beyond NEAR.
func _gap(map: DungeonMap, spot: Vector2i) -> float:
	var best := INF
	var reach := ceili(NEAR)
	for x: int in range(-reach, reach + 1):
		for y: int in range(-reach, reach + 1):
			var away := Vector2(x, y).length()
			if away < best and map.is_floor((spot + Vector2i(x, y)) * DungeonMap.BLOCK):
				best = away
	return best


## How far open a pair is at its own time: a while open with a blink now and then, and a while gone.
static func lids(age: float) -> float:
	var round := fposmod(age, 14.0)
	if round > 11.0:
		return 0.0
	var blink := absf(fposmod(round, 3.7) - 3.0)
	return minf(1.0, minf(round, 11.0 - round) * 3.0) * clampf(blink * 9.0, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	if level.map != null and level.map != _of:
		_place(level.map)
	var shown := PackedVector4Array()
	var view := get_viewport()
	var to_map := view.canvas_transform.affine_inverse()
	_lay_under(view.get_visible_rect().size, to_map)
	var frame := (to_map * Rect2(Vector2.ZERO, view.get_visible_rect().size)).grow(60.0)
	for pair: Array in pairs:
		var at := Iso.to_screen(pair[0])
		if frame.has_point(at) and shown.size() < MOST:
			shown.append(Vector4(at.x, at.y, pair[1], lids(_time + float(pair[2]))))
	shown.resize(MOST)
	_look.set_shader_parameter(&"eyes", shown)
	_look.set_shader_parameter(&"pointer", to_map * view.get_mouse_position())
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
