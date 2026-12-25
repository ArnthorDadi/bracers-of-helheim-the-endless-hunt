class_name BracerForge
extends RefCounted
## Makes random bracers and rerolls their links and bonuses.

## All about killing. stat, kind, tag, lowest, highest, weight
const AFFIXES: Array[Array] = [
	[&"damage", StatMod.Kind.INCREASED, &"", 0.12, 0.25, 10],
	[&"damage", StatMod.Kind.INCREASED, &"lightning", 0.25, 0.5, 8],
	[&"damage", StatMod.Kind.INCREASED, &"physical", 0.25, 0.5, 8],
	[&"damage", StatMod.Kind.INCREASED, &"ice", 0.25, 0.5, 8],
	[&"damage", StatMod.Kind.INCREASED, &"projectile", 0.2, 0.4, 6],
	[&"damage", StatMod.Kind.INCREASED, &"area", 0.2, 0.4, 6],
	[&"added_fire", StatMod.Kind.FLAT, &"", 0.1, 0.25, 6],
	[&"speed", StatMod.Kind.INCREASED, &"", 0.1, 0.22, 7],
	[&"radius", StatMod.Kind.INCREASED, &"area", 0.12, 0.28, 6],
	[&"chains", StatMod.Kind.FLAT, &"", 1.0, 1.0, 2],
	[&"projectiles", StatMod.Kind.FLAT, &"", 1.0, 1.0, 1],
]
const WHOLE_NUMBERS: Array[StringName] = Bracer.WHOLE
## Bonuses that count things, or grow with his skills already, so deeper maps don't scale them.
const FIXED: Array[StringName] = [&"chains", &"projectiles", &"dodges", &"warn", &"fire_trail"]
const FIRST: Array[String] = ["Grim", "Raven", "Blood", "Frost", "Doom", "Wolf", "Storm", "Grave"]
const LAST: Array[String] = ["Grasp", "Clasp", "Oath", "Ward", "Bite", "Shackle", "Hold", "Vow"]

## For rare and mythic bracers.
const FIFTH_SOCKET_CHANCE := 0.15

## title, links, mods as [stat, kind, tag, value]
const MYTHICS: Array[Array] = [
	["Gungnir's Promise", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"projectiles", StatMod.Kind.FLAT, &"", 2.0], [&"damage", StatMod.Kind.INCREASED, &"projectile", 0.3]]],
	["Fenrir's Shackle", [Vector2i(0, 1), Vector2i(1, 2)], [
		[&"damage", StatMod.Kind.MORE, &"", 0.6], [&"max_health", StatMod.Kind.FLAT, &"", -40.0]]],
	["Hel's Invitation", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"explode", StatMod.Kind.FLAT, &"", 0.35], [&"life_on_kill", StatMod.Kind.FLAT, &"", 1.0]]],
	["Muspel's Heart", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"added_fire", StatMod.Kind.FLAT, &"", 0.7], [&"move_speed", StatMod.Kind.INCREASED, &"", 0.1]]],
	["Ymir's Knucklebone", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"radius", StatMod.Kind.INCREASED, &"area", 0.7], [&"damage", StatMod.Kind.MORE, &"area", 0.3],
		[&"speed", StatMod.Kind.INCREASED, &"", -0.2]]],
	["Huginn's Errand", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"chains", StatMod.Kind.FLAT, &"", 3.0], [&"find", StatMod.Kind.INCREASED, &"", 0.6]]],
	# Ice and lightning as Muspel's Heart is for fire, number for number: a hunt can be built on any of the three.
	["Skadi's Vow", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"added_ice", StatMod.Kind.FLAT, &"", 0.7], [&"move_speed", StatMod.Kind.INCREASED, &"", 0.1]]],
	["Thrud's Girdle", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"added_lightning", StatMod.Kind.FLAT, &"", 0.7], [&"move_speed", StatMod.Kind.INCREASED, &"", 0.1]]],
	# Two that hit no harder: one for him who is never where the blow lands, one for him who outlasts it.
	["Loki's Laugh", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"dodges", StatMod.Kind.FLAT, &"", 1.0], [&"dodge_recharge", StatMod.Kind.INCREASED, &"", 0.4],
		[&"move_speed", StatMod.Kind.INCREASED, &"", 0.1]]],
	["Idunn's Bough", [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [
		[&"regen", StatMod.Kind.FLAT, &"", 2.0], [&"max_health", StatMod.Kind.FLAT, &"", 40.0],
		[&"damage", StatMod.Kind.MORE, &"", -0.15]]],
]


