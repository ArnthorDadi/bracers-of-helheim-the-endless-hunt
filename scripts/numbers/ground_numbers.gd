class_name GroundNumbers
extends RefCounted
## What the ground does to whoever stands on it: spikes, mud, lava and water. Only Balance turns them.

## The health that spikes in the floor take from him, and lightning in the water he stands in, at most.
static var spikes := 4.0
static var shock := 3.0
## What mud does to him: the share of his speed and of a dodge's length he keeps, in percent, and the seconds both
## last after he has left it. The dead keep the same share of their speed, but only while they stand in it.
static var mud_speed := 55.0
static var mud_dodge := 50.0
static var mud_time := 1.0
## Lava: the health it takes from him each time it burns him, and from one of the dead, the seconds from one burn to the next, and the share of
## his speed anyone keeps in it, in percent.
static var lava_damage := 2.0
static var lava_foes := 1.0
static var lava_wait := 0.5
static var lava_speed := 55.0
## Water soaks whoever stands in it, him and the dead alike: for so many seconds after they have left it, lightning
## does so many percent more to them, and fire so many percent less.
static var soak_time := 10.0
static var soak_lightning := 50.0
static var soak_fire := 50.0


## Times what a blow of an element does to one who is soaked.
static func soaked(element: StringName) -> float:
	return 1.0 + soak_lightning / 100.0 if element == &"lightning" else 1.0 - soak_fire / 100.0 if element == &"fire" else 1.0
