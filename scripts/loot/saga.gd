class_name Saga
extends RefCounted
## All of him that outlasts a run: his souls and what they bought, the runes he knows, whom he has met and slain, and
## the best of every card he has held. A run reports to it what he finds and fells (Inventory.saga).
## Opened from a file, it sees to its own saving. What he buys, earns and learns is written at once. What a fight
## reports, which can be many kills in one frame, is written within SAVE_WITHIN seconds (`tick`) and when it is let go
## (`close`).

## Something a page shows of it has changed. Not told of a kill or a card held.
signal changed
## It could not be written to its file.
signal unwritten

## Seconds of play that what a fight reported may wait to be written.
const SAVE_WITHIN := 3.0

const WIN_SOULS := 5
const SKILL_PRICE := 12
const SUPPORT_PRICE := 6
## What it costs to keep a worn one out, and a plain one: so many times what the card itself costs. Letting one
## back in is free, and gives no souls back.
const BAR_TIMES: Array[int] = [1, 2]
## One of the dead that rose legendary leaves a soul where he falls.
const LEGENDARY_KILL_SOULS := 1

## What the best of a card is kept under (`best`): one of these and its id.
const BEST_RUNE := "rune: "
const BEST_ARTIFACT := "artifact: "
const BEST_ENEMY := "enemy: "
## Before a side weapon's rune among what he has met: the collection shows those he has held.
const SIDE := "side: "
## A rise of a level, by its place in Growth.RISES.
const RISE := "rise: "

## Among what he has been told of from the end of his first hunt until the collection has shown him how cards are found
## and bought (CardLesson). A save from before there was such a lesson has no such mark, and is not stopped by it.
const CARDS_OWED := "owed: cards"

## Taken from the bosses he fells, and spent on upgrades in the start menu.
var souls := 0
## Odin's card: after the first hunt of his that ends in a fall, Odin lends him his main rune as a mint legendary,
## for one hunt, and takes it back when that hunt ends. Not lent yet, lent and not yet hunted with to its end, or
## taken back; and which rune it was. It is never noted as held: it raises nothing.
enum Lent { NOT, OUT, BACK }
var lent := Lent.NOT
var lent_rune: StringName = &""
## What the souls have bought.
var boons := Boons.new()
## Ids of the runes he knows. Only these are found on a run.
var known: Array[StringName] = RuneLibrary.STARTING.duplicate()
## The skill rune every run begins with, chosen in the start menu.
var main_rune: StringName = &"mjolnir"
## Titles of all he has been told of: enemies, tips and lessons.
var met: Array[String] = []
## What he had been told of when he asked for the hints again (`forget_met`), by the same names. Their cards stay his:
## only the telling starts over.
var met_before: Array[String] = []
## How often each boss has fallen to him, in the order of Foes.bosses.
var trophies: Array[int] = [0, 0, 0]
## How many of each kind of the dead he has slain in all his hunts, by the name on its card.
var kills: Dictionary = {}
## The artifacts he has held on any run, in the order he first did.
var seen: Array[StringName] = []
## The best keeping he has held of a card on any run (Keeping), by BEST_RUNE, BEST_ARTIFACT, BEST_ENEMY, SIDE or RISE
## and its id. One not here is worn: a rune he bought, which is a worn card, or one from before this was counted. A hunt
## can raise a card one step above this (Keeping.limit).
var best: Dictionary = {}
## The rarest he has held of each card, by the same keys, and the best keeping he held at that rarity.
var rarest: Dictionary = {}
var rarest_kept: Dictionary = {}
## Keepings of a card that he has paid souls to keep out of his hunts, by the same keys: only ones worse than the
## best he has held of it. A hunt then turns it up as the worst keeping he has left in instead.
var barred: Dictionary = {}
## How many runs ended, how many were won, and the deepest stage cleared.
var records := {"runs": 0, "wins": 0, "deepest": 0}
## What he has had the mark on in the collection, as Cards names it ("3:whetstone"): what he has and has
## not looked at yet is marked new there. `looked_known` is false for a save from before this was kept, and the
## collection then takes all he has as looked at.
var looked: Array[String] = []
var looked_known := false
## How well kept each of those was when he last looked at it, by the same names: 1 worn, 2 plain, 3 mint. One a
## hunt has since turned up better has a star on its card until he looks again.
var looked_tiers: Dictionary[String, int] = {}
## The best, the rarest and how the rarest was kept, as the hunt under way began: what is better now, the hunt raised.
var best_then: Dictionary = {}
var rarest_then: Dictionary = {}
var rarest_kept_then: Dictionary = {}

var _path := ""
## Whether something is still to be written, and for how long it has been.
var _owes := false
var _owed_for := 0.0
## Whether the last try to write it failed.
var _failed := false


## Reads him from this file, and keeps him in it from here on. With no path he is new and is never saved.
## A file that cannot be read is set aside. The runes a run can turn up are from now on those he knows.
func open(path: String) -> SaveFile.Result:
	var result := SaveFile.read(path, self) if path != "" else SaveFile.Result.MISSING
	_path = path
	RuneLibrary.know(known)
	RuneLibrary.choose(main_rune)
	return result


## Writes what still waits, and lets go of the file: nothing that happens to him later is saved.
func close() -> void:
	if _owes:
		_write()
	_path = ""


## The time that passes in play. What has waited long enough is written.
func tick(delta: float) -> void:
	if not _owes:
		return
	_owed_for += delta
	if _owed_for >= SAVE_WITHIN:
		_write()


func _owe() -> void:
	_owes = true


func _save() -> void:
	changed.emit()
	_write()


## What could not be written is tried again, and told of once.
func _write() -> void:
	_owed_for = 0.0
	_owes = _path != "" and not SaveFile.write(_path, self)
	if _owes and not _failed:
		unwritten.emit()
	_failed = _owes


