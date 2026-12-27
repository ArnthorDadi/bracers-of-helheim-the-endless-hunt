class_name Bare
extends RefCounted
## The bare run: is the fight fun on its own? One skill, the dead, their bosses and the places they stand in.
## No upgrade of any kind, no loot, no doors, no hall, and nothing is saved. A fall starts it over.
## The rest of the game is only switched off here, so a system comes back by taking its check of `on` away.

## True while a bare run is played. Main sets it as it starts.
static var on := false

## Three stages: every boss once, every place once.
static var length := 3
const BIOMES: Array[Biome.Kind] = [Biome.Kind.BARROW, Biome.Kind.FORGE, Biome.Kind.ICE]
## What stands in for all the upgrades he does not have: the share of a blow he takes, and the share of their
## health the dead and their bosses have. Turn these to make the whole run harder or easier.
static var harm := 0.5
static var foe_health := 0.65
## And again for each stage after the first. They grow by about 1.3 to 1.4 a stage and he does not, so at 0.7 a stage
## is harder only for who comes in it: archers, leapers, casters.
static var harm_step := 0.7
static var foe_health_step := 0.7
## How full the screen is kept with the dead: a share of what the first stage has.
static var crowd := 0.75
## Seconds added between two blows of any skill. The quick ones slow down most, and each blow lands that much
## harder, so the same time in the fight does the same harm: fewer blows, and every one is felt.
static var wait := 0.55
## Enemies more that a throw passes through: one weak body would waste most of a blow this heavy.
static var through := 1
## He himself: his health, how fast he runs, his dodges and the seconds until one is back.
static var health := 100.0
static var run_speed := 235.0
static var dodges := 1
static var dodge_wait := 4.0
## Of his skill: times its damage and its reach, how many more are thrown, and the chance of a critical hit.
static var skill_damage := 1.0
static var area := 1.0
static var thrown := 0
static var crit := 0.0
## The most his support runes together can add to one hit, and his artifacts; and the most health one use can give back.
static var support_gain := SkillSpec.SUPPORT_GAIN_MOST
static var artifact_gain := SkillSpec.ARTIFACT_GAIN_MOST
static var heal_most := SkillUse.MAX_HEALING
## Of the dead, on top of all that the stage does: times their blow, their pace, and how many stand in a pack.
static var foe_damage := 1.0
static var foe_speed := 1.0
static var pack := 1.0
## Of the bosses, on top of what the dead have.
static var boss_health := 1.0
static var boss_damage := 1.0
## Times the mud, water and spike plates on the floor, and the minutes a stage lasts.
static var mud := 1.0
static var minutes := 5.0
## What the side rooms hold: the share of his health the spring gives back, times his damage by the stone, and its seconds.
static var spring_heal := 0.5
static var spring_might := 1.6
static var spring_time := 30.0
## Nothing hurts him. Never saved.
static var deathless := false
## The dead leave experience and he chooses a rise at each level, as in a hunt.
static var level_ups := false

