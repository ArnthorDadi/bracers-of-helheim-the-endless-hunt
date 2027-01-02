class_name Balance
extends RefCounted
## The one door through which the numbers of the run are turned. They stand in small groups, which everyone may read
## (HunterNumbers, DeadNumbers, GroundNumbers, StageNumbers); the dev menu, its file and the checks turn them here.

## What the dev menu turns: [name in its group, page, words, least, most, step]. What each is worth at first is what its group says.
const NUMBERS: Array[Array] = [
	[&"health", "Player", "Health", 10, 2000, 5],
	[&"run_speed", "Player", "Run speed", 80, 600, 5],
	[&"dodges", "Player", "Dodges", 0, 6, 1],
	[&"dodge_wait", "Player", "Dodge refill (s)", 0.2, 15.0, 0.1],
	[&"crit", "Player", "Crit chance", 0.0, 1.0, 0.01],
	[&"support_gain", "Player", "Most from supports", 0.0, 20.0, 0.05],
	[&"artifact_gain", "Player", "Most from artifacts", 0.0, 20.0, 0.05],
	[&"spear_reach", "Player", "Spear: thrust reach", 40.0, 500.0, 5.0],
	[&"spear_heavy", "Player", "Spear: third thrust (%)", 0.0, 1000.0, 10.0],
	[&"spear_charge", "Player", "Spear: spin windup (s)", 0.1, 5.0, 0.05],
	[&"spear_spin", "Player", "Spear: spin damage (%)", 0.0, 1000.0, 10.0],
	[&"spear_spin_reach", "Player", "Spear: spin reach", 40.0, 500.0, 5.0],
	[&"spear_throw", "Player", "Spear: throw damage (%)", 0.0, 1000.0, 10.0],
	[&"spear_throw_reach", "Player", "Spear: throw range", 50.0, 1200.0, 10.0],
	[&"length", "Stages", "Stages in a run", 1, 9, 1],
	[&"round_health", "Stages", "Each phase: health +% *", 0.0, 300.0, 5.0],
	[&"round_damage", "Stages", "Each phase: damage +% *", 0.0, 300.0, 5.0],
	[&"round_pack", "Stages", "Each phase: group +", 0, 20, 1],
	[&"champions", "Stages", "Champions", 1, 5, 1],
	[&"champion_health", "Stages", "Champion health *", 10.0, 5000.0, 10.0],
	[&"lords_most", "Stages", "Bosses at once", 1, 3, 1],
	[&"pack", "Stages", "Enemies in a group *", 1, 40, 1],
	[&"spikes", "Stages", "Spike damage", 0.0, 100.0, 0.5],
	[&"shock", "Stages", "Water shock damage", 0.0, 100.0, 0.5],
	[&"touch_reach", "Stages", "Contact: reach", 0.0, 200.0, 2.0],
	[&"touch_share", "Stages", "Contact: % of damage", 0.0, 300.0, 5.0],
	[&"boss_touch", "Stages", "Contact: boss times", 0.0, 20.0, 0.5],
	[&"boss_near", "Stages", "Boss windup: melee (%)", 20.0, 200.0, 5.0],
	[&"boss_far", "Stages", "Boss windup: ranged (%)", 20.0, 200.0, 5.0],
	[&"plates", "Stages", "Spike plates *", 0, 20, 1],
	[&"fights", "Stages", "Rooms with enemies *", 4, 12, 1],
	[&"round_fights", "Stages", "Each phase: rooms + *", 0, 4, 1],
	[&"shrine_chance", "Stages", "Shrine: chance (%) *", 0.0, 100.0, 1.0],
	[&"shrine_price", "Stages", "Shrine: costs health (%)", 0.0, 90.0, 5.0],
	[&"chests", "Stages", "Artifact chests *", 0, 2, 1],
	[&"boss_runes", "Stages", "Runes from a boss", 0, 3, 1],
	[&"monuments", "Stages", "Monuments *", 0, 5, 1],
	[&"patches", "Stages", "Floor patches *", 0, 20, 1],
	[&"mud_speed", "Stages", "Speed in mud (%)", 10.0, 100.0, 5.0],
	[&"mud_dodge", "Stages", "Dash in mud (%)", 0.0, 100.0, 5.0],
	[&"mud_time", "Stages", "Mud holds on (s)", 0.0, 10.0, 0.1],
	[&"lava_damage", "Stages", "Lava: damage", 0.0, 100.0, 0.5],
	[&"lava_foes", "Stages", "Lava: enemy damage", 0.0, 100.0, 0.5],
	[&"lava_wait", "Stages", "Lava: burns every (s)", 0.1, 5.0, 0.1],
	[&"lava_speed", "Stages", "Speed in lava (%)", 10.0, 100.0, 5.0],
	[&"soak_time", "Stages", "Soaked (s)", 0.0, 60.0, 1.0],
	[&"soak_lightning", "Stages", "Soaked: lightning +%", 0.0, 500.0, 5.0],
	[&"soak_fire", "Stages", "Soaked: fire -%", 0.0, 100.0, 5.0],
	[&"minutes", "Stages", "Minutes *", 0.0, 30.0, 0.5],
	[&"spring_chance", "Stages", "Spring: chance (%) *", 0.0, 100.0, 1.0],
	[&"spring_more", "Stages", "Spring: chance when low +% *", 0.0, 100.0, 1.0],
	[&"spring_share", "Stages", "Spring: heals (%)", 0.0, 100.0, 5.0],
]
## What each ships as, and the group it stands in. Filled before the first is turned.
static var _shipped: Dictionary[StringName, Variant] = {}
static var _group_of: Dictionary[StringName, Script] = {}


