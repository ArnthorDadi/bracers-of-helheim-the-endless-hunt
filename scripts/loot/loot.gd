class_name Loot
extends RefCounted
## One thing that can lie on the ground, and the tables that decide what drops.

## New kinds go last so the numbers of the older kinds stay what they were. ARMOR is no longer rolled:
## an artifact stands where armor stood.
enum Kind { BLOOD, THREAD, EMBER, RUNE, BRACER, ARMOR, GOLD, AWL, ARTIFACT }
## The orb each kind of loot is, for those that are orbs.
const ORBS := {Kind.THREAD: Orb.Kind.THREAD, Kind.EMBER: Orb.Kind.EMBER, Kind.AWL: Orb.Kind.AWL}
enum Source { DRAUGR, ELITE, CHEST, BOSS }

const HEAL := 20.0
const GOLD_COLOR := Color(1.0, 0.82, 0.3)
## Lowest and highest amount of gold on the first map, and how often it drops.
const GOLD := {
	Source.DRAUGR: [1.0, 3.0, 0.22],
	Source.ELITE: [6.0, 12.0, 1.0],
	Source.CHEST: [12.0, 22.0, 1.0],
	Source.BOSS: [45.0, 70.0, 1.0],
}
## More on each deeper map.
const GOLD_GROWTH := 0.12
## For each draugr while he has only the rune he started with, so the empty socket fills soon.
const FIRST_RUNE_CHANCE := 0.4
## For each draugr. Low, because they come in swarms.
const DRAUGR_CHANCE := 0.08
## Of all gear that drops.
const ARMOR_SHARE := 0.45
## A hoard's gold is this many times a chest's, for it is one of few prizes.
const HOARD_GOLD := 2.0
## How often a prize of a king's hoard is mythic and not rare.
const TREASURE_MYTHIC := 0.25
## Weights for normal, magic, rare and mythic gear.
const RARITY_WEIGHTS := {
	Source.DRAUGR: [55.0, 34.0, 10.0, 1.0],
	Source.ELITE: [15.0, 50.0, 30.0, 5.0],
	Source.CHEST: [15.0, 50.0, 30.0, 5.0],
	Source.BOSS: [0.0, 20.0, 60.0, 20.0],
}

var kind: Kind
var rune: Rune
var bracer: Bracer
var armor: Armor
## Only for an artifact: its id in Artifacts.
var artifact: StringName
## Only for gold.
var amount := 0


static func of(p_kind: Kind) -> Loot:
	var loot := Loot.new()
	loot.kind = p_kind
	return loot


static func of_rune(p_rune: Rune) -> Loot:
	var loot := of(Kind.RUNE)
	loot.rune = p_rune
	return loot


static func of_bracer(p_bracer: Bracer) -> Loot:
	var loot := of(Kind.BRACER)
	loot.bracer = p_bracer
	return loot


static func of_armor(p_armor: Armor) -> Loot:
	var loot := of(Kind.ARMOR)
	loot.armor = p_armor
	return loot


static func of_artifact(id: StringName) -> Loot:
	var loot := of(Kind.ARTIFACT)
	loot.artifact = id
	return loot


static func of_gold(p_amount: int) -> Loot:
	var loot := of(Kind.GOLD)
	loot.amount = p_amount
	return loot


## `find` is the player's bonus to better loot, where 0.5 means 50%. `luck` multiplies how often draugr drop something.
static func roll(source: Source, depth: int, find: float, owned: Array[StringName], rng: RandomNumberGenerator, luck := 1.0) -> Array[Loot]:
	var drops: Array[Loot] = []
	match source:
		Source.DRAUGR:
			if owned.size() == 1 and rng.randf() < FIRST_RUNE_CHANCE:
				drops.append(of_rune(_fitting_support(owned[0], rng)))
			elif rng.randf() < DRAUGR_CHANCE * luck:
				drops.append(_roll_one(source, depth, find, rng))
		Source.ELITE:
			for i: int in 3:
				drops.append(_roll_one(source, depth, find, rng))
		Source.CHEST:
			drops.append(of_bracer(_roll_bracer(source, depth, find, rng)))
			var skills := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return rune.is_skill())
			var missing := skills.filter(func(rune: Rune) -> bool: return not owned.has(rune.id))
			# He starts with one skill. The first chest always has a second.
			if not missing.is_empty() and missing.size() >= skills.size() - 1:
				drops.append(of_rune(missing[rng.randi() % missing.size()]))
			for i: int in 3:
				drops.append(_roll_one(source, depth, find, rng))
		Source.BOSS:
			drops.append(of_rune(_new_rune(owned, rng)))
			drops.append(of_bracer(_roll_bracer(source, depth, find, rng)))
			drops.append(of_artifact(Artifacts.roll(rng)))
			for i: int in 5:
				drops.append(_roll_one(source, depth, find, rng))
	var gold: Array = GOLD[source]
	if rng.randf() < gold[2] * luck:
		drops.append(of_gold(maxi(1, roundi(rng.randf_range(gold[0], gold[1]) * (1.0 + GOLD_GROWTH * (depth - 1))))))
	return drops


