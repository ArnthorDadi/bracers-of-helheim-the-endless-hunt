class_name SaveFile
extends RefCounted
## Writes the inventory and depth to disk as JSON, and reads them back.
## Runes are stored by id and level, so changes in RuneLibrary reach old saves.

enum Result { LOADED, MISSING, BROKEN }

## 1 had separate lists for runes and bracers, orbs as plain numbers, and four sockets.
const VERSION := 2


## Returns false when the file could not be written.
static func write(path: String, inventory: Inventory, depth: int) -> bool:
	var data := {
		"version": VERSION,
		"depth": depth,
		"bracer": _pack_bracer(inventory.bracer),
		"slots": inventory.slots.map(_pack_item),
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
	for i: int in Inventory.SLOTS:
		inventory.slots[i] = _unpack_item(data["slots"][i])
	inventory.changed.emit()
	return {"result": Result.LOADED, "depth": maxi(1, int(data["depth"]))}


## Depth of the saved game, or 0 when there is no readable save.
static func peek_depth(path: String) -> int:
	var data := _parse(path)
	return 0 if data.is_empty() else maxi(1, int(data["depth"]))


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
	return {"version": VERSION, "depth": old.get("depth"), "bracer": old.get("bracer"), "slots": slots}


static func _pack_item(item: RefCounted) -> Variant:
	if item is Orb:
		return {"orb": (item as Orb).kind, "count": (item as Orb).count}
	return _pack_bracer(item as Bracer) if item is Bracer else _pack_rune(item as Rune)


static func _unpack_item(data: Variant) -> RefCounted:
	if data == null:
		return null
	if data.has("orb"):
		return Orb.create(int(data["orb"]) as Orb.Kind, int(data["count"]))
	return _unpack_bracer(data) if data.has("sockets") else _unpack_rune(data)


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
		"mods": bracer.mods.map(func(mod: StatMod) -> Array: return [mod.stat, mod.kind, mod.value, mod.tag]),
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
	for mod: Array in data["mods"]:
		bracer.mods.append(StatMod.make(StringName(mod[0]), int(mod[1]) as StatMod.Kind, mod[2], StringName(mod[3])))
	for i: int in Bracer.MAX_SOCKETS:
		bracer.sockets[i] = _unpack_rune(data["sockets"][i])
	return bracer


static func _is_valid(data: Dictionary) -> bool:
	return _in_range(data.get("version"), VERSION, VERSION) and _is_number(data.get("depth")) and data.get("bracer") != null and _is_bracer(data["bracer"]) \
		and _is_list(data.get("slots"), Inventory.SLOTS, _is_item)


static func _is_item(data: Variant) -> bool:
	if data is Dictionary and data.has("orb"):
		return _in_range(data["orb"], 0, Orb.Kind.size() - 1) and _is_number(data.get("count")) and data["count"] >= 1
	return _is_bracer(data) if data is Dictionary and data.has("sockets") else _is_rune(data)


static func _is_rune(data: Variant) -> bool:
	return data == null or (data is Dictionary and data.get("id") is String and _is_number(data.get("level")))


static func _is_bracer(data: Variant) -> bool:
	if data == null:
		return true
	return data is Dictionary and data.get("title") is String \
		and _in_range(data.get("rarity"), 0, Bracer.Rarity.size() - 1) \
		and _in_range(data.get("socket_count"), 1, Bracer.MAX_SOCKETS) \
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
