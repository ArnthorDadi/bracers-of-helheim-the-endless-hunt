class_name DevMenu
extends Control
## Turns the numbers of a bare run while it is played, to find out what makes its start fun. P or F1 opens it.
## A change holds at once, for him and for the dead that stand there; the rows with a star wait for the next stage.
## All of it is written to balance.cfg in the project (Bare.save), and Copy puts it into words to send.

## Whatever he points at is explained at the foot of the page: what it does on the left, what it comes to now on the right.

const KEYS: Array[Key] = [KEY_P, KEY_F1]
const SIZE := Vector2(1240, 690)
const COLUMN := 386.0
const ROW := 26.0
const WORDS := 13
## Which groups stand in which column, after the runes in the first.
const COLUMNS: Array[Array] = [["Skill"], ["Player", "Enemies"], ["Stages"]]

## Where the foot begins.
const FOOT := 566.0
## Seconds between looks for something to save.
const SAVE_EACH := 0.5
const INTRO: Array[String] = [
	"Everything on this page holds for the whole run. Change a number with its slider, its arrows, or by typing. What stands in the fight changes with it at once. All of it is saved to balance.cfg in the project folder as you change it: commit that file to play with the same numbers on another computer.",
	"Each row changes one kind of enemy, on top of the numbers for all enemies on the first page. The right side shows what that kind really has on the stage you are on.",
	"Artifacts change you for the whole run. In a full game they come from chests and bosses. Here you hold whichever you click, from the start. Together they can add at most 40% to the damage of a hit.",
]
const TABS: Array[String] = ["Numbers", "Enemy types", "Artifacts"]
## Artifacts about experience and finds: a bare run has none of that unless its levels are on.
const NEEDS_LEVELS: Array[StringName] = [&"mead", &"bargain", &"draupnir", &"ring"]

var main: Main
var _tab := 0
var _page: Control
## What is said at the foot of the page, about the last thing done.
var _said: Label
## The foot of the page, and what is told there: a call that returns [title, what it does, what it comes to now].
var _title: Label
var _does: Label
var _now: Label
var _told := Callable()
## What is told about each control of the page.
var _about: Dictionary[Control, Callable] = {}
## Called after every change, to write what stands on the page anew.
var _rewrite: Array[Callable] = []
var _save_in := SAVE_EACH
## The place a rune is being chosen for, 0 for the main one, or -1 while none is.
var _choosing := -1


static func is_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and KEYS.has(key.physical_keycode)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())


func open() -> void:
	_choosing = -1
	move_to_front()
	visible = true
	_fill()


## Written as it is turned, so that nothing is lost however the game is closed. Only a change is written.
func _process(delta: float) -> void:
	if not visible:
		return
	_save_in -= delta
	if _save_in <= 0.0:
		_save()


func _save() -> void:
	_save_in = SAVE_EACH
	if not Bare.save():
		_said.text = "Not saved: balance.cfg cannot be %s." % ("read" if Bare.unreadable else "written")


func close() -> void:
	visible = false
	_save()
	get_tree().paused = false


func _fill() -> void:
	if _page != null:
		_page.queue_free()
	_rewrite.clear()
	_about.clear()
	var page := VBoxContainer.new()
	page.custom_minimum_size = SIZE
	page.position = Vector2((size.x - SIZE.x) / 2.0, 14.0)
	_page = page
	add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	page.add_child(top)
	for i: int in TABS.size():
		var tab := _button(TABS[i], show_tab.bind(i))
		tab.custom_minimum_size = Vector2(130, 30)
		tab.toggle_mode = true
		tab.button_pressed = i == _tab
		top.add_child(tab)
	top.add_child(_words("  P or Esc: back.   Gold = changed.   * = from the next stage or restart.", 15, Palette.GOLD))
	_said = _words("", 15, Palette.BETTER)
	top.add_child(_said)
	if _choosing >= 0:
		_fill_choice(page)
		_add_foot()
		return
	match _tab:
		0:
			_fill_numbers(page)
		1:
			_fill_kinds(page)
		2:
			_fill_artifacts(page)
	_add_foot()


