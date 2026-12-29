class_name Bare
extends RefCounted
## The bare run: is the fight fun on its own? One skill, the dead, their bosses and the places they stand in.
## A room shuts behind him until it is cleared, and what falls there leaves experience for his levels. No loot, and
## the run itself is not saved: a fall starts it over. What he earns in it, and buys with that in the start menu, is.
## This is the hunt that New hunt starts. The older one, with its map, has no way in but the scripted runs.
## The rest of the game is only switched off here, so a system comes back by taking its check of `on` away.

## True while a bare run is played, and in the start menu. Main and Title set it as they start.
static var on := false

## Three rounds of three stages, which he is told are phases: in each, every place once. The third stage of each is a
## fight with all the bosses so far.
static var length := 9
const ROUND := 3
## What the dead gain with each round after the first: health and damage in percent of what stands in KINDS, and more
## of them in each group.
static var round_health := 40.0
static var round_damage := 20.0
static var round_pack := 2
## Who holds the arena of the last round's first stages, where no boss is: how many named ones, and the health of each.
static var champions := 4
static var champion_health := 250.0
## How many bosses may stand at once where all of them wait.
static var lords_most := 3
const BIOMES: Array[Biome.Kind] = [Biome.Kind.BARROW, Biome.Kind.FORGE, Biome.Kind.ICE]
## He himself: his health, how fast he runs, his dodges and the seconds until one is back.
static var health := 30.0
static var run_speed := 235.0
static var dodges := 1
static var dodge_wait := 4.0
## The chance that a hit is critical. What else his skill does is in its rune (RUNES).
static var crit := 0.0
## The most his support runes together can add to one hit, and his artifacts; and the most health one use can give back.
static var support_gain := SkillSpec.SUPPORT_GAIN_MOST
static var artifact_gain := SkillSpec.ARTIFACT_GAIN_MOST
## How many stand in a pack at least: up to four more come with them.
static var pack := 9
## The health that spikes in the floor take from him, and lightning in the water he stands in, at most.
static var spikes := 4.0
static var shock := 3.0
## Whoever comes this near to one of the dead, from rim to rim, is hurt by it without a blow: by this share of its blow, in
## percent. A boss's touch has nothing to do with his blow. It takes so many times what a common draugr's does.
static var touch_reach := 18.0
static var touch_share := 50.0
static var boss_touch := 2.0
## How long a boss's attacks show before they land, in percent of a hunt's: those of his own body, and those that reach far.
static var boss_near := 70.0
static var boss_far := 50.0
## How many patches of mud, ice, water and lava lie on a stage, and how many spike plates in a barrow.
static var patches := 6
static var plates := 4
## Side rooms of a stage with a chest: he takes one of three artifacts. And how many support runes a fallen boss lays out
## for him to take one of.
static var chests := 1
static var boss_runes := 3
## How many rooms of a stage hold the dead, and how many more with each round.
static var fights := 5
static var round_fights := 1
## The shrine of Hel in a side room: the chance of one on a stage, in percent, and what its chest costs him of his whole
## health, in percent. It never takes the last of it.
static var shrine_chance := 40.0
static var shrine_price := 20.0
## In how many rooms of a stage a monument stands.
static var monuments := 2
## What mud does to him: the share of his speed and of a dodge's length he keeps, in percent, and the seconds both
## last after he has left it. The dead keep the same share of their speed, but only while they stand in it.
static var mud_speed := 55.0
static var mud_dodge := 50.0
static var mud_time := 1.0
## Lava: the health it takes from him each time it burns him, and from one of the dead, the seconds from one burn to the next, and the share of
## his speed anyone keeps in it, in percent.
static var lava_damage := 2.0
static var lava_foes := 1.0
static var lava_wait := 0.5
static var lava_speed := 55.0
## Water soaks whoever stands in it, him and the dead alike: for so many seconds after they have left it, lightning
## does so many percent more to them, and fire so many percent less.
static var soak_time := 10.0
static var soak_lightning := 50.0
static var soak_fire := 50.0
## The minutes a stage lasts. None: he looks through a floor of rooms as long as he likes.
static var minutes := 0.0
## Hrimnir's Spear (Spear): how far a thrust reaches, what the third of them and a spin deal in percent of its damage,
## seconds of winding up for the spin and how far around him it hits, and what each way of a throw deals and how far it goes.
static var spear_reach := 135.0
static var spear_heavy := 120.0
static var spear_spin := 200.0
static var spear_charge := 0.6
static var spear_spin_reach := 130.0
static var spear_throw := 100.0
static var spear_throw_reach := 430.0
## The spring in a side room: the share of his whole health it gives back, in percent, as much as a rest in Slay the
## Spire. Each stage from the second round on has one with this chance, in percent, and with so much more for him who
## comes there with less than SPRING_LOW of his health.
static var spring_share := 30.0
static var spring_chance := 33.0
static var spring_more := 12.0
const SPRING_LOW := 0.1
## What heals him for hitting, which would undo every mistake, and what shoots through enemies, for which there is no use
## as ranged attacks lock on: no such rune is found here, and no such weapon.
const NO_RUNES: Array[StringName] = [&"oath", &"mercy", &"fang", &"volley", &"barb", &"lance"]
## Nothing hurts him. Never saved.
static var deathless := false
## The dead leave experience and he chooses a rise at each level, as in a hunt.
static var level_ups := true

