class_name Oaths
extends RefCounted
## Hardships he may swear on the hunt's map before a hunt begins. Each lies on every map of that hunt,
## on top of whatever the doors hold, and pays renown if the hunt is won. Nothing is lost by breaking one but the hunt.

## The oaths that are no danger of a door: they change how he must fight, not how long.
const FURY := 3
const BLOOD := 4
## Healing under the Oath of Blood.
const BLOOD_HEALING := 0.5
const NO_DANGER := -1

## [name, the danger it lays on every map or NO_DANGER, renown for keeping it, what it does in few words, and in full]
const ALL: Array[Array] = [
	["Oath of Iron", MapOffer.Danger.TOUGH, 2, "Draugr +40% health", "Draugr have 40% more health on every map."],
	["Oath of Haste", MapOffer.Danger.HASTE, 2, "Draugr 20% faster", "Draugr are 20% faster on every map."],
	["Oath of Wrath", MapOffer.Danger.WRATH, 3, "Boss +60% health", "Every boss has 60% more health."],
	["Oath of Fury", NO_DANGER, 3, "Bosses rage at once", "Every boss rages from the first blow: 30% faster, the whole fight."],
	["Oath of Blood", NO_DANGER, 3, "Healing is halved", "All healing is halved: wounds stay with him."],
]


static func name_of(oath: int) -> String:
	return ALL[oath][0]


static func danger_of(oath: int) -> int:
	return ALL[oath][1]


static func word_of(oath: int) -> String:
	return name_of(oath).get_slice(" ", 2)


static func renown_of(oath: int) -> int:
	return ALL[oath][2]


## What the button for it says, sworn or not.
static func line(oath: int, sworn: bool) -> String:
	# Five share the width of three cards, so each is short.
	if sworn:
		return "Sworn: %s  +%d renown" % [word_of(oath), renown_of(oath)]
	return "%s +%d: %s" % [word_of(oath), renown_of(oath), ALL[oath][3]]


## What it does, in full, for the line under the doors.
static func told(oath: int) -> String:
	return "%s. %s +%d renown if the hunt is won." % [name_of(oath), ALL[oath][4], renown_of(oath)]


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
		if danger_of(oath) != NO_DANGER:
			laid.append(danger_of(oath) as MapOffer.Danger)
	return laid


static func renown(sworn: Array[int]) -> int:
	var sum := 0
	for oath: int in sworn:
		sum += renown_of(oath)
	return sum
