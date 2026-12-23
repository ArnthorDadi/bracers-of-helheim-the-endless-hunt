class_name Inventory
extends RefCounted
## Everything the player owns. There is one of each rune: finding it again levels it up.

signal changed

const SATCHEL_SLOTS := 8
const STASH_SLOTS := 12

var bracer := Bracer.new()
var satchel: Array[Rune] = []
var stash: Array[Bracer] = []
## Rerolls links.
var threads := 0
## Rerolls bonuses.
var embers := 0
var rng := RandomNumberGenerator.new()


func _init() -> void:
	satchel.resize(SATCHEL_SLOTS)
	stash.resize(STASH_SLOTS)
	rng.randomize()
	bracer.sockets[0] = RuneLibrary.find(&"mjolnir")
	bracer.sockets[2] = RuneLibrary.find(&"jotunn")


## Returns a message for the player, or "" when there was no room.
func pick_up(loot: Loot) -> String:
	var message := "+ " + loot.title()
	match loot.kind:
		Loot.Kind.THREAD:
			threads += 1
		Loot.Kind.EMBER:
			embers += 1
		Loot.Kind.RUNE:
			var owned := find_rune(loot.rune.id)
			if owned != null:
				owned.level += loot.rune.level
				message = "%s is now level %d!" % [owned.title, owned.level]
			else:
				satchel[satchel.find(null)] = loot.rune
				message = "New rune: %s!" % loot.rune.title
		Loot.Kind.BRACER:
			var free := stash.find(null)
			if free < 0:
				return ""
			stash[free] = loot.bracer
	changed.emit()
	return message


func find_rune(id: StringName) -> Rune:
	for rune: Rune in bracer.sockets + satchel:
		if rune != null and rune.id == id:
			return rune
	return null


func owned_runes() -> Array[StringName]:
	var ids: Array[StringName] = []
	for rune: Rune in bracer.sockets + satchel:
		if rune != null:
			ids.append(rune.id)
	return ids


## Swaps two rune places. Each place is the bracer or the satchel, plus a number.
func swap_runes(a_in_bracer: bool, a: int, b_in_bracer: bool, b: int) -> void:
	if (a_in_bracer and a >= bracer.socket_count) or (b_in_bracer and b >= bracer.socket_count):
		return
	var from := bracer.sockets if a_in_bracer else satchel
	var to := bracer.sockets if b_in_bracer else satchel
	var held := from[a]
	from[a] = to[b]
	to[b] = held
	changed.emit()


## Wears a stashed bracer. Runes move over, and any that don't fit go to the satchel.
func equip(slot: int) -> void:
	var next := stash[slot]
	if next == null:
		return
	var old := bracer
	bracer = next
	stash[slot] = old
	for i: int in Bracer.MAX_SOCKETS:
		var rune := old.sockets[i]
		old.sockets[i] = null
		if rune == null:
			continue
		if i < bracer.socket_count:
			bracer.sockets[i] = rune
		else:
			satchel[satchel.find(null)] = rune
	changed.emit()


## How a stashed bracer would be with the worn one's runes in it. Changes nothing.
func preview(slot: int) -> Bracer:
	var next := Bracer.new()
	next.title = stash[slot].title
	next.rarity = stash[slot].rarity
	next.socket_count = stash[slot].socket_count
	next.links = stash[slot].links
	next.mods = stash[slot].mods
	for i: int in next.socket_count:
		next.sockets[i] = bracer.sockets[i]
	return next


## Breaks a stashed bracer down into crafting materials.
func salvage(slot: int) -> void:
	var scrap := stash[slot]
	if scrap == null:
		return
	stash[slot] = null
	threads += [1, 0, 0, 1][scrap.rarity]
	embers += [0, 1, 1, 3][scrap.rarity]
	changed.emit()


func reforge_links() -> bool:
	if threads <= 0:
		return false
	threads -= 1
	BracerForge.reroll_links(bracer, rng)
	changed.emit()
	return true


## Mythic bonuses are fixed, and normal bracers have none.
func can_reforge_mods() -> bool:
	return embers > 0 and bracer.rarity in [Bracer.Rarity.MAGIC, Bracer.Rarity.RARE]


func reforge_mods(depth: int) -> bool:
	if not can_reforge_mods():
		return false
	embers -= 1
	BracerForge.reroll_mods(bracer, depth, rng)
	changed.emit()
	return true


func stat(id: StringName, base: float) -> float:
	return StatMod.total(base, id, bracer.mods, [])
