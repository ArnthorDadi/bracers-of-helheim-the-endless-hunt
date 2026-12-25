class_name MapOffer
extends RefCounted
## A map to choose at the table: what makes it harder, and what it pays for that.

enum Danger { SWARM, GRAVES, TOUGH, HASTE, WRATH }
## SOULS and RENOWN are kept through a fall: they are what the next hunt is built from.
enum Prize { FORTUNE, SOULS, RUNES, RENOWN }
## What clearing the room gives for certain. It is why he picks one door over another.
enum Reward { NONE, RUNES, FORGE, ARTIFACTS, GOLD, ORBS, REST }

## By the number of dangers. The biome gives the rest of the name.
const MOODS: Array[String] = ["Quiet", "Restless", "Cursed"]
const COLORS: Array[Color] = [Color(0.55, 0.85, 1.0), Color(1.0, 0.8, 0.4), Color(1.0, 0.45, 0.35)]
const DANGERS: Array[String] = [
	"Packs are 40% larger",
	"Twice as many ambushes",
	"Draugr have 40% more health",
	"Draugr are 20% faster",
	"The boss has 60% more health"]
const PRIZES: Array[String] = [
	"Twice the odds of an artifact",
	"The boss yields 2 more souls",
	"The boss drops 3 more runes",
	"2 renown for clearing it"]
const REWARDS: Array[String] = [
	"",
	"2 new runes",
	"A bracer socket",
	"2 artifacts in the boss's three",
	"A hoard of gold",
	"4 embers, 1 awl",
	"Half your health back"]
## A word for each on the map's legend.
const REWARD_NAMES: Array[String] = ["", "Runes", "Socket", "Artifacts", "Gold", "Embers", "Rest"]
const REWARD_COLORS: Array[Color] = [Color.WHITE, Color(0.5, 0.75, 1.0), Color(1.0, 0.6, 0.25), Color(0.8, 0.85, 0.9), Color(1.0, 0.8, 0.4), Color(0.75, 0.6, 1.0), Color(0.5, 0.9, 0.55)]
const REWARD_RUNES := 2
const REWARD_ARTIFACTS := 2
const REWARD_ORBS := 4
## The share of his health a room of rest gives back. Wounds are carried from room to room.
const REWARD_REST := 0.5
## Gold for a room of gold on the first stage, and how much more on each deeper one.
const REWARD_GOLD := 80
const REWARD_GOLD_GROWTH := 25
const LARGER := 1.4
const TOUGHER := 1.4
const FASTER := 1.2
const WRATH := 1.6
const EXTRA_SOULS := 2
const EXTRA_RENOWN := 2
const EXTRA_RUNES := 3
## Gifts behind a door with two dangers.
const CURSED_GIFTS := 2
## Behind a cursed door every blow lands harder: two gifts were worth more than two dangers cost.
## At 1.3 the bot won a hunt of cursed doors only 2 times in 12, at 1.25 it won 5: the aim is about half.
const CURSE_HARM := 1.25

## A rest site: a room with no fight. He rests or works there and goes on. On the hunt's map only.
const SITE_ODDS := 0.35
const SITE_COLOR := Color(0.5, 0.9, 0.55)
## The share of his health resting at one gives back.
const SITE_HEAL := 0.3
## The stages a rest site may stand on: never the first two, never the camp before the end boss nor his own stage.
const SITE_FIRST := 3
const SITE_LAST := Run.LENGTH - 2
var site := false
## A treasure room: a room with no fight too (so `site` is true as well), where a chest stands and he takes one of its three.
const TROVE_ODDS := 0.25
const TROVE_COLOR := Color(1.0, 0.95, 0.7)
var trove := false
## A merchant: a room with no fight too (so `site` is true as well), where gold buys artifacts, mead and an ember.
const SHOP_ODDS := 0.25
const SHOP_COLOR := Color(0.74, 0.64, 1.0)
const SHOP_ARTIFACTS := 2
const SHOP_ARTIFACT_PRICE := 100
const SHOP_MEAD_PRICE := 40
const SHOP_MEAD_HEAL := 0.3
const SHOP_EMBER_PRICE := 60
var shop := false
## An omen: a room with no fight too (so `site` is true as well), where something waits by the road and he
## chooses what to do with it, each choice a trade. Only where two doors of its row still lead to a fight.
const OMEN_ODDS := 0.25
const OMEN_COLOR := Color(0.45, 0.9, 0.85)
const OMENS := 3
var omen := false
## An elite hunt: a fight where every pack past the first is led by ELITE_EACH named dead, and the boss's three
## prizes are all artifacts. On stages SITE_FIRST to SITE_LAST, on a door with a fight and no one waiting.
const ELITE_ODDS := 0.3
const ELITE_COLOR := Color(1.0, 0.42, 0.55)
const ELITE_EACH := 2
const ELITE_ARTIFACTS := 3
var elite := false
var dangers: Array[Danger] = []
## Dangers he swore to bear on every map of this hunt. They change nothing about the door: not its mood, gifts or trophies.
var sworn: Array[Danger] = []
## Whether the gods give twice behind it when it is cursed. On the way they do so before every other stage.
var gives_twice := true
var prizes: Array[Prize] = []
var biome := Biome.Kind.BARROW
var reward := Reward.NONE
## Which of Level.BOSSES ends the hunt behind this door, when it is the last one. Below zero the map decides.
var ender := -1


