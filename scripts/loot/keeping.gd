class_name Keeping
extends RefCounted
## How a card was kept, whatever it shows: badly, plainly, or so well that it lies in a case with its grade. A rise,
## a side weapon, a rune and an artifact each come in all three, and what a card gives follows it: one kept badly
## gives the low end of what its kind gives, a plain one the middle, a cased one the top.
##
## Kept as a number: plain is 0, so what was saved or counted before cards had a keeping is plain.

const PLAIN := 0
const WORN := 1
const MINT := 2
## The word for each on a card, and how many times a plain one it is worth.
const WORDS: Array[String] = ["", "Worn", "Mint"]
const TIMES: Array[float] = [1.0, 0.75, 1.25]
## How often a card comes worn, and cased. The rest are plain. Luck (the "find" of artifacts) makes a case likelier.
const CHANCE_WORN := 0.25
const CHANCE_MINT := 0.1


## One of the dead is kept too: a worn one is as his kind was before, a plain one and a mint one are harder to kill,
## hit harder and leave more experience. By keeping: how many times the health, the damage and the experience of a
## worn one. And how often one rises plain, and mint.
const DEAD_HEALTH: Array[float] = [1.5, 1.0, 2.25]
const DEAD_DAMAGE: Array[float] = [1.25, 1.0, 1.5]
const DEAD_PAYS: Array[float] = [2.0, 1.0, 4.0]
const DEAD_PLAIN := 0.15
const DEAD_MINT := 0.04


## How rare a card is, beside how it was kept: common 0, rare 1, epic 2, legendary 3. A rune, an artifact and a side
## weapon come in all four, and give this many times what a common one gives. A rise has its own numbers (Growth).
const LEGENDARY := 3
const RARE_WORDS: Array[String] = ["", "Rare", "Epic", "Legendary"]
const RARE_TIMES: Array[float] = [1.0, 1.15, 1.3, 1.5]
## How often a card comes rare, epic and legendary. The rest are common. Luck makes all three likelier.
const RARE_CHANCE: Array[float] = [0.0, 0.25, 0.11, 0.04]
## One of the dead is rare too: by rarity, how many times the health, the damage and the experience of a common
## one, and how often one rises so. A legendary one leaves a soul.
const DEAD_RARE_HEALTH: Array[float] = [1.0, 1.3, 1.6, 2.0]
const DEAD_RARE_DAMAGE: Array[float] = [1.0, 1.1, 1.2, 1.35]
const DEAD_RARE_PAYS: Array[float] = [1.0, 1.5, 2.0, 3.0]
const DEAD_RARE_CHANCE: Array[float] = [0.0, 0.08, 0.03, 0.01]


## A card whose worn and plain keepings he has both paid to keep out comes legendary this often instead: what he
## gains comes off the common ones.
const REFINED_LEGENDARY := 0.1


## Whether both worse keepings of a card are kept out of the hunt under way.
static func is_refined(key: String) -> bool:
	var out: Array = _kept_out.get(key, [])
	return out.has(WORN) and out.has(PLAIN)


## How often this card comes legendary, where `usual` is how often any card does.
static func legendary_chance(key: String, usual: float) -> float:
	return maxf(usual, REFINED_LEGENDARY) if is_refined(key) else usual


## Which rarity a die between 0 and 1 falls on: the rarest first.
static func rare_of(die: float, chances: Array[float], luck := 1.0) -> int:
	var below := 0.0
	for step: int in range(chances.size() - 1, 0, -1):
		below += chances[step] * luck
		if die < below:
			return step
	return 0


## One roll of how rare a card is.
static func roll_rare(rng: RandomNumberGenerator, luck := 1.0, key := "") -> int:
	var chances := RARE_CHANCE.duplicate()
	chances[LEGENDARY] = legendary_chance(key, chances[LEGENDARY])
	return rare_of(rng.randf(), chances, luck)


## One roll of how rare one of the dead rises.
static func roll_dead_rare() -> int:
	return rare_of(randf(), DEAD_RARE_CHANCE)


static func rare_times(rare: int) -> float:
	return RARE_TIMES[clampi(rare, 0, RARE_TIMES.size() - 1)]


## How many plain common cards a card kept so and so rare is worth.
static func card_times(kept: int, rare: int) -> float:
	return times(kept) * rare_times(rare)


