class_name Oaths
extends RefCounted
## Hardships he may swear at the map table before a hunt begins. Each lies on every map of that hunt,
## on top of whatever the doors hold, and pays renown if the hunt is won. Nothing is lost by breaking one but the hunt.

## [name, the danger it lays on every map, renown for keeping it]
const ALL: Array[Array] = [
	["Oath of Iron", MapOffer.Danger.TOUGH, 2],
	["Oath of Haste", MapOffer.Danger.HASTE, 2],
	["Oath of Wrath", MapOffer.Danger.WRATH, 3],
]


static func name_of(oath: int) -> String:
	return ALL[oath][0]


static func danger_of(oath: int) -> MapOffer.Danger:
	return ALL[oath][1]


static func renown_of(oath: int) -> int:
	return ALL[oath][2]


## What the button for it says, sworn or not.
static func line(oath: int, sworn: bool) -> String:
	# The last word of its name: the button is no wider than a card.
	return "%s: %s  +%d renown" % ["Sworn" if sworn else name_of(oath).get_slice(" ", 2), MapOffer.DANGERS[danger_of(oath)], renown_of(oath)]


## "Iron, Haste": the sworn ones by the last word of their names, in the order of ALL.
static func names(sworn: Array[int]) -> String:
	var said: Array[String] = []
	for oath: int in ALL.size():
		if sworn.has(oath):
			said.append(name_of(oath).get_slice(" ", 2))
	return ", ".join(said)


## The dangers these oaths lay on a map.
static func dangers(sworn: Array[int]) -> Array[MapOffer.Danger]:
	var laid: Array[MapOffer.Danger] = []
	for oath: int in sworn:
		laid.append(danger_of(oath))
	return laid


static func renown(sworn: Array[int]) -> int:
	var sum := 0
	for oath: int in sworn:
		sum += renown_of(oath)
	return sum
