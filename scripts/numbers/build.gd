class_name Build
extends RefCounted
## What he begins a run with, as the dev menu set it. Others read it; it is changed by the functions here and nowhere else.

const MOST_LEVEL := 50
## The skill the menu starts on.
static var skill: StringName = &"mjolnir"
## The support runes he begins with, empty for none, and the level of his skill rune and then of each of them.
static var supports: Array[StringName] = [&"", &"", &"", &""]
static var levels: Array[int] = [1, 1, 1, 1, 1]
## The artifacts he begins with.
static var artifacts: Array[StringName] = []
## The artifacts that no chest and no champion offers. He can still begin with one.
static var switched_off: Array[StringName] = []
## The dead leave experience and he chooses a rise at each level.
static var level_ups := true
## Nothing hurts him. Never saved.
static var deathless := false


static func set_skill(id: StringName) -> void:
	skill = id


static func set_support(at: int, id: StringName) -> void:
	supports[at] = id


static func set_level(at: int, level: int) -> void:
	levels[at] = clampi(level, 1, MOST_LEVEL)


## He begins with it, the last of those he holds, or without it.
static func hold(id: StringName, on: bool) -> void:
	artifacts.erase(id)
	if on:
		artifacts.append(id)


static func hold_none() -> void:
	artifacts.clear()


## Whether the run can offer an artifact.
static func offer(id: StringName, on: bool) -> void:
	switched_off.erase(id)
	if not on:
		switched_off.append(id)


static func set_level_ups(on: bool) -> void:
	level_ups = on


static func set_deathless(on: bool) -> void:
	deathless = on


## True when he begins as the game ships: one skill at its first level, and the rises. Which skill is his own choice.
static func is_plain() -> bool:
	return level_ups and artifacts.is_empty() and switched_off.is_empty() \
		and supports.all(func(id: StringName) -> bool: return id == &"") and levels.all(func(level: int) -> bool: return level == 1)


static func reset() -> void:
	supports.assign([&"", &"", &"", &""])
	levels.assign([1, 1, 1, 1, 1])
	artifacts.clear()
	switched_off.clear()
	level_ups = true
	deathless = false
