class_name Inventory
extends RefCounted
## Everything the player owns. There is one of each rune: finding it again levels it up.

signal changed
## He holds a joined gift he never held on any hunt before.
signal gift_found(blessing: int)
## Apart from `changed`, since coins come in often and change nothing else.
signal gold_changed

## In the bag, and in each tab of the stash.
const SLOTS := 24
## Gold for the second tab of the stash and each after it.
const TAB_COSTS: Array[int] = [300, 700, 1500, 3000, 6000]
## Gold for one orb at the forge, by Orb.Kind.
const WIN_SOULS := 5
const SKILL_PRICE := 12
const SUPPORT_PRICE := 6
const ORB_PRICES: Array[int] = [40, 60, 90]
## Embers for a bracer's third, fourth and fifth socket.
const SOCKET_COSTS := {3: 10, 4: 25, 5: 60}

## The worn one. There always is one, so it can only be swapped.
var bracer := Bracer.new():
	set(value):
		bracer = value
		bless()
## Who he met on the way to each stage of this hunt: MapOffer.MET_SMITH and MET_SHRINE added up, by stage. Gone with the hunt.
var road: Dictionary[int, int] = {}
## Worn armor by Armor.Slot. Null when he wears none there.
var armor: Array[Armor] = [null, null, null]
## Runes, bracers, armor and orbs, in any order. Null is an empty slot.
var slots: Array[RefCounted] = []
## The chest at home. Each tab is a list like `slots`.
var stash: Array[Array] = []
var gold := 0
## Titles of the enemy tips he has been shown. Kept here so they are saved with his things.
var met: Array[String] = []
## What he has set out to do. Kept here so it is saved with his things.
var deeds := Deeds.new()
## The best he has done on one cleared map: most kills, longest streak, and fewest seconds. 0 for none yet.
## And over all hunts: how many ended, how many were won, and the deepest stage cleared.
## Renown for the first time an end boss falls.
const TROPHY_RENOWN := 3
## How often each end boss has fallen to him, in the order of Level.BOSSES. Kept through every fall.
var trophies: Array[int] = [0, 0, 0]
## The joined gifts he has held on any hunt, in the order he first found them. No fall takes the memory.
var found: Array[int] = []
## The end boss of the hunt he won last, and whether that was its first fall. For the win screen; not saved.
## Oaths sworn for this hunt, as rows of Oaths.ALL, and the most ever kept in one won hunt.
var oaths: Array[int] = []
var most_oaths := 0
## How many the last won hunt kept, and what they paid: for the win screen.
var oaths_kept := 0
var oath_renown := 0
var last_trophy := -1
var trophy_is_new := false
## Which end bosses he has slain behind a cursed door, 1 or 0 each: the harder trophy, once the plain ones are his.
var cursed_trophies: Array[int] = [0, 0, 0]
## His own cairn: the stage whose door it stands on in hunts to come (0: none), the gift it keeps for him,
## and who felled him there. It stands until he takes its door or falls again with a gift to leave.
var grave_stage := 0
var grave_gift := -1
var grave_by := ""
## Renown for the first time an end boss falls behind a cursed door.
const CURSED_RENOWN := 5
## Whether the last win took such a trophy.
var trophy_is_cursed := false
var records := {"kills": 0, "streak": 0, "time": 0, "runs": 0, "wins": 0, "deepest": 0}
## Taken from the bosses he fells, and spent at the well. They outlast every hunt.
var souls := 0
## What the souls have bought. They outlast every hunt too.
var boons := Boons.new()
## Whether the hunt that just ended cleared more stages than any before it. Not saved.
var went_deeper := false
## Gifts of the gods, held until the hunt ends.
var blessings := Blessings.new()
var artifacts := Artifacts.new()
## The levels of this hunt and the rises he chose. A fall takes them.
var growth := Growth.new()
## Earned by deeds, and spent at the rune stone. It outlasts every hunt.
var renown := 0
## Ids of the runes he knows. Only these are found on a hunt. They outlast every hunt too.
var known: Array[StringName] = RuneLibrary.STARTING.duplicate()
## Items in the bag he has not looked at yet. Not saved.
var fresh: Array[RefCounted] = []
var rng := RandomNumberGenerator.new()