func _add_foot() -> void:
	var foot := Panel.new()
	foot.position = Vector2(page_left(), FOOT)
	foot.size = Vector2(SIZE.x, 720.0 - FOOT - 8.0)
	var paint := StyleBoxFlat.new()
	paint.bg_color = Palette.PANEL
	paint.border_color = Palette.BORDER
	paint.set_border_width_all(1)
	foot.add_theme_stylebox_override("panel", paint)
	# Part of the page, so it goes with it, but not one of its rows.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(holder)
	holder.top_level = true
	holder.position = Vector2.ZERO
	holder.add_child(foot)
	_title = _words("", 17, Palette.GOLD)
	_title.position = Vector2(14, 6)
	_does = _words("", 14, Palette.TEXT)
	_does.position = Vector2(14, 32)
	_does.size = Vector2(590, 112)
	_now = _words("", 14, Palette.BETTER)
	_now.position = Vector2(630, 32)
	_now.size = Vector2(596, 112)
	var over := _words("What it comes to now", 14, Palette.QUIET)
	over.position = Vector2(630, 8)
	for label: Label in [_title, _does, _now, over]:
		foot.add_child(label)
	for label: Label in [_does, _now]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_constant_override("line_spacing", 0)
	_tell(func() -> Array: return ["Point at anything", INTRO[_tab], DevWords.skill(main) + "\n" + DevWords.enemy(main, &"draugr", main.level.depth)])


func page_left() -> float:
	return (size.x - SIZE.x) / 2.0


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


## After a change: the foot and all else that shows what the numbers come to.
func _changed() -> void:
	for one: Callable in _rewrite:
		one.call()
	_write()


## Pointing at this, or at anything in it, or coming to it with the keys, tells about it.
func _explain(control: Control, what: Callable) -> void:
	var parts: Array[Node] = [control]
	parts.append_array(control.find_children("*", "Control", true, false))
	for field: Node in control.find_children("*", "SpinBox", true, false):
		parts.append((field as SpinBox).get_line_edit())
	if control is SpinBox:
		parts.append((control as SpinBox).get_line_edit())
	for part: Control in parts:
		if part is Label and part.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			part.mouse_filter = Control.MOUSE_FILTER_PASS
		# A part of a row can have words of its own: the last ones given count.
		if not _about.has(part):
			part.mouse_entered.connect(func() -> void: _tell(_about[part]))
			part.focus_entered.connect(func() -> void: _tell(_about[part]))
		_about[part] = what


## One step back: from the choice of a rune to the numbers. False when there is none, and the menu may close.
func back() -> bool:
	if _choosing < 0:
		return false
	_choosing = -1
	_fill()
	return true


func show_tab(tab: int) -> void:
	_choosing = -1
	_tab = tab
	# The button that asked for it is part of the page that goes.
	_fill.call_deferred()


func _fill_numbers(page: VBoxContainer) -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	page.add_child(columns)
	for i: int in COLUMNS.size():
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = COLUMN
		column.add_theme_constant_override("separation", 3)
		columns.add_child(column)
		if i == 0:
			_add_runes(column)
		for group: String in COLUMNS[i]:
			column.add_child(_words(group, 17, Palette.LIT))
			for number: Array in Bare.NUMBERS:
				if number[1] == group:
					_add_number(column, number)
		if i == 2:
			_add_stage(column)
			_add_switch(column, "Can't be hurt", "Nothing takes health from you, and running out of time does not kill you. Good for looking at enemies in peace. It turns off when you close the game.", Bare.deathless, func(on: bool) -> void: Bare.deathless = on)
			_add_switch(column, "Level ups with choices", "Killed enemies leave experience, and each level offers three upgrades to choose from, as in the full game: more damage, health, side weapons and so on. What you take is lost when the run starts over. Off is the bare run: you never get stronger.", Bare.level_ups, func(on: bool) -> void:
				Bare.level_ups = on
				main.level.levels = on)
			_add_actions(column)