## One prize of a hoard: gold, an orb, a rune or gear. Never blood: a reel that lands on it would be a letdown.
static func prize(depth: int, find: float, rng: RandomNumberGenerator) -> Loot:
	var at := rng.randf()
	if at < 0.15:
		var gold: Array = GOLD[Source.CHEST]
		return of_gold(maxi(1, roundi(rng.randf_range(gold[0], gold[1]) * HOARD_GOLD * (1.0 + GOLD_GROWTH * (depth - 1)))))
	if at < 0.27:
		return of(Kind.THREAD)
	if at < 0.4:
		return of(Kind.EMBER)
	if at < 0.6:
		var runes := RuneLibrary.pool()
		return of_rune(runes[rng.randi() % runes.size()])
	if rng.randf() < ARMOR_SHARE:
		return of_artifact(Artifacts.roll(rng))
	return of_bracer(_roll_bracer(Source.CHEST, depth, find, rng))


## One of the three a chest offers: an orb, a rune or gear. No gold: the chest spills that beside them.
static func choice(depth: int, find: float, rng: RandomNumberGenerator) -> Loot:
	var at := rng.randf()
	if at < 0.12:
		return of(Kind.THREAD)
	if at < 0.26:
		return of(Kind.EMBER)
	if at < 0.34:
		return of(Kind.AWL)
	if at < 0.55:
		var runes := RuneLibrary.pool()
		return of_rune(runes[rng.randi() % runes.size()])
	if rng.randf() < ARMOR_SHARE:
		return of_artifact(Artifacts.roll(rng))
	return of_bracer(_roll_bracer(Source.CHEST, depth, find, rng))


## Rare gear or better: what a king's hoard holds.
static func treasure(depth: int, rng: RandomNumberGenerator) -> Loot:
	var rarity := Gear.Rarity.MYTHIC if rng.randf() < TREASURE_MYTHIC else Gear.Rarity.RARE
	if rng.randf() < ARMOR_SHARE:
		return of_artifact(Artifacts.roll(rng))
	return of_bracer(BracerForge.roll(rarity, depth, rng))


func title() -> String:
	match kind:
		Kind.BLOOD:
			return "Blood"
		Kind.GOLD:
			return "%d gold" % amount
		Kind.THREAD, Kind.EMBER, Kind.AWL:
			return Orb.TITLES[ORBS[kind]]
		Kind.RUNE:
			return rune.title
		Kind.ARTIFACT:
			return Artifacts.title(artifact)
	return gear().title


## What it does, in a line, for one who must choose between prizes.
func says() -> String:
	match kind:
		Kind.GOLD, Kind.BLOOD:
			return ""
		Kind.THREAD, Kind.EMBER, Kind.AWL:
			return Orb.SHORTS[ORBS[kind]] + " for a bracer"
		Kind.RUNE:
			return "%s rune: %s" % ["Skill" if rune.is_skill() else "Support", rune.short]
		Kind.ARTIFACT:
			return "Artifact: %s" % Artifacts.says(artifact)
	var words: PackedStringArray = []
	if kind == Kind.BRACER:
		words.append("Bracer with %d sockets" % bracer.socket_count)
	for mod: StatMod in gear().mods.slice(0, 2):
		words.append(mod.describe())
	return ",  ".join(words)


func color() -> Color:
	match kind:
		Kind.BLOOD:
			return Color(0.95, 0.25, 0.3)
		Kind.GOLD:
			return GOLD_COLOR
		Kind.THREAD, Kind.EMBER, Kind.AWL:
			return Orb.COLORS[ORBS[kind]]
		Kind.RUNE:
			return Color(0.4, 0.95, 0.85)
		Kind.ARTIFACT:
			return Artifacts.COLOR
	return gear().color()


## The bracer or armor, or null.
func gear() -> Gear:
	return armor if kind == Kind.ARMOR else bracer


## Worth a light beam and a shout.
func is_special() -> bool:
	return kind == Kind.RUNE or kind == Kind.ARTIFACT or (gear() != null and gear().rarity >= Gear.Rarity.RARE)


static func _roll_one(source: Source, depth: int, find: float, rng: RandomNumberGenerator) -> Loot:
	var at := rng.randf()
	if at < 0.3:
		return of(Kind.BLOOD)
	if at < 0.38:
		return of(Kind.THREAD)
	if at < 0.47:
		return of(Kind.EMBER)
	if at < 0.64:
		var runes := RuneLibrary.pool()
		return of_rune(runes[rng.randi() % runes.size()])
	if rng.randf() < ARMOR_SHARE:
		return of_artifact(Artifacts.roll(rng))
	return of_bracer(_roll_bracer(source, depth, find, rng))


static func _roll_bracer(source: Source, depth: int, find: float, rng: RandomNumberGenerator) -> Bracer:
	return BracerForge.roll(_roll_rarity(source, find, rng), depth, rng)


static func _roll_rarity(source: Source, find: float, rng: RandomNumberGenerator) -> Gear.Rarity:
	var weights: Array = RARITY_WEIGHTS[source].duplicate()
	weights[2] *= 1.0 + find
	weights[3] *= 1.0 + find
	return rng.rand_weighted(PackedFloat32Array(weights)) as Gear.Rarity


static func _fitting_support(skill: StringName, rng: RandomNumberGenerator) -> Rune:
	var fits := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return rune.supports(RuneLibrary.find(skill)))
	return fits[rng.randi() % fits.size()]


## A rune the player lacks, or any rune once they have them all.
static func _new_rune(owned: Array[StringName], rng: RandomNumberGenerator) -> Rune:
	var runes := RuneLibrary.pool()
	var missing := runes.filter(func(rune: Rune) -> bool: return not owned.has(rune.id))
	var pool: Array[Rune] = runes if missing.is_empty() else missing
	return pool[rng.randi() % pool.size()]
