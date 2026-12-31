class_name Inventory
extends RefCounted
## Everything the player owns: what he wears on a run, and what outlasts it. There is one of each rune: finding it
## again levels it up.

signal changed

const WIN_SOULS := 5
const SKILL_PRICE := 12
## Before a side weapon's rune among what he has met: the collection shows those he has held.
const SIDE := "side: "
const SUPPORT_PRICE := 6

## The runes on his arm. A run takes them.
var bracer := Bracer.new():
	set(value):
		bracer = value
		bless()
## A run takes these too.
var artifacts := Artifacts.new()
## The levels of this run and the rises he chose. It takes them.
var growth := Growth.new()
## Titles of the enemy tips he has been shown. Kept here so they are saved with his things.
var met: Array[String] = []
## How often each boss has fallen to him, in the order of Level.BOSSES. Kept through every fall.
var trophies: Array[int] = [0, 0, 0]
## The artifacts he has held on any run, in the order he first did. No fall takes the memory of these either.
var seen: Array[StringName] = []
## Whether his second chance (Boons.SECOND_CHANCE) has saved him on this run already.
var spared := false
## What he has had the mark on in the collection, as CollectionView names it ("3:whetstone"): what he has and has
## not looked at yet is marked new there. `looked_known` is false for a save from before this was kept, and the
## collection then takes all he has as looked at.
var looked: Array[String] = []
var looked_known := false
## How well kept each of those was when he last looked at it, by the same names: 1 worn, 2 plain, 3 mint. One a
## hunt has since turned up better has a star on its card until he looks again.
var looked_tiers: Dictionary[String, int] = {}
## The best keeping he has held of a card on any run (Keeping), by BEST_RUNE, BEST_ARTIFACT or SIDE and its id. One
## not here is worn: a rune he bought, which is a worn card, or one from before this was counted. No fall takes
## these. A hunt can raise a card one step above this (Keeping.limit).
const BEST_RUNE := "rune: "
const BEST_ARTIFACT := "artifact: "
const BEST_ENEMY := "enemy: "
## A rise of a level, by its place in Growth.RISES.
const RISE := "rise: "
## How many of each kind of the dead he has slain in all his hunts, by the name on its card.
var kills: Dictionary = {}
var best: Dictionary = {}
## The rarest he has held of each card, by the same keys, and the best keeping he held at that rarity.
var rarest: Dictionary = {}
var rarest_kept: Dictionary = {}
## How many runs ended, how many were won, and the deepest stage cleared.
var records := {"runs": 0, "wins": 0, "deepest": 0}
## Taken from the bosses he fells, and spent on upgrades in the start menu. They outlast every run.
var souls := 0
## What the souls have bought. They outlast every run too.
var boons := Boons.new()
## Ids of the runes he knows. Only these are found on a run. They outlast every run too.
var known: Array[StringName] = RuneLibrary.STARTING.duplicate()
## The skill rune every run begins with, chosen in the start menu. It outlasts every run too.
var main_rune: StringName = &"mjolnir"
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	bracer.socket_count = 1
	bracer.sockets[0] = RuneLibrary.find(&"mjolnir")


## Why a thing on the ground is not for him, or "" when he would take it. There is no bag: a rune is taken only when it
## grows one he has or finds a socket.
func why_left(loot: Loot) -> String:
	if loot.kind == Loot.Kind.RUNE:
		return "No socket for %s." % loot.rune.title if find_rune(loot.rune.id) == null and open_socket_for(loot.rune) < 0 else ""
	return "You hold %s already." % Artifacts.title(loot.artifact) if artifacts.has(loot.artifact) else ""


## An artifact is his for the whole run: nothing is replaced, and his skills have it at once.
func take_artifact(id: StringName, kept := Keeping.PLAIN, rare := 0) -> String:
	if artifacts.has(id) or Artifacts.row(id).is_empty():
		return ""
	artifacts.take(id, kept, rare)
	note_best(BEST_ARTIFACT + id, kept, rare)
	if not seen.has(id):
		seen.append(id)
	bless()
	changed.emit()
	return "%s is yours" % Artifacts.title(id)


## Takes a thing from the ground: a rune grows one he has or goes into the bracer. "" when it is left where it lies:
## see `why_left`.
## A blow would kill him. True once a run, if he has bought the second chance: he is to be left alive.
func spare() -> bool:
	if spared or boons.ranks[Boons.SECOND_CHANCE] <= 0:
		return false
	spared = true
	return true


## Keepings of a card that he has paid souls to keep out of his hunts, by the same keys: only ones worse than the
## best he has held of it. A hunt then turns it up as the worst keeping he has left in instead.
var barred: Dictionary = {}
## What it costs to keep a worn one out, and a plain one: so many times what the card itself costs. Letting one
## back in is free, and gives no souls back.
const BAR_TIMES: Array[int] = [1, 2]
## One of the dead that rose legendary leaves a soul where he falls.
const LEGENDARY_KILL_SOULS := 1


