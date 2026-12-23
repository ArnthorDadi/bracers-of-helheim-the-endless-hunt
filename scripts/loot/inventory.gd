class_name Inventory
extends RefCounted
## Everything the player owns. There is one of each rune: finding it again levels it up.

signal changed

const SLOTS := 24
## Embers for a bracer's third, fourth and fifth socket.
const SOCKET_COSTS := {3: 10, 4: 25, 5: 60}

## The worn one. There always is one, so it can only be swapped.
var bracer := Bracer.new()
## Worn armor by Armor.Slot. Null when he wears none there.
var armor: Array[Armor] = [null, null, null]
## Runes, bracers, armor and orbs, in any order. Null is an empty slot.
var slots: Array[RefCounted] = []
var rng := RandomNumberGenerator.new()


func _init() -> void:
	slots.resize(SLOTS)
	rng.randomize()
	bracer.socket_count = 2
	bracer.links = [Vector2i(0, 1)]
	bracer.sockets[0] = RuneLibrary.find(&"mjolnir")


## Returns a message for the player, or "" when there was no room.
func pick_up(loot: Loot) -> String:
	var message := "+ " + loot.title()
	match loot.kind:
		Loot.Kind.THREAD, Loot.Kind.EMBER:
			if not add_orbs(Orb.Kind.THREAD if loot.kind == Loot.Kind.THREAD else Orb.Kind.EMBER, 1):
				return ""
		Loot.Kind.RUNE:
			var owned := find_rune(loot.rune.id)
			if owned != null:
				owned.level += loot.rune.level
				message = "%s is now level %d!" % [owned.title, owned.level]
			elif _store(loot.rune):
				message = "New rune: %s!" % loot.rune.title
			else:
				return ""
		Loot.Kind.BRACER:
			if not _store(loot.bracer):
				return ""
		Loot.Kind.ARMOR:
			if not _store(loot.armor):
				return ""
	changed.emit()
	return message


func runes() -> Array[Rune]:
	var found: Array[Rune] = []
	for item: RefCounted in bracer.sockets + slots:
		if item is Rune:
			found.append(item)
	return found


func find_rune(id: StringName) -> Rune:
	for rune: Rune in runes():
		if rune.id == id:
			return rune
	return null


func owned_runes() -> Array[StringName]:
	var ids: Array[StringName] = []
	for rune: Rune in runes():
		ids.append(rune.id)
	return ids


## The stack of this kind, or null.
func find_orb(kind: Orb.Kind) -> Orb:
	for item: RefCounted in slots:
		if item is Orb and (item as Orb).kind == kind:
			return item
	return null


## Returns false when there is no room for a new stack.
func add_orbs(kind: Orb.Kind, count: int) -> bool:
	var stack := find_orb(kind)
	if stack != null:
		stack.count += count
		return true
	return _store(Orb.create(kind, count))


func swap_slots(a: int, b: int) -> void:
	var held := slots[a]
	slots[a] = slots[b]
	slots[b] = held
	changed.emit()


func swap_sockets(a: int, b: int) -> void:
	if a >= bracer.socket_count or b >= bracer.socket_count:
		return
	var held := bracer.sockets[a]
	bracer.sockets[a] = bracer.sockets[b]
	bracer.sockets[b] = held
	changed.emit()


## Puts the rune in a slot into a socket. A rune that was there takes its place.
func socket_rune(slot: int, socket: int) -> bool:
	if socket >= bracer.socket_count or not slots[slot] is Rune:
		return false
	var held := bracer.sockets[socket]
	bracer.sockets[socket] = slots[slot]
	slots[slot] = held
	changed.emit()
	return true


## Takes a rune out, into this slot or else the first empty one. False when there is no room.
func unsocket_rune(socket: int, slot: int = -1) -> bool:
	if slot < 0 or slots[slot] != null:
		slot = slots.find(null)
	if slot < 0 or bracer.sockets[socket] == null:
		return false
	slots[slot] = bracer.sockets[socket]
	bracer.sockets[socket] = null
	changed.emit()
	return true


## Wears the bracer in a slot. The old one takes its slot, runes move over, and any
## that don't fit need empty slots. False when there are too few.
func equip(slot: int) -> bool:
	var next := slots[slot] as Bracer
	if next == null or lost_runes(next) > slots.count(null):
		return false
	var fitted := _fit_runes(next)
	slots[slot] = bracer
	for rune: Rune in bracer.sockets:
		if rune != null and not fitted.has(rune):
			_store(rune)
	bracer.sockets.fill(null)
	bracer = next
	bracer.sockets = fitted
	changed.emit()
	return true


## Puts on the armor in a slot of the bag. What he wore there takes its place.
func wear_armor(slot: int) -> bool:
	var next := slots[slot] as Armor
	if next == null:
		return false
	slots[slot] = armor[next.slot]
	armor[next.slot] = next
	changed.emit()
	return true


## Takes armor off, into this slot of the bag or else the first empty one. False when there is no room.
func take_off(piece: Armor.Slot, slot: int = -1) -> bool:
	if slot < 0 or slots[slot] != null:
		slot = slots.find(null)
	if slot < 0 or armor[piece] == null:
		return false
	slots[slot] = armor[piece]
	armor[piece] = null
	changed.emit()
	return true


