class_name Title
extends Control
## The start menu, and all there is between two hunts: start one, look at what he has found and
## spend what he earned, change settings or quit.

const MENU_AT := Vector2(78, 372)
## Of a row that destroys something.
const DANGER := Palette.DANGER
## Added to the name of a save he deleted. Only the last one is kept.
const OLD := ".old"

## Set before the scene enters the tree. Empty means no save, as scripted playtests need.
var save_path := "user://save.json"

## What the save holds, for the pages that show and spend it.
var _bag: Inventory
## What the save says of a hunt from before there were rooms: kept as it is.
var _depth := 1
var _page: MenuList
var _leaving := false
var _art := TitleGate.new()
var _curtain := ColorRect.new()


func _ready() -> void:
	Settings.load_once()
	# Every hunt from here is a bare run: what the pages say is said with its numbers.
	Bare.on = true
	# Anew each time: the file may have been changed by hand.
	Bare.load_now()
	Settings.apply_to_window(get_window())
	Sound.apply_settings()
	Pointer.use(Pointer.Kind.ARROW)
	Sound.play_music(&"title")
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	_curtain.color = Color.BLACK
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.z_index = 10
	add_child(_curtain)
	create_tween().tween_property(_curtain, "modulate:a", 0.0, 0.9)
	# In the bottom corner, under the line that says what the chosen row is.
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	if version != "":
		add_child(_foot("v%s" % version, Vector2(-28.0, -12.0)))
	show_menu()


func _unhandled_input(event: InputEvent) -> void:
	# Only from a page: on the first one there is nowhere to go back to.
	if event.is_action_pressed(&"ui_cancel") and not _leaving and _page != null:
		show_menu()


## A quiet line at the bottom edge of the screen.
func _foot(text: String, offset: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(MenuList.NOTE, 0.75))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.8))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_left += offset.x
	label.offset_right += offset.x
	label.offset_top += offset.y
	label.offset_bottom += offset.y
	return label


## The first page is no list: its choices stand beside the gate, and the gate answers the chosen one.
func show_menu() -> void:
	if _page != null:
		_page.queue_free()
		_page = null
	_art.clear_rows()
	var broken := save_path != "" and FileAccess.file_exists(save_path) and SaveFile.peek(save_path).is_empty()
	_read_bag()
	_art.depth = _bag.records["deepest"]
	var note := "Hunt your way out of Hel: %d stages, beginning with %s" % [Bare.length, RuneLibrary.find(first_skill()).title]
	if broken:
		note = "Your save cannot be read. It is set aside, and you start with nothing"
	elif Bare.unreadable:
		note = "balance.cfg cannot be read. Playing with the shipped numbers"
	elif Bare.is_tuned():
		note += ". Your changes from balance.cfg are on"
	_art.add_row("New hunt", play, TitleGate.Mood.READY, note, DANGER if broken or Bare.unreadable else MenuList.NOTE)
	_art.add_row("Collection", show_collection, TitleGate.Mood.MARKS, "%d %s and %d renown to spend on upgrades and runes" % [_bag.souls, "soul" if _bag.souls == 1 else "souls", _bag.renown])
	_art.add_row("Settings", show_settings, TitleGate.Mood.MARKS, "Sound, screen and controls")
	_art.add_row("Quit", get_tree().quit, TitleGate.Mood.LEAVE, "They will wait", MenuList.NOTE, DANGER)
	_art.show_rows(true)


## Reads the save anew. A broken one is set aside.
func _read_bag() -> void:
	_bag = Inventory.new()
	_depth = 1
	if save_path != "":
		_depth = SaveFile.read(save_path, _bag)["depth"]
	RuneLibrary.known = _bag.known
	RuneLibrary.main = _bag.main_rune


## The skill a hunt begins with: his main rune, or the first where that one has no place in a bare run.
func first_skill() -> StringName:
	return _bag.main_rune if Bare.SKILLS.any(func(row: Array) -> bool: return row[0] == _bag.main_rune) else Bare.SKILLS[0][0]


func show_collection() -> void:
	var page := CollectionView.new()
	page.inventory = _bag
	_open_screen(page)


## A full page over the menu. What he buys or chooses there is written at once.
func _open_screen(page: ScreenFrame) -> void:
	_art.show_rows(false)
	# The name over the gate would show through beside the page's heading.
	_art.modulate = Color.WHITE.darkened(0.7)
	add_child(page)
	var keep := func() -> void:
		if save_path != "":
			SaveFile.write(save_path, _bag, _depth)
	_bag.changed.connect(keep)
	page.closed.connect(func() -> void:
		page.queue_free()
		_art.modulate = Color.WHITE
		if not is_queued_for_deletion():
			show_menu())
	page.open()


func show_settings() -> void:
	var menu := SettingsMenu.new()
	menu.carved = true
	menu.can_wipe = not SaveFile.peek(save_path).is_empty()
	menu.closed.connect(show_menu)
	menu.controls_wanted.connect(show_controls)
	menu.wipe_wanted.connect(ask_wipe)
	_open(menu)


func show_controls() -> void:
	var menu := ControlsMenu.new()
	menu.carved = true
	menu.closed.connect(show_settings)
	_open(menu)


func ask_wipe() -> void:
	var menu := MenuList.new()
	menu.carved = true
	menu.add_heading("Delete all your progress?", 24)
	menu.add_note("Souls, renown, upgrades, runes and all you have found.", Palette.TEXT)
	menu.add_note("").custom_minimum_size.y = 6
	menu.add_item("Keep it", show_settings)
	menu.tint(menu.add_item("Delete it", func() -> void:
		# Set aside, not destroyed: a wrong press can still be undone by hand.
		DirAccess.rename_absolute(save_path, save_path + OLD)
		show_menu()), DANGER.darkened(0.15), DANGER)
	_open(menu)


## A new hunt with his main rune. First he walks through the gate.
func play() -> void:
	if _leaving:
		return
	_leaving = true
	_art.entered.connect(_start, CONNECT_ONE_SHOT)
	_art.enter("New hunt")


func _start() -> void:
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.save_path = save_path
	main.bare = first_skill()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	queue_free()


func _open(page: MenuList) -> void:
	_art.show_rows(false)
	if _page != null:
		_page.queue_free()
	_page = page
	add_child(page)
	# Tall pages move up, so the last button stays on screen.
	page.position = Vector2(MENU_AT.x, minf(MENU_AT.y, size.y - page.get_combined_minimum_size().y - 24.0))
	page.focus_first()
