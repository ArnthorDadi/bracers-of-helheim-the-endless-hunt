class_name HuntMap
extends RefCounted
## The whole hunt laid out before it begins: a row of stages for every step of the way, the end boss alone at the top,
## and the roads between them. He may only step to a stage a road leads to from where he stands.

## How many stages stand side by side in every row but the last.
const COLUMNS := 3
## How often a road also branches to the row's neighbour, for each pair of neighbours.
const BRANCH_ODDS := 0.9

## What it was built from: the same seed lays out the same hunt.
var seed_used := 0
## rows[stage - 1] holds that stage's doors, by column.
var rows: Array[Array] = []
## links[stage - 1][column] holds the columns of the next row a road leads to. The last row has none.
var links: Array[Array] = []


## Its own dice, from the seed alone: nothing else in the hunt rolls differently for it.
static func build(from_seed: int) -> HuntMap:
	var map := HuntMap.new()
	map.seed_used = from_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = from_seed
	for stage: int in range(1, Run.LENGTH + 1):
		var doors := MapOffer.doors(stage, rng)
		if Run.is_last(stage):
			# One door at the top: the end boss, behind whichever of the three the dice name.
			map.rows.append([doors[rng.randi() % doors.size()]])
			continue
		# The doors come quiet, restless, cursed: shuffled, so a column is not a mood.
		for i: int in range(doors.size() - 1, 0, -1):
			var other := rng.randi() % (i + 1)
			var held := doors[i]
			doors[i] = doors[other]
			doors[other] = held
		map.rows.append(doors)
	for row: int in map.rows.size() - 1:
		var next_size := map.rows[row + 1].size()
		var out: Array[Array] = []
		for column: int in map.rows[row].size():
			# Straight on, always: so every stage has a way on, and every stage ahead a way in.
			out.append([mini(column, next_size - 1)])
		if next_size > 1:
			# Between two neighbours one road may branch across, never both ways: roads do not cross.
			for column: int in map.rows[row].size() - 1:
				if rng.randf() >= BRANCH_ODDS:
					continue
				if rng.randf() < 0.5:
					out[column].append(column + 1)
				else:
					out[column + 1].insert(0, column)
		map.links.append(out)
	return map


## The columns he may step to next, having taken `path` (one column for every stage begun).
## A path the map does not know, as from an old save, leaves every stage of the row open.
func reachable(path: Array[int]) -> Array[int]:
	var row := path.size()
	if row >= rows.size():
		return []
	var all: Array[int] = []
	for column: int in rows[row].size():
		all.append(column)
	if row == 0:
		return all
	var from := path[-1]
	if from < 0 or from >= links[row - 1].size():
		return all
	var open: Array[int] = []
	open.assign(links[row - 1][from])
	return open


## The doors he may choose from next, in column order.
func offers(path: Array[int]) -> Array[MapOffer]:
	var doors: Array[MapOffer] = []
	for column: int in reachable(path):
		doors.append(rows[path.size()][column])
	return doors


## The column a door stands in, in the row after `path`. -1 when it is not one of that row's.
func column_of(path: Array[int], door: MapOffer) -> int:
	if path.size() >= rows.size():
		return -1
	return rows[path.size()].find(door)
