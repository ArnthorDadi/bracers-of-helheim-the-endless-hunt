class_name CollectionView
extends ScreenFrame
## A page of the start menu, in sections from the top: the upgrades his souls buy, the main and the support runes his
## renown carves, the artifacts and the secondary weapons he has held, and the enemies he has met. What he lacks is a
## dim shape. A click buys an upgrade or a rune, and makes a main rune he knows the one every hunt begins with.

const CELL := 42.0
const GAP := 4.0
## So many stand side by side.
const ACROSS := 24
const LABEL := 24.0
## Between two kinds of things.
const APART := 10.0
## Where the second section of a line begins, in things from the left, and how many of the first stand side by side:
## the support runes beside the main ones, the secondary weapons beside the artifacts.
const SUPPORTS_AT := 7
const SIDES_AT := 18
const BESIDE := 17
## One of the dead gets a larger box than a rune: he is a figure, not a sign.
const ENEMY_CELL := 56.0
const UPGRADE_HEIGHT := 78.0
const UPGRADE_GAP := 8.0
## Under a rune he does not know: what it costs.
const PRICE := 16.0

var inventory: Inventory
## Rows of things the mark walks, from the top to "Done". Two sections side by side share their rows.
var _lines: Array[Array] = []
var _rows: Dictionary[float, Array] = {}
## Over each kind: what says its words, and where they stand.
var _labels: Array[Array] = []
var _things: Array[Thing] = []
var _upgrades: Dictionary[int, Thing] = {}
var _runes: Dictionary[StringName, Thing] = {}
var _relics: Dictionary[StringName, Thing] = {}
var _sides: Dictionary[StringName, Thing] = {}
## By name: the kinds of the dead, then the bosses.
var _enemies: Dictionary[String, Thing] = {}
var _card := HoverCard.new()
var _done := CarvedButton.new("Done")


func _init() -> void:
	super()
	heading = "Collection"
	line = "Souls buy upgrades and renown carves runes. No fall takes what is here."
	content.clip_contents = false
	_done.chosen.connect(close)
	content.add_child(_done)
	add_child(_card)


## Opens on Done: Enter held from the menu buys nothing.
func open() -> void:
	if _lines.is_empty():
		_build()
	_refresh()
	super()
	_done.mark_quietly()