## What a card costs to buy, by the key its keepings are kept by. A side weapon is not sold, and counts as a skill; a rise of a level as a support.
static func card_price(key: String) -> int:
	if key.begins_with(BEST_RUNE):
		var rune := RuneLibrary.find(StringName(key.trim_prefix(BEST_RUNE)))
		return rune_price(rune) if rune != null else SKILL_PRICE
	if key.begins_with(BEST_ARTIFACT):
		return artifact_price(StringName(key.trim_prefix(BEST_ARTIFACT)))
	if key.begins_with(RISE):
		return SUPPORT_PRICE
	return SKILL_PRICE


static func bar_price(key: String, kept: int) -> int:
	return card_price(key) * BAR_TIMES[clampi(Keeping.worth(kept), 0, BAR_TIMES.size() - 1)]


func is_barred(key: String, kept: int) -> bool:
	return (barred.get(key, []) as Array).has(kept)


## Whether this keeping of a card is one he could keep out: he has held a better one.
func can_bar(key: String, kept: int) -> bool:
	return best.has(key) and Keeping.worth(kept) < Keeping.worth(best_of(key))


## They go out in order, the worst first, and come back the other way: whether this one's turn has come. A plain
## one waits for the worn to be out, and a worn one comes back only after the plain.
func bar_in_turn(key: String, kept: int) -> bool:
	for other: int in [Keeping.WORN, Keeping.PLAIN, Keeping.MINT]:
		if is_barred(key, kept):
			if Keeping.worth(other) > Keeping.worth(kept) and is_barred(key, other):
				return false
		elif Keeping.worth(other) < Keeping.worth(kept) and not is_barred(key, other):
			return false
	return true


## Pays to keep a keeping of a card out of his hunts. False if he cannot.
func bar(key: String, kept: int) -> bool:
	if not can_bar(key, kept) or is_barred(key, kept) or not bar_in_turn(key, kept) or souls < bar_price(key, kept):
		return false
	souls -= bar_price(key, kept)
	barred[key] = (barred.get(key, []) as Array) + [kept]
	changed.emit()
	return true


## Lets it back in, for nothing. What keeping it out cost is not given back.
func unbar(key: String, kept: int) -> bool:
	if not is_barred(key, kept) or not bar_in_turn(key, kept):
		return false
	var left: Array = (barred[key] as Array).filter(func(other: int) -> bool: return other != kept)
	if left.is_empty():
		barred.erase(key)
	else:
		barred[key] = left
	changed.emit()
	return true


## He holds a card kept so: remembered when it is the best of that card he has held.
## And the rarest he has held of it, with the best keeping he held at that rarity: that card is the one his
## collection shows, a worn legendary before a mint epic.
func note_best(key: String, kept: int, rare := 0) -> void:
	var top := rarest_of(key) if best.has(key) else -1
	var had := shown_kept(key)
	if not best.has(key) or Keeping.worth(kept) > Keeping.worth(best[key]):
		best[key] = kept
	if rare > top or (rare == top and Keeping.worth(kept) > Keeping.worth(had)):
		rarest[key] = rare
		rarest_kept[key] = kept


## The rarest he has held of a card. Common for one never noted, and for all he held before cards had a rarity.
func rarest_of(key: String) -> int:
	return int(rarest.get(key, 0))


## How the card his collection shows was kept: the best he held at the rarest he has held.
func shown_kept(key: String) -> int:
	return int(rarest_kept.get(key, best_of(key)))


## He slew one of the dead of this name, kept so.
func note_kill(title: String, kept: int, rare := 0) -> void:
	if title == "":
		return
	kills[title] = int(kills.get(title, 0)) + 1
	note_best(BEST_ENEMY + title, kept, rare)


func kills_of(title: String) -> int:
	return int(kills.get(title, 0))


## The best keeping he has held of a card. Worn for one never noted.
func best_of(key: String) -> int:
	return int(best.get(key, Keeping.WORN))


func take_found(loot: Loot) -> String:
	if why_left(loot) != "":
		return ""
	return take_artifact(loot.artifact, loot.kept, loot.rare) if loot.kind == Loot.Kind.ARTIFACT else take_rune(loot)


## A run ended at `stage`, which he had cleared or not. Only what he has learned is counted here;
## what he carries goes with `new_run`.
func end_run(stage: int, won: bool) -> void:
	records["runs"] += 1
	records["wins"] += int(won)
	records["deepest"] = maxi(records["deepest"], stage if won else stage - 1)
	changed.emit()


