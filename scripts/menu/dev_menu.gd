class_name DevMenu
extends Control
## Turns the numbers of a run while it is played, to find out what makes its start fun. P or F1 opens it.
## Small pages under one bar, as the menus of the bracer and the stats have: Q and E go between them. Each is a list
## with pictures, and beside it a panel that explains the one pointed at: what it does, and what it comes to now.
## A change holds at once, for him and for the dead that stand there; the rows with a star wait for the next stage.
## All of it is written to balance.cfg in the project (BalanceFile.save), and Copy puts it into words to send.

enum Page { RUNES, ARTIFACTS, UPGRADES, PLAYER, ENEMIES, STAGES, TOOLS }

const KEYS: Array[Key] = [KEY_P, KEY_F1]
const TITLES: Array[String] = ["Runes", "Artifacts", "Upgrades", "Player", "Enemies", "Stages", "Tools"]
const LINES: Array[String] = [
	"Choose a place on the left, then the rune that goes in it. Every number of the rune is on the right.",
	"Click to start with one, click again to put it away. On: chests can offer it. Off: never. A star: needs level ups.",
	"What you gain at each level, and how levels, rarity and side weapons work.",
	"You yourself. What your attack does is on the Runes page, in your main rune.",
	"Choose an enemy, then turn its numbers on the right. Later phases add to them (Stages page).",
	"How long a run is, how many enemies there are, and what lies on the floor.",
	"Things to do in the run you are in.",
]
const HINT := "Gold: changed      *  from the next stage or restart"
const TAB_WIDTH := 132.0
## The box all is laid out in, in the middle of the window, and where the lists and the panel stand in it.
const BOX := Vector2(1280, 720)
const LEFT := 48.0
const RIGHT := 1232.0
const TOP := 98.0
const END := 672.0
const GAP := 20.0
const ICON := 40.0
const BIG_ICON := 84.0
## The picture in the panel of a page whose things have many numbers.
const SMALL_ICON := 48.0
const ROW := 52.0
## A row in the panel itself.
const OWN_ROW := 44.0
## The same with no picture, where there can be eight of them.
const SLIM_ROW := 31.0
## Seconds the mouse must stay on a rune or artifact before the panel is about it: on its way there it goes over others.
const REST := 0.2
## How wide the five places of runes are.
const PLACES := 256.0
## Room for the bar that scrolls a list.
const BAR := 14.0
## Seconds between looks for something to save.
const SAVE_EACH := 0.5
## Artifacts about experience and finds: a run has none of that unless its levels are on.
const NEEDS_LEVELS: Array[StringName] = [&"mead", &"bargain", &"draupnir", &"ring"]
const HEALTH_COLOR := Palette.DANGER
const FOE_COLOR := Palette.BETTER
const STEEL := Palette.ICE
## A picture for each number and each thing to do: one of RuneArt's, and its colour.
const PICTURES: Dictionary[StringName, Array] = {
	&"crit": [&"eye", Palette.GOLD],
	&"support_gain": [&"weight", Palette.RENOWN], &"artifact_gain": [&"weight", Palette.GOLD],
	&"levels": [&"relic_mead", Palette.RENOWN], &"shards": [&"soul", Palette.RENOWN], &"rarity": [&"renown", Palette.GOLD], &"side": [&"volley", STEEL],
	&"might": [&"rage", Palette.DANGER], &"hide": [&"rest", HEALTH_COLOR], &"eye": [&"eye", Palette.GOLD], &"wind": [&"haste", STEEL],
	&"stride": [&"relic_horseshoe", STEEL], &"blood": [&"mercy", HEALTH_COLOR], &"grit": [&"relic_hide", Palette.LIT], &"breadth": [&"reach", Palette.RENOWN],
	&"health": [&"rest", HEALTH_COLOR], &"run_speed": [&"relic_horseshoe", STEEL],
	&"dodges": [&"relic_cloak", Palette.RENOWN], &"dodge_wait": [&"haste", Palette.RENOWN],
	&"foe_health": [&"rest", FOE_COLOR], &"spikes": [&"awl", HEALTH_COLOR], &"shock": [&"tide", Palette.GOLD], &"touch_reach": [&"relic_claw", FOE_COLOR], &"touch_share": [&"relic_claw", HEALTH_COLOR], &"boss_touch": [&"crown", FOE_COLOR], &"boss_near": [&"haste", FOE_COLOR], &"boss_far": [&"volley", Palette.DANGER], &"foe_damage": [&"relic_claw", FOE_COLOR], &"foe_speed": [&"haste", FOE_COLOR], &"pack": [&"volley", FOE_COLOR],
	&"spear_reach": [&"hrim", STEEL], &"spear_heavy": [&"hrim", Palette.DANGER], &"spear_charge": [&"relic_hourglass", STEEL], &"spear_spin": [&"maw", STEEL], &"spear_spin_reach": [&"reach", STEEL], &"spear_throw": [&"volley", STEEL], &"spear_throw_reach": [&"recall", STEEL],
	&"length": [&"relic_boot", Palette.LIT], &"round_health": [&"rest", FOE_COLOR], &"round_damage": [&"relic_claw", FOE_COLOR], &"round_pack": [&"volley", FOE_COLOR], &"champions": [&"crown", STEEL], &"champion_health": [&"rest", Palette.GOLD], &"lords_most": [&"crown", FOE_COLOR], &"patches": [&"tide", STEEL], &"lava_damage": [&"pyre", HEALTH_COLOR], &"lava_foes": [&"pyre", FOE_COLOR], &"lava_wait": [&"haste", Palette.DANGER], &"lava_speed": [&"relic_horseshoe", Palette.DANGER], &"plates": [&"awl", STEEL], &"monuments": [&"relic_mask", STEEL], &"chests": [&"relic_draupnir", Palette.RENOWN], &"boss_runes": [&"crown", Palette.GOLD], &"fights": [&"volley", Palette.LIT], &"round_fights": [&"volley", STEEL], &"shrine_chance": [&"soul", FOE_COLOR], &"shrine_price": [&"mercy", Palette.DANGER], &"mud_speed": [&"relic_boot", Palette.WORSE], &"mud_dodge": [&"relic_cloak", Palette.WORSE], &"mud_time": [&"relic_hourglass", Palette.WORSE], &"soak_time": [&"relic_hourglass", STEEL], &"soak_lightning": [&"tide", Palette.GOLD], &"soak_fire": [&"tide", Palette.DANGER], &"minutes": [&"relic_hourglass", Palette.GOLD],
	&"spring_share": [&"mercy", Palette.BETTER], &"spring_chance": [&"mercy", STEEL], &"spring_more": [&"mercy", HEALTH_COLOR],
	&"go": [&"relic_boot", Palette.LIT], &"deathless": [&"relic_brisingamen", Palette.GOLD], &"level_ups": [&"relic_mead", Palette.GOLD],
	&"heal": [&"mercy", HEALTH_COLOR], &"kill_all": [&"claim", FOE_COLOR], &"kill_boss": [&"crown", Palette.GOLD], &"crown": [&"renown", Palette.GOLD], &"teach": [&"eye", Palette.LIT], &"restart": [&"recall", STEEL], &"copy": [&"renown", STEEL], &"reset": [&"maw", Palette.DANGER],
}


