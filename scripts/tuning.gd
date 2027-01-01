class_name Tuning
extends RefCounted
## Every number inside each rune, artifact and rise, so that the dev menu can turn them one by one. What each is
## worth at first stands where it always did (RuneLibrary, Artifacts, Growth): here is only what was turned.

enum Of { RUNE, ARTIFACT, UPGRADE }

## The parts of the file, in the order of Of.
const SECTIONS: Array[String] = ["runes", "artifacts", "upgrades"]
## What each stat is called in the menu, and how far it goes: [words, is a share, least, most, step]. A share is kept
## as 0.15 and shown as 15%; its limits here are in percent.
const STATS: Dictionary[StringName, Array] = {
	&"damage": ["Damage", true, -95.0, 900.0, 0.5], &"speed": ["Attack speed", true, -90.0, 500.0, 0.5], &"radius": ["Area", true, -90.0, 400.0, 0.5],
	&"projectiles": ["More thrown", false, 0.0, 20.0, 1.0], &"chains": ["More jumps", false, 0.0, 20.0, 1.0], &"pierces": ["More pierced", false, 0.0, 20.0, 1.0],
	&"added_fire": ["Added fire", true, 0.0, 500.0, 0.5], &"added_ice": ["Added ice", true, 0.0, 500.0, 0.5], &"added_lightning": ["Added lightning", true, 0.0, 500.0, 0.5],
	&"returns": ["Comes back (0 or 1)", false, 0.0, 1.0, 1.0], &"pull": ["Pulls in (0 or 1)", false, 0.0, 1.0, 1.0], &"warn": ["Shows ambushes (0 or 1)", false, 0.0, 1.0, 1.0],
	&"aftershock": ["Second hit", true, 0.0, 300.0, 0.5], &"burning": ["Fire on ground", true, 0.0, 500.0, 0.5], &"cull": ["Slays below", true, 0.0, 100.0, 0.5],
	&"life_on_hit": ["Health a hit", false, 0.0, 50.0, 0.25], &"skill_crit": ["Crit chance", true, 0.0, 100.0, 0.5], &"crit_chance": ["Crit chance", true, 0.0, 100.0, 0.5],
	&"max_health": ["Max health", false, -90.0, 1000.0, 1.0], &"damage_taken": ["Damage taken", true, -90.0, 300.0, 0.5], &"regen": ["Health a second", false, 0.0, 50.0, 0.05],
	&"life_on_kill": ["Health a kill", false, 0.0, 50.0, 0.25], &"pickup": ["Gather range", true, -90.0, 500.0, 0.5], &"sight": ["Map sight", true, -90.0, 500.0, 0.5],
	&"dodge_length": ["Dodge length", true, -90.0, 300.0, 0.5], &"dodge_recharge": ["Dodge refill speed", true, -90.0, 500.0, 0.5], &"stage_time": ["Stage time (s)", false, -200.0, 900.0, 5.0],
	&"shard_worth": ["Experience", true, -90.0, 900.0, 0.5], &"dodges": ["More dodges", false, 0.0, 6.0, 1.0], &"move_speed": ["Run speed", true, -80.0, 200.0, 0.5],
	&"feast": ["Kills for 1 max health", false, 1.0, 1000.0, 1.0], &"spring": ["Healing of a spring", true, -90.0, 900.0, 5.0],
	&"explode": ["Burst of the slain", true, 0.0, 200.0, 0.5], &"fire_trail": ["Fire of a dodge", true, 0.0, 500.0, 0.5], &"find": ["Better loot", true, -90.0, 900.0, 0.5],
}
## What a change says once it was turned, for more and for less.
const SAYS: Dictionary[StringName, Array] = {
	&"speed": ["Skills are %s faster", "Skills are %s slower"], &"radius": ["%s wider blasts", "%s narrower blasts"],
	&"projectiles": ["Throws %s more", ""], &"chains": ["Jumps to %s more", ""], &"pierces": ["Passes through %s more", ""],
	&"added_fire": ["Adds %s of damage as fire", ""], &"added_ice": ["Adds %s of damage as ice", ""], &"added_lightning": ["Adds %s of damage as lightning", ""],
	&"returns": ["Thrown things come back to you", ""], &"pull": ["Pulls enemies to the middle", ""], &"warn": ["The map shows where ambushes wait", ""],
	&"aftershock": ["Hits the same ground again for %s of the hit", ""], &"burning": ["Leaves fire on the ground, burning for %s of the hit", ""], &"cull": ["Slays what a hit leaves under %s health, not bosses", ""],
	&"life_on_hit": ["+%s health for each enemy hit", ""], &"skill_crit": ["+%s chance of a critical hit", ""], &"crit_chance": ["+%s chance of a critical hit", ""],
	&"max_health": ["+%s max health", "-%s max health"], &"damage_taken": ["%s more damage taken", "%s less damage taken"], &"regen": ["+%s health a second", ""], &"life_on_kill": ["+%s health for each kill", ""],
	&"pickup": ["Gathers what lies %s further off", "Gathers %s less far"], &"sight": ["The map shows %s further", "The map shows %s less far"], &"dodge_length": ["Dodges carry %s further", "Dodges carry %s less far"],
	&"dodge_recharge": ["Dodges come back %s faster", "Dodges come back %s slower"], &"stage_time": ["Each stage's clock runs %s seconds longer", "Each stage's clock runs %s seconds shorter"],
	&"shard_worth": ["Experience shards are worth %s more", "Experience shards are worth %s less"], &"dodges": ["+%s dodges", ""], &"move_speed": ["%s faster on your feet", "%s slower on your feet"],
	&"feast": ["Every %s kills: +1 max health, and heals 1", ""], &"spring": ["Springs of Eir heal %s more", "Springs of Eir heal %s less"],
	&"explode": ["The slain burst, for %s of their health", ""], &"fire_trail": ["Your dodge leaves fire: %s of your hardest hit", ""], &"find": ["Rarer loot turns up %s more often", "Rarer loot turns up %s less often"],
}
## The numbers of levels themselves: [group, words, rows], each row [name, words, is a share, least, most, step].
const LEVELS: Array[Array] = [
	[&"levels", "Levels", [
		[&"first", "Needed for level 2", false, 1.0, 500.0, 1.0], [&"step", "More each level", false, 0.0, 200.0, 1.0], [&"rerolls", "Rerolls in a run", false, 0.0, 50.0, 1.0],
		[&"skip", "Gained by skipping", true, 0.0, 100.0, 1.0]]],
	[&"shards", "Experience", [
		[&"odds", "Common kills leave it", true, 0.0, 100.0, 1.0], [&"odds_rare", "Rarer kinds leave it", true, 0.0, 100.0, 1.0], [&"pays", "Worth: common", false, 0.0, 200.0, 1.0],
		[&"pays_rare", "Worth: rarer kind", false, 0.0, 200.0, 1.0], [&"pays_elite", "Worth: elite", false, 0.0, 200.0, 1.0], [&"pays_boss", "Worth: boss", false, 0.0, 500.0, 1.0]]],
	[&"rarity", "Rarity", [
		[&"chance_1", "Chance of rare", true, 0.0, 100.0, 0.5], [&"chance_2", "Chance of epic", true, 0.0, 100.0, 0.5], [&"chance_3", "Chance of legendary", true, 0.0, 100.0, 0.5],
		[&"times_0", "Common is worth x", false, 0.1, 50.0, 0.1], [&"times_1", "Rare is worth x", false, 0.1, 50.0, 0.1], [&"times_2", "Epic is worth x", false, 0.1, 50.0, 0.1], [&"times_3", "Legendary is worth x", false, 0.1, 50.0, 0.1]]],
	[&"side", "Side weapons", [
		[&"held", "Most held at once", false, 0.0, 7.0, 1.0], [&"offered", "Chance of being offered", true, 0.0, 100.0, 1.0], [&"share", "Power at level 1", true, 0.0, 500.0, 1.0], [&"grows", "More power each level", true, 0.0, 200.0, 1.0],
		[&"most", "Highest level", false, 1.0, 20.0, 1.0], [&"gain", "Most gained from the rest", true, 0.0, 900.0, 1.0]]],
]

