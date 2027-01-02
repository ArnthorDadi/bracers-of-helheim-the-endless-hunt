class_name SaveFile
extends RefCounted
## Writes what outlasts a run to disk as JSON, and reads it back. A run itself is never saved.
## Older saves still load: what they hold of a run, or of things that are gone from the game, is left behind.

enum Result { LOADED, MISSING, BROKEN }

## 5 was the first to remember which enemy tips were shown.
## 6 was the first to keep records.
## 8 was the first to count runs, wins and the deepest stage. Older ones only have the stage he stood on.
## 9 was the first with souls and upgrades.
## 10 was the first with renown and runes to learn. Before it every rune was known.
## 12 held a run under way as well: his bracer, gold, orbs, oaths and gifts.
const VERSION := 13
const RECORDS: Array[String] = ["runs", "wins", "deepest"]


## Returns false when the file could not be written.
static func write(path: String, saga: Saga) -> bool:
	var data := {
		"version": VERSION,
		"met": saga.met,
		"met_before": saga.met_before,
		"records": saga.records,
		"trophies": saga.trophies,
		"seen": saga.seen.map(func(id: StringName) -> String: return String(id)),
		"best": saga.best,
		"rarest": saga.rarest,
		"rarest_kept": saga.rarest_kept,
		"barred": saga.barred,
		"lent": [saga.lent, String(saga.lent_rune)],
		"kills": saga.kills,
		"looked": saga.looked,
		"looked_tiers": saga.looked_tiers,
		"souls": saga.souls,
		"boons": saga.boons.ranks,
		"known": saga.known.map(func(id: StringName) -> String: return String(id)),
		"main": String(saga.main_rune),
	}
	# Written beside the old save and then swapped in, so a crash can't leave half a file.
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(JSON.stringify(data, "\t", true, true))
	file.close()
	return stored and DirAccess.rename_absolute(path + ".tmp", path) == OK


## Fills the saga from the file. A broken file is set aside, never overwritten.
static func read(path: String, saga: Saga) -> Result:
	if not FileAccess.file_exists(path):
		return Result.MISSING
	var data := _parse(path)
	if data.is_empty():
		DirAccess.rename_absolute(path, "%s.broken-%d" % [path, int(Time.get_unix_time_from_system())])
		return Result.BROKEN
	saga.met.assign(data["met"])
	# Saves from before the cards outlasted a new telling have none.
	saga.met_before.clear()
	for kind: Variant in data["met_before"] if data.get("met_before") is Array else []:
		if kind is String:
			saga.met_before.append(kind)
	for key: String in RECORDS:
		saga.records[key] = int(data["records"][key])
	# Saves from before the trophies have none.
	var kept: Variant = data.get("trophies")
	if _is_list(kept, saga.trophies.size(), _is_number):
		for i: int in saga.trophies.size():
			saga.trophies[i] = maxi(0, int(kept[i]))
	# Saves from before the collection counted them have only the artifacts he held then.
	saga.seen.clear()
	for list: String in ["seen", "artifacts"]:
		for id: Variant in data[list] if data.get(list) is Array else []:
			if id is String and not Artifacts.row(StringName(id)).is_empty() and not saga.seen.has(StringName(id)):
				saga.seen.append(StringName(id))
	# Saves from before the best keeping of a card was remembered have none.
	saga.best.clear()
	var best: Variant = data.get("best")
	for key: Variant in best if best is Dictionary else {}:
		if key is String and _in_range(best[key], 0, Keeping.TIMES.size() - 1):
			saga.best[key] = int(best[key])
	# Saves from before cards had a rarity have none: all he held was common.
	saga.rarest.clear()
	saga.rarest_kept.clear()
	var rarest: Variant = data.get("rarest")
	var rarest_kept: Variant = data.get("rarest_kept")
	for key: Variant in rarest if rarest is Dictionary else {}:
		if key is String and _in_range(rarest[key], 0, Keeping.RARE_TIMES.size() - 1) and rarest_kept is Dictionary and _in_range(rarest_kept.get(key), 0, Keeping.TIMES.size() - 1):
			saga.rarest[key] = int(rarest[key])
			saga.rarest_kept[key] = int(rarest_kept[key])
	# Saves from before Odin lent a card have none: it is still to come.
	saga.lent = Saga.Lent.NOT
	saga.lent_rune = &""
	var lent: Variant = data.get("lent")
	if lent is Array and (lent as Array).size() == 2 and _in_range(lent[0], 0, Saga.Lent.size() - 1) and lent[1] is String:
		saga.lent = int(lent[0]) as Saga.Lent
		saga.lent_rune = StringName(lent[1])
	saga.barred.clear()
	var barred: Variant = data.get("barred")
	for key: Variant in barred if barred is Dictionary else {}:
		if key is String and barred[key] is Array:
			var kept_out: Array = (barred[key] as Array).filter(func(kept: Variant) -> bool: return _in_range(kept, 0, Keeping.TIMES.size() - 1)).map(func(kept: Variant) -> int: return int(kept))
			if not kept_out.is_empty():
				saga.barred[key] = kept_out
	# Saves from before the collection marked what is new have no list of what he looked at.
	saga.looked.clear()
	var looked: Variant = data.get("looked")
	saga.looked_known = looked is Array
	saga.looked_tiers.clear()
	var tiers: Variant = data.get("looked_tiers")
	for name: Variant in tiers if tiers is Dictionary else {}:
		if name is String and (tiers[name] is float or tiers[name] is int):
			saga.looked_tiers[name] = int(tiers[name])
	for key: Variant in looked if looked is Array else []:
		if key is String:
			saga.looked.append(key)
	# Saves from before the slain were counted have none.
	saga.kills.clear()
	var kills: Variant = data.get("kills")
	for key: Variant in kills if kills is Dictionary else {}:
		if key is String and _is_number(kills[key]) and int(kills[key]) > 0:
			saga.kills[key] = int(kills[key])
	saga.souls = int(data["souls"])
	saga.boons.unpack(data["boons"])
	# A save from when there was renown too: it is souls now, one for one. Written back without it.
	if _is_number(data.get("renown")):
		saga.souls += maxi(0, int(data["renown"]))
	saga.known.clear()
	for id: String in data["known"]:
		saga.known.append(StringName(id))
	var main := StringName(data["main"]) if data.get("main") is String else _worn_skill(data)
	var chosen := RuneLibrary.find(main)
	saga.main_rune = main if chosen != null and chosen.is_skill() and saga.known.has(main) else &"mjolnir"
	saga.changed.emit()
	return Result.LOADED


