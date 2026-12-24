class_name TrophyPost
extends Node2D
## A post in the hall for one end boss, with his mark on a round plaque. The plaque is dull until he has
## been slain, gold once he has, and ringed in red once he has been slain behind a cursed door.

enum State { NONE, SLAIN, CURSED }

## Where the three stand, in cells: a row along the hall's wall, in the order of Level.END_TITLES.
const CELLS: Array[Vector2] = [Vector2(51, 44), Vector2(51, 45.3), Vector2(51, 46.6)]
const HEIGHT := 62.0
const PLAQUE := 15.0
const WOOD := Color(0.36, 0.25, 0.16)
const DULL := Color(0.3, 0.3, 0.33)
const CURSE := Color(1.0, 0.32, 0.22)

var kind := 0
var _level: Level
var _age := 0.0


static func create(level: Level, p_kind: int) -> TrophyPost:
	var post := TrophyPost.new()
	post._level = level
	post.kind = p_kind
	post.position = Iso.to_screen(DungeonMap.to_ground(CELLS[p_kind]))
	return post


static func state(inventory: Inventory, p_kind: int) -> State:
	if inventory == null or inventory.trophies[p_kind] <= 0:
		return State.NONE
	return State.CURSED if inventory.cursed_trophies[p_kind] > 0 else State.SLAIN


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	var now := state(_level.player.inventory if _level.player != null else null, kind)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-3, -HEIGHT, 6, HEIGHT), WOOD)
	draw_rect(Rect2(-3, -HEIGHT, 2, HEIGHT), WOOD.lightened(0.15))
	var middle := Vector2(0, -HEIGHT - PLAQUE + 4.0)
	if now == State.CURSED:
		var beat := 0.75 + 0.25 * sin(_age * 3.0)
		draw_circle(middle, PLAQUE + 5.0, Color(CURSE, 0.35 * beat))
		draw_arc(middle, PLAQUE + 2.5, 0.0, TAU, 28, Color(CURSE, beat), 2.5)
	draw_circle(middle, PLAQUE, WOOD.darkened(0.35))
	draw_circle(middle, PLAQUE - 2.5, DULL if now == State.NONE else Station.LIT)
	var ink := DULL.darkened(0.45) if now == State.NONE else Color(0.25, 0.13, 0.05)
	match kind:
		0:
			# Hrodvar: a king's crown.
			draw_colored_polygon(PackedVector2Array([middle + Vector2(-8, 6), middle + Vector2(-8, -5), middle + Vector2(-4, 0), middle + Vector2(0, -7),
				middle + Vector2(4, 0), middle + Vector2(8, -5), middle + Vector2(8, 6)]), ink)
		1:
			# Gullveig: a flame, for the thrice burned.
			draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -9), middle + Vector2(6, 0), middle + Vector2(4, 7), middle + Vector2(-4, 7), middle + Vector2(-6, 0), middle + Vector2(-2, -2)]), ink)
		2:
			# Garm: two fangs.
			draw_colored_polygon(PackedVector2Array([middle + Vector2(-8, -6), middle + Vector2(-1, -6), middle + Vector2(-4, 8)]), ink)
			draw_colored_polygon(PackedVector2Array([middle + Vector2(1, -6), middle + Vector2(8, -6), middle + Vector2(4, 8)]), ink)
