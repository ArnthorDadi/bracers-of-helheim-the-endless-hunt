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
## How near he must stand, in cells, for a post to say whose it is.
const NEAR := 1.5

var kind := 0
var _level: Level
var _age := 0.0
## The copies that are its paper edge, when the paper look is on.
var _edges: Array[Node2D] = []


static func create(level: Level, p_kind: int) -> TrophyPost:
	var post := TrophyPost.new()
	post._level = level
	post.kind = p_kind
	post.position = Iso.to_screen(DungeonMap.to_ground(CELLS[p_kind]))
	post._edges = Paper.copies(post, post._paint)
	return post


static func state(inventory: Inventory, p_kind: int) -> State:
	if inventory == null or inventory.trophies[p_kind] <= 0:
		return State.NONE
	return State.CURSED if inventory.cursed_trophies[p_kind] > 0 else State.SLAIN


## Whose post it is and how often he fell, for one who stands by it: [name, line under it].
static func words(inventory: Inventory, p_kind: int) -> Array[String]:
	var times: int = inventory.trophies[p_kind]
	var cursed: int = inventory.cursed_trophies[p_kind]
	var line := "Not yet slain"
	if times > 0:
		line = "Slain once" if times == 1 else "Slain %d times" % times
		if cursed > 0:
			line += ", %s behind a cursed door" % ("once" if cursed == 1 else "%d times" % cursed)
	return [Level.END_TITLES[p_kind], line]


## The post he stands nearest to, if he stands near any: -1 otherwise. Only one speaks at a time, for they stand close.
static func nearest(ground: Vector2) -> int:
	var best := -1
	var least := DungeonMap.to_ground(Vector2(NEAR, 0)).distance_to(DungeonMap.to_ground(Vector2.ZERO))
	for at: int in CELLS.size():
		var far := ground.distance_to(DungeonMap.to_ground(CELLS[at]))
		if far < least:
			least = far
			best = at
	return best


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	for copy: Node2D in _edges:
		copy.queue_redraw()


func _draw() -> void:
	_paint(self)
	_draw_words()


## The post and its plaque, on itself or on one of the copies that are its paper edge.
func _paint(on: CanvasItem) -> void:
	var now := state(_level.player.inventory if _level.player != null else null, kind)
	on.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	on.draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.3))
	on.draw_set_transform(Vector2.ZERO)
	on.draw_rect(Rect2(-3, -HEIGHT, 6, HEIGHT), WOOD)
	on.draw_rect(Rect2(-3, -HEIGHT, 2, HEIGHT), WOOD.lightened(0.15))
	var middle := Vector2(0, -HEIGHT - PLAQUE + 4.0)
	if now == State.CURSED:
		var beat := 0.75 + 0.25 * sin(_age * 3.0)
		on.draw_circle(middle, PLAQUE + 5.0, Color(CURSE, 0.35 * beat))
		on.draw_arc(middle, PLAQUE + 2.5, 0.0, TAU, 28, Color(CURSE, beat), 2.5)
	on.draw_circle(middle, PLAQUE, WOOD.darkened(0.35))
	on.draw_circle(middle, PLAQUE - 2.5, DULL if now == State.NONE else Station.LIT)
	var ink := DULL.darkened(0.45) if now == State.NONE else Color(0.25, 0.13, 0.05)
	match kind:
		0:
			# Hrodvar: a king's crown.
			on.draw_colored_polygon(PackedVector2Array([middle + Vector2(-8, 6), middle + Vector2(-8, -5), middle + Vector2(-4, 0), middle + Vector2(0, -7),
				middle + Vector2(4, 0), middle + Vector2(8, -5), middle + Vector2(8, 6)]), ink)
		1:
			# Gullveig: a flame, for the thrice burned.
			on.draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -9), middle + Vector2(6, 0), middle + Vector2(4, 7), middle + Vector2(-4, 7), middle + Vector2(-6, 0), middle + Vector2(-2, -2)]), ink)
		2:
			# Garm: two fangs.
			on.draw_colored_polygon(PackedVector2Array([middle + Vector2(-8, -6), middle + Vector2(-1, -6), middle + Vector2(-4, 8)]), ink)
			on.draw_colored_polygon(PackedVector2Array([middle + Vector2(1, -6), middle + Vector2(8, -6), middle + Vector2(4, 8)]), ink)


## What it says to him when he stands by it: over the post, and no part of its edge.
func _draw_words() -> void:
	var now := state(_level.player.inventory if _level.player != null else null, kind)
	if _level.player != null and nearest(_level.player.ground) == kind:
		var said := words(_level.player.inventory, kind)
		var top := -HEIGHT - PLAQUE * 2.0 - 34.0
		var wide := maxf(TitleCard.width_of(said[0], 16), TitleCard.width_of(said[1], 14)) + 16.0
		# A dark board behind the words: they stand over the map table and the floor's planks.
		draw_rect(Rect2(-wide / 2.0, top - 17.0, wide, 42.0), Color(0.02, 0.03, 0.05, 0.82))
		TitleCard.draw_text(self, said[0], Vector2(-TitleCard.width_of(said[0], 16) / 2.0, top), 16, Station.LIT if now != State.NONE else Color(0.8, 0.83, 0.88), 0)
		TitleCard.draw_text(self, said[1], Vector2(-TitleCard.width_of(said[1], 14) / 2.0, top + 18.0), 14, CURSE.lightened(0.25) if now == State.CURSED else Color(0.75, 0.78, 0.84), 0)
