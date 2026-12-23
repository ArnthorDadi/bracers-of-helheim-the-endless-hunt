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


static func make(p_stat: StringName, p_kind: Kind, p_value: float, p_tag: StringName = &"") -> StatMod:
	var mod := StatMod.new()
	mod.stat = p_stat
	mod.kind = p_kind
	mod.value = p_value
	mod.tag = p_tag
	return mod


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