func _build() -> void:
	var at := 0.0
	_labels.append([func() -> String: return "Upgrades", Vector2(0, at + LABEL - 8.0)])
	var offered := Boons.offered()
	var wide := (content.size.x + UPGRADE_GAP) / offered.size() - UPGRADE_GAP
	var upgrades: Array[Control] = []
	for i: int in offered.size():
		var upgrade := Thing.new()
		upgrade.position = Vector2(i * (wide + UPGRADE_GAP), at + LABEL)
		upgrade.size = Vector2(wide, UPGRADE_HEIGHT)
		upgrade.title = Boons.ALL[offered[i]][0]
		upgrade.ranks = Boons.most(offered[i])
		upgrade.pressed.connect(buy.bind(offered[i]))
		_add(upgrade, _tell_upgrade.bind(offered[i]))
		_upgrades[offered[i]] = upgrade
		upgrades.append(upgrade)
	_rows[at + LABEL] = upgrades
	at += LABEL + UPGRADE_HEIGHT + APART

	var all := runes()
	var mains := all.filter(func(rune: Rune) -> bool: return rune.is_skill())
	var supports := all.filter(func(rune: Rune) -> bool: return not rune.is_skill())
	var knows := func(some: Array) -> int: return some.filter(func(rune: Rune) -> bool: return inventory.known.has(rune.id)).size()
	var made := _lay(func() -> String: return "Main runes   %d of %d" % [knows.call(mains), mains.size()],
		mains.map(func(rune: Rune) -> Callable: return _tell_rune.bind(rune)), Vector2(0, at), SUPPORTS_AT - 1, PRICE)
	var beside := SUPPORTS_AT * (CELL + GAP)
	made += _lay(func() -> String: return "Support runes   %d of %d" % [knows.call(supports), supports.size()],
		supports.map(func(rune: Rune) -> Callable: return _tell_rune.bind(rune)), Vector2(beside, at), BESIDE, PRICE)
	var ordered: Array = mains + supports
	for i: int in ordered.size():
		made[i].pressed.connect(press_rune.bind(ordered[i].id))
		_runes[ordered[i].id] = made[i]
	at = _under_all(made, PRICE)

	var relics := artifacts()
	made = _lay(func() -> String: return "Artifacts   %d of %d" % [relics.filter(func(id: StringName) -> bool: return inventory.seen.has(id)).size(), relics.size()],
		relics.map(func(id: StringName) -> Callable: return _tell_artifact.bind(id)), Vector2(0, at), BESIDE)
	for i: int in relics.size():
		_relics[relics[i]] = made[i]
	var sides := Growth.SIDE
	var held := _lay(func() -> String: return "Secondary weapons   %d of %d" % [sides.filter(has_held).size(), sides.size()],
		Array(sides).map(func(id: StringName) -> Callable: return _tell_side.bind(id)), Vector2(SIDES_AT * (CELL + GAP), at), ACROSS - SIDES_AT)
	for i: int in sides.size():
		_sides[sides[i]] = held[i]
	at = _under_all(made + held)

	var names := enemies()
	made = _lay(func() -> String: return "Enemies   %d of %d" % [names.filter(has_met).size(), names.size()],
		names.map(func(title: String) -> Callable: return _tell_enemy.bind(title)), Vector2(0, at), ACROSS, 0.0, ENEMY_CELL)
	for i: int in names.size():
		_enemies[names[i]] = made[i]
		made[i].pieces = Bestiary.picture(scene_of(names[i]))
		made[i].tint = Bestiary.tint(names[i])

	_done.position = Vector2(0, content.size.y - _done.get_combined_minimum_size().y)
	var heights := _rows.keys()
	heights.sort()
	for height: float in heights:
		var row: Array[Control] = []
		row.assign(_rows[height])
		_lines.append(row)
	_lines.append([_done] as Array[Control])
	_link()


## The runes a hunt has a use for, the skills first.
static func runes() -> Array[Rune]:
	var here := RuneLibrary.all().filter(func(rune: Rune) -> bool: return not Bare.NO_RUNES.has(rune.id))
	return here.filter(func(rune: Rune) -> bool: return rune.is_skill()) + here.filter(func(rune: Rune) -> bool: return not rune.is_skill())


## Every enemy there is to meet, by name: the kinds of the dead with a way of their own, then the bosses.
static func enemies() -> Array[String]:
	var names: Array[String] = []
	for kind: Array in Bestiary.KINDS:
		names.append(kind[0])
	return names + Level.BOSS_TITLES


static func scene_of(title: String) -> String:
	var boss := Level.BOSS_TITLES.find(title)
	if boss >= 0:
		return Level.BOSSES[boss].resource_path
	return Bestiary.KINDS.filter(func(kind: Array) -> bool: return kind[0] == title)[0][1]


## Whether he has seen this enemy. A boss he has slain he has met, whatever his save says of it.
func has_met(title: String) -> bool:
	var boss := Level.BOSS_TITLES.find(title)
	return inventory.met.has(title) or (boss >= 0 and inventory.trophies[boss] > 0)


## Whether he has ever held this side weapon.
func has_held(id: StringName) -> bool:
	return inventory.met.has(Inventory.SIDE + id)


## The artifacts a hunt can turn up.
static func artifacts() -> Array[StringName]:
	var ids: Array[StringName] = []
	for one: Array in Artifacts.here():
		if Bare.minutes > 0.0 or not Artifacts.touches(one[0], &"stage_time"):
			ids.append(one[0])
	return ids


