class_name Element
extends RefCounted
## The four kinds of harm. Each has one colour and one shape, the same wherever he meets it: runes, what they throw, the
## sparks of a hit, its number, and the marks over a head. Fire is an orange tongue, ice a pale blue splinter, lightning a
## yellow bolt, and a plain blow a bone-white cut.

const COLORS: Dictionary[StringName, Color] = {
	&"fire": Color("ff7a2e"), &"ice": Color("8fe3ff"), &"lightning": Color("ffe14a"), &"physical": Color("f1e8d4")}
## Each shape as corners in a square from -1 to 1, its tip at the right.
static var shapes: Dictionary[StringName, PackedVector2Array] = {
	&"fire": PackedVector2Array([Vector2(-0.8, 0), Vector2(-0.45, -0.55), Vector2(0.1, -0.5), Vector2(0.35, -0.75), Vector2(0.4, -0.3), Vector2(1, 0.05), Vector2(0.3, 0.5), Vector2(-0.45, 0.55)]),
	&"ice": PackedVector2Array([Vector2(-1, 0), Vector2(-0.2, -0.42), Vector2(1, 0), Vector2(-0.2, 0.42)]),
	&"lightning": PackedVector2Array([Vector2(-1, -0.25), Vector2(0.15, -0.5), Vector2(-0.02, -0.08), Vector2(1, 0.1), Vector2(-0.2, 0.5), Vector2(-0.02, 0.1)]),
	&"physical": PackedVector2Array([Vector2(-1, 0), Vector2(0, -0.16), Vector2(1, 0), Vector2(0, 0.16)])}


## The element most of a hit is made of.
static func strongest(parts: Dictionary) -> StringName:
	var best: StringName = &"physical"
	for element: StringName in parts:
		if COLORS.has(element) and float(parts[element]) > float(parts.get(best, 0.0)):
			best = element
	return best


## The element's shape around `at`, `reach` from its middle to its tip, which points along `way`.
static func draw_on(on: CanvasItem, element: StringName, at: Vector2, reach: float, way: Vector2, color: Color) -> void:
	var shape: PackedVector2Array = shapes[element]
	on.draw_colored_polygon(Transform2D(way.angle(), at) * (Transform2D().scaled(Vector2.ONE * reach) * shape), color)


## A small mark over a head, standing on its foot, dark behind so it reads on any floor.
static func draw_mark(on: CanvasItem, element: StringName, at: Vector2, reach: float) -> void:
	draw_on(on, element, at, reach + 1.8, Vector2.UP, Color(0.05, 0.04, 0.07, 0.85))
	draw_on(on, element, at, reach, Vector2.UP, COLORS[element])
