class_name RuneTitle
extends Control
## The game's name in hand-cut letters. The strokes carve themselves in, then a glint passes now and then.

const CARVE_TIME := 1.6
const GLINT_EVERY := 6.0
## Strokes per letter, as x and y pairs in a box one unit high.
const LETTERS := {
	"A": [[0.0, 1.0, 0.4, 0.0, 0.8, 1.0], [0.14, 0.68, 0.66, 0.58]],
	"B": [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.62, 0.24, 0.0, 0.48, 0.72, 0.75, 0.0, 1.0]],
	"C": [[0.72, 0.14, 0.35, 0.0, 0.0, 0.3, 0.0, 0.7, 0.35, 1.0, 0.72, 0.86]],
	"D": [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.7, 0.35, 0.7, 0.65, 0.0, 1.0]],
	"E": [[0.66, 0.1, 0.0, 0.0, 0.0, 1.0, 0.66, 0.9], [0.0, 0.46, 0.54, 0.54]],
	"F": [[0.0, 1.0, 0.0, 0.0, 0.66, 0.1], [0.0, 0.46, 0.54, 0.54]],
	"H": [[0.0, 0.0, 0.0, 1.0], [0.74, 0.0, 0.74, 1.0], [0.0, 0.4, 0.74, 0.6]],
	"I": [[0.0, 0.0, 0.0, 1.0]],
	"L": [[0.0, 0.0, 0.0, 1.0, 0.62, 0.9]],
	"M": [[0.0, 1.0, 0.0, 0.0, 0.46, 0.5, 0.92, 0.0, 0.92, 1.0]],
	"N": [[0.0, 1.0, 0.0, 0.0, 0.74, 1.0, 0.74, 0.0]],
	"O": [[0.4, 0.0, 0.8, 0.35, 0.8, 0.65, 0.4, 1.0, 0.0, 0.65, 0.0, 0.35, 0.4, 0.0]],
	"R": [[0.0, 1.0, 0.0, 0.0, 0.66, 0.26, 0.0, 0.52, 0.74, 1.0]],
	"S": [[0.7, 0.14, 0.35, 0.0, 0.0, 0.26, 0.7, 0.72, 0.35, 1.0, 0.0, 0.86]],
	"T": [[0.42, 0.0, 0.42, 1.0], [0.0, 0.16, 0.42, 0.0, 0.84, 0.16]],
	"U": [[0.0, 0.0, 0.0, 0.75, 0.36, 1.0, 0.72, 0.75, 0.72, 0.0]],
	"G": [[0.72, 0.14, 0.35, 0.0, 0.0, 0.3, 0.0, 0.7, 0.35, 1.0, 0.72, 0.86, 0.72, 0.56, 0.4, 0.5]],
	"J": [[0.6, 0.0, 0.6, 0.75, 0.3, 1.0, 0.0, 0.8]],
	"K": [[0.0, 0.0, 0.0, 1.0], [0.68, 0.0, 0.0, 0.55, 0.72, 1.0]],
	"P": [[0.0, 1.0, 0.0, 0.0, 0.66, 0.26, 0.0, 0.52]],
	"Q": [[0.4, 0.0, 0.8, 0.35, 0.8, 0.65, 0.4, 1.0, 0.0, 0.65, 0.0, 0.35, 0.4, 0.0], [0.46, 0.7, 0.84, 1.06]],
	"V": [[0.0, 0.0, 0.38, 1.0, 0.76, 0.0]],
	"W": [[0.0, 0.0, 0.2, 1.0, 0.46, 0.45, 0.72, 1.0, 0.92, 0.0]],
	"X": [[0.0, 0.0, 0.72, 1.0], [0.72, 0.0, 0.0, 1.0]],
	"Y": [[0.0, 0.0, 0.38, 0.5, 0.76, 0.0], [0.38, 0.5, 0.38, 1.0]],
	"Z": [[0.0, 0.08, 0.7, 0.0, 0.0, 1.0, 0.7, 0.92]],
	"-": [[0.05, 0.5, 0.45, 0.56]],
	":": [[0.08, 0.3, 0.08, 0.36], [0.08, 0.72, 0.08, 0.78]],
}
const ICE := Color(0.78, 0.94, 1.0)
const AMBER := Color(1.0, 0.68, 0.32)