## A picture that is drawn by whoever made it.
class Icon extends Control:
	var paint: Callable

	func _init(p_paint: Callable, side: float) -> void:
		paint = p_paint
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self, Rect2(Vector2.ZERO, size))


## True while it is open: the map, which shows and hides itself, stays away.
static var shown := false

var main: Main
var tabs := MenuTabs.new(TITLES, TAB_WIDTH)
var _tab := 0
var _page: Control
## What is said at the foot, about the last thing done.
var _said: Label
## The panel: the picture and name of the one told about, what it does, controls of its own, and what it comes to now.
var _picture: Control
var _title: Label
var _does: Label
var _own: VBoxContainer
## Puts the numbers of the rune, artifact or upgrade in the panel back to what they ship as.
var _back: Button
var _undo := Callable()
## The row the mouse has just come to.
var _resting: Control
var _now: Label
var _told := Callable()
## The row told about, which is lit.
var _lit: Control
## What is told about each control of the page.
var _about: Dictionary[Control, Callable] = {}
## Called after every change, to write what stands on the page anew.
var _rewrite: Array[Callable] = []
var _save_in := SAVE_EACH
## The place a rune is chosen for: 0 for the main one, then the supports.
var _place := 0
## The enemy whose numbers stand in the panel.
var _foe: StringName = &"draugr"
## The list that scrolls, and how far down each page's was.
var _list: ScrollContainer
var _scrolled: Dictionary[int, int] = {}
var _hidden: Array[CanvasItem] = []


static func is_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and KEYS.has(key.physical_keycode)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(tabs)
	tabs.chosen.connect(show_tab)
	tabs.stepped.connect(step)


func _exit_tree() -> void:
	shown = false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())


func open() -> void:
	move_to_front()
	if not visible:
		# The game's own words and map would show through.
		for node: Node in get_tree().get_nodes_in_group(ScreenFrame.HUD_GROUP):
			if node is CanvasItem and (node as CanvasItem).visible:
				(node as CanvasItem).visible = false
				_hidden.append(node as CanvasItem)
	visible = true
	shown = true
	_fill()


## Q and E go a page to the left and to the right, as in the other menus. True when the key was one of them.
func handle(event: InputEvent) -> bool:
	for at: int in 2:
		if event.is_action_pressed([&"skill_3", &"skill_4"][at]):
			step(-1 if at == 0 else 1)
			return true
	return false


func step(way: int) -> void:
	show_tab(wrapi(_tab + way, 0, TITLES.size()))


## Written as it is turned, so that nothing is lost however the game is closed. Only a change is written.
func _process(delta: float) -> void:
	if not visible:
		return
	_save_in -= delta
	if _save_in <= 0.0:
		_save()


func _save() -> void:
	_save_in = SAVE_EACH
	if not BalanceFile.save():
		_said.text = "Not saved: balance.cfg cannot be %s." % ("read" if BalanceFile.unreadable else "written")


func close() -> void:
	_settle()
	visible = false
	shown = false
	for node: CanvasItem in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	_save()
	get_tree().paused = false


## A number still being typed holds when its field is left.
func _settle() -> void:
	var held := get_viewport().gui_get_focus_owner()
	if held is LineEdit and is_ancestor_of(held):
		held.release_focus()


func show_tab(tab: int) -> void:
	if tab == _tab:
		return
	_settle()
	UiSound.move()
	_tab = tab
	_fill.call_deferred()


