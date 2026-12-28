class_name Inventory
extends RefCounted
## Everything the player owns. There is one of each rune: finding it again levels it up.

signal changed
## He holds a joined gift he never held on any hunt before.
signal gift_found(blessing: int)
## Apart from `changed`, since coins come in often and change nothing else.
signal gold_changed

## In the bag.
const SLOTS := 24
## Gold for one orb at the forge, by Orb.Kind.
const WIN_SOULS := 5
const SKILL_PRICE := 12
const SUPPORT_PRICE := 6
const ORB_PRICES: Array[int] = [40, 60, 90]

## The worn one. There always is one, so it can only be swapped.
var bracer := Bracer.new():
	set(value):
		bracer = value
		bless()
## Who he met on the way to each stage of this hunt: MapOffer.MET_SMITH and MET_SHRINE added up, by stage. Gone with the hunt.
var road: Dictionary[int, int] = {}
## Runes, bracers and orbs, in any order. Null is an empty slot.
var slots: Array[RefCounted] = []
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
## The hunt's map is laid out from this. 0 until a hunt has one.
var hunt_seed := 0
## The column of the door he took at every stage begun, the first first. -1 where it is not known.
var hunt_path: Array[int] = []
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
## The checks' switch, like Menace.calm(): a hunt then begins with the plain bracer, so what a skill
## does is measured without a named bracer's bonuses on top.
static var plain_start := false
## Another switch of the checks: a hunt then begins with its bracer awake, two sockets and one link, as
## before it slept. Most checks are about a fight or a screen, not about how a hunt begins.
static var awake_start := false
var known: Array[StringName] = RuneLibrary.STARTING.duplicate()
## The skill rune every hunt begins with, chosen at the rune stone. It outlasts every hunt too.
var main_rune: StringName = &"mjolnir"
var rng := RandomNumberGenerator.new()


func _init() -> void:
	slots.resize(SLOTS)
	rng.randomize()
	# Asleep: one socket, for the skill rune. The first boss to fall wakes it.
	bracer.socket_count = 2 if awake_start else Bracer.ASLEEP_SOCKETS
	bracer.pack_links()
	bracer.sockets[0] = RuneLibrary.find(&"mjolnir")


## Returns a message for the player, or "" when there was no room.
func pick_up(loot: Loot) -> String:
	# There is no bag: gear and a rune he does not have go on or into the bracer, or are not taken.
	if loot.gear() != null or (loot.kind == Loot.Kind.RUNE and find_rune(loot.rune.id) == null):
		return take_found(loot)
	return stow(loot)


## What needs no place on the arm: an orb joins its counter, and a rune he already has grows by its
## levels. Gear and a rune he does not have are never stored: "" for them, as for an orb with no room.
func stow(loot: Loot) -> String:
	var message := "+ " + loot.title()
	match loot.kind:
		Loot.Kind.THREAD, Loot.Kind.EMBER, Loot.Kind.AWL:
			if not add_orbs(Loot.ORBS[loot.kind], 1):
				return ""
		Loot.Kind.RUNE:
			var owned := find_rune(loot.rune.id)
			if owned == null:
				return ""
			owned.level += loot.rune.level
			message = "%s is now level %d!" % [owned.title, owned.level]
		Loot.Kind.BRACER:
			return ""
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
	return ""


## An artifact is his for the whole hunt: nothing is replaced, and his skills have it at once.
func take_artifact(id: StringName) -> String:
	if artifacts.has(id) or Artifacts.row(id).is_empty():
		return ""
	artifacts.take(id)
	bless()
	changed.emit()
	return "%s is yours" % Artifacts.title(id)


## So no pick offers one he holds, the same one twice, or one that does nothing for the skill he carries:
## such a one becomes another he lacks, or an ember once none is left.
func fresh_artifacts(prizes: Array[Loot], rng: RandomNumberGenerator) -> void:
	var seen: Array[StringName] = []
	var carried: Array[StringName] = []
	for spec: SkillSpec in bracer.resolve():
		carried.append(spec.rune.id)
	var fitting := func(id: StringName) -> bool: return Artifacts.fits(id, carried)
	for i: int in prizes.size():
		if prizes[i].kind != Loot.Kind.ARTIFACT:
			continue
		if not Artifacts.can_be_found(prizes[i].artifact) or artifacts.has(prizes[i].artifact) or seen.has(prizes[i].artifact) or not fitting.call(prizes[i].artifact):
			var left := artifacts.open(seen).filter(fitting)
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


