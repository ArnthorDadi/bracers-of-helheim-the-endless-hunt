class_name BalanceFile
extends RefCounted
## balance.cfg: what was turned, kept from one game to the next. It is read into Balance and Build, and written from them.

## Where all of it is kept: in the project, but git leaves it alone: each computer has its own. A game that was
## exported cannot write there. Empty in the checks, which must not see it.
static var path := "user://balance.cfg" if OS.has_feature("template") else "res://balance.cfg"
## Where it was kept before.
static var old_path := "user://dev.cfg"
## The file is there but makes no sense, as after a merge that was not finished. It is not written over.
static var unreadable := false
## What the file says, as last read or written here.
static var _kept := ""
static var _loaded := false


## What the file says. A number nobody turned stands behind a ";", which makes it a remark: were it kept as a number, the
## file would hold on to it when the game ships with another.
static func written() -> String:
	var lines: PackedStringArray = [
		"; The numbers of the run. The dev menu (P or F1) reads this file and writes it.",
		"; It holds over the numbers in the scripts. Can be edited by hand while the game is closed.",
		"; A line that begins with ; is what the game ships with. Take the ; away and change the number to turn it.",
		"", "[numbers]"]
	var group := ""
	var turned := Balance.changed()
	for row: Array in Balance.NUMBERS:
		if row[1] != group:
			group = row[1]
			lines.append_array(["", "; %s" % group])
		lines.append("%s%s=%s" % ["" if turned.has(row[0]) else ";", row[0], _plain(Balance.number(row[0]))])
	lines.append_array(["", "[build]", "", "; The skill the menu starts on, its level and then the level of each support rune."])
	lines.append("skill=%s" % var_to_str(String(Build.skill)))
	lines.append("levels=%s" % str(Build.levels))
	lines.append("supports=%s" % _names(Build.supports))
	lines.append("artifacts=%s" % _names(Build.artifacts))
	lines.append_array(["; These are never offered in the run.", "artifacts_off=%s" % _names(Build.switched_off)])
	lines.append("level_ups=%s" % Build.level_ups)
	lines.append_array(["", "[enemies]", "", "; What each has in the first three stages. round_health and round_damage add to it later. Damage is what a hit takes from your health. First stage %d: never comes." % FoeNumbers.NEVER])
	for foe: Foe in Foes.all:
		var parts: Dictionary[String, String] = {}
		var own: Array[String] = []
		for column: int in FoeNumbers.columns(foe.id):
			parts[FoeNumbers.COLUMNS[column]] = _plain(FoeNumbers.kind_row(foe.id)[column])
			if not is_equal_approx(FoeNumbers.kind_row(foe.id)[column], FoeNumbers.kind_shipped(foe.id)[column]):
				own.append(FoeNumbers.COLUMNS[column])
		lines.append(Tuning.entry(foe.id, parts, own))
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


## Reads the file again, so that one edited by hand holds from the next run.
static func load_now() -> void:
	if path == "":
		return
	_loaded = true
	_kept = ""
	unreadable = false
	var spared := Build.deathless
	Balance.reset()
	Build.set_deathless(spared)
	if FileAccess.file_exists(path):
		unreadable = not _read(path)
		if unreadable:
			push_error("%s cannot be read, so it is left alone and the shipped numbers are used" % path)
			return
		_kept = written()
	# What was turned before the file was in the repo, taken over once.
	if old_path != "" and FileAccess.file_exists(old_path):
		if Balance.is_tuned() or (_read(old_path) and save()):
			DirAccess.rename_absolute(old_path, old_path + ".old")


static func _read(from: String) -> bool:
	var file := ConfigFile.new()
	if file.load(from) != OK:
		return false
	for row: Array in Balance.NUMBERS:
		var value: Variant = file.get_value("numbers", row[0], Balance.shipped(row[0]))
		if value is float or value is int:
			Balance.set_number(row[0], clampf(float(value), row[3], row[4]))
	_read_shares(file)
	Tuning.read(file)
	var first := StringName(str(file.get_value("build", "skill", Build.skill)))
	if Bare.SKILLS.any(func(row: Array) -> bool: return row[0] == first):
		Build.set_skill(first)
	var held: Variant = file.get_value("build", "supports", [])
	var grown: Variant = file.get_value("build", "levels", [])
	if held is Array and held.size() == Build.supports.size():
		for i: int in Build.supports.size():
			var id := StringName(str(held[i]))
			Build.set_support(i, id if RuneLibrary.all().any(func(rune: Rune) -> bool: return rune.id == id) and not Bare.NO_RUNES.has(id) else &"")
	if grown is Array and grown.size() == Build.levels.size():
		for i: int in Build.levels.size():
			Build.set_level(i, int(grown[i]))
	Build.set_level_ups(file.get_value("build", "level_ups", true) == true)
	for relic: StringName in _read_relics(file, "artifacts"):
		Build.hold(relic, true)
	for relic: StringName in _read_relics(file, "artifacts_off"):
		Build.offer(relic, false)
	for foe: Foe in Foes.all:
		var own: Variant = file.get_value("enemies", foe.id, {})
		if own is Dictionary:
			for column: int in FoeNumbers.columns(foe.id):
				var value: Variant = own.get(FoeNumbers.COLUMNS[column])
				if value is float or value is int:
					FoeNumbers.set_kind(foe.id, column, clampf(float(value), 1.0 if column == 0 or column == 3 else 0.0, FoeNumbers.MOST_OF[column]))
	if _is_old(file):
		_read_old(file)
	return true