func _init() -> void:
	slots.resize(SLOTS)
	stash = [empty_tab()]
	rng.randomize()
	bracer.socket_count = 2
	bracer.links = [Vector2i(0, 1)]
	bracer.sockets[0] = RuneLibrary.find(&"mjolnir")


## Returns a message for the player, or "" when there was no room.
func pick_up(loot: Loot) -> String:
	# There is no bag: gear and a rune he does not have go on or into the bracer, or are not taken.
	if loot.gear() != null or (loot.kind == Loot.Kind.RUNE and find_rune(loot.rune.id) == null):
		return take_found(loot)
	return stow(loot)


## The old bag's way: gear and runes laid in the store. Nothing in the game calls it for them any more;
## the checks of what is left of the bag's screen do, and it goes when they go.
func stow(loot: Loot) -> String:
	var message := "+ " + loot.title()
	match loot.kind:
		Loot.Kind.THREAD, Loot.Kind.EMBER, Loot.Kind.AWL:
			if not add_orbs(Loot.ORBS[loot.kind], 1):
				return ""
		Loot.Kind.RUNE:
			var owned := find_rune(loot.rune.id)
			if owned != null:
				owned.level += loot.rune.level
				message = "%s is now level %d!%s" % [owned.title, owned.level, "" if runes().has(owned) else " (in your stash)"]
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
	for item: RefCounted in [loot.rune, loot.gear()]:
		if item != null and slots.has(item):
			fresh.append(item)
	changed.emit()
	return message


## Why a thing on the ground is not for him, or "" when he would take it. There is no bag: gear goes
## on only when it betters what he wears, and a rune only when it grows one he has or finds a socket.
func why_left(loot: Loot) -> String:
	match loot.kind:
		Loot.Kind.RUNE:
			if find_rune(loot.rune.id) == null and open_socket_for(loot.rune) < 0:
				return "No socket for %s." % loot.rune.title
		Loot.Kind.BRACER:
			if preview(loot.bracer).power() <= bracer.power():
				return "Your bracer is the better one."
		Loot.Kind.ARTIFACT:
			if artifacts.has(loot.artifact):
				return "You hold %s already." % Artifacts.title(loot.artifact)
		Loot.Kind.ARMOR:
			var worn := armor[loot.armor.slot]
			if worn != null and loot.armor.grade <= worn.grade:
				return "Your %s is as good." % Armor.NAMES[loot.armor.slot].to_lower()
	return ""


## An artifact is his for the whole hunt: nothing is replaced, and his skills have it at once.
func take_artifact(id: StringName) -> String:
	if artifacts.has(id) or Artifacts.row(id).is_empty():
		return ""
	artifacts.take(id)
	bless()
	changed.emit()
	return "%s is yours" % Artifacts.title(id)


## So no pick offers one he holds or the same one twice: such a one becomes another he lacks, or an
## ember once he holds them all.
func fresh_artifacts(prizes: Array[Loot], rng: RandomNumberGenerator) -> void:
	var seen: Array[StringName] = []
	for i: int in prizes.size():
		if prizes[i].kind != Loot.Kind.ARTIFACT:
			continue
		if artifacts.has(prizes[i].artifact) or seen.has(prizes[i].artifact):
			var left := artifacts.open(seen)
			prizes[i] = Loot.of(Loot.Kind.EMBER) if left.is_empty() else Loot.of_artifact(left[rng.randi() % left.size()])
		if prizes[i].kind == Loot.Kind.ARTIFACT:
			seen.append(prizes[i].artifact)


## Takes a thing from the ground. Gear goes on at once and what he wore is destroyed; a rune grows one
## he has or goes into the bracer; orbs are counted. "" when it is left where it lies: see `why_left`.
func take_found(loot: Loot) -> String:
	if why_left(loot) != "":
		return ""
	if loot.kind == Loot.Kind.ARTIFACT:
		return take_artifact(loot.artifact)
	if loot.gear() != null:
		return replace_with(loot)
	if loot.kind == Loot.Kind.RUNE:
		return take_rune(loot)
	return pick_up(loot)


func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit()