static func groups() -> Array[Script]:
	return [HunterNumbers, DeadNumbers, GroundNumbers, StageNumbers]


static func number(id: StringName) -> Variant:
	_remember()
	return _group_of[id].get(id)


static func set_number(id: StringName, value: float) -> void:
	_remember()
	_group_of[id].set(id, roundi(value) if _shipped[id] is int else value)


static func shipped(id: StringName) -> Variant:
	_remember()
	return _shipped[id]


## The numbers that are not what they were at first.
static func changed() -> Array[StringName]:
	var found: Array[StringName] = []
	for row: Array in NUMBERS:
		if not is_equal_approx(float(number(row[0])), float(shipped(row[0]))):
			found.append(row[0])
	return found


## True when a run is not what the game ships: a number, a support rune, a level or the rises.
static func is_tuned() -> bool:
	return not changed().is_empty() or Tuning.count() > 0 or not FoeNumbers.turned().is_empty() or not Build.is_plain()


static func reset() -> void:
	for row: Array in NUMBERS:
		set_number(row[0], float(shipped(row[0])))
	FoeNumbers.reset()
	Tuning.clear()
	Build.reset()


## All that differs from the shipped game, in words to send to someone.
static func told(main: StringName) -> String:
	var lines: PackedStringArray = ["skill = %s, level %d" % [main, Build.levels[0]]]
	for i: int in Build.supports.size():
		if Build.supports[i] != &"":
			lines.append("support = %s, level %d" % [Build.supports[i], Build.levels[i + 1]])
	if not Build.artifacts.is_empty():
		lines.append("artifacts = %s" % ", ".join(PackedStringArray(Build.artifacts)))
	if not Build.switched_off.is_empty():
		lines.append("artifacts switched off = %s" % ", ".join(PackedStringArray(Build.switched_off)))
	for kind: StringName in FoeNumbers.turned():
		var now := FoeNumbers.kind_row(kind)
		var was := FoeNumbers.kind_shipped(kind)
		for column: int in FoeNumbers.columns(kind):
			if not is_equal_approx(now[column], was[column]):
				lines.append("%s: %s = %s (was %s)" % [kind, FoeNumbers.COLUMNS[column], now[column], was[column]])
	if not Build.level_ups:
		lines.append("level_ups = off")
	for id: StringName in changed():
		lines.append("%s = %s (was %s)" % [id, str(snappedf(float(number(id)), 0.001)), str(snappedf(float(shipped(id)), 0.001))])
	lines.append_array(Tuning.changes())
	return "\n".join(lines)


static func _remember() -> void:
	if not _shipped.is_empty():
		return
	for row: Array in NUMBERS:
		for group: Script in groups():
			if group.get(row[0]) != null:
				_group_of[row[0]] = group
				_shipped[row[0]] = group.get(row[0])
