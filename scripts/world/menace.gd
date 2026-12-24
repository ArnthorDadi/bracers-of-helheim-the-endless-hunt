class_name Menace
## How hard the enemies are, all of it in one place. Set high on purpose: past fair, to be turned
## down after playing. 1.0 is the game as it was before; `calm()` sets all of it back to that.

## Every enemy but a boss.
static var health := 1.6
static var damage := 1.8
static var speed := 1.15
## How many stand in a pack.
static var pack := 1.3
static var boss_health := 1.5
static var boss_damage := 1.4
## Two leapers a pack from their first map, a warlock with every second pack instead of every third,
## and archers loose twice from the third map instead of the sixth.
static var more_kinds := true
## How fast the swarm's groups follow each other. 0 is no swarm at all.
static var swarm := 1.0


static func wild() -> void:
	health = 1.6
	damage = 1.8
	speed = 1.15
	pack = 1.3
	boss_health = 1.5
	boss_damage = 1.4
	more_kinds = true
	swarm = 1.0


## The game as it was. The checks run on this: they are about what enemies do, not how hard they hit.
static func calm() -> void:
	health = 1.0
	damage = 1.0
	speed = 1.0
	pack = 1.0
	boss_health = 1.0
	boss_damage = 1.0
	more_kinds = false
	swarm = 0.0