## A label at `at` and a thing for each of `tells` under it, `across` side by side, with `foot` free under every line
## of them. Returns the things.
func _lay(says: Callable, tells: Array, at: Vector2, across: int, foot := 0.0, cell := CELL) -> Array[Thing]:
	_labels.append([says, at + Vector2(0, LABEL - 8.0)])
	var tall := cell + GAP + foot
	var made: Array[Thing] = []
	for i: int in tells.size():
		var thing := Thing.new()
		thing.position = at + Vector2((i % across) * (cell + GAP), LABEL + (i / across) * tall)
		thing.size = Vector2(cell, cell)
		_add(thing, tells[i])
		made.append(thing)
		if not _rows.has(thing.position.y):
			_rows[thing.position.y] = []
		_rows[thing.position.y].append(thing)
	return made


## Where the next section begins under these.
func _under_all(things: Array, foot := 0.0) -> float:
	var lowest := 0.0
	for thing: Thing in things:
		lowest = maxf(lowest, thing.position.y + thing.size.y)
	return lowest + foot + APART


func _add(thing: Thing, tell: Callable) -> void:
	content.add_child(thing)
	_things.append(thing)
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


## Makes everything that can be bought say what he owns now.
func _refresh() -> void:
	clear_purse()
	add_purse(&"soul", "%d %s" % [inventory.souls, "soul" if inventory.souls == 1 else "souls"], Palette.SOUL)
	add_purse(&"renown", "%d renown" % inventory.renown, Palette.RENOWN)
	for boon: int in _upgrades:
		var thing := _upgrades[boon]
		thing.rank = inventory.boons.ranks[boon]
		thing.lit = thing.rank > 0
		thing.price = inventory.boons.cost(boon)
		thing.pays_with = &"soul"
		thing.within_reach = inventory.souls >= thing.price
	for id: StringName in _runes:
		var thing := _runes[id]
		var rune := RuneLibrary.find(id)
		thing.lit = inventory.known.has(id)
		thing.chosen = id == inventory.main_rune
		thing.price = 0 if thing.lit else Inventory.rune_price(rune)
		thing.pays_with = &"renown"
		thing.within_reach = inventory.renown >= thing.price
		thing.picture = RuneArt.picture(id, rune.color if thing.lit else Palette.QUIET if thing.within_reach else Palette.DIMMED)
	for id: StringName in _relics:
		_relics[id].lit = inventory.seen.has(id)
		_relics[id].picture = RuneArt.picture(StringName("relic_%s" % id), Artifacts.tint(id) if _relics[id].lit else Palette.DIMMED)
	for id: StringName in _sides:
		_sides[id].lit = has_held(id)
		_sides[id].picture = RuneArt.picture(id, RuneLibrary.find(id).color if _sides[id].lit else Palette.DIMMED)
	for title: String in _enemies:
		_enemies[title].lit = has_met(title)
	for thing: Thing in _things:
		thing.queue_redraw()
	queue_redraw()


func buy(boon: int) -> void:
	if not inventory.buy_boon(boon):
		UiSound.deny()
		return
	Sound.play(&"equip")
	_bought(_upgrades[boon])


## Carves a rune he does not know, or makes a skill he knows his main rune.
func press_rune(id: StringName) -> void:
	if not inventory.known.has(id):
		if not inventory.learn_rune(id):
			UiSound.deny()
			return
	elif id == inventory.main_rune or not inventory.choose_main(id):
		return
	Sound.play(&"power_up")
	_bought(_runes[id])


func _bought(thing: Thing) -> void:
	_refresh()
	# Its card says the new price, or what he can do with it now.
	_card.tell_again(thing)


func _tell_enemy(title: String) -> Dictionary:
	if not has_met(title):
		return {"title": "Not yet met", "color": Palette.QUIET, "text": "You will know it when you see it."}
	var boss := Level.BOSS_TITLES.find(title)
	if boss < 0:
		return {"title": title, "color": Palette.LIT, "text": Bestiary.tip(title)}
	return {"title": title, "color": Palette.LIT, "text": "%s\n\n%s" % [PreyMark.words(inventory, boss)[1], Level.BOSS_WAYS[boss]]}


