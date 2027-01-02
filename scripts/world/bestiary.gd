class_name Bestiary
## How the dead are drawn on their cards.


## The pieces of the one who stands in a scene, as he stands still: each a sheet and the part of it to draw, from
## the feet up.
static func picture(scene_path: String) -> Array[Array]:
	var pieces: Array[Array] = []
	var one := (load(scene_path) as PackedScene).instantiate()
	for piece: String in ["Legs", "Torso", "Head"]:
		var sprite := one.get_node_or_null("Body/" + piece) as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		var frame := Vector2(sprite.texture.get_size()) / Vector2(sprite.hframes, sprite.vframes)
		pieces.append([sprite.texture, Rect2(Vector2(sprite.frame % sprite.hframes, sprite.frame / sprite.hframes) * frame, frame)])
	one.free()
	return pieces