## What the dev menu turns: [name here, group, words, least, most, step]. What each is worth at first is what it says above.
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
const MOST_LEVEL := 50
## The dead: [the name of their scene, words, the stage they first come on, health, damage, speed]. What stands here is
## what they have in the first round: only round_health and round_damage add to it, later. Their damage is what a blow takes from him.
## A first stage of 0 is for those who have none: they always come, or stand at the end of one.
const KINDS: Array[Array] = [
	[&"draugr", "Draugr", 0, 13.0, 6.0, 185.0], [&"archer", "Archer", 2, 9.0, 9.0, 190.0], [&"leaper", "Leaper", 1, 10.0, 8.0, 210.0],
	[&"spearman", "Spearman", 1, 12.0, 8.0, 175.0], [&"muspel", "Son of Muspel (fire)", 2, 18.0, 10.0, 170.0],
	[&"bloated", "Bloated", 3, 25.0, 15.0, 125.0], [&"warlock", "Seidkona (mends, casts)", 3, 9.0, 7.0, 195.0],
	[&"wolf", "Wolf", 4, 9.0, 10.0, 315.0], [&"chanter", "Chanter (shields)", 5, 13.0, 6.0, 215.0],
	[&"shield_bearer", "Shield-bearer", 6, 20.0, 6.0, 185.0], [&"hexer", "Hexer (curses)", 7, 13.0, 8.0, 225.0],
	[&"swift", "Elite: Swift", 0, 61.0, 12.0, 260.0], [&"hulking", "Elite: Hulking", 0, 123.0, 20.0, 160.0], [&"ancient", "Elite: Ancient", 0, 92.0, 15.0, 205.0],
	[&"volatile", "Elite: Volatile", 0, 70.0, 12.0, 195.0], [&"twin", "Elite: Twin-souled", 0, 70.0, 12.0, 185.0],
	[&"jarl", "Boss: Hrodvar", 0, 1120.0, 44.0, 125.0], [&"seer", "Boss: Gullveig", 0, 1140.0, 32.0, 120.0], [&"garm", "Boss: Garm", 0, 1000.0, 28.0, 165.0],
]
## Those of them that are elites, in the order of Draugr.ELITES.
const ELITES: Array[StringName] = [&"swift", &"hulking", &"ancient", &"volatile", &"twin"]
const BOSSES: Array[StringName] = [&"jarl", &"seer", &"garm"]
## What the file calls each number of a kind, and how far it can go.
const COLUMNS: Array[String] = ["health", "damage", "speed", "first_stage"]
const MOST_OF: Array[float] = [20000.0, 500.0, 600.0, 11.0]
## The skill runes as they are here: [damage of a hit, seconds between two]. The hunt's
## own are quicker and lighter. Here each blow is heavier and there are fewer of them, and every one is felt.
const RUNES: Dictionary[StringName, Array] = {
	&"mjolnir": [49.0, 1.0], &"jotunn": [59.0, 1.3], &"nifl": [28.0, 1.95], &"storm": [42.0, 1.45],
	&"surtr": [35.0, 1.3], &"hrim": [25.0, 0.4], &"lance": [61.0, 1.45],
}
## The first stage of one who never comes.
const NEVER := 11
## What was turned for a kind: its health, damage, speed and first stage. Only those that were.
static var kinds: Dictionary[StringName, Array] = {}
## What he was last dressed in, runes with their levels and artifacts: all he has beyond it he found.
static var _worn: Dictionary[StringName, int] = {}
static var _worn_relics: Array[StringName] = []
## The artifacts he begins with.
static var artifacts: Array[StringName] = []
## The artifacts that no chest and no champion offers. He can still begin with one.
static var switched_off: Array[StringName] = []
## The support runes he begins with, empty for none, and the level of his skill rune and then of each of them.
static var supports: Array[StringName] = [&"", &"", &"", &""]
static var levels: Array[int] = [1, 1, 1, 1, 1]
## The skill the menu starts on.
static var skill: StringName = &"mjolnir"
## Where all of it is kept: in the project, but git leaves it alone: each computer has its own. A game that was
## exported cannot write there. Empty in the checks, which must not see it.
static var path := "user://balance.cfg" if OS.has_feature("template") else "res://balance.cfg"
## Where it was kept before.
static var old_path := "user://dev.cfg"
## The file is there but makes no sense, as after a merge that was not finished. It is not written over.
static var unreadable := false
## What the file says, as last read or written here.
static var _kept := ""
static var _shipped: Dictionary[StringName, Variant] = {}
static var _loaded := false

