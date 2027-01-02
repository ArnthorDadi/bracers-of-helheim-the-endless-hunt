class_name Choice
extends RefCounted
## Some things he is offered, one of which he may take: from a chest, a fallen boss or the champions. Whoever shows it
## to him answers with `take` or `leave`, and it is then his: HoardView, where he chooses himself, or `take_best`,
## where nobody is there to choose.

## It is answered: `prize` says with what.
signal made(choice: Choice)

const MOST := 3

var prizes: Array[Loot] = []
## Where it lies, on the ground.
var at := Vector2.ZERO
## Whose it is, when it is not a chest's: "Hrodvar's spoils".
var title := ""
## A golden chest, and not a common one.
var golden := true
## Who it is for.
var bag: Inventory

## What he took. Null while it is not answered, and when he left them all.
var prize: Loot
## What became of it, in words.
var said := ""
## Whether it opened a socket on his arm.
var opened_socket := false
var is_made := false


func _init(p_bag: Inventory, p_prizes: Array[Loot], p_at := Vector2.ZERO, p_title := "", p_golden := true) -> void:
	bag = p_bag
	prizes = p_prizes
	at = p_at
	title = p_title
	golden = p_golden


## Support runes for this bag: ones it lacks that feed his skill, and where too few are left, ones it has, which grow.
static func roll_runes(p_bag: Inventory, dice: RandomNumberGenerator, most := MOST) -> Array[Loot]:
	var rolled := Loot.rune_choices(p_bag.bracer.main_rune(), p_bag.owned_runes(), dice).slice(0, most)
	return Loot.keep(rolled, dice, p_bag.stat(&"find", 1.0))


## Artifacts this bag lacks and his skills can use. `great` are only those with a larger boon and a price.
static func roll_artifacts(p_bag: Inventory, dice: RandomNumberGenerator, great := false) -> Array[Loot]:
	var carried: Array[StringName] = []
	for spec: SkillSpec in p_bag.bracer.resolve():
		carried.append(spec.rune.id)
	var open := p_bag.artifacts.open().filter(func(id: StringName) -> bool: return Artifacts.fits(id, carried))
	if great:
		var large := open.filter(func(id: StringName) -> bool: return Artifacts.row(id).size() > 6)
		open = large if large.size() >= MOST else open
	var rolled: Array[Loot] = []
	while rolled.size() < MOST and not open.is_empty():
		rolled.append(Loot.of_artifact(open.pop_at(dice.randi() % open.size())))
	return Loot.keep(rolled, dice, p_bag.stat(&"find", 1.0))


## How good a prize is beside the others: an artifact is worth more than a rune.
static func worth(loot: Loot) -> int:
	return 1 if loot.kind == Loot.Kind.ARTIFACT else 0


## The supports one of which this prize would take the place of: he has to say which. None when it needs no such place.
func swaps(loot: Loot) -> Array[Rune]:
	return bag.swap_choices(loot.rune) if loot != null and loot.kind == Loot.Kind.RUNE else ([] as Array[Rune])


## He takes one of them, and the rest is gone. A support with no socket of its own takes the place of `replaced`.
func take(loot: Loot, replaced: Rune = null) -> void:
	if is_made:
		return
	prize = loot
	if loot.kind == Loot.Kind.ARTIFACT:
		said = bag.take_artifact(loot.artifact, loot.kept, loot.rare)
	else:
		opened_socket = bag.opens_socket(loot.rune)
		said = bag.take_rune(loot, replaced)
	_answer()


## He leaves them all.
func leave() -> void:
	if not is_made:
		_answer()


func take_best() -> void:
	var best := prizes[0]
	for loot: Loot in prizes:
		if worth(loot) > worth(best):
			best = loot
	take(best)


func _answer() -> void:
	is_made = true
	made.emit(self)
