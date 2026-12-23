class_name Main
extends Node
## The loop: clear a map, take the portal, go one map deeper.

@onready var level: Level = $Level
@onready var player: Player = $Level/Actors/Player
@onready var hud: Hud = $Interface/Hud
@onready var bracer_screen: BracerScreen = $Interface/BracerScreen


func _ready() -> void:
	level.message.connect(hud.show_message)
	# Deferred, because the portal that asks for the next map is part of the old one.
	level.finished.connect(func() -> void: start_map.call_deferred(level.depth + 1))
	start_map(1)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"bracer"):
		toggle_bracer()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and player.is_dead() and not bracer_screen.visible:
		restart()


func start_map(depth: int, map_seed: int = randi()) -> void:
	level.build(depth, map_seed)
	hud.show_message("Depth %d" % depth, Color(0.8, 0.9, 1.0))


func toggle_bracer() -> void:
	bracer_screen.visible = not bracer_screen.visible
	get_tree().paused = bracer_screen.visible


## A new map at the same depth. Death costs the map, never the loot.
func restart() -> void:
	start_map(level.depth)
