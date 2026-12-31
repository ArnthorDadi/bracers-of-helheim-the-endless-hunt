class_name Loot
extends RefCounted
## One thing he can be given: a rune or an artifact.

enum Kind { RUNE, ARTIFACT }

## How many runes a fallen boss lets him choose from.
const RUNE_CHOICES := 3
const RUNE_COLOR := Color(0.4, 0.95, 0.85)

var kind: Kind
var rune: Rune
## Only for an artifact: its id in Artifacts.
var artifact: StringName
## How its card was kept, as Keeping counts it.
var kept := Keeping.PLAIN
## How rare its card is (Keeping): common unless rolled.
var rare := 0


## Rolls how the card of each of these was kept. An artifact that gives a whole thing and nothing else stays plain.
static func keep(prizes: Array[Loot], rng: RandomNumberGenerator, luck := 1.0) -> Array[Loot]:
	for prize: Loot in prizes:
		var rolled := Keeping.roll(rng, luck)
		if prize.kind == Kind.RUNE:
			prize.kept = Keeping.within(Inventory.BEST_RUNE + prize.rune.id, rolled)
		else:
			prize.kept = Keeping.within(Inventory.BEST_ARTIFACT + prize.artifact, rolled) if Artifacts.keeps(prize.artifact) else Keeping.PLAIN
	# And how rare each is, rolled after, so how they were kept is what it was before cards had a rarity.
	for prize: Loot in prizes:
		var rolled := Keeping.roll_rare(rng, luck, Inventory.BEST_RUNE + prize.rune.id if prize.kind == Kind.RUNE else Inventory.BEST_ARTIFACT + prize.artifact)
		prize.rare = rolled if prize.kind == Kind.RUNE or Artifacts.keeps(prize.artifact) else 0
	return prizes


## What it does, as its card was kept.
func says() -> String:
	if kind == Kind.ARTIFACT:
		return Artifacts.says_kept(artifact, kept, rare)
	var gain := (Keeping.card_times(kept, rare) - 1.0) * rune.per_level
	if is_zero_approx(gain):
		return rune.short
	return "%s%s %s: %s%% %s damage." % [rune.short, "" if rune.short.ends_with(".") else ".", Keeping.label(kept, rare), String.num(snappedf(absf(gain) * 100.0, 0.1), 1).trim_suffix(".0"), "more" if gain > 0.0 else "less"]


static func of_rune(p_rune: Rune) -> Loot:
	var loot := Loot.new()
	loot.kind = Kind.RUNE
	loot.rune = p_rune
	return loot


static func of_artifact(id: StringName) -> Loot:
	var loot := Loot.new()
	loot.kind = Kind.ARTIFACT
	loot.artifact = id
	return loot


## Anything at all, for what only runs past on a reel.
static func any(rng: RandomNumberGenerator) -> Loot:
	if rng.randf() < 0.5:
		return of_artifact(Artifacts.roll(rng))
	var runes := RuneLibrary.pool()
	return of_rune(runes[rng.randi() % runes.size()])


## The supports he lacks that feed his skill.
static func fresh(skill: Rune, owned: Array[StringName]) -> Array[Rune]:
	return RuneLibrary.pool().filter(func(rune: Rune) -> bool:
		return not rune.is_skill() and not owned.has(rune.id) and (skill == null or rune.supports(skill)))


## What a fallen boss offers: up to three supports he lacks that feed his skill, each
## another. Where fewer are left to find, runes he holds stand beside them, each another too: those grow.
static func rune_choices(skill: Rune, owned: Array[StringName], rng: RandomNumberGenerator) -> Array[Loot]:
	var fits := fresh(skill, owned)
	var prizes: Array[Loot] = []
	while prizes.size() < RUNE_CHOICES and not fits.is_empty():
		var at := rng.randi() % fits.size()
		prizes.append(of_rune(fits[at]))
		fits.remove_at(at)
	var his := RuneLibrary.pool().filter(func(rune: Rune) -> bool: return owned.has(rune.id))
	while prizes.size() < RUNE_CHOICES and not his.is_empty():
		var at := rng.randi() % his.size()
		prizes.append(of_rune(his[at]))
		his.remove_at(at)
	return prizes


func title() -> String:
	return rune.title if kind == Kind.RUNE else Artifacts.title(artifact)


func color() -> Color:
	return RUNE_COLOR if kind == Kind.RUNE else Artifacts.COLOR