## A row for each kind of the dead: times what all of them have, and the stage it first comes on.
func _fill_kinds(page: VBoxContainer) -> void:
	page.add_child(_words("x multiplies what all enemies have. First stage %d = never." % Bare.NEVER, 14, Palette.QUIET))
	var table := GridContainer.new()
	table.columns = 6
	table.add_theme_constant_override("h_separation", 14)
	table.add_theme_constant_override("v_separation", 5)
	page.add_child(table)
	for head: String in ["Enemy", "Health x", "Damage x", "Speed x", "First stage *", "On stage %d" % main.level.depth]:
		table.add_child(_words(head, 16, Palette.LIT))
	for row: Array in Bare.KINDS:
		var kind: StringName = row[0]
		var title := _words(row[1], WORDS + 2, Palette.IDLE)
		title.custom_minimum_size.x = 200
		table.add_child(title)
		var mark := func() -> void: title.add_theme_color_override("font_color", Palette.GOLD if Bare.kinds.has(kind) else Palette.IDLE)
		mark.call()
		for column: int in 4:
			if column == 3 and row[2] == 0:
				table.add_child(Control.new())
				continue
			var field := _field(1, Bare.NEVER, 1, Bare.kind_row(kind)[3]) if column == 3 else _field(0.0 if column == 1 else 0.05, 10.0, 0.05, Bare.kind_row(kind)[column])
			field.custom_minimum_size.x = 118
			field.value_changed.connect(func(value: float) -> void:
				turn_kind(kind, column, value)
				mark.call())
			table.add_child(field)
			_explain(field, func() -> Array: return ["%s: %s" % [row[1], ["health", "damage", "speed", "first stage"][column]], DevWords.KIND_COLUMNS[column] + "\n" + DevWords.KINDS[kind], DevWords.enemy(main, kind, main.level.depth)])
		var has := _words("", WORDS + 1, Palette.BETTER)
		table.add_child(has)
		_rewrite.append(func() -> void: has.text = DevWords.enemy_short(main, kind, main.level.depth))
		has.text = DevWords.enemy_short(main, kind, main.level.depth)
		for part: Control in [title, has]:
			_explain(part, func() -> Array: return [row[1], DevWords.KINDS[kind], DevWords.enemy(main, kind, main.level.depth)])


## All artifacts, each held or not. Those that do nothing for his skill are dim.
func _fill_artifacts(page: VBoxContainer) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 20)
	page.add_child(line)
	line.add_child(_words("Click to hold one. Dim: does nothing for this skill. A star: only with level ups on.", 14, Palette.QUIET))
	line.add_child(_button("Drop all", func() -> void:
		Bare.artifacts.clear()
		_dress()
		_fill.call_deferred()))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)
	for one: Array in Artifacts.ALL:
		var id: StringName = one[0]
		var button := _tile(one[1] + (" *" if NEEDS_LEVELS.has(id) else ""), one[2], Bare.artifacts.has(id), Artifacts.fits(id, [main.bare] as Array[StringName]))
		button.toggled.connect(func(on: bool) -> void:
			hold(id, on)
			(button.get_child(0).get_child(0) as Label).add_theme_color_override("font_color", Palette.GOLD if on else Palette.IDLE))
		grid.add_child(button)
		_explain(button, func() -> Array: return [one[1], DevWords.artifact(main, id, NEEDS_LEVELS.has(id)), DevWords.with_artifact(main, id)])


func hold(id: StringName, on: bool) -> void:
	Bare.artifacts.erase(id)
	if on:
		Bare.artifacts.append(id)
	_dress()


## The five places for runes. Pressing one shows every rune that can go there.
func _add_runes(column: VBoxContainer) -> void:
	column.add_child(_words("Runes  (press to choose, level)", 17, Palette.LIT))
	for at: int in Bare.levels.size():
		var id := rune_at(at)
		var row := _row(column, "Main" if at == 0 else "Support %d" % at, 78.0)
		var rune := RuneLibrary.find(id) if id != &"" else null
		var chosen := _button("None" if rune == null else rune.title if at == 0 else "%s: %s" % [rune.title, rune.short], func() -> void:
			_choosing = at
			_fill.call_deferred())
		chosen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chosen.alignment = HORIZONTAL_ALIGNMENT_LEFT
		chosen.clip_text = true
		if at > 0 and rune != null:
			chosen.add_theme_color_override("font_color", Palette.GOLD)
		row.add_child(chosen)
		var level := _field(1, Bare.MOST_LEVEL, 1, Bare.levels[at])
		level.value_changed.connect(func(value: float) -> void:
			Bare.levels[at] = roundi(value)
			_dress())
		row.add_child(level)
		_explain(row, func() -> Array: return DevWords.rune(main, rune_at(at), at))
		_explain(level, func() -> Array: return DevWords.rune_level(main, rune_at(at), at))


