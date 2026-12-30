class_name FloorTiles
extends Node2D
## A square piece of the floor: what the map's biome lays in the dungeon, planks at home.
## Everything about a cell follows from its place, so it looks the same each time it is drawn.

## Along each side of a piece.
const CELLS := 8
## How a cell is split into stones: corners from 0 to 1.
const SPLITS: Array[Array] = [
	[Rect2(0, 0, 1, 1)],
	[Rect2(0, 0, 1, 1)],
	[Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)],
	[Rect2(0, 0, 1, 0.5), Rect2(0, 0.5, 1, 0.5)],
	[Rect2(0, 0, 0.6, 0.5), Rect2(0.6, 0, 0.4, 0.5), Rect2(0, 0.5, 0.35, 0.5), Rect2(0.35, 0.5, 0.65, 0.5)],
	[Rect2(0, 0, 0.55, 1), Rect2(0.55, 0, 0.45, 0.45), Rect2(0.55, 0.45, 0.45, 0.55)],
]
## Of a cell: the gap between stones, and the lit and shaded edges inside it.
const GAP := 0.024
const EDGE := 0.022
## How far a corner of a stone can lie from where it should: they are cut by hand.
const CROOKED := 0.03
const CRACKED := 0.13
## Ice lies in whole sheets or halves, cracks more often, and is all snow where this much has drifted.
const SHEETS := 4
const ICE_CRACKED := 0.3
const SNOWED_IN := 0.42
## A cell is asked this many times each way where the snow lies.
const DRIFT := 4
## Where the floor is this worn, single stones are gone; here, all of them.
## Where the floor runs this hot, fire shows in its joints.
const HOT := 0.2
## Fire in the floor is never brighter than this, so the red of an attack warning stays the brightest thing on it.
const FIRE_MOST := 0.62
const WORN := 0.02
const BARE := 0.34
## Share of cells with something lying on them.
const LITTERED := 0.1
const BONE := Color(0.74, 0.7, 0.58)
const SHADE := Color(0.0, 0.0, 0.02, 0.3)

var _map: DungeonMap
var _from: Vector2i
var _noise: FastNoiseLite
var _biome: Biome
## Which cells he may see (Veil).
var _shows: Callable
## What shines at full strength in the dark, drawn over the floor.
var _shine: Triangles
var _shining := Node2D.new()


static func create(map: DungeonMap, from: Vector2i, noise: FastNoiseLite, biome: Biome, shows := Callable()) -> FloorTiles:
	var tiles := FloorTiles.new()
	tiles._map = map
	tiles._from = from
	tiles._noise = noise
	tiles._biome = biome
	tiles._shows = shows
	# Under everything else in the level.
	tiles.show_behind_parent = true
	tiles.material = Paper.card()
	tiles._shining.material = Iso.glow()
	tiles._shining.draw.connect(func() -> void:
		if tiles._shine != null:
			tiles._shine.draw_on(tiles._shining))
	tiles.add_child(tiles._shining)
	return tiles


## Which of the pieces it is, counted from the corner of the map.
func place() -> Vector2i:
	return _from / CELLS


## On the ground.
func middle() -> Vector2:
	return DungeonMap.to_ground(Vector2(_from) + Vector2.ONE * CELLS / 2.0)


func _draw() -> void:
	# All stones in one go. One polygon each would cost the renderer thousands of draw calls a frame.
	var shape := Triangles.new()
	_shine = Triangles.new()
	for x: int in range(_from.x, mini(_from.x + CELLS, DungeonMap.SIZE)):
		for y: int in range(_from.y, mini(_from.y + CELLS, DungeonMap.SIZE)):
			var cell := Vector2i(x, y)
			if not _map.is_floor(cell) or _shows.is_valid() and not _shows.call(cell):
				continue
			var shade := clampf(0.5 + _noise.get_noise_2d(x, y) * 0.8, 0.0, 1.0)
			var color := _biome.floor_low.lerp(_biome.floor_high, shade)
			var damp := _damp_at(Vector2(x, y))
			if _map.in_arena(cell):
				color = color.lerp(_biome.arena, _biome.arena_strength)
				damp = 0.0
			if _biome.ground == Biome.Ground.ICE:
				_add_ice(shape, cell, color, damp)
			else:
				var worn := 0.0
				if _biome.earth_low.a > 0.0 and not _map.in_arena(cell):
					worn = _noise.get_noise_2d(x * 0.55 + 500.0, y * 0.55 + 90.0) * 1.5
				_add_stones(shape, cell, color, damp, worn)
				# Not where the boss is fought: his warnings are red, and need a floor that is still.
				if _biome.fire.a > 0.0 and not _map.in_arena(cell):
					_add_fire(cell, _noise.get_noise_2d(x * 0.7 + 300.0, y * 0.7 - 120.0) * 1.5)
			_add_litter(shape, cell)
	shape.draw_on(self)
	_shining.queue_redraw()