## The artifacts of a list in the file that the game has, each once.
static func _read_relics(file: ConfigFile, list: String) -> Array[StringName]:
	var found: Array[StringName] = []
	var relics: Variant = file.get_value("build", list, [])
	if relics is Array:
		for id: Variant in relics:
			var relic := StringName(str(id))
			if not Artifacts.row(relic).is_empty() and not Artifacts.LEFT_OUT.has(relic) and not found.has(relic):
				found.append(relic)
	return found


## What the floor and the side rooms had when it was kept as times something, made plain.
static func _read_shares(file: ConfigFile) -> void:
	for row: Array in [[&"patches", "mud", 6.0], [&"plates", "mud", 4.0], [&"spring_share", "spring_heal", 100.0]]:
		var value: Variant = file.get_value("numbers", row[1]) if file.has_section_key("numbers", row[1]) else null
		if value is float or value is int:
			Balance.set_number(row[0], float(value) * row[2])


## True for a file from when these numbers were kept as times something else.
static func _is_old(file: ConfigFile) -> bool:
	return file.has_section_key("build", "kinds") or ["harm", "wait", "foe_health", "skill_damage"].any(func(key: String) -> bool: return file.has_section_key("numbers", key))


## Makes plain numbers of such a file, so that what was tuned is not lost: each is as many times what ships now as it
## was then. What it had for the later stages is left out.
static func _read_old(file: ConfigFile) -> void:
	var old := func(key: String, first: float) -> float:
		var value: Variant = file.get_value("numbers", key, first)
		return float(value) if value is float or value is int else first
	Balance.set_number(&"pack", clampi(roundi(9.0 * old.call("pack", 1.0)), 1, 40))
	var harm: float = old.call("harm", 0.5) / 0.5
	Balance.set_number(&"spikes", clampf(snappedf(4.0 * harm, 0.5), 0.0, 100.0))
	Balance.set_number(&"shock", clampf(snappedf(3.0 * harm, 0.5), 0.0, 100.0))
	var all := Vector3(old.call("foe_health", 0.65) / 0.65, old.call("foe_damage", 1.0) * harm, old.call("foe_speed", 1.0))
	var bosses := Vector3(old.call("boss_health", 1.0), old.call("boss_damage", 1.0), 1.0)
	var turned: Variant = file.get_value("build", "kinds", {})
	for foe: Foe in Foes.all:
		var kind := foe.id
		var name: StringName = &"elite" if foe.rank == Foe.Rank.ELITE else kind
		var own: Variant = file.get_value("enemies", name, turned.get(name, []) if turned is Dictionary else [])
		var times := all * (bosses if foe.rank == Foe.Rank.BOSS else Vector3.ONE)
		if own is Array and own.size() == 4:
			times *= Vector3(own[0], own[1], own[2])
			if foe.first_stage > 0:
				FoeNumbers.set_kind(kind, 3, clampf(float(own[3]), 1.0, float(FoeNumbers.NEVER)))
		for column: int in FoeNumbers.columns(kind):
			if column < 3:
				FoeNumbers.set_kind(kind, column, clampf(snappedf(FoeNumbers.kind_shipped(kind)[column] * times[column], [1.0, 0.1, 1.0][column]), 1.0 if column == 0 else 0.0, FoeNumbers.MOST_OF[column]))
	for rune: Rune in RuneLibrary.shipped():
		# The spear was a throw then: nothing of that fits what it is now.
		if not Bare.RUNES.has(rune.id) or rune.id == SpearRune.ID:
			continue
		var held: Variant = file.get_value("runes", rune.id, {})
		var its := func(part: String) -> float: return float(held.get(part, rune.get(part))) if held is Dictionary else float(rune.get(part))
		var beat := maxf(0.05, its.call("cooldown") + old.call("wait", 0.55))
		var now := {
			&"damage": its.call("damage") * old.call("skill_damage", 1.0) * beat / its.call("cooldown"), &"cooldown": beat,
			&"radius": its.call("radius") * old.call("area", 1.0),
			&"projectiles": its.call("projectiles") + old.call("thrown", 0.0)}
		for part: Array in Tuning.rows(Tuning.Of.RUNE, rune.id):
			if now.has(part[0]):
				# What only the rounding changed was not turned.
				var near: bool = absf(now[part[0]] - part[6]) < (0.5 if part[0] == &"damage" else 0.001)
				Tuning.turn(Tuning.Of.RUNE, rune.id, part, part[6] if near else snappedf(now[part[0]], 0.01))
