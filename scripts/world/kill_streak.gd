class_name KillStreak
extends RefCounted
## Counts kills that follow each other quickly. For show: it gives no bonus.

## Seconds to make the next kill. Enough to run to the next pack, if the player hurries.
const WINDOW := 5.0
## Kills needed, name and color.
const TIERS: Array[Array] = [
	[10, "Bloodlust", Color(1.0, 0.8, 0.35)],
	[20, "Rampage", Color(1.0, 0.55, 0.2)],
	[35, "Massacre", Color(1.0, 0.3, 0.25)],
	[60, "Ragnarök", Color(0.8, 0.5, 1.0)],
]

var count := 0
var left := 0.0


## True when this kill reaches a new tier.
func add() -> bool:
	var before := tier_of(count)
	count += 1
	left = WINDOW
	return tier_of(count) > before


## True when the streak has just run out. `count` still holds it then, until `clear`.
func run_down(delta: float) -> bool:
	if count == 0:
		return false
	left -= delta
	return left <= 0.0


func clear() -> void:
	count = 0
	left = 0.0


## Index into TIERS, or -1 below the first.
static func tier_of(kills: int) -> int:
	var tier := -1
	while tier + 1 < TIERS.size() and kills >= int(TIERS[tier + 1][0]):
		tier += 1
	return tier


static func name_of(kills: int) -> String:
	var tier := tier_of(kills)
	return "" if tier < 0 else TIERS[tier][1]


static func color_of(kills: int, plain := Color.WHITE) -> Color:
	var tier := tier_of(kills)
	return plain if tier < 0 else TIERS[tier][2]
