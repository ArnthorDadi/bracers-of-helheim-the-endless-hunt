class_name Rune
extends Resource
## A skill rune does something on its own. A support rune changes linked skills.

enum Kind { SKILL, SUPPORT }
enum Shape { NONE, PROJECTILE, SLAM, NOVA, BOLT }

@export var id: StringName
@export var title: String
@export_multiline var description: String
## What it does in a word or two, to read at a glance.
@export var short: String
@export var kind: Kind
## Finding a rune you own raises its level.
@export var level := 1
## More damage for each level past the first: his own for a skill, that of the skill it is linked to for a support.
@export var per_level: float
## Parts of a level more or less, by how the cards he found of it were kept (Keeping): a quarter less from one kept
## badly, a quarter more from one in a case.
@export var grade := 0.0
@export var color: Color
## Line segments (pairs of points) in a 0..1 box.
@export var glyph: PackedVector2Array

@export_group("Skill")
@export var shape: Shape
@export var element: StringName
@export var tags: Array[StringName] = []
@export var damage: float
@export var cooldown: float
@export var radius: float
## Enemies a thrown skill passes through with no support at all.
@export var pierces: int
## How many it throws, and the enemies it jumps to, with no support at all; and the share of its damage each jump of
## lightning costs.
@export var projectiles := 1
@export var chains: int
@export var falloff: float

@export_group("Support")
## Skills must have this tag. Empty supports any skill.
@export var needs_tag: StringName
@export var mods: Array[StatMod] = []


## Bonus from levels.
func level_mod() -> StatMod:
	return StatMod.make(&"damage", StatMod.Kind.MORE, (level - 1 + grade) * per_level)


func is_skill() -> bool:
	return kind == Kind.SKILL


func supports(skill: Rune) -> bool:
	return kind == Kind.SUPPORT and (needs_tag == &"" or skill.tags.has(needs_tag))