## The skill he fights with, its name in the letters the menu can cut, and what it does here, where hits leave
## no burn, chill or shock behind.
const SKILLS: Array[Array] = [
	[&"mjolnir", "Mjolnir's Call", "throw a hammer at one enemy."],
	[&"jotunn", "Jotunn Slam", "smash the ground in front of you."],
	[&"nifl", "Breath of Niflheim", "a burst all around you. Slow."],
	[&"storm", "Wrath of Thor", "lightning that jumps to 3 more."],
	[&"surtr", "Surtr's Fall", "bring fire down in front of you."],
	[&"hrim", "Hrimnir's Spear", "thrust, spin, throw and recall."],
]


## The map of a stage: its place, and nothing that makes it harder or pays for that.
static func offer(stage: int) -> MapOffer:
	var plain := MapOffer.new()
	plain.biome = BIOMES[(stage - 1) % BIOMES.size()]
	return plain


## Times what a blow of an element does to one who is soaked.
static func soaked(element: StringName) -> float:
	return 1.0 + soak_lightning / 100.0 if element == &"lightning" else 1.0 - soak_fire / 100.0 if element == &"fire" else 1.0


## Whether a stage has a spring, for him who comes there with this share of his health. Never in the first round.
static func finds_spring(stage: int, share: float, map_seed: int) -> bool:
	if round_of(stage) < 2:
		return false
	# Its own dice: the map is the same with or without it.
	var dice := RandomNumberGenerator.new()
	dice.seed = map_seed * 47 + 811
	return dice.randf() * 100.0 < spring_chance + (spring_more if share < SPRING_LOW else 0.0)


## How many rooms of a stage hold the dead.
static func fights_on(stage: int) -> int:
	return fights + round_fights * (round_of(stage) - 1)


## Whether a stage has a shrine of Hel. Its own dice too.
static func finds_shrine(map_seed: int) -> bool:
	var dice := RandomNumberGenerator.new()
	dice.seed = map_seed * 59 + 337
	return dice.randf() * 100.0 < shrine_chance


## Which round a stage belongs to, from 1.
static func round_of(stage: int) -> int:
	return 1 + (stage - 1) / ROUND


## Where all the bosses so far wait, one after the other joining in: the third stage of each round, and the end of a
## run that stops short of one.
static func is_finale(stage: int) -> bool:
	return stage % ROUND == 0 or stage >= length and round_of(stage) > 1


## Who fights there, in the order they come: each its place in Level.BOSSES, and the round it is from. Those of the
## earlier rounds are as they were then.
static func lords_of(stage: int) -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for round_from: int in range(1, round_of(stage) + 1):
		for kind: int in BOSSES.size():
			all.append(Vector2i(kind, round_from))
	return all


## Named ones hold the arena in place of a boss: the last round's three wait at its end.
static func has_champions(stage: int) -> bool:
	return round_of(stage) >= 3 and not is_finale(stage)