## Whether there is a save that can be read.
static func can_read(path: String) -> bool:
	return not _parse(path).is_empty()


## The skill in the bracer of a save from before he chose his main rune, or "".
static func _worn_skill(data: Dictionary) -> StringName:
	var bracer: Variant = data.get("bracer")
	if bracer is Dictionary and bracer.get("sockets") is Array:
		for socket: Variant in bracer["sockets"]:
			var rune := RuneLibrary.find(StringName(socket["id"])) if socket is Dictionary and socket.get("id") is String else null
			if rune != null and rune.is_skill():
				return rune.id
	return &""


## Empty when the file is missing or damaged.
static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if not _in_range(data.get("version"), 1, VERSION):
		return {}
	var version := int(data["version"])
	if version < 5:
		data["met"] = []
	if version < 6:
		data["records"] = {}
	if version < 8 and data.get("records") is Dictionary and _is_number(data.get("depth")):
		data["records"].merge({"runs": 0, "wins": 0, "deepest": clampi(int(data["depth"]), 1, StageNumbers.length + 1) - 1})
	if version < 9:
		data["souls"] = 0
		data["boons"] = []
	if version < 10:
		data["known"] = RuneLibrary.STARTING.map(func(id: StringName) -> String: return String(id))
	# A save from before an upgrade was added has no rank of it.
	if data.get("boons") is Array:
		while data["boons"].size() < Boons.COUNT:
			data["boons"].append(0)
	return data if _is_valid(data) else {}


static func _is_valid(data: Dictionary) -> bool:
	return _is_list(data.get("met"), -1, func(kind: Variant) -> bool: return kind is String) \
		and _in_range(data.get("souls"), 0, 10000000) and (not data.has("renown") or _in_range(data.get("renown"), 0, 10000000)) \
		and _is_list(data.get("known"), -1, func(id: Variant) -> bool: return id is String and RuneLibrary.find(StringName(id)) != null) \
		and _is_list(data.get("boons"), Boons.COUNT, func(rank: Variant) -> bool: return _in_range(rank, 0, 100)) \
		and data.get("records") is Dictionary and RECORDS.all(func(key: String) -> bool: return _in_range(data["records"].get(key), 0, 10000000))


## A length of -1 allows any.
static func _is_list(data: Variant, length: int, check: Callable) -> bool:
	return data is Array and (length < 0 or data.size() == length) and data.all(check)


static func _is_number(data: Variant) -> bool:
	return data is float or data is int


static func _in_range(data: Variant, low: int, high: int) -> bool:
	return _is_number(data) and data >= low and data <= high