func _tell_side(id: StringName) -> Dictionary:
	if not has_held(id):
		return {"title": "Not yet held", "color": Palette.QUIET, "text": "A level can offer a secondary weapon. It strikes by itself."}
	var rune := RuneLibrary.find(id)
	var grown: Array = Growth.EVOLVED[Growth.SIDE.find(id)]
	return {"title": rune.title, "color": rune.color, "picture": RuneArt.texture(rune),
		"text": "Strikes by itself at whatever is near, beside your main rune.\n\nAt its highest level it can become %s: %s" % [grown[0], str(grown[2]).to_lower()]}


func _tell_upgrade(boon: int) -> Dictionary:
	return {"title": Boons.ALL[boon][0], "color": Palette.SOUL, "text": "%s\n\n%s" % [gives_text(boon), soul_line(boon)],
		"hung": true, "beside": _under(_upgrades[boon])}


## How far a boon is and what a rank gives, and what he has of it once that is more than one rank.
func gives_text(boon: int) -> String:
	var rank: int = inventory.boons.ranks[boon]
	var gives := Boons.gives(boon)
	if rank >= 2 and StatMod.times(gives, rank) != "":
		gives += ", you have %s" % StatMod.times(gives, rank)
	return "%d of %d   %s" % [rank, Boons.most(boon), gives]


## What stands between him and the next rank.
func soul_line(boon: int) -> String:
	var price := inventory.boons.cost(boon)
	if price == 0:
		return "You have it in full"
	if inventory.souls >= price:
		return "Click to buy it for %d %s" % [price, "soul" if price == 1 else "souls"]
	var short := price - inventory.souls
	return "%d more %s it" % [short, "soul buys" if short == 1 else "souls buy"]


func _tell_rune(rune: Rune) -> Dictionary:
	var known := inventory.known.has(rune.id)
	return {"title": rune.title, "color": rune.color if known else Palette.QUIET, "picture": RuneArt.texture(rune),
		"text": BuildText.rune(rune, -1, inventory.bracer, rune_line(rune, inventory)),
		"hung": true, "beside": _under(_runes[rune.id], PRICE)}


## Where a card hangs that tells of one of a line: under it, so those beside it can still be read.
func _under(thing: Thing, foot := 0.0) -> Rect2:
	return Rect2(content.position + thing.position + Vector2(-HoverCard.GAP, thing.size.y + foot + 6.0), Vector2(thing.size.x + HoverCard.GAP, 0.0) if thing.position.x > content.size.x / 2.0 else Vector2.ZERO)


## What a click on this rune does, or what stands between him and it.
static func rune_line(rune: Rune, bag: Inventory) -> String:
	if bag.known.has(rune.id):
		if not rune.is_skill():
			return "You know it: a hunt can turn it up"
		return "Your main rune: every hunt begins with it" if rune.id == bag.main_rune else "Click to make it your main rune"
	var price := Inventory.rune_price(rune)
	return "Click to carve it for %d renown" % price if bag.renown >= price else "%d more renown carves it" % (price - bag.renown)


func _tell_artifact(id: StringName) -> Dictionary:
	if not inventory.seen.has(id):
		return {"title": "Not yet found", "color": Palette.QUIET, "text": "Chests and champions have artifacts."}
	return {"title": Artifacts.title(id), "color": Artifacts.tint(id), "text": Artifacts.says(id), "picture": RuneArt.picture(StringName("relic_%s" % id), Artifacts.tint(id))}


## His records in one line. Only those he has.
static func record_words(records: Dictionary) -> String:
	var said: PackedStringArray = ["Hunts %d" % records["runs"], "Won %d" % records["wins"]]
	if int(records["deepest"]) > 0:
		said.append("Deepest stage cleared %d" % records["deepest"])
	return "     ".join(said)


