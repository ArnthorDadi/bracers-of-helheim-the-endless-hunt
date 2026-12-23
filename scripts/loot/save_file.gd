class_name SaveFile
extends RefCounted
## Writes the inventory and depth to disk as JSON, and reads them back.
## Runes are stored by id and level, so changes in RuneLibrary reach old saves.

enum Result { LOADED, MISSING, BROKEN }

const VERSION := 1


## Returns false when the file could not be written.
static func write(path: String, inventory: Inventory, depth: int) -> bool:
	var data := {
		"version": VERSION,
		"depth": depth,
		"threads": inventory.threads,
		"embers": inventory.embers,
		"bracer": _pack_bracer(inventory.bracer),
		"satchel": inventory.satchel.map(_pack_rune),
		"stash": inventory.stash.map(_pack_bracer),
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
	inventory.threads = int(data["threads"])
	inventory.embers = int(data["embers"])
	inventory.bracer = _unpack_bracer(data["bracer"])
	for i: int in Inventory.SATCHEL_SLOTS:
		inventory.satchel[i] = _unpack_rune(data["satchel"][i])
	for i: int in Inventory.STASH_SLOTS:
		inventory.stash[i] = _unpack_bracer(data["stash"][i])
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
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or not _is_valid(json.data):
		return {}
	return json.data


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
	return data.get("version") == VERSION and _is_number(data.get("depth")) and _is_number(data.get("threads")) \
		and _is_number(data.get("embers")) and data.get("bracer") != null and _is_bracer(data["bracer"]) \
		and _is_list(data.get("satchel"), Inventory.SATCHEL_SLOTS, _is_rune) \
		and _is_list(data.get("stash"), Inventory.STASH_SLOTS, _is_bracer)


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
