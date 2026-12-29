class_name GatePicture
extends Control
## The gate of Helheim as a stack of cut paper: the sky at the bottom, then mountains, walls, the light behind the
## doors, the gate, the dead beside the causeway and, on top, what is nearest the eye. Every sheet has a pale cut
## edge and throws a shadow on the one under it. The nearer a sheet, the more it slides with the pointer and the more
## it grows when he goes in, which is what makes the flat pieces deep.
##
## TitleGate owns the clockwork and writes the numbers here. It lays `front` over him.

const SHEET: Shader = preload("res://shaders/paper_sheet.gdshader")
## Everything is drawn for a picture this tall, x from its middle.
const TALL := 720.0
## Past the edge of the widest screen, with room to slide.
const WIDE := 1150.0
const FLOOR := 490.0
## The doorway: half its width, the top of its point, and how far down the point's sides come.
const HALF := 160.0
const TOP := 172.0
const POINT := 108.0
## A mark for every stage of a hunt, up each side of the doorway.
const MARKS := 9
const BOWL := Vector2(324.0, 402.0)
## How far the top sheet slides for a pointer at the screen's edge.
const SLIDE := 34.0
## The sheet he stands on.
const STAND := 0.85
const DROP := Vector2(5.0, 7.0)

const NIGHT := Color(0.055, 0.1, 0.21)
const MOON := Color(0.86, 0.9, 0.84)
const NORTH := Color(0.1, 0.42, 0.4)
const CLOUD := Color(0.13, 0.2, 0.34)
const FAR_ROCK := Color(0.22, 0.36, 0.5)
const NEAR_ROCK := Color(0.13, 0.23, 0.36)
const SNOW := Color(0.8, 0.9, 0.95)
const WALL := Color(0.17, 0.23, 0.33)
const GATEHOUSE := Color(0.2, 0.28, 0.38)
const STONE := Color(0.32, 0.42, 0.52)
const WOOD := Color(0.27, 0.19, 0.18)
const IRON := Color(0.16, 0.2, 0.26)
const CLOTH := Color(0.62, 0.11, 0.13)
const BONE := Color(0.8, 0.78, 0.66)
const ROAD := Color(0.23, 0.33, 0.42)
const DEEP := Color(0.02, 0.04, 0.075)
const DEAD := Color(0.075, 0.14, 0.2)
const MIST := Color(0.12, 0.26, 0.33)
const NEAREST := Color(0.022, 0.034, 0.06)
const COLD := Color(0.45, 0.93, 1.0)
const FIRE: Array[Color] = [Color(0.86, 0.25, 0.1), Color(1.0, 0.56, 0.16), Color(1.0, 0.88, 0.45)]
## The light behind the doors, from the innermost sheet out.
const LIGHT: Array[Color] = [Color(0.95, 1.0, 1.0), Color(0.62, 0.95, 0.98), Color(0.3, 0.74, 0.84), Color(0.12, 0.46, 0.58)]

## How far the doors stand open, how far the shade has risen, the marks lit on demand, the fires: all 0 to 1.
var open := 0.0
var shade := 0.0
var marks := 0.0
var fires := 0.0
## How many marks stay lit.
var depth := 0
var flash := 0.0
## In heights of the picture from its middle.
var bolt_x := 0.35
var pointer := Vector2.ZERO
var watchers := 0.0
## Where the pointer has pulled the sheets, -0.5 to 0.5 each way.
var drift := Vector2.ZERO
var zoom := 1.0
var shake := Vector2.ZERO
var age := 0.0

## The sheets over him.
var front := Control.new()

var _sheets: Array[Sheet] = []
var _paper := ShaderMaterial.new()
var _light := ShaderMaterial.new()
var _dice := RandomNumberGenerator.new()
var _doors: Array[Node2D] = []
var _shade: Cut
var _shade_eyes: Cut
var _bolt: Cut
var _marks: Cut
var _path: Node2D
var _flames: Array[Node2D] = []
var _eyes: Array[Node2D] = []
var _clouds: Array[Node2D] = []
var _banners: Array[Node2D] = []
var _pillars: Array[Node2D] = []
var _snow: Array[Node2D] = []
var _beat := -1
var _marks_drawn := Vector2(-1.0, -1.0)
var _path_drawn := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice.seed = 11
	var grey: PackedByteArray = []
	for i: int in 128 * 128:
		grey.append(_dice.randi() % 256)
	var specks := ImageTexture.create_from_image(Image.create_from_data(128, 128, false, Image.FORMAT_L8, grey))
	for paint: ShaderMaterial in [_paper, _light]:
		paint.shader = SHEET
		paint.set_shader_parameter(&"specks", specks)
	_light.set_shader_parameter(&"lit", 0.0)
	_sky()
	_mountains()
	_wall()
	_behind_the_doors()
	_gatehouse()
	_terrace()
	_the_dead()
	_causeway()
	_nearest()


## Where a spot of the picture lies on the screen, on a sheet so near. `at` is in heights, x from the middle.
func spot(at: Vector2, near: float) -> Vector2:
	var middle := Vector2(size.x / 2.0, size.y / 2.0)
	return middle + (at * size.y - Vector2(0.0, size.y / 2.0)) * grown(near) + _slid(near)


## How much a sheet so near has grown by the picture's leaning in.
func grown(near: float) -> float:
	return 1.0 + (zoom - 1.0) * lerpf(0.5, 1.7, near)


func _slid(near: float) -> Vector2:
	return (Vector2(-drift.x, -drift.y * 0.5) * 2.0 * SLIDE * near + shake * (0.4 + near)) * size.y / TALL


