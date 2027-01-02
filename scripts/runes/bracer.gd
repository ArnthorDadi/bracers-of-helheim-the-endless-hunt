class_name Bracer
extends RefCounted
## The sockets on his arm and the runes in them. It begins with one, for the skill he casts. Every support he takes opens
## its own (Inventory.take_rune).

const MAX_SOCKETS := 5

## Set by its creator. Runes fit in the first `socket_count` sockets.
var socket_count := MAX_SOCKETS
var sockets: Array[Rune] = []
## What he himself gives every skill: his upgrades, the levels of this run and his artifacts. Set by whoever wears it.
var boons: Array[StatMod] = []


func _init() -> void:
	sockets.resize(MAX_SOCKETS)


## Another just like it, with runes of its own.
func copy() -> Bracer:
	var other := Bracer.new()
	other.socket_count = socket_count
	for i: int in sockets.size():
		other.sockets[i] = sockets[i].duplicate() as Rune if sockets[i] != null else null
	other.boons = boons
	return other


func first_empty() -> int:
	for i: int in socket_count:
		if sockets[i] == null:
			return i
	return -1


## He has ONE skill: the first skill rune in the sockets. Every support rune in the bracer feeds it,
## the first MOST_SUPPORTS of them, wherever they sit. One that does not
## fit the skill is passed along and ignored by it, as before. Other skill runes in the sockets do nothing.
const MOST_SUPPORTS := 4


func resolve() -> Array[SkillSpec]:
	var specs: Array[SkillSpec] = []
	var main := main_rune()
	if main != null:
		specs.append(SkillSpec.build(main, supports(), skill_mods()))
	return specs


## The skill rune he casts, or null.
func main_rune() -> Rune:
	for i: int in socket_count:
		if sockets[i] != null and sockets[i].is_skill():
			return sockets[i]
	return null


## The support runes that feed the main skill, in socket order.
func supports() -> Array[Rune]:
	var found: Array[Rune] = []
	var main := main_rune()
	for i: int in socket_count:
		if main != null and sockets[i] != null and not sockets[i].is_skill() and found.size() < MOST_SUPPORTS:
			found.append(sockets[i])
	return found


## A skill rune that is not the main one, or a support past the fourth: it lies in a socket and does nothing.
func is_idle(socket: int) -> bool:
	var rune := sockets[socket] if socket < socket_count else null
	return rune != null and rune != main_rune() and not supports().has(rune)


## Everything that changes his skills besides the runes.
func skill_mods() -> Array[StatMod]:
	return boons


## The skill in this socket: the main one with its supports, any other skill rune as it would be alone
## (it is not cast: see is_idle). Null when there is no skill.
func spec_at(socket: int) -> SkillSpec:
	var rune := sockets[socket]
	if rune == null or not rune.is_skill():
		return null
	return resolve()[0] if rune == main_rune() else SkillSpec.build(rune, [], skill_mods())


## Attack power of all skills together.
func power() -> float:
	var sum := 0.0
	for spec: SkillSpec in resolve():
		sum += spec.power()
	return sum
