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


## The first number in `words`, taken `count` times, with its sign and percent: "+6 max health" three times is "+18".
## For what is held several times and adds up. "" when the words hold no number.
static func times(words: String, count: int) -> String:
	var found := RegEx.create_from_string("(\\+?)(\\d+(?:\\.\\d+)?)(%?)").search(words)
	if found == null:
		return ""
	var sum := found.get_string(2).to_float() * count
	return found.get_string(1) + (("%.2f" % sum).rstrip("0").rstrip(".") if found.get_string(2).contains(".") else str(roundi(sum))) + found.get_string(3)


## Text for item tooltips, such as "24% increased ice damage".
func describe() -> String:
	var percent := "%d%%" % roundi(absf(value) * 100.0)
	match stat:
		&"projectiles":
			return "+%d projectiles" % int(value)
		&"chains":
			return "+%d projectile jumps" % int(value)
		&"max_health":
			return "%+d max health" % int(value)
		&"crit_chance":
			return "%s chance of a critical hit" % percent
		&"life_on_kill":
			return "%d health per kill" % int(value)
		&"added_fire":
			return "Adds %s of damage as fire" % percent
		&"added_ice":
			return "Adds %s of damage as ice" % percent
		&"added_lightning":
			return "Adds %s of damage as lightning" % percent
		&"explode":
			return "Slain enemies explode for %s of their max health" % percent
		&"regen":
			return "%.1f health a second" % value
		&"warn":
			return "Shows ambushes on the map"
		&"dodges":
			return "+%d %s" % [int(value), "dodge" if value == 1.0 else "dodges"]
		&"fire_trail":
			return "Dodging leaves fire that burns for %s of your skill damage" % percent
	var word := "increased" if value >= 0.0 else "reduced"
	if kind == Kind.MORE:
		word = "more" if value >= 0.0 else "less"
	var names := {&"speed": "attack speed", &"move_speed": "movement speed", &"find": "better loot", &"damage_taken": "damage taken",
		&"blood": "healing from blood", &"drop_chance": "loot from draugr", &"pickup": "pickup range", &"sight": "map sight",
		&"dodge_recharge": "dodge recharge", &"dodge_length": "dodge length"}
	var label: String = names.get(stat, String(stat))
	return "%s %s %s%s" % [percent, word, "" if tag == &"" else String(tag) + " ", label]


## A word or two for a small tile. Only for bonuses that armor has.
func brief() -> String:
	var percent := "%+d%%" % roundi(value * 100.0)
	match stat:
		&"max_health":
			return "%+d health" % int(value)
		&"crit_chance":
			return "%s crit" % percent
		&"life_on_kill":
			return "+%d per kill" % int(value)
		&"regen":
			return "+%.1f a second" % value
		&"warn":
			return "Sees graves"
		&"dodges":
			return "+%d %s" % [int(value), "dodge" if value == 1.0 else "dodges"]
		&"fire_trail":
			return "Fire trail"
	return "%s %s" % [percent, {&"find": "rarity", &"drop_chance": "loot", &"pickup": "reach", &"sight": "sight", &"damage_taken": "hurt",
		&"blood": "blood", &"move_speed": "speed", &"dodge_recharge": "refill", &"dodge_length": "dodge"}.get(stat, "")]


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