func _process(_delta: float) -> void:
	var fit := size.y / TALL
	for i: int in _sheets.size():
		var sheet := _sheets[i]
		sheet.position = spot(Vector2.ZERO, sheet.near)
		sheet.scale = Vector2.ONE * fit * grown(sheet.near)
		# They are laid down one after another as the picture opens, the farthest first.
		if Settings.screen_effects > 0.0 and sheet.near > 0.1:
			var laid := clampf((age - sheet.turn * 0.55) / 0.45, 0.0, 1.0)
			sheet.position.y += pow(1.0 - laid, 3.0) * size.y * 0.8
	var glow := 0.25 + 0.75 * open
	for paint: ShaderMaterial in [_paper, _light]:
		paint.set_shader_parameter(&"middle", global_position + Vector2(size.x / 2.0, 0.0))
		paint.set_shader_parameter(&"tall", size.y)
	_paper.set_shader_parameter(&"glow", glow)
	_paper.set_shader_parameter(&"fires", fires)
	_paper.set_shader_parameter(&"flash", flash)
	for door: Node2D in _doors:
		door.scale.x = signf(door.position.x) * -(0.985 - 0.76 * open)
	_shade.position.y = FLOOR - 70.0 + 250.0 * (1.0 - shade) + sin(age * 1.1) * 3.0
	_shade.visible = shade > 0.0
	# Its eyes follow the pointer, and now and then it blinks.
	_shade_eyes.position = ((pointer * TALL - _shade.position) * 0.03).clamp(Vector2(-6, -3), Vector2(6, 4))
	_shade_eyes.visible = fmod(age * 0.23, 1.0) < 0.985
	_bolt.position.x = bolt_x * TALL
	_bolt.modulate.a = smoothstep(0.12, 0.3, flash)
	for i: int in _clouds.size():
		_clouds[i].position.x = wrapf(-900.0 + i * 610.0 + age * (5.0 + i * 2.0), -WIDE, WIDE)
	for i: int in _banners.size():
		_banners[i].skew = sin(age * 0.7 + i * 1.7) * 0.025
	for pillar: Node2D in _pillars:
		# With the edges of the screen, however wide it is.
		pillar.position.x = signf(pillar.scale.x) * minf(WIDE - 100.0, size.x / fit / 2.0)
	if Vector2(marks, depth) != _marks_drawn:
		_marks_drawn = Vector2(marks, depth)
		_marks.queue_redraw()
	if absf(open - _path_drawn) > 0.001:
		_path_drawn = open
		_path.queue_redraw()
	# Fire is moved by hand, so many times a second.
	var beat := int(age * 9.0)
	if beat != _beat:
		_beat = beat
		for flame: Node2D in _flames:
			flame.queue_redraw()
	for drawn: Node2D in _eyes + _snow:
		drawn.queue_redraw()


# --- The sheets, from the farthest


func _sky() -> void:
	var sky := _sheet(0.0)
	_flat(sky, [Vector2(-WIDE, -200), Vector2(WIDE, -200), Vector2(WIDE, 900), Vector2(-WIDE, 900)], NIGHT)
	var north := _sheet(0.06)
	for band: int in 3:
		var top: PackedVector2Array = []
		var under: PackedVector2Array = []
		for i: int in 47:
			var x := -WIDE + i * 50.0
			var y := 40.0 + band * 34.0 + sin(x * 0.006 + band * 1.9) * 26.0 + sin(x * 0.017 + band) * 9.0
			top.append(Vector2(x, y))
			under.append(Vector2(x, y + 24.0 + 13.0 * sin(x * 0.009 + band * 2.0)))
		under.reverse()
		top.append_array(under)
		_piece(north, top, NIGHT.lerp(NORTH, 0.75 - band * 0.2), 1.0, 5.0)
	# The moon lies on rings of card, each a little lighter.
	var moon := _sheet(0.09)
	var at := Vector2(468, 126)
	for ring: int in 4:
		_piece(moon, _round(at, 118.0 - ring * 24.0), NIGHT.lerp(MOON, [0.07, 0.13, 0.22, 1.0][ring] as float), 0.0 if ring < 3 else 1.5, 4.0)
	for crater: Vector3 in [Vector3(-14, -10, 10), Vector3(14, 12, 7), Vector3(10, -18, 5), Vector3(-10, 18, 4)]:
		_flat(moon, _round(at + Vector2(crater.x, crater.y), crater.z), MOON.darkened(0.16))
	_bolt = Cut.new()
	_bolt.material = _light
	north.add_child(_bolt)
	_piece(_bolt, [Vector2(-6, -40), Vector2(12, -40), Vector2(-4, 38), Vector2(15, 34), Vector2(-9, 112), Vector2(12, 107), Vector2(-20, 236), Vector2(-9, 132), Vector2(-28, 137), Vector2(-14, 58), Vector2(-30, 62)], SNOW, 2.0, 5.0)
	var clouds := _sheet(0.12)
	for i: int in 3:
		var cloud := Cut.new()
		cloud.use_parent_material = true
		clouds.add_child(cloud)
		_piece(cloud, _cloud(250.0 + i * 50.0, 44.0), CLOUD.lightened(i * 0.04), 1.5, 6.0)
		cloud.position.y = 92.0 + i * 38.0
		_clouds.append(cloud)


