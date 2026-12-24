class_name SaveFile
extends RefCounted
## Writes the inventory and depth to disk as JSON, and reads them back.
## Runes are stored by id and level, so changes in RuneLibrary reach old saves.

enum Result { LOADED, MISSING, BROKEN }

## 1 had separate lists for runes and bracers, orbs as plain numbers, and four sockets.
## 2 had no armor.
## 3 had no gold and no stash.
## 4 did not remember which enemy tips were shown.
## 5 had no deeds.
## 6 kept no records.
## 8 had no souls and no boons.
## 9 had no renown, knew every rune, and paid deeds in gold.
## 10 had armor with several bonuses and no grade, and eight boons.
## 7 had maps without end. Its depth becomes the stage of a hunt under way.
## 11 had no blessings.
const VERSION := 12
## More than anyone can earn, and still safe to add to.
const MAX_GOLD := 1000000000


## Returns false when the file could not be written.
static func write(path: String, inventory: Inventory, depth: int) -> bool:
	var data := {
		"version": VERSION,
		"depth": depth,
		"bracer": _pack_bracer(inventory.bracer),
		"armor": inventory.armor.map(_pack_item),
		"slots": inventory.slots.map(_pack_item),
		"gold": inventory.gold,
		"stash": inventory.stash.map(func(tab: Array) -> Array: return tab.map(_pack_item)),
		"met": inventory.met,
		"deeds": inventory.deeds.pack(),
		"records": inventory.records,
		"trophies": inventory.trophies,
		"found": inventory.found,
		"cursed_trophies": inventory.cursed_trophies,
		"grave": [inventory.grave_stage, inventory.grave_gift, inventory.grave_by],
		"oaths": inventory.oaths,
		"most_oaths": inventory.most_oaths,
		"souls": inventory.souls,
		"boons": inventory.boons.ranks,
		"blessings": inventory.blessings.taken,
		"artifacts": inventory.artifacts.pack(),
		"growth": inventory.growth.pack(),
		"renown": inventory.renown,
		"known": inventory.known.map(func(id: StringName) -> String: return String(id)),
	}
	# Written beside the old save and then swapped in, so a crash can't leave half a file.
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(JSON.stringify(data, "\t", true, true))
	file.close()
	return stored and DirAccess.rename_absolute(path + ".tmp", path) == OK


## Fills the inventory from the file. A broken file is set aside, never overwritten.
static func read(path: String, inventory: Inventory) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"result": Result.MISSING, "depth": 1}
	var data := _parse(path)
	if data.is_empty():
		DirAccess.rename_absolute(path, "%s.broken-%d" % [path, int(Time.get_unix_time_from_system())])
		return {"result": Result.BROKEN, "depth": 1}
	inventory.bracer = _unpack_bracer(data["bracer"])
	for i: int in Armor.Slot.size():
		inventory.armor[i] = _unpack_item(data["armor"][i])
	for i: int in Inventory.SLOTS:
		inventory.slots[i] = _unpack_item(data["slots"][i])
	inventory.gold = int(data["gold"])
	inventory.met.assign(data["met"])
	inventory.deeds.unpack(data["deeds"])
	for key: String in inventory.records:
		inventory.records[key] = int(data["records"][key])
	# Saves from before the trophies have none.
	var kept: Variant = data.get("trophies")
	if kept is Array and (kept as Array).size() == inventory.trophies.size() and (kept as Array).all(_is_number):
		for i: int in inventory.trophies.size():
			inventory.trophies[i] = maxi(0, int((kept as Array)[i]))
	# Saves from before the joined gifts were counted have none.
	var kept_found: Variant = data.get("found")
	inventory.found.clear()
	if kept_found is Array and (kept_found as Array).all(_is_number):
		for gift: Variant in kept_found as Array:
			if Blessings.is_joined(int(gift)) and not inventory.found.has(int(gift)):
				inventory.found.append(int(gift))
	var kept_cursed: Variant = data.get("cursed_trophies")
	if kept_cursed is Array and (kept_cursed as Array).size() == inventory.cursed_trophies.size() and (kept_cursed as Array).all(_is_number):
		for i: int in inventory.cursed_trophies.size():
			inventory.cursed_trophies[i] = clampi(int((kept_cursed as Array)[i]), 0, 1)
	# Saves from before his own cairn have none; one that makes no sense is no cairn.
	var kept_grave: Variant = data.get("grave")
	inventory.empty_cairn()
	if kept_grave is Array and (kept_grave as Array).size() == 3 and _is_number((kept_grave as Array)[0]) and _is_number((kept_grave as Array)[1]) and (kept_grave as Array)[2] is String:
		var grave_at := int((kept_grave as Array)[0])
		var grave_holds := int((kept_grave as Array)[1])
		if grave_at >= 2 and grave_at < Run.LENGTH and grave_holds >= 0 and grave_holds < Blessings.ALL.size() and not Blessings.is_joined(grave_holds) and not Blessings.is_runed(grave_holds):
			inventory.grave_stage = grave_at
			inventory.grave_gift = grave_holds
			inventory.grave_by = ((kept_grave as Array)[2] as String).left(60)
	# Saves from before the oaths have none.
	var kept_oaths: Variant = data.get("oaths")
	if kept_oaths is Array and (kept_oaths as Array).all(_is_number):
		inventory.oaths.clear()
		for oath: Variant in kept_oaths as Array:
			if int(oath) >= 0 and int(oath) < Oaths.ALL.size() and not inventory.oaths.has(int(oath)):
				inventory.oaths.append(int(oath))
	if _is_number(data.get("most_oaths")):
		inventory.most_oaths = clampi(int(data["most_oaths"]), 0, Oaths.ALL.size())
	inventory.souls = int(data["souls"])
	inventory.boons.unpack(data["boons"])
	inventory.blessings.unpack(data["blessings"])
	# Saves from before there were artifacts have none.
	inventory.artifacts.unpack(data.get("artifacts"))
	# Saves from before there were levels have none.
	if data.get("growth") is Array:
		inventory.growth.unpack(data["growth"])
	inventory.renown = int(data["renown"])
	# In place: the rune library looks at this very list.
	inventory.known.clear()
	for id: String in data["known"]:
		inventory.known.append(StringName(id))
	inventory.bless()
	inventory.stash.clear()
	for tab: Array in data["stash"]:
		inventory.stash.append(Inventory.empty_tab())
		for i: int in Inventory.SLOTS:
			inventory.stash[-1][i] = _unpack_item(tab[i])
	inventory.changed.emit()
	return {"result": Result.LOADED, "depth": maxi(1, int(data["depth"]))}


