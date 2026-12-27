class_name DevMenu
extends Control
## Turns the numbers of a bare run while it is played, to find out what makes its start fun. P or F1 opens it.
## A change holds at once, for him and for the dead that stand there; the rows with a star wait for the next stage.
## All of it is kept (Bare.save), and Copy puts it into words to send.

const KEYS: Array[Key] = [KEY_P, KEY_F1]
const SIZE := Vector2(1240, 690)
const COLUMN := 386.0
const ROW := 26.0
const WORDS := 13
## Which groups stand in which column, after the runes in the first.
const COLUMNS: Array[Array] = [["Skill"], ["Player", "Enemies"], ["Stages"]]

const TABS: Array[String] = ["Numbers", "Enemy types", "Artifacts"]
## Artifacts about experience and finds: a bare run has none of that unless its levels are on.
const NEEDS_LEVELS: Array[StringName] = [&"mead", &"bargain", &"draupnir", &"ring"]

var main: Main
var _tab := 0
var _page: Control
## What is said at the foot of the page, about the last thing done.
var _said: Label


static func is_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and KEYS.has(key.physical_keycode)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())


func open() -> void:
	move_to_front()
	visible = true
	_fill()


func close() -> void:
	visible = false
	Bare.save()
	get_tree().paused = false


func _fill() -> void:
	if _page != null:
		_page.queue_free()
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
	top.add_child(_words("    P or Esc: back to the fight.    * = from the next stage or restart", 15, Palette.GOLD))
	match _tab:
		0:
			_fill_numbers(page)
		1:
			_fill_kinds(page)
		2:
			_fill_artifacts(page)
	_said = _words("", 14, Palette.BETTER)
	page.add_child(_said)


func show_tab(tab: int) -> void:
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
			_add_switch(column, "Can't be hurt", Bare.deathless, func(on: bool) -> void: Bare.deathless = on)
			_add_switch(column, "Level ups with choices", Bare.level_ups, func(on: bool) -> void:
				Bare.level_ups = on
				main.level.levels = on)
			_add_actions(column)


## A row for each kind of the dead: times what all of them have, and the stage it first comes on.
func _fill_kinds(page: VBoxContainer) -> void:
	page.add_child(_words("Times the numbers for all enemies on the first page. A first stage of %d is never." % Bare.NEVER, 14, Palette.QUIET))
	var table := GridContainer.new()
	table.columns = 5
	table.add_theme_constant_override("h_separation", 26)
	table.add_theme_constant_override("v_separation", 5)
	page.add_child(table)
	for head: String in ["Enemy", "Health x", "Damage x", "Speed x", "First stage *"]:
		table.add_child(_words(head, 16, Palette.LIT))
	for row: Array in Bare.KINDS:
		var kind: StringName = row[0]
		var title := _words(row[1], WORDS + 2, Palette.IDLE)
		title.custom_minimum_size.x = 260
		table.add_child(title)
		var mark := func() -> void: title.add_theme_color_override("font_color", Palette.GOLD if Bare.kinds.has(kind) else Palette.IDLE)
		mark.call()
		for column: int in 4:
			if column == 3 and row[2] == 0:
				table.add_child(Control.new())
				continue
			var field := _field(1, Bare.NEVER, 1, Bare.kind_row(kind)[3]) if column == 3 else _field(0.0 if column == 1 else 0.05, 10.0, 0.05, Bare.kind_row(kind)[column])
			field.custom_minimum_size.x = 130
			field.value_changed.connect(func(value: float) -> void:
				turn_kind(kind, column, value)
				mark.call())
			table.add_child(field)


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
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)
	for one: Array in Artifacts.ALL:
		var id: StringName = one[0]
		var button := _button("", Callable())
		button.toggle_mode = true
		button.button_pressed = Bare.artifacts.has(id)
		button.custom_minimum_size = Vector2(402, 39)
		button.tooltip_text = "%s\n%s" % [one[1], one[2]]
		var words := VBoxContainer.new()
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.offset_left = 10.0
		words.offset_top = 1.0
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_constant_override("separation", -3)
		var title := _words(one[1] + (" *" if NEEDS_LEVELS.has(id) else ""), WORDS + 1, Palette.IDLE)
		var says := _words(one[2], WORDS - 1, Palette.QUIET)
		says.custom_minimum_size.x = 384.0
		says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(title)
		words.add_child(says)
		words.modulate.a = 1.0 if Artifacts.fits(id, [main.bare] as Array[StringName]) else 0.45
		button.add_child(words)
		var mark := func() -> void: title.add_theme_color_override("font_color", Palette.GOLD if button.button_pressed else Palette.IDLE)
		mark.call()
		button.toggled.connect(func(on: bool) -> void:
			hold(id, on)
			mark.call())
		grid.add_child(button)