## Health, damage and speed as they are on a stage.
static func in_round(numbers: Vector3, stage: int) -> Vector3:
	var after := round_of(stage) - 1
	return Vector3(roundf(numbers.x * (1.0 + after * round_health / 100.0)), snappedf(numbers.y * (1.0 + after * round_damage / 100.0), 0.1), numbers.z)


## What it says under a stage's name as it begins. "" where there is nothing new.
static func omen(stage: int) -> String:
	if is_finale(stage):
		return "%s bosses wait for you" % ["Three", "Six", "Nine"][round_of(stage) - 1]
	if stage == ROUND + 1:
		return "Phase 2: the dead are stronger, and the bosses have learned"
	if stage == ROUND * 2 + 1:
		return "Phase 3: champions hold the arena"
	return ""


static func is_last(stage: int) -> bool:
	return stage >= length


## What one who stands there has: health, damage and speed. An elite has its name's numbers whatever it is an elite
## of.
static func strength_of(enemy: Draugr) -> Vector3:
	var own := numbers_of(ELITES[enemy.elite_at] if enemy.elite_at >= 0 else enemy.kind)
	if enemy.is_champion:
		own.x = champion_health
	return in_round(own, stage_from(enemy))


## The stage whose round gives him his strength: where he stands, or for a boss from an earlier round, that round's first.
static func stage_from(enemy: Draugr) -> int:
	var lord := enemy as Boss
	return enemy.level.depth if lord == null or lord.of_round < 1 else (lord.of_round - 1) * ROUND + 1


## What the touch of one of the dead takes from him.
static func touch_of(enemy: Draugr) -> float:
	if enemy is Boss:
		return in_round(numbers_of(&"draugr"), stage_from(enemy)).y * touch_share / 100.0 * boss_touch
	return enemy.damage * touch_share / 100.0


static func numbers_of(kind: StringName) -> Vector3:
	var own := kind_row(kind)
	return Vector3(own[0], own[1], own[2])


## Its health, damage and speed, and the stage it first comes on.
static func kind_row(kind: StringName) -> Array:
	return kinds[kind] if kinds.has(kind) else kind_shipped(kind)


static func kind_shipped(kind: StringName) -> Array:
	for row: Array in KINDS:
		if row[0] == kind:
			return [row[3], row[4], row[5], row[2]]
	return [1.0, 0.0, 0.0, 0]


## Which of the COLUMNS a kind has.
static func columns(kind: StringName) -> Array[int]:
	var has: Array[int] = [0, 1, 2]
	if _first_stage(kind) > 0:
		has.append(3)
	return has


static func set_kind(kind: StringName, column: int, value: float) -> void:
	var own := kind_row(kind).duplicate()
	own[column] = roundi(value) if column == 3 else value
	if own == kind_shipped(kind):
		kinds.erase(kind)
	else:
		kinds[kind] = own


static func _first_stage(kind: StringName) -> int:
	for row: Array in KINDS:
		if row[0] == kind:
			return row[2]
	return 0


static func number(id: StringName) -> Variant:
	return _self().get(id)


static func set_number(id: StringName, value: float) -> void:
	_remember()
	_self().set(id, roundi(value) if _shipped[id] is int else value)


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
	return not changed().is_empty() or Tuning.count() > 0 or not level_ups or not kinds.is_empty() or not artifacts.is_empty() or not switched_off.is_empty() or supports.any(func(id: StringName) -> bool: return id != &"") or levels.any(func(level: int) -> bool: return level != 1)


static func reset() -> void:
	for row: Array in NUMBERS:
		set_number(row[0], float(shipped(row[0])))
	supports.assign([&"", &"", &"", &""])
	levels.assign([1, 1, 1, 1, 1])
	kinds.clear()
	Tuning.clear()
	artifacts.clear()
	switched_off.clear()
	level_ups = true
	deathless = false


