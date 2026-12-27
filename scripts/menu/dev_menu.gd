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

var main: Main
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
	page.add_child(_words("Dev menu    P or Esc: back to the fight.    * = from the next stage or restart", 16, Palette.GOLD))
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
	_said = _words("", 14, Palette.BETTER)
	page.add_child(_said)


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
	var level := main.level
	var player := main.player
	var share := player.health / player.max_health()
	var before := [Bare.strength(level.depth, false), Bare.strength(level.depth, true)]
	Bare.set_number(id, value)
	for enemy: Draugr in level.enemies:
		var was: Vector3 = before[int(enemy is Boss)]
		var now := Bare.strength(level.depth, enemy is Boss)
		enemy.rescale(Vector3(_times(was.x, now.x), _times(was.y, now.y), _times(was.z, now.z)))
	# The skill, his dodges and all else he has are worked out again.
	player.inventory.changed.emit()
	if not player.is_dead():
		player.health = share * player.max_health()


## A blow that was turned down to nothing cannot be turned up again: those who stand there keep a trace of it.
static func _times(was: float, now: float) -> float:
	return maxf(now, 0.0001) / maxf(was, 0.0001)


func _dress() -> void:
	Bare.dress(main.player.inventory, main.bare)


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
	Bare.reset()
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
	button.pressed.connect(action)
	return button


func _words(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