## Makes a skill rune he knows the one his hunts begin with. Done in the hall, where the bracer of the
## next hunt holds nothing but its main rune: that rune is changed for the new one.
func choose_main(id: StringName) -> bool:
	var rune := RuneLibrary.find(id)
	if rune == null or not rune.is_skill() or not known.has(id):
		return false
	main_rune = id
	RuneLibrary.main = id
	var worn := bracer.main_rune()
	if worn == null or worn.id != id:
		var socket := maxi(bracer.sockets.find(worn), 0) if worn != null else 0
		bracer.sockets[socket] = rune
	changed.emit()
	return true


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


## What a merchant pays for a support rune out of his bracer, and for a side weapon: more for each level.
const SELL_SUPPORT := 40
const SELL_SUPPORT_LEVEL := 15
const SELL_SIDE := 30
const SELL_SIDE_LEVEL := 20
const SELL_EVOLVED := 50


func support_worth(rune: Rune) -> int:
	return SELL_SUPPORT + SELL_SUPPORT_LEVEL * (rune.level - 1)


func side_worth(rise: int) -> int:
	return SELL_SIDE + SELL_SIDE_LEVEL * (growth.held(rise) - 1) + (SELL_EVOLVED if growth.is_evolved(rise) else 0)


## Sells the support rune in a socket: it is gone, its socket stays open for the next, and he is paid.
## Returns the gold, or 0 for an empty socket and for a skill rune.
func sell_support(socket: int) -> int:
	var rune := bracer.sockets[socket] if socket >= 0 and socket < bracer.socket_count else null
	if rune == null or rune.is_skill():
		return 0
	var gold_for_it := support_worth(rune)
	if not destroy_support(socket):
		return 0
	add_gold(gold_for_it)
	# Once more, with the gold his: what is saved on a change holds both sides of the trade.
	changed.emit()
	return gold_for_it


## Sells a side weapon he holds, whatever its level: it fires no more, and one more can be taken in its place.
## Returns the gold, or 0 when it is not his.
func sell_side(rise: int) -> int:
	if growth.held(rise) == 0 or not Growth.is_side(rise):
		return 0
	var gold_for_it := side_worth(rise)
	if not growth.drop(rise):
		return 0
	add_gold(gold_for_it)
	bless()
	changed.emit()
	return gold_for_it


## A rest site's work on a rune in his bracer: one level more.
func raise_rune(rune: Rune) -> bool:
	if rune == null or not bracer.sockets.slice(0, bracer.socket_count).has(rune):
		return false
	rune.level += 1
	bless()
	changed.emit()
	return true


## A rest site's work on a side weapon he holds: one level more. False at its highest.
func raise_side(rise: int) -> bool:
	if not growth.raise(rise):
		return false
	bless()
	changed.emit()
	return true


## He chooses a rise for a level he reached.
func take_rise(rise: int) -> void:
	growth.take(rise)
	bless()
	changed.emit()


## His side weapons as they fire: each alone, with what he himself gives every skill and no support rune,
## at the share of its power its level gives. One that is his main rune now stays silent.
func side_specs() -> Array[SkillSpec]:
	var specs: Array[SkillSpec] = []
	var worn := bracer.main_rune()
	for rise: int in growth.sides():
		var rune := Growth.side_rune(rise)
		if rune == null or (worn != null and worn.id == rune.id):
			continue
		var spec := SkillSpec.build(rune, [] as Array[Rune], bracer.skill_mods() + growth.evolved_mods(rise))
		var share := Growth.EVOLVED_POWER if growth.is_evolved(rise) else Growth.side_power(growth.held(rise))
		# Held back at the most a side weapon may gain from what he holds (Growth.SIDE_GAIN_MOST).
		var most := rune.damage * (1.0 + Growth.number(&"side", &"gain"))
		var kept := minf(1.0, most / spec.hit_damage()) if spec.hit_damage() > 0.0 else 1.0
		for element: StringName in spec.parts:
			spec.parts[element] = float(spec.parts[element]) * share * kept
		if growth.is_evolved(rise):
			spec.cooldown *= Growth.EVOLVED_WAIT
		if Spear.wields(rune):
			# Its numbers are those of a thrust. As a side weapon it is thrown.
			for element: StringName in spec.parts:
				spec.parts[element] = float(spec.parts[element]) * Spear.SIDE_DAMAGE
			spec.cooldown *= Spear.SIDE_WAIT
			spec.pierces += Spear.SIDE_PIERCES
		specs.append(spec)
	return specs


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
	next.main_rune = main_rune
	next.bracer.sockets[0] = RuneLibrary.find(main_rune)
	next.boons = boons
	next.name_bracer()
	next.bless()
	return next


