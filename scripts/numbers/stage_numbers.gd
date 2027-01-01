class_name StageNumbers
extends RefCounted
## How long a run is, and what its stages hold. Only Balance turns them.

## Three rounds of three stages, which he is told are phases: in each, every place once. The third stage of each is a
## fight with all the bosses so far.
static var length := 9
## How many more of the dead stand in each group with each round after the first.
static var round_pack := 2
## How many named ones hold the arena of the last round's first stages, where no boss is.
static var champions := 4
## How many bosses may stand at once where all of them wait.
static var lords_most := 3
## How many stand in a pack at least: up to four more come with them.
static var pack := 9
## How many patches of mud, ice, water and lava lie on a stage, and how many spike plates in a barrow.
static var patches := 6
static var plates := 4
## Side rooms of a stage with a chest: he takes one of three artifacts. And how many support runes a fallen boss lays out
## for him to take one of.
static var chests := 1
static var boss_runes := 3
## How many rooms of a stage hold the dead, and how many more with each round.
static var fights := 5
static var round_fights := 1
## The shrine of Hel in a side room: the chance of one on a stage, in percent, and what its chest costs him of his whole
## health, in percent. It never takes the last of it.
static var shrine_chance := 40.0
static var shrine_price := 20.0
## In how many rooms of a stage a monument stands.
static var monuments := 2
## The minutes a stage lasts. None: he looks through a floor of rooms as long as he likes.
static var minutes := 0.0
## The spring in a side room: the share of his whole health it gives back, in percent, as much as a rest in Slay the
## Spire. Each stage from the second round on has one with this chance, in percent, and with so much more for him who
## comes there with less than Bare.SPRING_LOW of his health.
static var spring_share := 30.0
static var spring_chance := 33.0
static var spring_more := 12.0
