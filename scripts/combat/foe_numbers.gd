class_name FoeNumbers
extends RefCounted
## What each kind of the dead has in the run being played: what its record ships (Foes.all), or what it was turned to.

## What the file calls each number of a kind, and how far it can go.
const COLUMNS: Array[String] = ["health", "damage", "speed", "first_stage"]
const MOST_OF: Array[float] = [20000.0, 500.0, 600.0, 11.0]
## The first stage of one who never comes.
const NEVER := 11
## What was turned for a kind: its health, damage, speed and first stage. Only those that were.
static var _turned: Dictionary[StringName, Array] = {}


static func numbers_of(kind: StringName) -> Vector3:
	var own := kind_row(kind)
	return Vector3(own[0], own[1], own[2])


## Its health, damage and speed, and the stage it first comes on.
static func kind_row(kind: StringName) -> Array:
	return _turned[kind] if _turned.has(kind) else kind_shipped(kind)


static func kind_shipped(kind: StringName) -> Array:
	var foe := Foes.of(kind)
	return [foe.health, foe.damage, foe.speed, foe.first_stage] if foe != null else [1.0, 0.0, 0.0, 0]


## Which of the COLUMNS a kind has.
static func columns(kind: StringName) -> Array[int]:
	var has: Array[int] = [0, 1, 2]
	if first_stage(kind) > 0:
		has.append(3)
	return has


static func set_kind(kind: StringName, column: int, value: float) -> void:
	var own := kind_row(kind).duplicate()
	own[column] = roundi(value) if column == 3 else value
	if own == kind_shipped(kind):
		_turned.erase(kind)
	else:
		_turned[kind] = own


static func is_turned(kind: StringName) -> bool:
	return _turned.has(kind)


## The kinds of which a number was turned.
static func turned() -> Array[StringName]:
	var kinds: Array[StringName] = []
	kinds.assign(_turned.keys())
	return kinds


## Back to what it ships as.
static func restore(kind: StringName) -> void:
	_turned.erase(kind)


static func reset() -> void:
	_turned.clear()


static func first_stage(kind: StringName) -> int:
	var foe := Foes.of(kind)
	return foe.first_stage if foe != null else 0
