class_name CollectionView
extends ScreenFrame
## A page of the start menu, in six tabs, and every thing on it a collectable card (DealtCard): the upgrades his souls
## buy, the main and the support runes his renown carves, the artifacts and the secondary weapons he has held, and the
## enemies he has met. Q and E go between the tabs. The cards of a tab lie side by side, as large as they all fit,
## and the one the mark is on is shown at its full size beside them, with a line under it for what a click does.
## A secondary weapon he has never held and an enemy he has never met lie face down. A rune he does not know and an
## artifact he has never held are shown, dimmed, with their price: renown buys them.
## A rune, an artifact and a secondary weapon are shown as the best of that card he has held on any hunt: worn,
## plain or mint (Inventory.best).
## A click on a card, or the button under the shown one, buys an upgrade or a rune, and makes a main rune he knows
## the one every hunt begins with.

## Buy or Cancel on a card, as wide as the card has room for, its word in the middle.
class AskTag extends Control:
	signal chosen
	var words := ""
	## Buy is the one that stands out when neither is marked.
	var strong := false

	func _init(said: String, stands_out: bool) -> void:
		words = said
		strong = stands_out
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if event.is_action_pressed(&"ui_accept") or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
			accept_event()
			chosen.emit()

	## Buy is a filled, rounded button: brighter and ringed when marked. Cancel is only its word, underlined: gold
	## and underlined thicker when marked.
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var letters := int(clampf(size.y * 0.56, 10.0, 18.0))
		var base := (size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2.0
		if strong:
			var pill := StyleBoxFlat.new()
			pill.bg_color = Palette.LIT if has_focus() else Palette.LIT.darkened(0.25)
			pill.set_corner_radius_all(int(size.y / 2.0))
			pill.anti_aliasing = true
			if has_focus():
				pill.set_border_width_all(2)
				pill.border_color = Palette.TEXT
			draw_style_box(pill, Rect2(Vector2.ZERO, size))
			draw_string(font, Vector2(0.0, base), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, Palette.INK)
			return
		var ink := Palette.LIT if has_focus() else Palette.TEXT
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		draw_string(font, Vector2(0.0, base), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, ink)
		draw_line(Vector2((size.x - wide) / 2.0, base + 3.0), Vector2((size.x + wide) / 2.0, base + 3.0), ink, 2.0 if has_focus() else 1.0)


enum Tab { UPGRADES, MAINS, SUPPORTS, ARTIFACTS, SIDES, ENEMIES }

const TITLES: Array[String] = ["Upgrades", "Main skills", "Support skills", "Artifacts", "Secondary weapons", "Enemies"]
## Under the heading while a tab is open: what its cards are and how he comes by them.
const LINES: Array[String] = [
	"Souls buy these, and no fall takes them.",
	"Every hunt begins with one. Renown carves those you do not know.",
	"A hunt can turn up those you know. Renown carves the rest.",
	"Chests and champions have them. Renown buys a worn one.",
	"A level can offer one. It strikes by itself, beside your main rune.",
	"The dead you have met, and what to do about each.",
]
## A card among the others is never smaller than this share either: a tab with more of them than fit is scrolled.
const LEAST := 0.36
## How fast the cards follow the mark when a tab is scrolled.
const SCROLL := 14.0
## Room around the cards that is not cut off: for what leans out of one, and the label of a case.
const SHELF_ROOM := 30.0
## Between two cards, and between the tabs and the cards.
const GAP := 12.0
## A card among the others is never larger than this share of its full size.
const LARGEST := 0.6
## The column at the right for the card the mark is on.
const SHOWN_WIDE := 300.0
## A picture for each upgrade: one of RuneArt's.
const UPGRADE_PICTURES: Array[StringName] = [&"rest", &"mercy", &"relic_hide", &"rage", &"reach", &"tide", &"awl", &"relic_cloak", &"eye", &"mercy"]
## An upgrade's card is rarer the more of its ranks he has: none, some, half, all.
const UPGRADE_RANKS: Array[float] = [0.0, 0.01, 0.5, 1.0]
## A keeping in words, as Keeping counts them.
const KEPT_WORDS: Array[String] = ["plain", "worn", "mint"]

var inventory: Inventory
var tabs := MenuTabs.new(TITLES, 0.0)
## The cards lie on a sheet that slides under a window, where there are more of them than fit.
var _shelf := Control.new()
var _sheet := Control.new()
var _scroll := 0.0
var _scroll_most := 0.0
var _row_tall := 0.0
var _tab := -1
## The cards of the open tab, and what each is: an upgrade's place, a rune's or an artifact's id, an enemy's name.
var _cards: Array[DealtCard] = []
var _keys: Array = []
## Rows of things the mark walks, from the top to "Done".
var _lines: Array[Array] = []
## The card the mark is on, at full size, and what a click on it does.
var _shown := DealtCard.new()
var _says := Label.new()
var _on := 0
var _done := CarvedButton.new("Done")
## Under the shown card: buys it, carves it or makes it his main rune. Hidden where there is nothing to do.
var _buy := CarvedButton.new("Buy")
## Asked before he spends anything: Buy and Cancel, one over the other on the card he pressed among the others,
## which is dimmed under them. They stand in a box that follows that card, over the window the cards slide under.
## `_asking` is the place of the card he is asked about, -1 when he is not asked.
const ASK_IN := 0.22
const ASK_OUT := 0.16
const ASK_GAP := 10.0
## How fast the shake of a card that bursts dies, in pixels a second, and how fast what he owns counts down.
const SHAKE_FADE := 40.0
const COUNT_SPEED := 9.0
var _veil := ColorRect.new()
var _ask_box := Control.new()
var _ask_card: DealtCard
var _yes := AskTag.new("Buy", true)
var _no := AskTag.new("Cancel", false)
var _asking := -1
var _ask_from: Control
var _asked: Tween
var _shake := 0.0
## The thing whose card is turning away after he bought it: it keeps its old face until its back is up.
var _turning: Variant = null
## What the purse says he has: it counts down to what he has after he has paid.
var _souls_said := 0.0
var _renown_said := 0.0


func _init() -> void:
	super()
	heading = "Collection"
	content.clip_contents = false
	tabs.chosen.connect(show_tab)
	tabs.stepped.connect(step)
	content.add_child(tabs)
	_shelf.clip_contents = true
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.add_child(_sheet)
	content.add_child(_shelf)
	_shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown.focus_mode = Control.FOCUS_NONE
	_shown.lit = true
	content.add_child(_shown)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.add_theme_font_size_override(&"font_size", TypeScale.BODY)
	_says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_says)
	_done.chosen.connect(close)
	content.add_child(_done)
	_buy.height = TypeScale.CARVED_LIST
	_buy.chosen.connect(func() -> void: press(_on))
	content.add_child(_buy)
	_veil.color = Palette.dim()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.visible = false
	_ask_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_ask_box)
	_ask_box.add_child(_veil)
	for one: AskTag in [_yes, _no]:
		one.visible = false
		_ask_box.add_child(one)
	_yes.chosen.connect(_answer.bind(true))
	_no.chosen.connect(_answer.bind(false))
	_shown.backed.connect(_turned)
	_shown.jolted.connect(func(far: float) -> void:
		_shake = maxf(_shake, far * 2.0)
		Sound.play(&"power_up"))


