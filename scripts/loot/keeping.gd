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


## How a card kept so is drawn.
static func look(kept: int) -> DealtCard.Kept:
	return DealtCard.Kept.CASED if kept == MINT else DealtCard.Kept.BADLY if kept == WORN else DealtCard.Kept.PLAINLY


## `words` with the word for how it was kept before them: "Worn Rare". Plain adds nothing.
static func named(kept: int, words: String) -> String:
	return words if word(kept) == "" else word(kept) if words == "" else "%s %s" % [word(kept), words[0].to_lower() + words.substr(1)]
