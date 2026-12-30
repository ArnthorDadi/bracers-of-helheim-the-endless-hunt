class_name PreyMark
extends RefCounted
## The mark of a boss on a round plaque: dull until he has been slain, gold once he has. And what is said of him.


const WOOD := Color(0.36, 0.25, 0.16)
const DULL := Color(0.3, 0.3, 0.33)
const BURNT := Color(0.25, 0.13, 0.05)
## The size the marks are drawn for: half a plaque across.
const PLAQUE := 15.0


## Who he is and how often he fell: [name, line under it]. `kind` counts through Level.BOSS_TITLES.
static func words(inventory: Inventory, kind: int) -> Array[String]:
	var times := inventory.trophies[kind]
	return [Level.BOSS_TITLES[kind], "Not yet slain" if times == 0 else "Slain once" if times == 1 else "Slain %d times" % times]


## The plaque around `middle`, `reach` from its middle to its rim.
static func draw_plaque(on: CanvasItem, kind: int, slain: bool, middle: Vector2, reach: float) -> void:
	on.draw_circle(middle, reach, WOOD.darkened(0.35))
	on.draw_circle(middle, reach * 0.83, Palette.LIT if slain else DULL)
	draw_mark(on, kind, middle, reach / PLAQUE, BURNT if slain else DULL.darkened(0.45))


## The mark alone, in one colour.
static func draw_mark(on: CanvasItem, kind: int, middle: Vector2, times: float, ink: Color) -> void:
	for shape: PackedVector2Array in shapes(kind):
		var placed: PackedVector2Array = []
		for point: Vector2 in shape:
			placed.append(middle + point * times)
		on.draw_colored_polygon(placed, ink)


static func shapes(kind: int) -> Array[PackedVector2Array]:
	match kind:
		0:
			# Hrodvar: a king's crown.
			return [PackedVector2Array([Vector2(-8, 6), Vector2(-8, -5), Vector2(-4, 0), Vector2(0, -7), Vector2(4, 0), Vector2(8, -5), Vector2(8, 6)])]
		1:
			# Gullveig: a flame, for the thrice burned.
			return [PackedVector2Array([Vector2(0, -9), Vector2(6, 0), Vector2(4, 7), Vector2(-4, 7), Vector2(-6, 0), Vector2(-2, -2)])]
	# Garm: two fangs.
	return [PackedVector2Array([Vector2(-8, -6), Vector2(-1, -6), Vector2(-4, 8)]), PackedVector2Array([Vector2(1, -6), Vector2(8, -6), Vector2(4, 8)])]