static func empty_tab() -> Array[RefCounted]:
	var tab: Array[RefCounted] = []
	tab.resize(SLOTS)
	return tab


## Gold for the next tab, or 0 when he has them all.
func tab_cost() -> int:
	var bought := stash.size() - 1
	return TAB_COSTS[bought] if bought < TAB_COSTS.size() else 0


## A hunt ended at `stage`, which he had cleared or not. Only what he has learned is counted here;
## what he carries goes with `new_run`.
func end_run(stage: int, won: bool) -> void:
	# Below the last map the hunt is already won and counted.
	if not Run.is_depths(stage):
		records["runs"] += 1
		records["wins"] += int(won)
	var cleared := stage if won else stage - 1
	went_deeper = cleared > int(records["deepest"])
	records["deepest"] = maxi(records["deepest"], cleared)
	changed.emit()


## Souls for the boss of a stage: more from the deeper ones, and a handful on top for the last.
static func souls_for(stage: int) -> int:
	return 1 + stage / 3 + (WIN_SOULS if Run.is_last(stage) else 0)


func earn_souls(count: int) -> void:
	souls += count
	changed.emit()


## Swears an oath, or takes it back. Only before the hunt begins.
func swear(oath: int) -> void:
	if oaths.has(oath):
		oaths.erase(oath)
	else:
		oaths.append(oath)
	changed.emit()


## The hunt is won with these oaths unbroken: they pay.
func keep_oaths() -> void:
	oaths_kept = oaths.size()
	oath_renown = Oaths.renown(oaths)
	most_oaths = maxi(most_oaths, oaths_kept)
	if oath_renown > 0:
		earn_renown(oath_renown)


## An end boss fell. The first fall of each pays renown; returns whether this was it.
## Behind a `cursed` door the first fall pays once more, whenever it comes.
func take_trophy(ender: int, cursed := false) -> bool:
	if ender < 0 or ender >= trophies.size():
		return false
	trophies[ender] += 1
	last_trophy = ender
	trophy_is_new = trophies[ender] == 1
	trophy_is_cursed = cursed and cursed_trophies[ender] == 0
	if trophies[ender] == 1:
		earn_renown(TROPHY_RENOWN)
	if trophy_is_cursed:
		cursed_trophies[ender] = 1
		earn_renown(CURSED_RENOWN)
	changed.emit()
	return trophies[ender] == 1


func earn_renown(count: int) -> void:
	renown += count
	changed.emit()


## Renown to carve a rune he does not know. A skill is worth two supports.
static func rune_price(rune: Rune) -> int:
	return SKILL_PRICE if rune.is_skill() else SUPPORT_PRICE


## Carves a rune into the stone, if he has the renown and does not know it.
func learn_rune(id: StringName) -> bool:
	var rune := RuneLibrary.find(id)
	if rune == null or known.has(id) or renown < rune_price(rune):
		return false
	renown -= rune_price(rune)
	known.append(id)
	changed.emit()
	return true


## One more rank of a boon, if he has the souls and there is a rank left.
func buy_boon(boon: int) -> bool:
	var price := boons.cost(boon)
	if price == 0 or souls < price:
		return false
	souls -= price
	boons.ranks[boon] += 1
	bless()
	changed.emit()
	return true


## Takes a gift of the gods for the rest of the hunt.
func take_blessing(blessing: int) -> void:
	blessings.taken.append(blessing)
	if Blessings.is_joined(blessing) and not found.has(blessing):
		found.append(blessing)
		gift_found.emit(blessing)
	bless()
	changed.emit()


## He chooses a rise for a level he reached.
func take_rise(rise: int) -> void:
	growth.take(rise)
	bless()
	changed.emit()


## Hands the worn bracer his boons, blessings and rises, so his skills have them.
func bless() -> void:
	bracer.boons = boons.mods() + blessings.mods() + growth.mods() + artifacts.mods()


## He falls on this stage: his cairn will stand there, keeping the last plain gift he took. With no such
## gift there is nothing to keep, and an older cairn stays where it is.
func raise_cairn(stage: int, by: String) -> void:
	var would := cairn_for(stage)
	if would.is_empty():
		return
	grave_stage = would[0]
	grave_gift = would[1]
	grave_by = by


