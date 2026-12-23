class_name Bracer
extends RefCounted
## Sockets plus the links between them. Runes support each other when a chain of
## links connects them, directly or through other sockets.

signal changed

const SOCKETS := 4

## Link layouts to compare while prototyping. Later these come from loot.
const LAYOUTS: Array[Dictionary] = [
	{"title": "Worn Bracer", "links": [Vector2i(0, 1), Vector2i(2, 3)]},
	{"title": "Raider's Bracer", "links": [Vector2i(0, 1), Vector2i(1, 2)]},
	{"title": "Oathbound Bracer", "links": [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]},
]

var layout := 0
var sockets: Array[Rune] = []


func _init() -> void:
	sockets.resize(SOCKETS)


func title() -> String:
	return LAYOUTS[layout]["title"]


func links() -> Array:
	return LAYOUTS[layout]["links"]


func next_layout() -> void:
	layout = (layout + 1) % LAYOUTS.size()
	changed.emit()


## Puts a rune in a socket (or null to clear it) and returns what was there.
func set_socket(index: int, rune: Rune) -> Rune:
	var old := sockets[index]
	sockets[index] = rune
	changed.emit()
	return old


func swap(a: int, b: int) -> void:
	var held := sockets[a]
	sockets[a] = sockets[b]
	sockets[b] = held
	changed.emit()


func first_empty() -> int:
	return sockets.find(null)


## Every socket connected to this one, including itself.
func group_of(index: int) -> Array[int]:
	var group: Array[int] = [index]
	var cursor := 0
	while cursor < group.size():
		var current := group[cursor]
		cursor += 1
		for link: Vector2i in links():
			var other := -1
			if link.x == current:
				other = link.y
			elif link.y == current:
				other = link.x
			if other >= 0 and not group.has(other):
				group.append(other)
	return group


## Usable skills, in socket order.
func resolve(character_mods: Array[StatMod]) -> Array[SkillSpec]:
	var specs: Array[SkillSpec] = []
	for i: int in SOCKETS:
		var rune := sockets[i]
		if rune == null or not rune.is_skill():
			continue
		var linked: Array[Rune] = []
		for j: int in group_of(i):
			if sockets[j] != null and not sockets[j].is_skill():
				linked.append(sockets[j])
		specs.append(SkillSpec.build(rune, linked, character_mods))
	return specs