## The one bracer of this hunt takes the next name in turn, and its bonuses at grade D.
func name_bracer() -> void:
	if plain_start:
		return
	BracerForge.name_it(bracer, int(records["runs"]), rng)


## Threads and awls held from before a socket opened with its support become embers.
func settle_threads() -> void:
	for i: int in slots.size():
		var orb := slots[i] as Orb
		if orb != null and not Orb.USED.has(orb.kind):
			slots[i] = null
			add_orbs(Orb.Kind.EMBER, orb.count)


## Takes everything he wore and carried. Nothing survives a hunt.
func new_run() -> void:
	var next := after_run()
	bracer = next.bracer
	slots = next.slots
	gold = next.gold
	blessings = next.blessings
	artifacts = next.artifacts
	growth = next.growth
	# A new hunt, a new map: drawn when it is first looked at.
	hunt_seed = 0
	hunt_path.clear()
	bless()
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


## False, and nothing taken, when he has less.
func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit()
	changed.emit()
	return true


## One orb for gold. False when he cannot pay, or has no room for it.
func buy_orb(kind: Orb.Kind) -> bool:
	if not Orb.USED.has(kind) or gold < ORB_PRICES[kind] or not add_orbs(kind, 1):
		return false
	gold -= ORB_PRICES[kind]
	gold_changed.emit()
	changed.emit()
	return true


## How much more attack power another bracer would give with his runes in it. In percent.
func gain(other: Bracer) -> int:
	var power := bracer.power()
	return 0 if power <= 0.0 else roundi(100.0 * (preview(other).power() / power - 1.0))


## Worn and in the bag.
func runes() -> Array[Rune]:
	var found: Array[Rune] = []
	for item: RefCounted in bracer.sockets + slots:
		if item is Rune:
			found.append(item)
	return found


## The socket a new rune would take and work in at once: an empty one, or for a support the next one
## the bracer has not opened yet (take_rune opens it). -1 when it would lie idle: a skill while he casts
## one, a support while four feed his skill already.
func open_socket_for(rune: Rune) -> int:
	if rune.is_skill() and bracer.main_rune() != null:
		return -1
	if not rune.is_skill() and bracer.supports().size() >= Bracer.MOST_SUPPORTS:
		return -1
	if bracer.first_empty() >= 0 or rune.is_skill():
		return bracer.first_empty()
	return bracer.socket_count if bracer.socket_count < Bracer.MAX_SOCKETS else -1


## Whether taking this rune would open a new socket for it.
func opens_socket(rune: Rune) -> bool:
	return find_rune(rune.id) == null and open_socket_for(rune) >= bracer.socket_count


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
	var socket := open_socket_for(loot.rune)
	if socket < 0:
		return pick_up(loot)
	if socket >= bracer.socket_count:
		# A support he lacks opens its own socket: there is no other way to one.
		grant_socket()
		bracer.sockets[socket] = loot.rune
		changed.emit()
		return "A socket opens for %s" % loot.rune.title
	bracer.sockets[socket] = loot.rune
	changed.emit()
	return "New rune, socketed: %s!" % loot.rune.title


## A support that would not feed the skill he casts. Never a skill rune, and never when he casts nothing.
func misfit(rune: Rune) -> bool:
	var cast := bracer.main_rune()
	return not rune.is_skill() and cast != null and not rune.supports(cast)


## A skill rune he lacks, found while he casts another: taking it destroys that one.
func replaces_skill(rune: Rune) -> bool:
	return rune.is_skill() and find_rune(rune.id) == null and bracer.main_rune() != null


