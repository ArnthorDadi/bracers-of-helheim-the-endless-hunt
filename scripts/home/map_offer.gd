class_name MapOffer
extends RefCounted
## A map to choose at the table: what makes it harder, and what it pays for that.

enum Danger { SWARM, GRAVES, TOUGH, HASTE, WRATH }
enum Prize { FORTUNE, HOARD, RUNES, SMITH }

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
	"Twice the odds of rare and mythic gear",
	"3 more chests",
	"The boss drops 3 more runes",
	"The boss drops 5 embers and 5 threads"]
const LARGER := 1.4
const TOUGHER := 1.4
const FASTER := 1.2
const WRATH := 1.6
const EXTRA_CHESTS := 3
const EXTRA_RUNES := 3
const EXTRA_ORBS := 5

var dangers: Array[Danger] = []
var prizes: Array[Prize] = []
var biome := Biome.Kind.BARROW


## One plain map, one with a danger, and one with two. Each danger brings a prize.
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
	return offers


func title() -> String:
	return "%s %s" % [MOODS[dangers.size()], Biome.of(biome).noun]


func color() -> Color:
	return COLORS[dangers.size()]


## `amount` when the map has this danger, else 1.
func times(danger: Danger, amount: float) -> float:
	return amount if dangers.has(danger) else 1.0


## What the boss drops on top of his own loot.
func boss_loot(rng: RandomNumberGenerator) -> Array[Loot]:
	var drops: Array[Loot] = []
	if prizes.has(Prize.RUNES):
		var runes := RuneLibrary.all()
		for i: int in EXTRA_RUNES:
			drops.append(Loot.of_rune(runes[rng.randi() % runes.size()]))
	if prizes.has(Prize.SMITH):
		for i: int in EXTRA_ORBS:
			drops.append(Loot.of(Loot.Kind.EMBER))
			drops.append(Loot.of(Loot.Kind.THREAD))
	return drops
