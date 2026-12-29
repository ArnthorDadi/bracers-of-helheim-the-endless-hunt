class_name StatMod
extends Resource
## One stat change. Runes, gear and enemies all use this same type.
##
## total = (base + sum of flat) * (1 + sum of increased) * product of (1 + more)

enum Kind { FLAT, INCREASED, MORE }

@export var stat: StringName
@export var kind: Kind
@export var value: float
## Only applies to skills with this tag. Empty applies to every skill.
@export var tag: StringName
## What gave it, where a skill must know: &"artifact" for an artifact's. Empty for the rest.
var source: StringName


static func make(p_stat: StringName, p_kind: Kind, p_value: float, p_tag: StringName = &"") -> StatMod:
	var mod := StatMod.new()
	mod.stat = p_stat
	mod.kind = p_kind
	mod.value = p_value
	mod.tag = p_tag
	return mod


## The first number in `words`, taken `count` times, with its sign and percent: "+6 max health" three times is "+18".
## For what is held several times and adds up. "" when the words hold no number.
static func times(words: String, count: float) -> String:
	var found := RegEx.create_from_string("(\\+?)(\\d+(?:\\.\\d+)?)(%?)").search(words)
	if found == null:
		return ""
	var sum := found.get_string(2).to_float() * count
	# A whole number stays whole; half a point, which a rarer rise can give, is not rounded away.
	var whole := not found.get_string(2).contains(".") and is_equal_approx(sum, roundf(sum))
	return found.get_string(1) + (str(roundi(sum)) if whole else ("%.2f" % sum).rstrip("0").rstrip(".")) + found.get_string(3)


## The same words with their number made `count` times as large: "+4% damage" twice is "+8% damage".
static func scaled(words: String, count: float) -> String:
	var found := RegEx.create_from_string("(\\+?)(\\d+(?:\\.\\d+)?)(%?)").search(words)
	return words if found == null else words.substr(0, found.get_start()) + times(words, count) + words.substr(found.get_end())


static func total(base: float, p_stat: StringName, mods: Array[StatMod], tags: Array[StringName]) -> float:
	var flat := 0.0
	var increased := 0.0
	var more := 1.0
	for mod: StatMod in mods:
		if mod.stat != p_stat or (mod.tag != &"" and not tags.has(mod.tag)):
			continue
		match mod.kind:
			Kind.FLAT:
				flat += mod.value
			Kind.INCREASED:
				increased += mod.value
			Kind.MORE:
				more *= 1.0 + mod.value
	return (base + flat) * maxf(0.0, 1.0 + increased) * more
