class_name Main
extends Node
## The loop: clear a map, take the portal, go one map deeper.

## Set before the scene enters the tree. Empty turns saving off, as scripted playtests need.
var save_path := "user://save.json"

@onready var level: Level = $Level
@onready var player: Player = $Level/Actors/Player
@onready var hud: Hud = $Interface/Hud
@onready var bracer_screen: BracerScreen = $Interface/BracerScreen
@onready var pause_menu: PauseMenu = $Interface/PauseMenu
@onready var _travel_view: TravelView = $Interface/TravelView
@onready var _darkness: CanvasModulate = $Level/Darkness


func _ready() -> void:
	Settings.load_once()
	Sound.apply_settings()
	_apply_settings()
	pause_menu.settings_changed.connect(_apply_settings)
	pause_menu.resumed.connect(func() -> void: get_tree().paused = false)
	pause_menu.left.connect(leave)
	level.message.connect(hud.show_message)
	level.announced.connect(hud.announce)
	level.leaving.connect(_save)
	# Deferred, because the portal that asks for the next map is part of the old one.
	level.finished.connect(_go_deeper, CONNECT_DEFERRED)
	player.died.connect(func() -> void:
		Sound.play(&"death")
		Sound.play_music(&"dungeon"))
	var loaded := {"result": SaveFile.Result.MISSING, "depth": 1}
	if save_path != "":
		loaded = SaveFile.read(save_path, player.inventory)
		player.inventory.changed.connect(_save)
	start_map(loaded["depth"])
	if loaded["result"] == SaveFile.Result.BROKEN:
		hud.show_message("Save could not be read. It was set aside and a new game started.", Color(1.0, 0.5, 0.4))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_step_back()
		get_viewport().set_input_as_handled()
	elif pause_menu.visible:
		return
	elif event.is_action_pressed(&"bracer"):
		toggle_bracer()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and player.is_dead() and not bracer_screen.visible:
		restart()


func start_map(depth: int, map_seed: int = randi()) -> void:
	level.build(depth, map_seed)
	hud.clear_for_new_map()
	player.arrive()
	_travel_view.open()
	Sound.play_music(&"dungeon")
	hud.show_message("Depth %d" % depth, Color(0.8, 0.9, 1.0))
	_save()


func _go_deeper() -> void:
	# The player may have left for the title in the same frame.
	if is_queued_for_deletion():
		return
	start_map(level.depth + 1)
	# A point below the player, so the words go above him.
	hud.announce("Depth %d" % level.depth, "The dead grow stronger", Color(0.65, 0.9, 1.0), player.position + Vector2.DOWN)


func toggle_bracer() -> void:
	bracer_screen.visible = not bracer_screen.visible
	Sound.play(&"open")
	get_tree().paused = bracer_screen.visible


## Back to the title screen. Gear and depth are already saved by then.
func leave() -> void:
	_save()
	get_tree().paused = false
	var title: Title = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	title.save_path = save_path
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	queue_free()


## A new map at the same depth. Death costs the map, never the loot.
func restart() -> void:
	start_map(level.depth)


## Esc closes whatever is open. With nothing open, it pauses.
func _step_back() -> void:
	if bracer_screen.visible:
		if not bracer_screen.put_back():
			toggle_bracer()
	elif pause_menu.visible:
		pause_menu.back()
	else:
		get_tree().paused = true
		pause_menu.open()


func _apply_settings() -> void:
	_darkness.color = Settings.darkness()


## Runs on every inventory change and every new map, so quitting at any time is safe.
func _save() -> void:
	# The map counts as cleared once the portal has him, even if the game is left on the way.
	var depth := level.depth + (1 if level.portal != null and level.portal.is_taking() else 0)
	if save_path != "" and not SaveFile.write(save_path, player.inventory, depth):
		hud.show_message("Could not save the game!", Color(1.0, 0.5, 0.4))
