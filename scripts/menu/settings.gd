class_name Settings
extends RefCounted
## Player preferences. Kept in their own file, so a new game never touches them.

## Empty turns saving off, as scripted playtests need.
static var path := "user://settings.cfg"
static var fullscreen := false
static var vsync := true
static var damage_numbers := true
## This and the ones below go from 0 to 1.
static var screen_effects := 1.0
static var brightness := 0.5
static var sound_volume := 0.8
static var music_volume := 0.7

## Gear below this rarity stays on the ground, or is broken down when `break_junk` is on.
static var pickup := Gear.Rarity.NORMAL
static var break_junk := false
## His skills go off by themselves at the nearest enemy as soon as they are ready. He only moves and dodges.
static var auto_fire := false

static var _loaded := false


## What the settings page shows, as the game came. His keys and what he picks up are not touched.
static func reset() -> void:
	fullscreen = false
	vsync = true
	damage_numbers = true
	auto_fire = false
	Paper.on = true
	screen_effects = 1.0
	brightness = 0.5
	sound_volume = 0.8
	music_volume = 0.7


## Reads the file the first time it is called.
static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if path == "" or file.load(path) != OK:
		return
	fullscreen = bool(file.get_value("video", "fullscreen", fullscreen))
	vsync = bool(file.get_value("video", "vsync", vsync))
	brightness = clampf(float(file.get_value("video", "brightness", brightness)), 0.0, 1.0)
	sound_volume = clampf(float(file.get_value("audio", "sound_volume", sound_volume)), 0.0, 1.0)
	music_volume = clampf(float(file.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	damage_numbers = bool(file.get_value("game", "damage_numbers", damage_numbers))
	pickup = clampi(int(file.get_value("game", "pickup", pickup)), Gear.Rarity.NORMAL, Gear.Rarity.RARE) as Gear.Rarity
	break_junk = bool(file.get_value("game", "break_junk", break_junk))
	auto_fire = bool(file.get_value("game", "auto_fire", auto_fire))
	Paper.on = bool(file.get_value("video", "paper_look", Paper.on))
	var own_keys := {}
	if file.has_section("keys"):
		for action: String in file.get_section_keys("keys"):
			own_keys[action] = String(file.get_value("keys", action, ""))
	Keys.apply(own_keys)
	screen_effects = clampf(float(file.get_value("game", "screen_shake", screen_effects)), 0.0, 1.0)


static func save() -> void:
	if path == "":
		return
	var file := ConfigFile.new()
	file.set_value("video", "fullscreen", fullscreen)
	file.set_value("video", "vsync", vsync)
	file.set_value("video", "brightness", brightness)
	file.set_value("audio", "sound_volume", sound_volume)
	file.set_value("audio", "music_volume", music_volume)
	file.set_value("game", "damage_numbers", damage_numbers)
	file.set_value("game", "screen_shake", screen_effects)
	file.set_value("game", "pickup", pickup)
	file.set_value("game", "break_junk", break_junk)
	file.set_value("game", "auto_fire", auto_fire)
	file.set_value("video", "paper_look", Paper.on)
	var own_keys := Keys.chosen()
	for action: String in own_keys:
		file.set_value("keys", action, own_keys[action])
	file.save(path)


static func apply_to_window(window: Window) -> void:
	var wanted := Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	# A maximized window counts as windowed, so leave it alone.
	if (window.mode == Window.MODE_FULLSCREEN) != fullscreen:
		window.mode = wanted
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


## Light in the dungeon away from the player.
static func darkness() -> Color:
	return Color(0.12, 0.15, 0.24).lerp(Color(0.48, 0.53, 0.68), brightness)
