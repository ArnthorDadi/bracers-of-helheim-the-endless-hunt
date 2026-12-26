class_name Orb
extends RefCounted
## A stack of crafting items. Used on a bracer, one is spent each time.

enum Kind { THREAD, EMBER, AWL }
## The orbs there are. The thread is kept in the list above only for the numbers older saves hold:
## the awl links the sockets it gives, so nothing is left for a thread to do.
const USED: Array[Kind] = [Kind.EMBER, Kind.AWL]

const TITLES: Array[String] = ["Norn's Thread", "Dwarven Ember", "Sindri's Awl"]
const SHORTS: Array[String] = ["More links", "New bonuses", "One more socket"]
## As counted: "3 threads".
const PLURALS: Array[String] = ["threads", "embers", "awls"]
const TEXTS: Array[String] = [
	"Links more sockets of a bracer: at least one more, counted from the first.",
	"Gives your bracer three new bonuses, rolled within its grade. Its name and grade stay.",
	"Cuts one more socket in a bracer, linked to the rest: up to five in all."]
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
	if kind == Kind.AWL:
		if gear.rarity == Gear.Rarity.MYTHIC:
			return "Mythic sockets never change."
		if (gear as Bracer).is_asleep():
			return "It sleeps: the first boss to fall wakes it."
		return "It has every socket." if (gear as Bracer).socket_count >= Bracer.MAX_SOCKETS else ""
	if kind == Kind.THREAD:
		return "Every socket is linked."
	if kind == Kind.EMBER and (gear as Bracer).is_asleep():
		return "It sleeps: it has no bonuses to reroll yet."
	if kind == Kind.EMBER and gear.rarity == Gear.Rarity.NORMAL:
		return "It has no bonuses to reroll."
	if kind == Kind.EMBER and gear.rarity == Gear.Rarity.MYTHIC:
		return "Mythic bonuses never change."
	return ""
