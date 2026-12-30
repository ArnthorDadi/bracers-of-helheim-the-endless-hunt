class_name ItemArt
extends RefCounted
## Draws runes and artifacts on any canvas.


## Skills are bright squares, supports are dark with cut corners.
static func draw_rune(canvas: CanvasItem, rect: Rect2, rune: Rune) -> void:
	if rune.is_skill():
		canvas.draw_rect(rect, rune.color)
		canvas.draw_rect(rect.grow(-rect.size.x * 0.05), rune.color.darkened(0.78))
	else:
		canvas.draw_colored_polygon(_cut(rect), rune.color.darkened(0.3))
		canvas.draw_colored_polygon(_cut(rect.grow(-maxf(1.0, rect.size.x * 0.03))), Color(0.07, 0.09, 0.13))
	draw_picture(canvas, rect, RuneArt.texture(rune), 0.78)
	if rune.level > 1:
		draw_count(canvas, rect, rune.level)


## Its own picture on a dark stone, so it reads as an artifact at a glance and as itself at a second one.
static func draw_artifact(canvas: CanvasItem, rect: Rect2, id: StringName) -> void:
	var middle := rect.get_center()
	var half := rect.size.x * 0.48
	var stone: PackedVector2Array = [middle + Vector2(0, -half), middle + Vector2(half, 0), middle + Vector2(0, half), middle + Vector2(-half, 0)]
	canvas.draw_colored_polygon(stone, Artifacts.COLOR.darkened(0.78))
	canvas.draw_polyline(stone + PackedVector2Array([stone[0]]), Artifacts.COLOR.darkened(0.35), maxf(1.0, rect.size.x * 0.04))
	draw_picture(canvas, rect, RuneArt.picture(StringName("relic_%s" % id), Artifacts.tint(id)), 0.72)


## In whole pixels, so the picture stays sharp.
static func draw_picture(canvas: CanvasItem, rect: Rect2, texture: Texture2D, share: float) -> void:
	var side := maxf(1.0, roundf(rect.size.x * share / RuneArt.SIDE)) * RuneArt.SIDE
	canvas.draw_texture_rect(texture, Rect2((rect.get_center() - Vector2(side, side) / 2.0).round(), Vector2(side, side)), false)


static func draw_count(canvas: CanvasItem, rect: Rect2, count: int) -> void:
	var font_size := maxi(10, int(rect.size.x * 0.24))
	var text := str(count)
	TitleCard.draw_text(canvas, text, Vector2(rect.end.x - TitleCard.width_of(text, font_size) - 6.0, rect.end.y - 6.0), font_size, Color.WHITE, 6)


static func _cut(rect: Rect2) -> PackedVector2Array:
	var cut := rect.size.x * 0.2
	return [rect.position + Vector2(cut, 0), Vector2(rect.end.x - cut, rect.position.y), Vector2(rect.end.x, rect.position.y + cut), rect.end - Vector2(0, cut),
		rect.end - Vector2(cut, 0), Vector2(rect.position.x + cut, rect.end.y), Vector2(rect.position.x, rect.end.y - cut), rect.position + Vector2(0, cut)]