var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	_draw_line("BRACERS", Vector2(0, 0), 92.0, 13.0, ICE, 0.0)
	_draw_line("OF HELHEIM", Vector2(0, 118), 58.0, 8.0, ICE, 0.35)
	_draw_line("THE ENDLESS HUNT", Vector2(2, 200), 20.0, 3.0, AMBER, 0.9)


func _draw_line(text: String, at: Vector2, height: float, weight: float, color: Color, delay: float) -> void:
	var progress := clampf((_age - delay) / CARVE_TIME, 0.0, 1.0)
	if progress <= 0.0:
		return
	var strokes: Array[PackedVector2Array] = []
	for stroke: PackedVector2Array in strokes_of(text, at, height):
		strokes.append(_part_of(stroke, progress))
	var pulse := 0.8 + 0.2 * sin(_age * 1.7)
	for stroke: PackedVector2Array in strokes:
		_stroke(stroke, weight * 3.2, Color(color, 0.05 * pulse))
		_stroke(stroke, weight * 2.1, Color(color, 0.09 * pulse))
	for stroke: PackedVector2Array in strokes:
		_stroke(stroke, weight + 6.0, Color(0.01, 0.03, 0.06, 0.95))
	for stroke: PackedVector2Array in strokes:
		_stroke(stroke, weight, color.darkened(0.42))
	for stroke: PackedVector2Array in strokes:
		var glint := fmod(_age, GLINT_EVERY) / 1.1 * 900.0 - 150.0
		var near := 1.0 - clampf(absf(stroke[0].x + stroke[0].y * 0.4 - glint) / 90.0, 0.0, 1.0)
		var lifted := stroke.duplicate()
		for i: int in lifted.size():
			lifted[i] -= Vector2(weight, weight) * 0.14
		_stroke(lifted, weight * 0.55, color.lerp(Color.WHITE, near))


func _stroke(points: PackedVector2Array, width: float, color: Color) -> void:
	stroke_on(self, points, width, color)


static func stroke_on(canvas: CanvasItem, points: PackedVector2Array, width: float, color: Color) -> void:
	for i: int in points.size() - 1:
		# Longer than needed at both ends, so corners close and tips look cut.
		var along := (points[i + 1] - points[i]).normalized() * width * 0.3
		canvas.draw_line(points[i] - along, points[i + 1] + along, color, width)


## The strokes of a line of capitals, its top left at `at`. Letters it does not know are left out.
static func strokes_of(text: String, at: Vector2, height: float) -> Array[PackedVector2Array]:
	var strokes: Array[PackedVector2Array] = []
	for character: String in text:
		var width := 0.0
		for stroke: Array in LETTERS.get(character, []):
			var points: PackedVector2Array = []
			for i: int in range(0, stroke.size(), 2):
				width = maxf(width, stroke[i])
				points.append(at + Vector2(stroke[i] * 0.82, stroke[i + 1]) * height)
			strokes.append(points)
		at.x += (width * 0.82 + 0.3) * height if character != " " else height * 0.34
	return strokes


static func width_of(text: String, height: float) -> float:
	var end := 0.0
	for stroke: PackedVector2Array in strokes_of(text, Vector2.ZERO, height):
		for point: Vector2 in stroke:
			end = maxf(end, point.x)
	return end


## A line of capitals on any canvas, cut the way the title is but still.
static func carve(canvas: CanvasItem, text: String, at: Vector2, height: float, weight: float, color: Color) -> void:
	var strokes := strokes_of(text, at, height)
	for stroke: PackedVector2Array in strokes:
		stroke_on(canvas, stroke, weight + 4.0, Color(0.01, 0.03, 0.06, 0.9))
	for stroke: PackedVector2Array in strokes:
		stroke_on(canvas, stroke, weight, color.darkened(0.42))
	for stroke: PackedVector2Array in strokes:
		var lifted := stroke.duplicate()
		for i: int in lifted.size():
			lifted[i] -= Vector2(weight, weight) * 0.14
		stroke_on(canvas, lifted, weight * 0.55, color)


## The first part of a stroke, as if it were still being carved.
static func _part_of(points: PackedVector2Array, progress: float) -> PackedVector2Array:
	if progress >= 1.0:
		return points
	var left := 0.0
	for i: int in points.size() - 1:
		left += points[i].distance_to(points[i + 1])
	left *= progress
	var part: PackedVector2Array = [points[0]]
	for i: int in points.size() - 1:
		var length := points[i].distance_to(points[i + 1])
		part.append(points[i].move_toward(points[i + 1], left))
		left -= length
		if left <= 0.0:
			break
	return part
