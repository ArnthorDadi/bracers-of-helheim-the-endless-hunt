class_name Loot
extends RefCounted
## One thing that can lie on the ground, and the tables that decide what drops.

## New kinds go last so the numbers of the older kinds stay what they were. ARMOR is no longer rolled:
## an artifact stands where armor stood.
## AWL is no longer rolled either: a socket opens with the support that fills it. ROOM is a room's own
## prize as a card beside a support, where he takes one of the two (Level.room_prizes).
enum Kind { BLOOD, THREAD, EMBER, RUNE, BRACER, ARMOR, GOLD, AWL, ARTIFACT, ROOM }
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
## For each draugr. Low, because they come in swarms.
const DRAUGR_CHANCE := 0.08
## Of what is rolled as gear, the share that is an artifact: the rest are bracers.
const ARTIFACT_SHARE := 0.45
## A hoard's gold is this many times a chest's, for it is one of few prizes.
const HOARD_GOLD := 2.0
## The most his bonus to better loot can make of that share.
const ARTIFACT_MOST := 0.9

## How many runes a waking bracer, and a room of runes, lets him choose from.
const RUNE_CHOICES := 3
## Set by the level before it rolls: the runes he holds. A chest only ever turns up one of these, which
## grows. A support he lacks opens a socket, and that is a boss's to give: the first to fall, a room of
## runes, or the luck of any room (MapOffer.support_odds). Empty where no one has said: any rune then.
static var held: Array[StringName] = []

var kind: Kind
var rune: Rune
var bracer: Bracer
## Only for an artifact: its id in Artifacts.
var artifact: StringName
## For gold. For a room's prize, the stage it was won on: its gold grows with it.
var amount := 0
## Only for a room's prize: which MapOffer.Reward it is.
var reward := 0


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


## A room's own prize as a card: taken, the room pays as it promised.
static func of_room(p_reward: int, depth: int) -> Loot:
	var loot := of(Kind.ROOM)
	loot.reward = p_reward
	loot.amount = depth
	return loot


## A rune a chest turns up: one of those he holds, which grows. Never a support he lacks.
static func found_rune(rng: RandomNumberGenerator) -> Loot:
	var runes := RuneLibrary.pool()
	var his := runes.filter(func(rune: Rune) -> bool: return held.has(rune.id))
	var from: Array[Rune] = runes if his.is_empty() else his
	return of_rune(from[rng.randi() % from.size()])


## The supports he lacks that feed his skill.
static func fresh(skill: Rune, owned: Array[StringName]) -> Array[Rune]:
	return RuneLibrary.pool().filter(func(rune: Rune) -> bool:
		return not rune.is_skill() and not owned.has(rune.id) and (skill == null or rune.supports(skill)))


## A support he lacks that feeds his skill: it opens a socket, or takes the place of a support when he
## has every socket. One of his own runes, to grow, once he has them all.
static func fresh_support(skill: Rune, owned: Array[StringName], rng: RandomNumberGenerator) -> Loot:
	var fits := fresh(skill, owned)
	if fits.is_empty():
		return found_rune(rng)
	return of_rune(fits[rng.randi() % fits.size()])


## What a waking bracer and a room of runes offer: up to three supports he lacks that feed his skill, each
## another. Where fewer are left to find, runes he holds stand beside them, each another too: those grow.
static func rune_choices(skill: Rune, owned: Array[StringName], rng: RandomNumberGenerator) -> Array[Loot]:
	var fits := fresh(skill, owned)
	var prizes: Array[Loot] = []
	while prizes.size() < RUNE_CHOICES and not fits.is_empty():
		var at := rng.randi() % fits.size()
		prizes.append(of_rune(fits[at]))
		fits.remove_at(at)
	var his := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return owned.has(rune.id))
	while prizes.size() < RUNE_CHOICES and not his.is_empty():
		var at := rng.randi() % his.size()
		prizes.append(of_rune(his[at]))
		his.remove_at(at)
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
			if rng.randf() < DRAUGR_CHANCE * luck:
				drops.append(_roll_one(source, depth, find, rng))
		Source.ELITE:
			for i: int in 3:
				drops.append(_roll_one(source, depth, find, rng))
		Source.CHEST:
			drops.append(_keepsake(find, rng))
			var skills := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return rune.is_skill())
			var missing := skills.filter(func(rune: Rune) -> bool: return not owned.has(rune.id))
			# He starts with one skill. The first chest always has a second.
			if not missing.is_empty() and missing.size() >= skills.size() - 1:
				drops.append(of_rune(missing[rng.randi() % missing.size()]))
			for i: int in 3:
				drops.append(_roll_one(source, depth, find, rng))
		Source.BOSS:
			drops.append(_keepsake(find, rng))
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
	if at < 0.34:
		return of(Kind.EMBER)
	if at < 0.55:
		return found_rune(rng)
	return _keepsake(find, rng)


## A pick of three holds at most ONE orb: three orbs for the bracer are three prizes that are no choice.
## The first rolled stays. In the place of each other orb lies a rune if the pick has none, else an artifact.
static func one_orb(prizes: Array[Loot], rng: RandomNumberGenerator) -> void:
	var orbs: Array[int] = []
	for i: int in prizes.size():
		if ORBS.has(prizes[i].kind):
			orbs.append(i)
	if orbs.size() < 2:
		return
	var kept: int = orbs[0]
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
		Kind.ROOM:
			return MapOffer.reward_words(reward as MapOffer.Reward, amount)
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
		Kind.ROOM:
			return "What this room promised"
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
		Kind.ROOM:
			return MapOffer.REWARD_COLORS[reward]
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


## An artifact, or an ember for the one bracer he wears all hunt: no bracer is ever found, and no socket.
## His bonus to better loot makes it an artifact more often.
static func _keepsake(find: float, rng: RandomNumberGenerator) -> Loot:
	if rng.randf() < minf(ARTIFACT_MOST, ARTIFACT_SHARE * (1.0 + find)):
		return of_artifact(Artifacts.roll(rng))
	return of(Kind.EMBER)