## Souls and renown this map pays on top, once its boss is down.
func souls() -> int:
	return (EXTRA_SOULS if prizes.has(Prize.SOULS) else 0) + (SHRINE_SOULS if shrine else 0)


func renown() -> int:
	return EXTRA_RENOWN if prizes.has(Prize.RENOWN) else 0


func is_cursed() -> bool:
	return dangers.size() >= CURSED


## What a blow against him is multiplied by on this map.
func harm() -> float:
	return CURSE_HARM if is_cursed() else 1.0


## The share of his health a road without dangers gives back on the way. The quiet door's own worth.
const QUIET_REST := 0.15


func rest() -> float:
	return QUIET_REST if dangers.is_empty() and not site else 0.0


## How many gifts of the gods wait behind this door on the way. The worst road is watched most closely.
func gifts() -> int:
	if site:
		return 0
	return CURSED_GIFTS if is_cursed() and gives_twice else 1


## Makes this door a rest site: nothing to fight, nothing to win but what he chooses there.
func make_site() -> void:
	site = true
	dangers.clear()
	prizes.clear()
	reward = Reward.NONE


func make_omen() -> void:
	make_site()
	omen = true


func make_shop() -> void:
	make_site()
	shop = true


func make_trove() -> void:
	make_site()
	trove = true


## One plain map, one with a danger, and one with two. Each danger brings a prize.
## Three doors to `stage`. Before the last one each leads to another end boss, so who he faces is his to choose.
## How many dangers make a door cursed.
const CURSED := 2
## How often a smith waits on one of the three roads on the way.
const SMITH_ODDS := 0.2
const SMITH_COLOR := Color(1.0, 0.72, 0.38)
## How often a shrine of Hel stands on one of the three roads on the way.
const SHRINE_ODDS := 0.2
## The share of his full health the shrine drinks when its door is picked, and the souls its map's boss yields for it.
const SHRINE_PRICE := 0.2
const SHRINE_SOULS := 2
const SHRINE_COLOR := Color(0.62, 0.8, 1.0)
## What a hunt remembers of a road (Inventory.road).
const MET_SMITH := 1
const MET_SHRINE := 2
const MET_CAIRN := 4
## Not a meeting: the stage behind this road was won by a thread (Player.THREAD).
const WON_THREAD := 8
## How often the cairn of a hunter who fell before him stands on one of the three roads on the way.
const CAIRN_ODDS := 0.15
const CAIRN_COLOR := Color(0.72, 0.95, 0.78)
## A fallen hunter's cairn stands on this road: one gift he carried, given at once and unasked.
var cairn := false
## When the cairn is his own: the gift it keeps (else -1) and who felled him there.
var cairn_gift := -1
var cairn_by := ""
## A shrine of Hel stands on this road: health now, more souls when the boss falls.
var shrine := false
## Brokk waits on this road: he hands over an orb of each kind.
var smith := false


static func doors(stage: int, rng: RandomNumberGenerator) -> Array[MapOffer]:
	var offers := three(rng)
	# A second gift before every stage made the cursed door the only one worth taking.
	for offer: MapOffer in offers:
		offer.gives_twice = stage % 2 == 0
	# No rest on the first stage: he sets out whole, and health he has is no prize. The other two rooms
	# keep theirs, and the room of rest gives the first kind of prize neither of them has. No dice rolled for it.
	if stage == 1:
		for offer: MapOffer in offers:
			if offer.reward == Reward.REST:
				for kind: int in range(1, Reward.REST):
					if offers.all(func(other: MapOffer) -> bool: return other.reward != kind):
						offer.reward = kind as Reward
						break
	# The last stage before the end boss is a camp whatever road led there: every room of it gives rest.
	if stage == Run.LENGTH - 1:
		for offer: MapOffer in offers:
			offer.reward = Reward.REST
	if Run.is_last(stage):
		var first := rng.randi() % Level.BOSSES.size()
		for i: int in offers.size():
			offers[i].ender = (first + i) % Level.BOSSES.size()
			# The hunt ends with him: a prize for after it would be a promise of nothing.
			offers[i].reward = Reward.NONE
	return offers


