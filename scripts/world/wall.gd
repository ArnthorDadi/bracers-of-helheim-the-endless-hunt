class_name Wall
extends Node2D

## Height of a row of stones, about.
const COURSE := 18.0
## Half the gap between two stones, as a share of the face.
const JOINT := 0.018
## Of the top that is a slab, inside its rim.
const SLAB := 0.86
## Of tall timber faces that have a shield hung on them.
const HUNG := 0.45
const IRON := Color(0.36, 0.37, 0.42)
## Of tall faces that have a vent in them, and that have a chain down them.
const VENTED := 0.12
const CHAINED := 0.3

## Nothing is hung on it: a torch has the place.
var bare := false
var _height: float
var _tint: float
var _biome: Biome
## What shines at full strength in the dark, drawn over the wall.
var _shine: Triangles
var _shining: Node2D


static func create(cell: Vector2i, height: float, biome: Biome) -> Wall:
	var wall := Wall.new()
	wall.position = Iso.to_screen(DungeonMap.to_ground(Vector2(cell)))
	wall._height = height
	wall._biome = biome
	wall._tint = float(posmod(cell.x * 7 + cell.y * 13, 5)) * 0.012
	if biome.vents.a > 0.0:
		wall._shining = Node2D.new()
		wall._shining.material = Iso.glow()
		wall._shining.draw.connect(func() -> void:
			if wall._shine != null:
				wall._shine.draw_on(wall._shining))
		wall.add_child(wall._shining)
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
	if _height > 50.0 and not bare:
		_shine = Triangles.new()
		for face: Array in [[left, front], [front, right]]:
			if _biome.vents.a > 0.0 and dice.randf() < VENTED:
				_add_vent(shape, face[0], face[1], dice)
			elif _biome.chains.a > 0.0 and dice.randf() < CHAINED:
				_add_chain(shape, (face[0] as Vector2).lerp(face[1], dice.randf_range(0.25, 0.75)) + up, dice)
		if _shining != null:
			_shining.queue_redraw()
	shape.draw_on(self)
	if Paper.on:
		# PROTOTYPE: the cut edge of the paper along the top of both faces he sees.
		draw_polyline([left + up, front + up, right + up], Paper.EDGE, 2.5)


## A barred opening low in the face between `from` and `to`, fire behind it, and the soot it has left up the wall.
func _add_vent(shape: Triangles, from: Vector2, to: Vector2, dice: RandomNumberGenerator) -> void:
	var a := from.lerp(to, 0.3)
	var b := from.lerp(to, 0.7)
	var low := Vector2(0, -_height * 0.14)
	var high := Vector2(0, -_height * 0.42)
	var top := Vector2(0, -_height)
	# Soot, widest and blackest just above the opening.
	shape.add_quad([a + high, b + high, from.lerp(to, 0.62) + top, from.lerp(to, 0.38) + top], Color(0, 0, 0, 0.32))
	shape.add_quad([from.lerp(to, 0.24) + high, from.lerp(to, 0.76) + high, b + high * 1.5, a + high * 1.5], Color(0, 0, 0, 0.3))
	# The frame, then the fire in the unlit layer, hotter low down, then the bars across it.
	var rim := (b - a) * 0.12
	shape.add_quad([a - rim + low * 0.8, b + rim + low * 0.8, b + rim + high * 1.08, a - rim + high * 1.08], _biome.wall_top)
	var mid := low.lerp(high, 0.5)
	var heat := dice.randf_range(0.7, 1.0)
	_shine.add_quad([a + low, b + low, b + mid, a + mid], Color(_biome.vents.lerp(Color(1.0, 0.85, 0.45), 0.35), heat))
	_shine.add_quad([a + mid, b + mid, b + high, a + high], Color(_biome.vents.darkened(0.25), heat))
	for bar: int in 3:
		var at := a.lerp(b, (bar + 1) / 4.0)
		_shine.add_quad([at + Vector2(-1.2, 0) + low, at + Vector2(1.2, 0) + low, at + Vector2(1.2, 0) + high, at + Vector2(-1.2, 0) + high], Color(0.07, 0.05, 0.06))


## A chain down the face from `at` on its upper edge, with a ring or a hook at its end.
func _add_chain(shape: Triangles, at: Vector2, dice: RandomNumberGenerator) -> void:
	var links := int(_height * dice.randf_range(0.35, 0.6) / 5.0)
	for link: int in links:
		var wide := 2.8 if link % 2 == 0 else 1.2
		var top := at + Vector2(0, link * 5.0)
		# Its shadow on the wall first.
		shape.add_quad([top + Vector2(-wide + 2, 1), top + Vector2(wide + 2, 1), top + Vector2(wide + 2, 6), top + Vector2(-wide + 2, 6)], Color(0, 0, 0, 0.3))
		shape.add_quad([top + Vector2(-wide, 0), top + Vector2(wide, 0), top + Vector2(wide, 5), top + Vector2(-wide, 5)], _biome.chains.lightened(0.15) if link % 2 == 0 else _biome.chains.darkened(0.2))
	var end := at + Vector2(0, links * 5.0)
	shape.add_quad([end + Vector2(-4, 0), end + Vector2(4, 0), end + Vector2(4, 8), end + Vector2(-4, 8)], _biome.chains)
	shape.add_quad([end + Vector2(-2, 2), end + Vector2(2, 2), end + Vector2(2, 6), end + Vector2(-2, 6)], _biome.wall_left.darkened(0.3))


