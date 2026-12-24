class_name Wall
extends Node2D

## Height of a row of stones, about.
const COURSE := 18.0
## Half the gap between two stones, as a share of the face.
const JOINT := 0.018
## Of the top that is a slab, inside its rim.
const SLAB := 0.86

var _height: float
var _tint: float
var _biome: Biome


static func create(cell: Vector2i, height: float, biome: Biome) -> Wall:
	var wall := Wall.new()
	wall.position = Iso.to_screen(DungeonMap.to_ground(Vector2(cell)))
	wall._height = height
	wall._biome = biome
	wall._tint = float(posmod(cell.x * 7 + cell.y * 13, 5)) * 0.012
	return wall


func _draw() -> void:
	var w := DungeonMap.HALF
	var h := DungeonMap.HALF * 0.5
	var up := Vector2(0, -_height)
	var left := Vector2(-w, 0)
	var right := Vector2(w, 0)
	var front := Vector2(0, h)
	var back := Vector2(0, -h)
	# In one go, because every polygon and line would be a draw call of its own.
	var shape := Triangles.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(Vector2i(position))
	var tint := Color(_tint, _tint, _tint, 0)
	_add_face(shape, left, front, _biome.wall_left + tint, dice)
	_add_face(shape, front, right, _biome.wall_right + tint, dice)
	shape.add_quad([left + up, front + up, right + up, back + up], _biome.wall_top)
	shape.add_quad([(left + up) * SLAB + up * (1.0 - SLAB), (front + up) * SLAB + up * (1.0 - SLAB), (right + up) * SLAB + up * (1.0 - SLAB), (back + up) * SLAB + up * (1.0 - SLAB)], _biome.wall_slab + tint)
	_add_line(shape, _height, _biome.wall_line)
	if _biome.roots.a > 0.0:
		_add_roots(shape, left + up, front + up, dice)
		_add_roots(shape, front + up, right + up, dice)
	if _biome.icicles.a > 0.0:
		_add_icicles(shape, left + up, front + up, dice)
		_add_icicles(shape, front + up, right + up, dice)
	shape.draw_on(self)


## Courses of stones from `from` to `to`, where every other course is moved half a stone.
func _add_face(shape: Triangles, from: Vector2, to: Vector2, color: Color, dice: RandomNumberGenerator) -> void:
	if _biome.masonry == Biome.Masonry.SHEER:
		_add_sheer(shape, from, to, color, dice)
		return
	var courses := maxi(1, roundi(_height / COURSE))
	var tall := _height / courses
	shape.add_quad([from, to, to + Vector2(0, -_height), from + Vector2(0, -_height)], color.darkened(0.55))
	for course: int in courses:
		var ends: PackedFloat32Array = [0.0, 0.5, 1.0]
		if _biome.masonry == Biome.Masonry.FIELDSTONE:
			# As they were found: two to four to a course, no two courses alike.
			ends = [0.0]
			while ends[-1] < 0.72:
				ends.append(ends[-1] + dice.randf_range(0.24, 0.46))
			ends[-1] = 1.0
		elif course % 2 == 1:
			ends = [0.0, 0.25, 0.75, 1.0]
		var low := Vector2(0, -tall * course - 1.0)
		var high := Vector2(0, -tall * (course + 1) + 1.0)
		# Damp and dark near the floor.
		var base := color.darkened(0.16 * (1.0 - float(course) / courses))
		for i: int in ends.size() - 1:
			var a := from.lerp(to, ends[i] + (0.0 if ends[i] == 0.0 else JOINT))
			var b := from.lerp(to, ends[i + 1] - (0.0 if ends[i + 1] == 1.0 else JOINT))
			var stone := base.lightened(dice.randf_range(0.0, 0.1)) if dice.randf() < 0.5 else base.darkened(dice.randf_range(0.0, 0.14))
			if course == 0 and dice.randf() < 0.3:
				stone = stone.lerp(_biome.patch, 0.35)
			shape.add_quad([a + low, b + low, b + high, a + high], stone)
			# The upper edge catches the light.
			shape.add_quad([a + high + Vector2(0, 2.5), b + high + Vector2(0, 2.5), b + high, a + high], stone.lightened(0.14))


