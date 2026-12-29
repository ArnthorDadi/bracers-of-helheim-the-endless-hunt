class_name RunTally
extends RefCounted
## What is counted over a whole bare run, for the page that ends it. Plain numbers: health taken, not shares of it.

## What no weapon of his did: spikes, lava, a thorn's own bite.
const NO_HAND := &""

var kills := 0
## What the bosses he felled have paid him.
var souls := 0
var renown := 0
## Seconds of fighting.
var seconds := 0.0
## The rune of a weapon -> the health it took from the dead.
var dealt: Dictionary[StringName, float] = {}
## Who hurt him -> the health they took.
var hurt: Dictionary[String, float] = {}


func deal(hand: StringName, amount: float) -> void:
	dealt[hand] = dealt.get(hand, 0.0) + amount


func suffer(whose: String, amount: float) -> void:
	if whose != "":
		hurt[whose] = hurt.get(whose, 0.0) + amount


## The names in one of the two, the most first, and no more than `most` of them.
static func ranked(counted: Dictionary, most: int) -> Array:
	var names := counted.keys().filter(func(id: Variant) -> bool: return counted[id] >= 0.5)
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return counted[a] > counted[b])
	return names.slice(0, most)


## "a Draugr" stands in a sentence; in a list he is "Draugr".
static func plain_name(spoken: String) -> String:
	for article: String in ["a ", "an ", "the "]:
		if spoken.begins_with(article):
			spoken = spoken.substr(article.length())
			break
	return spoken.left(1).to_upper() + spoken.substr(1)


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
