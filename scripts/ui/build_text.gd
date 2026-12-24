class_name BuildText
extends RefCounted
## Words for the hover card: what a rune, link or bracer does in the build the player has now.

const BETTER := "8cf08c"
const WORSE := "ff8a73"
const QUIET := "9fb0c4"
const RARITIES: Array[String] = ["Normal", "Magic", "Rare", "Mythic"]
const NEEDS := {&"projectile": "a skill that throws", &"area": "a skill that hits an area", &"chain": "a skill that can jump between enemies"}


## `hint` says what the mouse and keys do with it, when that is not the usual.
static func rune(p_rune: Rune, socket: int, p_bracer: Bracer, hint := "") -> String:
	var lines: PackedStringArray = [
		quiet("%s, level %d" % ["Skill" if p_rune.is_skill() else "Support for linked skills", p_rune.level]),
		p_rune.description, ""]
	if p_rune.is_skill():
		lines.append_array(skill(p_rune, socket, p_bracer))
	else:
		lines.append_array(_support(p_rune, socket, p_bracer))
	if hint == "" and socket >= 0:
		hint = "Click to take it out"
	elif hint == "":
		hint = "Click or drag to put it in" if p_bracer.first_empty() >= 0 else "Drag onto a socket to swap it in"
	lines.append(quiet("\n" + hint))
	return "\n".join(lines)


static func link(p_link: Vector2i, p_bracer: Bracer) -> String:
	var lines: PackedStringArray = []
	for flow: Array in p_bracer.flows():
		if flow[0] == p_link:
			lines.append("%s helps %s" % [_name(p_bracer.sockets[flow[1]]), _name(p_bracer.sockets[flow[2]])])
	if lines.is_empty():
		lines.append("Does nothing now.")
		lines.append(quiet("A link lets support runes help skill runes. They also reach through other linked sockets."))
	return "\n".join(lines)


## `next` is the bracer as it would be with the player's runes in it.
static func bracer(next: Bracer, worn: Bracer, lost: int, hint: String) -> String:
	var lines := _bonuses(next)
	lines.append("")
	lines.append(change("Attack power", roundi(worn.power()), roundi(next.power())))
	if lost > 0:
		lines.append(colored("%d of your runes won't fit and are destroyed" % lost, WORSE))
	lines.append(quiet("\nYou wear: %s" % worn.title))
	for mod: StatMod in worn.mods:
		lines.append(quiet(mod.describe()))
	lines.append(quiet("\n" + hint))
	return "\n".join(lines)


static func worn_bracer(worn: Bracer) -> String:
	var lines := _bonuses(worn)
	lines.append(quiet("\nYou wear this. Drag another bracer here to swap."))
	return "\n".join(lines)


## `worn` is what he wears in the same place, or null.
static func armor(piece: Armor, worn: Armor, hint: String) -> String:
	var lines := _armor_bonuses(piece)
	if worn == null:
		lines.append(quiet("\nYou wear nothing there"))
	else:
		lines.append(quiet("\nYou wear: %s" % worn.title))
		for mod: StatMod in worn.mods:
			lines.append(quiet(mod.describe()))
	lines.append(quiet("\n" + hint))
	return "\n".join(lines)


static func worn_armor(piece: Armor) -> String:
	var lines := _armor_bonuses(piece)
	lines.append(quiet("\nYou wear this. Click to take it off."))
	return "\n".join(lines)


## On a stage: what it does, and that it waits for the hall.
static func orb_waiting(p_orb: Orb) -> String:
	return "\n".join([quiet("You have %d" % p_orb.count), Orb.TEXTS[p_orb.kind], "", colored(BracerScreen.NO_CRAFTING, WORSE)])


static func orb(p_orb: Orb, hint := "Right click or Esc puts it back") -> String:
	return "\n".join([quiet("You have %d" % p_orb.count), Orb.TEXTS[p_orb.kind], "",
		"Right click, then left click a bracer%s." % (" or armor" if p_orb.kind == Orb.Kind.EMBER else ""), "Hold Shift to use several.", quiet("\n" + hint)])


