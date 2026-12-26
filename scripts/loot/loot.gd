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
## Of what is rolled as gear, the share that is an artifact: the rest are bracers.
const ARTIFACT_SHARE := 0.45
## A hoard's gold is this many times a chest's, for it is one of few prizes.
const HOARD_GOLD := 2.0
## The most his bonus to better loot can make of that share.
const ARTIFACT_MOST := 0.9

## How often what would be an artifact or an orb is the orb for more sockets, while his bracer has too few.
const SOCKET_HUNGER := 0.75
## How many supports a waking bracer lets him choose from.
const WAKING_CHOICES := 3
## Set by the level before it rolls: his bracer has fewer than Bracer.ENOUGH_SOCKETS, and until it has them
## every chest and boss holds an orb for more, and the picks offer it far more often.
static var wants_sockets := false
## Set by the level before it rolls: his bracer has every socket, so the orb for more would be a prize he
## cannot use. An ember lies in its place.
static var sockets_full := false
## Set by the level before it rolls: his bracer sleeps still. Its second socket is the first boss's to
## give, so no orb for more is found before that, and no support he would have no socket for.
static var asleep := false

var kind: Kind
var rune: Rune
var bracer: Bracer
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



static func of_artifact(id: StringName) -> Loot:
	var loot := of(Kind.ARTIFACT)
	loot.artifact = id
	return loot


## The orb that betters his bracer's sockets, or an ember when it can't have more of them yet.
static func socket_orb() -> Loot:
	return of(Kind.EMBER if sockets_full or asleep else Kind.AWL)


## A rune of those a hunt turns up. While his bracer sleeps only his skill rune, which grows: a support
## would lie there with no socket to take it.
static func found_rune(rng: RandomNumberGenerator) -> Loot:
	var runes := RuneLibrary.pool()
	var rune: Rune = runes[rng.randi() % runes.size()]
	if asleep and not rune.is_skill():
		var skills := runes.filter(func(other: Rune) -> bool: return other.is_skill())
		if not skills.is_empty():
			rune = skills[0]
	return of_rune(rune)


## What the bracer offers as it wakes: up to three supports that feed his skill, none of them his already.
static func waking(skill: Rune, owned: Array[StringName], rng: RandomNumberGenerator) -> Array[Loot]:
	var fits := RuneLibrary.pool().filter(func(rune: Rune) -> bool:
		return not rune.is_skill() and not owned.has(rune.id) and (skill == null or rune.supports(skill)))
	var prizes: Array[Loot] = []
	while prizes.size() < WAKING_CHOICES and not fits.is_empty():
		var at := rng.randi() % fits.size()
		prizes.append(of_rune(fits[at]))
		fits.remove_at(at)
	return prizes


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
			drops.append(of(Kind.AWL) if wants_sockets else _keepsake(find, rng))
			var skills := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return rune.is_skill())
			var missing := skills.filter(func(rune: Rune) -> bool: return not owned.has(rune.id))
			# He starts with one skill. The first chest always has a second.
			if not missing.is_empty() and missing.size() >= skills.size() - 1:
				drops.append(of_rune(missing[rng.randi() % missing.size()]))
			for i: int in 3:
				drops.append(_roll_one(source, depth, find, rng))
		Source.BOSS:
			drops.append(of_rune(_new_rune(owned, rng)))
			drops.append(of(Kind.AWL) if wants_sockets else _keepsake(find, rng))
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
	if at < 0.4:
		return of(Kind.EMBER)
	if at < 0.6:
		return found_rune(rng)
	return _keepsake(find, rng)


## One of the three a chest offers: an orb, a rune or gear. No gold: the chest spills that beside them.
static func choice(depth: int, find: float, rng: RandomNumberGenerator) -> Loot:
	var at := rng.randf()
	if at < 0.26:
		return of(Kind.EMBER)
	if at < 0.34:
		return socket_orb()
	if at < 0.55:
		return found_rune(rng)
	return _keepsake(find, rng)


## A pick of three holds at most ONE orb: three orbs for the bracer are three prizes that are no choice.
## The orb for more sockets stays while his bracer has too few, else the first rolled. In the place of
## each other orb lies a rune if the pick has none, else an artifact.
static func one_orb(prizes: Array[Loot], rng: RandomNumberGenerator) -> void:
	var orbs: Array[int] = []
	for i: int in prizes.size():
		if ORBS.has(prizes[i].kind):
			orbs.append(i)
	if orbs.size() < 2:
		return
	var kept: int = orbs[0]
	if wants_sockets:
		for i: int in orbs:
			if prizes[i].kind == Kind.AWL:
				kept = i
				break
	for i: int in orbs:
		if i == kept:
			continue
		if prizes.any(func(prize: Loot) -> bool: return prize.kind == Kind.RUNE):
			prizes[i] = of_artifact(Artifacts.roll(rng))
		else:
			prizes[i] = found_rune(rng)


## What a king's hoard and a fallen boss hold: always an artifact.
static func treasure(_depth: int, rng: RandomNumberGenerator) -> Loot:
	return of_artifact(Artifacts.roll(rng))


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


## The bracer, or null.
func gear() -> Gear:
	return bracer


## Worth a light beam and a shout.
func is_special() -> bool:
	return kind == Kind.RUNE or kind == Kind.ARTIFACT or (gear() != null and gear().rarity >= Gear.Rarity.RARE)


static func _roll_one(source: Source, depth: int, find: float, rng: RandomNumberGenerator) -> Loot:
	var at := rng.randf()
	if at < 0.3:
		return of(Kind.BLOOD)
	if at < 0.47:
		return of(Kind.EMBER)
	if at < 0.64:
		return found_rune(rng)
	return _keepsake(find, rng)


## An artifact, or an orb that betters the one bracer he wears all hunt: no bracer is ever found.
## His bonus to better loot makes it an artifact more often.
static func _keepsake(find: float, rng: RandomNumberGenerator) -> Loot:
	if wants_sockets and rng.randf() < SOCKET_HUNGER:
		return of(Kind.AWL)
	if rng.randf() < minf(ARTIFACT_MOST, ARTIFACT_SHARE * (1.0 + find)):
		return of_artifact(Artifacts.roll(rng))
	return _for_the_bracer(rng)


static func _for_the_bracer(_rng: RandomNumberGenerator) -> Loot:
	return socket_orb()


static func _fitting_support(skill: StringName, rng: RandomNumberGenerator) -> Rune:
	var fits := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return rune.supports(RuneLibrary.find(skill)))
	return fits[rng.randi() % fits.size()]


## A rune the player lacks, or any rune once they have them all.
static func _new_rune(owned: Array[StringName], rng: RandomNumberGenerator) -> Rune:
	var runes := RuneLibrary.pool()
	var missing := runes.filter(func(rune: Rune) -> bool: return not owned.has(rune.id))
	var pool: Array[Rune] = runes if missing.is_empty() else missing
	return pool[rng.randi() % pool.size()]
