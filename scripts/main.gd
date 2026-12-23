class_name Main
extends Node

@onready var arena: Arena = $Arena
@onready var player: Player = $Arena/Actors/Player
@onready var bracer_screen: BracerScreen = $Interface/BracerScreen


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"bracer"):
		toggle_bracer()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and player.is_dead() and not bracer_screen.visible:
		restart()


func toggle_bracer() -> void:
	bracer_screen.visible = not bracer_screen.visible
	get_tree().paused = bracer_screen.visible


## Starts over from wave 1 and keeps the build.
func restart() -> void:
	arena.reset()
	player.revive()
