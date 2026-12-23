class_name SettingsMenu
extends MenuList
## Every change applies at once and is saved.

signal closed
signal changed


func _ready() -> void:
	add_heading("Settings")
	add_switch("Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		_commit())
	add_switch("V-Sync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
		_commit())
	add_switch("Damage numbers", Settings.damage_numbers, func(on: bool) -> void:
		Settings.damage_numbers = on
		_commit())
	add_slider("Screen shake", Settings.screen_shake, func(value: float) -> void:
		Settings.screen_shake = value
		_commit())
	add_slider("Dungeon light", Settings.brightness, func(value: float) -> void:
		Settings.brightness = value
		_commit())
	add_item("Back", closed.emit)


func _commit() -> void:
	Settings.apply_to_window(get_window())
	Settings.save()
	changed.emit()
