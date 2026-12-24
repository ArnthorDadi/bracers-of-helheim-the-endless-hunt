class_name Orb
extends RefCounted
## A stack of crafting items. Used on a bracer, one is spent each time.

enum Kind { THREAD, EMBER, AWL }

const TITLES: Array[String] = ["Norn's Thread", "Dwarven Ember", "Sindri's Awl"]
const SHORTS: Array[String] = ["New links", "New bonuses", "New sockets"]
## As counted: "3 threads".
const PLURALS: Array[String] = ["threads", "embers", "awls"]
const TEXTS: Array[String] = [
	"Rerolls which sockets of a bracer are linked.",
	"Rerolls the bonuses of a magic or rare bracer, or what a piece of armor gives within its grade.",
	"Rerolls how many sockets a bracer has: two to five, never as many as it had. Runes that lose their socket are destroyed, never the one you cast."]
const COLORS: Array[Color] = [Color(0.75, 0.6, 1.0), Color(1.0, 0.6, 0.25), Color(0.55, 0.85, 1.0)]
## Pictures in RuneArt.
const PICTURES: Array[StringName] = [&"thread", &"coal", &"awl"]

var kind: Kind
var count := 1


static func create(p_kind: Kind, p_count := 1) -> Orb:
	var orb := Orb.new()
	orb.kind = p_kind
	orb.count = p_count
	return orb


func title() -> String:
	return TITLES[kind]


func color() -> Color:
	return COLORS[kind]


func texture() -> ImageTexture:
	return RuneArt.picture(PICTURES[kind], color())


## Why it can't be used on this, or "" when it can.
func problem(gear: Gear) -> String:
	if gear is Armor:
		return "" if kind == Kind.EMBER else "Armor has no sockets to link." if kind == Kind.THREAD else "Armor has no sockets."
	if kind == Kind.AWL:
		return "Mythic sockets never change." if gear.rarity == Gear.Rarity.MYTHIC else ""
	if kind == Kind.THREAD and (gear as Bracer).socket_count <= 2:
		return "Two sockets can only be linked one way."
	if kind == Kind.EMBER and gear.rarity == Gear.Rarity.NORMAL:
		return "It has no bonuses to reroll."
	if kind == Kind.EMBER and gear.rarity == Gear.Rarity.MYTHIC:
		return "Mythic bonuses never change."
	return ""