## His skill rune and the supports that fit it, in a bracer of their own whose grade gives nothing, and his artifacts.
## With `keep` what he has found in this run stays his: the dev menu dresses him again at every change.
static func dress(inventory: Inventory, main: StringName, keep := false) -> void:
	# What he has by finds alone: whole runes, and levels of those he began with.
	var grown: Dictionary[StringName, int] = {}
	var relics: Array[StringName] = []
	if keep:
		for rune: Rune in inventory.bracer.sockets:
			if rune != null and rune.level > _worn.get(rune.id, 0):
				grown[rune.id] = rune.level - _worn.get(rune.id, 0)
		relics.assign(inventory.artifacts.held.filter(func(id: StringName) -> bool: return not _worn_relics.has(id)))
	var had := _worn.duplicate()
	_worn.clear()
	_worn_relics.assign(artifacts)
	inventory.main_rune = main
	RuneLibrary.main = main
	var bracer := inventory.bracer
	bracer.sockets.fill(null)
	# A plain bracer: no name that promises something, and its grade gives nothing, however many sockets open.
	bracer.title = "Worn Bracer"
	bracer.full = []
	bracer.mods.clear()
	bracer.sockets[0] = RuneLibrary.find(main)
	bracer.sockets[0].level = levels[0] + grown.get(main, 0)
	_worn[main] = levels[0]
	bracer.socket_count = 1
	for i: int in supports.size():
		var rune := RuneLibrary.find(supports[i]) if supports[i] != &"" else null
		if rune != null and rune.supports(bracer.sockets[0]):
			rune.level = levels[i + 1] + grown.get(rune.id, 0)
			_worn[rune.id] = levels[i + 1]
			bracer.sockets[bracer.socket_count] = rune
			bracer.socket_count += 1
	for id: StringName in grown:
		var rune := RuneLibrary.find(id)
		if not had.has(id) and not _worn.has(id) and rune.supports(bracer.sockets[0]) and bracer.socket_count < Bracer.MAX_SOCKETS:
			rune.level = grown[id]
			bracer.sockets[bracer.socket_count] = rune
			bracer.socket_count += 1
	bracer.pack_links()
	inventory.artifacts.held.assign(artifacts)
	for id: StringName in relics:
		if not artifacts.has(id):
			inventory.artifacts.held.append(id)
	inventory.bless()
	inventory.changed.emit()


## All that differs from the shipped game, in words to send to someone.
static func told(main: StringName) -> String:
	var lines: PackedStringArray = ["skill = %s, level %d" % [main, levels[0]]]
	for i: int in supports.size():
		if supports[i] != &"":
			lines.append("support = %s, level %d" % [supports[i], levels[i + 1]])
	if not artifacts.is_empty():
		lines.append("artifacts = %s" % ", ".join(PackedStringArray(artifacts)))
	if not switched_off.is_empty():
		lines.append("artifacts switched off = %s" % ", ".join(PackedStringArray(switched_off)))
	for kind: StringName in kinds:
		var was := kind_shipped(kind)
		for column: int in columns(kind):
			if not is_equal_approx(kinds[kind][column], was[column]):
				lines.append("%s: %s = %s (was %s)" % [kind, COLUMNS[column], kinds[kind][column], was[column]])
	if not level_ups:
		lines.append("level_ups = off")
	for id: StringName in changed():
		lines.append("%s = %s (was %s)" % [id, str(snappedf(float(number(id)), 0.001)), str(snappedf(float(shipped(id)), 0.001))])
	lines.append_array(Tuning.changes())
	return "\n".join(lines)


## What the file says. A number nobody turned stands behind a ";", which makes it a remark: were it kept as a number, the
## file would hold on to it when the game ships with another.
static func written() -> String:
	var lines: PackedStringArray = [
		"; The numbers of the bare run. The dev menu (P or F1) reads this file and writes it.",
		"; It holds over the numbers in the scripts. Can be edited by hand while the game is closed.",
		"; A line that begins with ; is what the game ships with. Take the ; away and change the number to turn it.",
		"", "[numbers]"]
	var group := ""
	var turned := changed()
	for row: Array in NUMBERS:
		if row[1] != group:
			group = row[1]
			lines.append_array(["", "; %s" % group])
		lines.append("%s%s=%s" % ["" if turned.has(row[0]) else ";", row[0], _plain(number(row[0]))])
	lines.append_array(["", "[build]", "", "; The skill the menu starts on, its level and then the level of each support rune."])
	lines.append("skill=%s" % var_to_str(String(skill)))
	lines.append("levels=%s" % str(levels))
	lines.append("supports=%s" % _names(supports))
	lines.append("artifacts=%s" % _names(artifacts))
	lines.append_array(["; These are never offered in the run.", "artifacts_off=%s" % _names(switched_off)])
	lines.append("level_ups=%s" % level_ups)
	lines.append_array(["", "[enemies]", "", "; What each has in the first three stages. round_health and round_damage add to it later. Damage is what a hit takes from your health. First stage %d: never comes." % NEVER])
	for row: Array in KINDS:
		var parts: Dictionary[String, String] = {}
		var own: Array[String] = []
		for column: int in columns(row[0]):
			parts[COLUMNS[column]] = _plain(kind_row(row[0])[column])
			if not is_equal_approx(kind_row(row[0])[column], kind_shipped(row[0])[column]):
				own.append(COLUMNS[column])
		lines.append(entry(row[0], parts, own))
	lines.append_array(Tuning.written())
	return "\n".join(lines) + "\n"


