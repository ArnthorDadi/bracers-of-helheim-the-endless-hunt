class_name Deeds
extends RefCounted
## Three things worth doing that outlast a map: each pays when it is done, and a new one takes its place at home.

signal done(deed: Deed)

enum Kind { SLAY, PLACE, PERIL }

## At most this many at once: one of each kind.
const COUNT := 3


class Deed extends RefCounted:
	var kind: Kind
	## How many it takes, and how many there are.
	var need := 1
	var have := 0
	## For PLACE: the Biome.Kind to clear a map in.
	var biome := 0
	var renown := 0

	func is_done() -> bool:
		return have >= need

	func text() -> String:
		match kind:
			Kind.SLAY:
				return "Slay %d foes" % need
			Kind.PLACE:
				return "Clear %s %s" % ["an" if Biome.of(biome).noun[0] in "aeiou" else "a", Biome.of(biome).noun]
		return "Clear a restless or cursed map"

	func progress() -> String:
		return "done" if is_done() else ("%d / %d" % [have, need] if need > 1 else "")


var active: Array[Deed] = []


## At home: what is done makes room, and every kind that is missing is given anew, sized to `depth`.
func refill(depth: int, rng: RandomNumberGenerator) -> void:
	active = active.filter(func(deed: Deed) -> bool: return not deed.is_done())
	for kind: int in Kind.size():
		if active.any(func(deed: Deed) -> bool: return deed.kind == kind):
			continue
		var deed := Deed.new()
		deed.kind = kind as Kind
		match deed.kind:
			Kind.SLAY:
				deed.need = 30 + 10 * mini(depth, 7)
				deed.renown = 2 + depth / 4
			Kind.PLACE:
				deed.biome = rng.randi() % Biome.Kind.size()
				deed.renown = 2 + depth / 4
			Kind.PERIL:
				deed.renown = 3 + depth / 4
		active.append(deed)
	active.sort_custom(func(a: Deed, b: Deed) -> bool: return a.kind < b.kind)


## Whether clearing this map would bring a deed forward.
func wants(offer: MapOffer) -> bool:
	return active.any(func(deed: Deed) -> bool: return not deed.is_done() and _counts(deed, offer))


static func _counts(deed: Deed, offer: MapOffer) -> bool:
	return (deed.kind == Kind.PLACE and deed.biome == offer.biome) or (deed.kind == Kind.PERIL and not offer.dangers.is_empty())


func killed() -> void:
	_add(func(deed: Deed) -> bool: return deed.kind == Kind.SLAY)


## He walked out of a map through its portal.
func cleared(offer: MapOffer) -> void:
	_add(func(deed: Deed) -> bool: return _counts(deed, offer))


func _add(counts: Callable) -> void:
	for deed: Deed in active:
		if not deed.is_done() and counts.call(deed):
			deed.have += 1
			if deed.is_done():
				done.emit(deed)


func pack() -> Array:
	return active.map(func(deed: Deed) -> Array: return [deed.kind, deed.need, deed.have, deed.biome, deed.renown])


## `data` has passed SaveFile's checks.
func unpack(data: Array) -> void:
	active.clear()
	for packed: Array in data:
		var deed := Deed.new()
		deed.kind = int(packed[0]) as Kind
		deed.need = int(packed[1])
		deed.have = int(packed[2])
		deed.biome = int(packed[3])
		deed.renown = int(packed[4])
		active.append(deed)