## A hunt begins: what it can turn up is set by what he has held until now (Keeping.limit).
func begin_hunt() -> void:
	Keeping.limit(best, known, barred, rarest)
	best_then = best.duplicate()
	rarest_then = rarest.duplicate()
	rarest_kept_then = rarest_kept.duplicate()


## True the first time, and only then.
func meet(kind: String) -> bool:
	if met.has(kind):
		return false
	met.append(kind)
	_save()
	return true


## Whether he has ever met this, hints asked for again or not. What `met` alone says is whether he is still to be told.
func has_ever_met(kind: String) -> bool:
	return met.has(kind) or met_before.has(kind)


## Everything he has been told of is to be told again. No card of his turns face down for it.
func forget_met() -> void:
	for kind: String in met:
		if kind != CARDS_OWED and not met_before.has(kind):
			met_before.append(kind)
	met.clear()
	_save()


## The collection is to teach him its cards when he next opens it.
func owe_cards_lesson() -> void:
	meet(CARDS_OWED)


func owes_cards_lesson() -> bool:
	return met.has(CARDS_OWED)


## Odin lends him this rune. Once only: false when he has been lent one before.
func lend(rune: StringName) -> bool:
	if lent != Lent.NOT:
		return false
	lent = Lent.OUT
	lent_rune = rune
	_save()
	return true


## The hunt with Odin's card is over, and Odin has it again. False when none was out.
func take_back() -> bool:
	if lent != Lent.OUT:
		return false
	lent = Lent.BACK
	_save()
	return true


## He has had the lesson, or left it: either way it is not given again.
func end_cards_lesson() -> void:
	if met.has(CARDS_OWED):
		met.erase(CARDS_OWED)
		_save()


## Souls for the boss of a stage: more from the deeper ones, and a handful on top for the last.
static func souls_for(stage: int) -> int:
	return 2 + (stage - 1) / 3 + (WIN_SOULS if Bare.is_last(stage) else 0)


func earn_souls(count: int) -> void:
	souls += count
	_save()


## A run ended at `stage`, which he had cleared or not. Only what he has learned is counted here;
## what he carries goes with `new_run`.
func end_run(stage: int, won: bool) -> void:
	records["runs"] += 1
	records["wins"] += int(won)
	records["deepest"] = maxi(records["deepest"], stage if won else stage - 1)
	_save()


## A boss fell. Returns whether this was his first fall.
func take_trophy(ender: int) -> bool:
	if ender < 0 or ender >= trophies.size():
		return false
	trophies[ender] += 1
	_save()
	return trophies[ender] == 1


## He slew one of the dead of this name, kept so.
func note_kill(title: String, kept: int, rare := 0) -> void:
	if title == "":
		return
	kills[title] = int(kills.get(title, 0)) + 1
	note_best(BEST_ENEMY + title, kept, rare)


func kills_of(title: String) -> int:
	return int(kills.get(title, 0))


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
	_owe()


## He holds an artifact. One he never held is in his collection from now on, whatever becomes of the run.
func note_artifact(id: StringName, kept: int, rare := 0) -> void:
	note_best(BEST_ARTIFACT + id, kept, rare)
	if not seen.has(id):
		seen.append(id)
		_save()


## The best keeping he has held of a card. Worn for one never noted.
func best_of(key: String) -> int:
	return int(best.get(key, Keeping.WORN))


## The rarest he has held of a card. Common for one never noted, and for all he held before cards had a rarity.
func rarest_of(key: String) -> int:
	return int(rarest.get(key, 0))


## How the card his collection shows was kept: the best he held at the rarest he has held.
func shown_kept(key: String) -> int:
	return int(rarest_kept.get(key, best_of(key)))


## The collection marked something as looked at.
func note_looked() -> void:
	_save()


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


## Souls to carve a rune he does not know. A skill is worth two supports.
static func rune_price(rune: Rune) -> int:
	return SKILL_PRICE if rune.is_skill() else SUPPORT_PRICE


## Souls for an artifact he has never held. One that asks a price of him on a hunt is the stronger, and costs more.
static func artifact_price(id: StringName) -> int:
	return SKILL_PRICE if Artifacts.has_price(id) else SUPPORT_PRICE


## Carves a rune into the stone, if he has the souls and does not know it.
func learn_rune(id: StringName) -> bool:
	var rune := RuneLibrary.find(id)
	if rune == null or known.has(id) or souls < rune_price(rune):
		return false
	souls -= rune_price(rune)
	known.append(id)
	# A bought card is a worn one. A hunt makes it better.
	note_best(BEST_RUNE + id, Keeping.WORN)
	_save()
	return true


## Makes a skill rune he knows the one his runs begin with.
func choose_main(id: StringName) -> bool:
	var rune := RuneLibrary.find(id)
	if rune == null or not rune.is_skill() or not known.has(id):
		return false
	main_rune = id
	RuneLibrary.choose(id)
	_save()
	return true


## Buys the card of an artifact he has never held, with souls. A bought card is a worn one: it is his to look at,
## and a hunt can now turn it up plain. It gives him nothing on a hunt until he finds it there.
func buy_artifact(id: StringName) -> bool:
	if Artifacts.row(id).is_empty() or seen.has(id) or souls < artifact_price(id):
		return false
	souls -= artifact_price(id)
	seen.append(id)
	note_best(BEST_ARTIFACT + id, Keeping.WORN)
	_save()
	return true


## One more rank of a boon, if he has the souls and there is a rank left.
func buy_boon(boon: int) -> bool:
	var price := boons.cost(boon)
	if price == 0 or souls < price:
		return false
	souls -= price
	boons.ranks[boon] += 1
	_save()
	return true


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
	_save()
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
	_save()
	return true
