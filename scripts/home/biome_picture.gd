class_name BiomePicture
extends Control
## A corner of a map as it will look: its floor, its walls and what marks it out. For the cards on the hunt's map.

const TILE := Vector2(26, 13)
const CELLS := 8
const WALL := 24.0

var _biome: Biome
var _edge: Color


static func create(biome: Biome, edge: Color) -> BiomePicture:
	var picture := BiomePicture.new()
	picture._biome = biome
	picture._edge = edge
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _draw() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(_biome.noun)
	var light := _biome.light.lerp(Color.WHITE, 0.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.05))
	var origin := Vector2(size.x * 0.5, WALL + TILE.y - 8.0)
	# Back to front, so that a wall stands in front of what is behind it.
	for sum: int in range(-2, CELLS * 2):
		for x: int in range(-1, CELLS):
			var y := sum - x
			if y < -1 or y >= CELLS:
				continue
			var at := origin + Vector2((x - y) * TILE.x, (x + y) * TILE.y)
			if x == -1 or y == -1:
				_draw_wall(at, light, dice)
			else:
				_draw_floor(at, light, dice)
	# Darker towards the edges, as away from his light.
	for step: int in 3:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-step * 4.0), Color(0, 0, 0, 0.14), false, 8.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(_edge, 0.55), false, 2.0)


func _draw_floor(at: Vector2, light: Color, dice: RandomNumberGenerator) -> void:
	var color := _biome.floor_low.lerp(_biome.floor_high, dice.randf())
	var bare := _biome.earth_low.a > 0.0 and dice.randf() < 0.3
	if bare:
		color = _biome.earth_low.lerp(_biome.earth_high, dice.randf())
	elif dice.randf() < (0.3 if _biome.ground == Biome.Ground.ICE else 0.12):
		color = color.lerp(_biome.patch, 0.8 if _biome.ground == Biome.Ground.ICE else 0.4)
	var inset := 0.0 if bare else 1.2
	draw_colored_polygon(_diamond(at, inset), color * light)
	if _biome.ground == Biome.Ground.ICE and dice.randf() < 0.4:
		draw_line(at + Vector2(-8, -1), at + Vector2(5, 4), Color(1, 1, 1, 0.5), 1.0)
	if _biome.fire.a > 0.0 and dice.randf() < 0.4:
		var fire := Color(_biome.fire, dice.randf_range(0.5, 1.0))
		draw_line(at + Vector2(-TILE.x, 0), at + Vector2(0, TILE.y), fire, 2.0)
		if dice.randf() < 0.6:
			draw_line(at + Vector2(0, TILE.y), at + Vector2(TILE.x, 0), fire, 2.0)


func _draw_wall(at: Vector2, light: Color, dice: RandomNumberGenerator) -> void:
	var up := Vector2(0, -WALL)
	var left := at + Vector2(-TILE.x, 0)
	var right := at + Vector2(TILE.x, 0)
	var front := at + Vector2(0, TILE.y)
	var back := at + Vector2(0, -TILE.y)
	var shade := dice.randf_range(-0.06, 0.06)
	draw_colored_polygon([left, front, front + up, left + up], _biome.wall_left.lightened(maxf(shade, 0.0)).darkened(maxf(-shade, 0.0)) * light)
	draw_colored_polygon([front, right, right + up, front + up], _biome.wall_right.lightened(maxf(shade, 0.0)).darkened(maxf(-shade, 0.0)) * light)
	if _biome.masonry != Biome.Masonry.SHEER:
		for course: int in [1]:
			var rise := up * (course / 2.0)
			draw_line(left + rise, front + rise, Color(0, 0, 0, 0.35), 1.0)
			draw_line(front + rise, right + rise, Color(0, 0, 0, 0.35), 1.0)
	# What gathers at the foot of it.
	draw_line(left, front, Color(_biome.patch * light, 0.7), 2.0)
	draw_line(front, right, Color(_biome.patch * light, 0.5), 2.0)
	draw_colored_polygon([left + up, front + up, right + up, back + up], _biome.wall_slab * light)
	draw_polyline([left + up, front + up, right + up], _biome.wall_line * light, 1.5)
	for hang: Color in [_biome.icicles, _biome.roots]:
		if hang.a > 0.0 and dice.randf() < 0.7:
			var from := (left + up).lerp(front + up, dice.randf_range(0.2, 0.8))
			draw_colored_polygon([from + Vector2(-2, 0), from + Vector2(2, 0), from + Vector2(dice.randf_range(-2, 2), dice.randf_range(8, 16))], hang * light)


func _diamond(at: Vector2, inset: float) -> PackedVector2Array:
	var w := TILE.x - inset * 2.0
	var h := TILE.y - inset
	return [at + Vector2(-w, 0), at + Vector2(0, -h), at + Vector2(w, 0), at + Vector2(0, h)]
