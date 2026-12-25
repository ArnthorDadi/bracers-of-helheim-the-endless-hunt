class_name Swarm
extends RefCounted
## The dead keep coming. While the map's boss lives, groups of them rise beyond the edge of the screen
## and come for the hunter, larger and closer together the longer he takes. They stop when the boss falls.
## It has dice of its own, so the map is built the same with or without it.

## Seconds on the map before the first group.
const FIRST := 2.0
## Seconds between groups at the start, the least it shrinks to, and the seconds on the map that take one off.
const GAP := 7.0
const LEAST_GAP := 3.0
const GAP_SHRINKS := 45.0
## Enemies in a group at the start, and the seconds on the map that add one.
const SIZE := 4
const GROWS := 30.0
## No more groups while this many are awake.
## (Measured 2026-12-25: about 17 ms a frame with 125 awake around a hunter who stands still, 37 ms with 236.)
const MOST := 120
## The floor: while fewer than this are awake a group comes every FILL_GAP seconds, whatever the clock says.
## It is why the screen stays full: the faster he kills, the faster they come. Each stage has more, up to FLOOR_MOST.
const FLOOR := 22
const FLOOR_GROWS := 6
const FLOOR_MOST := 90
const FILL_GAP := 0.7
## Every so many seconds the dead rush in from every side at once: a ring of the weak ones, larger each stage.
## With Menace.hunted, the least seconds between two of the map's packs being called to him.
const CALL_EACH := 8.0
const RUSH_EACH := 60.0
const RUSH_SIZE := 14
const RUSH_GROWS := 2
## How far from him, to the side and up or down, is past the edge of the screen.
const EDGE := Vector2(690.0, 790.0)
const SPREAD := 90.0
const TRIES := 14
## Every so many groups one of them is an elite, and a warlock comes with it.
const ELITE_EACH := 4
const WARLOCK_EACH := 3
## Once the boss is in the fight the groups stand back: this many come to blows, and of the rest only
## every second one comes at all, with a bow or a spell. He is not to be hidden behind a wall of claws.
const BOSS_MELEE := 2

var time := 0.0
var groups := 0
var rushes := 0
var _fill := 0.0
var _call := CALL_EACH
var _level: Level
var _left := FIRST
var _dice := RandomNumberGenerator.new()


func _init(level: Level, map_seed: int) -> void:
	_level = level
	_dice.seed = map_seed * 7919 + 13


func is_coming() -> bool:
	return Menace.swarm > 0.0 and not _level.is_home and _level.boss != null and not _level.player.is_dead()


func gap() -> float:
	return maxf(LEAST_GAP, GAP - time / GAP_SHRINKS)


func size() -> int:
	return SIZE + int(time / GROWS) + _level.depth / 3


func is_boss_fight() -> bool:
	return _level.boss != null and _level.awake.has(_level.boss)


## How many of a boss fight's group stand back with a bow or a spell.
func standing_back() -> int:
	return ceili(maxi(0, size() - BOSS_MELEE) / 2.0)


## How many awake the swarm fills back up to. None in a boss fight: there the groups stand back.
func floor_now() -> int:
	if is_boss_fight():
		return 0
	return int(minf(FLOOR + FLOOR_GROWS * (_level.depth - 1), FLOOR_MOST) * Menace.crowd)


func tick(delta: float) -> void:
	if not is_coming():
		return
	time += delta
	_left -= delta * Menace.swarm_at(_level.depth)
	_fill -= delta
	_call -= delta
	if _level.awake.size() < floor_now():
		if _fill <= 0.0:
			_fill = FILL_GAP
			# With Menace.hunted one of the map's own packs comes instead now and then, the nearest first. Not all
			# at once: a pack is as strong as ever, and the weak ones are what fills the screen.
			if Menace.hunted and _call <= 0.0 and _level.call_sleeper() != null:
				_call = CALL_EACH
			else:
				send()
	elif _left <= 0.0:
		_left = gap()
		send()
	if Menace.crowd > 0.0 and not is_boss_fight() and int(time / RUSH_EACH) > rushes:
		rushes += 1
		rush()