## Flagstones. The more `worn`, the more of them are gone and the earth under them shows.
func _add_stones(shape: Triangles, cell: Vector2i, color: Color, damp: float, worn: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell)
	var split: Array = SPLITS[dice.randi() % SPLITS.size()]
	if worn <= WORN:
		# Between the stones.
		shape.add_quad(_quad(cell, Vector2.ZERO, Vector2.ONE), color.darkened(0.7))
	else:
		_add_earth(shape, cell, dice)
	for part: Rect2 in split:
		if worn > BARE or (worn > WORN and dice.randf() < (worn - WORN) / (BARE - WORN)):
			continue
		var stone := color.lightened(dice.randf_range(0.0, 0.07)) if dice.randf() < 0.5 else color.darkened(dice.randf_range(0.0, 0.1))
		# Moss grows in patches, on some of the stones there.
		if damp > 0.15 and dice.randf() < 0.7:
			stone = stone.lerp(_biome.patch, minf(0.32, damp))
		_add_block(shape, cell, part, stone)
		if part.get_area() > 0.4 and dice.randf() < CRACKED:
			_add_crack(shape, cell, part, stone.darkened(0.45), dice)


## Fire in the joints between this cell's stones, brighter the hotter the floor is here.
func _add_fire(cell: Vector2i, heat: float) -> void:
	if heat < HOT:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell)
	var glow := clampf((heat - HOT) * 2.6, 0.0, 1.0)
	# From a dull red to the biome's fire, and near white where it is hottest.
	var color := Color(0.55, 0.08, 0.04).lerp(_biome.fire, glow).lerp(Color(1.0, 0.9, 0.55), maxf(0.0, glow - 0.75) * 1.6)
	color.a = lerpf(0.25, FIRE_MOST, glow)
	var wide := GAP * (1.2 + glow * 1.3)
	for part: Rect2 in SPLITS[dice.randi() % SPLITS.size()]:
		# Along the two far sides of each stone: together they would make every joint once.
		# Only some are alight, more of them where it is hotter, so it runs like veins and not like a grid.
		if dice.randf() < 0.25 + 0.6 * glow:
			_shine.add_quad(_quad(cell, part.position - Vector2(wide, wide), Vector2(part.end.x + wide, part.position.y + wide)), color)
		if dice.randf() < 0.25 + 0.6 * glow:
			_shine.add_quad(_quad(cell, part.position - Vector2(wide, wide), Vector2(part.position.x + wide, part.end.y + wide)), color)


## Packed earth with small stones in it, and now and then a root across.
func _add_earth(shape: Triangles, cell: Vector2i, dice: RandomNumberGenerator) -> void:
	var soil := _biome.earth_low.lerp(_biome.earth_high, clampf(0.5 + _noise.get_noise_2d(cell.x * 2.0 + 40.0, cell.y * 2.0) * 0.9, 0.0, 1.0))
	shape.add_quad(_quad(cell, Vector2.ZERO, Vector2.ONE), soil)
	# Uneven: a darker hollow and a lighter rise.
	for i: int in 2:
		var from := Vector2(dice.randf_range(0.0, 0.55), dice.randf_range(0.0, 0.55))
		shape.add_quad(_quad(cell, from, from + Vector2(dice.randf_range(0.25, 0.45), dice.randf_range(0.2, 0.4))), soil.darkened(0.14) if i == 0 else soil.lightened(0.07))
	for i: int in dice.randi_range(2, 5):
		var at := Vector2(dice.randf_range(0.08, 0.92), dice.randf_range(0.08, 0.92))
		var size := dice.randf_range(0.012, 0.03)
		_add_spot(shape, cell, at + Vector2(0.008, 0.008), size, soil.darkened(0.4))
		_add_spot(shape, cell, at, size, _biome.floor_high.darkened(dice.randf_range(0.0, 0.3)))
	if dice.randf() < 0.22:
		var from := Vector2(dice.randf_range(0.05, 0.3), dice.randf_range(0.1, 0.9))
		for i: int in 3:
			var to := (from + Vector2(dice.randf_range(0.18, 0.3), dice.randf_range(-0.16, 0.16))).clamp(Vector2.ZERO, Vector2.ONE)
			_add_stick(shape, cell, from, to, 0.02 - i * 0.005, 0.015 - i * 0.005, _biome.roots)
			from = to