## Souls for the boss of a stage: more from the deeper ones, and a handful on top for the last.
static func souls_for(stage: int) -> int:
	return 2 + (stage - 1) / 3 + (WIN_SOULS if Bare.is_last(stage) else 0)


func earn_souls(count: int) -> void:
	souls += count
	changed.emit()


## A boss fell. Returns whether this was his first fall.
func take_trophy(ender: int) -> bool:
	if ender < 0 or ender >= trophies.size():
		return false
	trophies[ender] += 1
	changed.emit()
	return trophies[ender] == 1


## Souls to carve a rune he does not know. A skill is worth two supports.
static func rune_price(rune: Rune) -> int:
	return SKILL_PRICE if rune.is_skill() else SUPPORT_PRICE


## Souls for an artifact he has never held. One that asks a price of him on a hunt is the stronger, and costs more.
static func artifact_price(id: StringName) -> int:
	return SKILL_PRICE if Artifacts.has_price(id) else SUPPORT_PRICE


## Buys the card of an artifact he has never held, with souls. A bought card is a worn one: it is his to look at,
## and a hunt can now turn it up plain. It gives him nothing on a hunt until he finds it there.
func buy_artifact(id: StringName) -> bool:
	if Artifacts.row(id).is_empty() or seen.has(id) or souls < artifact_price(id):
		return false
	souls -= artifact_price(id)
	seen.append(id)
	note_best(BEST_ARTIFACT + id, Keeping.WORN)
	changed.emit()
	return true


## Makes a skill rune he knows the one his runs begin with. Done in the start menu, when the bracer of the
## next run holds nothing but its main rune: that rune is changed for the new one.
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


## Carves a rune into the stone, if he has the souls and does not know it.
func learn_rune(id: StringName) -> bool:
	var rune := RuneLibrary.find(id)
	if rune == null or known.has(id) or souls < rune_price(rune):
		return false
	souls -= rune_price(rune)
	known.append(id)
	# A bought card is a worn one. A hunt makes it better.
	note_best(BEST_RUNE + id, Keeping.WORN)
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


## He chooses a rise for a level he reached.
func take_rise(rise: int) -> void:
	growth.take(rise)
	if Growth.is_side(rise):
		meet(SIDE + Growth.SIDE[Growth.kind(rise) - Growth.SIDE_BASE])
		note_best(SIDE + Growth.SIDE[Growth.kind(rise) - Growth.SIDE_BASE], Growth.kept(rise), Growth.tier(rise))
	elif Growth.is_rise(rise):
		note_best(RISE + str(Growth.kind(rise)), Growth.kept(rise), Growth.tier(rise))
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
		var share := Growth.EVOLVED_POWER if growth.is_evolved(rise) else growth.side_share(rise)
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
		specs.append(spec)
	return specs


## Hands the bracer what his upgrades, levels and artifacts give, so his skills have it.
func bless() -> void:
	bracer.boons = boons.mods() + growth.mods() + artifacts.mods()


## Takes everything he wore. Nothing he found survives a run.
func new_run() -> void:
	spared = false
	artifacts = Artifacts.new()
	growth = Growth.new()
	bracer = Bracer.new()
	bracer.socket_count = 1
	bracer.sockets[0] = RuneLibrary.find(main_rune)
	changed.emit()


## In his bracer, from the top.
func runes() -> Array[Rune]:
	return bracer.sockets.filter(func(rune: Rune) -> bool: return rune != null)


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
## one he casts, which is destroyed. A support that would work at once goes straight into the
## bracer; with no socket for it, it takes the place of `replaced`, one of his supports, which is destroyed
## (the lowest of them when none is named). "" when there is no socket for it.
func take_rune(loot: Loot, replaced: Rune = null) -> String:
	note_best(BEST_RUNE + loot.rune.id, loot.kept, loot.rare)
	var owned := find_rune(loot.rune.id)
	# How its card was kept goes with the rune: a part of a level more or less.
	if owned != null:
		owned.level += loot.rune.level
		owned.grade += Keeping.card_times(loot.kept, loot.rare) - 1.0
		changed.emit()
		return "%s is now level %d!" % [owned.title, owned.level]
	loot.rune.grade = Keeping.card_times(loot.kept, loot.rare) - 1.0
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
		return ""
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


## One more socket, for a support he lacks. False when it has them all.
func grant_socket() -> bool:
	if bracer.socket_count >= Bracer.MAX_SOCKETS:
		return false
	bracer.socket_count += 1
	changed.emit()
	return true


func stat(id: StringName, base: float) -> float:
	return StatMod.total(base, id, boons.mods() + artifacts.mods() + growth.mods(), [])


## True the first time, and only then.
func meet(kind: String) -> bool:
	if met.has(kind):
		return false
	met.append(kind)
	changed.emit()
	return true
