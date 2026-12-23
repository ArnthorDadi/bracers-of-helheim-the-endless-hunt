class_name Chest
extends Node2D
## Rattles when the player touches it, then bursts open.

const REACH := 46.0
## Short, because chests are common.
const RATTLE := 0.42
const LID_TIME := 0.3
const LIGHT_TIME := 1.1
const GOLD := Color(1.0, 0.85, 0.4)
const BITS: Array[Color] = [Color(1.0, 0.85, 0.4), Color(1.0, 0.95, 0.7), Color(0.6, 0.38, 0.2)]

var ground: Vector2
## True from the first touch.
var opened := false
var _level: Level
## Since the first touch.
var _age := 0.0
var _burst := false
## At full strength in the dark.
var _light := Node2D.new()


static func create(level: Level, at: Vector2) -> Chest:
	var chest := Chest.new()
	chest._level = level
	chest.ground = at
	chest.position = Iso.to_screen(at)
	chest._light.material = Iso.glow()
	chest._light.draw.connect(chest._draw_light)
	chest.add_child(chest._light)
	return chest


func _process(delta: float) -> void:
	if not opened:
		if _level.player.is_dead() or ground.distance_to(_level.player.ground) > REACH:
			return
		opened = true
		Sound.play(&"rattle")
	_age += delta
	if not _burst and _age >= RATTLE:
		_burst_open()
	queue_redraw()
	_light.queue_redraw()
	if _age > RATTLE + LIGHT_TIME:
		set_process(false)


func _draw() -> void:
	_shake(self)
	draw_rect(Rect2(-24, -22, 48, 24), Color(0.5, 0.31, 0.16))
	draw_rect(Rect2(-24, -22, 48, 24), Color(0.85, 0.65, 0.3), false, 3.0)
	if _burst:
		draw_rect(Rect2(-20, -30, 40, 8), Color(0.05, 0.04, 0.03))
		# The lid jumps up and drops back onto its hinge.
		var jump := sin(minf(1.0, (_age - RATTLE) / LID_TIME) * PI) * 26.0
		draw_rect(Rect2(-24, -40 - jump, 48, 10), Color(0.36, 0.22, 0.12))
	else:
		draw_rect(Rect2(-26, -36, 52, 15), Color(0.6, 0.38, 0.2))
		draw_rect(Rect2(-26, -36, 52, 15), Color(0.85, 0.65, 0.3), false, 3.0)
		draw_rect(Rect2(-5, -26, 10, 11), Color(1.0, 0.85, 0.4))


func _shake(canvas: Node2D) -> void:
	var shake := 0.0 if _burst else sin(_age * 75.0) * 4.0 * _age / RATTLE
	canvas.draw_set_transform(Vector2(shake, 0), shake * 0.012)


## Leaks out under the lid while it rattles, then shoots up.
func _draw_light() -> void:
	if not opened:
		return
	_shake(_light)
	if not _burst:
		var glow := _age / RATTLE
		_light.draw_rect(Rect2(-24, -24, 48, 2.0 + 3.0 * glow), Color(GOLD, glow))
		return
	var left := maxf(0.0, 1.0 - (_age - RATTLE) / LIGHT_TIME)
	for layer: int in 3:
		var width := (10.0 + layer * 9.0) * left
		if width > 0.5:
			var clear := Color(GOLD, 0.0)
			var bright := Color(GOLD, 0.3 * left)
			_light.draw_polygon([Vector2(-width * 0.6, -28), Vector2(width * 0.6, -28),
				Vector2(width * 1.5, -190), Vector2(-width * 1.5, -190)], [bright, bright, clear, clear])


func _burst_open() -> void:
	_burst = true
	Sound.play(&"chest")
	_level.player.camera.shake(3.0)
	_level.drop_loot(Loot.Source.CHEST, ground)
	_level.add_effect(Burst.create(ground, 70.0, GOLD))
	_level.add_effect(Shards.create(ground, 22, BITS, Vector2.ZERO, 34.0))
