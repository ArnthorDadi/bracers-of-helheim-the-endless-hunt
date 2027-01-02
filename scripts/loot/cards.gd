class_name Cards
extends RefCounted
## The cards of his collection, whatever shows them: which there are of each kind, which are his, what one costs him,
## which are new to him and which a hunt has raised. All of it follows from his saga. A card is named by its kind and
## its key: an upgrade's or a rise's place, a rune's or an artifact's id, an enemy's name.

## What he has looked at is saved by these numbers (`name_of`): a new kind goes last.
enum Kind { UPGRADES, MAINS, SUPPORTS, ARTIFACTS, SIDES, ENEMIES, RISES }
## What came of `take`: nothing, a card that is now his, one more rank of one he had, or a rune made his main one.
enum Taken { NOTHING, NEW, MORE, CHOSEN }

var saga: Saga


func _init(p_saga: Saga) -> void:
	saga = p_saga


## What a kind holds, in its order.
func keys_of(kind: int) -> Array:
	match kind:
		Kind.UPGRADES:
			return Array(Boons.offered())
		Kind.MAINS:
			return runes().filter(func(rune: Rune) -> bool: return rune.is_skill()).map(func(rune: Rune) -> StringName: return rune.id)
		Kind.SUPPORTS:
			return runes().filter(func(rune: Rune) -> bool: return not rune.is_skill()).map(func(rune: Rune) -> StringName: return rune.id)
		Kind.ARTIFACTS:
			return Array(artifacts())
		Kind.SIDES:
			return Array(Growth.SIDE)
		Kind.RISES:
			# Blood is never offered.
			return range(Growth.RISES.size()).filter(func(rise: int) -> bool: return rise != Growth.BLOOD)
	return Array(enemies())


## The runes a hunt has a use for, the skills first.
static func runes() -> Array[Rune]:
	var here := RuneLibrary.all().filter(func(rune: Rune) -> bool: return not Bare.NO_RUNES.has(rune.id))
	return here.filter(func(rune: Rune) -> bool: return rune.is_skill()) + here.filter(func(rune: Rune) -> bool: return not rune.is_skill())


## The artifacts a hunt can turn up.
static func artifacts() -> Array[StringName]:
	var ids: Array[StringName] = []
	for one: Array in Artifacts.here():
		if StageNumbers.minutes > 0.0 or not Artifacts.touches(one[0], &"stage_time"):
			ids.append(one[0])
	return ids


## Every enemy there is to meet, by name: the kinds of the dead with a way of their own, then the bosses.
static func enemies() -> Array[String]:
	var names: Array[String] = []
	for foe: Foe in Foes.with_cards():
		names.append(foe.title)
	return names


## What the best of this is kept under in the saga, or "" for an upgrade, which has no keeping.
static func key_of(kind: int, key: Variant) -> String:
	if kind == Kind.UPGRADES:
		return ""
	return str([Saga.BEST_RUNE, Saga.BEST_RUNE, Saga.BEST_ARTIFACT, Saga.SIDE, Saga.BEST_ENEMY, Saga.RISE][kind - 1]) + str(key)


## The kind and the thing that are kept under this key in the saga, or [] when the game has no such thing.
static func at_key(key: String) -> Array:
	for way: Array in [[Saga.BEST_ENEMY, Kind.ENEMIES], [Saga.BEST_RUNE, Kind.MAINS], [Saga.BEST_ARTIFACT, Kind.ARTIFACTS], [Saga.SIDE, Kind.SIDES], [Saga.RISE, Kind.RISES]]:
		if key.begins_with(way[0]):
			var named := key.substr(String(way[0]).length())
			if way[1] == Kind.RISES:
				return [way[1], named.to_int()] if named.is_valid_int() and named.to_int() < Growth.RISES.size() else []
			return [way[1], named if way[1] == Kind.ENEMIES else StringName(named)]
	return []


## Whether he has this thing of a kind: an upgrade's first rank, a rune he knows, an artifact found, a weapon held, an
## enemy met.
func has(kind: int, key: Variant) -> bool:
	match kind:
		Kind.UPGRADES:
			return saga.boons.ranks[key] > 0
		Kind.MAINS, Kind.SUPPORTS:
			return saga.known.has(key)
		Kind.ARTIFACTS:
			return saga.seen.has(key)
		Kind.SIDES:
			return has_held(key)
		Kind.RISES:
			return saga.best.has(Saga.RISE + str(key))
	return has_met(key)


## Whether he has seen this enemy. One he has slain he has met, whatever his save says of it.
func has_met(title: String) -> bool:
	var boss := Foes.boss_at(title)
	return saga.has_ever_met(title) or saga.kills_of(title) > 0 or (boss >= 0 and saga.trophies[boss] > 0)


## Whether he has ever held this side weapon.
func has_held(id: StringName) -> bool:
	return saga.has_ever_met(Saga.SIDE + id) or saga.best.has(Saga.SIDE + id)


## How many of a tab's things are his.
func count(kind: int) -> int:
	return keys_of(kind).filter(func(key: Variant) -> bool: return has(kind, key)).size()


## How much of everything in the book is his: [his, all].
func in_all() -> Array[int]:
	var his := 0
	var all := 0
	for kind: int in Kind.size():
		his += count(kind)
		all += keys_of(kind).size()
	return [his, all]