func _fill() -> void:
	if _page != null:
		if _list != null:
			_scrolled[_page.get_meta(&"tab")] = _list.scroll_vertical
		remove_child(_page)
		_page.queue_free()
	_rewrite.clear()
	_about.clear()
	_lit = null
	_list = null
	_told = Callable()
	tabs.show_tab(_tab)
	_page = Control.new()
	_page.set_meta(&"tab", _tab)
	_page.position = Vector2(roundf((size.x - BOX.x) / 2.0), 0.0)
	_page.size = BOX
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var line := _words(LINES[_tab], TypeScale.BODY, Palette.QUIET)
	line.position = Vector2(LEFT, 60)
	_page.add_child(line)
	var hint := _words(HINT, TypeScale.SMALL, Palette.QUIET)
	hint.position = Vector2(RIGHT - TitleCard.width_of(HINT, TypeScale.SMALL), 684)
	_page.add_child(hint)
	_said = _words("", TypeScale.BODY, Palette.BETTER)
	_said.position = Vector2(LEFT, 682)
	_page.add_child(_said)
	match _tab:
		Page.RUNES:
			_fill_runes()
		Page.ARTIFACTS:
			_fill_artifacts()
		Page.UPGRADES:
			_fill_upgrades()
		Page.ENEMIES:
			_fill_enemies()
		Page.TOOLS:
			_fill_tools()
		_:
			_add_panel(690.0)
			var rows := _add_list(LEFT, 690.0 - GAP)
			for number: Array in Balance.NUMBERS:
				if number[1] == TITLES[_tab]:
					_add_number(rows, number)
			_start(rows.get_child(0))
	if _list != null:
		_scroll_back.call_deferred(_list, _scrolled.get(_tab, 0))


func _scroll_back(list: ScrollContainer, to: int) -> void:
	if is_instance_valid(list) and to > 0:
		list.scroll_vertical = to


## The first thing told on a page, and where the arrow keys start.
func _start(row: Control) -> void:
	_about[row].call()
	var first: Control = row if row.focus_mode == Control.FOCUS_ALL else row.find_child("Slider", true, false)
	if first != null:
		_focus.call_deferred(first)


## Unless the page has gone in the meantime.
func _focus(one: Control) -> void:
	if is_instance_valid(one) and one.is_visible_in_tree():
		one.grab_focus()


## A list from one side to the other that scrolls when it is longer than the page.
func _add_list(from: float, to: float, top := TOP) -> VBoxContainer:
	_list = ScrollContainer.new()
	_list.position = Vector2(from, top)
	_list.size = Vector2(to - from, END - top)
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.follow_focus = true
	_page.add_child(_list)
	return _column(_list, to - from - BAR)


func _column(parent: Control, wide: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = wide
	column.add_theme_constant_override("separation", 4)
	parent.add_child(column)
	return column


## The panel that explains, from here to the right edge.
func _add_panel(from: float, crowded := false) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(from, TOP)
	panel.custom_minimum_size = Vector2(RIGHT - from, END - TOP)
	var paint := StyleBoxFlat.new()
	paint.bg_color = Palette.PANEL
	paint.border_color = Palette.BORDER
	paint.set_border_width_all(1)
	paint.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", paint)
	_page.add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	panel.add_child(all)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	all.add_child(head)
	_picture = Control.new()
	_picture.custom_minimum_size = Vector2.ONE * (SMALL_ICON if crowded else BIG_ICON)
	head.add_child(_picture)
	_title = _words("", TypeScale.LEAD, Palette.GOLD)
	_does = _words("", TypeScale.BODY, Palette.TEXT)
	_own = VBoxContainer.new()
	_own.add_theme_constant_override("separation", 2)
	_now = _words("", TypeScale.BODY, Palette.BETTER)
	for label: Label in [_title, _does, _now]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_constant_override("line_spacing", 0)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	_back = _button("As shipped", func() -> void: _undo.call())
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back.focus_mode = Control.FOCUS_NONE
	_back.visible = false
	head.add_child(_back)
	# Above the words, so that no slider moves away from under the mouse as they change.
	all.add_child(_own)
	# They scroll when there are many sliders over them.
	var scroll := ScrollContainer.new()
	scroll.name = "Words"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 10)
	scroll.add_child(words)
	if not crowded:
		words.add_child(_does)
	words.add_child(_words("What it comes to now", TypeScale.SMALL, Palette.QUIET))
	words.add_child(_now)
	# With many sliders there is little room: what they come to is seen first.
	if crowded:
		words.add_child(_does)


## Puts words in the panel: a call that returns [name, what it does, what it comes to now].
func _tell(what: Callable) -> void:
	_told = what
	_write()


func _write() -> void:
	if not _told.is_valid():
		return
	var words: Array = _told.call()
	_title.text = words[0]
	_does.text = words[1]
	_now.text = words[2]


## Tells about a row: its picture and its words, and lights it.
func _show(row: Control, icon: Callable, what: Callable) -> void:
	if _lit != row:
		var was := _lit
		_lit = row
		for one: Control in [was, row]:
			if one != null:
				one.queue_redraw()
		for old: Node in _picture.get_children():
			old.queue_free()
		_picture.add_child(icon.call(_picture.custom_minimum_size.x))
		# A slider that goes hands the keys back to the list.
		var held := get_viewport().gui_get_focus_owner()
		if held != null and _own.is_ancestor_of(held) and row.focus_mode == Control.FOCUS_ALL:
			row.grab_focus()
		for old: Node in _own.get_children():
			_forget(old)
			_own.remove_child(old)
			old.queue_free()
		_back.visible = false
	_tell(what)


## After a change: the panel and all else that shows what the numbers come to.
func _changed() -> void:
	for one: Callable in _rewrite:
		one.call()
	_write()


