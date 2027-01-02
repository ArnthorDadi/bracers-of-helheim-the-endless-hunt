class_name CardSigns
## What is drawn over the cards on a page of the collection: a tag on what is new, a star on what a hunt has turned up
## better kept, and under each of his cards a pip for every keeping he has had it in.


## The signs of the cards `which`, on the page itself or on a print of it. `signed` has for each card of the tab whether he
## can pay for it, whether it is new, its pips, whether it is raised and which pips are kept out. `places` is where each
## lies, at `share` of its full size.
static func draw(on: CanvasItem, which: Array, signed: Array, places: Array, off: Vector2, share: float, time: float) -> void:
	for i: int in which:
		var box := Rect2(places[i] + off, DealtCard.FACE * share)
		if signed[i][1]:
			var tag := PackedVector2Array([box.position + Vector2(-6, -8), box.position + Vector2(40, -8), box.position + Vector2(34, 1), box.position + Vector2(40, 10), box.position + Vector2(-6, 10)])
			on.draw_colored_polygon(tag, Palette.DANGER)
			on.draw_polyline(tag, Palette.INK, 1.5)
			on.draw_string(ThemeDB.fallback_font, box.position + Vector2(-2, 6), "NEW", HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.SMALLEST, Palette.INK)
		# A star that shines at the top right corner of one that is better kept than when he last looked.
		if signed[i][3]:
			var at := box.position + Vector2(box.size.x - 5.0, 5.0)
			var beat := 0.5 + 0.5 * sin(time * 5.0) if Settings.screen_effects else 0.5
			var turned := time * 0.7 if Settings.screen_effects else 0.0
			on.draw_circle(at, 15.0 + 4.0 * beat, Palette.faded(Palette.GOLD, 0.16 + 0.14 * beat))
			for ray: int in 4:
				var way := Vector2.from_angle(turned + ray * PI / 2.0)
				on.draw_line(at - way * (15.0 + 5.0 * beat), at + way * (15.0 + 5.0 * beat), Palette.faded(Paper.EDGE, 0.5 + 0.3 * beat), 1.4, true)
			var star: PackedVector2Array = []
			for point: int in 10:
				star.append(at + Vector2.from_angle(-PI / 2.0 + point * PI / 5.0) * (10.0 + 1.5 * beat if point % 2 == 0 else 4.4))
			on.draw_colored_polygon(star, Palette.GOLD.lerp(Paper.EDGE, 0.25 + 0.45 * beat))
			star.append(star[0])
			on.draw_polyline(star, Palette.INK, 1.4, true)
		var had: int = signed[i][2]
		if had > 0:
			for pip: int in 3:
				var at := Vector2(box.get_center().x + (pip - 1) * 12.0, box.end.y - 1.0)
				var shape := PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)])
				# One he has paid to keep out of his hunts is struck out.
				var out: bool = (signed[i][4] as Array).has(pip)
				on.draw_colored_polygon(shape, Palette.DANGER.darkened(0.35) if out else Palette.GOLD if pip < had else Palette.PAGE_SHADE)
				shape.append(shape[0])
				on.draw_polyline(shape, Palette.INK, 1.2)
