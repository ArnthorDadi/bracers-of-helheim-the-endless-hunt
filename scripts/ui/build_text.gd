class_name BuildText
extends RefCounted
## Words for the hover card: what a rune, link or bracer does in the build the player has now.

const BETTER := "8cf08c"
const WORSE := "ff8a73"
const QUIET := "9fb0c4"
const KEYS: Array[String] = ["Left click", "Right click", "Q", "E"]
const RARITIES: Array[String] = ["Normal", "Magic", "Rare", "Mythic"]
const NEEDS := {&"projectile": "a skill that throws", &"area": "a skill that hits an area"}


static func rune(rune_: Rune, socket: int, bracer: Bracer) -> String:
	var lines: PackedStringArray = [
		quiet("%s, level %d" % ["Skill" if rune_.is_skill() else "Support for linked skills", rune_.level]),
		rune_.description, ""]
	if rune_.is_skill():
		lines.append_array(_skill(rune_, socket, bracer))
	else:
		lines.append_array(_support(rune_, socket, bracer))
	lines.append(quiet("\nClick to take it out" if socket >= 0 else "\nClick or drag to put it in"))
	return "\n".join(lines)


static func link(link_: Vector2i, bracer: Bracer) -> String:
	var lines: PackedStringArray = []
	for flow: Array in bracer.flows():
		if flow[0] == link_:
			lines.append("%s helps %s" % [_name(bracer.sockets[flow[1]]), _name(bracer.sockets[flow[2]])])
	if lines.is_empty():
		lines.append("Does nothing now.")
		lines.append(quiet("A link lets support runes help skill runes. They also reach through other linked sockets."))
	return "\n".join(lines)


## `next` is the bracer as it would be with the player's runes in it.
static func bracer(next: Bracer, worn: Bracer, lost: int) -> String:
	var lines: PackedStringArray = [quiet("%s bracer, %d sockets" % [RARITIES[next.rarity], next.socket_count])]
	for mod: StatMod in next.mods:
		lines.append(mod.describe())
	if next.mods.is_empty():
		lines.append("No bonuses")
	lines.append("")
	lines.append(change("Attack power", roundi(worn.power()), roundi(next.power())))
	if lost > 0:
		lines.append(colored("%d of your runes won't fit" % lost, WORSE))
	lines.append(quiet("\nYou wear: %s" % worn.title))
	for mod: StatMod in worn.mods:
		lines.append(quiet(mod.describe()))
	lines.append(quiet("\nLeft click to wear, right click to salvage"))
	return "\n".join(lines)


## What differs between two versions of a skill, one line each.
static func changes(before: SkillSpec, after: SkillSpec) -> PackedStringArray:
	var lines: PackedStringArray = []
	for one: Array in [["Damage", roundi(before.hit_damage()), roundi(after.hit_damage())],
			["Thrown at once", before.projectiles, after.projectiles], ["Jumps", before.chains, after.chains],
			["Radius", roundi(before.radius) if _hits_area(before) else 0, roundi(after.radius) if _hits_area(after) else 0]]:
		if one[1] != one[2]:
			lines.append(change(one[0], one[1], one[2]))
	if not is_equal_approx(before.cooldown, after.cooldown):
		lines.append(change("Uses a second", snappedf(1.0 / before.cooldown, 0.1), snappedf(1.0 / after.cooldown, 0.1)))
	return lines


static func change(label: String, before: Variant, after: Variant) -> String:
	if before == after:
		return "%s: %s, the same as now" % [label, before]
	return "%s: %s to %s" % [label, before, colored(str(after), BETTER if after > before else WORSE)]


## Why a support in the bracer helps nothing, or "" when it does help.
static func problem(socket: int, bracer_: Bracer) -> String:
	if bracer_.flows().any(func(flow: Array) -> bool: return flow[1] == socket):
		return ""
	var linked_skill := bracer_.group_of(socket).any(func(other: int) -> bool: return bracer_.sockets[other] != null and bracer_.sockets[other].is_skill())
	return "Wrong skill" if linked_skill else "Not linked"


static func quiet(text: String) -> String:
	return colored(text, QUIET)


static func colored(text: String, color: String) -> String:
	return "[color=#%s]%s[/color]" % [color, text]


static func _skill(rune_: Rune, socket: int, bracer_: Bracer) -> PackedStringArray:
	var spec := bracer_.spec_at(socket) if socket >= 0 else SkillSpec.build(rune_, [], bracer_.mods)
	var lines: PackedStringArray = []
	if socket >= 0:
		lines.append("Key: %s" % KEYS[bracer_.skill_number(socket)])
	else:
		lines.append("In this bracer, without supports:")
	lines.append("%d damage, %.1f times a second" % [roundi(spec.hit_damage()), 1.0 / spec.cooldown])
	if spec.projectiles > 1:
		lines.append("Throws %d at once" % spec.projectiles)
	if spec.chains > 0:
		lines.append("Jumps to %d more enemies" % spec.chains)
	if _hits_area(spec):
		lines.append("Radius %d" % roundi(spec.radius))
	for support: Rune in spec.supports:
		lines.append(quiet("Helped by ") + _name(support))
	return lines


static func _support(rune_: Rune, socket: int, bracer_: Bracer) -> PackedStringArray:
	var lines: PackedStringArray = []
	for i: int in bracer_.socket_count:
		if bracer_.sockets[i] == null or not bracer_.sockets[i].is_skill() or not rune_.supports(bracer_.sockets[i]):
			continue
		var spec := bracer_.spec_at(i)
		var helps := spec.supports.has(rune_)
		if socket >= 0 and not helps:
			continue
		var supports := spec.supports.duplicate()
		supports.erase(rune_)
		var without := SkillSpec.build(spec.rune, supports, bracer_.mods)
		supports.append(rune_)
		var with := SkillSpec.build(spec.rune, supports, bracer_.mods)
		lines.append(("Helps %s:" if helps else "If linked to %s:") % _name(spec.rune))
		lines.append_array(changes(without, with))
	if not lines.is_empty():
		return lines
	var need: String = NEEDS.get(rune_.needs_tag, "a skill")
	return [colored("Does nothing here. It needs a link to %s." % need if socket >= 0 else "You have no skill in the bracer that it can help. It needs %s." % need, WORSE)]


static func _hits_area(spec: SkillSpec) -> bool:
	return spec.rune.shape != Rune.Shape.PROJECTILE


static func _name(rune_: Rune) -> String:
	return colored(rune_.title, rune_.color.to_html(false))