func rune_at(at: int) -> StringName:
	return main.bare if at == 0 else Bare.supports[at - 1]


## Every rune that can go in the place he is choosing for, as tiles.
func _fill_choice(page: VBoxContainer) -> void:
	var at := _choosing
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 20)
	page.add_child(line)
	line.add_child(_words("Choose your main rune" if at == 0 else "Choose support rune %d. Point at one to see what it does to your attack." % at, 15, Palette.LIT))
	line.add_child(_button("Back", back))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)
	var ids: Array[StringName] = []
	if at > 0:
		ids.append(&"")
	for rune: Rune in RuneLibrary.all():
		if rune.is_skill() if at == 0 else rune.supports(RuneLibrary.find(main.bare)):
			ids.append(rune.id)
	for id: StringName in ids:
		var rune := RuneLibrary.find(id) if id != &"" else null
		var tile := _tile("None" if rune == null else rune.title, "Leave this place empty" if rune == null else rune.description, id == rune_at(at), true)
		tile.pressed.connect(func() -> void:
			choose_rune(at, id)
			_choosing = -1
			_fill.call_deferred())
		grid.add_child(tile)
		_explain(tile, func() -> Array: return DevWords.rune(main, id, at))


func choose_rune(at: int, id: StringName) -> void:
	if at > 0:
		Bare.supports[at - 1] = id
	else:
		main.bare = id
		Bare.skill = id
		BareMenu.last = -1
		var worn := RuneLibrary.find(id)
		for i: int in Bare.supports.size():
			if Bare.supports[i] != &"" and not RuneLibrary.find(Bare.supports[i]).supports(worn):
				Bare.supports[i] = &""
	_dress()


## A name and what it does in one line, to press.
func _tile(title: String, says: String, held: bool, useful: bool) -> Button:
	var button := _button("", Callable())
	button.toggle_mode = true
	button.button_pressed = held
	button.custom_minimum_size = Vector2(303, 38)
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 10.0
	words.offset_top = 1.0
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", -3)
	words.modulate.a = 1.0 if useful else 0.45
	var line := _words(says, WORDS - 1, Palette.QUIET)
	line.custom_minimum_size.x = 288.0
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_words(title, WORDS + 1, Palette.GOLD if held else Palette.IDLE))
	words.add_child(line)
	button.add_child(words)
	return button


func _add_number(column: VBoxContainer, number: Array) -> void:
	var id: StringName = number[0]
	var row := _row(column, number[2], 158.0)
	var field := _field(number[3], number[4], number[5], float(Bare.number(id)))
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# One value for both.
	field.share(slider)
	row.add_child(slider)
	row.add_child(field)
	var name_of := row.get_child(0) as Label
	var mark := func() -> void:
		name_of.add_theme_color_override("font_color", Palette.IDLE if is_equal_approx(float(Bare.number(id)), float(Bare.shipped(id))) else Palette.GOLD)
	mark.call()
	field.value_changed.connect(func(value: float) -> void:
		turn(id, value)
		mark.call())
	_explain(row, func() -> Array: return [number[2], DevWords.number(number), DevWords.number_now(main, id)])


## Sets a number, and brings what stands in the fight in line with it.
func turn(id: StringName, value: float) -> void:
	_bring_in_line(Bare.set_number.bind(id, value))


## Sets a number of one kind: its health, blow, pace or first stage.
func turn_kind(kind: StringName, column: int, value: float) -> void:
	_bring_in_line(Bare.set_kind.bind(kind, column, value))


func _bring_in_line(change: Callable) -> void:
	var player := main.player
	var share := player.health / player.max_health()
	var before: Array = main.level.enemies.map(Bare.strength_of)
	change.call()
	for i: int in main.level.enemies.size():
		main.level.enemies[i].rescale(Bare.strength_of(main.level.enemies[i]) / before[i])
	# The skill, his dodges and all else he has are worked out again.
	player.inventory.changed.emit()
	if not player.is_dead():
		player.health = share * player.max_health()
	_changed()


