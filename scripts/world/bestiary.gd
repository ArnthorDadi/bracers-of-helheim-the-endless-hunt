class_name Bestiary
## The dead a hunter can come to know: what each kind is called, the scene that stands for it, and what to do about
## it. One place for the words, read by the dead themselves and by the collection.

## Name, scene, what to do, and for an elite the trait that makes it one.
const KINDS: Array[Array] = [
	["Spearmen", "res://scenes/spearman.tscn", "They thrust straight ahead. Step to the side, then strike.", &""],
	["Leapers", "res://scenes/leaper.tscn", "They jump to where you stand. Step out of the ring.", &""],
	["Archers", "res://scenes/archer.tscn", "Step off the red line before they loose.", &""],
	["Wolves", "res://scenes/wolf.tscn", "They leap at where you are heading. Turn when they crouch.", &""],
	["Shield-bearers", "res://scenes/shield_bearer.tscn", "They block from the front. Strike as they swing, or get behind.", &""],
	["Bloated draugr", "res://scenes/bloated.tscn", "They burst when they die. Stand back, or kill them chilled.", &""],
	["Hexers", "res://scenes/hexer.tscn", "They lay a curse under you. Step out of the circle, and kill them to end it.", &""],
	["Chanters", "res://scenes/chanter.tscn", "They shield the draugr inside their ring. Kill them first.", &""],
	["Seidkonur", "res://scenes/warlock.tscn", "They mend the others and cast at you. Kill them first.", &""],
	["Sons of Muspel", "res://scenes/muspel.tscn", "Their swords sweep wide and leave fire. Step back, let it burn out, then strike.", &""],
	["Volatile elites", "res://scenes/draugr.tscn", "They burst a moment after they die. Step back, or kill them chilled.", &"bursts"],
	["Twin-souled elites", "res://scenes/draugr.tscn", "Two more rise where they fall.", &"splits"],
]


## What to do about the kind of this name. Empty for one it does not know.
static func tip(title: String) -> String:
	for kind: Array in KINDS:
		if kind[0] == title:
			return kind[2]
	return ""


## The name of the elites with this trait.
static func elite_title(elite_trait: StringName) -> String:
	for kind: Array in KINDS:
		if elite_trait != &"" and kind[3] == elite_trait:
			return kind[0]
	return ""


## The colour of the elites of this name, or white for a kind that is none.
static func tint(title: String) -> Color:
	for kind: Array in KINDS:
		if kind[0] == title and kind[3] != &"":
			for elite: Array in Draugr.ELITES:
				if elite[3] == kind[3]:
					return elite[1]
	return Color.WHITE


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