## Courses of stones from `from` to `to`, where every other course is moved half a stone.
func _add_face(shape: Triangles, from: Vector2, to: Vector2, color: Color, dice: RandomNumberGenerator) -> void:
	if _biome.masonry == Biome.Masonry.SHEER:
		_add_sheer(shape, from, to, color, dice)
		return
	if _biome.masonry == Biome.Masonry.TIMBER:
		_add_timber(shape, from, to, color, dice)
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


## One face of a longhouse: upright staves between a sill beam and a wall plate, a post where the face begins.
func _add_timber(shape: Triangles, from: Vector2, to: Vector2, color: Color, dice: RandomNumberGenerator) -> void:
	var up := Vector2(0, -_height)
	shape.add_quad([from, to, to + up, from + up], color.darkened(0.6))
	var sill := minf(9.0, _height * 0.25)
	var plate := minf(8.0, _height * 0.22)
	var staves := 5
	for stave: int in staves:
		var a := from.lerp(to, float(stave) / staves + JOINT)
		var b := from.lerp(to, float(stave + 1) / staves - JOINT)
		var wood := color.lightened(dice.randf_range(0.0, 0.08)) if dice.randf() < 0.5 else color.darkened(dice.randf_range(0.0, 0.18))
		var low := Vector2(0, -sill)
		var high := Vector2(0, -_height + plate)
		# Darker with smoke towards the roof, and with damp towards the floor.
		var mid := low.lerp(high, 0.5)
		shape.add_quad([a + low, b + low, b + mid, a + mid], wood.darkened(0.1))
		shape.add_quad([a + mid, b + mid, b + high, a + high], wood)
		# One edge of every stave catches the light.
		shape.add_quad([a + low, a + low + Vector2(1.5, 0), a + high + Vector2(1.5, 0), a + high], wood.lightened(0.16))
		if dice.randf() < 0.35 and _height > 30.0:
			var knot := a.lerp(b, 0.5) + low.lerp(high, dice.randf_range(0.15, 0.85))
			shape.add_quad([knot + Vector2(-2, -3), knot + Vector2(2, -3), knot + Vector2(2, 3), knot + Vector2(-2, 3)], wood.darkened(0.35))
	# The beams, each with a lit upper edge.
	var beam := color.darkened(0.3)
	shape.add_quad([from, to, to + Vector2(0, -sill), from + Vector2(0, -sill)], beam.lerp(_biome.patch, 0.4))
	shape.add_quad([from + Vector2(0, -sill), to + Vector2(0, -sill), to + Vector2(0, -sill + 2.0), from + Vector2(0, -sill + 2.0)], beam.lightened(0.2))
	shape.add_quad([from + up + Vector2(0, plate), to + up + Vector2(0, plate), to + up, from + up], beam)
	shape.add_quad([from + up + Vector2(0, plate), to + up + Vector2(0, plate), to + up + Vector2(0, plate - 2.0), from + up + Vector2(0, plate - 2.0)], beam.darkened(0.4))
	# The post.
	var post := from.lerp(to, 0.09)
	shape.add_quad([from, post, post + up, from + up], beam.lightened(0.08))
	shape.add_quad([post, post + Vector2(1.5, 0), post + Vector2(1.5, 0) + up, post + up], beam.darkened(0.45))
	if not _biome.shields.is_empty() and _height > 50.0 and dice.randf() < HUNG and not bare:
		_add_shield(shape, from.lerp(to, 0.56) + up * 0.52, (to - from).normalized(), minf(19.0, _height * 0.26), dice)


## A round shield flat against a face that runs along `along`: two colours in quarters, an iron rim and boss.
func _add_shield(shape: Triangles, at: Vector2, along: Vector2, size: float, dice: RandomNumberGenerator) -> void:
	var first := _biome.shields[dice.randi() % _biome.shields.size()]
	var second := _biome.shields[dice.randi() % _biome.shields.size()]
	if second == first:
		second = first.darkened(0.35)
	var turned := dice.randf() * TAU
	var halves := dice.randf() < 0.5
	var points := 16
	var rim := func(i: int, reach: float) -> Vector2:
		var angle := TAU * i / points
		return at + along * cos(angle) * reach + Vector2(0, -sin(angle) * reach)
	for i: int in points:
		# Its shadow on the wall, then the rim, then the painted boards.
		shape.add_quad([at + Vector2(2, 3), rim.call(i, size) + Vector2(2, 3), rim.call(i + 1, size) + Vector2(2, 3), at + Vector2(2, 3)], Color(0, 0, 0, 0.35))
	for i: int in points:
		shape.add_quad([at, rim.call(i, size), rim.call(i + 1, size), at], IRON)
	for i: int in points:
		var part := int(floor((TAU * (i + 0.5) / points + turned) / (PI if halves else PI * 0.5)))
		var paint := first if part % 2 == 0 else second
		shape.add_quad([at, rim.call(i, size * 0.86), rim.call(i + 1, size * 0.86), at], paint)
	for i: int in points:
		shape.add_quad([at, rim.call(i, size * 0.26), rim.call(i + 1, size * 0.26), at], IRON.lightened(0.25))
	for i: int in points:
		shape.add_quad([at, rim.call(i, size * 0.12), rim.call(i + 1, size * 0.12), at], IRON.lightened(0.6))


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