## What the button under the shown card does now: [its word, the price beside it, why he cannot], or [] for none.
func offer(kind: int, key: Variant) -> Array:
	match kind:
		Kind.UPGRADES:
			var price := saga.boons.cost(key)
			if price == 0:
				return []
			var short := price - saga.souls
			return ["Buy a rank", "%d %s" % [price, "soul" if price == 1 else "souls"], "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
		Kind.MAINS, Kind.SUPPORTS:
			var rune := RuneLibrary.find(key)
			if not saga.known.has(key):
				var short := Saga.rune_price(rune) - saga.souls
				return ["Carve it", "%d souls" % Saga.rune_price(rune), "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
			if rune.is_skill() and key != saga.main_rune:
				return ["Make it your main rune", "", ""]
		Kind.ARTIFACTS:
			if not saga.seen.has(key):
				var short := Saga.artifact_price(key) - saga.souls
				return ["Buy it", "%d souls" % Saga.artifact_price(key), "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
	return []


## Whether he can pay for this now.
func can_buy(kind: int, key: Variant) -> bool:
	var offered := offer(kind, key)
	return not offered.is_empty() and offered[1] != "" and offered[2] == ""


## He takes what is offered with a thing (`offer`): buys it or a rank of it, or makes it his main rune. NOTHING when he
## cannot.
func take(kind: int, key: Variant) -> Taken:
	match kind:
		Kind.UPGRADES:
			var first: bool = saga.boons.ranks[key] == 0
			if saga.buy_boon(key):
				return Taken.NEW if first else Taken.MORE
		Kind.MAINS, Kind.SUPPORTS:
			if not saga.known.has(key):
				return Taken.NEW if saga.learn_rune(key) else Taken.NOTHING
			if key != saga.main_rune and saga.choose_main(key):
				return Taken.CHOSEN
		Kind.ARTIFACTS:
			if saga.buy_artifact(key):
				return Taken.NEW
	return Taken.NOTHING


## A thing's name in what he has looked at.
static func name_of(kind: int, key: Variant) -> String:
	return "%d:%s" % [kind, key]


## Whether this is his and he has not had the mark on it yet. Not upgrades: those he buys here.
func is_new(kind: int, key: Variant) -> bool:
	return kind != Kind.UPGRADES and has(kind, key) and not saga.looked.has(name_of(kind, key))


## Whether a hunt has turned this up better kept than it was when he last looked at it.
func is_raised(kind: int, key: Variant) -> bool:
	return not is_new(kind, key) and _standing(kind, key) > int(saga.looked_tiers.get(name_of(kind, key), 99))


## He looks at a thing: it is new no longer, nor better than when he last looked. Returns whether it was either.
func look(kind: int, key: Variant) -> bool:
	var was := is_new(kind, key) or is_raised(kind, key)
	if is_new(kind, key):
		saga.looked.append(name_of(kind, key))
	if has(kind, key) and kind != Kind.UPGRADES:
		saga.looked_tiers[name_of(kind, key)] = _standing(kind, key)
	if was:
		saga.note_looked()
	return was


## The collection opens: a save from before new things were marked has looked at all he has, and what he has looked at
## he saw as it is now.
func open_looked() -> void:
	for kind: int in Kind.size():
		for key: Variant in keys_of(kind):
			var named := name_of(kind, key)
			if not saga.looked_known and has(kind, key) and not saga.looked.has(named):
				saga.looked.append(named)
			if saga.looked.has(named) and not saga.looked_tiers.has(named):
				saga.looked_tiers[named] = _standing(kind, key)
	saga.looked_known = true


## How many keepings of a thing he has had, 0 to 3: worn, then plain, then mint. None for upgrades.
func pips(kind: int, key: Variant) -> int:
	if kind == Kind.UPGRADES or not has(kind, key) or (kind == Kind.ENEMIES and saga.kills_of(key) == 0):
		return 0
	return [2, 1, 3][saga.best_of(key_of(kind, key))]


## How good the best of a thing he has is, as one number: how rare first, then how it was kept. What the star on a
## card is told by.
func _standing(kind: int, key: Variant) -> int:
	return 0 if pips(kind, key) == 0 else saga.rarest_of(key_of(kind, key)) * 10 + pips(kind, key)


## The keepings of a thing that he has had, the worst first: all up to the best he has held. None for what is not
## his or cannot be kept out of a hunt.
func keepings(kind: int, key: Variant) -> Array[int]:
	var out: Array[int] = []
	if kind == Kind.UPGRADES or kind == Kind.ENEMIES or not has(kind, key):
		return out
	for kept: int in [Keeping.WORN, Keeping.PLAIN, Keeping.MINT]:
		if Keeping.worth(kept) <= Keeping.worth(saga.best_of(key_of(kind, key))):
			out.append(kept)
	return out


## Whether he has paid to keep both worse keepings of this out of his hunts.
func is_refined(kind: int, key: Variant) -> bool:
	return saga.is_barred(key_of(kind, key), Keeping.WORN) and saga.is_barred(key_of(kind, key), Keeping.PLAIN)


## What the hunt under way raised (Saga.begin_hunt): every card that is rarer or better kept now than when it began. The
## dead first. Each is [Saga's key of it, how it was kept, how it is kept now], and for one that grew rarer how rare it
## was and is after that.
func raised() -> Array[Array]:
	var dead: Array[Array] = []
	var others: Array[Array] = []
	for key: String in saga.best:
		var place := at_key(key)
		if place.is_empty() or not has(place[0], place[1]):
			continue
		# The card his collection shows: the rarest, and the best kept at that rarity.
		var was := int(saga.rarest_kept_then.get(key, saga.best_then.get(key, Keeping.WORN)))
		var now := saga.shown_kept(key)
		var rare_was := int(saga.rarest_then.get(key, 0))
		var rare_now := saga.rarest_of(key)
		var into := dead if place[0] == Kind.ENEMIES else others
		if rare_now > rare_was:
			into.append([key, was, now, rare_was, rare_now])
		elif Keeping.worth(now) > Keeping.worth(was):
			into.append([key, was, now])
	return dead + others