## What the dev menu turns: [name here, group, words, least, most, step]. What each is worth at first is what it says above.
const NUMBERS: Array[Array] = [
	[&"skill_damage", "Skill", "Damage", 0.1, 10.0, 0.05],
	[&"wait", "Skill", "Wait added (s)", -0.4, 3.0, 0.05],
	[&"area", "Skill", "Area", 0.3, 4.0, 0.05],
	[&"thrown", "Skill", "Extra thrown", 0, 10, 1],
	[&"through", "Skill", "Extra pierce", 0, 10, 1],
	[&"crit", "Skill", "Crit chance", 0.0, 1.0, 0.01],
	[&"support_gain", "Skill", "Most from supports", 0.0, 20.0, 0.05],
	[&"artifact_gain", "Skill", "Most from artifacts", 0.0, 20.0, 0.05],
	[&"heal_most", "Skill", "Most healed", 0.0, 100.0, 0.5],
	[&"health", "Player", "Health", 10, 2000, 5],
	[&"harm", "Player", "Damage taken", 0.0, 5.0, 0.05],
	[&"run_speed", "Player", "Run speed", 80, 600, 5],
	[&"dodges", "Player", "Dodges", 0, 6, 1],
	[&"dodge_wait", "Player", "Dodge refill (s)", 0.2, 15.0, 0.1],
	[&"foe_health", "Enemies", "Health", 0.05, 10.0, 0.05],
	[&"foe_damage", "Enemies", "Damage", 0.0, 10.0, 0.05],
	[&"foe_speed", "Enemies", "Speed", 0.1, 3.0, 0.05],
	[&"crowd", "Enemies", "Crowd size", 0.0, 3.0, 0.05],
	[&"pack", "Enemies", "Pack size *", 0.2, 4.0, 0.1],
	[&"boss_health", "Enemies", "Boss health", 0.05, 10.0, 0.05],
	[&"boss_damage", "Enemies", "Boss damage", 0.0, 10.0, 0.05],
	[&"length", "Stages", "Stages in a run", 1, 10, 1],
	[&"foe_health_step", "Stages", "Enemy health / stage", 0.3, 2.0, 0.05],
	[&"harm_step", "Stages", "Damage taken / stage", 0.3, 2.0, 0.05],
	[&"mud", "Stages", "Mud and spikes *", 0.0, 3.0, 0.1],
	[&"minutes", "Stages", "Minutes *", 1.0, 30.0, 0.5],
	[&"spring_heal", "Stages", "Spring heals", 0.0, 1.0, 0.05],
	[&"spring_might", "Stages", "Stone: damage", 1.0, 5.0, 0.1],
	[&"spring_time", "Stages", "Stone: seconds", 5, 180, 5],
]
const MOST_LEVEL := 50
## Who can be turned alone, on top of what all the dead have: [the name of their scene, words, the stage they first
## come on]. 0 for those who have no such stage: they always come, or stand at the end of one.
const KINDS: Array[Array] = [
	[&"draugr", "Draugr", 0], [&"archer", "Archer", 2], [&"leaper", "Leaper", 2], [&"bloated", "Bloated", 3],
	[&"warlock", "Seidkona (mends, casts)", 3], [&"wolf", "Wolf", 4], [&"chanter", "Chanter (shields)", 5],
	[&"shield_bearer", "Shield-bearer", 6], [&"hexer", "Hexer (curses)", 7],
	[&"swarm", "All sent by the swarm", 0], [&"elite", "All elites", 0],
	[&"jarl", "Boss: Hrodvar", 0], [&"seer", "Boss: Gullveig", 0], [&"garm", "Boss: Garm", 0],
]
## The first stage of one who never comes.
const NEVER := 11
## What was turned for a kind: times its health, blow and pace, and its first stage. Only those that were.
static var kinds: Dictionary[StringName, Array] = {}
## The artifacts he begins with.
static var artifacts: Array[StringName] = []
## The support runes he begins with, empty for none, and the level of his skill rune and then of each of them.
static var supports: Array[StringName] = [&"", &"", &"", &""]
static var levels: Array[int] = [1, 1, 1, 1, 1]
## The skill the menu starts on.
static var skill: StringName = &"mjolnir"
## Where all of it is kept: in the project, so that it goes with the repo from one computer to another. A game that was
## exported cannot write there. Empty in the checks, which must not see it.
static var path := "user://balance.cfg" if OS.has_feature("template") else "res://balance.cfg"
## Where it was kept before.
static var old_path := "user://dev.cfg"
## The file is there but makes no sense, as after a merge that was not finished. It is not written over.
static var unreadable := false
## What the file says, as last read or written here.
static var _kept := ""
const TRACE := 0.0001
static var _shipped: Dictionary[StringName, Variant] = {}
static var _loaded := false