## A thing of several numbers on one line: those that were turned, or behind a ";" all of them when none was.
static func entry(id: StringName, parts: Dictionary[String, String], turned: Array[String]) -> String:
	var shown: PackedStringArray = []
	for part: String in parts:
		if turned.is_empty() or turned.has(part):
			shown.append("\"%s\": %s" % [part, parts[part]])
	return "%s%s={%s}" % [";" if turned.is_empty() else "", id, ", ".join(shown)]


static func _plain(value: Variant) -> String:
	return str(value) if value is int else str(snappedf(value, 0.0001))


static func _names(ids: Array[StringName]) -> String:
	return "[%s]" % ", ".join(PackedStringArray(ids.map(func(id: StringName) -> String: return var_to_str(String(id)))))


## Writes the file if anything was turned since it was last read or written. False when it could not.
static func save() -> bool:
	if path == "":
		return true
	if unreadable:
		return false
	var text := written()
	if text == _kept:
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or not file.store_string(text):
		push_error("Could not write %s" % path)
		return false
	_kept = text
	return true


static func load_once() -> void:
	if not _loaded:
		load_now()


## Reads the file again, so that one edited by hand holds from the next run.
static func load_now() -> void:
	if path == "":
		return
	_loaded = true
	_kept = ""
	unreadable = false
	var spared := deathless
	reset()
	deathless = spared
	if FileAccess.file_exists(path):
		unreadable = not _read(path)
		if unreadable:
			push_error("%s cannot be read, so it is left alone and the shipped numbers are used" % path)
			return
		_kept = written()
	# What was turned before the file was in the repo, taken over once.
	if old_path != "" and FileAccess.file_exists(old_path):
		if is_tuned() or (_read(old_path) and save()):
			DirAccess.rename_absolute(old_path, old_path + ".old")


static func _read(from: String) -> bool:
	var file := ConfigFile.new()
	if file.load(from) != OK:
		return false
	for row: Array in NUMBERS:
		var value: Variant = file.get_value("numbers", row[0], shipped(row[0]))
		if value is float or value is int:
			set_number(row[0], clampf(float(value), row[3], row[4]))
	_read_shares(file)
	Tuning.read(file)
	var first := StringName(str(file.get_value("build", "skill", skill)))
	if SKILLS.any(func(row: Array) -> bool: return row[0] == first):
		skill = first
	var held: Variant = file.get_value("build", "supports", [])
	var grown: Variant = file.get_value("build", "levels", [])
	if held is Array and held.size() == supports.size():
		for i: int in supports.size():
			var id := StringName(str(held[i]))
			supports[i] = id if RuneLibrary.all().any(func(rune: Rune) -> bool: return rune.id == id) and not NO_RUNES.has(id) else &""
	if grown is Array and grown.size() == levels.size():
		for i: int in levels.size():
			levels[i] = clampi(int(grown[i]), 1, MOST_LEVEL)
	level_ups = file.get_value("build", "level_ups", true) == true
	for list: Array in [["artifacts", artifacts], ["artifacts_off", switched_off]]:
		var relics: Variant = file.get_value("build", list[0], [])
		if relics is Array:
			for id: Variant in relics:
				var relic := StringName(str(id))
				if not Artifacts.row(relic).is_empty() and Artifacts.is_here(relic) and not list[1].has(relic):
					list[1].append(relic)
	for row: Array in KINDS:
		var own: Variant = file.get_value("enemies", row[0], {})
		if own is Dictionary:
			for column: int in columns(row[0]):
				var value: Variant = own.get(COLUMNS[column])
				if value is float or value is int:
					set_kind(row[0], column, clampf(float(value), 1.0 if column == 0 or column == 3 else 0.0, MOST_OF[column]))
	if _is_old(file):
		_read_old(file)
	return true


