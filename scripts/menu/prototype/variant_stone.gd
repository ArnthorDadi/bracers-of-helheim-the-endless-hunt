extends ProtoStage
## PROTOTYPE variant C. Daylight and one colour of paint: the choices are cut into the serpent on a rune stone,
## and red runs into the one that is chosen.

const HEIGHT := 10.0
const GAP := 15.0
const HALF := 9.0
const STONE := Color(0.5, 0.52, 0.55)
const GROOVE := Color(0.24, 0.26, 0.3)
const EDGE := Color(0.68, 0.7, 0.72)
const PAINT := Color(0.74, 0.15, 0.09)
const SLATE := Color(0.2, 0.25, 0.32)
const OUTLINE: Array[Vector2] = [Vector2(-90, 110), Vector2(-96, 40), Vector2(-91, -42), Vector2(-72, -94), Vector2(-30, -113), Vector2(22, -115), Vector2(64, -99), Vector2(89, -52), Vector2(95, 30), Vector2(91, 110)]
## One carving for each choice, in a box of -1 to 1.
const SIGNS := [
	[[0.1, 0.0, 0.0, -0.18, -0.25, -0.1, -0.3, 0.2, 0.0, 0.42, 0.42, 0.25, 0.55, -0.2, 0.25, -0.62, -0.3, -0.7, -0.75, -0.3, -0.8, 0.3, -0.4, 0.8, 0.3, 0.9]],
	[[0.0, -0.8, 0.57, -0.57, 0.8, 0.0, 0.57, 0.57, 0.0, 0.8, -0.57, 0.57, -0.8, 0.0, -0.57, -0.57, 0.0, -0.8], [0.0, -0.8, 0.0, 0.8], [-0.8, 0.0, 0.8, 0.0]],
	[[-0.7, 0.85, 0.6, -0.75], [0.7, 0.85, -0.6, -0.75], [0.35, -0.85, 0.85, -0.7, 0.8, -0.25, 0.6, -0.75], [-0.35, -0.85, -0.85, -0.7, -0.8, -0.25, -0.6, -0.75]],
	[[0.0, -0.85, 0.85, 0.0, 0.0, 0.85, -0.85, 0.0, 0.0, -0.85], [-0.6, -0.6, 0.6, -0.6, 0.6, 0.6, -0.6, 0.6, -0.6, -0.6]],
	[[-0.9, 0.15, -0.6, 0.6, 0.6, 0.6, 0.9, 0.15, 0.95, -0.2], [-0.9, 0.15, 0.9, 0.15], [0.0, 0.15, 0.0, -0.85], [0.0, -0.8, 0.55, -0.6, 0.55, -0.1, 0.0, -0.1]],
]

var _curve := Curve2D.new()
## Where each word starts and ends along the serpent.
var _spans: Array[Vector2] = []
var _paint: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func built() -> void:
	var points: Array[Vector2] = [Vector2(-26, 90), Vector2(-56, 93), Vector2(-70, 78), Vector2(-70, -30)]
	for step: int in range(1, 16):
		points.append(Vector2(0, -30) + Vector2.from_angle(PI + step * PI / 16.0) * 70.0)
	points.append_array([Vector2(70, -30), Vector2(70, 78), Vector2(56, 93), Vector2(26, 90)])
	for point: Vector2 in points:
		_curve.add_point(point)
	var total := -GAP
	for option: Dictionary in options:
		total += RuneTitle.width_of((option["name"] as String).to_upper(), HEIGHT) + GAP
	var at := (_curve.get_baked_length() - total) / 2.0
	for option: Dictionary in options:
		var width := RuneTitle.width_of((option["name"] as String).to_upper(), HEIGHT)
		_spans.append(Vector2(at, at + width))
		at += width + GAP


func tick(delta: float) -> void:
	for i: int in _paint.size():
		var goal := 1.0 if i == picked or chosen_for >= 0.0 else 0.0
		_paint[i] = move_toward(_paint[i], goal, delta * (2.4 if goal > 0.0 else 3.5))


func _middle() -> Vector2:
	var s := small()
	return Vector2(s.x * 0.69, s.y / 2.0 + 5.0)


