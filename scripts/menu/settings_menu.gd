class_name SettingsMenu
extends MenuList
## Every change applies at once and is saved.

signal closed
signal changed
## He asked what the keys do.
signal controls_wanted
## He wants to be told everything again: the lessons of a first hunt, and who each of the dead is.
signal hints_wanted
## He wants all of his progress gone.
signal wipe_wanted

## Whether there is progress to delete here. Not from the pause menu: the game he plays would write it again.
var can_wipe := false


## Each setting's slider or switch, by the name of its value in Settings.
var _shown: Dictionary[StringName, Control] = {}


func _ready() -> void:
	# Tighter than other pages, so everything fits below the title.
	row_height = 38.0
	add_theme_constant_override("separation", 3)
	add_heading("Settings")
	_shown[&"sound_volume"] = add_slider("Sound", Settings.sound_volume, func(value: float) -> void:
		Settings.sound_volume = value
		_commit()
		Sound.play(&"hit"))
	_shown[&"music_volume"] = add_slider("Music", Settings.music_volume, func(value: float) -> void:
		Settings.music_volume = value
		_commit())
	_shown[&"fullscreen"] = add_switch("Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		_commit())
	_shown[&"vsync"] = add_switch("V-Sync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
		_commit())
	_shown[&"damage_numbers"] = add_switch("Damage numbers", Settings.damage_numbers, func(on: bool) -> void:
		Settings.damage_numbers = on
		_commit())
	_shown[&"auto_fire"] = add_switch("Auto attack", Settings.auto_fire, func(on: bool) -> void:
		Settings.auto_fire = on
		_commit())
	# Bodies and walls take the look when they are made, so a change shows from the next stage.
	_shown[&"paper_look"] = add_switch("Paper look (from the next stage)", Paper.on, func(on: bool) -> void:
		Paper.set_on(on)
		_commit())
	_shown[&"screen_effects"] = add_slider("Screen effects", Settings.screen_effects, func(value: float) -> void:
		Settings.screen_effects = value
		_commit())
	_shown[&"brightness"] = add_slider("Dungeon light", Settings.brightness, func(value: float) -> void:
		Settings.brightness = value
		_commit())
	add_item("Controls", controls_wanted.emit)
	var again := add_item("Show hints again")
	again.pressed.connect(func() -> void:
		hints_wanted.emit()
		again.text = "Hints will show again")
	add_item("Reset to defaults", _reset)
	if can_wipe:
		tint(add_item("Delete my progress", wipe_wanted.emit), Palette.DANGER.darkened(0.15), Palette.DANGER)
	add_item("Back", closed.emit)


func _commit() -> void:
	Settings.apply_to_window(get_window())
	Sound.apply_settings()
	Settings.save()
	changed.emit()


## Everything on this page as the game came. Each control is set, so each applies and shows itself.
func _reset() -> void:
	Settings.reset()
	var fresh := {&"sound_volume": Settings.sound_volume, &"music_volume": Settings.music_volume, &"fullscreen": Settings.fullscreen, &"vsync": Settings.vsync,
		&"damage_numbers": Settings.damage_numbers, &"auto_fire": Settings.auto_fire, &"paper_look": Paper.on, &"screen_effects": Settings.screen_effects, &"brightness": Settings.brightness}
	for value: StringName in _shown:
		if _shown[value] is HSlider:
			(_shown[value] as HSlider).value = fresh[value]
		else:
			(_shown[value] as Button).button_pressed = fresh[value]
	_commit()