## What taking this rune would do, in a line, for one who must choose.
func rune_fate(rune: Rune) -> String:
	var owned := find_rune(rune.id)
	if owned != null:
		return "You have it: it becomes level %d." % (owned.level + rune.level)
	var cast := bracer.main_rune()
	# A support only feeds the skills it is made for: said before he pays for it.
	var unfed := "" if rune.is_skill() or cast == null or rune.supports(cast) else " It does not feed %s." % cast.title
	if opens_socket(rune):
		return "Opens a new socket in your bracer%s.%s" % ["" if cast == null or unfed != "" else " and feeds %s" % cast.title, unfed]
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
	return "Not taken: %s." % ("four supports already feed your skill" if bracer.supports().size() >= Bracer.MOST_SUPPORTS else "your bracer has every socket")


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
	# There is no orb for links or for sockets any more: a thread or an awl from an older save, or from
	# anywhere else, is an ember.
	if not Orb.USED.has(kind):
		kind = Orb.Kind.EMBER
	var stack := find_orb(kind)
	if stack != null:
		stack.count += count
		return true
	return _store(Orb.create(kind, count))


func swap_sockets(a: int, b: int) -> void:
	if a >= bracer.socket_count or b >= bracer.socket_count:
		return
	var held := bracer.sockets[a]
	bracer.sockets[a] = bracer.sockets[b]
	bracer.sockets[b] = held
	changed.emit()


## Destroys the support rune in a socket: there is no bag to take it out into. False for an empty
## socket and for a skill rune, which only another skill rune replaces.
func destroy_support(socket: int) -> bool:
	var rune := bracer.sockets[socket] if socket < bracer.socket_count else null
	if rune == null or rune.is_skill():
		return false
	bracer.sockets[socket] = null
	changed.emit()
	return true


## Gear out of a chest goes on at once, and what he wore in its place is destroyed. Runes that find no
## socket in a new bracer are destroyed with it, never the one he casts. Anything else is picked up.
## Returns words for it.
func replace_with(loot: Loot) -> String:
	if loot.kind == Loot.Kind.BRACER:
		var old_title := bracer.title
		var fitted := _fit_runes(loot.bracer)
		bracer = loot.bracer
		bracer.sockets = fitted
		changed.emit()
		return "%s replaces %s" % [bracer.title, old_title]
	return pick_up(loot)


## The smith's work on the road: embers, for the bracer is all he wears that can be worked on.
## False when the bag had no room for them.
const SMITH_EMBERS := 2


func smith_work() -> bool:
	var all := add_orbs(Orb.Kind.EMBER, SMITH_EMBERS)
	changed.emit()
	return all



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


## One more socket, linked to the rest: as it wakes, and for a support he lacks. False when it has them all.
func grant_socket() -> bool:
	if bracer.socket_count >= Bracer.MAX_SOCKETS:
		return false
	bracer.links.append(Vector2i(bracer.socket_count - 1, bracer.socket_count))
	bracer.socket_count += 1
	bracer.pack_links()
	bracer.regrade()
	changed.emit()
	return true


## Whether he would have no skill left without this rune and those in `gone`.
func is_last_skill(rune: Rune, gone: Array[Rune] = []) -> bool:
	return rune.is_skill() and not runes().any(func(other: Rune) -> bool: return other != rune and other.is_skill() and not gone.has(other))


func _spend(orb: Orb, count: int) -> void:
	orb.count -= count
	if orb.count <= 0:
		slots[slots.find(orb)] = null


## Spends one orb on gear, worn or not. False when it can't be used there.
func use_orb(kind: Orb.Kind, target: Gear, depth: int) -> bool:
	var orb := find_orb(kind)
	if orb == null or orb.problem(target) != "":
		return false
	_spend(orb, 1)
	if kind == Orb.Kind.THREAD:
		# A thread only ever links more: at least one more than there were, in a row from the first socket.
		var linked := target as Bracer
		var more := rng.randi_range(linked.links.size() + 1, linked.socket_count - 1)
		linked.links.clear()
		for i: int in more:
			linked.links.append(Vector2i(i, i + 1))
		linked.regrade()
	else:
		BracerForge.reroll_mods(target as Bracer, depth, rng)
	changed.emit()
	return true


## All he has on: the bracer.
func worn() -> Array[Gear]:
	return [bracer]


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
