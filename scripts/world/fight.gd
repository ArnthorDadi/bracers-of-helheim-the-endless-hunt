class_name Fight
extends Node2D
## Who fights, where, and all that one of them may ask of the other side: who is near, who is awake, what lies on the
## floor, and where to put a blast or a sound. The hunter, the dead and what they throw know this and nothing of the
## stage around it. Level is a fight in a stage.

signal message(text: String, color: Color)

const EXPLODE_RANGE := 120.0
## Kills in one frame that count as a big moment.
const MASS_KILL := 4

@export var player: Player

## The stage.
var depth := 1
## A place that only shows something off (ShowStage): no rooms, no sound, and nothing in it counts.
var is_show := false
## What this map is made of.
var biome := Biome.of(Biome.Kind.BARROW)
var map: DungeonMap
## Everything alive, including sleepers.
var enemies: Array[Draugr] = []
var awake: Array[Draugr] = []
## The lord he fights, or the first of them. Null where none stands.
var boss: Boss
## Whether rooms shut on him, and those in a room he has not come into are out of his reach. Off for a check that
## needs the open floor without its fight.
var locks := true
## The mud that lies on this stage.
var mires: Array[Mire] = []
## What stands in the lord's arena (Cover), standing or broken.
var covers: Array[Cover] = []
## The coals of braziers that went over, each as [the fire, whose blow put it over].
var _coals: Array[Array] = []
## Steps to the player from the cells around him. Enemies follow it around corners.
var player_field: PackedInt32Array = []
## The dead of every kind, held here so that none has to be read from disk in the middle of a fight.
var _bodies: Array = Foes.all.map(func(foe: Foe) -> PackedScene: return foe.scene())
var _kill_frame := -1
var _kills_this_frame := 0

@onready var actors: Node2D = $Actors
@onready var hit_stop: HitStop = $HitStop


func spawn(scene: PackedScene, at: Vector2) -> Draugr:
	var enemy: Draugr = scene.instantiate()
	enemy.setup(self, map.constrain(at, Draugr.RADIUS))
	enemy.rolled = Keeping.roll_dead()
	enemy.rolled_rare = Keeping.roll_dead_rare()
	enemy.take_numbers()
	enemies.append(enemy)
	actors.add_child(enemy)
	return enemy


## Where a line along the ground from `from` to `to` ends: at the first thing standing in the arena that stops it.
func line_to(from: Vector2, to: Vector2) -> Vector2:
	var far := from.distance_to(to)
	var way := from.direction_to(to)
	var end := far
	for cover: Cover in covers:
		if not cover.stops_lines():
			continue
		var along := (cover.ground - from).dot(way)
		if along <= 0.0 or along >= end + Cover.STOPS:
			continue
		if (from + way * along).distance_to(cover.ground) < Cover.STOPS:
			end = minf(end, maxf(0.0, along - Cover.STOPS))
	return from + way * end


## A blow lands on all that stands within `radius` of `at`. `damage` is what spilled coals take each time, and `whose`
## they are.
func strike_covers(at: Vector2, radius: float, damage := 0.0, whose := "") -> void:
	for cover: Cover in covers:
		if cover.ground.distance_to(at) <= radius + Cover.STOPS:
			_strike_cover(cover, damage, whose)


## The same for all that stands within `width` of the line between two places.
func strike_covers_along(from: Vector2, to: Vector2, width: float, damage := 0.0, whose := "") -> void:
	for cover: Cover in covers:
		if Geometry2D.get_closest_point_to_segment(cover.ground, from, to).distance_to(cover.ground) <= width + Cover.STOPS:
			_strike_cover(cover, damage, whose)


func _strike_cover(cover: Cover, damage: float, whose: String) -> void:
	if not cover.strike():
		return
	add_effect(Burst.create(cover.ground, 44.0, Cover.DUST))
	if cover.is_standing():
		sound(&"boss_slam", cover.ground, 1.5)
		return
	# It is down: nobody walks around it any more.
	var at := Array(map.props).find(cover.ground)
	if at >= 0:
		map.props.remove_at(at)
	sound(&"boss_slam", cover.ground, 0.8)
	GroundCrack.smash(self, cover.ground, 50.0, Cover.DUST)
	if cover.kind == Cover.Kind.BRAZIER and damage > 0.0:
		var coals := FireTrail.create_his(self, damage, whose)
		coals.life = Cover.SPILL_LIFE
		coals.wait(0.6)
		for coal: Vector2 in cover.spill():
			coals.light(coal)
		add_effect(coals)
		_coals.append([coals, whose])


## A lord has fallen: the coals his blows spilled go out with him, as his warnings do.
func quench(whose: String) -> void:
	for spilled: Array in _coals:
		if spilled[1] == whose and is_instance_valid(spilled[0]):
			spilled[0].queue_free()
	_coals = _coals.filter(func(spilled: Array) -> bool: return spilled[1] != whose and is_instance_valid(spilled[0]))


## A draugr that attacks at once.
func raise_draugr(at: Vector2) -> void:
	wake(spawn(Foes.of(&"draugr").scene(), at))


## The first of a pack to wake calls the rest.
func wake(enemy: Draugr) -> void:
	if awake.has(enemy):
		return
	awake.append(enemy)
	_bring_to_light(enemy)
	enemy.wake()
	_call_pack(enemy)
	_greet(enemy)