## Depth of the saved game, or 0 when there is no readable save.
static func peek_depth(path: String) -> int:
	return peek(path).get("depth", 0)


## What a menu tells of the saved game without loading it: "depth", "gold", "runes" on the bracer,
## its "bracer" title and "color", and "age" in seconds since it was written. Empty with no readable save.
static func peek(path: String) -> Dictionary:
	var data := _parse(path)
	if data.is_empty():
		return {}
	var bracer := _unpack_bracer(data["bracer"])
	return {
		"depth": maxi(1, int(data["depth"])),
		"gold": int(data["gold"]),
		"bracer": "" if bracer == null else bracer.title,
		"color": Color.WHITE if bracer == null else bracer.color(),
		"runes": 0 if bracer == null else bracer.sockets.filter(func(rune: Rune) -> bool: return rune != null).size(),
		"age": maxi(0, int(Time.get_unix_time_from_system()) - int(FileAccess.get_modified_time(path))),
	}


## "just now", "3 hours ago", "2 days ago".
static func ago(seconds: int) -> String:
	for unit: Array in [[86400, "day"], [3600, "hour"], [60, "minute"]]:
		var count: int = seconds / (unit[0] as int)
		if count > 0:
			return "%d %s%s ago" % [count, unit[1], "" if count == 1 else "s"]
	return "just now"


## Empty when the file is missing or damaged.
static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if _in_range(data.get("version"), 1, 1):
		data = _upgrade(data)
	if _in_range(data.get("version"), 2, 2):
		data["armor"] = [null, null, null]
		data["version"] = 3
	if _in_range(data.get("version"), 3, 3):
		data["gold"] = 0
		data["stash"] = [Inventory.empty_tab()]
		data["version"] = 4
	if _in_range(data.get("version"), 4, 4):
		data["met"] = []
		data["version"] = 5
	if _in_range(data.get("version"), 5, 5):
		data["deeds"] = []
		data["version"] = 6
	if _in_range(data.get("version"), 6, 6):
		data["records"] = {"kills": 0, "streak": 0, "time": 0}
		data["version"] = 7
	if _in_range(data.get("version"), 7, 7) and data.get("records") is Dictionary and _is_number(data.get("depth")):
		data["depth"] = clampi(int(data["depth"]), 1, Run.LENGTH)
		data["records"].merge({"runs": 0, "wins": 0, "deepest": data["depth"] - 1})
		data["version"] = 8
	if _in_range(data.get("version"), 8, 8):
		data["souls"] = 0
		var no_boons: Array[int] = []
		no_boons.resize(Boons.COUNT)
		no_boons.fill(0)
		data["boons"] = no_boons
		data["version"] = 9
	if _in_range(data.get("version"), 9, 9):
		data["renown"] = 0
		data["known"] = RuneLibrary.STARTING.map(func(id: StringName) -> String: return String(id))
		# Deeds paid gold, in the tens. Renown comes in ones.
		if data.get("deeds") is Array:
			for deed: Variant in data["deeds"]:
				if deed is Array and deed.size() == 5:
					deed[4] = 2
		data["version"] = 10
	if _in_range(data.get("version"), 10, 10):
		if data.get("boons") is Array:
			while data["boons"].size() < Boons.COUNT:
				data["boons"].append(0)
		data["version"] = 11
	if _in_range(data.get("version"), 11, 11):
		data["blessings"] = []
		data["version"] = VERSION
	return data if _is_valid(data) else {}


