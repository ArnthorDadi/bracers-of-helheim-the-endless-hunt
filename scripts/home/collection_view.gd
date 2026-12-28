class_name CollectionView
extends ScreenFrame
## A page of the start menu: all he has slain, found and learned on every hunt so far. What he has not found is a
## dim shape. Nothing is bought here: it is only to be looked at.

const CELL := 42.0
const GAP := 4.0
## So many stand side by side.
const ACROSS := 24
const LABEL := 24.0
## Between two kinds of things.
const APART := 12.0
const BOSS := Vector2(360, 88)
const BOSS_GAP := 20.0
const PLAQUE := 28.0

var inventory: Inventory
## Rows of things the mark walks, from the top: the bosses, the artifacts, the runes, the joined gifts, "Done".
var _lines: Array[Array] = []
## The words over each kind, and where they stand.
var _labels: Array[Array] = []
var _records_at := 0.0
var _card := HoverCard.new()
var _done := CarvedButton.new("Done")


func _init() -> void:
	super()
	heading = "Collection"
	line = "What you have slain, found and learned. No fall takes it."
	_done.chosen.connect(close)
	content.add_child(_done)
	add_child(_card)


func open() -> void:
	if _lines.is_empty():
		_build()
	super()
	_done.mark_quietly()


func _build() -> void:
	var bosses: Array[Control] = []
	for kind: int in Level.END_TITLES.size():
		var boss := Thing.new()
		boss.position = Vector2(kind * (BOSS.x + BOSS_GAP), 0)
		boss.size = BOSS
		boss.boss = kind
		boss.inventory = inventory
		boss.lit = PreyMark.state(inventory, kind) != PreyMark.State.NONE
		_add(boss, _tell_boss.bind(kind))
		bosses.append(boss)
	_lines.append(bosses)
	var at := BOSS.y + APART
	var relics := artifacts()
	var held := relics.filter(func(id: StringName) -> bool: return inventory.seen.has(id)).size()
	at = _lay("Artifacts", held, relics.map(func(id: StringName) -> Dictionary:
		return {"picture": StringName("relic_%s" % id), "color": Artifacts.tint(id), "lit": inventory.seen.has(id), "tell": _tell_artifact.bind(id)}), at)
	var runes := RuneLibrary.all()
	at = _lay("Runes", inventory.known.size(), runes.map(func(rune: Rune) -> Dictionary:
		return {"picture": rune.id, "color": rune.color, "lit": inventory.known.has(rune.id), "tell": _tell_rune.bind(rune)}), at)
	at = _lay("Joined gifts", inventory.found.size(), Blessings.JOINED.keys().map(func(gift: int) -> Dictionary:
		return {"picture": BlessingView.picture_of(gift), "color": Blessings.color(gift), "lit": inventory.found.has(gift), "tell": _tell_gift.bind(gift)}), at)
	_records_at = at
	_done.position = Vector2(0, content.size.y - _done.get_combined_minimum_size().y)
	_lines.append([_done] as Array[Control])
	_link()


## The artifacts a hunt can turn up.
static func artifacts() -> Array[StringName]:
	var ids: Array[StringName] = []
	for one: Array in Artifacts.ALL:
		if not Artifacts.ONLY_IN_BARE.has(one[0]):
			ids.append(one[0])
	return ids


## A label and its things under it, from `at` down. Returns where the next kind begins.
func _lay(label: String, have: int, things: Array, at: float) -> float:
	_labels.append(["%s   %d of %d" % [label, have, things.size()], at + LABEL - 8.0])
	var top := at + LABEL
	var row: Array[Control] = []
	for i: int in things.size():
		var told: Dictionary = things[i]
		var thing := Thing.new()
		thing.position = Vector2((i % ACROSS) * (CELL + GAP), top + (i / ACROSS) * (CELL + GAP))
		thing.size = Vector2(CELL, CELL)
		thing.lit = told["lit"]
		if told["picture"] != &"":
			thing.picture = RuneArt.picture(told["picture"], told["color"] if thing.lit else Palette.DIMMED)
		_add(thing, told["tell"])
		row.append(thing)
		if row.size() == ACROSS or i == things.size() - 1:
			_lines.append(row)
			row = []
	return top + ceilf(things.size() / float(ACROSS)) * (CELL + GAP) + APART - GAP


func _add(thing: Thing, tell: Callable) -> void:
	content.add_child(thing)
	_card.watch(thing, tell)


## Left and right walk a line, round at its ends. Up and down go to what stands nearest on the line above or below.
func _link() -> void:
	for l: int in _lines.size():
		var row: Array = _lines[l]
		for i: int in row.size():
			var stop: Control = row[i]
			stop.focus_neighbor_left = stop.get_path_to(row[wrapi(i - 1, 0, row.size())])
			stop.focus_neighbor_right = stop.get_path_to(row[wrapi(i + 1, 0, row.size())])
			stop.focus_neighbor_top = stop.get_path_to(_nearest(stop, _lines[wrapi(l - 1, 0, _lines.size())]))
			stop.focus_neighbor_bottom = stop.get_path_to(_nearest(stop, _lines[wrapi(l + 1, 0, _lines.size())]))