func _mountains() -> void:
	for range_: int in 2:
		var sheet := _sheet(0.18 + range_ * 0.1)
		var ridge: PackedVector2Array = []
		var caps: Array[PackedVector2Array] = []
		var x := -WIDE
		while x < WIDE:
			var wide := _dice.randf_range(150.0, 240.0) * (1.0 - range_ * 0.2)
			# They climb away from the middle, where the name is.
			var away := smoothstep(120.0, 620.0, absf(x + wide * 0.5))
			var foot := 262.0 + range_ * 28.0
			var peak := Vector2(x + wide * _dice.randf_range(0.4, 0.6), foot - (70.0 + 105.0 * away) * _dice.randf_range(0.8, 1.05) * (1.0 - range_ * 0.22))
			var left := Vector2(x, foot)
			var right := Vector2(x + wide, foot)
			ridge.append_array([left, left.lerp(peak, 0.55) + Vector2(5, 7), peak, peak.lerp(right, 0.4) + Vector2(4, -6)])
			var cap: PackedVector2Array = [peak, peak.lerp(right, 0.4) + Vector2(2, -4), peak.lerp(right, 0.3) + Vector2(-16, 6),
				peak + Vector2(3, 27), peak + Vector2(-7, 44), peak.lerp(left, 0.3) + Vector2(7, 2), peak.lerp(left, 0.36) + Vector2(3, 4)]
			caps.append(cap)
			x += wide
		ridge.append_array([Vector2(WIDE, 300), Vector2(WIDE, 620), Vector2(-WIDE, 620)])
		_piece(sheet, ridge, [FAR_ROCK, NEAR_ROCK][range_] as Color, 1.8, 9.0)
		for cap: PackedVector2Array in caps:
			_flat(sheet, cap, SNOW.darkened(0.12 + 0.12 * range_))
	_snow_on(_sheet(0.36), 34, 1.8)


func _wall() -> void:
	var sheet := _sheet(0.44)
	var top := 236.0
	_piece(sheet, _battlement(-WIDE, WIDE, top, 20.0, 62.0, 560.0), WALL, 2.0, 12.0)
	_bricks(sheet, Rect2(-WIDE, top + 26.0, WIDE * 2.0, 250.0), Vector2(74, 33), WALL)
	_snowcaps(sheet, -WIDE, WIDE, top, 62.0)
	# Torn banners, the horned head of the hunt on each.
	for at: float in [-735.0, -420.0, 420.0, 735.0]:
		var banner := Cut.new()
		banner.use_parent_material = true
		banner.position = Vector2(at, top + 34.0)
		sheet.add_child(banner)
		var long := 158.0 if absf(at) < 500.0 else 130.0
		var cloth: PackedVector2Array = [Vector2(-31, 0), Vector2(31, 0), Vector2(30, long * 0.5), Vector2(32, long - 26), Vector2(20, long - 14), Vector2(13, long - 24),
			Vector2(2, long), Vector2(-9, long - 17), Vector2(-17, long - 6), Vector2(-31, long - 30)]
		_piece(banner, cloth, CLOTH, 2.0, 8.0)
		_flat(banner, [Vector2(-31, 0), Vector2(-24, 0), Vector2(-24, long - 24), Vector2(-31, long - 30)], CLOTH.darkened(0.3))
		_flat(banner, [Vector2(24, 0), Vector2(31, 0), Vector2(31, long - 26), Vector2(24, long - 19)], CLOTH.darkened(0.3))
		_piece(banner, _moved(_horned(0.32, 34.0), Vector2(0, 58)), BONE, 0.0, 3.0)
		_piece(banner, _box(Rect2(-38, -5, 76, 8)), IRON.lightened(0.15), 1.2, 4.0)
		_banners.append(banner)


## The light, as a tunnel of sheets with a doorway cut in each, the farthest the smallest and the brightest.
func _behind_the_doors() -> void:
	var far := _sheet(0.3, _light)
	far.turn = 0.6
	_flat(far, _doorway(208.0, 150.0, 112.0, 540.0), LIGHT[0])
	for i: int in 3:
		var ring := _sheet(0.35 + i * 0.05, _light)
		ring.turn = 0.6
		if i == 1:
			_the_shade(ring)
		_piece(ring, _with_doorway(72.0 + i * 31.0, 262.0 - i * 28.0, 86.0), LIGHT[i + 1], 1.5, 12.0)
	var leaves := _sheet(0.54)
	leaves.turn = 0.6
	for side: float in [-1.0, 1.0]:
		var door := Cut.new()
		door.use_parent_material = true
		door.position.x = side * (HALF + 8.0)
		leaves.add_child(door)
		_doors.append(door)
		_leaf(door)


## One leaf of the door, hung at its left edge. The other is this one turned round.
func _leaf(door: Cut) -> void:
	var wide := HALF + 8.0
	var high := func(x: float) -> float: return TOP - 8.0 + POINT * pow(1.0 - x / wide, 2.0)
	var shape: PackedVector2Array = []
	for i: int in 9:
		var x := wide * i / 8.0
		shape.append(Vector2(x, high.call(x)))
	shape.append_array([Vector2(wide, FLOOR + 10.0), Vector2(0, FLOOR + 10.0)])
	_piece(door, shape, WOOD.darkened(0.45), 2.5, 10.0)
	for plank: int in 6:
		var from := wide * plank / 6.0 + 2.0
		var to := wide * (plank + 1) / 6.0 - 2.0
		_flat(door, _cut([Vector2(from, high.call(from) + 5.0), Vector2(to, high.call(to) + 5.0), Vector2(to, FLOOR + 8.0), Vector2(from, FLOOR + 8.0)], 1.0), WOOD.lightened(_dice.randf_range(0.0, 0.12)))
	for y: float in [300.0, 382.0, 462.0]:
		_piece(door, _cut([Vector2(0, y - 9), Vector2(wide - 14.0, y - 9), Vector2(wide - 2.0, y), Vector2(wide - 14.0, y + 9), Vector2(0, y + 9)], 0.8), IRON, 1.2, 4.0)
		for stud: int in 5:
			_flat(door, _round(Vector2(18.0 + stud * 30.0, y), 3.2), STONE)
	# A ring to pull it by.
	_piece(door, _round(Vector2(wide - 26.0, 344.0), 11.0), IRON.lightened(0.2), 1.2, 4.0)
	_flat(door, _round(Vector2(wide - 26.0, 344.0), 6.5), WOOD.darkened(0.3))