static func roll(rarity: Bracer.Rarity, depth: int, rng: RandomNumberGenerator) -> Bracer:
	var bracer := Bracer.new()
	bracer.rarity = rarity
	bracer.socket_count = 4
	if rarity == Bracer.Rarity.MYTHIC:
		return _mythic(bracer, rng)
	bracer.socket_count = rng.randi_range(3, 4) if rarity == Bracer.Rarity.RARE else rng.randi_range(2, 4)
	_maybe_fifth_socket(bracer, rng)
	reroll_links(bracer, rng)
	reroll_mods(bracer, depth, rng)
	match rarity:
		Bracer.Rarity.NORMAL:
			bracer.title = "Iron Bracer"
		Bracer.Rarity.MAGIC:
			bracer.title = "Runed Bracer"
		_:
			bracer.title = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
	return bracer


## Always leaves at least one link. The dice say how many there are; they stand in a row from the first socket.
static func reroll_links(bracer: Bracer, rng: RandomNumberGenerator) -> void:
	bracer.links.clear()
	for i: int in bracer.socket_count - 1:
		if rng.randf() < 0.6:
			bracer.links.append(Vector2i(i, i + 1))
	if bracer.links.is_empty():
		var at := rng.randi_range(0, bracer.socket_count - 2)
		bracer.links.append(Vector2i(at, at + 1))
	bracer.pack_links()


## Turns the bracer of a hunt into a named one: its name and its bonuses, at the grade its sockets and
## links give. Sockets, links and runes stay. `turn` counts hunts, so each hunt begins with the next name.
static func name_it(bracer: Bracer, turn: int, rng: RandomNumberGenerator) -> void:
	var recipe: Array = MYTHICS[posmod(turn, MYTHICS.size())]
	bracer.title = recipe[0]
	bracer.rarity = Bracer.Rarity.RARE
	bracer.full.clear()
	bracer.rolls.clear()
	for mod: Array in recipe[2]:
		bracer.full.append(StatMod.make(mod[0], mod[1], mod[3], mod[2]))
		bracer.rolls.append(rng.randf())
	bracer.regrade()


## An ember on a graded bracer: three new bonuses at their fullest, each landing somewhere new in its
## grade's range. Its name and grade stay.
static func reforge(bracer: Bracer, depth: int, rng: RandomNumberGenerator) -> void:
	bracer.full.clear()
	bracer.rolls.clear()
	var pool := AFFIXES.duplicate()
	for i: int in 3:
		var affix := _pick(pool, rng)
		pool.erase(affix)
		var value: float = affix[4]
		if not FIXED.has(affix[0]):
			value *= 1.0 + 0.06 * (mini(depth, 20) - 1)
		bracer.full.append(StatMod.make(affix[0], affix[1], value, affix[2]))
		bracer.rolls.append(rng.randf())
	bracer.regrade()


static func reroll_mods(bracer: Bracer, depth: int, rng: RandomNumberGenerator) -> void:
	if not bracer.full.is_empty():
		reforge(bracer, depth, rng)
		return
	roll_mods(bracer, AFFIXES, depth, rng)


## New bonuses from a table like AFFIXES. How many depends on the rarity.
static func roll_mods(gear: Gear, affixes: Array, depth: int, rng: RandomNumberGenerator) -> void:
	gear.mods.clear()
	var count := 0
	if gear.rarity == Gear.Rarity.MAGIC:
		count = rng.randi_range(1, 2)
	elif gear.rarity == Gear.Rarity.RARE:
		count = rng.randi_range(3, 4)
	var pool := affixes.duplicate()
	for i: int in count:
		var affix := _pick(pool, rng)
		pool.erase(affix)
		var value := rng.randf_range(affix[3], affix[4])
		if not FIXED.has(affix[0]):
			value *= 1.0 + 0.06 * (mini(depth, 20) - 1)
		value = roundf(value) if WHOLE_NUMBERS.has(affix[0]) else snappedf(value, 0.01)
		gear.mods.append(StatMod.make(affix[0], affix[1], value, affix[2]))


static func _pick(pool: Array, rng: RandomNumberGenerator) -> Array:
	var sum := 0
	for affix: Array in pool:
		sum += affix[5]
	var roll_at := rng.randi_range(1, sum)
	for affix: Array in pool:
		roll_at -= affix[5]
		if roll_at <= 0:
			return affix
	return pool[0]


static func _mythic(bracer: Bracer, rng: RandomNumberGenerator) -> Bracer:
	var recipe: Array = MYTHICS[rng.randi() % MYTHICS.size()]
	bracer.title = recipe[0]
	bracer.links.assign(recipe[1])
	for mod: Array in recipe[2]:
		bracer.mods.append(StatMod.make(mod[0], mod[1], mod[3], mod[2]))
	_maybe_fifth_socket(bracer, rng)
	return bracer


## A mythic's fifth socket starts without a link.
static func _maybe_fifth_socket(bracer: Bracer, rng: RandomNumberGenerator) -> void:
	if bracer.rarity >= Bracer.Rarity.RARE and rng.randf() < FIFTH_SOCKET_CHANCE:
		bracer.socket_count = Bracer.MAX_SOCKETS