## The numbers of a rune, an artifact or an upgrade in the panel, under its picture. `level_at` is the place of a rune
## whose level is turned there too.
func _show_parts(row: Control, icon: Callable, of: Tuning.Of, id: StringName, words: Callable, level_at := -1) -> void:
	if row == _lit:
		_tell(words)
		return
	_show(row, icon, words)
	if level_at >= 0 and id != &"":
		var level := _entry(_own, Callable(), "Level", "")
		_add_slider(level, 1, Build.MOST_LEVEL, 1, Build.levels[level_at], func(value: float) -> void:
			Build.set_level(level_at, roundi(value))
			_dress(), func() -> bool: return Build.levels[level_at] != 1)
		_explain(level, func() -> void: _tell(func() -> Array: return DevWords.rune_level(main, id, level_at)))
	for part: Array in Tuning.rows(of, id):
		var slider := _entry(_own, Callable(), part[1], "")
		var scale := 100.0 if part[2] else 1.0
		_add_slider(slider, part[3], part[4], part[5], Tuning.now(of, id, part) * scale, func(value: float) -> void: turn_part(of, id, part, value / scale),
			func() -> bool: return not is_equal_approx(Tuning.now(of, id, part), part[6]), "%" if part[2] else "")
		_explain(slider, func() -> void: _tell(func() -> Array:
			var told: Array = words.call()
			return [told[0], DevWords.part(id, part), told[2]]))
	_back.visible = Tuning.is_turned(of, id)
	_undo = func() -> void:
		Tuning.restore(of, id)
		_dress()
		_lit = null
		_show_parts(row, icon, of, id, words, level_at)


## Turns one number inside a rune, an artifact or an upgrade.
func turn_part(of: Tuning.Of, id: StringName, part: Array, value: float) -> void:
	Tuning.turn(of, id, part, value)
	_back.visible = Tuning.is_turned(of, id)
	_dress()


## Pointing at this, or at anything in it, or coming to it with the keys, tells about it. With `rest` the mouse must
## stay on it for a moment.
func _explain(control: Control, tell: Callable, rest := false) -> void:
	var parts: Array[Node] = [control]
	parts.append_array(control.find_children("*", "Control", true, false))
	for field: Node in control.find_children("*", "SpinBox", true, false):
		parts.append((field as SpinBox).get_line_edit())
	for part: Control in parts:
		if part is Label and part.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			part.mouse_filter = Control.MOUSE_FILTER_PASS
		# A part of a row can have words of its own: the last ones given count.
		if not _about.has(part):
			if rest:
				part.mouse_entered.connect(_rest_on.bind(part))
				part.mouse_exited.connect(func() -> void: _resting = null)
			else:
				part.mouse_entered.connect(func() -> void: _about[part].call())
			part.focus_entered.connect(func() -> void: _about[part].call())
		_about[part] = tell


func _rest_on(part: Control) -> void:
	_resting = part
	await get_tree().create_timer(REST).timeout
	if is_instance_valid(part) and _resting == part and _about.has(part):
		_about[part].call()


## A few words at the end of a row while `on` says so.
func _tag(row: Button, text: String, on: Callable) -> void:
	var tag := _words(text, TypeScale.SMALL, Palette.GOLD)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.get_node(^"Line").add_child(tag)
	var mark := func() -> void: tag.visible = on.call()
	mark.call()
	_rewrite.append(mark)


## The line under a row's name, written anew while it is the row told about.
func _keep_line(row: Button, line: Callable) -> void:
	var label := row.get_node(^"Line/Words").get_child(1) as Label
	_rewrite.append(func() -> void:
		if row == _lit:
			label.text = line.call())


## A row of a list: a picture, a name and a line under it. With an action it can be pressed, by mouse or keys.
func _entry(parent: Control, icon: Callable, title: String, says: String, action := Callable()) -> Button:
	var row := Button.new()
	row.name = title.validate_node_name()
	row.custom_minimum_size.y = ROW if parent != _own else OWN_ROW if icon.is_valid() else SLIM_ROW
	row.focus_mode = Control.FOCUS_ALL if action.is_valid() else Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	row.draw.connect(func() -> void:
		if row == _lit:
			CarvedButton.light_row(row))
	if action.is_valid():
		row.pressed.connect(UiSound.accept)
		row.pressed.connect(action)
	parent.add_child(row)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)
	row.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8.0
	line.offset_right = -8.0
	if icon.is_valid():
		line.add_child(icon.call(ICON))
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	line.add_child(words)
	for text: String in [title, says]:
		if text == "":
			continue
		var label := _words(text, TypeScale.BODY if text == title else TypeScale.SMALL, Palette.IDLE if text == title else Palette.QUIET)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(label)
	return row


## The name of a row, gold when it was changed or is held.
func _mark(row: Button, on: bool) -> void:
	(row.get_node(^"Line/Words").get_child(0) as Label).add_theme_color_override("font_color", Palette.GOLD if on else Palette.IDLE)


static func _drawn(id: StringName) -> Callable:
	return func(side: float) -> Control: return Icon.new(func(canvas: CanvasItem, rect: Rect2) -> void: ItemArt.draw_picture(canvas, rect, RuneArt.picture(PICTURES[id][0], PICTURES[id][1]), 0.9), side)


