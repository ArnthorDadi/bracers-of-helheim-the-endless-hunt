class_name PreyMark
extends RefCounted
## The mark of an end boss on a round plaque: dull until he has been slain, gold once he has, and ringed in red once
## he has been slain behind a cursed door. And what is said of him.

enum State { NONE, SLAIN, CURSED }

const WOOD := Color(0.36, 0.25, 0.16)
const DULL := Color(0.3, 0.3, 0.33)
const CURSE := Color(1.0, 0.32, 0.22)
const BURNT := Color(0.25, 0.13, 0.05)
## The size the marks are drawn for: half a plaque across.
const PLAQUE := 15.0


## `kind` counts through Level.END_TITLES.
static func state(inventory: Inventory, kind: int) -> State:
	if inventory == null or inventory.trophies[kind] <= 0:
		return State.NONE
	return State.CURSED if inventory.cursed_trophies[kind] > 0 else State.SLAIN


## Who he is and how often he fell: [name, line under it].
static func words(inventory: Inventory, kind: int) -> Array[String]:
	var times: int = inventory.trophies[kind]
	var cursed: int = inventory.cursed_trophies[kind]
	var line := "Not yet slain"
	if times > 0:
		line = "Slain once" if times == 1 else "Slain %d times" % times
		if cursed > 0:
			line += ", %s of them cursed" % ("one" if cursed == 1 else str(cursed)) if times > 1 else ", and cursed"
	return [Level.END_TITLES[kind], line]


## The plaque around `middle`, `reach` from its middle to its rim.
static func draw_plaque(on: CanvasItem, kind: int, now: State, middle: Vector2, reach: float) -> void:
	if now == State.CURSED:
		on.draw_circle(middle, reach * 1.33, Color(CURSE, 0.3))
		on.draw_arc(middle, reach * 1.17, 0.0, TAU, 40, CURSE, reach / 6.0, true)
	on.draw_circle(middle, reach, WOOD.darkened(0.35))
	on.draw_circle(middle, reach * 0.83, DULL if now == State.NONE else Palette.LIT)
	draw_mark(on, kind, middle, reach / PLAQUE, DULL.darkened(0.45) if now == State.NONE else BURNT)


## The mark alone, in one colour.
static func draw_mark(on: CanvasItem, kind: int, middle: Vector2, times: float, ink: Color) -> void:
	for shape: PackedVector2Array in shapes(kind):
		var placed: PackedVector2Array = []
		for point: Vector2 in shape:
			placed.append(middle + point * times)
		on.draw_colored_polygon(placed, ink)


## Struck through: he is dead.
static func strike(on: CanvasItem, middle: Vector2, reach: float) -> void:
	for lean: float in [-1.0, 1.0]:
		var half := Vector2(reach, reach * 0.8 * lean)
		on.draw_line(middle - half, middle + half, Palette.DARK, 5.0, true)
		on.draw_line(middle - half, middle + half, Palette.DANGER, 2.5, true)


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
