class_name RuneStoneView
extends StationView
## Carves runes he does not know yet, and is where he chooses the skill rune his hunts begin with.
## A hunt turns up only that rune and the known supports that feed it.

## The height the list has, from under the renown down to the words in the corner.
const ROOM := 464.0
## What the list leaves between two rows.
const GAP := 6.0
## And when the rows no longer fit at full height.
const TIGHT_GAP := 2.0
## How wide the list's window is, its scroll bar included.
const WIDE := 780.0
## No row stands lower than its words, however low it is asked to be.
const LEAST_ROW := 24.0

var _menu: MenuList
## The second column, when one would have to scroll. Null when one holds them all.
var _menu2: MenuList
## How wide a column is when there are two, and the size of its words.
const COLUMN := 385.0
const COLUMN_FONT := 14
## The list scrolls when he has more runes left to carve than the stone has room for.
var _scroll: ScrollContainer
## "Done" stands under the list and never scrolls away.
var _done: MenuList
## What the rune under the pointer does, so a locked one is something to want.
var _card := HoverCard.new()
## The rune each row carves, for the tests.
var _shown: Dictionary[Button, Rune] = {}
## The skill runes he knows, in a row at the top right: a click makes one his main rune.
var _mains: HBoxContainer
## The rune each of them is.
var _main_of: Dictionary[Button, Rune] = {}
## Where that row begins, and how large a rune stands in it.
const MAINS_AT := Vector2(880, 150)
const MAIN_SIZE := 38.0


func _init() -> void:
	super()
	_title = "Rune stone"
	_line = "Renown carves new runes. Choose your main rune: a hunt turns up only the supports you know that feed it."
	add_child(_card)


func _draw() -> void:
	super()
	RuneArt.draw_count(self, &"renown", "%d renown" % inventory.renown, Vector2(80, 172), 26, Station.RUNE, 5)
	var known := "You know %d of %d runes" % [inventory.known.size(), RuneLibrary.all().size()]
	TitleCard.draw_text(self, known, Vector2(320, 172), 18, QUIET, 4)
	if _scroll != null and _done != null:
		var words := more_words(_scroll.scroll_vertical, _menu.size.y - _scroll.size.y)
		if words != "":
			TitleCard.draw_text(self, words, Vector2(470, _done.position.y + 17.0), 15, QUIET, 4)
	var chosen := RuneLibrary.find(inventory.main_rune)
	TitleCard.draw_text(self, "Main rune: %s" % chosen.title, Vector2(600, 172), 18, chosen.color, 4)
	if _mains != null:
		for button: Button in _mains.get_children():
			var frame := Rect2(_mains.position + button.position, button.size).grow(2.0)
			if _main_of[button].id == inventory.main_rune:
				draw_rect(frame, Station.RUNE, false, 2.0)
			elif button.has_focus():
				draw_rect(frame, Color(QUIET, 0.9), false, 1.0)