static func _nearest(from: Control, others: Array) -> Control:
	var best: Control = others[0]
	var middle := from.position.x + from.size.x / 2.0
	for other: Control in others:
		if absf(other.position.x + other.size.x / 2.0 - middle) < absf(best.position.x + best.size.x / 2.0 - middle):
			best = other
	return best


func _tell_boss(kind: int) -> Dictionary:
	var said := PreyMark.words(inventory, kind)
	return {"title": said[0], "color": Palette.LIT if inventory.trophies[kind] > 0 else Palette.QUIET, "text": "%s\n\n%s" % [said[1], Level.BOSS_WAYS[kind]]}


func _tell_artifact(id: StringName) -> Dictionary:
	if not inventory.seen.has(id):
		return {"title": "Not yet found", "color": Palette.QUIET, "text": "Chests, bosses and merchants have artifacts."}
	return {"title": Artifacts.title(id), "color": Artifacts.tint(id), "text": Artifacts.says(id), "picture": RuneArt.picture(StringName("relic_%s" % id), Artifacts.tint(id))}


func _tell_rune(rune: Rune) -> Dictionary:
	var known := inventory.known.has(rune.id)
	return {"title": rune.title, "color": rune.color if known else Palette.QUIET, "picture": RuneArt.texture(rune),
		"text": BuildText.rune(rune, -1, inventory.bracer, "You know it: a hunt can turn it up" if known else "Not carved yet. Renown carves it, under Runes")}


func _tell_gift(gift: int) -> Dictionary:
	var parents := Blessings.parents(gift)
	var born := "Offered to one who holds %s and %s." % [Blessings.title(parents[0]), Blessings.title(parents[1])]
	if not inventory.found.has(gift):
		return {"title": "Never held", "color": Palette.QUIET, "text": born}
	return {"title": Blessings.title(gift), "color": Blessings.color(gift), "text": "%s\n\n%s" % [Blessings.text(gift), born]}


## His records in one line. Only those he has.
static func record_words(records: Dictionary) -> String:
	var said: PackedStringArray = ["Hunts %d" % records["runs"], "Won %d" % records["wins"]]
	if int(records["deepest"]) > 0:
		said.append("Deepest stage cleared %d" % records["deepest"])
	if int(records["kills"]) > 0:
		said.append("Most kills on a stage %d" % records["kills"])
	if int(records["streak"]) > 0:
		said.append("Longest streak %d" % records["streak"])
	if int(records["time"]) > 0:
		said.append("Fastest stage %d:%02d" % [int(records["time"]) / 60, int(records["time"]) % 60])
	return "     ".join(said)


func _draw() -> void:
	super()
	if inventory == null:
		return
	for label: Array in _labels:
		TitleCard.draw_text(self, label[0], content.position + Vector2(0, label[1]), TypeScale.BODY, Palette.ICE, TypeScale.outline_of(TypeScale.BODY))
	TitleCard.draw_text(self, record_words(inventory.records), content.position + Vector2(0, _records_at + 16.0), TypeScale.BODY, Palette.GOLD, TypeScale.outline_of(TypeScale.BODY))


## One thing of the collection: a boss with his plaque and his words, or a picture in a box.
class Thing:
	extends Button
	var picture: Texture2D
	var lit := false
	## Which end boss, or -1 for a thing with a picture.
	var boss := -1
	var inventory: Inventory


	func _init() -> void:
		flat = true
		for state: String in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_entered.connect(grab_focus)
		focus_entered.connect(func() -> void:
			UiSound.move()
			queue_redraw())
		focus_exited.connect(queue_redraw)


	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		draw_rect(box, Palette.PANEL)
		draw_rect(box.grow(-1.0), Palette.LIT if has_focus() else Color(Palette.BORDER, 1.0 if lit else 0.45), false, 2.0)
		if boss >= 0:
			var middle := Vector2(size.y / 2.0 + 4.0, size.y / 2.0)
			PreyMark.draw_plaque(self, boss, PreyMark.state(inventory, boss), middle, PLAQUE)
			var said := PreyMark.words(inventory, boss)
			var left := size.y + 12.0
			TitleCard.draw_text(self, said[0], Vector2(left, 38.0), TypeScale.BODY, Palette.LIT if lit else Palette.QUIET, TypeScale.outline_of(TypeScale.BODY))
			TitleCard.draw_text(self, said[1], Vector2(left, 60.0), TypeScale.SMALL, Palette.TEXT if lit else Palette.QUIET, TypeScale.outline_of(TypeScale.SMALL))
		elif picture != null:
			draw_texture_rect(picture, Rect2((size - Vector2(32, 32)) / 2.0, Vector2(32, 32)), false, Color(1, 1, 1, 1.0 if lit else 0.35))