## Sheets of ice with light caught in them. Where `damp` is high, snow has drifted over.
func _add_ice(shape: Triangles, cell: Vector2i, color: Color, damp: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell)
	# Where the drift lies is asked of several places in the cell, so that its edge runs through cells and not around them.
	var under: Array[Vector2] = []
	if damp > 0.1:
		for i: int in DRIFT * DRIFT:
			var at := Vector2(i % DRIFT + 0.5, i / DRIFT + 0.5) / DRIFT
			if _damp_at(Vector2(cell) + at - Vector2(0.5, 0.5)) > SNOWED_IN:
				under.append(at)
	var snow := _biome.patch.darkened(dice.randf_range(0.0, 0.08))
	if under.size() == DRIFT * DRIFT:
		# No joints in snow: one soft cover, a little uneven.
		shape.add_quad(_quad(cell, Vector2.ZERO, Vector2.ONE), snow)
		if dice.randf() < 0.5:
			var from := Vector2(dice.randf_range(0.1, 0.5), dice.randf_range(0.1, 0.5))
			shape.add_quad(_quad(cell, from, from + Vector2(dice.randf_range(0.2, 0.4), dice.randf_range(0.15, 0.3))), snow.lightened(0.25))
		return
	shape.add_quad(_quad(cell, Vector2.ZERO, Vector2.ONE), color.darkened(0.72))
	for part: Rect2 in SPLITS[dice.randi() % SHEETS]:
		var sheet := color.lightened(dice.randf_range(0.0, 0.08)) if dice.randf() < 0.5 else color.darkened(dice.randf_range(0.0, 0.12))
		# Frost creeps in from the drifts.
		if damp > 0.1:
			sheet = sheet.lerp(_biome.patch, minf(0.45, damp * 1.1))
		_add_block(shape, cell, part, sheet)
		if dice.randf() < 0.55:
			_add_glint(shape, cell, part, sheet.lightened(0.2), dice)
		if dice.randf() < ICE_CRACKED:
			_add_crack(shape, cell, part, sheet.lightened(0.45), dice)
	# The edge of a drift: lobes of snow over the ice, each with a rim of shade that shows only where the drift ends.
	var lobes: Array[Vector3] = []
	for at: Vector2 in under:
		lobes.append(Vector3(at.x + dice.randf_range(-0.05, 0.05), at.y + dice.randf_range(-0.05, 0.05), dice.randf_range(0.19, 0.25)))
	for lobe: Vector3 in lobes:
		_add_lobe(shape, cell, Vector2(lobe.x, lobe.y) + Vector2(0.02, 0.02), lobe.z + 0.02, snow.darkened(0.2))
	for lobe: Vector3 in lobes:
		_add_lobe(shape, cell, Vector2(lobe.x, lobe.y), lobe.z, snow)


## How wet, mossy or snowed in the floor is at a place on the map, in cells.
func _damp_at(at: Vector2) -> float:
	return _noise.get_noise_2d(at.x * 0.6 + 200.0, at.y * 0.6) * 1.4