## The skill he fights with, its name in the letters the menu can cut, and what it does here, where hits leave
## no burn, chill or shock behind.
const SKILLS: Array[Array] = [
	[&"mjolnir", "Mjolnir's Call", "throw a hammer through 2 enemies."],
	[&"jotunn", "Jotunn Slam", "smash the ground in front of you."],
	[&"nifl", "Breath of Niflheim", "a burst all around you. Slow."],
	[&"storm", "Wrath of Thor", "lightning that jumps to 3 more."],
	[&"surtr", "Surtr's Fall", "bring fire down in front of you."],
	[&"hrim", "Hrimnir's Spear", "throw a spear of ice through 2."],
	[&"lance", "Gungnir's Flight", "a spear through 4 enemies. Slow."],
]


## The map of a stage: its place, and nothing that makes it harder or pays for that.
static func offer(stage: int) -> MapOffer:
	var plain := MapOffer.new()
	plain.biome = BIOMES[(stage - 1) % BIOMES.size()]
	return plain


## The share of their full health the dead and their bosses have on a stage.
static func ease_of(stage: int) -> float:
	return foe_health * pow(foe_health_step, stage - 1)


## The share of a blow he takes on a stage.
static func harm_on(stage: int) -> float:
	return harm * pow(harm_step, stage - 1)


## The skill at the pace of a bare run.
static func pace(spec: SkillSpec) -> void:
	# From the rune's own wait, so that a rune or artifact that makes him faster makes all of it faster.
	var slower := maxf(0.05, spec.rune.cooldown + wait) / spec.rune.cooldown
	spec.cooldown *= slower
	for element: StringName in spec.parts:
		spec.parts[element] = float(spec.parts[element]) * slower * skill_damage
	spec.radius *= area
	spec.crit_chance += crit
	if spec.rune.shape == Rune.Shape.PROJECTILE:
		spec.pierces += through
		spec.projectiles += thrown


static func is_last(stage: int) -> bool:
	return stage >= length


## What these numbers make of one who has just come, apart from the stage: times its health, blow and pace. Never
## nothing, so that a blow turned down to nothing can be turned up again.
static func strength(kind: StringName, is_boss: bool) -> Vector3:
	return times_of(kind) * Vector3(boss_health if is_boss else 1.0, foe_damage * (boss_damage if is_boss else 1.0), foe_speed).maxf(TRACE)


## All that these numbers make of one who stands there.
static func strength_of(enemy: Draugr) -> Vector3:
	var all := strength(enemy.kind, enemy is Boss)
	all.x *= ease_of(enemy.level.depth)
	if enemy.elite_name != "":
		all *= times_of(&"elite")
	if enemy.is_fodder:
		all *= times_of(&"swarm")
	return all


static func times_of(kind: StringName) -> Vector3:
	var own := kind_row(kind)
	return Vector3(own[0], own[1], own[2]).maxf(TRACE)


## Times its health, blow and pace, and the stage it first comes on.
static func kind_row(kind: StringName) -> Array:
	return kinds[kind] if kinds.has(kind) else [1.0, 1.0, 1.0, _first_stage(kind)]


static func set_kind(kind: StringName, column: int, value: float) -> void:
	var own := kind_row(kind).duplicate()
	own[column] = roundi(value) if column == 3 else value
	if own == [1.0, 1.0, 1.0, _first_stage(kind)]:
		kinds.erase(kind)
	else:
		kinds[kind] = own


static func _first_stage(kind: StringName) -> int:
	for row: Array in KINDS:
		if row[0] == kind:
			return row[2]
	return 0


static func number(id: StringName) -> Variant:
	return _self().get(id)


static func set_number(id: StringName, value: float) -> void:
	_remember()
	_self().set(id, roundi(value) if _shipped[id] is int else value)


static func shipped(id: StringName) -> Variant:
	_remember()
	return _shipped[id]


