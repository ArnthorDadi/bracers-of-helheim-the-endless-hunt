class_name ShowStage
extends SubViewportContainer
## A small stage on which one of the dead does what he does, to a hunter who only stands there. It is the game itself:
## a level of its own with the real one's floor under it, so what is shown is what he will do.

const LEVEL: PackedScene = preload("res://scenes/show_level.tscn")
## How large the two are shown at most and at least, and how much of the stage the way between them may take.
const NEAREST := 1.7
const FURTHEST := 0.75
const BETWEEN := 0.5
## The most of the stage's height the one shown may fill.
const TALLEST := 0.62
## How fast the view follows them.
const FOLLOW := 4.0

var level: Level
var shown: Draugr
var _view := SubViewport.new()
var _camera := Camera2D.new()


func _init(p_size: Vector2) -> void:
	size = p_size
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view.size = Vector2i(p_size)
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_view)


## Stands one like `enemy` where he stands on `real`, and a hunter where the hunter stands, and lets him at him.
func play(enemy: Draugr, real: Level) -> void:
	clear()
	level = LEVEL.instantiate()
	level.is_show = true
	level.locks = false
	level.timed = false
	_view.add_child(level)
	level.hit_stop.muted = true
	level.map = real.map
	level.depth = real.depth
	level.biome = real.biome
	var hunter := level.player
	hunter.puppet = true
	hunter.use_mouse = false
	hunter.camera.enabled = false
	hunter.place(real.player.ground)
	level.player_field = level.map.distance_field(DungeonMap.to_cell(hunter.ground), Level.FIELD_LIMIT)
	shown = level.spawn(load(enemy.scene_file_path) as PackedScene, enemy.ground)
	if enemy.elite_at >= 0:
		shown.make_elite(enemy.elite_at)
	if shown is Boss:
		level.boss = shown as Boss
		(shown as Boss).of_round = (enemy as Boss).of_round
		shown.take_numbers()
	level.wake(shown)
	level.add_child(_camera)
	_camera.make_current()
	_frame(1.0)


func clear() -> void:
	if level != null:
		if _camera.get_parent() == level:
			level.remove_child(_camera)
		level.queue_free()
	level = null
	shown = null


func _process(delta: float) -> void:
	if level != null and is_instance_valid(shown):
		_frame(1.0 - exp(-FOLLOW * delta))


## Both of them in view, and as large as that allows.
func _frame(share: float) -> void:
	var hunter := level.player.position + Vector2(0, -30)
	# A boss stands taller than the hunter by far: his middle is higher, and he needs more room.
	var tall := shown.bar_height
	var other := shown.position + Vector2(0, -tall / 2.0)
	var apart := (other - hunter).abs()
	var fits := minf(size.x * BETWEEN / maxf(apart.x, 1.0), size.y * BETWEEN / maxf(apart.y, 1.0))
	var zoom := clampf(minf(fits, size.y * TALLEST / tall), FURTHEST, NEAREST)
	_camera.zoom = _camera.zoom.lerp(Vector2.ONE * zoom, share)
	_camera.position = _camera.position.lerp((hunter + other) / 2.0, share)
