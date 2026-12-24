class_name ItemArt
extends RefCounted
## Draws runes, gear and orbs on any canvas.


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


## Its picture, with the sockets and links below.
static func draw_bracer(canvas: CanvasItem, rect: Rect2, bracer: Bracer) -> void:
	draw_picture(canvas, Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.78)), RuneArt.picture(&"cuff", bracer.color()), 0.78)
	var step := rect.size.x / Bracer.MAX_SOCKETS
	var from := Vector2(rect.get_center().x - step * (bracer.socket_count - 1) / 2.0, rect.end.y - rect.size.y * 0.1)
	for link: Vector2i in bracer.links:
		canvas.draw_line(from + Vector2(step * link.x, 0), from + Vector2(step * link.y, 0), Color(1.0, 0.78, 0.3), maxf(1.0, rect.size.x * 0.04))
	for i: int in bracer.socket_count:
		canvas.draw_circle(from + Vector2(step * i, 0), rect.size.x * 0.065, bracer.color())


static func draw_armor(canvas: CanvasItem, rect: Rect2, armor: Armor) -> void:
	draw_picture(canvas, rect, RuneArt.picture(Armor.PICTURES[armor.slot], armor.color()), 0.9)


## A cut stone in the artifacts' colour, with the first letter of its name: each has no picture of its own yet.
static func draw_artifact(canvas: CanvasItem, rect: Rect2, id: StringName) -> void:
	var middle := rect.get_center()
	var half := rect.size.x * 0.4
	var stone: PackedVector2Array = [middle + Vector2(0, -half), middle + Vector2(half * 0.8, -half * 0.25), middle + Vector2(half * 0.5, half),
		middle + Vector2(-half * 0.5, half), middle + Vector2(-half * 0.8, -half * 0.25)]
	canvas.draw_colored_polygon(stone, Artifacts.COLOR.darkened(0.55))
	var inner: PackedVector2Array = []
	for point: Vector2 in stone:
		inner.append(middle + (point - middle) * 0.82)
	canvas.draw_colored_polygon(inner, Artifacts.COLOR.darkened(0.2))
	canvas.draw_line(stone[0], middle + Vector2(0, half * 0.1), Artifacts.COLOR.lightened(0.5), maxf(1.0, rect.size.x * 0.03))
	var letter := Artifacts.title(id).left(1)
	var font_size := maxi(10, int(rect.size.x * 0.34))
	TitleCard.draw_text(canvas, letter, Vector2(middle.x - TitleCard.width_of(letter, font_size) / 2.0, middle.y + font_size * 0.42), font_size, Color.WHITE, 4)


static func draw_orb(canvas: CanvasItem, rect: Rect2, orb: Orb) -> void:
	draw_picture(canvas, rect, orb.texture(), 0.9)
	if orb.count > 1:
		draw_count(canvas, rect, orb.count)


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