## Turns a version 1 save into version 2. Empty when it is damaged.
static func _upgrade(old: Dictionary) -> Dictionary:
	if not (old.get("satchel") is Array and old.get("stash") is Array and _is_number(old.get("threads")) and _is_number(old.get("embers"))):
		return {}
	var slots: Array = old["satchel"] + old["stash"]
	for bracer: Variant in old["stash"] + [old.get("bracer")]:
		if bracer is Dictionary and bracer.get("sockets") is Array:
			while bracer["sockets"].size() < Bracer.MAX_SOCKETS:
				bracer["sockets"].append(null)
	for orb: Array in [[Orb.Kind.THREAD, old["threads"]], [Orb.Kind.EMBER, old["embers"]]]:
		if orb[1] >= 1:
			slots.append({"orb": orb[0], "count": orb[1]})
	if slots.size() > Inventory.SLOTS:
		return {}
	slots.resize(Inventory.SLOTS)
	return {"version": 2, "depth": old.get("depth"), "bracer": old.get("bracer"), "slots": slots}


static func _pack_item(item: RefCounted) -> Variant:
	if item is Orb:
		return {"orb": (item as Orb).kind, "count": (item as Orb).count}
	if item is Armor:
		var armor := item as Armor
		return {"slot": armor.slot, "title": armor.title, "grade": armor.grade, "quality": armor.quality, "locked": armor.locked}
	return _pack_bracer(item as Bracer) if item is Bracer else _pack_rune(item as Rune)


static func _unpack_item(data: Variant) -> RefCounted:
	if data == null:
		return null
	if data.has("orb"):
		return Orb.create(int(data["orb"]) as Orb.Kind, int(data["count"]))
	if data.has("slot"):
		# Older armor had a rarity and bonuses of its own. It becomes the grade nearest to it.
		var grade := int(data["grade"]) if data.has("grade") else ArmorForge.LOWEST[int(data["rarity"])]
		# Armor from before grades had a range gave the least of its grade, and still does.
		var armor := ArmorForge.make(int(data["slot"]) as Armor.Slot, grade as Armor.Grade, float(data.get("quality", 0.0)))
		armor.locked = data.get("locked", false)
		return armor
	return _unpack_bracer(data) if data.has("sockets") else _unpack_rune(data)


static func _pack_mod(mod: StatMod) -> Array:
	return [mod.stat, mod.kind, mod.value, mod.tag]


static func _unpack_mod(data: Array) -> StatMod:
	return StatMod.make(StringName(data[0]), int(data[1]) as StatMod.Kind, data[2], StringName(data[3]))


static func _pack_rune(rune: Rune) -> Variant:
	return null if rune == null else {"id": rune.id, "level": rune.level}


static func _unpack_rune(data: Variant) -> Rune:
	if data == null:
		return null
	# Null when a later version of the game has removed the rune.
	var rune := RuneLibrary.find(StringName(data["id"]))
	if rune != null:
		rune.level = int(data["level"])
	return rune


static func _pack_bracer(bracer: Bracer) -> Variant:
	if bracer == null:
		return null
	return {
		"title": bracer.title,
		"rarity": bracer.rarity,
		"socket_count": bracer.socket_count,
		"links": bracer.links.map(func(link: Vector2i) -> Array: return [link.x, link.y]),
		"mods": bracer.mods.map(_pack_mod),
		"locked": bracer.locked,
		"sockets": bracer.sockets.map(_pack_rune),
	}


static func _unpack_bracer(data: Variant) -> Bracer:
	if data == null:
		return null
	var bracer := Bracer.new()
	bracer.title = data["title"]
	bracer.rarity = int(data["rarity"]) as Bracer.Rarity
	bracer.socket_count = int(data["socket_count"])
	bracer.links.clear()
	for link: Array in data["links"]:
		bracer.links.append(Vector2i(int(link[0]), int(link[1])))
	bracer.mods.assign(data["mods"].map(_unpack_mod))
	bracer.locked = data.get("locked", false)
	for i: int in Bracer.MAX_SOCKETS:
		bracer.sockets[i] = _unpack_rune(data["sockets"][i])
	return bracer