func rush_size() -> int:
	return RUSH_SIZE + RUSH_GROWS * _level.depth


## A ring of the weak ones around him, past the edge of the screen. Returns who came.
func rush() -> Array[Draugr]:
	var ring: Array[Draugr] = []
	var field := _level.player_field
	if field.size() < DungeonMap.SIZE * DungeonMap.SIZE:
		return ring
	var count := rush_size()
	var turn := _dice.randf() * TAU
	for i: int in count:
		if _level.awake.size() >= MOST:
			break
		var way := Vector2.from_angle(turn + TAU * i / count)
		var far := minf(EDGE.x / maxf(absf(way.x), 0.001), EDGE.y / maxf(absf(way.y), 0.001))
		# Where a wall stands in the ring they come from further out, and failing that from wherever a group could.
		var at := Vector2.INF
		for further: float in [40.0, 140.0, 240.0]:
			var cell := DungeonMap.to_cell(_level.player.ground + way * (far + further))
			if _level.map.is_floor(cell) and field[cell.y * DungeonMap.SIZE + cell.x] != DungeonMap.UNREACHED:
				at = _level.player.ground + way * (far + further)
				break
		if not at.is_finite():
			at = spot()
		if not at.is_finite():
			continue
		var enemy := _level.spawn(_level.swarm_kind(1.0), at)
		enemy.make_fodder()
		_level.wake(enemy)
		ring.append(enemy)
	if not ring.is_empty():
		_level.message.emit("The dead rush in from every side.", Color(1.0, 0.6, 0.45))
		_level.sound(&"howl", _level.player.ground)
	return ring


## A group now, if there is a place for it. Returns who came.
func send() -> Array[Draugr]:
	var group: Array[Draugr] = []
	var at := spot()
	if not at.is_finite() or _level.awake.size() >= MOST:
		return group
	if groups == 0:
		_level.message.emit("The dead keep coming. Find %s." % _level.boss.short_name, Color(1.0, 0.6, 0.45))
	groups += 1
	var fight := is_boss_fight()
	for i: int in (BOSS_MELEE + standing_back() if fight else size()):
		var roll := _dice.randf()
		var kind: PackedScene = Level.boss_fight_kind(_level.depth, roll) if fight and i >= BOSS_MELEE else _level.swarm_kind(roll)
		var place := at + Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(0.0, SPREAD)
		# Before the maps of bows and spells nobody stands back: the group is only smaller.
		if kind != null:
			group.append(_level.spawn(kind, place))
			# The plain dead are the many. Whoever leaps, shoots or casts is as strong as ever.
			if kind == _level.swarm_kind(1.0):
				group.back().make_fodder()
	if groups % ELITE_EACH == 0:
		group[0].make_elite(_dice.randi() % Draugr.ELITES.size())
	if groups % WARLOCK_EACH == 0 and _level.swarm_kind(-1.0) != null:
		group.append(_level.spawn(_level.swarm_kind(-1.0), at))
	for enemy: Draugr in group:
		_level.wake(enemy)
	return group


## A place past the edge of the screen that he can be walked to from, or Vector2.INF.
func spot() -> Vector2:
	var field := _level.player_field
	if field.size() < DungeonMap.SIZE * DungeonMap.SIZE:
		return Vector2.INF
	for i: int in TRIES:
		var way := Vector2.from_angle(_dice.randf() * TAU)
		var far := minf(EDGE.x / maxf(absf(way.x), 0.001), EDGE.y / maxf(absf(way.y), 0.001)) + _dice.randf_range(20.0, 140.0)
		var at := _level.player.ground + way * far
		var cell := DungeonMap.to_cell(at)
		if _level.map.is_floor(cell) and field[cell.y * DungeonMap.SIZE + cell.x] != DungeonMap.UNREACHED:
			return at
	return Vector2.INF


static func is_off_screen(at: Vector2, from: Vector2) -> bool:
	return absf(at.x - from.x) > EDGE.x - 1.0 or absf(at.y - from.y) > EDGE.y - 1.0
