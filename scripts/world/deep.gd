class_name Deep
extends CanvasLayer
## The dark around the rooms of a map: it turns slowly in itself, and a few pairs of eyes in it watch the pointer.
## Behind everything, and only looks.

const SHADER: Shader = preload("res://shaders/deep.gdshader")
## It lies deeper than the floor, so it slides less than the floor does as he walks.
const SLIDE := 0.45
## As many pairs at once as the shader draws.
const MOST := 8
## A pair keeps this far from every floor, in blocks, so no wall stands over it, and is never further from one than this,
## or nobody would see it. And how far pairs are from each other.
const CLEAR := 1.4
const NEAR := 3.2
const APART := 2.3
const SMALLEST := 11.0
const BIGGEST := 21.0
## The two colours it turns between, by place.
const COLORS: Dictionary[Biome.Kind, Array] = {
	Biome.Kind.BARROW: [Color(0.13, 0.04, 0.24), Color(0.02, 0.2, 0.19)],
	Biome.Kind.FORGE: [Color(0.24, 0.03, 0.12), Color(0.24, 0.11, 0.02)],
	Biome.Kind.ICE: [Color(0.03, 0.09, 0.27), Color(0.17, 0.05, 0.25)],
}

var level: Level
## Each pair on this map: [place on the ground, how big, its own time].
var pairs: Array[Array] = []
var _of: DungeonMap
var _time := 0.0
var _sheet := ColorRect.new()
var _look := ShaderMaterial.new()


static func create(p_level: Level) -> Deep:
	var deep := Deep.new()
	deep.level = p_level
	deep.layer = -10
	return deep


func _ready() -> void:
	# The eyes watch the pointer over a stopped fight too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_look.shader = SHADER
	_sheet.material = _look
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	var frame := Rect2(Vector2.ZERO, _sheet.size).grow(60.0)
	for pair: Array in pairs:
		var at := level.get_global_transform_with_canvas() * Iso.to_screen(pair[0])
		if frame.has_point(at) and shown.size() < MOST:
			shown.append(Vector4(at.x, at.y, pair[1], lids(_time + float(pair[2]))))
	shown.resize(MOST)
	_look.set_shader_parameter(&"eyes", shown)
	var view := get_viewport()
	var camera := view.get_camera_2d()
	_look.set_shader_parameter(&"screen", _sheet.size)
	_look.set_shader_parameter(&"pointer", view.get_mouse_position())
	if camera != null:
		_look.set_shader_parameter(&"slid", camera.get_screen_center_position() * SLIDE)
	_look.set_shader_parameter(&"pace", Settings.screen_effects)
	if level.biome != null:
		var colors: Array = COLORS.get(level.biome.kind, COLORS[Biome.Kind.BARROW])
		_look.set_shader_parameter(&"low", colors[0])
		_look.set_shader_parameter(&"high", colors[1])