## What was turned, for each Of: the thing, then the number's name and its new worth.
static var _turned: Array[Dictionary] = [{}, {}, {}]
## Everything that can be turned, for each Of: the thing, then its rows. Gathered once.
static var _table: Array[Dictionary] = []


## The worth of a number in the run being played: what it was turned to, or `shipped`.
static func worth(of: Of, id: StringName, part: StringName, shipped: float) -> float:
	return shipped if not is_turned(of, id) else _turned[of][id].get(part, shipped)


static func is_turned(of: Of, id: StringName) -> bool:
	return _turned[of].has(id)


## How many numbers were turned.
static func count() -> int:
	var sum := 0
	for things: Dictionary in _turned:
		for parts: Dictionary in things.values():
			sum += parts.size()
	return sum


static func clear() -> void:
	for things: Dictionary in _turned:
		things.clear()


## The ids that can be turned, in the order the game has them.
static func ids(of: Of) -> Array:
	return _all()[of].keys()


static func rise_id(rise: Array) -> StringName:
	return StringName((rise[0] as String).to_lower())


## Every number of one thing: [name, words, is a share, least, most, step, what it ships as]. Limits and step are in
## percent for a share, and the last is as it is kept.
static func rows(of: Of, id: StringName) -> Array:
	return _all()[of].get(id, [])


