class_name Realm
extends RefCounted
## The hunt goes through three places, three stages in each, and out at the top. It begins at the bottom of Hel and climbs:
## the ice, the fire, the barrows under Midgard. One boss owns each place and is the prey there: he waits on its last stage.
## The end boss stands past them, alone at the way out.

const STAGES := 3
const COUNT := 3
## What of() says of the end boss's stage.
const WAY_OUT := 3
const BIOMES: Array[Biome.Kind] = [Biome.Kind.ICE, Biome.Kind.FORGE, Biome.Kind.BARROW]
## Who of Level.BOSSES waits on each stage before the last. Each place has all three, its own prey last.
const BOSSES: Array[int] = [0, 1, 2, 0, 2, 1, 1, 2, 0]
const WAY_OUT_NAME := "The way out"
## The colour each is known by on the map.
const COLORS: Array[Color] = [Color(0.5, 0.82, 1.0), Color(1.0, 0.55, 0.25), Color(0.68, 0.86, 0.5), Color(1.0, 0.88, 0.6)]


## The place a stage lies in, from the first. WAY_OUT for the last stage and below it.
static func of(stage: int) -> int:
	return mini((maxi(stage, 1) - 1) / STAGES, WAY_OUT)


static func first_stage(place: int) -> int:
	return place * STAGES + 1


## The prey of a place, counted through Level.BOSSES. At the way out it is whoever the hunt's map names.
static func prey(place: int) -> int:
	return BOSSES[place * STAGES + STAGES - 1]


static func title(place: int) -> String:
	return WAY_OUT_NAME if place >= WAY_OUT else Lore.LINES[BIOMES[place]][0]


## How many stages lie between a hunter before `stage` and the way out.
static func stages_left(stage: int) -> int:
	return maxi(0, Run.LENGTH - stage)