## What waits inside: the horned one, only its shape and its eyes.
func _the_shade(sheet: Sheet) -> void:
	_shade = Cut.new()
	_shade.use_parent_material = true
	sheet.add_child(_shade)
	_piece(_shade, _horned(1.2, 300.0), LIGHT[3].darkened(0.78), 2.0, 9.0, true)
	_shade_eyes = Cut.new()
	_shade_eyes.use_parent_material = true
	_shade.add_child(_shade_eyes)
	for side: float in [-1.0, 1.0]:
		_flat(_shade_eyes, [Vector2(side * 5, 5), Vector2(side * 22, -3), Vector2(side * 19, 7), Vector2(side * 9, 10)], LIGHT[0])


func _gatehouse() -> void:
	var sheet := _sheet(0.6)
	var half := 252.0
	var roof := _battlement(-half, half, 146.0, 20.0, 56.0, FLOOR + 40.0)
	# The doorway is cut out of its foot: the outline goes up one side of it and down the other.
	roof.remove_at(roof.size() - 1)
	roof.remove_at(roof.size() - 1)
	roof.append(Vector2(half, FLOOR + 40.0))
	var way := _doorway(HALF, TOP, POINT, FLOOR + 40.0)
	way.reverse()
	roof.append_array(way)
	roof.append(Vector2(-half, FLOOR + 40.0))
	_piece(sheet, roof, GATEHOUSE, 2.2, 16.0, true)
	_bricks(sheet, Rect2(-half + 4.0, 172.0, half * 2.0 - 8.0, 320.0), Vector2(58, 29), GATEHOUSE, 206.0)
	_snowcaps(sheet, -half, half, 146.0, 56.0)
	# Dressed stones round the doorway, each cut by itself and laid on.
	var stones := _sheet(0.66)
	stones.turn = 0.6
	var low := TOP + POINT
	var step := (FLOOR - low) / MARKS
	for side: float in [-1.0, 1.0]:
		for i: int in MARKS:
			var y := FLOOR - (i + 1) * step
			var box := Rect2(minf(side * (HALF - 3.0), side * (HALF + 37.0)), y + 1.0, 40.0, step - 2.0)
			_piece(stones, _cut(_box(box), 1.2), STONE.darkened(_dice.randf_range(0.0, 0.22)), 1.3, 5.0)
		for i: int in 6:
			var from := i / 6.0
			var to := (i + 1) / 6.0
			_piece(stones, _cut([_on_point(side, from, -3.0), _on_point(side, to, -3.0), _on_point(side, to, 36.0), _on_point(side, from, 36.0)], 1.0), STONE.darkened(_dice.randf_range(0.0, 0.22)), 1.3, 5.0)
	_piece(stones, [Vector2(-24, TOP - 45), Vector2(24, TOP - 45), Vector2(15, TOP + 14), Vector2(0, TOP + 22), Vector2(-15, TOP + 14)], STONE.lightened(0.08), 1.8, 8.0)
	_piece(stones, _moved(_horned(0.27, 30.0), Vector2(0, TOP - 14)), IRON, 0.0, 0.0)
	_marks = _drawn(stones, _draw_marks, _light)


## Up one side of the doorway's point, `share` from its foot to its tip, so far out of it.
func _on_point(side: float, share: float, out: float) -> Vector2:
	var x := HALF * (1.0 - share)
	var spot_ := Vector2(x, TOP + POINT * pow(x / HALF, 2.0))
	var steep := 2.0 * POINT * x / (HALF * HALF)
	return (spot_ + Vector2(steep, -1.0).normalized() * out) * Vector2(side, 1.0)


func _draw_marks(on: Cut) -> void:
	var step := (FLOOR - TOP - POINT) / MARKS
	for i: int in MARKS:
		var y := FLOOR - (i + 0.5) * step
		var is_lit := i < depth or marks * MARKS > i
		for side: float in [-1.0, 1.0]:
			var at := Vector2(side * (HALF + 17.0), y)
			var rune: PackedVector2Array = [at + Vector2(-3, -7), at + Vector2(3, -7), at + Vector2(3, -2), at + Vector2(9, 3), at + Vector2(3, 3), at + Vector2(3, 7), at + Vector2(-3, 7)]
			if i % 2 == 1:
				rune = [at + Vector2(0, -8), at + Vector2(7, 0), at + Vector2(0, 8), at + Vector2(-7, 0)]
			if is_lit:
				on.add(_round(at, 6.0), Color(COLD, 0.3), 12.0)
			on.add(rune, COLD.lightened(0.35) if is_lit else IRON.darkened(0.3))


