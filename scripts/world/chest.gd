class_name Chest
extends Node2D
## Opens when the player touches it.

const REACH := 46.0

var ground: Vector2
var opened := false
var _level: Level


static func create(level: Level, at: Vector2) -> Chest:
	var chest := Chest.new()
	chest._level = level
	chest.ground = at
	chest.position = Iso.to_screen(at)
	return chest


func _process(_delta: float) -> void:
	if opened or _level.player.is_dead() or ground.distance_to(_level.player.ground) > REACH:
		return
	opened = true
	Sound.play(&"chest")
	_level.drop_loot(Loot.Source.CHEST, ground)
	_level.add_effect(Burst.create(ground, 70.0, Color(1.0, 0.85, 0.4)))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-24, -22, 48, 24), Color(0.5, 0.31, 0.16))
	draw_rect(Rect2(-24, -22, 48, 24), Color(0.85, 0.65, 0.3), false, 3.0)
	if opened:
		draw_rect(Rect2(-24, -46, 48, 10), Color(0.36, 0.22, 0.12))
		draw_rect(Rect2(-20, -30, 40, 8), Color(0.05, 0.04, 0.03))
	else:
		draw_rect(Rect2(-26, -36, 52, 15), Color(0.6, 0.38, 0.2))
		draw_rect(Rect2(-26, -36, 52, 15), Color(0.85, 0.65, 0.3), false, 3.0)
		draw_rect(Rect2(-5, -26, 10, 11), Color(1.0, 0.85, 0.4))
