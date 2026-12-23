class_name Sparring
extends Node
## One kind of enemy to fight, again and again, with the saved gear. Nothing is saved.
## Started from the command line with `-- spar`, or `-- spar hexer` to begin at one kind.
## [ and ] step through the kinds.

## Seconds from the last kill to the next round.
const AGAIN := 2.0
const PLAIN := "res://scenes/draugr.tscn"
## Title, the map it is fought on, and who stands there as [scene, how many, elite trait].
## A kind with nobody listed is the boss of that map, alone in his arena.
const KINDS: Array[Array] = [
	["Draugr", 1, [[PLAIN, 10, &""]]],
	["Archers", 2, [[PLAIN, 6, &""], ["res://scenes/archer.tscn", 4, &""]]],
	["Bloated draugr", 3, [[PLAIN, 6, &""], ["res://scenes/bloated.tscn", 2, &""]]],
	["Wolves", 4, [["res://scenes/wolf.tscn", 7, &""]]],
	["Chanters", 5, [[PLAIN, 8, &""], ["res://scenes/chanter.tscn", 1, &""]]],
	["Shield-bearers", 6, [[PLAIN, 6, &""], ["res://scenes/shield_bearer.tscn", 3, &""]]],
	["Hexers", 7, [[PLAIN, 6, &""], ["res://scenes/hexer.tscn", 2, &""]]],
	["Volatile elite", 1, [[PLAIN, 5, &""], [PLAIN, 1, &"bursts"]]],
	["Twin-souled elite", 1, [[PLAIN, 5, &""], [PLAIN, 1, &"splits"]]],
	["Jarl", 1, []],
	["Seer", 2, []],
	["Garm", 3, []],
]

var main: Main
var index := 0
var rounds := 0
var _again_left := -1.0


## The first kind whose title starts with `wanted`, whatever its case. The first of all if none does.
static func find(wanted: String) -> int:
	for i: int in KINDS.size():
		if wanted != "" and (KINDS[i][0] as String).to_lower().begins_with(wanted.to_lower()):
			return i
	return 0


func title() -> String:
	return KINDS[index][0]


func is_boss() -> bool:
	return (KINDS[index][2] as Array).is_empty()


func step(by: int) -> void:
	index = posmod(index + by, KINDS.size())
	again()


## Builds the map anew and sets the enemies up.
func again() -> void:
	_again_left = -1.0
	rounds += 1
	var depth: int = KINDS[index][1]
	main.start_map(depth)
	var level := main.level
	for enemy: Draugr in level.enemies.duplicate():
		if not (is_boss() and enemy == level.boss):
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.ambushes.clear()
	if is_boss():
		main.player.place(level.map.boss_at() + Vector2(0, 260))
	else:
		level.boss = null
		var at := level.map.start_at() + Vector2(330, 0)
		var pack: Array[Draugr] = []
		for part: Array in KINDS[index][2]:
			for i: int in part[1]:
				var enemy := level.spawn(load(part[0]) as PackedScene, at + Vector2.from_angle(randf() * TAU) * randf_range(10.0, 130.0))
				if part[2] != &"":
					enemy.make_elite(Draugr.ELITES.find_custom(func(elite: Array) -> bool: return elite[6] == part[2]))
				pack.append(enemy)
		for enemy: Draugr in pack:
			enemy.pack = pack
	main.hud.banner = "Sparring: %s, as on map %d      [ and ] change the enemy      Nothing is saved" % [title(), depth]


func _process(delta: float) -> void:
	var level := main.level
	if _again_left >= 0.0:
		_again_left -= delta
		if _again_left < 0.0:
			again()
	elif not main.player.is_dead() and not level.is_home and ((level.boss == null) if is_boss() else level.enemies.is_empty()):
		_again_left = AGAIN


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or get_tree().paused:
		return
	if key.physical_keycode == KEY_BRACKETRIGHT:
		step(1)
	elif key.physical_keycode == KEY_BRACKETLEFT:
		step(-1)
