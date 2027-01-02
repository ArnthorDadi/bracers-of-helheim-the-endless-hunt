class_name SpearRune
## The one main rune that is a weapon in his hand and no cast: what the rules must know of it. How it is wielded is
## Spear's.

const ID := &"hrim"
const THROW_KEY := &"skill_2"
## As a side weapon it is only thrown, at one enemy: heavier and more seldom than a thrust.
const SIDE_DAMAGE := 2.0
const SIDE_WAIT := 2.625


## Whether this is the skill he wields in this way.
static func wields(rune: Rune) -> bool:
	return rune.id == ID


## What a change made for thrown things does for this spear, as a sentence to put after its own words. "" for none.
static func note(mods: Array[StatMod]) -> String:
	if RuneLibrary.main != ID:
		return ""
	for mod: StatMod in mods:
		if mod.value <= 0.0:
			continue
		match mod.stat:
			&"chains": return " Your spear: thrusts leap."
			&"returns": return " Your spear: thrusts hit twice."
			&"projectiles": return " Your spear: more points."
	return ""