## A point of the serpent: `along` its length and `off` to the side, outward being negative.
func _on_band(along: float, off: float) -> Vector2:
	var way := (_curve.sample_baked(along + 1.0) - _curve.sample_baked(along - 1.0)).normalized()
	return _middle() + _curve.sample_baked(along) + Vector2(way.y, -way.x) * -off


func _run(from: float, to: float, off: float) -> PackedVector2Array:
	var line: PackedVector2Array = []
	var at := from
	while at < to:
		line.append(_on_band(at, off))
		at += 4.0
	line.append(_on_band(to, off))
	return line


func hover(at: Vector2) -> bool:
	for i: int in _spans.size():
		var along := _spans[i].x
		while along <= _spans[i].y:
			if at.distance_to(_on_band(along, 0.0)) < 12.0:
				pick(i)
				return true
			along += 6.0
	return false


## Cut into the stone: a dark groove with a lit lower edge. `paint` of it, 0 to 1, is filled with red.
func _cut(c: CanvasItem, line: PackedVector2Array, paint: float, width: float = 1.6) -> void:
	if line.size() < 2:
		return
	var lit := line.duplicate()
	for i: int in lit.size():
		lit[i] += Vector2(1, 1)
	c.draw_polyline(lit, EDGE, width)
	c.draw_polyline(line, GROOVE, width)
	if paint > 0.0:
		var part := RuneTitle._part_of(line, paint)
		if part.size() >= 2:
			c.draw_polyline(part, PAINT, width)


func paint(c: CanvasItem, s: Vector2) -> void:
	for band: int in 12:
		c.draw_rect(Rect2(0, band * s.y / 12.0, s.x, s.y / 12.0 + 1.0), Color(0.6, 0.67, 0.72).lerp(Color(0.87, 0.89, 0.89), band / 11.0))
	c.draw_circle(Vector2(s.x * 0.3, s.y * 0.3), 16.0, Color(0.95, 0.95, 0.93, 0.5))
	c.draw_circle(Vector2(s.x * 0.3, s.y * 0.3), 11.0, Color(0.98, 0.98, 0.96))
	for layer: int in 3:
		var hill: PackedVector2Array = [Vector2(0, s.y)]
		for x: int in range(0, int(s.x) + 9, 8):
			hill.append(Vector2(x, s.y * (0.62 + layer * 0.07) - 18.0 * sin(x * 0.011 * (layer + 1.0) + layer * 2.0) - 7.0 * sin(x * 0.047 + layer)))
		hill.append(Vector2(s.x, s.y))
		c.draw_colored_polygon(hill, Color(0.66, 0.72, 0.77).lerp(Color(0.9, 0.92, 0.93), layer / 2.0))
	c.draw_rect(Rect2(0, s.y * 0.84, s.x, s.y), Color(0.94, 0.95, 0.96))
	var mid := _middle()
	# Its shadow on the snow, then the stone.
	c.draw_colored_polygon([mid + Vector2(-90, 110), mid + Vector2(91, 110), mid + Vector2(-20, 126), mid + Vector2(-215, 122)], Color(0.72, 0.78, 0.84))
	var outline: PackedVector2Array = []
	for point: Vector2 in OUTLINE:
		outline.append(mid + point)
	c.draw_colored_polygon(outline, STONE)
	c.draw_colored_polygon([mid + Vector2(64, -99), mid + Vector2(89, -52), mid + Vector2(95, 30), mid + Vector2(91, 110), mid + Vector2(80, 110), mid + Vector2(84, 30), mid + Vector2(79, -50)], STONE.darkened(0.2))
	for k: int in 120:
		var at := mid + Vector2(-84.0 + fposmod(k * 61.7, 170.0), -100.0 + fposmod(k * 37.3, 205.0))
		if Geometry2D.is_point_in_polygon(at, outline):
			c.draw_rect(Rect2(at, Vector2(1 + k % 3, 1)), STONE.darkened(0.12) if k % 2 else STONE.lightened(0.1))
	c.draw_polyline([outline[0], outline[1], outline[2], outline[3]], STONE.lightened(0.25), 2.0)
	# Snow lies on its head and round its foot.
	c.draw_polyline([outline[3] + Vector2(2, 3), outline[4], outline[5], outline[6] + Vector2(-2, 3)], Color(0.97, 0.98, 0.99), 4.0)
	for lump: int in 9:
		c.draw_circle(mid + Vector2(-100 + lump * 25, 113 + (lump % 2) * 2), 10.0, Color(0.94, 0.95, 0.96))

	# The serpent: two lines round the stone, a head where it starts and a tail where it ends.
	var length := _curve.get_baked_length()
	for i: int in _spans.size():
		var from := 22.0 if i == 0 else _spans[i].x - GAP / 2.0
		var to := length - 14.0 if i == _spans.size() - 1 else _spans[i].y + GAP / 2.0
		for side: float in [-HALF, HALF]:
			_cut(c, _run(from, to, side), _paint[i])
		for line: PackedVector2Array in _word((options[i]["name"] as String).to_upper(), _spans[i].x):
			_cut(c, line, _paint[i])
		if i > 0:
			var dot := _on_band(_spans[i].x - GAP / 2.0, 0.0)
			c.draw_rect(Rect2(dot - Vector2(1, 1), Vector2(2, 2)), GROOVE)
	var head := _paint[0]
	_cut(c, [_on_band(22, -HALF), _on_band(10, -HALF - 4), _on_band(-6, 0), _on_band(10, HALF + 4), _on_band(22, HALF)], head)
	c.draw_rect(Rect2(_on_band(8, 0) - Vector2(1, 1), Vector2(3, 3)), PAINT if picked >= 0 else GROOVE)
	_cut(c, [_on_band(length - 14, -HALF), _on_band(length + 6, 0), _on_band(length - 14, HALF)], _paint[4])

	# What the chosen row means, in the middle of the stone.
	for i: int in SIGNS.size():
		if _paint[i] <= 0.0:
			continue
		for stroke: Array in SIGNS[i]:
			var line: PackedVector2Array = []
			for k: int in range(0, stroke.size(), 2):
				line.append(mid + Vector2(0, -14) + Vector2(stroke[k], stroke[k + 1]) * 30.0)
			_cut(c, RuneTitle._part_of(line, _paint[i]), 1.0, 2.5)
	var s2 := small()
	for k: int in 40:
		var fall := Vector2(fposmod(k * 71.3 + sin(age * 0.7 + k) * 6.0, s2.x), fposmod(k * 43.7 + age * (9.0 + k % 5 * 3.0), s2.y))
		c.draw_rect(Rect2(fall, Vector2(1 + k % 2, 1 + k % 2)), Color(1, 1, 1, 0.8))