func _refresh() -> void:
	var focused := _menu.get_children().find(get_viewport().gui_get_focus_owner()) if _menu != null else -1
	if _scroll != null:
		_scroll.queue_free()
		_done.queue_free()
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(80, 196)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.get_v_scroll_bar().value_changed.connect(func(_to: float) -> void: queue_redraw())
	add_child(_scroll)
	var unknown := in_order(RuneLibrary.all().filter(func(rune: Rune) -> bool: return not inventory.known.has(rune.id)))
	var two := columns(unknown.size()) == 2
	# With two columns the first holds the larger half, and the rows are counted as one column's.
	var first := int(ceil(unknown.size() / 2.0)) if two else unknown.size()
	var rows := first + 1
	var fit := row_fit(rows)
	if two:
		fit.y = mini(fit.y, COLUMN_FONT)
	_menu = MenuList.new()
	_menu2 = MenuList.new() if two else null
	var lists: Array[MenuList] = [_menu]
	if two:
		var side_by_side := HBoxContainer.new()
		side_by_side.add_theme_constant_override("separation", 0)
		_scroll.add_child(side_by_side)
		side_by_side.add_child(_menu)
		side_by_side.add_child(_menu2)
		lists.append(_menu2)
	else:
		_scroll.add_child(_menu)
	for list: MenuList in lists:
		list.add_theme_constant_override("separation", int(gap_fit(rows)))
		list.row_height = fit.x
		list.font_size = fit.y
	_shown.clear()
	_card.visible = false
	var main_focused := _mains.get_children().find(get_viewport().gui_get_focus_owner()) if _mains != null else -1
	if _mains != null:
		_mains.queue_free()
	_main_of.clear()
	_mains = HBoxContainer.new()
	_mains.position = MAINS_AT
	_mains.add_theme_constant_override("separation", 8)
	add_child(_mains)
	for skill: Rune in RuneLibrary.known_skills(inventory.known):
		var pick := Button.new()
		pick.flat = true
		pick.icon = RuneArt.texture(skill)
		pick.expand_icon = true
		pick.custom_minimum_size = Vector2(MAIN_SIZE, MAIN_SIZE)
		pick.modulate = Color.WHITE if skill.id == inventory.main_rune else Color(1, 1, 1, 0.55)
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick.pressed.connect(_choose.bind(skill.id))
		_main_of[pick] = skill
		pick.mouse_entered.connect(_point_at.bind(pick))
		pick.focus_entered.connect(_point_at.bind(pick))
		pick.mouse_exited.connect(_point_away.bind(pick))
		pick.focus_exited.connect(_point_away.bind(pick))
		pick.focus_entered.connect(queue_redraw)
		pick.focus_exited.connect(queue_redraw)
		_mains.add_child(pick)
	_scroll.size = Vector2(WIDE, list_room(fit.x, gap_fit(rows)))
	_done = MenuList.new()
	_done.add_theme_constant_override("separation", int(gap_fit(rows)))
	_done.row_height = fit.x
	_done.font_size = fit.y
	add_child(_done)
	if unknown.is_empty():
		_menu.add_heading("Every rune is carved.", 20)
	for at: int in unknown.size():
		var rune := unknown[at]
		var button := (_menu if at < first else _menu2).add_item(text_of(rune, two), _carve.bind(rune.id))
		button.custom_minimum_size.x = COLUMN if two else 760.0
		button.clip_text = two
		button.icon = RuneArt.texture(rune)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 22)
		button.add_theme_constant_override("h_separation", 10)
		RuneArt.price_tag(button, &"renown", inventory.renown < Inventory.rune_price(rune))
		_shown[button] = rune
		button.mouse_entered.connect(_point_at.bind(button))
		button.focus_entered.connect(_point_at.bind(button))
		button.mouse_exited.connect(_point_away.bind(button))
		button.focus_exited.connect(_point_away.bind(button))
		if inventory.renown < Inventory.rune_price(rune):
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_entered.disconnect(button.grab_focus)
			button.mouse_default_cursor_shape = Control.CURSOR_ARROW
			button.add_theme_color_override("font_disabled_color", Color(QUIET, 0.5))
	var done := _done.add_item("Done", close)
	_menu.resized.connect(_place_done)
	_place_done()
	_link_done.call_deferred(done)
	if main_focused >= 0 and main_focused < _mains.get_child_count():
		(_mains.get_child(main_focused) as Button).grab_focus()
	elif not two and focused >= 0 and focused < _menu.get_child_count() and _menu.get_child(focused) is Button and not (_menu.get_child(focused) as Button).disabled:
		(_menu.get_child(focused) as Button).grab_focus()
	else:
		done.grab_focus()
	move_child(_card, -1)
	queue_redraw()


func _point_at(button: Button) -> void:
	if _main_of.has(button):
		var skill := _main_of[button]
		# Under the row, so the card covers neither the row nor the name of the rune he has chosen.
		_card.show_card(Rect2(_mains.position + Vector2(-HoverCard.GAP, MAIN_SIZE + 10.0), Vector2.ZERO), skill.title, skill.color,
			BuildText.rune(skill, -1, inventory.bracer, main_line(skill.id == inventory.main_rune)), RuneArt.texture(skill), true)
		return
	var rune := _shown[button]
	# Beside the whole list when it has two columns, so the card of a rune on the left never lies over the right.
	var beside := Rect2(button.global_position - global_position, button.size)
	if _menu2 != null:
		beside = Rect2(_scroll.position.x, beside.position.y, COLUMN * 2.0, beside.size.y)
	_card.show_card(beside, rune.title, rune.color,
		BuildText.rune(rune, -1, inventory.bracer, price_line(rune, inventory.renown)), RuneArt.texture(rune))


## "Done" right under the last row, or under the list's window when the rows run past it.
func _place_done() -> void:
	_done.position = Vector2(_scroll.position.x, _scroll.position.y + minf(_menu.size.y, _scroll.size.y) + gap_fit(_menu.get_child_count() + 1))
	queue_redraw()


## Up from "Done" is the last rune he can carve and down from that is "Done", and the ends meet, as in one list.
func _link_done(done: Button) -> void:
	if not is_instance_valid(done) or not is_instance_valid(_menu):
		return
	_link_rest(done)
	_link_mains(done)


## The row of main runes is reached with left from "Done"; down or right past its end leads back to it.
func _link_mains(done: Button) -> void:
	if _mains == null or _mains.get_child_count() == 0:
		return
	var picks := _mains.get_children()
	for at: int in picks.size():
		var pick: Button = picks[at]
		pick.focus_neighbor_left = pick.get_path_to(picks[at - 1] if at > 0 else done)
		pick.focus_neighbor_right = pick.get_path_to(picks[at + 1] if at < picks.size() - 1 else done)
		pick.focus_neighbor_bottom = pick.get_path_to(done)
		pick.focus_neighbor_top = pick.get_path_to(done)
	done.focus_neighbor_left = done.get_path_to(picks[0])


