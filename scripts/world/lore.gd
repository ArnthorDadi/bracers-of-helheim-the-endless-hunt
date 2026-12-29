class_name Lore
extends RefCounted
## Who the dead of each place are. The barrow keeps its draugr; the forge and the ice have thralls of their own realms.

## What a plain dead man is called there. The other kinds are named after him: "Eldthrall Archer", "Bloated Hrimthrall".
const FOLK := {
	Biome.Kind.BARROW: "Draugr",
	Biome.Kind.ICE: "Hrimthrall",
	Biome.Kind.FORGE: "Eldthrall",
}
## Wolves are the same brood wherever they run.
const WOLF := "Fenris Whelp"
## Said once a hunt, the first time he sets foot in a place: its realm, and whose dead these are.
const LINES := {
	Biome.Kind.BARROW: ["Midgard's barrows", "Oath-breakers lie here, and the mound gives them no rest."],
	Biome.Kind.ICE: ["Niflheim's edge", "The cold of the first world keeps these thralls on their feet."],
	Biome.Kind.FORGE: ["Muspelheim's edge", "Thralls of Muspel's sons. Surtr's fire still burns in them."],
}

## What a place says when the way into it opens, by Realm: the first as the hunt begins, each of the others over the body
## of the one who kept its door.
const PLACES_SAY: Array[String] = [
	"Cold keeps what it is given. No one has asked for you back.",
	"So the hound is quiet. Come in from the cold. We burn all night.",
	"She burned three times, and still you came. Your grave is dug here.",
	"Past this one there is wind, and grass, and morning.",
]

## Why the gods give to a dead man: said over the first gift of a hunt.
const WHY_GODS := "The dead who rise threaten the gods too. So they arm the one who hunts them."
## Why Hel bargains: said over her card.
const WHY_HEL := "Each soul spent at Mimir's well is one Hel loses, so she buys you back."


static func folk(kind: Biome.Kind) -> String:
	return FOLK[kind]


## "a" or "an" before a name.
static func a(name: String) -> String:
	return ("an " if name[0] in "AEIOU" else "a ") + name