## What the orb on the mouse would do to a bracer or armor.
static func orb_use(p_orb: Orb, target: Gear) -> String:
	var lines := _armor_bonuses(target as Armor) if target is Armor else _bonuses(target as Bracer)
	var trouble := p_orb.problem(target)
	lines.append("")
	if trouble == "":
		lines.append(colored("Click: %s" % Orb.SHORTS[p_orb.kind].to_lower(), p_orb.color().to_html(false)))
	else:
		lines.append(colored(trouble, WORSE))
	return "\n".join(lines)


## What differs between two versions of a skill, one line each.
static func changes(before: SkillSpec, after: SkillSpec) -> PackedStringArray:
	var lines: PackedStringArray = []
	for one: Array in [["Damage", roundi(before.hit_damage()), roundi(after.hit_damage())],
			["Thrown at once", before.projectiles, after.projectiles], ["Jumps", before.chains, after.chains],
			["Passes through", before.pierces, after.pierces],
			["Second hit", roundi(before.hit_damage() * before.aftershock), roundi(after.hit_damage() * after.aftershock)],
			["Health for each enemy hit", roundi(before.life_on_hit), roundi(after.life_on_hit)],
			["Added chance of a critical hit, %", roundi(before.crit_chance * 100.0), roundi(after.crit_chance * 100.0)],
			["Fire on the ground", roundi(before.hit_damage() * before.burning), roundi(after.hit_damage() * after.burning)],
			["Radius", roundi(before.radius) if _hits_area(before) else 0, roundi(after.radius) if _hits_area(after) else 0]]:
		if one[1] != one[2]:
			lines.append(change(one[0], one[1], one[2]))
	if after.pulls and not before.pulls:
		lines.append(colored("Pulls enemies to the middle", BETTER))
	if after.returns and not before.returns:
		lines.append(colored("Comes back and hits again", BETTER))
	if not is_equal_approx(before.cooldown, after.cooldown):
		lines.append(change("Uses a second", snappedf(1.0 / before.cooldown, 0.1), snappedf(1.0 / after.cooldown, 0.1)))
	return lines


static func change(label: String, before: Variant, after: Variant) -> String:
	if before == after:
		return "%s: %s, the same as now" % [label, before]
	return "%s: %s to %s" % [label, before, colored(str(after), BETTER if after > before else WORSE)]


## Why a support in the bracer helps nothing, or "" when it does help.
static func problem(socket: int, p_bracer: Bracer) -> String:
	var main := p_bracer.main_rune()
	if main == null:
		return "No skill"
	if not p_bracer.supports().has(p_bracer.sockets[socket]):
		return "Too many"
	return "" if p_bracer.sockets[socket].supports(main) else "Wrong skill"


static func _bonuses(p_bracer: Bracer) -> PackedStringArray:
	var lines: PackedStringArray = [quiet("%s bracer, %d sockets, %d linked" % [RARITIES[p_bracer.rarity], p_bracer.socket_count, p_bracer.linked_sockets()])]
	for mod: StatMod in p_bracer.mods:
		lines.append(mod.describe())
	if p_bracer.mods.is_empty():
		lines.append("No bonuses")
	return lines


static func _armor_bonuses(piece: Armor) -> PackedStringArray:
	var lines: PackedStringArray = [quiet("Grade %s %s" % [piece.letter(), Armor.NAMES[piece.slot].to_lower()])]
	for mod: StatMod in piece.mods:
		lines.append(mod.describe())
	lines.append(quiet(grade_range(piece)))
	return lines


## What its grade can give, least to most: "Grade B gives 28 to 37". An ember rolls a piece again inside it.
static func grade_range(piece: Armor) -> String:
	var band := ArmorForge.band(piece.slot, piece.grade)
	var whole := ArmorForge.STEP[piece.slot] >= 1.0
	return "Grade %s gives %s to %s" % [piece.letter(), "%d" % roundi(band[0]) if whole else "%d%%" % roundi(band[0] * 100.0), "%d" % roundi(band[1]) if whole else "%d%%" % roundi(band[1] * 100.0)]