## The cairn a fall on this stage leaves: [the stage it stands on, the gift it keeps], or nothing.
func cairn_for(stage: int) -> Array[int]:
	var plain: Array[int] = blessings.taken.filter(func(gift: int) -> bool: return not Blessings.is_joined(gift) and not Blessings.is_runed(gift))
	if plain.is_empty() or Run.is_depths(stage):
		return []
	# Doors are only chosen from the second stage to the one before the end boss.
	return [clampi(stage, 2, Run.LENGTH - 1), plain.back()]


## He has taken what his cairn kept.
func empty_cairn() -> void:
	grave_stage = 0
	grave_gift = -1
	grave_by = ""


## What he owns as a new hunt begins: nothing he wore or carried, everything he has learned.
func after_run() -> Inventory:
	var next := Inventory.new()
	next.grave_stage = grave_stage
	next.grave_gift = grave_gift
	next.grave_by = grave_by
	next.met = met
	next.deeds = deeds
	next.records = records
	next.trophies = trophies
	next.found = found
	next.last_trophy = last_trophy
	next.trophy_is_new = trophy_is_new
	# Oaths stand from hunt to hunt until he takes them back at the map table.
	next.oaths = oaths.duplicate()
	next.most_oaths = most_oaths
	next.oaths_kept = oaths_kept
	next.oath_renown = oath_renown
	next.cursed_trophies = cursed_trophies
	next.trophy_is_cursed = trophy_is_cursed
	next.souls = souls
	next.renown = renown
	next.known = known
	next.boons = boons
	next.bless()
	return next


## Takes everything he wore and carried. Nothing survives a hunt.
func new_run() -> void:
	var next := after_run()
	bracer = next.bracer
	armor = next.armor
	slots = next.slots
	stash = next.stash
	gold = next.gold
	blessings = next.blessings
	artifacts = next.artifacts
	growth = next.growth
	bless()
	fresh.clear()
	gold_changed.emit()
	changed.emit()


## A map was cleared. Returns which records it beat, and keeps the new ones.
## The first clear sets them all and beats none, so the word means something.
func beat(kills: int, streak: int, seconds: int) -> Array[String]:
	var beaten: Array[String] = []
	var first: bool = records["time"] == 0
	for key: String in ["kills", "streak"]:
		var now: int = kills if key == "kills" else streak
		if now > records[key]:
			records[key] = now
			if not first:
				beaten.append(key)
	seconds = maxi(1, seconds)
	if first or seconds < records["time"]:
		records["time"] = seconds
		if not first:
			beaten.append("time")
	changed.emit()
	return beaten


## One orb for gold. False when he cannot pay, or has no room for it.
func buy_orb(kind: Orb.Kind) -> bool:
	if gold < ORB_PRICES[kind] or not add_orbs(kind, 1):
		return false
	gold -= ORB_PRICES[kind]
	gold_changed.emit()
	changed.emit()
	return true


func buy_tab() -> bool:
	var cost := tab_cost()
	if cost == 0 or gold < cost:
		return false
	gold -= cost
	stash.append(empty_tab())
	changed.emit()
	return true


## Moves an item between or within the bag and tabs of the stash, to slot `b` or else the first empty one.
## What was there comes back. Orbs join a stack of their kind. False when there is no room.
func move_item(from: Array, a: int, to: Array, b: int = -1) -> bool:
	var item: RefCounted = from[a]
	if item == null or (is_same(from, to) and a == b):
		return false
	if takes_last_skill(from, a, to, b):
		return false
	var other: RefCounted = to[b] if b >= 0 else null
	var stack := _stack_in(to, item)
	if stack != null and stack != item and (not is_same(from, to) or stack == other):
		stack.count += (item as Orb).count
		from[a] = null
	else:
		if b < 0:
			b = to.find(null)
		if b < 0:
			return false
		to[b] = item
		from[a] = null
		var old_stack := _stack_in(from, other)
		if old_stack != null:
			old_stack.count += (other as Orb).count
		else:
			from[a] = other
	fresh.erase(item)
	changed.emit()
	return true