static func _rune_icon(id: StringName, level := 1) -> Callable:
	if id == &"":
		# A place with nothing in it.
		return func(side: float) -> Control: return Icon.new(func(canvas: CanvasItem, rect: Rect2) -> void:
			canvas.draw_rect(rect.grow(-rect.size.x * 0.06), Palette.DARK)
			canvas.draw_rect(rect.grow(-rect.size.x * 0.06), Palette.BORDER, false, 2.0), side)
	var rune := RuneLibrary.find(id)
	rune.level = level
	return func(side: float) -> Control: return Icon.new(func(canvas: CanvasItem, rect: Rect2) -> void: ItemArt.draw_rune(canvas, rect, rune), side)


static func _artifact_icon(id: StringName) -> Callable:
	return func(side: float) -> Control: return Icon.new(func(canvas: CanvasItem, rect: Rect2) -> void: ItemArt.draw_artifact(canvas, rect, id), side)


## The enemy itself, standing still.
func _enemy_icon(kind: StringName) -> Callable:
	return func(side: float) -> Control:
		var frame := Icon.new(Callable(), side)
		# Its body is put together as it enters the tree.
		frame.ready.connect(_stand.bind(frame, kind, side))
		return frame


func _stand(frame: Icon, kind: StringName, side: float) -> void:
	var foe := Foes.of(kind)
	var enemy: Draugr = foe.scene().instantiate()
	enemy.setup(main.level, main.player.ground)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	frame.add_child(enemy)
	if foe.rank == Foe.Rank.ELITE:
		enemy.make_elite(Foes.elites().find(foe))
		enemy._body.modulate = enemy.elite_color
	enemy._bar.visible = false
	if enemy is ShieldBearer:
		# Held out in front, where his own steps would put it.
		(enemy as ShieldBearer)._shield.position = Vector2(0.0, -27.0)
	var legs := enemy.get_node(^"Body/Legs") as Sprite2D
	var tall := maxf(legs.texture.get_height() / float(legs.vframes), legs.texture.get_width() / float(legs.hframes)) * absf(enemy._body.scale.y) * legs.scale.y
	enemy.position = Vector2(side * 0.5, side * 0.98)
	enemy.scale = Vector2.ONE * side / tall * 1.15


## The five places on the left, the runes that can go in the chosen one in the middle.
func _fill_runes() -> void:
	_add_panel(664.0, true)
	var places := VBoxContainer.new()
	places.position = Vector2(LEFT, TOP)
	places.custom_minimum_size.x = PLACES
	places.add_theme_constant_override("separation", 4)
	_page.add_child(places)
	var at_place: Button
	for at: int in Build.levels.size():
		var id := rune_at(at)
		var rune := RuneLibrary.find(id) if id != &"" else null
		var icon := _rune_icon(id)
		var row := _entry(places, icon, "Empty" if rune == null else rune.title, "-", func() -> void:
			_place = at
			_scrolled.erase(Page.RUNES)
			_list.scroll_vertical = 0
			_fill.call_deferred())
		row.custom_minimum_size.y = 64.0
		_mark(row, at == _place)
		var under := row.get_node(^"Line/Words").get_child(1) as Label
		var write := func() -> void: under.text = ("Main rune" if at == 0 else "Support %d" % at) + (", level %d" % Build.levels[at] if id != &"" else "")
		write.call()
		_rewrite.append(write)
		_explain(row, func() -> void: _show_parts(row, icon, Tuning.Of.RUNE, id, func() -> Array: return DevWords.rune(main, id, at), at), true)
		if at == _place:
			at_place = row
	var rows := _add_list(LEFT + PLACES + GAP, 664.0 - GAP)
	var ids: Array[StringName] = []
	if _place > 0:
		ids.append(&"")
	for rune: Rune in RuneLibrary.pool():
		if rune.is_skill() if _place == 0 else rune.supports(RuneLibrary.find(main.bare)):
			ids.append(rune.id)
	for id: StringName in ids:
		var rune := RuneLibrary.find(id) if id != &"" else null
		var icon := _rune_icon(id)
		var row := _entry(rows, icon, "None" if rune == null else rune.title, "Leave this place empty" if rune == null else rune.short, func() -> void:
			choose_rune(_place, id)
			_fill.call_deferred())
		_mark(row, id == rune_at(_place))
		if rune != null:
			_tag(row, "Changed", Tuning.is_turned.bind(Tuning.Of.RUNE, id))
			_keep_line(row, func() -> String: return RuneLibrary.find(id).short)
		_explain(row, func() -> void: _show_parts(row, icon, Tuning.Of.RUNE, id, func() -> Array: return DevWords.rune(main, id, _place), _place), true)
	_start(at_place)