static func _all() -> Array[Dictionary]:
	if not _table.is_empty():
		return _table
	var runes := {}
	for rune: Rune in RuneLibrary.shipped():
		var found: Array = []
		if rune.is_skill():
			var thrown := rune.shape == Rune.Shape.PROJECTILE
			var bolt := rune.shape == Rune.Shape.BOLT
			var here := Bare.RUNES[rune.id]
			found.append([&"damage", "Damage", false, 1.0, 1000.0, 1.0, here[0]])
			found.append([&"cooldown", "Wait (s)", false, 0.05, 10.0, 0.05, here[1]])
			found.append([&"radius", "Jump range" if bolt else "Thickness" if thrown else "Reach", false, 4.0, 700.0, 1.0, rune.radius])
			if thrown:
				found.append([&"projectiles", "Thrown", false, 1.0, 20.0, 1.0, float(rune.projectiles)])
			if thrown or bolt:
				found.append([&"chains", "Jumps", false, 0.0, 20.0, 1.0, float(rune.chains)])
			if bolt:
				found.append([&"falloff", "Lost each jump", true, 0.0, 100.0, 1.0, rune.falloff])
		for mod: StatMod in rune.mods:
			found.append(_stat_row(mod.stat, mod.value))
		found.append([&"per_level", "Damage each level", true, 0.0, 200.0, 0.5, rune.per_level])
		runes[rune.id] = found
	var artifacts := {}
	for one: Array in Artifacts.ALL:
		artifacts[one[0]] = [_stat_row(one[3], one[5])] + ([_stat_row(one[6], one[8])] if one.size() >= 9 else [])
	var upgrades := {}
	for group: Array in LEVELS:
		upgrades[group[0]] = group[2].map(func(row: Array) -> Array: return row + [Growth.shipped(row[0])])
	for rise: Array in Growth.RISES:
		upgrades[rise_id(rise)] = [_stat_row(rise[2], rise[4])]
	_table = [runes, artifacts, upgrades]
	return _table


static func _stat_row(stat: StringName, shipped: float) -> Array:
	return [stat] + STATS[stat] + [shipped]


## What a number is now.
static func now(of: Of, id: StringName, row: Array) -> float:
	return _turned[of].get(id, {}).get(row[0], row[6])


static func turn(of: Of, id: StringName, row: Array, to: float) -> void:
	var scale := 100.0 if row[2] else 1.0
	var value := snappedf(clampf(to, row[3] / scale, row[4] / scale), 0.00001)
	var parts: Dictionary = _turned[of].get_or_add(id, {})
	if is_equal_approx(value, row[6]):
		parts.erase(row[0])
	else:
		parts[row[0]] = value
	if parts.is_empty():
		_turned[of].erase(id)


static func restore(of: Of, id: StringName) -> void:
	_turned[of].erase(id)


## The runes with their numbers from Bare.RUNES and as they were turned, their words too.
static func dress(runes: Array[Rune]) -> Array[Rune]:
	for rune: Rune in runes:
		if SpearRune.wields(rune):
			rune.short = "Thrust, spin, throw"
			rune.description = "Tap to thrust, and every third is heavy. Hold and let go to spin. %s throws it and calls it back. It goes through everyone." % Keys.name_of(SpearRune.THROW_KEY)
		if not rune.is_skill() and not is_turned(Of.RUNE, rune.id):
			rune.description += SpearRune.note(rune.mods)
			continue
		var words := false
		for mod: StatMod in rune.mods:
			var to := worth(Of.RUNE, rune.id, mod.stat, mod.value)
			words = words or to != mod.value
			mod.value = to
		rune.per_level = worth(Of.RUNE, rune.id, &"per_level", rune.per_level)
		if rune.is_skill():
			var before := [rune.chains, rune.falloff]
			var here := Bare.RUNES[rune.id]
			rune.damage = here[0]
			rune.cooldown = here[1]
			rune.pierces = 0
			for part: StringName in [&"damage", &"cooldown", &"radius", &"falloff"]:
				rune.set(part, worth(Of.RUNE, rune.id, part, rune.get(part)))
			for part: StringName in [&"projectiles", &"chains"]:
				rune.set(part, roundi(worth(Of.RUNE, rune.id, part, float(rune.get(part)))))
			# The only numbers a skill's own words have.
			rune.description = rune.description.replace("jumps to %d more" % before[0], "jumps to %d more" % rune.chains) \
				.replace("%d%% softer" % roundi(before[1] * 100.0), "%s softer" % _share(rune.falloff))
		elif words:
			rune.description = told(rune.mods)
			rune.short = rune.description.get_slice(". ", 0).trim_suffix(".")
		if not rune.is_skill():
			rune.description += SpearRune.note(rune.mods)
	return runes


