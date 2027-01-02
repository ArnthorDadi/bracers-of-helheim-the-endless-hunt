class_name OpenBook
extends RefCounted
## The collection's book as it lies: where it is, how its pages are numbered, and what is drawn of it besides the cards.

## Where it lies, both halves, in the coordinates of whoever draws it.
var rect := Rect2()
var art := BookArt.new()


func half_size() -> Vector2:
	return Vector2(rect.size.x / 2.0, rect.size.y)


## A half of the book, in content's own coordinates.
func half_rect(right: bool) -> Rect2:
	return Rect2(rect.position + Vector2(rect.size.x / 2.0 if right else 0.0, 0.0), Vector2(rect.size.x / 2.0, rect.size.y))


## Every page of the book has a number of its own, by which its leaf is cut: no two are stained or worn alike.
## The bare leaves that go by between two tabs have one too.
const BARE_PAGE := 9000
static func page_no(tab: int, at_page: int, right: bool) -> int:
	return 1 + tab * 64 + at_page * 2 + int(right)


## What is written on a page, with a pen, in the letters of the game: at the head of the left one the tab's sign
## and name, at the head of the right one how many of its things are his, and at the left one's foot which leaf of
## the tab lies open. `corner` is the half's top left.
func draw_words(on: CanvasItem, corner: Vector2, right: bool, tab: int, title: String, at_page: int, of_pages: int, counted: String) -> void:
	var half := half_size()
	var middle := corner.x + (half.x - BookArt.EDGE) / 2.0 + (0.0 if right else BookArt.EDGE)
	var ink := Palette.faded(Palette.INK, 0.85)
	var tall := 15.0
	var said := counted if right else title.to_upper()
	var from := Vector2(middle - RuneTitle.width_of(said, tall) / 2.0 + (0.0 if right else 12.0), corner.y + BookArt.EDGE + 13.0)
	for stroke: PackedVector2Array in RuneTitle.strokes_of(said, from, tall):
		if stroke.size() >= 2:
			on.draw_polyline(stroke, ink, 1.6, true)
	if not right:
		Bookmark.draw_sign(on, tab, from + Vector2(-20.0, tall / 2.0), 7.5, ink, Palette.PAGE)
	on.draw_line(Vector2(middle - 110.0, from.y + tall + 8.0), Vector2(middle + 110.0, from.y + tall + 8.0), Palette.faded(Palette.INK, 0.35), 1.0, true)
	if not right and of_pages > 1:
		var leaf := "%d / %d" % [at_page + 1, of_pages]
		var small := 14.0
		for stroke: PackedVector2Array in RuneTitle.strokes_of(leaf, Vector2(middle - RuneTitle.width_of(leaf, small) / 2.0, corner.y + half.y - BookArt.EDGE - 12.0 - small), small):
			if stroke.size() >= 2:
				on.draw_polyline(stroke, ink, 1.4, true)


## The front board, over what lies on the right page: shut, and then swinging over the fold. Past upright its
## inside shows, with the first page of cards printed on it, until it lies flat and the cards themselves are there.
## It is `opened` from 0 to 1, and `inside` is that print.
func draw_board(on: CanvasItem, opened: float, time: float, number: int, inside: Texture2D) -> void:
	var half := half_size()
	art.cut(half)
	var fold := rect.position + Vector2(half.x, 0.0)
	var swing := cos(opened * PI)
	if swing > 0.0:
		art.draw_front(on, fold, swing)
		# The stone in its knot, alight.
		var stone := art.stone()
		var beat := 0.5 + 0.5 * sin(time * 9.0)
		var stone_at := fold + Vector2(stone.x * swing, stone.y)
		on.draw_circle(stone_at, stone.z * swing * (1.25 + 0.3 * beat), Palette.faded(Palette.SOUL, 0.25))
		on.draw_circle(stone_at, stone.z * swing, Palette.SOUL.lerp(Palette.ICE, beat * 0.5))
		return
	art.draw_half(on, fold, swing, Vector2.ZERO, number)
	on.draw_set_transform(fold, 0.0, Vector2(-swing, 1.0))
	on.draw_texture_rect(inside, Rect2(-half.x, 0.0, half.x, half.y), false)
	on.draw_set_transform(Vector2.ZERO)