## All artifacts, each held or not, and each with a switch for whether it can be found. Those that do nothing for his
## skill are dim, and so are those switched off.
func _fill_artifacts() -> void:
	_add_panel(690.0)
	var held := _words("", TypeScale.BODY, Palette.GOLD)
	held.position = Vector2(LEFT + 8.0, TOP + 4.0)
	_page.add_child(held)
	var count := func() -> void: held.text = "You hold %d. %d of %d can be found." % [Build.artifacts.size(), Artifacts.here().size() - Build.switched_off.size(), Artifacts.here().size()]
	count.call()
	_rewrite.append(count)
	var none := _button("Put all away", func() -> void:
		Build.hold_none()
		_dress()
		_fill.call_deferred())
	none.position = Vector2(690.0 - GAP - BAR - 120.0, TOP)
	none.custom_minimum_size.x = 120.0
	_page.add_child(none)
	for all: Array in [["All on", true, 210.0], ["All off", false, 290.0]]:
		var every := _button(all[0], switch_all.bind(all[1]))
		every.position = Vector2(690.0 - GAP - BAR - all[2], TOP)
		every.custom_minimum_size.x = 74.0
		_page.add_child(every)
	var rows := _add_list(LEFT, 690.0 - GAP, TOP + 38.0)
	for one: Array in Artifacts.here():
		var id: StringName = one[0]
		var icon := _artifact_icon(id)
		var row := _entry(rows, icon, one[1] + (" *" if NEEDS_LEVELS.has(id) else ""), Artifacts.says(id), func() -> void: hold(id, not Build.artifacts.has(id)))
		var fits := Artifacts.fits(id, [main.bare] as Array[StringName])
		var shown: Array[Node] = row.get_node(^"Line").get_children()
		_tag(row, "Changed", Tuning.is_turned.bind(Tuning.Of.ARTIFACT, id))
		_tag(row, "Held", func() -> bool: return Build.artifacts.has(id))
		_keep_line(row, Artifacts.says.bind(id))
		var switch := _button("", func() -> void: switch_artifact(id, Build.switched_off.has(id)))
		switch.name = "Switch"
		switch.custom_minimum_size.x = 54.0
		switch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.get_node(^"Line").add_child(switch)
		# Beside its row for the keys, and no stop on the way up or down the list.
		row.focus_neighbor_right = row.get_path_to(switch)
		switch.focus_neighbor_left = switch.get_path_to(row)
		var show_switch := func() -> void:
			var off := Build.switched_off.has(id)
			switch.text = "Off" if off else "On"
			switch.add_theme_color_override("font_color", Palette.QUIET if off else Palette.GOLD)
			for part: Node in shown:
				(part as Control).modulate.a = 0.4 if off else 1.0 if fits else 0.45
		show_switch.call()
		_rewrite.append(show_switch)
		var mark := func() -> void: _mark(row, Build.artifacts.has(id))
		mark.call()
		_rewrite.append(mark)
		_explain(row, func() -> void: _show_parts(row, icon, Tuning.Of.ARTIFACT, id, func() -> Array: return [one[1], DevWords.artifact(main, id, NEEDS_LEVELS.has(id)), DevWords.with_artifact(main, id)]), true)
	var all := rows.get_children()
	for i: int in all.size():
		var switch := all[i].get_node(^"Line/Switch") as Control
		for way: Array in [[&"focus_neighbor_top", i - 1], [&"focus_neighbor_bottom", i + 1]]:
			if way[1] >= 0 and way[1] < all.size():
				all[i].set(way[0], all[i].get_path_to(all[way[1]]))
				switch.set(way[0], switch.get_path_to(all[way[1]].get_node(^"Line/Switch")))
	_start(rows.get_child(0))


## Level ups on or off, how they work, and each of the rises.
func _fill_upgrades() -> void:
	_add_panel(600.0, true)
	var rows := _add_list(LEFT, 600.0 - GAP)
	_add_switch(rows, &"level_ups", "Level ups with choices", "Killed enemies leave experience, and each level offers three upgrades to choose from. What you take is lost when the run starts over. Off, you never get stronger, and nothing else on this page matters.", func() -> bool: return Build.level_ups, func(on: bool) -> void:
		Build.set_level_ups(on)
		main.level.levels = on)
	for id: StringName in Tuning.ids(Tuning.Of.UPGRADE):
		if id == Tuning.rise_id(Growth.RISES[Growth.BLOOD]):
			continue
		var icon := _drawn(id)
		# Coming to it is all there is to do: a press brings the keys to it, and that tells about it.
		var row := _entry(rows, icon, DevWords.upgrade_name(id), DevWords.upgrade_short(id), func() -> void: pass)
		_tag(row, "Changed", Tuning.is_turned.bind(Tuning.Of.UPGRADE, id))
		_keep_line(row, DevWords.upgrade_short.bind(id))
		_explain(row, func() -> void: _show_parts(row, icon, Tuning.Of.UPGRADE, id, func() -> Array: return DevWords.upgrade(main, id)), true)
	_start(rows.get_child(0))


## Whether chests and champions can offer it, from the next one opened.
func switch_artifact(id: StringName, on: bool) -> void:
	Build.offer(id, on)
	_changed()


func switch_all(on: bool) -> void:
	# One that is no longer here would stay off without a switch to turn it on.
	for id: StringName in Build.switched_off.duplicate():
		Build.offer(id, true)
	if not on:
		for one: Array in Artifacts.here():
			Build.offer(one[0], false)
	_changed()


func hold(id: StringName, on: bool) -> void:
	Build.hold(id, on)
	_dress()


func rune_at(at: int) -> StringName:
	return main.bare if at == 0 else Build.supports[at - 1]


func choose_rune(at: int, id: StringName) -> void:
	if at > 0:
		Build.set_support(at - 1, id)
	else:
		main.bare = id
		Build.set_skill(id)
		var worn := RuneLibrary.find(id)
		for i: int in Build.supports.size():
			if Build.supports[i] != &"" and not RuneLibrary.find(Build.supports[i]).supports(worn):
				Build.set_support(i, &"")
	_dress()