## A rounded patch that stays inside its cell.
static func _add_lobe(shape: Triangles, cell: Vector2i, at: Vector2, half: float, color: Color) -> void:
	for reach: Vector2 in [Vector2(half, half * 0.55), Vector2(half * 0.55, half), Vector2(half * 0.82, half * 0.82)]:
		shape.add_quad(_quad(cell, (at - reach).clamp(Vector2.ZERO, Vector2.ONE), (at + reach).clamp(Vector2.ZERO, Vector2.ONE)), color)


## A streak of light across a sheet, slanted the same way on all of them.
static func _add_glint(shape: Triangles, cell: Vector2i, part: Rect2, color: Color, dice: RandomNumberGenerator) -> void:
	var from := part.position + part.size * Vector2(dice.randf_range(0.15, 0.55), 0.14)
	var to := from + part.size * Vector2(0.22, 0.7)
	var width := Vector2(dice.randf_range(0.015, 0.045), 0)
	shape.add_quad([_point(cell, from), _point(cell, from + width), _point(cell, to + width), _point(cell, to)], color)


## Whether something lies on this cell, and what. The same answer every time.
static func litter_on(cell: Vector2i, biome: Biome) -> int:
	if biome.litter.is_empty():
		return -1
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell * 7 + Vector2i(31, 17))
	return biome.litter[dice.randi() % biome.litter.size()] if dice.randf() < LITTERED else -1


func _add_litter(shape: Triangles, cell: Vector2i) -> void:
	var what := litter_on(cell, _biome)
	if what < 0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell) + 5
	var at := Vector2(dice.randf_range(0.28, 0.72), dice.randf_range(0.28, 0.72))
	match what:
		Biome.Litter.BONES:
			for i: int in dice.randi_range(2, 4):
				var from := at + Vector2(dice.randf_range(-0.192, 0.192), dice.randf_range(-0.192, 0.192))
				var to := from + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.192, 0.32)
				_add_stick(shape, cell, from + Vector2(0.019, 0.019), to + Vector2(0.019, 0.019), 0.022, 0.022, SHADE)
				_add_stick(shape, cell, from, to, 0.019, 0.019, BONE.darkened(dice.randf_range(0.0, 0.2)))
				_add_spot(shape, cell, from, 0.027, BONE)
				_add_spot(shape, cell, to, 0.027, BONE)
			if dice.randf() < 0.45:
				var skull := at + Vector2(dice.randf_range(-0.256, 0.256), dice.randf_range(-0.256, 0.256))
				_add_spot(shape, cell, skull + Vector2(0.024, 0.024), 0.08, SHADE)
				_add_spot(shape, cell, skull, 0.074, BONE.lightened(0.1))
				_add_spot(shape, cell, skull + Vector2(0.042, -0.01), 0.019, BONE.darkened(0.75))
				_add_spot(shape, cell, skull + Vector2(-0.01, 0.042), 0.019, BONE.darkened(0.75))
		Biome.Litter.RUBBLE:
			for i: int in dice.randi_range(4, 7):
				var stone := at + Vector2(dice.randf_range(-0.32, 0.32), dice.randf_range(-0.32, 0.32))
				var size := dice.randf_range(0.029, 0.08)
				var color := _biome.wall_left.darkened(dice.randf_range(0.0, 0.25))
				_add_spot(shape, cell, stone + Vector2(0.022, 0.022), size, SHADE)
				_add_spot(shape, cell, stone, size, color)
				_add_spot(shape, cell, stone - Vector2(size, size) * 0.35, size * 0.55, color.lightened(0.2))
		Biome.Litter.SNOW:
			for i: int in dice.randi_range(2, 4):
				var heap := at + Vector2(dice.randf_range(-0.224, 0.224), dice.randf_range(-0.224, 0.224))
				var size := dice.randf_range(0.112, 0.224)
				_add_spot(shape, cell, heap + Vector2(0.032, 0.032), size, _biome.patch.darkened(0.3))
				_add_spot(shape, cell, heap, size, _biome.patch)
				_add_spot(shape, cell, heap - Vector2(size, size) * 0.3, size * 0.5, _biome.patch.lightened(0.3))
		Biome.Litter.EMBERS:
			for i: int in dice.randi_range(4, 8):
				var coal := at + Vector2(dice.randf_range(-0.26, 0.26), dice.randf_range(-0.26, 0.26))
				var size := dice.randf_range(0.02, 0.05)
				_add_spot(shape, cell, coal + Vector2(0.016, 0.016), size, SHADE)
				_add_spot(shape, cell, coal, size, Color(0.09, 0.07, 0.08))
				if dice.randf() < 0.6:
					_add_spot(_shine, cell, coal - Vector2(size, size) * 0.2, size * 0.55, _biome.fire.lerp(Color(1.0, 0.85, 0.4), dice.randf() * 0.6))
		Biome.Litter.SHARDS:
			for i: int in dice.randi_range(3, 5):
				var from := at + Vector2(dice.randf_range(-0.256, 0.256), dice.randf_range(-0.256, 0.256))
				var to := from + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.128, 0.288)
				_add_stick(shape, cell, from + Vector2(0.019, 0.019), to + Vector2(0.019, 0.019), 0.035, 0.0, SHADE)
				_add_stick(shape, cell, from, to, 0.035, 0.0, _biome.icicles.lightened(dice.randf_range(0.0, 0.4)))