static func _is_valid(data: Dictionary) -> bool:
	return _in_range(data.get("version"), VERSION, VERSION) and _in_range(data.get("depth"), 1, Run.DEPTHS) and data.get("bracer") != null and _is_bracer(data["bracer"]) \
		and _is_list(data.get("armor"), Armor.Slot.size(), _is_armor) and range(Armor.Slot.size()).all(func(i: int) -> bool: return data["armor"][i] == null or int(data["armor"][i]["slot"]) == i) \
		and _is_list(data.get("slots"), Inventory.SLOTS, _is_item) \
		and _in_range(data.get("gold"), 0, MAX_GOLD) and _is_list(data.get("stash"), -1, _is_tab) \
		and _in_range(data["stash"].size(), 1, Inventory.TAB_COSTS.size() + 1) \
		and _is_list(data.get("met"), -1, func(kind: Variant) -> bool: return kind is String) \
		and _is_list(data.get("deeds"), -1, _is_deed) and data["deeds"].size() <= Deeds.COUNT \
		and _in_range(data.get("renown"), 0, 10000000) and _is_list(data.get("known"), -1, func(id: Variant) -> bool: return id is String and RuneLibrary.find(StringName(id)) != null) \
		and data.get("blessings") is Array and _in_range(data.get("souls"), 0, 10000000) and _is_list(data.get("boons"), Boons.COUNT, func(rank: Variant) -> bool: return _in_range(rank, 0, 100)) \
		and data.get("records") is Dictionary and ["kills", "streak", "time", "runs", "wins", "deepest"].all(func(key: String) -> bool: return _in_range(data["records"].get(key), 0, 10000000))


static func _is_deed(data: Variant) -> bool:
	return data is Array and data.size() == 5 and _in_range(data[0], 0, Deeds.Kind.size() - 1) and _in_range(data[1], 1, 100000) \
		and _in_range(data[2], 0, 100000) and _in_range(data[3], 0, Biome.Kind.size() - 1) and _in_range(data[4], 0, MAX_GOLD)


static func _is_tab(data: Variant) -> bool:
	return _is_list(data, Inventory.SLOTS, _is_item)


static func _is_item(data: Variant) -> bool:
	if data is Dictionary and data.has("orb"):
		return _in_range(data["orb"], 0, Orb.Kind.size() - 1) and _is_number(data.get("count")) and data["count"] >= 1
	if data is Dictionary and data.has("slot"):
		return _is_armor(data)
	return _is_bracer(data) if data is Dictionary and data.has("sockets") else _is_rune(data)


static func _is_armor(data: Variant) -> bool:
	return data == null or (data is Dictionary and not data.has("orb") and _in_range(data.get("slot"), 0, Armor.Slot.size() - 1) and data.get("title") is String \
		and (_in_range(data.get("grade"), 0, Armor.Grade.size() - 1) or (not data.has("grade") and _in_range(data.get("rarity"), 0, Gear.Rarity.size() - 1))) and data.get("locked", false) is bool \
		and (not data.has("quality") or (_is_number(data["quality"]) and data["quality"] >= 0.0 and data["quality"] <= 1.0)))


static func _is_rune(data: Variant) -> bool:
	return data == null or (data is Dictionary and data.get("id") is String and _is_number(data.get("level")))


static func _is_bracer(data: Variant) -> bool:
	if data == null:
		return true
	return data is Dictionary and data.get("title") is String \
		and _in_range(data.get("rarity"), 0, Bracer.Rarity.size() - 1) \
		and _in_range(data.get("socket_count"), 1, Bracer.MAX_SOCKETS) and data.get("locked", false) is bool \
		and _is_list(data.get("links"), -1, _is_link) and _is_list(data.get("mods"), -1, _is_mod) \
		and _is_list(data.get("sockets"), Bracer.MAX_SOCKETS, _is_rune)


static func _is_link(data: Variant) -> bool:
	return _is_list(data, 2, func(end: Variant) -> bool: return _in_range(end, 0, Bracer.MAX_SOCKETS - 1))


static func _is_mod(data: Variant) -> bool:
	return data is Array and data.size() == 4 and data[0] is String and _in_range(data[1], 0, StatMod.Kind.size() - 1) \
		and _is_number(data[2]) and data[3] is String


## A length of -1 allows any.
static func _is_list(data: Variant, length: int, check: Callable) -> bool:
	return data is Array and (length < 0 or data.size() == length) and data.all(check)


static func _is_number(data: Variant) -> bool:
	return data is float or data is int


static func _in_range(data: Variant, low: int, high: int) -> bool:
	return _is_number(data) and data >= low and data <= high