func _link_rest(done: Button) -> void:
	var open := _menu.stops()
	if _menu2 == null:
		if open.is_empty():
			return
		done.focus_neighbor_top = done.get_path_to(open[-1])
		open[-1].focus_neighbor_bottom = open[-1].get_path_to(done)
		done.focus_neighbor_bottom = done.get_path_to(open[0])
		open[0].focus_neighbor_top = open[0].get_path_to(done)
		return
	# Two columns: every step is named, as the engine's own search for the nearest row crosses columns.
	var columns: Array = [open, _menu2.stops()]
	for column: Array in columns:
		for at: int in column.size():
			var row: Control = column[at]
			var above: Control = done if at == 0 else column[at - 1]
			var below: Control = done if at == column.size() - 1 else column[at + 1]
			row.focus_neighbor_top = row.get_path_to(above)
			row.focus_neighbor_bottom = row.get_path_to(below)
	for side: int in 2:
		var here: Array = columns[side]
		var there: Array = columns[1 - side]
		for row: Control in here:
			var across := beside_row(row, there)
			# At the outer edge a step outward stays where it is.
			var inward := across if across != null else row
			if side == 0:
				row.focus_neighbor_right = row.get_path_to(inward)
				row.focus_neighbor_left = row.get_path_to(row)
			else:
				row.focus_neighbor_left = row.get_path_to(inward)
				row.focus_neighbor_right = row.get_path_to(row)
	var first: Array = columns[0] if not (columns[0] as Array).is_empty() else columns[1]
	if first.is_empty():
		return
	done.focus_neighbor_top = done.get_path_to(first[-1])
	done.focus_neighbor_bottom = done.get_path_to(first[0])
	done.focus_neighbor_left = done.get_path_to(done)
	var right: Array = columns[1]
	done.focus_neighbor_right = done.get_path_to(right[-1] if not right.is_empty() else done)


## The row of the other column that stands nearest in height to this one, or null when that column has none to stop on.
static func beside_row(row: Control, others: Array) -> Control:
	var best: Control = null
	for other: Control in others:
		if best == null or absf(other.position.y - row.position.y) < absf(best.position.y - row.position.y):
			best = other
	return best


func _point_away(button: Button) -> void:
	if not button.has_focus() and not button.is_hovered():
		_card.visible = false


## How high a row is and how large its words, so that many rows, "Done" among them, all stand on the screen:
## full height while they fit, closer as he has more runes left to carve.
static func row_fit(rows: int) -> Vector2i:
	var height := clampi(int(ROOM / maxi(rows, 1) - gap_fit(rows)), 18, 46)
	return Vector2i(height, clampi(int(height * 0.72), 14, 26))


## One column while the rows stand at a readable height, two when one column would have to scroll.
static func columns(runes: int) -> int:
	var rows := runes + 1
	return 1 if rows * (LEAST_ROW + TIGHT_GAP) <= ROOM else 2


## The order the stone lists runes in: the skills first, as they change a hunt the most, then the supports,
## each kind in the order the game has them.
static func in_order(runes: Array[Rune]) -> Array[Rune]:
	var skills := runes.filter(func(rune: Rune) -> bool: return rune.is_skill())
	return skills + runes.filter(func(rune: Rune) -> bool: return not rune.is_skill())


## What tells him the list runs on past its window, where it has been scrolled to and how far it can go.
static func more_words(scrolled: float, hidden: float) -> String:
	if hidden <= 1.0:
		return ""
	if scrolled <= 1.0:
		return "More runes below"
	return "More runes above" if scrolled >= hidden - 1.0 else "More runes above and below"


## The height of the list's window: the stone's room less the row "Done" stands on.
static func list_room(row: float, gap: float) -> float:
	return ROOM - maxf(row, LEAST_ROW) - gap


static func gap_fit(rows: int) -> float:
	return GAP if rows * (46.0 + GAP) <= ROOM else TIGHT_GAP


## What a click on a known skill rune does.
static func main_line(chosen: bool) -> String:
	return "Your main rune: every hunt begins with it" if chosen else "Click to make it your main rune"


## What stands between him and this rune.
static func price_line(rune: Rune, renown: int) -> String:
	var price := Inventory.rune_price(rune)
	if renown >= price:
		return "Click to carve it for %d renown" % price
	return "%d more renown carves it" % (price - renown)


## One line a rune: its name, what kind it is, what it does in a word or two, and its price. Renown's picture follows it.
## `short` leaves the kind out, for a narrow column: the skills stand first, and the card names the kind.
static func text_of(rune: Rune, short := false) -> String:
	if short:
		return "%s  -  %s  -  %d" % [rune.title, rune.short.to_lower(), Inventory.rune_price(rune)]
	return "%s  -  %s: %s  -  %d" % [rune.title, "skill" if rune.is_skill() else "support", rune.short.to_lower(), Inventory.rune_price(rune)]


func _choose(id: StringName) -> void:
	if id != inventory.main_rune and inventory.choose_main(id):
		Sound.play(&"power_up")
	_refresh()


func _carve(id: StringName) -> void:
	if inventory.learn_rune(id):
		Sound.play(&"power_up")
	_refresh()