## The strip of ground the gate stands on, and the fire bowls, the only warm things here.
func _terrace() -> void:
	var sheet := _sheet(0.7)
	_piece(sheet, _cut([Vector2(-WIDE, FLOOR - 14), Vector2(-HALF - 40, FLOOR - 10), Vector2(-HALF, FLOOR), Vector2(HALF, FLOOR), Vector2(HALF + 40, FLOOR - 10), Vector2(WIDE, FLOOR - 14), Vector2(WIDE, 640), Vector2(-WIDE, 640)], 1.5), STONE.darkened(0.42), 2.0, 9.0)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(BOWL.x * side, BOWL.y)
		for foot: float in [-1.0, 1.0]:
			_piece(sheet, [at + Vector2(foot * 5, 14), at + Vector2(foot * 12, 14), at + Vector2(foot * 27, 94), at + Vector2(foot * 20, 94)], IRON, 1.2, 6.0)
		var flame := _drawn(sheet, _draw_flame.bind(side), _light)
		flame.position = at + Vector2(0, 4)
		_flames.append(flame)
		_piece(sheet, [at + Vector2(-36, 0), at + Vector2(36, 0), at + Vector2(25, 20), at + Vector2(-25, 20)], IRON.lightened(0.12), 1.6, 6.0)


func _draw_flame(on: Cut, side: float) -> void:
	# A smaller one has no shape left to cut.
	if fires <= 0.3:
		return
	for i: int in 3:
		var small := (1.0 - i * 0.28) * fires
		var lean := sin(_beat * 2.1 + i * 1.3 + side) * 5.0
		var tall := (78.0 + 14.0 * sin(_beat * 3.7 + side * 2.0 + i)) * small
		var shape: PackedVector2Array = [Vector2(-24, 0) * small, Vector2(-27, -20) * small, Vector2(-15 * small + lean * 0.4, -tall * 0.52), Vector2(-9 * small + lean * 0.5, -tall * 0.44),
			Vector2(lean, -tall), Vector2(10 * small + lean * 0.4, -tall * 0.5), Vector2(17 * small + lean * 0.4, -tall * 0.6), Vector2(25, -18) * small, Vector2(22, 0) * small]
		if i == 0:
			on.add(_round(Vector2(0, -30), 14.0), Color(FIRE[1], 0.3), 80.0)
		on.add(_moved(shape, Vector2(2, 3)), Color(0, 0, 0, 0.3), 4.0)
		on.add(shape, FIRE[i])


## The dark on both sides of the causeway, and those who stand in it. Every one of them watches the pointer.
func _the_dead() -> void:
	for row: int in 3:
		var sheet := _sheet(0.74 + row * 0.04)
		var ground := 512.0 + row * 62.0
		var watching: Array[Vector3] = []
		for side: float in [-1.0, 1.0]:
			var x := _road_half(ground) + 34.0 + row * 14.0
			var kind := row
			while x < 1000.0:
				var big := (0.62 + row * 0.2) * _dice.randf_range(0.88, 1.14)
				var at := Vector2(side * x, ground + _dice.randf_range(-7.0, 7.0))
				_piece(sheet, _moved(_dead_man(kind % 4, big), at), DEAD.lightened(0.05 * (2 - row)), 1.0, 8.0)
				# Those behind the menu's words keep theirs shut.
				if at.x > -290.0 - row * 60.0:
					watching.append(Vector3(at.x, at.y - 1.0 * big, big))
				x += _dice.randf_range(58.0, 78.0) * (0.8 + row * 0.24)
				kind += 1 + _dice.randi() % 2
		var eyes := _drawn(sheet, _draw_eyes.bind(watching, row), _light)
		_eyes.append(eyes)
		var bank: PackedVector2Array = []
		for i: int in 47:
			var x := -WIDE + i * 50.0
			bank.append(Vector2(x, ground + 45.0 + sin(x * 0.021 + row * 2.0) * 9.0 + sin(x * 0.047) * 5.0))
		bank.append_array([Vector2(WIDE, ground + 220.0), Vector2(-WIDE, ground + 220.0)])
		_piece(sheet, bank, MIST.lerp(DEEP, 0.3 + row * 0.3), 1.3, 7.0)


func _draw_eyes(on: Cut, watching: Array[Vector3], row: int) -> void:
	for i: int in watching.size():
		var dead := watching[i]
		# They open one by one, and each blinks in its own time.
		var turn := fposmod(sin(i * 12.9 + row * 78.2) * 437.5, 1.0)
		if turn > watchers or watchers <= 0.0 or fmod(age * (0.11 + turn * 0.08) + turn, 1.0) > 0.95:
			continue
		var middle := Vector2(dead.x, dead.y)
		var big := 4.6 * dead.z
		# Two slits, cut slanting. The whole look of him goes towards the pointer.
		middle += (pointer * TALL - middle).limit_length(60.0) / 60.0 * big * 0.7
		for side: float in [-1.0, 1.0]:
			on.add(_round(middle + Vector2(side * 7.0 * dead.z, 0.0), 2.0), Color(COLD, 0.3), big * 2.4)
			on.add([middle + Vector2(side * 2.6, 2.4) * dead.z, middle + Vector2(side * 11.5, -3.2) * dead.z, middle + Vector2(side * 10.0, 2.2) * dead.z, middle + Vector2(side * 5.5, 4.0) * dead.z], COLD.lightened(0.3))


func _road_half(y: float) -> float:
	return 196.0 + (y - FLOOR) * 1.95