## How many worn runes have no socket in another bracer.
func lost_runes(other: Bracer) -> int:
	return _fit_runes(other).count(null) - bracer.sockets.count(null)


## How a bracer would be with the worn one's runes in it. Changes nothing.
func preview(other: Bracer) -> Bracer:
	var next := Bracer.new()
	next.title = other.title
	next.rarity = other.rarity
	next.socket_count = other.socket_count
	next.links = other.links
	next.mods = other.mods
	next.sockets = _fit_runes(other)
	return next


## Breaks the gear in a slot down into orbs. False when they would not fit.
func salvage(slot: int) -> bool:
	if not _break_down(slot):
		return false
	changed.emit()
	return true


## Slots with gear up to this rarity.
func scrap_slots(highest: Gear.Rarity) -> Array[int]:
	var found: Array[int] = []
	for i: int in SLOTS:
		if slots[i] is Gear and (slots[i] as Gear).rarity <= highest:
			found.append(i)
	return found


## Orbs of each kind that gear breaks into.
static func scrap_value(scrap: Gear) -> Dictionary:
	return {Orb.Kind.THREAD: [1, 0, 0, 1][scrap.rarity], Orb.Kind.EMBER: [0, 1, 1, 3][scrap.rarity]}


## Breaks down all gear in the bag up to this rarity. Returns how many.
func salvage_all(highest: Gear.Rarity) -> int:
	var broken := 0
	for slot: int in scrap_slots(highest):
		broken += int(_break_down(slot))
	if broken > 0:
		changed.emit()
	return broken


## Embers for one more socket on the worn bracer, or 0 when it has them all.
func socket_cost() -> int:
	return SOCKET_COSTS.get(bracer.socket_count + 1, 0)


## The new socket comes linked to the one above it. False when he can't pay.
func add_socket() -> bool:
	var embers := find_orb(Orb.Kind.EMBER)
	var cost := socket_cost()
	if cost == 0 or embers == null or embers.count < cost:
		return false
	_spend(embers, cost)
	bracer.links.append(Vector2i(bracer.socket_count - 1, bracer.socket_count))
	bracer.socket_count += 1
	changed.emit()
	return true


## Levels a rune gives to another: half its own, but at least one.
static func rune_worth(rune: Rune) -> int:
	return ceili(rune.level / 2.0)


## Whether he would have no skill left without this rune and those in `gone`.
func is_last_skill(rune: Rune, gone: Array[Rune] = []) -> bool:
	return rune.is_skill() and not runes().any(func(other: Rune) -> bool: return other != rune and other.is_skill() and not gone.has(other))


## Uses up runes from the bag to raise another. Worn runes and his last skill are left alone.
func feed_rune(target: Rune, food: Array[Rune]) -> void:
	for rune: Rune in food:
		var slot := slots.find(rune)
		if rune != target and slot >= 0 and not is_last_skill(rune):
			slots[slot] = null
			target.level += rune_worth(rune)
	changed.emit()


func _spend(orb: Orb, count: int) -> void:
	orb.count -= count
	if orb.count <= 0:
		slots[slots.find(orb)] = null


func _break_down(slot: int) -> bool:
	var scrap := slots[slot] as Gear
	if scrap == null:
		return false
	var gains := scrap_value(scrap)
	var stacks := 0
	for kind: Orb.Kind in gains:
		stacks += int(gains[kind] > 0 and find_orb(kind) == null)
	# Its own slot becomes free.
	if stacks > slots.count(null) + 1:
		return false
	slots[slot] = null
	for kind: Orb.Kind in gains:
		if gains[kind] > 0:
			add_orbs(kind, gains[kind])
	return true


## Spends one orb on gear, worn or not. False when it can't be used there.
func use_orb(kind: Orb.Kind, target: Gear, depth: int) -> bool:
	var orb := find_orb(kind)
	if orb == null or orb.problem(target) != "":
		return false
	_spend(orb, 1)
	if kind == Orb.Kind.THREAD:
		var linked := target as Bracer
		var before := linked.links.duplicate()
		while linked.links == before:
			BracerForge.reroll_links(linked, rng)
	elif target is Armor:
		ArmorForge.reroll_mods(target as Armor, depth, rng)
	else:
		BracerForge.reroll_mods(target as Bracer, depth, rng)
	changed.emit()
	return true


## The bracer and every piece of armor he has on.
func worn() -> Array[Gear]:
	var all: Array[Gear] = [bracer]
	for piece: Armor in armor:
		if piece != null:
			all.append(piece)
	return all


func stat(id: StringName, base: float) -> float:
	var mods: Array[StatMod] = []
	for gear: Gear in worn():
		mods.append_array(gear.mods)
	return StatMod.total(base, id, mods, [])


## The worn runes as they would sit in another bracer. Each keeps its socket if it can,
## and the rest fill empty ones from the top.
func _fit_runes(other: Bracer) -> Array[Rune]:
	var fitted: Array[Rune] = []
	fitted.assign(bracer.sockets.slice(0, other.socket_count))
	for rune: Rune in bracer.sockets.slice(other.socket_count):
		var free := fitted.find(null)
		if rune != null and free >= 0:
			fitted[free] = rune
	fitted.resize(Bracer.MAX_SOCKETS)
	return fitted


func _store(item: RefCounted) -> bool:
	var free := slots.find(null)
	if free >= 0:
		slots[free] = item
	return free >= 0