## Whether this move would leave his only skill in the stash. Swapping it for another skill is fine.
func takes_last_skill(from: Array, a: int, to: Array, b: int = -1) -> bool:
	if is_same(from, slots) == is_same(to, slots):
		return false
	var other: RefCounted = to[b] if b >= 0 else null
	var leaving: RefCounted = from[a] if is_same(from, slots) else other
	var coming: RefCounted = other if is_same(from, slots) else from[a]
	return leaving is Rune and is_last_skill(leaving as Rune) and not (coming is Rune and (coming as Rune).is_skill())


static func _stack_in(list: Array, item: RefCounted) -> Orb:
	if item is Orb:
		for one: RefCounted in list:
			if one is Orb and (one as Orb).kind == (item as Orb).kind:
				return one
	return null


func toggle_lock(gear: Gear) -> void:
	gear.locked = not gear.locked
	changed.emit()


## How much more attack power another bracer would give with his runes in it. In percent.
func gain(other: Bracer) -> int:
	var power := bracer.power()
	return 0 if power <= 0.0 else roundi(100.0 * (preview(other).power() / power - 1.0))


## Worn and in the bag, so without those in the stash.
func runes() -> Array[Rune]:
	var found: Array[Rune] = []
	for item: RefCounted in bracer.sockets + slots:
		if item is Rune:
			found.append(item)
	return found


## Also those in the stash. A second one must never turn up.
func all_runes() -> Array[Rune]:
	var found := runes()
	for tab: Array in stash:
		for item: RefCounted in tab:
			if item is Rune:
				found.append(item)
	return found


## The empty socket a new rune would take and work in at once: any, for a skill when he has none, or for
## a support while fewer than four feed his skill. -1 when it would lie idle there, or none is empty.
func open_socket_for(rune: Rune) -> int:
	if rune.is_skill() and bracer.main_rune() != null:
		return -1
	if not rune.is_skill() and bracer.supports().size() >= Bracer.MOST_SUPPORTS:
		return -1
	return bracer.first_empty()


## The supports one of which a new support must replace, for it has no socket of its own: four feed
## his skill already, or no socket is empty. None when it needs no such place.
func swap_choices(rune: Rune) -> Array[Rune]:
	if rune.is_skill() or find_rune(rune.id) != null or open_socket_for(rune) >= 0:
		return []
	return bracer.supports()


## A rune taken from a chest's or a boss's three. One he has grows. A skill rune takes the place of the
## one he casts, which is destroyed, as gear is. A support that would work at once goes straight into the
## bracer; with no socket for it, it takes the place of `replaced`, one of his supports, which is destroyed
## (the lowest of them when none is named). Any other is picked up as from the ground. "" when the bag has
## no room.
func take_rune(loot: Loot, replaced: Rune = null) -> String:
	if find_rune(loot.rune.id) != null:
		return pick_up(loot)
	var cast := bracer.main_rune()
	if loot.rune.is_skill() and cast != null:
		bracer.sockets[bracer.sockets.find(cast)] = loot.rune
		changed.emit()
		return "%s replaces %s" % [loot.rune.title, cast.title]
	var choices := swap_choices(loot.rune)
	if not choices.is_empty():
		if not choices.has(replaced):
			replaced = choices[0]
			for rune: Rune in choices:
				if rune.level < replaced.level:
					replaced = rune
		bracer.sockets[bracer.sockets.find(replaced)] = loot.rune
		changed.emit()
		return "%s replaces %s" % [loot.rune.title, replaced.title]
	if open_socket_for(loot.rune) < 0:
		return pick_up(loot)
	bracer.sockets[open_socket_for(loot.rune)] = loot.rune
	changed.emit()
	return "New rune, socketed: %s!" % loot.rune.title


