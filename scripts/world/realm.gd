class_name Realm
extends RefCounted
## The places a run goes through, over and over until the way out: the ice, the fire, the barrows under Midgard.

const BIOMES: Array[Biome.Kind] = [Biome.Kind.ICE, Biome.Kind.FORGE, Biome.Kind.BARROW]
## What comes after them all, among their pictures.
const WAY_OUT := 3
const WAY_OUT_NAME := "The way out"
## The colour each is known by.
const COLORS: Array[Color] = [Color(0.5, 0.82, 1.0), Color(1.0, 0.55, 0.25), Color(0.68, 0.86, 0.5), Color(1.0, 0.88, 0.6)]


static func title(place: int) -> String:
	return WAY_OUT_NAME if place >= WAY_OUT else Lore.LINES[BIOMES[place]][0]