func _draw() -> void:
	super()
	if inventory == null:
		return
	for label: Array in _labels:
		TitleCard.draw_text(self, (label[0] as Callable).call(), content.position + (label[1] as Vector2), TypeScale.BODY, Palette.ICE, TypeScale.outline_of(TypeScale.BODY))
	var records := record_words(inventory.records)
	TitleCard.draw_text(self, records, content.position + Vector2(content.size.x - TitleCard.width_of(records, TypeScale.BODY), content.size.y - 12.0), TypeScale.BODY, Palette.GOLD, TypeScale.outline_of(TypeScale.BODY))


## One thing of the collection: an upgrade with its ranks and its price, one of the dead as he stands, or a picture
## in a box.
class Thing:
	extends Button
	var picture: Texture2D
	var lit := false
	## One of the dead: the pieces of him (Bestiary.picture), and his colour if he is an elite.
	var pieces: Array[Array] = []
	var tint := Color.WHITE
	## An upgrade's name, how many ranks it has and how many of them are his.
	var title := ""
	var ranks := 0
	var rank := 0
	## What it costs, 0 when there is nothing to buy, in what, and whether he has it.
	var price := 0
	var pays_with := &"soul"
	var within_reach := false
	## His main rune.
	var chosen := false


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
		draw_rect(box.grow(-1.0), Palette.LIT if has_focus() else Palette.GOLD if chosen else Palette.faded(Palette.BORDER, 1.0 if lit or price > 0 and within_reach else 0.45), false, 2.0)
		if not pieces.is_empty():
			_draw_dead()
		elif ranks > 0:
			_draw_upgrade()
		elif picture != null:
			draw_texture_rect(picture, Rect2((size - Vector2(32, 32)) / 2.0, Vector2(32, 32)), false, Palette.faded(Color.WHITE, 1.0 if lit else 0.7 if price > 0 and within_reach else 0.35))
			if price > 0:
				_draw_price(size.y + PRICE - 3.0, TypeScale.SMALL)


	## As he stands, as large as the box allows. One not met is his shape and no more.
	func _draw_dead() -> void:
		var frame: Vector2 = (pieces[0][1] as Rect2).size
		var room := size - Vector2(4, 4)
		var drawn := frame * minf(room.x / frame.x, room.y / frame.y)
		var into := Rect2((size - drawn) / 2.0, drawn)
		for piece: Array in pieces:
			draw_texture_rect_region(piece[0], into, piece[1], tint if lit else Palette.faded(Palette.DARK, 0.7))


	func _draw_upgrade() -> void:
		_words(title, Vector2((size.x - TitleCard.width_of(title, TypeScale.BODY)) / 2.0, 23.0), TypeScale.BODY, Palette.LIT if lit else Palette.TEXT)
		# A pip for each rank, filled for those he has.
		for i: int in ranks:
			var pip := Rect2(size.x / 2.0 + (i - ranks / 2.0) * 14.0 + 2.0, 34.0, 10.0, 7.0)
			draw_rect(pip, Palette.SOUL if i < rank else Palette.DARK)
			draw_rect(pip, Palette.BORDER, false, 1.0)
		if price > 0:
			_draw_price(size.y - 12.0, TypeScale.BODY)
		else:
			_words("Full", Vector2((size.x - TitleCard.width_of("Full", TypeScale.BODY)) / 2.0, size.y - 12.0), TypeScale.BODY, Palette.SOUL)


	func _draw_price(y: float, font_size: int) -> void:
		var wide := RuneArt.count_room(font_size) + TitleCard.width_of(str(price), font_size)
		RuneArt.draw_count(self, pays_with, str(price), Vector2((size.x - wide) / 2.0, y), font_size, RuneArt.RESOURCE_COLORS[pays_with] if within_reach else Palette.QUIET, TypeScale.outline_of(font_size))


	func _words(text: String, at: Vector2, font_size: int, color: Color) -> void:
		TitleCard.draw_text(self, text, at, font_size, color, TypeScale.outline_of(font_size))
