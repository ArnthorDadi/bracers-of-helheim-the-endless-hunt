class_name Station
extends Node2D
## A place at home where the player can do something. Its name floats above it.

enum Kind { MAPS, FORGE, RUNES, STASH }

const NAMES: Array[String] = ["Map table", "Forge", "Rune stone", "Stash"]
const LABEL_HEIGHTS: Array[float] = [78.0, 104.0, 168.0, 92.0]
const REACH := 105.0
const LIT := Color(1.0, 0.8, 0.45)
const QUIET := Color(0.75, 0.8, 0.88, 0.75)
const COAL := Color(1.0, 0.5, 0.15)
const RUNE := Color(0.35, 0.85, 1.0)

var kind: Kind
var ground: Vector2
var _level: Level
var _age := 0.0
## At full strength in the dark.
var _light := Node2D.new()


static func create(level: Level, p_kind: Kind, at: Vector2) -> Station:
	var station := Station.new()
	station._level = level
	station.kind = p_kind
	station.ground = at
	station.position = Iso.to_screen(at)
	station._light.material = Iso.glow()
	station._light.draw.connect(station._draw_light)
	station.add_child(station._light)
	var words := Node2D.new()
	words.material = Iso.glow()
	# Readable even when the player stands in front.
	words.z_index = 3
	words.draw.connect(station._draw_words.bind(words))
	station.add_child(words)
	station._light.draw.connect(words.queue_redraw)
	return station


func _process(delta: float) -> void:
	_age += delta
	_light.queue_redraw()


func is_near() -> bool:
	return ground.distance_to(_level.player.ground) < REACH


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 58.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var shape := Triangles.new()
	match kind:
		Kind.MAPS:
			_add_box(shape, 26.0, 0.0, 30.0, Color(0.33, 0.2, 0.11))
			_add_box(shape, 52.0, 30.0, 38.0, Color(0.52, 0.33, 0.18))
			_add_top(shape, 40.0, 38.5, Color(0.85, 0.77, 0.58))
		Kind.FORGE:
			_add_box(shape, 48.0, 0.0, 44.0, Color(0.4, 0.42, 0.47))
			_add_top(shape, 38.0, 44.5, Color(0.12, 0.08, 0.07))
		Kind.RUNES:
			_add_box(shape, 38.0, 0.0, 12.0, Color(0.36, 0.41, 0.48))
			shape.add_quad([Vector2(-26, -8), Vector2(6, 2), Vector2(4, -138), Vector2(-20, -122)], Color(0.42, 0.48, 0.56))
			shape.add_quad([Vector2(6, 2), Vector2(26, -8), Vector2(20, -116), Vector2(4, -138)], Color(0.26, 0.31, 0.38))
		Kind.STASH:
			_add_box(shape, 44.0, 0.0, 30.0, Color(0.42, 0.26, 0.14))
			_add_box(shape, 47.0, 30.0, 36.0, Color(0.75, 0.6, 0.28))
			_add_box(shape, 44.0, 36.0, 50.0, Color(0.5, 0.32, 0.17))
	shape.draw_on(self)
	if kind == Kind.STASH:
		draw_rect(Rect2(-6, -22, 12, 13), Color(0.85, 0.7, 0.35))
		draw_rect(Rect2(-1.5, -18, 3, 6), Color(0.12, 0.08, 0.05))
	if kind == Kind.MAPS:
		# Hills, a trail and where to dig.
		draw_polyline([Vector2(-26, -40), Vector2(-12, -36), Vector2(-4, -43), Vector2(10, -37)], Color(0.45, 0.32, 0.2), 2.0)
		for way: Vector2 in [Vector2(5, 3), Vector2(5, -3)]:
			draw_line(Vector2(17, -41) - way, Vector2(17, -41) + way, Color(0.75, 0.15, 0.1), 3.0)


func _draw_light() -> void:
	match kind:
		Kind.FORGE:
			for i: int in 7:
				var at := Vector2(sin(i * 2.4) * 22.0, -45.0 + cos(i * 1.7) * 7.0)
				var heat := 0.65 + 0.35 * sin(_age * (2.0 + i * 0.3) + i)
				_light.draw_circle(at, 6.0, Color(COAL.darkened(0.45), heat))
				_light.draw_circle(at, 3.0, Color(COAL.lightened(0.3), heat))
			for i: int in 4:
				var rise := fposmod(_age * 0.7 + i * 0.25, 1.0)
				_light.draw_rect(Rect2(Vector2(sin(_age + i * 2.0) * 14.0, -50.0 - 50.0 * rise), Vector2(2, 2)), Color(COAL, 1.0 - rise))
		Kind.RUNES:
			var glow := 0.65 + 0.35 * sin(_age * 1.8)
			for line: Array in [[Vector2(-10, -104), Vector2(-9, -64)], [Vector2(-10, -104), Vector2(-1, -92)], [Vector2(-10, -90), Vector2(-1, -78)],
					[Vector2(-10, -50), Vector2(-1, -38)], [Vector2(-1, -38), Vector2(-10, -26)]]:
				_light.draw_line(line[0], line[1], Color(RUNE, 0.25 * glow), 9.0)
				_light.draw_line(line[0], line[1], Color(RUNE, glow), 3.0)


func _draw_words(words: Node2D) -> void:
	var near := _level.station_near() == self
	var title := "F: %s" % NAMES[kind] if near else NAMES[kind]
	var font_size := 22 if near else 17
	TitleCard.draw_text(words, title, Vector2(-TitleCard.width_of(title, font_size) / 2.0, -LABEL_HEIGHTS[kind]), font_size, LIT if near else QUIET, 6)


## A block seen from the same side as the walls. `half` is half its width on the screen.
func _add_box(shape: Triangles, half: float, from: float, to: float, color: Color) -> void:
	var low := Vector2(0, -from)
	var high := Vector2(0, -to)
	var left := Vector2(-half, 0)
	var right := Vector2(half, 0)
	var front := Vector2(0, half / 2.0)
	shape.add_quad([left + low, front + low, front + high, left + high], color)
	shape.add_quad([front + low, right + low, right + high, front + high], color.darkened(0.3))
	_add_top(shape, half, to, color.lightened(0.12))


func _add_top(shape: Triangles, half: float, height: float, color: Color) -> void:
	var up := Vector2(0, -height)
	shape.add_quad([Vector2(-half, 0) + up, Vector2(0, half / 2.0) + up, Vector2(half, 0) + up, Vector2(0, -half / 2.0) + up], color)