## Every enemy on the left. The numbers of the chosen one stand in the panel.
func _fill_enemies() -> void:
	_add_panel(500.0)
	var rows := _add_list(LEFT, 500.0 - GAP)
	var chosen: Button
	for foe: Foe in Foes.all:
		var kind := foe.id
		var entry := _entry(rows, _enemy_icon(kind), DevWords.row_name(kind), "-", func() -> void: choose_foe(kind))
		entry.set_meta(&"kind", kind)
		var has := entry.get_node(^"Line/Words").get_child(1) as Label
		var write := func() -> void:
			_mark(entry, FoeNumbers.is_turned(kind))
			has.text = DevWords.enemy_short(main, kind)
		write.call()
		_rewrite.append(write)
		# Not by pointing alone: on the way to the panel the mouse goes over others.
		entry.focus_entered.connect(choose_foe.bind(kind))
		if kind == _foe:
			chosen = entry
	choose_foe(_foe)
	_focus.call_deferred(chosen)


## Its numbers in the panel, each with what it does.
func choose_foe(kind: StringName, anew := false) -> void:
	_foe = kind
	var entry: Button
	for one: Node in _list.get_child(0).get_children():
		if one.get_meta(&"kind") == kind:
			entry = one
	if entry == _lit and not anew:
		return
	if anew:
		_lit = null
	var words := func() -> Array: return [DevWords.row_name(kind), Foes.of(kind).told, DevWords.enemy(main, kind)]
	_show(entry, _enemy_icon(kind), words)
	var boss := Foes.of(kind).rank == Foe.Rank.BOSS
	for column: int in FoeNumbers.columns(kind):
		var row := _entry(_own, _drawn([&"foe_health", &"foe_damage", &"foe_speed", &"length"][column]), ["Health", "Damage", "Speed", "First stage *"][column], "")
		var least: float = [10.0 if boss else 1.0, 0.0, 0.0, 1.0][column]
		var most: float = [5000.0 if boss else 500.0, 100.0, 600.0, float(FoeNumbers.NEVER)][column]
		_add_slider(row, least, most, [10.0 if boss else 1.0, 0.5, 5.0, 1.0][column], FoeNumbers.kind_row(kind)[column], func(value: float) -> void: turn_kind(kind, column, value),
			func() -> bool: return not is_equal_approx(FoeNumbers.kind_row(kind)[column], FoeNumbers.kind_shipped(kind)[column]))
		_explain(row, func() -> void: _tell(func() -> Array:
			var told: Array = words.call()
			return [told[0], DevWords.column(kind, column), told[2]]))
	_back.visible = FoeNumbers.is_turned(kind)
	_undo = func() -> void:
		_bring_in_line(func() -> void: FoeNumbers.restore(kind))
		choose_foe(kind, true)


## A row that goes while its page stays.
func _forget(row: Node) -> void:
	for part: Control in _about.keys():
		if part == row or row.is_ancestor_of(part):
			_about.erase(part)


func _add_number(rows: Control, number: Array) -> Button:
	var id: StringName = number[0]
	var row := _entry(rows, _drawn(id), number[2], "")
	_add_slider(row, number[3], number[4], number[5], float(Balance.number(id)), func(value: float) -> void: turn(id, value), func() -> bool: return Balance.changed().has(id))
	if rows != _own:
		_explain(row, func() -> void: _show(row, _drawn(id), func() -> Array: return [number[2], DevWords.number(number), DevWords.number_now(main, id)]))
	return row


## A slider and a field with one value for both. `turned` says whether the row is gold.
func _add_slider(row: Button, least: float, most: float, step_size: float, now: float, action: Callable, turned: Callable, unit := "") -> void:
	var line := row.get_node(^"Line")
	var words := row.get_node(^"Line/Words") as Control
	words.size_flags_horizontal = Control.SIZE_FILL
	words.custom_minimum_size.x = 172.0
	var field := _field(least, most, step_size, now)
	field.suffix = unit
	var slider := HSlider.new()
	slider.name = "Slider"
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The wheel is for the list.
	slider.scrollable = false
	field.share(slider)
	line.add_child(slider)
	line.add_child(field)
	_mark(row, turned.call())
	field.value_changed.connect(func(value: float) -> void:
		action.call(value)
		_mark(row, turned.call()))