## What taking this rune would do, in a line, for one who must choose.
func rune_fate(rune: Rune) -> String:
	var owned := find_rune(rune.id)
	if owned != null:
		return "You have it: it becomes level %d." % (owned.level + rune.level)
	var cast := bracer.main_rune()
	# A support only feeds the skills it is made for: said before he pays for it.
	var unfed := "" if rune.is_skill() or cast == null or rune.supports(cast) else " It does not feed %s." % cast.title
	if open_socket_for(rune) >= 0:
		if unfed != "":
			return "Goes into an empty socket.%s" % unfed
		return "Goes into an empty socket%s." % ("" if rune.is_skill() or cast == null else " and feeds %s" % cast.title)
	if rune.is_skill():
		var idle: PackedStringArray = []
		for support: Rune in bracer.supports():
			if not support.supports(rune):
				idle.append(support.title)
		return "Taking it destroys %s, which you cast now.%s" % [cast.title, "" if idle.is_empty() else " %s will not feed it." % " and ".join(idle)]
	if not swap_choices(rune).is_empty():
		return "Replaces one of your supports, which is destroyed: you choose which.%s" % unfed
	return "Goes to your bag: %s." % ("four supports already feed your skill" if bracer.supports().size() >= Bracer.MOST_SUPPORTS else "no socket is empty")


func find_rune(id: StringName) -> Rune:
	for rune: Rune in all_runes():
		if rune.id == id:
			return rune
	return null


func owned_runes() -> Array[StringName]:
	var ids: Array[StringName] = []
	for rune: Rune in all_runes():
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


## Destroys the support rune in a socket: there is no bag to take it out into. False for an empty
## socket and for a skill rune, which only another skill rune replaces.
func destroy_support(socket: int) -> bool:
	var rune := bracer.sockets[socket] if socket < bracer.socket_count else null
	if rune == null or rune.is_skill():
		return false
	bracer.sockets[socket] = null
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


## Gear out of a chest goes on at once, and what he wore in its place is destroyed. Runes that find no
## socket in a new bracer are destroyed with it, never the one he casts. Anything else is picked up.
## Returns words for it.
func replace_with(loot: Loot) -> String:
	if loot.kind == Loot.Kind.ARMOR:
		var old := armor[loot.armor.slot]
		armor[loot.armor.slot] = loot.armor
		changed.emit()
		return "Now wearing %s" % loot.armor.title if old == null else "%s replaces %s" % [loot.armor.title, old.title]
	if loot.kind == Loot.Kind.BRACER:
		var old_title := bracer.title
		var fitted := _fit_runes(loot.bracer)
		bracer = loot.bracer
		bracer.sockets = fitted
		changed.emit()
		return "%s replaces %s" % [bracer.title, old_title]
	return pick_up(loot)


## The slot of the lowest piece he wears, a bare slot before any piece. -1 when all three are the best there is.
func worst_armor() -> int:
	var worst := -1
	var lowest := int(Armor.Grade.S)
	for piece: int in armor.size():
		var grade := -1 if armor[piece] == null else int(armor[piece].grade)
		if grade < lowest:
			lowest = grade
			worst = piece
	return worst


## The smith's work: the lowest piece he wears is made a grade better, and a bare slot gets its first piece.
## Returns what it was called and what it is called now, or nothing when there was nothing to better.
func smith_work() -> Array[String]:
	var worst := worst_armor()
	if worst < 0:
		return []
	var old := armor[worst]
	var grade := 0 if old == null else int(old.grade) + 1
	armor[worst] = ArmorForge.make(worst as Armor.Slot, grade as Armor.Grade)
	changed.emit()
	return ["" if old == null else old.title, armor[worst].title]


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
	next.boons = bracer.boons
	next.sockets = _fit_runes(other)
	return next


## Breaks the gear in a slot down into orbs. False when they would not fit.
func salvage(slot: int) -> bool:
	if not _break_down(slot):
		return false
	changed.emit()
	return true


## Slots with gear up to this rarity that is not locked.
func scrap_slots(highest: Gear.Rarity) -> Array[int]:
	var found: Array[int] = []
	for i: int in SLOTS:
		if slots[i] is Gear and (slots[i] as Gear).rarity <= highest and not (slots[i] as Gear).locked:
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


## A socket for nothing, linked like a bought one. False when the bracer has them all.
func grant_socket() -> bool:
	if bracer.socket_count >= Bracer.MAX_SOCKETS:
		return false
	bracer.links.append(Vector2i(bracer.socket_count - 1, bracer.socket_count))
	bracer.socket_count += 1
	changed.emit()
	return true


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


