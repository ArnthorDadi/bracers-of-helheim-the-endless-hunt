class_name Bracer
extends Gear
## Sockets plus the links between them. Runes support each other when a chain of
## links connects them, directly or through other sockets.

const MAX_SOCKETS := 5
const GRADES: Array[String] = ["D", "C", "B", "A", "S"]
const GRADE_COLORS: Array[Color] = [Color("c8ccd4"), Color("7ddc8a"), Color("7d9bff"), Color("ffe066"), Color("ff8a3c")]
## The share of its fullest bonuses each grade gives, lowest to highest.
const GRADE_SHARES: Array[Vector2] = [Vector2(0.3, 0.45), Vector2(0.45, 0.6), Vector2(0.6, 0.75), Vector2(0.75, 0.9), Vector2(0.9, 1.0)]
## The grade after so many steps up from two sockets and one link.
const GRADE_OF_STEPS: Array[int] = [0, 1, 1, 2, 3, 3, 4]
## Until it has this many, loot leans towards the orb for more sockets (Loot.wants_sockets).
const ENOUGH_SOCKETS := 3
## A hunt begins with this many: the skill rune's own. The bracer sleeps until it has one more.
const ASLEEP_SOCKETS := 1
## Bonuses that count things.
const WHOLE: Array[StringName] = [&"max_health", &"life_on_kill", &"chains", &"projectiles", &"dodges", &"warn"]

## Set by its creator. Runes fit in the first `socket_count` sockets.
var socket_count := MAX_SOCKETS
## Always in a row from the first socket: one link joins sockets 1 and 2, two join 1, 2 and 3 (pack_links).
var links: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2)]
var sockets: Array[Rune] = []
## Its bonuses at their fullest, as grade S gives them, and where in its grade's range each one fell (0 to 1).
## Empty on a bracer that has no grade.
var full: Array[StatMod] = []
var rolls: Array[float] = []
## What the well has given its wearer. Not part of the bracer: it is set by whoever wears it, and never saved with it.
var boons: Array[StatMod] = []


func _init() -> void:
	title = "Worn Bracer"
	sockets.resize(MAX_SOCKETS)


func color() -> Color:
	return super() if grade() < 0 else GRADE_COLORS[grade()]


func first_empty() -> int:
	for i: int in socket_count:
		if sockets[i] == null:
			return i
	return -1


## With one socket it sleeps: it holds his skill rune and gives nothing of its own. The first boss to fall
## wakes it (Main._wake_bracer).
func is_asleep() -> bool:
	return socket_count <= ASLEEP_SOCKETS


## How far it has grown: 0 for D up to 4 for S, or -1 for a bracer without a grade, and for one that
## sleeps. Every socket past the second and every link past the first is a step; all five sockets linked is S.
func grade() -> int:
	if full.is_empty() or is_asleep():
		return -1
	return GRADE_OF_STEPS[clampi(socket_count - 2 + links.size() - 1, 0, GRADE_OF_STEPS.size() - 1)]


func grade_letter() -> String:
	return "" if grade() < 0 else GRADES[grade()]


## Its name with its grade, where there is room for both.
func graded_title() -> String:
	if is_asleep() and not full.is_empty():
		return "%s  ·  asleep" % title
	return title if grade() < 0 else "%s  ·  grade %s" % [title, grade_letter()]


## Sets its bonuses to what its grade gives of their fullest. Call it whenever sockets or links change.
func regrade() -> void:
	if full.is_empty():
		return
	mods.clear()
	# Asleep, its bonuses wait: they come at grade D with its second socket.
	if is_asleep():
		return
	var span: Vector2 = GRADE_SHARES[grade()]
	for i: int in full.size():
		var value := full[i].value * lerpf(span.x, span.y, rolls[i])
		if WHOLE.has(full[i].stat):
			# Something counted never falls to nothing: one more arrow stays one more arrow.
			value = signf(full[i].value) * maxf(1.0, roundf(absf(value)))
		else:
			value = snappedf(value, 0.01)
		mods.append(StatMod.make(full[i].stat, full[i].kind, value, full[i].tag))


## Puts the links in a row from the first socket: as many as there were, and never past the last socket.
func pack_links() -> void:
	links.clear()
	for i: int in socket_count - 1:
		links.append(Vector2i(i, i + 1))


## Every socket connected to this one, including itself.
func group_of(index: int) -> Array[int]:
	var group: Array[int] = [index]
	var cursor := 0
	while cursor < group.size():
		var current := group[cursor]
		cursor += 1
		for link: Vector2i in links:
			var other := -1
			if link.x == current:
				other = link.y
			elif link.y == current:
				other = link.x
			if other >= 0 and not group.has(other):
				group.append(other)
	return group


## The longest row of sockets linked together.
func linked_sockets() -> int:
	return range(socket_count).map(func(i: int) -> int: return group_of(i).size()).max()


## He has ONE skill: the first skill rune in the sockets. Every support rune in the bracer feeds it,
## the first MOST_SUPPORTS of them, wherever they sit: links no longer decide that. One that does not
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


## Everything that changes his skills besides the runes: the bracer's own bonuses and his boons.
func skill_mods() -> Array[StatMod]:
	return mods + boons


## The skill in this socket: the main one with its supports, any other skill rune as it would be alone
## (it is not cast: see is_idle). Null when there is no skill.
func spec_at(socket: int) -> SkillSpec:
	var rune := sockets[socket]
	if rune == null or not rune.is_skill():
		return null
	return resolve()[0] if rune == main_rune() else SkillSpec.build(rune, [], skill_mods())


## Which skill this is, counted in socket order. That decides its key.
func skill_number(socket: int) -> int:
	var number := 0
	for i: int in socket:
		number += int(sockets[i] != null and sockets[i].is_skill())
	return number


## How help travels: one [link, support socket, skill socket] for each link on the way.
func flows() -> Array[Array]:
	var found: Array[Array] = []
	for skill: int in socket_count:
		if sockets[skill] == null or not sockets[skill].is_skill():
			continue
		# Walks out from the skill, and remembers the way back.
		var way := {skill: []}
		var queue: Array[int] = [skill]
		while not queue.is_empty():
			var at: int = queue.pop_front()
			if sockets[at] != null and sockets[at].supports(sockets[skill]):
				for link: Vector2i in way[at]:
					found.append([link, at, skill])
			for link: Vector2i in links:
				if link.x != at and link.y != at:
					continue
				var next := link.y if link.x == at else link.x
				if not way.has(next):
					way[next] = way[at] + [link]
					queue.append(next)
	return found


## Attack power of all skills together.
func power() -> float:
	var sum := 0.0
	for spec: SkillSpec in resolve():
		sum += spec.power()
	return sum