## What the floor and the side rooms had when it was kept as times something, made plain.
static func _read_shares(file: ConfigFile) -> void:
	for row: Array in [[&"patches", "mud", 6.0], [&"plates", "mud", 4.0], [&"spring_share", "spring_heal", 100.0]]:
		var value: Variant = file.get_value("numbers", row[1]) if file.has_section_key("numbers", row[1]) else null
		if value is float or value is int:
			set_number(row[0], float(value) * row[2])


## True for a file from when these numbers were kept as times something else.
static func _is_old(file: ConfigFile) -> bool:
	return file.has_section_key("build", "kinds") or ["harm", "wait", "foe_health", "skill_damage"].any(func(key: String) -> bool: return file.has_section_key("numbers", key))


## Makes plain numbers of such a file, so that what was tuned is not lost: each is as many times what ships now as it
## was then. What it had for the later stages is left out.
static func _read_old(file: ConfigFile) -> void:
	var old := func(key: String, first: float) -> float:
		var value: Variant = file.get_value("numbers", key, first)
		return float(value) if value is float or value is int else first
	pack = clampi(roundi(9.0 * old.call("pack", 1.0)), 1, 40)
	var harm: float = old.call("harm", 0.5) / 0.5
	spikes = clampf(snappedf(4.0 * harm, 0.5), 0.0, 100.0)
	shock = clampf(snappedf(3.0 * harm, 0.5), 0.0, 100.0)
	var all := Vector3(old.call("foe_health", 0.65) / 0.65, old.call("foe_damage", 1.0) * harm, old.call("foe_speed", 1.0))
	var bosses := Vector3(old.call("boss_health", 1.0), old.call("boss_damage", 1.0), 1.0)
	var turned: Variant = file.get_value("build", "kinds", {})
	for row: Array in KINDS:
		var kind: StringName = row[0]
		var name: StringName = &"elite" if ELITES.has(kind) else kind
		var own: Variant = file.get_value("enemies", name, turned.get(name, []) if turned is Dictionary else [])
		var times := all * (bosses if BOSSES.has(kind) else Vector3.ONE)
		if own is Array and own.size() == 4:
			times *= Vector3(own[0], own[1], own[2])
			if row[2] > 0:
				set_kind(kind, 3, clampf(float(own[3]), 1.0, float(NEVER)))
		for column: int in columns(kind):
			if column < 3:
				set_kind(kind, column, clampf(snappedf(row[3 + column] * times[column], [1.0, 0.1, 1.0][column]), 1.0 if column == 0 else 0.0, MOST_OF[column]))
	for rune: Rune in RuneLibrary.shipped():
		# The spear was a throw then: nothing of that fits what it is now.
		if not RUNES.has(rune.id) or rune.id == Spear.RUNE:
			continue
		var held: Variant = file.get_value("runes", rune.id, {})
		var its := func(part: String) -> float: return float(held.get(part, rune.get(part))) if held is Dictionary else float(rune.get(part))
		var beat := maxf(0.05, its.call("cooldown") + old.call("wait", 0.55))
		var now := {
			&"damage": its.call("damage") * old.call("skill_damage", 1.0) * beat / its.call("cooldown"), &"cooldown": beat,
			&"radius": its.call("radius") * old.call("area", 1.0),
			&"projectiles": its.call("projectiles") + old.call("thrown", 0.0)}
		for part: Array in Tuning.rows(Tuning.Of.RUNE, rune.id):
			if now.has(part[0]):
				# What only the rounding changed was not turned.
				var near: bool = absf(now[part[0]] - part[6]) < (0.5 if part[0] == &"damage" else 0.001)
				Tuning.turn(Tuning.Of.RUNE, rune.id, part, part[6] if near else snappedf(now[part[0]], 0.01))


static func _self() -> Script:
	return load("res://scripts/bare.gd") as Script


static func _remember() -> void:
	if _shipped.is_empty():
		for row: Array in NUMBERS:
			_shipped[row[0]] = number(row[0])