## The numbers that are not what they were at first.
static func changed() -> Array[StringName]:
	var found: Array[StringName] = []
	for row: Array in NUMBERS:
		if not is_equal_approx(float(number(row[0])), float(shipped(row[0]))):
			found.append(row[0])
	return found


## True when a run is not what the game ships: a number, a support rune, a level or the rises.
static func is_tuned() -> bool:
	return not changed().is_empty() or Tuning.count() > 0 or level_ups or not kinds.is_empty() or not artifacts.is_empty() or supports.any(func(id: StringName) -> bool: return id != &"") or levels.any(func(level: int) -> bool: return level != 1)


static func reset() -> void:
	for row: Array in NUMBERS:
		set_number(row[0], float(shipped(row[0])))
	supports.assign([&"", &"", &"", &""])
	levels.assign([1, 1, 1, 1, 1])
	kinds.clear()
	Tuning.clear()
	artifacts.clear()
	level_ups = false
	deathless = false


## His skill rune and the supports that fit it, in a bracer of their own whose grade gives nothing, and his artifacts.
static func dress(inventory: Inventory, main: StringName) -> void:
	inventory.main_rune = main
	RuneLibrary.main = main
	var bracer := inventory.bracer
	bracer.sockets.fill(null)
	bracer.sockets[0] = RuneLibrary.find(main)
	bracer.sockets[0].level = levels[0]
	bracer.socket_count = 1
	for i: int in supports.size():
		var rune := RuneLibrary.find(supports[i]) if supports[i] != &"" else null
		if rune != null and rune.supports(bracer.sockets[0]):
			rune.level = levels[i + 1]
			bracer.sockets[bracer.socket_count] = rune
			bracer.socket_count += 1
	bracer.pack_links()
	inventory.artifacts.held.assign(artifacts)
	inventory.bless()
	inventory.changed.emit()


## All that differs from the shipped game, in words to send to someone.
static func told(main: StringName) -> String:
	var lines: PackedStringArray = ["skill = %s, level %d" % [main, levels[0]]]
	for i: int in supports.size():
		if supports[i] != &"":
			lines.append("support = %s, level %d" % [supports[i], levels[i + 1]])
	if not artifacts.is_empty():
		lines.append("artifacts = %s" % ", ".join(PackedStringArray(artifacts)))
	for kind: StringName in kinds:
		var own := kinds[kind]
		lines.append("%s: health x%s, damage x%s, speed x%s%s" % [kind, own[0], own[1], own[2], ", from stage %d" % own[3] if own[3] > 0 else ""])
	if level_ups:
		lines.append("level_ups = on")
	for id: StringName in changed():
		lines.append("%s = %s (was %s)" % [id, str(snappedf(float(number(id)), 0.001)), str(snappedf(float(shipped(id)), 0.001))])
	lines.append_array(Tuning.changes())
	return "\n".join(lines)


## Every number as the file has it. One to a line, so that a change is one line in the repo.
static func written() -> String:
	var lines: PackedStringArray = [
		"; The numbers of the bare run. The dev menu (P or F1) reads this file and writes it.",
		"; It holds over the numbers in the scripts. Can be edited by hand while the game is closed.",
		"", "[numbers]"]
	var group := ""
	for row: Array in NUMBERS:
		if row[1] != group:
			group = row[1]
			lines.append_array(["", "; %s" % group])
		lines.append("%s=%s" % [row[0], _plain(number(row[0]))])
	lines.append_array(["", "[build]", "", "; The skill the menu starts on, its level and then the level of each support rune."])
	lines.append("skill=%s" % var_to_str(String(skill)))
	lines.append("levels=%s" % str(levels))
	lines.append("supports=%s" % _names(supports))
	lines.append("artifacts=%s" % _names(artifacts))
	lines.append("level_ups=%s" % level_ups)
	lines.append_array(["", "[enemies]", "", "; Times its health, damage and speed, and the first stage it comes on (0: has none, %d: never)." % NEVER])
	for row: Array in KINDS:
		var own := kind_row(row[0])
		lines.append("%s=[%s, %s, %s, %d]" % [row[0], _plain(float(own[0])), _plain(float(own[1])), _plain(float(own[2])), own[3]])
	lines.append_array(Tuning.written())
	return "\n".join(lines) + "\n"


