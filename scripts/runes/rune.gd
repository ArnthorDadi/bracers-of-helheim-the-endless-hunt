class_name Rune
extends Resource
## A skill rune does something on its own. A support rune changes linked skills.

enum Kind { SKILL, SUPPORT }
enum Shape { NONE, PROJECTILE, SLAM, NOVA }

@export var id: StringName
@export var title: String
@export_multiline var description: String
@export var kind: Kind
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

@export_group("Support")
## Skills must have this tag. Empty supports any skill.
@export var needs_tag: StringName
@export var mods: Array[StatMod] = []


func is_skill() -> bool:
	return kind == Kind.SKILL


func supports(skill: Rune) -> bool:
	return kind == Kind.SUPPORT and (needs_tag == &"" or skill.tags.has(needs_tag))