## He is seen from now on.
func _bring_to_light(enemy: Draugr) -> void:
	enemy.unseen = false


## What is heard and told as one of them wakes.
func _greet(enemy: Draugr) -> void:
	sound(&"draugr_wake", enemy.ground)


## One of them fell. What comes of it is the stage's to say.
func on_enemy_died(enemy: Draugr) -> void:
	enemies.erase(enemy)
	awake.erase(enemy)


## Every boss in the fight, the first to come first.
func lords() -> Array[Boss]:
	var found: Array[Boss] = []
	for enemy: Draugr in enemies:
		if enemy is Boss and awake.has(enemy):
			found.append(enemy)
	return found


## Where a step of his ends, if something holds him in. A bare fight holds nobody.
func held(_from: Vector2, to: Vector2) -> Vector2:
	return to


## The same for the dead.
func kept_in(_from: Vector2, to: Vector2) -> Vector2:
	return to


## In a room that has not shut behind him yet: nothing he does reaches in there, and nothing he throws looks for them.
func is_out_of_reach(enemy: Draugr) -> bool:
	return locks and enemy.unseen


## Enemies a circle touches, unless a wall is in between.
func enemies_within(at: Vector2, radius: float) -> Array[Draugr]:
	var found: Array[Draugr] = []
	for enemy: Draugr in enemies:
		if enemy.ground.distance_to(at) <= radius + enemy.radius and not is_out_of_reach(enemy) and map.has_line(at, enemy.ground):
			found.append(enemy)
	return found


func nearest_enemy(at: Vector2, radius: float, skip: Array[Draugr] = []) -> Draugr:
	var best: Draugr = null
	var best_distance := radius
	for enemy: Draugr in enemies:
		var distance := enemy.ground.distance_to(at) - enemy.radius
		if distance <= best_distance and not is_out_of_reach(enemy) and not skip.has(enemy) and map.has_line(at, enemy.ground):
			best = enemy
			best_distance = distance
	return best


func sound(id: StringName, at: Vector2, pitch: float = 1.0) -> void:
	if is_show:
		return
	Sound.play_at(id, at, player.ground, pitch)


func add_effect(effect: Node2D) -> void:
	actors.add_child(effect)


## How many of a kind are about to strike, on the whole map. They take turns (Draugr.may_strike).
func striking(kind: StringName) -> int:
	return awake.reduce(func(count: int, enemy: Draugr) -> int: return count + int(enemy.kind == kind and enemy.is_striking()), 0)


func _call_pack(caller: Draugr) -> void:
	if caller.pack.size() > 1:
		sound(&"howl", caller.ground)
		add_effect(Howl.create(caller.ground, caller.bar_height))
		for other: Draugr in caller.pack:
			if other != caller and is_instance_valid(other):
				other.call_over(other.ground.distance_to(caller.ground))
	caller.pack.clear()


## Freezes time for an elite, or for many kills at once.
func _mark_big_kills(enemy: Draugr) -> void:
	if _kill_frame != Engine.get_process_frames():
		_kill_frame = Engine.get_process_frames()
		_kills_this_frame = 0
	_kills_this_frame += 1
	if enemy.elite_at >= 0:
		hit_stop.strike(0.09)
	elif _kills_this_frame == MASS_KILL:
		hit_stop.strike(0.07)


func _explode(at: Vector2, damage: float) -> void:
	# The delay turns chain reactions into a ripple.
	var exploded_on := map
	await get_tree().create_timer(0.12, false).timeout
	if map != exploded_on:
		return
	add_effect(Burst.create(at, EXPLODE_RANGE, Color(0.5, 1.0, 0.6)))
	sound(&"explode", at)
	for enemy: Draugr in enemies_within(at, EXPLODE_RANGE):
		enemy.take_hit({&"physical": damage}, Vector2.ZERO, at.direction_to(enemy.ground))


## The share of his speed whoever stands here keeps: less in mud.
func slow_at(at: Vector2) -> float:
	var mire := mire_at(at)
	return mire.slow() if mire != null else 1.0


## Lightning struck `struck`. If he stands in water that can carry it, it runs through the pool: to every other
## one of the dead in it, and a little of it to him if he wades there. Returns how many it reached.
func arc(struck: Draugr, lightning: float) -> int:
	var pool := mire_at(struck.ground)
	if pool == null or not pool.carries() or lightning <= 0.0:
		return 0
	pool.charge()
	var reached := 0
	for enemy: Draugr in enemies.duplicate():
		if enemy != struck and enemy.health > 0.0 and pool.holds(enemy.ground):
			enemy.take_hit({&"lightning": lightning * Mire.ARC_SHARE}, Vector2.ZERO)
			reached += 1
	if pool.holds(player.ground) and not player.is_dead():
		player.take_damage(minf(lightning * Mire.ARC_HIM, GroundNumbers.shock), false, "Lightning in the water", &"lightning")
	sound(&"hit", pool.ground)
	return reached


## Whether one stands in water here that soaks him.
func soaks_at(at: Vector2) -> bool:
	var mire := mire_at(at)
	return mire != null and mire.kind == Mire.Kind.WATER


## The mud or water that lies here. Null on dry ground.
func mire_at(at: Vector2) -> Mire:
	for mire: Mire in mires:
		if mire.holds(at):
			return mire
	return null