## A small square on the floor around `at`, in the cell from 0 to 1.
static func _add_spot(shape: Triangles, cell: Vector2i, at: Vector2, half: float, color: Color) -> void:
	shape.add_quad(_quad(cell, at - Vector2(half, half), at + Vector2(half, half)), color)


## A bar on the floor, this wide at each end.
static func _add_stick(shape: Triangles, cell: Vector2i, from: Vector2, to: Vector2, wide_from: float, wide_to: float, color: Color) -> void:
	var across := (to - from).orthogonal().normalized()
	shape.add_quad([_point(cell, from - across * wide_from), _point(cell, from + across * wide_from), _point(cell, to + across * wide_to), _point(cell, to - across * wide_to)], color)


## A stone cut from card: its corners are a little off, and its two far edges show the pale inside of the card.
## The strips lie side by side with the face and not under it, because every light is worked out again for each layer.
static func _add_block(shape: Triangles, cell: Vector2i, part: Rect2, color: Color) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell) + hash(part.position)
	var gap := Vector2(GAP, GAP)
	var from := part.position + gap
	var to := part.end - gap
	var corners: Array[Vector2] = []
	for corner: Vector2 in [from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]:
		corners.append((corner + Vector2(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.0, 1.0)) * CROOKED).clamp(part.position + gap * 0.5, part.end - gap * 0.5))
	var inner := [corners[0] + Vector2(EDGE, EDGE), corners[1] + Vector2(0, EDGE), corners[2], corners[3] + Vector2(EDGE, 0)]
	var pale := color.lerp(Paper.EDGE, 0.2)
	shape.add_quad(_corners(cell, inner), color)
	shape.add_quad(_corners(cell, [corners[0], corners[1], inner[1], inner[0]]), pale)
	shape.add_quad(_corners(cell, [corners[0], inner[0], inner[3], corners[3]]), pale)


static func _corners(cell: Vector2i, at: Array) -> PackedVector2Array:
	return [_point(cell, at[0]), _point(cell, at[1]), _point(cell, at[2]), _point(cell, at[3])]


static func _add_crack(shape: Triangles, cell: Vector2i, part: Rect2, color: Color, dice: RandomNumberGenerator) -> void:
	var at := part.position + part.size * Vector2(dice.randf_range(0.1, 0.4), 0.06)
	for i: int in 4:
		var next := at + part.size * Vector2(dice.randf_range(-0.12, 0.22), 0.21)
		next = next.clamp(part.position, part.end)
		var width := Vector2(0.012, 0) * (1.0 - i * 0.2)
		shape.add_quad([_point(cell, at - width), _point(cell, at + width), _point(cell, next + width), _point(cell, next - width)], color)
		at = next


static func _quad(cell: Vector2i, from: Vector2, to: Vector2) -> PackedVector2Array:
	return [_point(cell, from), _point(cell, Vector2(to.x, from.y)), _point(cell, to), _point(cell, Vector2(from.x, to.y))]


## On the screen, for a place in the cell from 0 to 1.
static func _point(cell: Vector2i, at: Vector2) -> Vector2:
	return Iso.to_screen(DungeonMap.to_ground(Vector2(cell) + at - Vector2(0.5, 0.5)))
