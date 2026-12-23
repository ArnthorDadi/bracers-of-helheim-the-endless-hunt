class_name Bracer
extends RefCounted
## Sockets plus the links between them. Runes support each other when a chain of
## links connects them, directly or through other sockets.

enum Rarity { NORMAL, MAGIC, RARE, MYTHIC }

const MAX_SOCKETS := 4
const COLORS: Array[Color] = [Color("c8ccd4"), Color("7d9bff"), Color("ffe066"), Color("ff8a3c")]

var title := "Worn Bracer"
var rarity := Rarity.NORMAL
## Set by its creator. Runes fit in the first `socket_count` sockets.
var socket_count := MAX_SOCKETS
var links: Array[Vector2i] = [Vector2i(0, 1), Vector2i(2, 3)]
var mods: Array[StatMod] = []
var sockets: Array[Rune] = []


func _init() -> void:
	sockets.resize(MAX_SOCKETS)


func color() -> Color:
	return COLORS[rarity]


func first_empty() -> int:
	for i: int in socket_count:
		if sockets[i] == null:
			return i
	return -1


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


## Usable skills, in socket order.
func resolve() -> Array[SkillSpec]:
	var specs: Array[SkillSpec] = []
	for i: int in socket_count:
		var rune := sockets[i]
		if rune == null or not rune.is_skill():
			continue
		var linked: Array[Rune] = []
		for j: int in group_of(i):
			if sockets[j] != null and not sockets[j].is_skill():
				linked.append(sockets[j])
		specs.append(SkillSpec.build(rune, linked, mods))
	return specs


## The skill in this socket with its supports. Null when there is no skill.
func spec_at(socket: int) -> SkillSpec:
	for spec: SkillSpec in resolve():
		if spec.rune == sockets[socket]:
			return spec
	return null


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


func describe() -> String:
	var lines: PackedStringArray = [title, "%d sockets, %d links" % [socket_count, links.size()]]
	for mod: StatMod in mods:
		lines.append(mod.describe())
	return "\n".join(lines)