## Opens on Done: Enter held from the menu buys nothing.
func open() -> void:
	super()
	_done.position = Vector2(0, content.size.y - _done.get_combined_minimum_size().y)
	_souls_said = inventory.souls
	_renown_said = inventory.renown
	show_tab(maxi(_tab, 0), false)
	_done.mark_quietly()


## One tab to the left or right, round at the ends.
func step(way: int) -> void:
	_unask()
	show_tab(wrapi(_tab + way, 0, TITLES.size()))


func _unhandled_input(event: InputEvent) -> void:
	# Esc takes back the question before it leaves the page.
	if visible and _asking >= 0 and event.is_action_pressed(&"ui_cancel"):
		_answer(false)
		get_viewport().set_input_as_handled()
		return
	super(event)
	if not visible:
		return
	for at: int in 2:
		if event.is_action_pressed([&"skill_3", &"skill_4"][at]):
			step(-1 if at == 0 else 1)
			get_viewport().set_input_as_handled()


## The wheel moves the cards a row at a time.
func _input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if visible and wheel != null and wheel.pressed and _scroll_most > 0.0 and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll = clampf(_scroll + (_row_tall if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN else -_row_tall), 0.0, _scroll_most)


func _process(delta: float) -> void:
	super(delta)
	# A card that bursts shakes the page, and what he paid is counted off his purse.
	_shake = maxf(0.0, _shake - SHAKE_FADE * delta)
	position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.0 and Settings.screen_effects else Vector2.ZERO
	if inventory != null and (not is_equal_approx(_souls_said, inventory.souls) or not is_equal_approx(_renown_said, inventory.renown)):
		_souls_said = move_toward(_souls_said, inventory.souls, maxf(1.0, absf(inventory.souls - _souls_said)) * COUNT_SPEED * delta)
		_renown_said = move_toward(_renown_said, inventory.renown, maxf(1.0, absf(inventory.renown - _renown_said)) * COUNT_SPEED * delta)
		_say_purse()
	if _ask_card != null and is_instance_valid(_ask_card) and _veil.visible:
		_ask_box.position = _ask_card.global_position - content.global_position + DealtCard.FACE * _ask_card.scale / 2.0
	_sheet.position.y = lerpf(_sheet.position.y, SHELF_ROOM - _scroll, 1.0 - exp(-SCROLL * delta))


