class_name Title
extends Control
## First screen: continue, start over, change settings or quit.

const MENU_AT := Vector2(78, 372)
## Of a row that destroys something.
const DANGER := Palette.DANGER
## Added to the name of a save that New game replaced. Only the last one is kept.
const OLD := ".old"
const KEYS := "Arrows   choose          Enter   select          Esc   back"

## Set before the scene enters the tree. Empty means no save, as scripted playtests need.
var save_path := "user://save.json"

## Whether the menu offers the whole game too: hunts, home, the map, sparring. This branch plays the bare run
## alone; `-- whole` on the command line, and the playtest of the menu, ask for the rest.
static var whole := false

## True once this run of the game has gone sparring, so that leaving it comes back to the menu.
static var _sparred := false

## Set when Sparring is chosen from the menu.
var _spar_chosen := ""
## The skill chosen for a bare run. Empty when it is not that.
var _bare_chosen: StringName = &""
var _page: MenuList
var _leaving := false
var _art := TitleGate.new()
var _curtain := ColorRect.new()


func _ready() -> void:
	whole = whole or OS.get_cmdline_user_args().has("whole")
	Settings.load_once()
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
	add_child(_foot(KEYS if version == "" else "%s          v%s" % [KEYS, version], Vector2(-28.0, -12.0)))
	show_menu()
	if _spar_request() != "":
		# Asked for on the command line: straight in, without the walk through the gate.
		_leaving = true
		# Not now: the tree is still being built, and cannot take the game as a new child yet.
		_start.call_deferred()


## The kind asked for with `-- spar [kind]` on the command line. Empty when none was, or it is done.
func _spar_request() -> String:
	var args := OS.get_cmdline_user_args()
	var at := args.find("spar")
	if at < 0 or _sparred:
		return ""
	return args[at + 1] if at + 1 < args.size() else "draugr"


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


## 1240 as "1,240".
static func grouped(number: int) -> String:
	var digits := str(number)
	var out := ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return out


## The first page is no list: its choices lie in a row under the gate, and the gate answers the chosen one.
func show_menu() -> void:
	if _page != null:
		_page.queue_free()
		_page = null
	_art.clear_rows()
	if not whole:
		_art.depth = 0
		_art.add_row("Play", show_bare, TitleGate.Mood.READY, "One skill, three stages")
		_add_last_rows()
		return
	var saved := SaveFile.peek(save_path)
	var depth: int = saved.get("depth", 0)
	_art.depth = depth
	if depth > 0:
		var note := "Stage %d   ·   %s gold   ·   saved %s" % [depth, grouped(saved["gold"]), SaveFile.ago(saved["age"])]
		var color := MenuList.NOTE
		if saved["bracer"] != "":
			var runes: int = saved["runes"]
			note += "   ·   %s   ·   %d rune%s" % [saved["bracer"], runes, "" if runes == 1 else "s"]
			color = (saved["color"] as Color).lerp(MenuList.NOTE, 0.25)
		_art.add_row("Continue", play, TitleGate.Mood.READY, note, color)
	_art.add_row("New game", play if depth == 0 else ask_new_game.bind(saved), TitleGate.Mood.READY, "Start at stage 1" if depth == 0 else "Start again at stage 1")
	_art.add_row("Bare run", show_bare, TitleGate.Mood.READY, "One skill, three stages, no upgrades. Nothing is saved")
	_art.add_row("Sparring", show_sparring, TitleGate.Mood.SPAR, "Fight one kind of enemy")
	_add_last_rows()


func _add_last_rows() -> void:
	_art.add_row("Settings", show_settings, TitleGate.Mood.MARKS, "Sound, screen and controls")
	_art.add_row("Quit", get_tree().quit, TitleGate.Mood.LEAVE, "They will wait", MenuList.NOTE, DANGER)
	_art.show_rows(true)


func show_settings() -> void:
	var menu := SettingsMenu.new()
	menu.carved = true
	menu.closed.connect(show_menu)
	menu.controls_wanted.connect(show_controls)
	_open(menu)


func show_controls() -> void:
	var menu := ControlsMenu.new()
	menu.carved = true
	menu.closed.connect(show_settings)
	_open(menu)


## `saved` is what SaveFile.peek told of the game that would be lost.
func ask_new_game(saved: Dictionary) -> void:
	var menu := MenuList.new()
	menu.carved = true
	menu.add_heading("Start over? This deletes your saved game:", 24)
	menu.add_note("Stage %d   ·   %s gold   ·   all your loot and runes" % [saved["depth"], grouped(saved["gold"])], Palette.TEXT)
	if saved["bracer"] != "":
		menu.add_note(saved["bracer"], saved["color"])
	menu.add_note("").custom_minimum_size.y = 6
	menu.add_item("Keep my save", show_menu)
	var delete := menu.add_item("Delete it and start over", func() -> void:
		# Set aside, not destroyed: a wrong press can still be undone by hand.
		DirAccess.rename_absolute(save_path, save_path + OLD)
		play())
	menu.tint(delete, DANGER.darkened(0.15), DANGER)
	_open(menu)


## Fights against one kind of enemy at a time, with the saved gear. Nothing is saved there.
func spar(kind: String) -> void:
	_spar_chosen = kind
	play()


func show_sparring() -> void:
	var menu := SparMenu.new()
	menu.carved = true
	menu.closed.connect(show_menu)
	menu.chosen.connect(spar)
	_open(menu)


## The fight alone, with this skill. His save is neither read nor written.
func fight_bare(rune: StringName) -> void:
	_bare_chosen = rune
	play()


func show_bare() -> void:
	var menu := BareMenu.new()
	menu.carved = true
	menu.closed.connect(show_menu)
	menu.chosen.connect(fight_bare)
	_open(menu)


## Loads the save if there is one, else starts at depth 1. First he walks through the gate.
func play() -> void:
	if _leaving:
		return
	_leaving = true
	if _page != null:
		_page.queue_free()
		_page = null
	var depth: int = SaveFile.peek(save_path).get("depth", 0)
	_art.entered.connect(_start, CONNECT_ONE_SHOT)
	_art.enter("Bare run" if _bare_chosen != &"" else "Sparring" if _spar_chosen != "" else "Stage %s" % TitleGate.roman(maxi(depth, 1)))


func _start() -> void:
	var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.save_path = save_path
	main.bare = _bare_chosen
	main.spar = _spar_chosen if _spar_chosen != "" else _spar_request()
	_sparred = _sparred or main.spar != ""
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
