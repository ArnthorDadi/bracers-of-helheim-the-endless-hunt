class_name SettingsMenu
extends MenuList
## Every change applies at once and is saved.

signal closed
signal changed
## He asked what the keys do.
signal controls_wanted


func _ready() -> void:
	# Tighter than other pages, so everything fits below the title.
	row_height = 38.0
	add_theme_constant_override("separation", 3)
	add_heading("Settings")
	add_slider("Sound", Settings.sound_volume, func(value: float) -> void:
		Settings.sound_volume = value
		_commit()
		Sound.play(&"hit"))
	add_slider("Music", Settings.music_volume, func(value: float) -> void:
		Settings.music_volume = value
		_commit())
	add_switch("Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		_commit())
	add_switch("V-Sync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
		_commit())
	add_switch("Damage numbers", Settings.damage_numbers, func(on: bool) -> void:
		Settings.damage_numbers = on
		_commit())
	add_switch("Auto attack", Settings.auto_fire, func(on: bool) -> void:
		Settings.auto_fire = on
		_commit())
	add_slider("Screen effects", Settings.screen_effects, func(value: float) -> void:
		Settings.screen_effects = value
		_commit())
	add_slider("Dungeon light", Settings.brightness, func(value: float) -> void:
		Settings.brightness = value
		_commit())
	add_item("Controls", controls_wanted.emit)
	add_item("Back", closed.emit)


func _commit() -> void:
	Settings.apply_to_window(get_window())
	Sound.apply_settings()
	Settings.save()
	changed.emit()
