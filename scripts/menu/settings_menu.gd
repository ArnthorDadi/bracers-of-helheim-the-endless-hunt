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
## What the saga has to say of each row, on paper: written small beside the heading while the row is chosen.
const ASIDES: Dictionary[StringName, String] = {
	&"sound_volume": "So the dead hear you coming.",
	&"music_volume": "The skald is paid by the note.",
	&"fullscreen": "Hel is wide. Your window need not be.",
	&"vsync": "Mends the tears in the picture.",
	&"paper_look": "All of Hel, cut out with scissors.",
	&"screen_effects": "How hard the world shakes back.",
	&"brightness": "Hel is dark. How dark is yours to say.",
	&"damage_numbers": "For those who count their blows.",
	&"auto_fire": "The hand strikes. The feet are still yours.",
	&"controls": "Which finger does what.",
	&"hints": "No shame in asking twice.",
	&"reset": "As it was when the game came.",
	&"wipe": "The saga, unwritten. Think twice.",
	&"back": "Enough. There is hunting to do."}
var _aside := ""
var _head: Label


func _ready() -> void:
	# Tighter than other pages, so everything fits below the title.
	row_height = 38.0
	add_theme_constant_override("separation", 3)
	if inked:
		row_height = 27.0
		font_size = 18
		add_theme_constant_override("separation", 1)
	_head = add_heading("Settings")
	if inked:
		_head.custom_minimum_size.x = 490
		_head.draw.connect(func() -> void:
			var wide := ThemeDB.fallback_font.get_string_size(_aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			_head.draw_string(ThemeDB.fallback_font, Vector2(_head.size.x - wide, _head.size.y / 2.0 + 7.0), _aside, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Palette.faded(Palette.INK, 0.72)))
	_group("Sound")
	_shown[&"sound_volume"] = add_slider("Sound", Settings.sound_volume, func(value: float) -> void:
		Settings.sound_volume = value
		_commit()
		Sound.play(&"hit"))
	_shown[&"music_volume"] = add_slider("Music", Settings.music_volume, func(value: float) -> void:
		Settings.music_volume = value
		_commit())
	_group("Screen")
	_shown[&"fullscreen"] = add_switch("Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		_commit())
	_shown[&"vsync"] = add_switch("V-Sync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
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
	_group("Play")
	_shown[&"damage_numbers"] = add_switch("Damage numbers", Settings.damage_numbers, func(on: bool) -> void:
		Settings.damage_numbers = on
		_commit())
	_shown[&"auto_fire"] = add_switch("Auto attack", Settings.auto_fire, func(on: bool) -> void:
		Settings.auto_fire = on
		_commit())
	_group("")
	_tell(add_item("Controls", controls_wanted.emit), &"controls")
	var again := add_item("Show hints again")
	_tell(again, &"hints")
	again.pressed.connect(func() -> void:
		hints_wanted.emit()
		again.text = "Hints will show again")
	_tell(add_item("Reset to defaults", _reset), &"reset")
	if can_wipe:
		var wipe := add_item("Delete my progress", wipe_wanted.emit)
		_tell(wipe, &"wipe")
		if inked:
			for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
				wipe.add_theme_color_override(state, Palette.inked(Palette.DANGER, Palette.PAGE))
		else:
			tint(wipe, Palette.DANGER.darkened(0.15), Palette.DANGER)
	_tell(add_item("Back", closed.emit), &"back")
	for value: StringName in _shown:
		_tell(_shown[value], value)
		if _shown[value] is HSlider:
			(_shown[value] as HSlider).value_changed.connect(func(_now: float) -> void: queue_redraw())


## While this row is chosen, the saga's word on it stands beside the heading.
func _tell(row: Control, about: StringName) -> void:
	row.focus_entered.connect(func() -> void:
		_aside = ASIDES[about]
		if _head != null:
			_head.queue_redraw())


## In the margin of the leaf, beside what they belong to: the horn sounds as loud as it is set, and the flame
## burns as high as the dungeon is lit.
func _draw() -> void:
	super._draw()
	if not (inked and sheet):
		return
	var ink := MenuList.ink_red()
	var horn := _margin_of(&"sound_volume")
	var loud := (_shown[&"sound_volume"] as HSlider).value
	# The mouth of the horn, and a ring of sound for each third.
	draw_polyline([horn + Vector2(-9, -2.5), horn + Vector2(0, -7), horn + Vector2(0, 7), horn + Vector2(-9, 2.5), horn + Vector2(-9, -2.5)], ink, 1.4, true)
	if loud <= 0.0:
		draw_line(horn + Vector2(5, -5), horn + Vector2(14, 5), ink, 1.4, true)
		draw_line(horn + Vector2(14, -5), horn + Vector2(5, 5), ink, 1.4, true)
	for ring: int in ceili(loud * 3.0):
		draw_arc(horn + Vector2(0.0, 0.0), 6.0 + ring * 5.0, -0.7, 0.7, 8, ink, 1.4, true)
	var torch := _margin_of(&"brightness") + Vector2(4.0, 10.0)
	var high := 7.0 + 17.0 * (_shown[&"brightness"] as HSlider).value
	# The stick it burns on, and the flame: fat at the foot, leaning, with a tongue to one side.
	draw_line(torch + Vector2(-3.5, 0.0), torch + Vector2(3.5, 0.0), Palette.INK, 1.6, true)
	draw_line(torch, torch + Vector2(0.0, 5.0), Palette.INK, 2.0, true)
	draw_polyline([torch + Vector2(-1.0, -1.5), torch + Vector2(-6.0, -high * 0.3), torch + Vector2(-4.5, -high * 0.62), torch + Vector2(-2.0, -high * 0.5), torch + Vector2(0.5, -high), torch + Vector2(3.0, -high * 0.6),
		torch + Vector2(5.5, -high * 0.7), torch + Vector2(6.0, -high * 0.28), torch + Vector2(1.0, -1.5)], ink, 1.4, true)


## The middle of the right margin beside this setting's row.
func _margin_of(value: StringName) -> Vector2:
	var row := _shown[value].get_parent() as Control
	return Vector2(size.x + 16.0, row.position.y + row.size.y / 2.0)


## On paper the rows stand in groups, each under its name. "" is a gap before the rows that are not settings.
func _group(text: String) -> void:
	if not inked:
		return
	if text == "":
		add_note("").custom_minimum_size.y = 4
	else:
		add_group(text)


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