## The words for both: "Legendary", "Worn", "Legendary worn". None for a plain common one.
static func label(kept: int, rare: int) -> String:
	var rarity := RARE_WORDS[clampi(rare, 0, RARE_WORDS.size() - 1)]
	return word(kept) if rarity == "" else rarity if word(kept) == "" else "%s %s" % [rarity, word(kept).to_lower()]


## `words` with how it was kept and how rare it is before them: "Mint legendary artifact".
static func sort(kept: int, rare: int, words: String) -> String:
	var rarity := RARE_WORDS[clampi(rare, 0, RARE_WORDS.size() - 1)]
	return named(kept, words if rarity == "" else rarity if words == "" else "%s %s" % [rarity, words[0].to_lower() + words.substr(1)])


## One roll of how one of the dead rises.
static func roll_dead() -> int:
	var die := randf()
	return MINT if die < DEAD_MINT else PLAIN if die < DEAD_MINT + DEAD_PLAIN else WORN


## The best keeping each card can come in on the hunt under way, by Saga's keys: one step above the best he
## had held of it when the hunt began (`limit`). A card not here comes worn at best. Null where nothing limits it.
static var _reach: Variant = null
## How rare one of the dead can rise on the hunt under way, by Saga's keys. One not here rises common.
static var _rare_reach: Dictionary = {}


## A rolled rarity of one of the dead, brought down to what his kind can be on this hunt.
static func within_rare(key: String, rare: int) -> int:
	return mini(rare, int(_rare_reach.get(key, 0)))


## The keepings of each card he has paid to keep out of his hunts, by the same keys (Saga.barred).
static var _kept_out: Dictionary = {}


## Sets what a hunt can turn up from what his collection holds: `best` is Saga.best as the hunt begins. A card
## he has never held can only come worn, a worn one plain at best, a plain one mint. So one hunt raises a card one
## step. A rune he knows he bought, and a bought card is a worn one.
static func limit(best: Dictionary, known: Array[StringName], barred := {}, rarest := {}) -> void:
	_kept_out = barred.duplicate(true)
	# One of the dead rises no rarer than one step above the rarest of his kind ever slain.
	_rare_reach = {}
	for key: String in best:
		_rare_reach[key] = mini(LEGENDARY, int(rarest.get(key, 0)) + 1)
	var most := {}
	for id: StringName in known:
		most[Saga.BEST_RUNE + id] = PLAIN
	for key: String in best:
		most[key] = above(best[key])
	_reach = most


## No hunt sets what can turn up: everything can, as in a scripted run.
static func lift() -> void:
	_kept_out = {}
	_rare_reach = {}
	_reach = null


static func is_limited() -> bool:
	return _reach != null


## The keeping one step better: worn, plain, mint.
static func above(kept: int) -> int:
	return PLAIN if kept == WORN else MINT


## A rolled keeping, brought down to what this card can come in on this hunt.
static func within(key: String, kept: int) -> int:
	if _reach == null:
		return kept
	var most: int = _reach.get(key, WORN)
	var comes := kept if worth(kept) <= worth(most) else most
	# One he has paid to keep out comes as the worst he has left in instead. They go out in order, the worst
	# first, so that is the next better one. The best he has held is never kept out, so there is always one.
	var out: Array = _kept_out.get(key, [])
	if out.has(comes):
		for left: int in [WORN, PLAIN, MINT]:
			if not out.has(left) and worth(left) <= worth(most):
				return left
	return comes


## How good a keeping is, to compare two: worn under plain under mint.
static func worth(kept: int) -> int:
	return [1, 0, 2][clampi(kept, 0, 2)]


static func times(kept: int) -> float:
	return TIMES[clampi(kept, 0, TIMES.size() - 1)]


static func word(kept: int) -> String:
	return WORDS[clampi(kept, 0, WORDS.size() - 1)]


## One roll of how a card was kept.
static func roll(rng: RandomNumberGenerator, luck := 1.0) -> int:
	var die := rng.randf()
	if die < CHANCE_MINT * luck:
		return MINT
	return WORN if die > 1.0 - CHANCE_WORN else PLAIN


## `words` with the word for how it was kept before them: "Worn Rare". Plain adds nothing.
static func named(kept: int, words: String) -> String:
	return words if word(kept) == "" else word(kept) if words == "" else "%s %s" % [word(kept), words[0].to_lower() + words.substr(1)]