## Lays out the cards of a tab. `marked` puts the mark on its first card.
func show_tab(tab: int, marked := true) -> void:
	_unask()
	_turning = null
	_tab = tab
	tabs.show_tab(tab)
	for card: DealtCard in _cards:
		_sheet.remove_child(card)
		card.queue_free()
	_cards.clear()
	_keys = keys_of(tab)
	var top := MenuTabs.HEIGHT + GAP + DealtCard.LABEL * 0.5
	var room := Vector2(content.size.x - SHOWN_WIDE - GAP, _done.position.y - GAP - top)
	var laid := fit(_keys.size(), room)
	var share: float = laid[0]
	var across: int = laid[1]
	var cell := DealtCard.FACE * share + Vector2(GAP, GAP)
	_shelf.position = Vector2(-SHELF_ROOM, top - SHELF_ROOM)
	# Nothing shows under the last whole line: Done stands there.
	_shelf.size = room + Vector2(SHELF_ROOM * 2.0, SHELF_ROOM + GAP / 2.0)
	_row_tall = cell.y
	_scroll = 0.0
	_scroll_most = maxf(0.0, ceili(_keys.size() / float(across)) * cell.y - GAP - room.y)
	_sheet.position = Vector2(SHELF_ROOM, SHELF_ROOM)
	hint = "More below: scroll, or walk down" if _scroll_most > 0.0 else ""
	_lines.clear()
	for i: int in _keys.size():
		var card := DealtCard.new()
		card.scale = Vector2.ONE * share
		card.position = Vector2(i % across, i / across) * cell
		card.focus_entered.connect(_mark.bind(i))
		card.chosen.connect(press.bind(i))
		_sheet.add_child(card)
		_cards.append(card)

		if i % across == 0:
			_lines.append([] as Array[Control])
		_lines[-1].append(card)
	_lines.append([_done, _buy] as Array[Control])
	_shown.position = Vector2(content.size.x - (SHOWN_WIDE + DealtCard.FACE.x) / 2.0, MenuTabs.HEIGHT + GAP + DealtCard.LABEL)
	_says.position = Vector2(content.size.x - SHOWN_WIDE, _shown.position.y + DealtCard.FACE.y + GAP)
	_says.size = Vector2(SHOWN_WIDE, 0)
	_on = 0
	_refresh()
	if marked and not _cards.is_empty():
		_cards[0].mark_quietly()


## How large `count` cards can lie in `room`, and how many of them side by side: [share of full size, across].
static func fit(count: int, room: Vector2) -> Array:
	var best := [0.0, 1]
	# Too many to lie here all at once: as many side by side as fit at the least size, and the rest further down.
	var least := maxi(1, floori((room.x + GAP) / (DealtCard.FACE.x * LEAST + GAP)))
	if ceili(count / float(least)) * (DealtCard.FACE.y * LEAST + GAP) - GAP > room.y:
		return [LEAST, least]
	for across: int in range(1, maxi(count, 1) + 1):
		var rows := ceili(maxi(count, 1) / float(across))
		var share := minf(minf((room.x + GAP) / across - GAP, DealtCard.FACE.x * LARGEST) / DealtCard.FACE.x,
			minf((room.y + GAP) / rows - GAP, DealtCard.FACE.y * LARGEST) / DealtCard.FACE.y)
		if share > best[0] + 0.001:
			best = [share, across]
	return best