## One face of ice: upright facets of different shades, light caught in some, a crack here and there, frost at the foot.
func _add_sheer(shape: Triangles, from: Vector2, to: Vector2, color: Color, dice: RandomNumberGenerator) -> void:
	var up := Vector2(0, -_height)
	var at := 0.0
	while at < 1.0:
		var next := minf(1.0, at + dice.randf_range(0.16, 0.38))
		if next > 0.9:
			next = 1.0
		var a := from.lerp(to, at)
		var b := from.lerp(to, next)
		var facet := color.lightened(dice.randf_range(0.0, 0.14)) if dice.randf() < 0.5 else color.darkened(dice.randf_range(0.0, 0.2))
		# Deeper blue towards the floor.
		shape.add_quad([a, b, b + up * 0.45, a + up * 0.45], facet.darkened(0.14))
		shape.add_quad([a + up * 0.45, b + up * 0.45, b + up, a + up], facet)
		# The edge between two facets.
		shape.add_quad([a, a + Vector2(1.5, 0), a + Vector2(1.5, 0) + up, a + up], facet.darkened(0.3))
		if dice.randf() < 0.5 and _height > 30.0:
			var low := a.lerp(b, dice.randf_range(0.2, 0.5)) + up * dice.randf_range(0.15, 0.4)
			var high := low + (b - a) * 0.3 + up * dice.randf_range(0.3, 0.45)
			shape.add_quad([low, low + Vector2(2.5, 0), high + Vector2(2.5, 0), high], facet.lightened(0.32))
		if dice.randf() < 0.3 and _height > 30.0:
			var crack := a.lerp(b, dice.randf_range(0.3, 0.7)) + up * dice.randf_range(0.5, 0.9)
			for piece: int in 3:
				var on := crack + Vector2(dice.randf_range(-4.0, 4.0), dice.randf_range(6.0, 11.0))
				shape.add_quad([crack, crack + Vector2(1.2, 0), on + Vector2(1.2, 0), on], _biome.wall_line)
				crack = on
		if dice.randf() < 0.6:
			var deep := dice.randf_range(3.0, 7.0)
			shape.add_quad([a, b, b + Vector2(0, -deep), a + Vector2(0, -deep * 0.5)], _biome.patch)
		at = next


## Roots that have come through from above and hang down the face, on some walls.
func _add_roots(shape: Triangles, from: Vector2, to: Vector2, dice: RandomNumberGenerator) -> void:
	if dice.randf() > 0.4 or _height < 30.0:
		return
	for strand: int in dice.randi_range(1, 3):
		var at := from.lerp(to, dice.randf_range(0.1, 0.9))
		var wide := dice.randf_range(1.6, 2.8)
		for piece: int in dice.randi_range(2, 4):
			var next := at + Vector2(dice.randf_range(-5.0, 5.0), dice.randf_range(7.0, 13.0))
			shape.add_quad([at - Vector2(wide, 0), at + Vector2(wide, 0), next + Vector2(wide * 0.7, 0), next - Vector2(wide * 0.7, 0)], _biome.roots.lightened(0.12 if strand == 0 else 0.0))
			at = next
			wide *= 0.7


## Hang from the edge between `from` and `to`, never further down than half the wall.
func _add_icicles(shape: Triangles, from: Vector2, to: Vector2, dice: RandomNumberGenerator) -> void:
	var at := dice.randf_range(0.05, 0.3)
	while at < 0.95:
		var wide := dice.randf_range(0.035, 0.07)
		var long := minf(dice.randf_range(5.0, 17.0), _height * 0.5)
		var a := from.lerp(to, at - wide)
		var b := from.lerp(to, minf(1.0, at + wide))
		var tip := (a + b) / 2.0 + Vector2(0, long)
		shape.add_quad([a, b, tip, tip], _biome.icicles)
		# Lit down one side.
		shape.add_quad([a, a.lerp(b, 0.35), tip, tip], _biome.icicles.lightened(0.5))
		at += dice.randf_range(0.14, 0.42)


## Around both faces, this far above the floor.
func _add_line(shape: Triangles, above: float, color: Color) -> void:
	var left := Vector2(-DungeonMap.HALF, -above)
	var right := Vector2(DungeonMap.HALF, -above)
	var front := Vector2(0, DungeonMap.HALF * 0.5 - above)
	# Two pixels thick, measured across the slope.
	var half := Vector2(0, 1.118)
	shape.add_quad([left - half, front - half, front + half, left + half], color)
	shape.add_quad([front - half, right - half, right + half, front + half], color)