## An artifact's or a rise's own words, or what it does now if it was turned.
static func says(of: Of, id: StringName, shipped: String, mods: Array[StatMod]) -> String:
	return shipped if not is_turned(of, id) else told(mods)


## Changes in words: "Throws 2 more. 50% less damage."
static func told(mods: Array[StatMod]) -> String:
	var lines: PackedStringArray = []
	for mod: StatMod in mods:
		if is_zero_approx(mod.value):
			continue
		var amount := _share(absf(mod.value)) if STATS[mod.stat][1] else _plain(absf(mod.value))
		if mod.stat == &"damage":
			lines.append("%s%s damage" % ["+" if mod.value > 0.0 else "-", amount] if mod.kind == StatMod.Kind.INCREASED else "%s %s damage" % [amount, "more" if mod.value > 0.0 else "less"])
			continue
		var form: String = SAYS[mod.stat][0 if mod.value > 0.0 else 1]
		if form != "":
			lines.append(form % amount if form.contains("%s") else form)
	return "Does nothing." if lines.is_empty() else ". ".join(lines) + ("." if lines.size() > 1 else "")


static func _share(value: float) -> String:
	return _plain(value * 100.0) + "%"


static func _plain(value: float) -> String:
	return String.num(snappedf(value, 0.01), 2).trim_suffix(".0")


## What was turned, in words to send to someone.
static func changes() -> PackedStringArray:
	var lines: PackedStringArray = []
	for of: Of in [Of.RUNE, Of.ARTIFACT, Of.UPGRADE]:
		for id: StringName in ids(of):
			for row: Array in rows(of, id):
				if not is_equal_approx(now(of, id, row), row[6]):
					lines.append("%s %s: %s = %s (was %s)" % [SECTIONS[of].trim_suffix("s"), id, row[0], shown(row, now(of, id, row)), shown(row, row[6])])
	return lines


## A number as the menu shows it.
static func shown(row: Array, value: float) -> String:
	return _share(value) if row[2] else _plain(value)


## A thing of several numbers on one line: those that were turned, or behind a ";" all of them when none was.
static func entry(id: StringName, parts: Dictionary[String, String], turned: Array[String]) -> String:
	var shown: PackedStringArray = []
	for part: String in parts:
		if turned.is_empty() or turned.has(part):
			shown.append("\"%s\": %s" % [part, parts[part]])
	return "%s%s={%s}" % [";" if turned.is_empty() else "", id, ", ".join(shown)]


## All of them for the file, a thing to a line.
static func written() -> PackedStringArray:
	var lines: PackedStringArray = []
	for of: Of in [Of.RUNE, Of.ARTIFACT, Of.UPGRADE]:
		lines.append_array(["", "[%s]" % SECTIONS[of], "", "; 0.15 is 15%, -0.5 is 50% less."])
		for id: StringName in ids(of):
			var parts: Dictionary[String, String] = {}
			var own: Array[String] = []
			for row: Array in rows(of, id):
				parts[String(row[0])] = str(snappedf(now(of, id, row), 0.00001))
				if not is_equal_approx(now(of, id, row), row[6]):
					own.append(String(row[0]))
			lines.append(entry(id, parts, own))
	return lines


static func read(file: ConfigFile) -> void:
	for of: Of in [Of.RUNE, Of.ARTIFACT, Of.UPGRADE]:
		for id: StringName in ids(of):
			var held: Variant = file.get_value(SECTIONS[of], id, {})
			if not held is Dictionary:
				continue
			for row: Array in rows(of, id):
				var value: Variant = held.get(String(row[0]))
				if value is float or value is int:
					turn(of, id, row, float(value))