static func _plain(value: Variant) -> String:
	return str(value) if value is int else str(snappedf(value, 0.0001))


static func _names(ids: Array[StringName]) -> String:
	return "[%s]" % ", ".join(PackedStringArray(ids.map(func(id: StringName) -> String: return var_to_str(String(id)))))


## Writes the file if anything was turned since it was last read or written. False when it could not.
static func save() -> bool:
	if path == "":
		return true
	if unreadable:
		return false
	var text := written()
	if text == _kept:
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or not file.store_string(text):
		push_error("Could not write %s" % path)
		return false
	_kept = text
	return true


static func load_once() -> void:
	if not _loaded:
		load_now()


## Reads the file again, so that one pulled from the repo holds from the next run.
static func load_now() -> void:
	if path == "":
		return
	_loaded = true
	_kept = ""
	unreadable = false
	var spared := deathless
	reset()
	deathless = spared
	if FileAccess.file_exists(path):
		unreadable = not _read(path)
		if unreadable:
			push_error("%s cannot be read, so it is left alone and the shipped numbers are used" % path)
			return
		_kept = written()
	# What was turned before the file was in the repo, taken over once.
	if old_path != "" and FileAccess.file_exists(old_path):
		if is_tuned() or (_read(old_path) and save()):
			DirAccess.rename_absolute(old_path, old_path + ".old")


static func _read(from: String) -> bool:
	var file := ConfigFile.new()
	if file.load(from) != OK:
		return false
	for row: Array in NUMBERS:
		var value: Variant = file.get_value("numbers", row[0], shipped(row[0]))
		if value is float or value is int:
			set_number(row[0], clampf(float(value), row[3], row[4]))
	Tuning.read(file)
	var first := StringName(str(file.get_value("build", "skill", skill)))
	if SKILLS.any(func(row: Array) -> bool: return row[0] == first):
		skill = first
	var held: Variant = file.get_value("build", "supports", [])
	var grown: Variant = file.get_value("build", "levels", [])
	if held is Array and held.size() == supports.size():
		for i: int in supports.size():
			var id := StringName(str(held[i]))
			supports[i] = id if RuneLibrary.all().any(func(rune: Rune) -> bool: return rune.id == id) else &""
	if grown is Array and grown.size() == levels.size():
		for i: int in levels.size():
			levels[i] = clampi(int(grown[i]), 1, MOST_LEVEL)
	level_ups = file.get_value("build", "level_ups", false) == true
	var relics: Variant = file.get_value("build", "artifacts", [])
	if relics is Array:
		for id: Variant in relics:
			var relic := StringName(str(id))
			if not Artifacts.row(relic).is_empty() and not artifacts.has(relic):
				artifacts.append(relic)
	# The old file had all kinds in one value.
	var turned: Variant = file.get_value("build", "kinds", {})
	for row: Array in KINDS:
		var own: Variant = file.get_value("enemies", row[0], turned.get(row[0], []) if turned is Dictionary else [])
		if own is Array and own.size() == 4:
			for column: int in 4:
				# Those who always come have no first stage to turn.
				if column < 3 or row[2] > 0:
					set_kind(row[0], column, clampf(float(own[column]), 1.0 if column == 3 else 0.0, float(NEVER)))
	return true


static func _self() -> Script:
	return load("res://scripts/bare.gd") as Script


static func _remember() -> void:
	if _shipped.is_empty():
		for row: Array in NUMBERS:
			_shipped[row[0]] = number(row[0])