func _causeway() -> void:
	var sheet := _sheet(STAND)
	var end := 800.0
	_piece(sheet, _cut([Vector2(-_road_half(FLOOR), FLOOR), Vector2(_road_half(FLOOR), FLOOR), Vector2(_road_half(end), end), Vector2(-_road_half(end), end)], 2.0), ROAD.darkened(0.5), 2.4, 14.0)
	var rows: Array[float] = [492.0, 507.0, 526.0, 551.0, 584.0, 627.0, 682.0, 752.0]
	for row: int in rows.size() - 1:
		var top := rows[row] + 1.5
		var under := rows[row + 1] - 1.5
		var cells := 5 + row % 2
		for cell: int in cells:
			var from := (float(cell) / cells * 2.0 - 1.0) * 0.965
			var to := (float(cell + 1) / cells * 2.0 - 1.0) * 0.965
			var gap := 1.5 + row * 0.4
			_flat(sheet, _cut([Vector2(from * _road_half(top) + gap, top), Vector2(to * _road_half(top) - gap, top), Vector2(to * _road_half(under) - gap, under), Vector2(from * _road_half(under) + gap, under)], 0.6 + row * 0.35),
				ROAD.lightened(_dice.randf_range(-0.1, 0.1)))
	_path = _drawn(sheet, _draw_path, _light)


## The light from between the doors, lying on the stones as two sheets of thin paper, and his shadow in it.
func _draw_path(on: Node2D) -> void:
	var gap := HALF * (0.03 + 0.76 * open)
	for sheet: int in 2:
		var near := gap * (1.0 - sheet * 0.35)
		var wide := near * 1.5 + 90.0 - sheet * 50.0
		on.draw_polygon([Vector2(-near, FLOOR), Vector2(near, FLOOR), Vector2(wide, 800), Vector2(-wide, 800)],
			[Color(COLD, 0.42), Color(COLD, 0.42), Color(COLD, 0.04), Color(COLD, 0.04)])
	on.draw_polygon([Vector2(-15, 576), Vector2(15, 576), Vector2(74, 760), Vector2(-74, 760)],
		[Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.1)])


## Close to the eye and over him: black pillars at the edges, and old swords in the snow at the foot.
func _nearest() -> void:
	_snow_on(_sheet(1.0, _light, true), 30, 3.2)
	var ground := _sheet(1.25, _paper, true)
	for sword: Vector3 in [Vector3(385, -0.34, 1.05), Vector3(455, 0.2, 1.4), Vector3(520, -0.12, 0.95)]:
		var shape: PackedVector2Array = [Vector2(-7, 70), Vector2(-9, -30), Vector2(-17, -27), Vector2(-22, -33), Vector2(-17, -39), Vector2(-4, -37), Vector2(-4, -58), Vector2(-11, -62), Vector2(-9, -71), Vector2(0, -76),
			Vector2(9, -71), Vector2(11, -62), Vector2(4, -58), Vector2(4, -37), Vector2(17, -39), Vector2(22, -33), Vector2(17, -27), Vector2(9, -30), Vector2(3, 10), Vector2(8, 16), Vector2(7, 70)]
		var turned: PackedVector2Array = []
		for point: Vector2 in shape:
			turned.append(point.rotated(sword.y) * sword.z + Vector2(sword.x, 700))
		_piece(ground, turned, NEAREST.lightened(0.06), 1.8, 9.0)
	var bank: PackedVector2Array = []
	for i: int in 47:
		var x := -WIDE + i * 50.0
		bank.append(Vector2(x, 698.0 - 44.0 * smoothstep(250.0, 640.0, x) - 10.0 * smoothstep(-250.0, -640.0, x) + 24.0 * (1.0 - smoothstep(60.0, 330.0, absf(x))) + sin(x * 0.03) * 5.0))
	bank.append_array([Vector2(WIDE, 900), Vector2(-WIDE, 900)])
	_piece(ground, bank, NEAREST, 2.0, 14.0)
	var edges := _sheet(1.5, _paper, true)
	for side: float in [-1.0, 1.0]:
		var pillar := Cut.new()
		pillar.use_parent_material = true
		pillar.scale.x = side
		edges.add_child(pillar)
		_pillars.append(pillar)
		_piece(pillar, _cut([Vector2(-44, -120), Vector2(-44, 44), Vector2(-26, 58), Vector2(-26, 640), Vector2(-46, 656), Vector2(-46, 860), Vector2(500, 860), Vector2(500, -120)], 1.6), NEAREST, 2.0, 16.0)


# --- Paper


func _sheet(near: float, paint: ShaderMaterial = null, over_him := false) -> Sheet:
	var sheet := Sheet.new()
	sheet.near = near
	sheet.turn = near
	sheet.material = paint if paint != null else _paper
	(front if over_him else self as Control).add_child(sheet)
	_sheets.append(sheet)
	return sheet


## A piece of a sheet that is cut anew each time it is asked to be drawn.
func _drawn(on: Node2D, paint: Callable, with: ShaderMaterial) -> Cut:
	var piece := Cut.new()
	piece.material = with
	piece.paint = paint
	on.add_child(piece)
	return piece


## A piece of cut paper: the shadow it throws, its pale edge and its own colour.
func _piece(on: Cut, shape: PackedVector2Array, color: Color, edge: float, thrown: float, has_thin := false) -> void:
	# Of a big sheet only the rim of what lies under it is painted: the rest is never seen, and it was most of the
	# picture's cost. Not where the sheet has a thin part (`has_thin`): the rim would hang out on its other side.
	var box := Rect2(shape[0], Vector2.ZERO)
	for point: Vector2 in shape:
		box = box.expand(point)
	var is_big := minf(box.size.x, box.size.y) > 150.0 and not has_thin
	if thrown > 0.0:
		on.add(_moved(shape, DROP * thrown / 9.0), Color(0, 0, 0, 0.42), thrown * 0.9, 22.0 if is_big else 0.0)
	if edge > 0.0:
		for pale: PackedVector2Array in Geometry2D.offset_polygon(shape, edge, Geometry2D.JOIN_ROUND):
			on.add(pale, Paper.EDGE.lerp(color, 0.35), Cut.CLEAN, edge * 2.0 + 2.0 if is_big else 0.0)
	on.add(shape, color)


