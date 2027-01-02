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
## How he is shown (`how`, and Foe.does). As he is by himself, with the hunter right before him or well away from him, falling, so
## that what his death does is seen, or with two wounded draugr beside him, for one who does his work on others.
const BY_HIMSELF := &""
const NEAR := &"near"
const FAR := &"far"
const FALLS := &"falls"
const COMPANY := &"company"
## How far from him the hunter nobody sees stands then.
const NEAR_BY := 64.0
const FAR_OFF := 300.0
## One who is to fall falls this long after he woke, and it starts over this long after that: time for what his death
## does, and little more, for the stage stands empty then. What is shown from afar starts over after OVER_AFTER.
const FALLS_AFTER := 1.4
const FALLEN_FOR := 2.2
const OVER_AFTER := 5.5
## One who is gone from the stage by what he does himself is shown anew after this long.
const GONE_FOR := 1.6
## Where his company stands, from him, and how much of their health they have left.
const BESIDE := 70.0
const COMPANY_HEALTH := 0.5
const COMPANY_SCENE := "res://scenes/draugr.tscn"


## All the stage needs of one of the dead to stand another like him: taken when he is first seen, for by the time
## his card comes he may have fallen.
class Likeness:
	var scene: PackedScene
	var at: Vector2
	var rolled := Keeping.WORN
	var elite := -1
	var of_round := 0


var level: Level
var shown: Draugr
var _view := SubViewport.new()
var _camera := Camera2D.new()
var _of: Likeness
var _real: Level
var _how := BY_HIMSELF
var _next_in := 0.0
var _falls_in := 0.0
var _over_in := 0.0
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


## One of the dead as the stage keeps him. An elite is kept as one only where the card is about what makes him one.
static func likeness(enemy: Draugr) -> Likeness:
	var like := Likeness.new()
	like.scene = load(enemy.scene_file_path) as PackedScene
	like.at = enemy.ground
	like.rolled = enemy.rolled
	if enemy.elite_at >= 0 and Foes.elites()[enemy.elite_at].title == enemy.tip_title:
		like.elite = enemy.elite_at
	if enemy is Boss:
		like.of_round = (enemy as Boss).of_round
	return like


## Stands one like him where he stood on `real`, and a hunter where the hunter stands, and lets him at him. `how`
## is one of the ways above.
func play(like: Likeness, real: Level, how := BY_HIMSELF) -> void:
	# The view stays where it was when he is only shown anew.
	var first := level == null
	clear()
	_of = like
	_real = real
	_how = how
	_next_in = CALL_EVERY
	_falls_in = FALLS_AFTER if how == FALLS else 0.0
	_over_in = FALLS_AFTER + FALLEN_FOR if how == FALLS else OVER_AFTER if how == FAR else 0.0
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
	var way := like.at.direction_to(real.player.ground)
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	var stands := real.player.ground
	if how == NEAR or how == FAR:
		stands = level.map.constrain(like.at + way * (NEAR_BY if how == NEAR else FAR_OFF), Player.RADIUS)
	hunter.place(stands)
	level.player_field = level.map.distance_field(DungeonMap.to_cell(hunter.ground), Level.FIELD_LIMIT)
	shown = level.spawn(like.scene, like.at)
	shown.rolled = like.rolled
	shown.take_numbers()
	if like.elite >= 0:
		shown.make_elite(like.elite)
	if shown is Boss:
		level.boss = shown as Boss
		(shown as Boss).of_round = like.of_round
		shown.take_numbers()
	_woke_at = shown.ground
	if shown is Boss:
		_stand_off()
	if how == COMPANY:
		for side: float in [-1.0, 1.0]:
			var other := level.spawn(load(COMPANY_SCENE) as PackedScene, like.at + way.orthogonal() * side * BESIDE)
			other.health = other.max_health * COMPANY_HEALTH
			level.wake(other)
	level.wake(shown)
	level.add_child(_camera)
	_camera.make_current()
	if first:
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
	if level == null:
		return
	if is_instance_valid(shown):
		_frame(1.0 - exp(-FOLLOW * delta))
		_wear_down(delta)
		if _falls_in > 0.0:
			_falls_in -= delta
			if _falls_in <= 0.0:
				shown.take_hit({&"physical": shown.max_health * 1000.0}, Vector2.ZERO)
	elif _over_in <= 0.0:
		_over_in = GONE_FOR
	if _over_in > 0.0:
		_over_in -= delta
		if _over_in <= 0.0 and is_instance_valid(_real):
			play(_of, _real, _how)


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
	elif is_instance_valid(_real):
		play(_of, _real, _how)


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
