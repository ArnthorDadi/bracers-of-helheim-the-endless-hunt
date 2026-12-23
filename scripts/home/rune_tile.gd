class_name RuneTile
extends ItemTile
## A rune at the rune stone. It is clicked or chosen with the keys, never dragged.

## In a socket of the worn bracer, so it can't be fed.
var worn := false
## The only skill he would have left, so it can't be fed either.
var is_last_skill := false
var is_target := false
var is_food := false
## Levels it would give, or 0 when it can't be fed.
var worth := 0


static func make(rune: Rune, at: Vector2) -> RuneTile:
	var tile := RuneTile.new()
	tile.place = Place.BAG
	tile.size = BAG_SIZE
	tile.position = at
	tile.item = rune
	tile.take_focus()
	return tile


func _draw() -> void:
	super()
	var rect := Rect2(Vector2.ZERO, size)
	if worn:
		TitleCard.draw_text(self, "worn", Vector2(6, 16), 13, QUIET, 4)
	elif is_last_skill:
		TitleCard.draw_text(self, "last skill", Vector2(6, 16), 13, QUIET, 4)
	elif worth > 0:
		TitleCard.draw_text(self, "+%d" % worth, Vector2(6, 18), 16, BETTER, 5)
	if is_target:
		draw_rect(rect, Station.RUNE, false, 4.0)
	elif is_food:
		draw_rect(rect, Color(BETTER, 0.15))
		draw_rect(rect, BETTER, false, 4.0)


func _get_drag_data(_at: Vector2) -> Variant:
	return null