## A piece with neither edge nor shadow: stuck flat on the sheet.
func _flat(on: Cut, shape: PackedVector2Array, color: Color) -> void:
	on.add(shape, color)


## Cut by hand: long edges get corners of their own, and every corner misses its mark a little.
func _cut(shape: PackedVector2Array, miss: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in shape.size():
		var from := shape[i]
		var to := shape[(i + 1) % shape.size()]
		var parts := maxi(1, int(from.distance_to(to) / 70.0))
		for part: int in parts:
			out.append(from.lerp(to, float(part) / parts) + Vector2(_dice.randf_range(-miss, miss), _dice.randf_range(-miss, miss)))
	return out


func _moved(shape: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * shape


func _box(box: Rect2) -> PackedVector2Array:
	return [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]


func _round(at: Vector2, reach: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var corners := clampi(int(reach), 10, 40)
	for i: int in corners:
		out.append(at + Vector2.from_angle(TAU * i / corners) * reach)
	return out


func _cloud(wide: float, high: float) -> PackedVector2Array:
	var out: PackedVector2Array = [Vector2(-wide / 2.0, 0)]
	for i: int in 25:
		var share := i / 24.0
		out.append(Vector2((share - 0.5) * wide * 0.94, -4.0 - high * sin(PI * share) * (0.55 + 0.45 * absf(sin(share * PI * 3.5)))))
	out.append(Vector2(wide / 2.0, 0))
	return out


## The outline of a wall with teeth, left to right along its top and back along its foot.
func _battlement(from: float, to: float, top: float, tooth: float, step: float, foot: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var x := from
	while x < to - 1.0:
		var wide := minf(step * 0.58, to - x)
		out.append_array([Vector2(x, top + _dice.randf_range(-1.5, 1.5)), Vector2(x + wide, top + _dice.randf_range(-1.5, 1.5))])
		if x + step < to:
			out.append_array([Vector2(x + wide, top + tooth), Vector2(x + step, top + tooth)])
		x += step
	out.append_array([Vector2(out[-1].x, foot), Vector2(from, foot)])
	return out


func _snowcaps(on: Cut, from: float, to: float, top: float, step: float) -> void:
	var x := from
	while x < to - 1.0:
		var wide := minf(step * 0.58, to - x)
		_piece(on, [Vector2(x - 2, top - 3), Vector2(x + wide * 0.4, top - 7), Vector2(x + wide + 2, top - 3), Vector2(x + wide + 1, top + 4), Vector2(x + wide * 0.7, top + 2), Vector2(x + wide * 0.45, top + 7), Vector2(x + wide * 0.2, top + 3), Vector2(x - 1, top + 5)], SNOW.darkened(0.18), 0.0, 3.0)
		x += step


## Bricks stuck on a wall, crooked, a few left out. None within `clear` of the middle, where the doorway is.
func _bricks(on: Cut, box: Rect2, brick: Vector2, color: Color, clear := 0.0) -> void:
	for row: int in int(box.size.y / brick.y):
		var x := box.position.x + (brick.x * 0.5 if row % 2 == 1 else 0.0)
		var y := box.position.y + row * brick.y
		while x + brick.x <= box.end.x + 1.0:
			var inner := minf(absf(x), absf(x + brick.x)) if signf(x) == signf(x + brick.x) else 0.0
			var in_way := inner < clear and y + brick.y > TOP - 40.0 + maxf(0.0, POINT * pow(inner / clear, 2.0) if clear > 0.0 else 0.0)
			if not in_way and _dice.randf() > 0.12:
				_flat(on, _cut(_box(Rect2(x + 2, y + 2, brick.x - 4, brick.y - 4)), 1.4), color.lightened(_dice.randf_range(-0.12, 0.13)))
			x += brick.x


## From its left foot over the point to its right foot.
func _doorway(half: float, top: float, point: float, foot: float) -> PackedVector2Array:
	var out: PackedVector2Array = [Vector2(-half, foot)]
	for i: int in 17:
		var x := half * (i / 8.0 - 1.0)
		out.append(Vector2(x, top + point * pow(x / half, 2.0)))
	out.append(Vector2(half, foot))
	return out


## A sheet the shape of the doorway, a little bigger than it, with a smaller doorway cut out.
func _with_doorway(half: float, top: float, point: float) -> PackedVector2Array:
	var out := _doorway(208.0, 150.0, 112.0, 540.0)
	var way := _doorway(half, top, point, 540.0)
	way.reverse()
	out.append_array(way)
	return out


## The horned head, its shoulders going down to `foot`. Drawn by one half.
func _horned(big: float, foot: float) -> PackedVector2Array:
	var half: PackedVector2Array = [Vector2(14, -33), Vector2(23, -26), Vector2(44, -34), Vector2(54, -56), Vector2(55, -98), Vector2(69, -60), Vector2(64, -28), Vector2(48, -10), Vector2(29, -7), Vector2(28, 10), Vector2(18, 34)]
	var out: PackedVector2Array = [Vector2(0, -36) * big]
	for point: Vector2 in half:
		out.append(point * big)
	if foot > 60.0:
		out.append_array([Vector2(17, 48) * big, Vector2(64, 60) * big, Vector2(112, 84) * big, Vector2(126, 130) * big, Vector2(126 * big, foot), Vector2(-126 * big, foot), Vector2(-126, 130) * big, Vector2(-112, 84) * big, Vector2(-64, 60) * big, Vector2(-17, 48) * big])
	else:
		out.append_array([Vector2(8, 40) * big, Vector2(-8, 40) * big])
	for i: int in range(half.size() - 1, -1, -1):
		out.append(half[i] * Vector2(-big, big))
	return out


## One of the dead from the chest up, his eyes at 0. Four kinds: bare skull, helmet, horns, and one with a spear.
func _dead_man(kind: int, big: float) -> PackedVector2Array:
	var head: PackedVector2Array
	match kind:
		1:
			head = [Vector2(-18, 6), Vector2(-19, -8), Vector2(-12, -22), Vector2(0, -33), Vector2(12, -22), Vector2(19, -8), Vector2(18, 6)]
		2:
			head = [Vector2(-16, 4), Vector2(-17, -6), Vector2(-28, -10), Vector2(-34, -34), Vector2(-22, -20), Vector2(-11, -19), Vector2(0, -22), Vector2(11, -19), Vector2(22, -20), Vector2(34, -34), Vector2(28, -10), Vector2(17, -6), Vector2(16, 4)]
		_:
			head = [Vector2(-15, 6), Vector2(-17, -6), Vector2(-11, -18), Vector2(-3, -21), Vector2(6, -20), Vector2(14, -14), Vector2(17, -4), Vector2(15, 6)]
	var out: PackedVector2Array = head.duplicate()
	out.append_array([Vector2(9, 20), Vector2(10, 27), Vector2(30, 32)])
	if kind == 3:
		out.append_array([Vector2(37, 38), Vector2(37, -40), Vector2(32, -42), Vector2(39, -66), Vector2(46, -42), Vector2(41, -40), Vector2(41, 60)])
	else:
		out.append(Vector2(38, 60))
	out.append_array([Vector2(40, 100), Vector2(-40, 100), Vector2(-38, 60), Vector2(-30, 32), Vector2(-10, 27), Vector2(-9, 20)])
	return Transform2D(0.0, Vector2(big, big), 0.0, Vector2.ZERO) * out


## Snow, cut out as well: small crooked squares that turn as they come down on the wind.
func _snow_on(sheet: Sheet, count: int, big: float) -> void:
	var flakes: Array[Vector4] = []
	for i: int in count:
		flakes.append(Vector4(_dice.randf_range(-WIDE, WIDE), _dice.randf_range(0.0, 800.0), _dice.randf_range(0.6, 1.3) * big, _dice.randf() * TAU))
	_snow.append(_drawn(sheet, func(on: Node2D) -> void:
		for flake: Vector4 in flakes:
			var at := Vector2(wrapf(flake.x + age * (14.0 + 9.0 * flake.z) + sin(age * 0.6 + flake.w) * 18.0, -WIDE, WIDE), wrapf(flake.y + age * (26.0 + 14.0 * flake.z), -20.0, 760.0))
			on.draw_set_transform(at, flake.w + age * 0.8, Vector2(1.0, 0.55 + 0.45 * absf(sin(age * 1.4 + flake.w))))
			on.draw_rect(Rect2(-flake.z, -flake.z, flake.z * 2.0, flake.z * 2.0), Color(SNOW, 0.75)), _light))


## Pieces of paper laid on each other, drawn all at once: a picture of thousands of pieces is some fifty draws.
class Cut:
	extends Node2D
	## How far a clean edge fades out, so it is not jagged.
	const CLEAN := 0.7

	## Cuts it anew before each drawing. Without one it stays as it was cut.
	var paint: Callable
	var _points: PackedVector2Array = []
	var _colors: PackedColorArray = []
	var _corners: PackedInt32Array = []

	## Lays a piece on top. It fades out over `soft` past its edge. With a `rim` only so much of it is there, along
	## its edge.
	func add(shape: PackedVector2Array, color: Color, soft := CLEAN, rim := 0.0) -> void:
		var inside: PackedInt32Array = Geometry2D.triangulate_polygon(shape) if rim <= 0.0 else PackedInt32Array([0])
		if inside.is_empty():
			push_warning("a piece of paper that cannot be cut: %s" % shape)
			return
		var first := _points.size()
		var count := shape.size()
		var turn := 0.0
		for i: int in count:
			turn += shape[i].cross(shape[(i + 1) % count])
		var clear := Color(color, 0.0)
		var ways: PackedVector2Array = []
		_points.append_array(shape)
		for i: int in count:
			_colors.append(color)
		if rim <= 0.0:
			for corner: int in inside:
				_corners.append(first + corner)
		for i: int in count:
			var before := (shape[i] - shape[i - 1]).normalized()
			var after := (shape[(i + 1) % count] - shape[i]).normalized()
			var out := (before + after).normalized()
			var way := Vector2(out.y, -out.x) * signf(turn) / maxf(0.5, out.dot(after))
			_points.append(shape[i] + way * soft)
			_colors.append(clear)
			ways.append(way)
			var next := (i + 1) % count
			_corners.append_array([first + i, first + next, first + count + i, first + next, first + count + next, first + count + i])
			if rim > 0.0:
				_corners.append_array([first + i, first + next, first + count * 2 + i, first + next, first + count * 2 + next, first + count * 2 + i])
		if rim > 0.0:
			for i: int in count:
				_points.append(shape[i] - ways[i] * rim)
				_colors.append(color)

	func _draw() -> void:
		if paint.is_valid():
			_points.clear()
			_colors.clear()
			_corners.clear()
			paint.call(self)
		if not _corners.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _corners, _points, _colors)


## One sheet of the stack. `near` is 0 for the farthest and past 1 for those over him.
class Sheet:
	extends Cut
	var near := 0.0
	## When it is laid down, as if it were so near.
	var turn := 0.0
