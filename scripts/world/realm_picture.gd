class_name RealmPicture
extends RefCounted
## A place of the hunt as sheets of cut paper, one behind the other: peaks of ice, mountains of fire, mounds under a
## moon, and the gate at the way out with daylight behind it. Drawn for any strip of the map; every sheet has a pale cut edge.

const SHEETS := 3
const EDGE := 1.5


## `light` from 0, only a shape in the dark, to 1, the place as it is.
static func draw_on(on: CanvasItem, place: int, box: Rect2, light: float) -> void:
	var tint: Color = Realm.COLORS[place]
	var night := tint.darkened(0.93)
	on.draw_rect(box, night)
	# The sky, brighter towards the ground.
	for band: int in 6:
		var share := band / 6.0
		on.draw_rect(Rect2(box.position.x, box.position.y + box.size.y * share, box.size.x, box.size.y / 6.0 + 0.5), night.lerp(tint.darkened(0.62), share * light))
	if place == 2:
		_moon(on, box, light)
	if place == Realm.WAY_OUT:
		_gate(on, box, tint, light)
		return
	for sheet: int in SHEETS:
		var near := sheet / float(SHEETS - 1)
		var color := night.lerp(tint.darkened(lerpf(0.58, 0.83, near)), maxf(light, 0.16))
		var ridge := _ridge(place, sheet, box)
		var shape := ridge.duplicate()
		shape.append(box.end)
		shape.append(Vector2(box.position.x, box.end.y))
		on.draw_colored_polygon(shape, color)
		on.draw_polyline(ridge, Color(tint.lightened(0.3), lerpf(0.05, 0.4, light)), EDGE, true)
		if place == 1 and sheet == 1 and light > 0.3:
			_embers(on, box, tint, light)


## The upper edge of one sheet, left to right. The same every time for the same strip.
static func _ridge(place: int, sheet: int, box: Rect2) -> PackedVector2Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = place * 31 + sheet * 7 + 5
	var foot := box.size.y * lerpf(0.52, 0.94, sheet / float(SHEETS - 1))
	var tall := minf(box.size.y * 0.42, 74.0)
	var points: PackedVector2Array = [box.position + Vector2(0, foot)]
	var x := 0.0
	while x < box.size.x:
		var wide := dice.randf_range(70.0, 130.0)
		var high := tall * dice.randf_range(0.45, 1.0)
		var steps: Array[Vector2] = []
		match place:
			0:
				# A splinter of ice: steep on one side, broken on the other.
				steps = [Vector2(0.34, 1.0), Vector2(0.42, 0.72), Vector2(0.56, 0.8), Vector2(0.78, 0.2)]
			1:
				# A mountain with its top blown off.
				steps = [Vector2(0.2, 0.35), Vector2(0.38, 0.95), Vector2(0.47, 0.84), Vector2(0.58, 0.93), Vector2(0.8, 0.3)]
			_:
				# A mound; now and then a stone stands on it.
				for i: int in range(1, 8):
					steps.append(Vector2(i / 8.0, sin(PI * i / 8.0) * 0.6))
				if dice.randf() < 0.55:
					steps.insert(4, Vector2(0.56, 1.05))
					steps.insert(4, Vector2(0.51, 1.12))
					steps.insert(4, Vector2(0.505, 0.6))
		for step: Vector2 in steps:
			if x + wide * step.x < box.size.x:
				points.append(box.position + Vector2(x + wide * step.x, maxf(2.0, foot - high * step.y)))
		x += wide
		points.append(box.position + Vector2(minf(x, box.size.x), foot))
	return points


static func _moon(on: CanvasItem, box: Rect2, light: float) -> void:
	var reach := minf(26.0, box.size.y * 0.26)
	var at := box.position + Vector2(box.size.x * 0.62, maxf(reach + 8.0, box.size.y * 0.34))
	on.draw_circle(at, reach * 1.5, Color(Palette.TEXT, 0.05 * light))
	on.draw_circle(at, reach, Color(Palette.TEXT, 0.3 * light))


static func _embers(on: CanvasItem, box: Rect2, tint: Color, light: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for i: int in 26:
		var at := box.position + Vector2(dice.randf() * box.size.x, dice.randf() * box.size.y * 0.8)
		on.draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(tint.lightened(0.2), dice.randf_range(0.25, 0.8) * light))


## Two leaves of a gate ajar, and day in the gap: the one light there is from the first stage on.
static func _gate(on: CanvasItem, box: Rect2, tint: Color, light: float) -> void:
	var middle := box.position.x + box.size.x / 2.0
	var gap := lerpf(5.0, 34.0, light)
	var glow := lerpf(0.1, 0.22, light)
	for ray: int in 4:
		var spread := gap + 34.0 * (ray + 1) * lerpf(1.0, 1.9, light)
		on.draw_colored_polygon([Vector2(middle - gap * 0.5, box.position.y), Vector2(middle + gap * 0.5, box.position.y),
			Vector2(middle + spread, box.end.y), Vector2(middle - spread, box.end.y)], Color(tint, glow * 0.5))
	on.draw_rect(Rect2(middle - gap / 2.0, box.position.y, gap, box.size.y), Color(tint.lightened(0.4), lerpf(0.75, 0.95, light)))
	for side: float in [-1.0, 1.0]:
		var hinge := middle + side * (gap / 2.0 + 92.0)
		var leaf: PackedVector2Array = [Vector2(middle + side * gap / 2.0, box.position.y), Vector2(hinge, box.position.y),
			Vector2(hinge, box.end.y), Vector2(middle + side * gap / 2.0, box.end.y)]
		on.draw_colored_polygon(leaf, tint.darkened(0.88))
		on.draw_line(leaf[0], leaf[3], Color(tint, 0.7), EDGE, true)
		on.draw_line(leaf[1], leaf[2], Color(tint, 0.25), EDGE, true)
		var beam := box.position.y + 18.0
		while beam < box.end.y:
			on.draw_line(Vector2(middle + side * (gap / 2.0 + 4.0), beam), Vector2(hinge - side * 3.0, beam), Color(tint, 0.18), 3.0)
			beam += 30.0