## What a tab holds, in its order.
func keys_of(tab: int) -> Array:
	match tab:
		Tab.UPGRADES:
			return Array(Boons.offered())
		Tab.MAINS:
			return runes().filter(func(rune: Rune) -> bool: return rune.is_skill()).map(func(rune: Rune) -> StringName: return rune.id)
		Tab.SUPPORTS:
			return runes().filter(func(rune: Rune) -> bool: return not rune.is_skill()).map(func(rune: Rune) -> StringName: return rune.id)
		Tab.ARTIFACTS:
			return Array(artifacts())
		Tab.SIDES:
			return Array(Growth.SIDE)
	return Array(enemies())


## The card of the open tab for this thing, or null.
func card(key: Variant) -> DealtCard:
	var at := _keys.find(key)
	return _cards[at] if at >= 0 else null


## Whether he has this thing of a tab: an upgrade's first rank, a rune he knows, an artifact found, a weapon held, an
## enemy met.
func has(tab: int, key: Variant) -> bool:
	match tab:
		Tab.UPGRADES:
			return inventory.boons.ranks[key] > 0
		Tab.MAINS, Tab.SUPPORTS:
			return inventory.known.has(key)
		Tab.ARTIFACTS:
			return inventory.seen.has(key)
		Tab.SIDES:
			return has_held(key)
	return has_met(key)


## How many of a tab's things are his.
func count(tab: int) -> int:
	return keys_of(tab).filter(func(key: Variant) -> bool: return has(tab, key)).size()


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


## Left and right walk a line, round at its ends. Up and down go to what stands nearest on the line above or below.
func _link() -> void:
	for l: int in _lines.size():
		var row: Array = _lines[l].filter(func(stop: Control) -> bool: return stop.visible)
		for i: int in row.size():
			var stop: Control = row[i]
			stop.focus_neighbor_left = stop.get_path_to(row[wrapi(i - 1, 0, row.size())])
			stop.focus_neighbor_right = stop.get_path_to(row[wrapi(i + 1, 0, row.size())])
			stop.focus_neighbor_top = stop.get_path_to(_nearest(stop, _lines[wrapi(l - 1, 0, _lines.size())]))
			stop.focus_neighbor_bottom = stop.get_path_to(_nearest(stop, _lines[wrapi(l + 1, 0, _lines.size())]))


static func _nearest(from: Control, others: Array) -> Control:
	var best: Control = others[0]
	for other: Control in others:
		if other.visible:
			best = other
			break
	var middle := from.position.x + from.size.x * from.scale.x / 2.0
	for other: Control in others:
		if other.visible and absf(other.position.x + other.size.x * other.scale.x / 2.0 - middle) < absf(best.position.x + best.size.x * best.scale.x / 2.0 - middle):
			best = other
	return best


func _mark(at: int) -> void:
	_on = at
	# The line the mark is on comes into the window.
	var top := _cards[at].position.y
	_scroll = clampf(_scroll, top + _row_tall - GAP - (_shelf.size.y - SHELF_ROOM - GAP / 2.0), top)
	_scroll = clampf(_scroll, 0.0, _scroll_most)
	_show()


## Prints every card of the tab anew, and what he owns beside the heading.
func _refresh() -> void:
	_say_purse()
	for i: int in _cards.size():
		dress(_cards[i], _tab, _keys[i])
	line = "%d of %d.  %s" % [count(_tab), _keys.size(), LINES[_tab]]
	_show()
	queue_redraw()


func _is_turning(key: Variant) -> bool:
	return _turning != null and typeof(_turning) == typeof(key) and _turning == key


## The bought card's back is up: its new face is put on behind it.
func _turned() -> void:
	if _turning != null:
		_turning = null
		_refresh()


func _say_purse() -> void:
	var souls := ceili(_souls_said - 0.001)
	clear_purse()
	add_purse(&"soul", "%d %s" % [souls, "soul" if souls == 1 else "souls"], Palette.SOUL)
	add_purse(&"renown", "%d renown" % ceili(_renown_said - 0.001), Palette.RENOWN)


## The card the mark is on, at full size, and the line under it.
func _show() -> void:
	_shown.visible = not _keys.is_empty()
	_offer()
	_link()
	if _keys.is_empty():
		_says.text = ""
		return
	dress(_shown, _tab, _keys[_on])
	var said := says(_tab, _keys[_on])
	_says.text = said[0]
	# Never down into the button under it.
	_says.max_lines_visible = 1 if _buy.visible else -1
	_says.add_theme_color_override(&"font_color", said[1])


