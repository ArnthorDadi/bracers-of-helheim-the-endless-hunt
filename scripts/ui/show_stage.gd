class_name ShowStage
extends SubViewportContainer
## A small stage on which one of the dead does what he does. It is the game itself: a level of its own with the real
## one's floor under it, and a hunter nobody sees for him to go at, so what is shown is what he will do.

const LEVEL: PackedScene = preload("res://scenes/show_level.tscn")
## How large he is shown at most and at least.
const NEAREST := 1.7
const FURTHEST := 0.62
## The most of the stage's height the one shown may fill. A boss gets less: what he throws and calls needs the room.
const TALLEST := 0.5
const BOSS_TALLEST := 0.3
## A boss does more as he is worn down. On the card that comes by itself: this long after he woke, and after each
## call, he is brought under the health at which he calls the dead next. This long after the last, it starts over.
const CALL_EVERY := 7.0
const AGAIN_AFTER := 11.0
## A boss goes at two places in turn, both on the near side of where he woke, so he is seen from the front and what
## he throws stays on the stage.
const MARKS: Array[Vector2] = [Vector2(190, 0), Vector2(0, 190)]
## How near he comes to one before the other is the one he goes at.
const REACHED := 120.0
## How fast the view follows them.
const FOLLOW := 4.0

var level: Level
var shown: Draugr
var _view := SubViewport.new()
var _camera := Camera2D.new()
var _of: Draugr
var _real: Level
var _next_in := 0.0
var _woke_at: Vector2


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
	_of = enemy
	_real = real
	_next_in = CALL_EVERY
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
	hunter.visible = false
	hunter.use_mouse = false
	hunter.camera.enabled = false
	hunter.place(real.player.ground)
	level.player_field = level.map.distance_field(DungeonMap.to_cell(hunter.ground), Level.FIELD_LIMIT)
	shown = level.spawn(load(enemy.scene_file_path) as PackedScene, enemy.ground)
	shown.rolled = enemy.rolled
	shown.take_numbers()
	if enemy.elite_at >= 0:
		shown.make_elite(enemy.elite_at)
	if shown is Boss:
		level.boss = shown as Boss
		(shown as Boss).of_round = (enemy as Boss).of_round
		shown.take_numbers()
	_woke_at = shown.ground
	if shown is Boss:
		_stand_off()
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
	_of = null
	_real = null


func _process(delta: float) -> void:
	if level != null and is_instance_valid(shown):
		_frame(1.0 - exp(-FOLLOW * delta))
		_wear_down(delta)


## A boss is taken through all he does, and then from the start again.
func _wear_down(delta: float) -> void:
	var boss := shown as Boss
	if boss == null:
		return
	if boss.is_idle() and boss.ground.distance_to(level.player.ground) < REACHED:
		_stand_off()
	_next_in -= delta
	if _next_in > 0.0:
		return
	if boss.calls_left() > 0:
		boss.health = boss.max_health * boss.next_call_at() - 1.0
		_next_in = CALL_EVERY if boss.calls_left() > 1 else AGAIN_AFTER
	elif is_instance_valid(_of) and is_instance_valid(_real):
		play(_of, _real)


## The hunter nobody sees stands at the mark further from the boss.
func _stand_off() -> void:
	var marks := MARKS.map(func(mark: Vector2) -> Vector2: return level.map.constrain(_woke_at + mark, Player.RADIUS))
	marks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(shown.ground) > b.distance_to(shown.ground))
	level.player.place(marks[0])
	level.player_field = level.map.distance_field(DungeonMap.to_cell(marks[0]), Level.FIELD_LIMIT)


## Him in view, and as large as the room he needs allows.
func _frame(share: float) -> void:
	var tall := shown.bar_height
	var zoom := clampf(size.y * (BOSS_TALLEST if shown is Boss else TALLEST) / tall, FURTHEST, NEAREST)
	_camera.zoom = _camera.zoom.lerp(Vector2.ONE * zoom, share)
	_camera.position = _camera.position.lerp(shown.position + Vector2(0, -tall / 2.0), share)