static func lock_hint(gear: Gear) -> String:
	return ("Locked against breaking down\n%s: unlock it" if gear.locked else "%s: lock it against breaking down") % Keys.name_of(&"use")


static func wear_hint(gear: Gear) -> String:
	return "Click to wear it\n%s%s" % ["" if gear.locked else "Shift + right click to break it down\n", lock_hint(gear)]


static func quiet(text: String) -> String:
	return colored(text, QUIET)


static func colored(text: String, color: String) -> String:
	return "[color=#%s]%s[/color]" % [color, text]


static func key(number: int) -> String:
	return Keys.name_of(Player.SKILL_ACTIONS[number]) if number < Player.SKILL_ACTIONS.size() else "No key"


static func skill(p_rune: Rune, socket: int, p_bracer: Bracer) -> PackedStringArray:
	var spec := p_bracer.spec_at(socket) if socket >= 0 else SkillSpec.build(p_rune, [], p_bracer.skill_mods())
	var lines: PackedStringArray = []
	if socket >= 0 and p_bracer.is_idle(socket):
		lines.append(colored("Does nothing here: only the first skill rune is cast.", WORSE))
	elif socket >= 0:
		lines.append("Key: %s" % key(0))
	else:
		lines.append("In this bracer, without supports:")
	lines.append("%d damage, %.1f times a second" % [roundi(spec.hit_damage()), 1.0 / spec.cooldown])
	if spec.projectiles > 1:
		lines.append("Throws %d at once" % spec.projectiles)
	if spec.chains > 0:
		lines.append("Jumps to %d more enemies" % spec.chains)
	if spec.pierces > 0:
		lines.append("Passes through %d enemies" % spec.pierces)
	if spec.returns:
		lines.append("Comes back and hits again")
	if _hits_area(spec):
		lines.append("Radius %d" % roundi(spec.radius))
	if spec.aftershock > 0.0:
		lines.append("Hits again for %d" % roundi(spec.hit_damage() * spec.aftershock))
	if spec.crit_chance > 0.0:
		lines.append("+%d%% chance of a critical hit" % roundi(spec.crit_chance * 100.0))
	if spec.pulls:
		lines.append("Pulls enemies to the middle")
	if spec.burning > 0.0:
		lines.append("Leaves fire that burns for %d" % roundi(spec.hit_damage() * spec.burning))
	if spec.life_on_hit > 0.0:
		lines.append("Heals %d for each enemy hit, up to %d each use" % [roundi(spec.life_on_hit), roundi(SkillUse.MAX_HEALING)])
	for support: Rune in spec.supports:
		lines.append(quiet("Helped by ") + _name(support))
	return lines


static func _support(p_rune: Rune, socket: int, p_bracer: Bracer) -> PackedStringArray:
	var lines: PackedStringArray = []
	for i: int in p_bracer.socket_count:
		if p_bracer.sockets[i] == null or not p_bracer.sockets[i].is_skill() or not p_rune.supports(p_bracer.sockets[i]):
			continue
		var spec := p_bracer.spec_at(i)
		var helps := spec.supports.has(p_rune)
		if socket >= 0 and not helps:
			continue
		var supports := spec.supports.duplicate()
		supports.erase(p_rune)
		var without := SkillSpec.build(spec.rune, supports, p_bracer.skill_mods())
		supports.append(p_rune)
		var with := SkillSpec.build(spec.rune, supports, p_bracer.skill_mods())
		lines.append(("Helps %s:" if helps else "If linked to %s:") % _name(spec.rune))
		lines.append_array(changes(without, with))
	if not lines.is_empty():
		return lines
	var need: String = NEEDS.get(p_rune.needs_tag, "a skill")
	return [colored("Does nothing here. It needs a link to %s." % need if socket >= 0 else "You have no skill in the bracer that it can help. It needs %s." % need, WORSE)]


static func _hits_area(spec: SkillSpec) -> bool:
	return spec.rune.shape == Rune.Shape.SLAM or spec.rune.shape == Rune.Shape.NOVA


static func _name(p_rune: Rune) -> String:
	return colored(p_rune.title, p_rune.color.to_html(false))
