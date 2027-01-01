class_name DeadNumbers
extends RefCounted
## What all the dead have alike. What each kind has of its own is in FoeNumbers. Only Balance turns them.

## What the dead gain with each round after the first: health and damage in percent of what stands in Foes.all.
static var round_health := 40.0
static var round_damage := 20.0
## The health of each named one who holds the arena where no boss is.
static var champion_health := 250.0
## Whoever comes this near to one of the dead, from rim to rim, is hurt by it without a blow: by this share of its blow, in
## percent. A boss's touch has nothing to do with his blow. It takes so many times what a common draugr's does.
static var touch_reach := 18.0
static var touch_share := 50.0
static var boss_touch := 2.0
## How long a boss's attacks show before they land, in percent of what stands in their own scripts: those of his own body, and those that reach far.
static var boss_near := 70.0
static var boss_far := 50.0