func _dress() -> void:
	var player := main.player
	var share := player.health / player.max_health()
	Bare.dress(player.inventory, main.bare)
	# An artifact can change how much he has.
	if not player.is_dead():
		player.health = share * player.max_health()
	_changed()


func _add_stage(column: VBoxContainer) -> void:
	var row := _row(column, "Go to stage", 158.0)
	var field := _field(1, 10, 1, main.level.depth)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	row.add_child(_button("Go", func() -> void:
		field.apply()
		go_to_stage(roundi(field.value))))
	_explain(row, func() -> Array: return ["Go to stage", "Leaves this stage and starts the one you choose, at full health. If the run is shorter than that, it is made longer. Places and bosses take turns: barrow with Hrodvar, forge with Gullveig, ice with Garm, then again.",
		DevWords.enemy(main, &"draugr", clampi(roundi(field.value), 1, 10))])


func go_to_stage(stage: int) -> void:
	# A run is at least as long as the stage he asks for.
	if stage > Bare.length:
		Bare.set_number(&"length", stage)
	close()
	main._start_bare_stage(stage)


func _add_switch(column: VBoxContainer, title: String, says: String, on: bool, action: Callable) -> void:
	var box := CheckBox.new()
	box.text = title
	box.button_pressed = on
	box.add_theme_font_size_override("font_size", WORDS + 1)
	box.toggled.connect(action)
	column.add_child(box)
	_explain(box, func() -> Array: return [title, says, "On" if box.button_pressed else "Off"])


func _add_actions(column: VBoxContainer) -> void:
	column.add_child(_words("Do", 17, Palette.LIT))
	var grid := GridContainer.new()
	grid.columns = 2
	column.add_child(grid)
	var actions: Array[Array] = [
		["Heal", "Fills your health.", func() -> void:
			main.player.health = main.player.max_health()
			_said.text = "Healed."],
		["Kill all but the boss", "Fells every enemy on the map except the boss. The swarm keeps sending more.", func() -> void:
			_said.text = "%d killed." % kill(false)],
		["Kill the boss", "Fells the boss of this stage, wherever it stands. That opens the portal to the next stage.", func() -> void:
			_said.text = "The boss falls." if kill(true) > 0 else "No boss stands here."],
		["Restart the run", "Back to stage 1 with all you have set here. This is how rows with a star take hold.", func() -> void:
			close()
			main._start_bare()],
		["Copy my numbers", "Puts all you have changed on the clipboard as text, to paste to someone.", func() -> void:
			DisplayServer.clipboard_set(Bare.told(main.bare))
			_said.text = "Copied. Paste it anywhere."],
		["Reset everything", "Sets every number, rune level, support rune, enemy kind and artifact back to how the game ships. Your main rune stays. This cannot be undone: copy your numbers first.", func() -> void:
			reset()
			_fill()
			_said.text = "All as the game ships."],
	]
	for action: Array in actions:
		var button := _button(action[0], action[2])
		_explain(button, func() -> Array: return [action[0], action[1], "%d lines to copy." % Bare.told(main.bare).split("\n").size() if action[0] == "Copy my numbers" else ""])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(button)


## Fells the boss, or everyone else. Returns how many.
func kill(boss: bool) -> int:
	var felled := 0
	for enemy: Draugr in main.level.enemies.duplicate():
		if (enemy is Boss) == boss and enemy.health > 0.0:
			enemy.take_hit({&"physical": enemy.max_health * 1000.0}, Vector2.ZERO)
			felled += 1
	return felled


func reset() -> void:
	# One by one, so that the dead who stand there follow.
	for number: Array in Bare.NUMBERS:
		turn(number[0], float(Bare.shipped(number[0])))
	_bring_in_line(Bare.reset)
	main.level.levels = false
	_dress()


func _row(column: VBoxContainer, title: String, wide: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = ROW
	var label := _words(title, WORDS + 1, Palette.IDLE)
	label.custom_minimum_size.x = wide
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	column.add_child(row)
	return row


## A number that can be typed, or stepped with its arrows.
func _field(least: float, most: float, step: float, now: float) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = least
	field.max_value = most
	field.step = step
	field.value = now
	field.select_all_on_focus = true
	field.get_line_edit().add_theme_font_size_override("font_size", WORDS)
	return field


func _button(title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.add_theme_font_size_override("font_size", WORDS)
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _words(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
