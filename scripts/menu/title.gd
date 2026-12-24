class_name Title
extends Control
## First screen: continue, start over, change settings or quit.

const MENU_AT := Vector2(78, 372)
const FADE := 0.6
## Of a row that destroys something.
const DANGER := Color(1.0, 0.42, 0.36)
## Added to the name of a save that New game replaced. Only the last one is kept.
const OLD := ".old"
const KEYS := "↑ ↓   choose          Enter   select          Esc   back"
## How far the picture comes closer when the game starts.
const ZOOM := 1.18

## Set before the scene enters the tree. Empty means no save, as scripted playtests need.
var save_path := "user://save.json"

## True once this run of the game has gone sparring, so that leaving it comes back to the menu.
static var _sparred := false

## Set when Sparring is chosen from the menu.
var _spar_chosen := ""
var _page: MenuList
var _leaving := false
var _art := TitleArt.new()
var _curtain := ColorRect.new()


func _ready() -> void:
	Settings.load_once()
	Settings.apply_to_window(get_window())
	Sound.apply_settings()
	Sound.play_music(&"title")
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	var title := RuneTitle.new()
	title.position = Vector2(84, 74)
	add_child(title)
	_curtain.color = Color.BLACK
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.z_index = 10
	add_child(_curtain)
	create_tween().tween_property(_curtain, "modulate:a", 0.0, 0.9)
	# On the dark stone of the ledge, clear of the rows.
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	add_child(_foot(KEYS if version == "" else "%s          v%s" % [KEYS, version], Vector2(-28.0, -36.0)))
	show_menu()
	if _spar_request() != "":
		play()


## The kind asked for with `-- spar [kind]` on the command line. Empty when none was, or it is done.
func _spar_request() -> String:
	var args := OS.get_cmdline_user_args()
	var at := args.find("spar")
	if at < 0 or _sparred:
		return ""
	return args[at + 1] if at + 1 < args.size() else "draugr"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not _leaving:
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


## The picture answers this row while it is the chosen one.
func _answers(row: Button, mood: TitleArt.Mood) -> void:
	row.focus_entered.connect(_art.set_mood.bind(mood))


## 1240 as "1,240".
static func grouped(number: int) -> String:
	var digits := str(number)
	var out := ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return out


func show_menu() -> void:
	var menu := MenuList.new()
	menu.carved = true
	var saved := SaveFile.peek(save_path)
	var depth: int = saved.get("depth", 0)
	if depth > 0:
		_answers(menu.add_item("Continue", play), TitleArt.Mood.READY)
		menu.add_note("Depth %d   ·   %s gold   ·   saved %s" % [depth, grouped(saved["gold"]), SaveFile.ago(saved["age"])])
		if saved["bracer"] != "":
			var runes: int = saved["runes"]
			menu.add_note("%s   ·   %d rune%s" % [saved["bracer"], runes, "" if runes == 1 else "s"], (saved["color"] as Color).lerp(MenuList.NOTE, 0.25))
		# A little air before the next row.
		menu.add_note("").custom_minimum_size.y = 6
	_answers(menu.add_item("New game", play if depth == 0 else ask_new_game.bind(saved)), TitleArt.Mood.READY)
	_answers(menu.add_item("Sparring", show_sparring), TitleArt.Mood.SPAR)
	_answers(menu.add_item("Settings", show_settings), TitleArt.Mood.CALM)
	_answers(menu.add_item("Quit", get_tree().quit), TitleArt.Mood.LEAVE)
	_open(menu)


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
	menu.add_note("Depth %d   ·   %s gold   ·   all your loot and runes" % [saved["depth"], grouped(saved["gold"])], Color(0.9, 0.92, 0.95))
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


## Loads the save if there is one, else starts at depth 1.
func play() -> void:
	if _leaving:
		return
	_leaving = true
	_art.strike()
	# Inside the picture, or a tall window would show its edge.
	_art.pivot_offset = _art.viking_at().clamp(Vector2.ZERO, _art.size)
	var tween := create_tween()
	tween.tween_property(_art, "scale", Vector2.ONE * ZOOM, FADE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_curtain, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		main.save_path = save_path
		main.spar = _spar_chosen if _spar_chosen != "" else _spar_request()
		_sparred = _sparred or main.spar != ""
		get_tree().root.add_child(main)
		get_tree().current_scene = main
		queue_free())


func _open(page: MenuList) -> void:
	_art.set_mood(TitleArt.Mood.CALM)
	if _page != null:
		_page.queue_free()
	_page = page
	add_child(page)
	# Tall pages move up, so the last button stays on screen.
	page.position = Vector2(MENU_AT.x, minf(MENU_AT.y, size.y - page.get_combined_minimum_size().y - 24.0))
	page.focus_first()
