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

@export_group("Support")
## Skills must have this tag. Empty supports any skill.
@export var needs_tag: StringName
@export var mods: Array[StatMod] = []


## Bonus from levels: 15% more damage for a skill, 2.5% more for skills a support is linked to.
func level_mod() -> StatMod:
	return StatMod.make(&"damage", StatMod.Kind.MORE, (level - 1) * (0.15 if is_skill() else 0.025))


func is_skill() -> bool:
	return kind == Kind.SKILL


func supports(skill: Rune) -> bool:
	return kind == Kind.SUPPORT and (needs_tag == &"" or skill.tags.has(needs_tag))