func hold(id: StringName, on: bool) -> void:
	Bare.artifacts.erase(id)
	if on:
		Bare.artifacts.append(id)
	_dress()


func _add_runes(column: VBoxContainer) -> void:
	column.add_child(_words("Runes  (rune, level)", 17, Palette.LIT))
	var skills: Array[StringName] = []
	var names: Array[String] = []
	for skill: Array in Bare.SKILLS:
		skills.append(skill[0])
		names.append(skill[1])
	_add_rune(column, "Main", skills, names, main.bare, 0, func(id: StringName) -> void:
		main.bare = id
		var worn := RuneLibrary.find(id)
		for i: int in Bare.supports.size():
			if Bare.supports[i] != &"" and not RuneLibrary.find(Bare.supports[i]).supports(worn):
				Bare.supports[i] = &""
		_dress()
		# Other supports fit it.
		_fill.call_deferred())
	var fits: Array[StringName] = [&""]
	var words: Array[String] = ["None"]
	for rune: Rune in RuneLibrary.all():
		if rune.supports(RuneLibrary.find(main.bare)):
			fits.append(rune.id)
			words.append("%s: %s" % [rune.title, rune.short])
	for i: int in Bare.supports.size():
		_add_rune(column, "Support %d" % (i + 1), fits, words, Bare.supports[i], i + 1, func(id: StringName) -> void:
			Bare.supports[i] = id
			_dress())


## A row that chooses a rune from a list, and its level.
func _add_rune(column: VBoxContainer, title: String, ids: Array[StringName], names: Array[String], now: StringName, at: int, choose: Callable) -> void:
	var row := _row(column, title, 78.0)
	var list := OptionButton.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.clip_text = true
	list.add_theme_font_size_override("font_size", WORDS)
	for title_at: int in names.size():
		list.add_item(names[title_at])
	list.get_popup().add_theme_font_size_override("font_size", WORDS)
	list.select(maxi(0, ids.find(now)))
	list.item_selected.connect(func(index: int) -> void: choose.call(ids[index]))
	row.add_child(list)
	var level := _field(1, Bare.MOST_LEVEL, 1, Bare.levels[at])
	level.value_changed.connect(func(value: float) -> void:
		Bare.levels[at] = roundi(value)
		_dress())
	row.add_child(level)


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


func _dress() -> void:
	var player := main.player
	var share := player.health / player.max_health()
	Bare.dress(player.inventory, main.bare)
	# An artifact can change how much he has.
	if not player.is_dead():
		player.health = share * player.max_health()


func _add_stage(column: VBoxContainer) -> void:
	var row := _row(column, "Go to stage", 158.0)
	var field := _field(1, 10, 1, main.level.depth)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	row.add_child(_button("Go", func() -> void:
		field.apply()
		go_to_stage(roundi(field.value))))


func go_to_stage(stage: int) -> void:
	# A run is at least as long as the stage he asks for.
	if stage > Bare.length:
		Bare.set_number(&"length", stage)
	close()
	main._start_bare_stage(stage)


func _add_switch(column: VBoxContainer, title: String, on: bool, action: Callable) -> void:
	var box := CheckBox.new()
	box.text = title
	box.button_pressed = on
	box.add_theme_font_size_override("font_size", WORDS + 1)
	box.toggled.connect(action)
	column.add_child(box)


func _add_actions(column: VBoxContainer) -> void:
	column.add_child(_words("Do", 17, Palette.LIT))
	var grid := GridContainer.new()
	grid.columns = 2
	column.add_child(grid)
	var actions: Array[Array] = [
		["Heal", func() -> void:
			main.player.health = main.player.max_health()
			_said.text = "Healed."],
		["Kill all but the boss", func() -> void:
			_said.text = "%d killed." % kill(false)],
		["Kill the boss", func() -> void:
			_said.text = "The boss falls." if kill(true) > 0 else "No boss stands here."],
		["Restart the run", func() -> void:
			close()
			main._start_bare()],
		["Copy my numbers", func() -> void:
			DisplayServer.clipboard_set(Bare.told(main.bare))
			_said.text = "Copied. Paste it anywhere."],
		["Reset everything", func() -> void:
			reset()
			_fill()
			_said.text = "All as the game ships it."],
	]
	for action: Array in actions:
		var button := _button(action[0], action[1])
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