## The strokes of a word, bent along the serpent.
func _word(text: String, from: float) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	for stroke: PackedVector2Array in RuneTitle.strokes_of(text, Vector2(from, -HEIGHT / 2.0), HEIGHT):
		var line: PackedVector2Array = []
		for point: Vector2 in stroke:
			line.append(_on_band(point.x, point.y))
		lines.append(line)
	return lines


func overlay(c: CanvasItem) -> void:
	_flat(c, "BRACERS", Vector2(60, 96), 84.0, SLATE)
	_flat(c, "OF HELHEIM", Vector2(62, 206), 50.0, SLATE)
	_flat(c, "THE ENDLESS HUNT", Vector2(64, 282), 19.0, PAINT)
	if picked < 0:
		return
	var option: Dictionary = options[picked]
	var shown := _paint[picked]
	_flat(c, (option["name"] as String).to_upper(), Vector2(64, 420), 34.0, Color(PAINT, shown))
	var font := ThemeDB.fallback_font
	c.draw_string(font, Vector2(66, 492), option["note"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(SLATE, shown))
	if option.has("more"):
		c.draw_string(font, Vector2(66, 518), option["more"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(SLATE, shown * 0.7))


## Cut letters without the dark outline, for a pale ground.
func _flat(c: CanvasItem, text: String, at: Vector2, height: float, color: Color) -> void:
	for stroke: PackedVector2Array in RuneTitle.strokes_of(text, at, height):
		RuneTitle.stroke_on(c, stroke, height * 0.15, color)