static func three(rng: RandomNumberGenerator) -> Array[MapOffer]:
	var offers: Array[MapOffer] = []
	# Never three of the same kind of place.
	var first := rng.randi() % Biome.Kind.size()
	for count: int in 3:
		var offer := MapOffer.new()
		offer.biome = (first + count) % Biome.Kind.size() as Biome.Kind
		while offer.dangers.size() < count:
			var danger := rng.randi() % Danger.size() as Danger
			if not offer.dangers.has(danger):
				offer.dangers.append(danger)
		while offer.prizes.size() < count:
			var prize := rng.randi() % Prize.size() as Prize
			if not offer.prizes.has(prize):
				offer.prizes.append(prize)
		offers.append(offer)
	# Three different ones, rolled last so the maps themselves stay as they were on a seed.
	var rewards: Array[int] = []
	for kind: int in range(1, Reward.size()):
		rewards.insert(rng.randi() % (rewards.size() + 1), kind)
	for i: int in offers.size():
		offers[i].reward = rewards[i] as Reward
	return offers


## A door's prize in words. With every socket cut, a socket or an awl would be a promise of nothing:
## the door says what it will really give then.
static func reward_words(prize: Reward, sockets_full := false) -> String:
	if sockets_full and prize == Reward.FORGE:
		return "%d embers" % REWARD_ORBS
	if sockets_full and prize == Reward.ORBS:
		return "%d embers" % (REWARD_ORBS + 1)
	return REWARDS[prize]


func title() -> String:
	return "Omen" if omen else "Merchant" if shop else "Treasure room" if trove else "Rest site" if site else "%s %s" % [MOODS[dangers.size()], Biome.of(biome).noun]


func color() -> Color:
	return OMEN_COLOR if omen else SHOP_COLOR if shop else TROVE_COLOR if trove else SITE_COLOR if site else COLORS[dangers.size()]


## `amount` when the map has this danger, else 1. An oath of the same kind counts once more.
func times(danger: Danger, amount: float) -> float:
	return (amount if dangers.has(danger) else 1.0) * (amount if sworn.has(danger) else 1.0)


## What lies where the boss fell, for clearing the room. A socket is not loot: Main gives it.
func reward_loot(rng: RandomNumberGenerator, owned: Array[StringName], depth: int) -> Array[Loot]:
	var drops: Array[Loot] = []
	match reward:
		Reward.RUNES:
			var missing := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return not owned.has(rune.id))
			for i: int in REWARD_RUNES:
				var pool: Array[Rune] = RuneLibrary.pool() if missing.is_empty() else missing
				var rune := pool[rng.randi() % pool.size()]
				missing.erase(rune)
				drops.append(Loot.of_rune(rune))
		Reward.ARTIFACTS:
			# Not on the ground: an artifact is only ever taken from a pick (promised_artifacts).
			pass
		Reward.GOLD:
			drops.append(Loot.of_gold(REWARD_GOLD + REWARD_GOLD_GROWTH * (depth - 1)))
		Reward.ORBS:
			for i: int in REWARD_ORBS:
				drops.append(Loot.of(Loot.Kind.EMBER))
			# With every socket cut an awl is dead weight: a fifth ember lies there instead.
			drops.append(Loot.of(Loot.Kind.EMBER if Loot.sockets_full else Loot.Kind.AWL))
	return drops


## The promised artifacts of such a room: they take the place of two of the three in the boss's hoard.
func promised_artifacts(rng: RandomNumberGenerator, depth: int) -> Array[Loot]:
	var pieces: Array[Loot] = []
	for i: int in ELITE_ARTIFACTS if elite else REWARD_ARTIFACTS if reward == Reward.ARTIFACTS else 0:
		pieces.append(Loot.of_artifact(Artifacts.roll(rng)))
	return pieces


## What the boss drops on top of his own loot.
func boss_loot(rng: RandomNumberGenerator) -> Array[Loot]:
	var drops: Array[Loot] = []
	if prizes.has(Prize.RUNES):
		var runes := RuneLibrary.pool()
		for i: int in EXTRA_RUNES:
			drops.append(Loot.of_rune(runes[rng.randi() % runes.size()]))
	return drops
