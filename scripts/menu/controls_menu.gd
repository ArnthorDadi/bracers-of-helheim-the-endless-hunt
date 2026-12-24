class_name ControlsMenu
extends MenuList
## What every key does. Reached from the settings, so the game screen need not say it.

signal closed

## What is done, and with what.
const KEYS: Array[Array] = [
	["Move", "W A S D"],
	["Aim", "Mouse"],
	["Use a rune", "The key shown on its slot"],
	["Dodge", "Space"],
	["Use what you stand at", "F"],
	["Gear and bag", "I"],
	["Stats", "C"],
	["Map", "Tab"],
	["Menu, or back", "Esc"]]


func _ready() -> void:
	row_height = 38.0
	add_theme_constant_override("separation", 5)
	add_heading("Controls")
	for key: Array in KEYS:
		var line := add_note("%s" % key[0], Color(0.9, 0.92, 0.95))
		line.add_theme_font_size_override("font_size", 19)
		line.custom_minimum_size = Vector2(430, 26)
		var with := Label.new()
		with.text = key[1]
		with.add_theme_font_size_override("font_size", 19)
		with.add_theme_color_override("font_color", MenuList.LIT)
		with.add_theme_constant_override("outline_size", 5)
		with.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
		with.position = Vector2(250, 0)
		line.add_child(with)
	add_note("").custom_minimum_size.y = 6
	add_item("Back", closed.emit)
