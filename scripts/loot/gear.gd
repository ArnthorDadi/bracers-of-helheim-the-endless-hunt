class_name Gear
extends RefCounted
## Something he can wear, with a rarity and bonuses.

enum Rarity { NORMAL, MAGIC, RARE, MYTHIC }

const COLORS: Array[Color] = [Color("c8ccd4"), Color("7d9bff"), Color("ffe066"), Color("ff8a3c")]

var title := ""
var rarity := Rarity.NORMAL
var mods: Array[StatMod] = []
## Never broken down while this is on.
var locked := false


func color() -> Color:
	return COLORS[rarity]