## What to do in the run he is in, and the switches.
func _fill_tools() -> void:
	_add_panel(690.0)
	var rows := _add_list(LEFT, 690.0 - GAP)
	var go := _entry(rows, _drawn(&"go"), "Go to stage", "")
	var stage := _field(1, 9, 1, main.level.depth)
	go.get_node(^"Line").add_child(stage)
	go.get_node(^"Line").add_child(_button("Go", func() -> void:
		stage.apply()
		go_to_stage(roundi(stage.value))))
	_explain(go, func() -> void: _show(go, _drawn(&"go"), func() -> Array: return ["Go to stage", "Leaves this stage and starts the one you choose, at full health. If the run is shorter than that, it is made longer. Places and bosses take turns: barrow with Hrodvar, forge with Gullveig, ice with Garm, then again. Champions wait on 7 and 8, and all three bosses on 9.",
		"You are on stage %d of %d." % [main.level.depth, StageNumbers.length]]))
	stage.value_changed.connect(func(_to: float) -> void: _write())
	_add_switch(rows, &"deathless", "Can't be hurt", "Nothing takes health from you, and running out of time does not kill you. Good for looking at enemies in peace. It turns off when you close the game.", func() -> bool: return Build.deathless, Build.set_deathless)
	var actions: Array[Array] = [
		[&"heal", "Heal", "Fills your health.", func() -> void:
			main.player.health = main.player.max_health()
			_said.text = "Healed."],
		[&"kill_all", "Kill all but the boss", "Fells every enemy on the map except the boss or the champions. A room that is shut opens.", func() -> void:
			_said.text = "%d killed." % kill(false)],
		[&"kill_boss", "Kill the boss", "Fells the boss of this stage, or its champions, wherever they stand. That opens the portal to the next stage. On the last stage the next boss comes: use it again.", func() -> void:
			_said.text = "The boss falls." if kill(true) > 0 else "No boss stands here."],
		[&"crown", "Win the run", "Ends the run here and now as if you had felled the last bosses, to see how a won run ends.", func() -> void:
			close()
			main.level.win()],
		[&"restart", "Restart the run", "Back to stage 1 with all you have set here. This is how rows with a star take hold.", func() -> void:
			close()
			main._start_bare(false)],
		[&"teach", "Play the tutorial again", "Forgets every lesson, every card for an enemy and every hint he has had, and starts the run anew at stage 1 as a first hunt: the lessons of the first rooms, a card for each new enemy and boss, the words at the first chest, and when that hunt ends the way to the Collection and its first purchase. The Collection's enemies and secondary weapons go dark again until they are met. Upgrades, souls and runes he knows stay.", func() -> void:
			close()
			main.teach_again()],
		[&"copy", "Copy my numbers", "Puts all you have changed on the clipboard as text, to paste to someone.", func() -> void:
			DisplayServer.clipboard_set(Balance.told(main.bare))
			_said.text = "Copied. Paste it anywhere."],
		[&"reset", "Reset everything", "Sets every number on every page back to how the game ships, and takes off all support runes and artifacts, in balance.cfg too. Your main rune stays. This cannot be undone here: copy your numbers first.", func() -> void:
			reset()
			_said.text = "All as the game ships."],
	]
	for action: Array in actions:
		var icon := _drawn(action[0])
		var row := _entry(rows, icon, action[1], "", action[3])
		_explain(row, func() -> void: _show(row, icon, func() -> Array: return [action[1], action[2], "%d lines to copy." % Balance.told(main.bare).split("\n").size() if action[0] == &"copy" else "You have %d of %d health." % [ceili(main.player.health), roundi(main.player.max_health())] if action[0] == &"heal" else "%d numbers are changed." % (Balance.changed().size() + FoeNumbers.turned().size() + Tuning.count()) if action[0] == &"reset" else "You are on stage %d of %d. %d enemies are on the map." % [main.level.depth, StageNumbers.length, main.level.enemies.size()]]))
	_start(rows.get_child(1))


func _add_switch(rows: VBoxContainer, id: StringName, title: String, says: String, is_on: Callable, action: Callable) -> void:
	var row := _entry(rows, _drawn(id), title, "", func() -> void:
		action.call(not is_on.call())
		_changed())
	var tag := _words("", TypeScale.BODY, Palette.QUIET)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.get_node(^"Line").add_child(tag)
	var mark := func() -> void:
		tag.text = "On" if is_on.call() else "Off"
		tag.add_theme_color_override("font_color", Palette.GOLD if is_on.call() else Palette.QUIET)
		_mark(row, is_on.call())
	mark.call()
	_rewrite.append(mark)
	_explain(row, func() -> void: _show(row, _drawn(id), func() -> Array: return [title, says, "On" if is_on.call() else "Off"]))


## Sets a number, and brings what stands in the fight in line with it.
func turn(id: StringName, value: float) -> void:
	_bring_in_line(Balance.set_number.bind(id, value))


## Sets a number of one kind: its health, damage, speed or first stage.
func turn_kind(kind: StringName, column: int, value: float) -> void:
	_bring_in_line(FoeNumbers.set_kind.bind(kind, column, value))
	if _tab == Page.ENEMIES and _foe == kind and visible:
		_back.visible = FoeNumbers.is_turned(kind)


func _bring_in_line(change: Callable) -> void:
	var player := main.player
	var share := player.health / player.max_health()
	change.call()
	for enemy: Draugr in main.level.enemies:
		enemy.take_numbers()
	# The skill, his dodges and all else he has are worked out again.
	player.inventory.changed.emit()
	if not player.is_dead():
		player.health = share * player.max_health()
	_changed()


func _dress() -> void:
	var player := main.player
	var share := player.health / player.max_health()
	player.inventory.dress(main.bare, true)
	# An artifact can change how much he has.
	if not player.is_dead():
		player.health = share * player.max_health()
	_changed()


func go_to_stage(stage: int) -> void:
	# A run is at least as long as the stage he asks for.
	if stage > StageNumbers.length:
		Balance.set_number(&"length", stage)
	close()
	main._start_bare_stage(stage, false, false)


## Fells the boss, or everyone else. Returns how many.
func kill(boss: bool) -> int:
	var felled := 0
	for enemy: Draugr in main.level.enemies.duplicate():
		if main.level.is_guard(enemy) == boss and enemy.health > 0.0:
			enemy.unseen = false
			enemy.take_hit({&"physical": enemy.max_health * 1000.0}, Vector2.ZERO)
			felled += 1
	return felled


func reset() -> void:
	_bring_in_line(Balance.reset)
	main.level.levels = Build.level_ups
	_dress()


## A number that can be typed, or stepped with its arrows.
func _field(least: float, most: float, step: float, now: float) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = least
	field.max_value = most
	field.step = step
	field.value = now
	field.select_all_on_focus = true
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	field.get_line_edit().add_theme_font_size_override("font_size", TypeScale.SMALL)
	# The arrow keys go from slider to slider.
	field.get_line_edit().focus_mode = Control.FOCUS_CLICK
	return field


func _button(title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.add_theme_font_size_override("font_size", TypeScale.SMALL)
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _words(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