## What the button under the shown card does now: [its word, the price beside it, why he cannot], or [] for none.
func offer(tab: int, key: Variant) -> Array:
	match tab:
		Tab.UPGRADES:
			var price := inventory.boons.cost(key)
			if price == 0:
				return []
			var short := price - inventory.souls
			return ["Buy a rank", "%d %s" % [price, "soul" if price == 1 else "souls"], "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
		Tab.MAINS, Tab.SUPPORTS:
			var rune := RuneLibrary.find(key)
			if not inventory.known.has(key):
				var short := Inventory.rune_price(rune) - inventory.renown
				return ["Carve it", "%d renown" % Inventory.rune_price(rune), "Need %d more renown" % short if short > 0 else ""]
			if rune.is_skill() and key != inventory.main_rune:
				return ["Make it your main rune", "", ""]
		Tab.ARTIFACTS:
			if not inventory.seen.has(key):
				var short := Inventory.artifact_price(key) - inventory.renown
				return ["Buy it", "%d renown" % Inventory.artifact_price(key), "Need %d more renown" % short if short > 0 else ""]
	return []


func _offer() -> void:
	var offered := offer(_tab, _keys[_on]) if not _keys.is_empty() else []
	var marked := _buy.has_focus()
	_buy.visible = not offered.is_empty()
	if not offered.is_empty():
		_buy.custom_minimum_size = Vector2.ZERO
		_buy.trailing = offered[1] if offered[2] == "" else ""
		_buy.locked = offered[2]
		_buy.set_label(offered[0])
		_buy.size = _buy.get_combined_minimum_size()
		_buy.position = Vector2(content.size.x - SHOWN_WIDE / 2.0 - _buy.get_combined_minimum_size().x / 2.0, _done.position.y + (_done.size.y - _buy.get_combined_minimum_size().y) / 2.0)
	elif marked:
		_cards[_on].mark_quietly()


## Makes a card say all of one thing: which game it is of, its name, picture and words, and how rare it looks.
func dress(shown: DealtCard, tab: int, key: Variant) -> void:
	var mine: bool = has(tab, key) and not _is_turning(key)
	shown.face_down = not mine and tab > Tab.ARTIFACTS
	shown.aside = not mine and tab <= Tab.ARTIFACTS
	shown.kept = DealtCard.Kept.PLAINLY
	shown.tag = ""
	shown.held = ""
	shown.draw_window = Callable()
	# What it costs stands at the right end of its foot: only the number, after the picture of souls or renown.
	var offered := offer(tab, key) if not _is_turning(key) else []
	shown.price = str(str(offered[1]).to_int()) if not offered.is_empty() and offered[1] != "" else ""
	shown.price_coin = &"soul" if tab == Tab.UPGRADES else &"renown"
	match tab:
		Tab.UPGRADES:
			var boon: int = key
			var rank: int = inventory.boons.ranks[boon]
			var price := inventory.boons.cost(boon)
			shown.suit = DealtCard.Suit.RISE
			shown.title = Boons.ALL[boon][0]
			shown.body = Boons.gives(boon)
			shown.note = "Upgrade"
			shown.note_color = Palette.QUIET
			shown.color = Palette.SOUL
			# One he has no rank of keeps its picture in shadow.
			shown.picture = RuneArt.picture(UPGRADE_PICTURES[boon], Palette.SOUL) if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(RuneArt.picture(UPGRADE_PICTURES[boon], Palette.SOUL))
			shown.held = "%d of %d%s" % [rank, Boons.most(boon), "      Full" if price == 0 else ""]
			var share := float(rank) / Boons.most(boon)
			shown.rank = UPGRADE_RANKS.filter(func(from: float) -> bool: return share >= from).size() - 1
		Tab.MAINS, Tab.SUPPORTS:
			var rune := RuneLibrary.find(key)
			var prize := Loot.of_rune(rune)
			var chosen: bool = key == inventory.main_rune
			shown.suit = DealtCard.Suit.RUNE
			shown.title = rune.title
			shown.body = rune.description
			shown.note = HoardView.tag(prize)
			shown.note_color = Palette.QUIET
			shown.color = rune.color
			# One he does not know keeps its picture in shadow.
			shown.picture = RuneArt.texture(rune) if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(RuneArt.texture(rune))
			shown.held = "Your main rune" if chosen else ""
			shown.rank = 2 if mine else 0
			shown.kept = Keeping.look(inventory.best_of(Inventory.BEST_RUNE + key)) if mine else DealtCard.Kept.PLAINLY
			shown.note = Keeping.named(inventory.best_of(Inventory.BEST_RUNE + key), shown.note) if mine else shown.note
		Tab.ARTIFACTS:
			var prize := Loot.of_artifact(key)
			shown.suit = DealtCard.Suit.ARTIFACT
			shown.title = Artifacts.title(key)
			# One he does not have is shown as the worn card renown buys.
			var keeping := inventory.best_of(Inventory.BEST_ARTIFACT + key) if mine else Keeping.WORN
			shown.body = Artifacts.says_kept(key, keeping)
			shown.note = Keeping.named(keeping, HoardView.tag(prize))
			shown.kept = Keeping.look(keeping)
			shown.note_color = Palette.QUIET
			shown.color = Artifacts.tint(key)
			var art := RuneArt.picture(StringName("relic_%s" % key), Artifacts.tint(key))
			shown.picture = art if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(art)
			shown.rank = HoardView.rank_of(prize)
		Tab.SIDES:
			var rune := RuneLibrary.find(key)
			var grown: Array = Growth.EVOLVED[Growth.SIDE.find(key)]
			shown.suit = DealtCard.Suit.WEAPON
			shown.title = rune.title if mine else ""
			shown.body = "Strikes by itself at whatever is near. At its highest level it can become %s." % grown[0] if mine else ""
			var keeping := inventory.best_of(Inventory.SIDE + key)
			shown.tag = Keeping.named(keeping, "Weapon") if mine else ""
			shown.kept = Keeping.look(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.tag_color = rune.color
			shown.color = rune.color
			shown.picture = RuneArt.texture(rune) if mine else null
			shown.rank = 0
		Tab.ENEMIES:
			var title: String = key
			var boss := Level.BOSS_TITLES.find(title)
			var elite := Bestiary.tint(title) != Color.WHITE
			# One of the dead is a creature of the game the runes are from.
			shown.suit = DealtCard.Suit.RUNE
			shown.title = title if mine else ""
			shown.body = (Level.BOSS_WAYS[boss] if boss >= 0 else Bestiary.tip(title)) if mine else ""
			shown.note = ("Boss" if boss >= 0 else "Elite" if elite else "Enemy") if mine else ""
			shown.note_color = Palette.QUIET
			shown.color = Palette.GOLD if boss >= 0 else Bestiary.tint(title) if elite else Palette.ICE
			shown.picture = null
			if mine:
				shown.draw_window = _draw_dead.bind(Bestiary.picture(scene_of(title)), Bestiary.tint(title))
			shown.held = PreyMark.words(inventory, boss)[1] if mine and boss >= 0 else ""
			shown.rank = (2 if boss >= 0 else 1 if elite else 0) if mine else 0
	shown.queue_redraw()


## The picture of a card he does not have, in its window: only its shadow, so he wonders what it is.
static func _draw_shadow(canvas: CanvasItem, hole: Rect2, art: Texture2D) -> void:
	var side := minf(hole.size.x, hole.size.y) * 0.8
	canvas.draw_texture_rect(art, Rect2(hole.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false, Palette.INK)


## One of the dead in a card's window: as he stands, as large as it allows.
static func _draw_dead(canvas: CanvasItem, hole: Rect2, pieces: Array[Array], tint: Color) -> void:
	if pieces.is_empty():
		return
	var frame: Vector2 = (pieces[0][1] as Rect2).size
	var room := hole.size - Vector2(12, 12)
	var drawn := frame * minf(room.x / frame.x, room.y / frame.y)
	var into := Rect2(hole.get_center() - drawn / 2.0, drawn)
	for piece: Array in pieces:
		canvas.draw_texture_rect_region(piece[0], into, piece[1], tint)


## The line under the card the mark is on, and its colour: what a click does, or how he comes by it.
func says(tab: int, key: Variant) -> Array:
	match tab:
		Tab.UPGRADES:
			# With the button under it there is room for one short line, and the card says what a rank gives itself:
			# only what all his ranks give together is said here.
			if not offer(tab, key).is_empty():
				var all := StatMod.times(Boons.gives(key), inventory.boons.ranks[key]) if inventory.boons.ranks[key] >= 2 else ""
				return ["You have %s" % all if all != "" else "", Palette.SOUL]
			return ["%s\n%s" % [gives_text(key), soul_line(key)], Palette.SOUL]
		Tab.MAINS, Tab.SUPPORTS:
			if not inventory.known.has(key):
				return ["A bought card comes worn", Palette.RENOWN]
			# The button under it has room for one short line above it.
			if not offer(tab, key).is_empty():
				return ["Best held: %s" % KEPT_WORDS[inventory.best_of(Inventory.BEST_RUNE + key)], Palette.RENOWN]
			return ["%s\n%s" % [rune_line(RuneLibrary.find(key), inventory), best_words(Inventory.BEST_RUNE + key)], Palette.RENOWN]
		Tab.ARTIFACTS:
			return [best_words(Inventory.BEST_ARTIFACT + key) if has(tab, key) else "A bought card comes worn", Palette.RENOWN]
		Tab.SIDES:
			var grown: Array = Growth.EVOLVED[Growth.SIDE.find(key)]
			return ["%s\n%s: %s" % [best_words(Inventory.SIDE + key), grown[0], str(grown[2]).to_lower()] if has(tab, key) else "Not yet held. A level can offer a secondary weapon.", Palette.QUIET]
	return ["" if has(tab, key) else "Not yet met. You will know it when you see it.", Palette.QUIET]


## Which keeping of a card is the best he has held, in words.
func best_words(key: String) -> String:
	var kept := inventory.best_of(key)
	return "Best held: %s.%s" % [KEPT_WORDS[kept], "" if kept == Keeping.MINT else " A hunt can turn up one %s." % KEPT_WORDS[Keeping.above(kept)]]


## A click on a card of the open tab. What costs him souls or renown is asked first: Buy and Cancel come over the
## shown card. What he cannot pay for refuses, and making a rune his main rune costs nothing and is done at once.
func press(at: int) -> void:
	_unask()
	var offered := offer(_tab, _keys[at])
	if offered.is_empty():
		return
	if offered[1] == "":
		_spend(at)
	elif offered[2] != "":
		UiSound.deny()
	else:
		_ask(at)


## Buy and Cancel come in over the card he pressed, one after the other, and the mark is on Buy.
func _ask(at: int) -> void:
	_asking = at
	_ask_from = get_viewport().gui_get_focus_owner()
	_on = at
	_show()
	# The price stands on the card's own corner, and beside the button under the shown card.
	_ask_card = _cards[at]
	var face := DealtCard.FACE * _ask_card.scale
	_ask_box.position = _ask_card.global_position - content.global_position + face / 2.0
	var middle := Vector2.ZERO
	var rows: Array[AskTag] = [_yes, _no]
	_veil.position = -face / 2.0
	_veil.size = face
	_veil.visible = true
	_veil.modulate.a = 0.0
	if _asked != null:
		_asked.kill()
	_asked = create_tween().set_parallel()
	_asked.tween_property(_veil, "modulate:a", 1.0, ASK_IN)
	# Two tags of one size, inside the card's edges whatever its size.
	var tag := Vector2(clampf(face.x - 16.0, 60.0, 150.0), clampf(face.y * 0.17, 20.0, 34.0))
	var gap := tag.y * 0.3
	var fits := 1.0
	for i: int in rows.size():
		var row := rows[i]
		row.size = tag
		row.pivot_offset = tag / 2.0
		var off := (tag.y + gap) / 2.0
		var rest := Vector2(middle.x, middle.y + (-off if i == 0 else off)) - tag / 2.0
		row.visible = true
		row.modulate.a = 0.0
		row.scale = Vector2.ONE * fits * 0.5
		row.position = rest + Vector2(0, 26)
		row.focus_neighbor_top = row.get_path_to(rows[1 - i])
		row.focus_neighbor_bottom = row.get_path_to(rows[1 - i])
		row.focus_neighbor_left = row.get_path_to(row)
		row.focus_neighbor_right = row.get_path_to(row)
		# Each pops up a little past its place and settles, the second a moment after the first.
		_asked.tween_property(row, "modulate:a", 1.0, ASK_IN * 0.6).set_delay(i * 0.07)
		_asked.tween_property(row, "scale", Vector2.ONE * fits, ASK_IN).set_delay(i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_asked.tween_property(row, "position", rest, ASK_IN).set_delay(i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.play(&"card_deal")
	_yes.grab_focus()


## He chose Buy or Cancel. Buy swells and is gone as the card begins to turn; Cancel lets both sink away.
func _answer(buys: bool) -> void:
	if _asking < 0:
		return
	var at := _asking
	_asking = -1
	if _asked != null:
		_asked.kill()
	_asked = create_tween().set_parallel()
	_asked.tween_property(_veil, "modulate:a", 0.0, ASK_OUT)
	for row: AskTag in [_yes, _no]:
		var chosen := buys and row == _yes
		_asked.tween_property(row, "modulate:a", 0.0, ASK_OUT)
		_asked.tween_property(row, "scale", row.scale * (1.5 if chosen else 0.8), ASK_OUT).set_ease(Tween.EASE_OUT)
		if not chosen:
			_asked.tween_property(row, "position:y", row.position.y + 20.0, ASK_OUT)
	_asked.chain().tween_callback(_hide_ask)
	# The mark goes back to where it was before the buttons take it with them.
	var back := _ask_from if _ask_from != null and is_instance_valid(_ask_from) and _ask_from.is_inside_tree() else _cards[at] as Control
	if back is CarvedButton:
		(back as CarvedButton).mark_quietly()
	elif back is ChoiceCard:
		(back as ChoiceCard).mark_quietly()
	if buys:
		_spend(at)
		if not back.visible:
			_cards[at].mark_quietly()
	else:
		UiSound.back()


func _hide_ask() -> void:
	_veil.visible = false
	_yes.visible = false
	_no.visible = false


## Takes the question back at once, with no show: the tab is changed, or another card pressed.
func _unask() -> void:
	if _asking < 0:
		return
	_asking = -1
	if _asked != null:
		_asked.kill()
	_hide_ask()
	if _yes.has_focus() or _no.has_focus():
		_done.mark_quietly()


## Buys an upgrade, carves a rune or makes it his main rune, buys an artifact: what `press` was asked for.
func _spend(at: int) -> void:
	match _tab:
		Tab.UPGRADES:
			buy(_keys[at])
		Tab.MAINS, Tab.SUPPORTS:
			press_rune(_keys[at])
		Tab.ARTIFACTS:
			if inventory.seen.has(_keys[at]):
				return
			if not inventory.buy_artifact(_keys[at]):
				UiSound.deny()
				return
			Sound.play(&"equip")
			_bought(_keys[at], true)


func buy(boon: int) -> void:
	var first: bool = inventory.boons.ranks[boon] == 0
	if not inventory.buy_boon(boon):
		UiSound.deny()
		return
	Sound.play(&"equip")
	_bought(boon, first)


## Carves a rune he does not know, or makes a skill he knows his main rune.
func press_rune(id: StringName) -> void:
	var first := not inventory.known.has(id)
	if first:
		if not inventory.learn_rune(id):
			UiSound.deny()
			return
	elif id == inventory.main_rune or not inventory.choose_main(id):
		return
	# One that becomes his sounds when it turns over.
	Sound.play(&"equip" if first else &"power_up")
	_bought(id, first)


## Its card says the new price, or what he can do with it now, and is struck by light. One that has just become
## his (`first`) lies on its back a moment and turns over: only then is its picture seen.
func _bought(key: Variant, first: bool) -> void:
	if first:
		_turning = key
	_refresh()
	var bought := card(key)
	if first:
		_shown.unlock()
		if bought != null:
			bought.unlock()
		return
	if bought != null:
		bought.burst(bought.rank)
	_shown.struck = 1.0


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


## What a click on this rune does, or what stands between him and it.
static func rune_line(rune: Rune, bag: Inventory) -> String:
	if bag.known.has(rune.id):
		if not rune.is_skill():
			return "You know it: a hunt can turn it up"
		return "Your main rune: every hunt begins with it" if rune.id == bag.main_rune else "Click to make it your main rune"
	var price := Inventory.rune_price(rune)
	return "Click to carve it for %d renown" % price if bag.renown >= price else "%d more renown carves it" % (price - bag.renown)


## His records in one line. Only those he has.
static func record_words(records: Dictionary) -> String:
	var said: PackedStringArray = ["Hunts %d" % records["runs"], "Won %d" % records["wins"]]
	if int(records["deepest"]) > 0:
		said.append("Deepest stage cleared %d" % records["deepest"])
	return "     ".join(said)


func _draw() -> void:
	super()
	if inventory == null or _tab < 0:
		return
	# Beside Done: the card at the right has the corner to itself.
	var records := record_words(inventory.records)
	TitleCard.draw_text(self, records, content.position + Vector2(_done.size.x + 40.0, content.size.y - 12.0), TypeScale.BODY, Palette.GOLD, TypeScale.outline_of(TypeScale.BODY))