## Whether he would have no skill left without this rune and those in `gone`.
func is_last_skill(rune: Rune, gone: Array[Rune] = []) -> bool:
	return rune.is_skill() and not runes().any(func(other: Rune) -> bool: return other != rune and other.is_skill() and not gone.has(other))


func _spend(orb: Orb, count: int) -> void:
	orb.count -= count
	if orb.count <= 0:
		slots[slots.find(orb)] = null


func _break_down(slot: int) -> bool:
	var scrap := slots[slot] as Gear
	# Its own slot becomes free.
	if scrap == null or scrap.locked or not _fits_orbs(scrap_value(scrap), slots.count(null) + 1):
		return false
	slots[slot] = null
	fresh.erase(scrap)
	_gain_orbs(scrap_value(scrap))
	return true


func _fits_orbs(gains: Dictionary, free: int) -> bool:
	var stacks := 0
	for kind: Orb.Kind in gains:
		stacks += int(gains[kind] > 0 and find_orb(kind) == null)
	return stacks <= free


func _gain_orbs(gains: Dictionary) -> void:
	for kind: Orb.Kind in gains:
		if gains[kind] > 0:
			add_orbs(kind, gains[kind])


## Spends one orb on gear, worn or not. False when it can't be used there.
func use_orb(kind: Orb.Kind, target: Gear, depth: int) -> bool:
	var orb := find_orb(kind)
	if orb == null or orb.problem(target) != "":
		return false
	if kind == Orb.Kind.AWL:
		if not _reroll_sockets(target as Bracer):
			return false
		_spend(orb, 1)
		changed.emit()
		return true
	_spend(orb, 1)
	if kind == Orb.Kind.THREAD:
		var linked := target as Bracer
		var before := linked.links.duplicate()
		while linked.links == before:
			BracerForge.reroll_links(linked, rng)
	elif target is Armor:
		ArmorForge.reroll(target as Armor, rng)
	else:
		BracerForge.reroll_mods(target as Bracer, depth, rng)
	changed.emit()
	return true


## An awl's work: another number of sockets, two to the most there is, never what it had. Runes move up
## into the sockets that are left, and those that find none are destroyed, never the one he casts.
func _reroll_sockets(target: Bracer) -> bool:
	var count := target.socket_count
	while count == target.socket_count:
		count = rng.randi_range(2, Bracer.MAX_SOCKETS)
	target.sockets = _squeezed(target.sockets, count)
	target.socket_count = count
	BracerForge.reroll_links(target, rng)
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
	mods.append_array(boons.mods())
	mods.append_array(blessings.mods())
	mods.append_array(artifacts.mods())
	mods.append_array(growth.mods())
	return StatMod.total(base, id, mods, [])


## The worn runes as they would sit in another bracer. Each keeps its socket if it can,
## and the rest fill empty ones from the top.
func _fit_runes(other: Bracer) -> Array[Rune]:
	return _squeezed(bracer.sockets, other.socket_count)


## These runes in fewer sockets: each keeps its socket if it can, the rest fill empty ones from the top,
## and what finds none is left out. The skill rune he casts is never left out: it takes the last support's place.
static func _squeezed(sockets: Array[Rune], count: int) -> Array[Rune]:
	var fitted: Array[Rune] = []
	fitted.assign(sockets.slice(0, count))
	for rune: Rune in sockets.slice(count):
		var free := fitted.find(null)
		if rune != null and free >= 0:
			fitted[free] = rune
	var cast: Rune = null
	for rune: Rune in sockets:
		if cast == null and rune != null and rune.is_skill():
			cast = rune
	if cast != null and not fitted.has(cast):
		var last := count - 1
		for socket: int in count:
			if fitted[socket] != null and not fitted[socket].is_skill():
				last = socket
		fitted[last] = cast
	fitted.resize(Bracer.MAX_SOCKETS)
	return fitted


func _store(item: RefCounted) -> bool:
	var free := slots.find(null)
	if free >= 0:
		slots[free] = item
	return free >= 0


## True the first time, and only then.
func meet(kind: String) -> bool:
	if met.has(kind):
		return false
	met.append(kind)
	changed.emit()
	return true
