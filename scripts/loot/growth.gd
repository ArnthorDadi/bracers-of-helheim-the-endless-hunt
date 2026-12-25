class_name Growth
extends RefCounted
## What he grows into on one hunt: kills fill a bar, a full bar is a level, and each level lets him choose
## one small rise from three. A fall takes it all, like the gifts of the gods.

## Name, what one gives, stat, kind, value, colour. Small on purpose: a gift of the gods is worth about five.
const RISES: Array[Array] = [
	["Might", "+4% damage", &"damage", StatMod.Kind.INCREASED, 0.04, Color("ff8a5c")],
	["Hide", "+6 max health, and heals as much", &"max_health", StatMod.Kind.FLAT, 6.0, Color("7fe08a")],
	["Eye", "+2% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.02, Color("e070d0")],
	["Wind", "Skills are 3% faster", &"speed", StatMod.Kind.INCREASED, 0.03, Color("e8e8f0")],
	["Stride", "2% faster on your feet", &"move_speed", StatMod.Kind.INCREASED, 0.02, Color("d9a066")],
	["Blood", "+0.25 health a second", &"regen", StatMod.Kind.FLAT, 0.25, Color("a8e06a")],
	["Grit", "2% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.02, Color("c9d2e0")],
	["Breadth", "5% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.05, Color("e6c84f")],
]
## Side weapons: skill runes a level can offer beside the rises. One he takes fires on its own at whatever is
## near, at a share of its power, and no support rune feeds it: his main rune stays the one he builds. Choosing
## it again raises its level. A saved hunt keeps them by their place here, so the order stays.
const SIDE: Array[StringName] = [&"mjolnir", &"jotunn", &"nifl", &"storm", &"surtr", &"hrim", &"lance"]
## What a side weapon is called among the rises he took: this and its place in SIDE.
const SIDE_BASE := 100
## How many different ones he can hold, and the highest level of one. One at its highest is never offered.
const SIDE_CAP := 2
const SIDE_MOST := 5
## The share of its power it fires with at level 1, and what each level adds: its full power at the highest.
const SIDE_SHARE := 0.4
const SIDE_STEP := 0.15
## How often the last of the three is a side weapon when one can be offered. The first level always offers one.
const SIDE_CHANCE := 0.5
## How many he chooses from.
const OFFERED := 3
## Kills the second level takes, and how many more each level after it.
const FIRST := 30
const STEP := 6
## What a kill is worth.
const KILL := 1
const ELITE := 3
const BOSS := 10

## Towards the next level.
var xp := 0
## The rises he chose, in order. One can be chosen many times.
var taken: Array[int] = []
## Levels reached whose rise he has not chosen yet.
var waiting := 0
## The part of a point that shards worth more have left over. Not saved: it is less than one.
var _part := 0.0
## The skill rune on his bracer: never offered as a side weapon. Not saved: whoever asks for an offer says it.
var main: StringName = &""
## What this hunt's offers are rolled from, so no two hunts offer the same rises in the same order.
## From the clock and not from any dice of the game: no hunt rolls differently for it.
var hunt := 0


func _init() -> void:
	hunt = hash([Time.get_unix_time_from_system(), Time.get_ticks_usec()]) & 0x7fffffff


func level() -> int:
	return 1 + taken.size() + waiting


## Kills it takes to leave this level.
static func need(p_level: int) -> int:
	return FIRST + STEP * (p_level - 1)


## Returns how many levels that brought.
## What a shard worth `amount` pays when shards are worth `times` as much: whole points, and the part
## left over is kept for the next shard, so nothing is lost and nothing is rolled.
func scaled(amount: int, times: float) -> int:
	_part += amount * times
	var whole := floori(_part + 0.0001)
	_part -= whole
	return whole


func earn(amount: int) -> int:
	xp += amount
	var gained := 0
	while xp >= need(level()):
		xp -= need(level())
		waiting += 1
		gained += 1
	return gained


## How full the bar is, from 0 to 1.
func share() -> float:
	return float(xp) / need(level())


func held(rise: int) -> int:
	return taken.count(rise)


## Three different rises for the level he is choosing for. Its own dice, so no hunt rolls differently for it,
## and the same three if he looks again.
func offer() -> Array[int]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([hunt, taken])
	var left: Array = range(RISES.size())
	var picked: Array[int] = []
	while picked.size() < OFFERED:
		picked.append(left.pop_at(dice.randi() % left.size()))
	# The last of them is a side weapon at times: a new one while he has room, or a level for one he holds.
	var sides := side_offers()
	var roll := dice.randf()
	if not sides.is_empty() and (taken.is_empty() or roll < SIDE_CHANCE):
		picked[OFFERED - 1] = sides[dice.randi() % sides.size()]
	return picked


func take(rise: int) -> void:
	if waiting > 0 and ((rise >= 0 and rise < RISES.size()) or side_offers().has(rise)):
		waiting -= 1
		taken.append(rise)


static func is_side(rise: int) -> bool:
	return rise >= SIDE_BASE and rise < SIDE_BASE + SIDE.size()


static func side_rune(rise: int) -> Rune:
	return RuneLibrary.find(SIDE[rise - SIDE_BASE]) if is_side(rise) else null


## The share of its power a side weapon of this level fires with.
static func side_power(p_level: int) -> float:
	return SIDE_SHARE + SIDE_STEP * (clampi(p_level, 1, SIDE_MOST) - 1)


## The side weapons he holds, in the order he took them.
func sides() -> Array[int]:
	var found: Array[int] = []
	for rise: int in taken:
		if is_side(rise) and not found.has(rise):
			found.append(rise)
	return found


## The side weapons a level could offer now: new ones while he has room, and those he holds that can still rise.
func side_offers() -> Array[int]:
	var open: Array[int] = []
	var room := sides().size() < SIDE_CAP
	for place: int in SIDE.size():
		var rise := SIDE_BASE + place
		var has := held(rise)
		if SIDE[place] != main and ((has == 0 and room) or (has > 0 and has < SIDE_MOST)):
			open.append(rise)
	return open


## What a card or a message calls a rise or a side weapon, what it says of it, and its colour.
static func title(rise: int) -> String:
	return side_rune(rise).title if is_side(rise) else RISES[rise][0]


func words(rise: int) -> String:
	if not is_side(rise):
		return RISES[rise][1]
	if held(rise) == 0:
		return "Fires on its own at %d%% power. No support rune feeds it." % roundi(side_power(1) * 100.0)
	return "Fires on its own at %d%% power, up from %d%%." % [roundi(side_power(held(rise) + 1) * 100.0), roundi(side_power(held(rise)) * 100.0)]


static func color(rise: int) -> Color:
	return side_rune(rise).color if is_side(rise) else RISES[rise][5]


## Everything he chose, as one change a stat.
func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for rise: int in RISES.size():
		if held(rise) > 0:
			all.append(StatMod.make(RISES[rise][2], RISES[rise][3], float(RISES[rise][4]) * held(rise)))
	return all


## For a saved hunt: [xp, waiting, hunt, rises...].
func pack() -> Array:
	return [xp, waiting, hunt] + taken


## Leaves out whatever is not a rise.
func unpack(data: Array) -> void:
	xp = 0
	waiting = 0
	taken.clear()
	if data.size() < 3 or not data.all(func(value: Variant) -> bool: return value is int or value is float):
		return
	hunt = int(data[2])
	for rise: Variant in data.slice(3):
		var one := int(rise)
		if taken.size() < 200 and ((one >= 0 and one < RISES.size()) or (is_side(one) and held(one) < SIDE_MOST and (held(one) > 0 or sides().size() < SIDE_CAP))):
			taken.append(one)
	waiting = clampi(int(data[1]), 0, 20)
	xp = clampi(int(data[0]), 0, need(level()) - 1)
