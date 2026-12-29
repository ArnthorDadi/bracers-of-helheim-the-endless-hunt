class_name HuntMap
extends RefCounted
## The whole hunt laid out before it begins: a row of stages for every step of the way, three rows to a place (Realm),
## the end boss alone at the top, and the roads between them. He may only step to a stage a road leads to from where he stands.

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
## `smith`, `shrine` and `cairn` are the odds that a row holds one: Brokk, a shrine of Hel, a fallen hunter's cairn.
static func build(from_seed: int, smith := MapOffer.SMITH_ODDS, shrine := MapOffer.SHRINE_ODDS, cairn := MapOffer.CAIRN_ODDS, site := MapOffer.SITE_ODDS, trove := MapOffer.TROVE_ODDS, shop := MapOffer.SHOP_ODDS, omen := MapOffer.OMEN_ODDS, elite := MapOffer.ELITE_ODDS) -> HuntMap:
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
	# Every stage of a place is of that place, whatever ground the dice laid: they are thrown all the same, so a seed's
	# dangers, prizes and roads stay as they were.
	for row: int in map.rows.size() - 1:
		for door: MapOffer in map.rows[row]:
			door.biome = Realm.BIOMES[Realm.of(row + 1)]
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
	# Whom he may meet on the way, set out from the start so a road can be chosen for them.
	# Dice of their own, so the stages and roads stay as they were on a seed. Never before the first stage nor on the end boss's.
	var meet := RandomNumberGenerator.new()
	meet.seed = from_seed + 1
	for row: int in range(1, map.rows.size() - 1):
		var free: Array = map.rows[row].duplicate()
		for kind: int in 3:
			var odds: float = [smith, shrine, cairn][kind]
			var roll := meet.randf()
			var pick := meet.randi()
			if roll >= odds or free.is_empty():
				continue
			# One of them a stage at most.
			var door: MapOffer = free.pop_at(pick % free.size())
			if kind == 0:
				door.smith = true
			elif kind == 1:
				door.shrine = true
			else:
				door.cairn = true
	# Rest sites: rooms with no fight, one a row at most, on a stage no one waits on. Dice of their own again.
	var camp := RandomNumberGenerator.new()
	camp.seed = from_seed + 2
	for stage: int in range(MapOffer.SITE_FIRST, MapOffer.SITE_LAST + 1):
		var roll := camp.randf()
		var pick := camp.randi()
		var bare: Array = map.rows[stage - 1].filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine and not door.cairn)
		if roll < site and not bare.is_empty():
			(bare[pick % bare.size()] as MapOffer).make_site()
	# Treasure rooms, on the same stages and by dice of their own: a chest and no fight, never where a rest site stands.
	var hoard := RandomNumberGenerator.new()
	hoard.seed = from_seed + 3
	for stage: int in range(MapOffer.SITE_FIRST, MapOffer.SITE_LAST + 1):
		var roll := hoard.randf()
		var pick := hoard.randi()
		var bare: Array = map.rows[stage - 1].filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine and not door.cairn and not door.site)
		if roll < trove and not bare.is_empty():
			(bare[pick % bare.size()] as MapOffer).make_trove()
	# Merchants, on the same stages and by dice of their own: never where another room without a fight stands.
	var trade := RandomNumberGenerator.new()
	trade.seed = from_seed + 4
	for stage: int in range(MapOffer.SITE_FIRST, MapOffer.SITE_LAST + 1):
		var roll := trade.randf()
		var pick := trade.randi()
		var bare: Array = map.rows[stage - 1].filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine and not door.cairn and not door.site)
		if roll < shop and not bare.is_empty():
			(bare[pick % bare.size()] as MapOffer).make_shop()
	# Omens, on the same stages and by dice of their own: only where a fight still waits behind another door of the row.
	var fate := RandomNumberGenerator.new()
	fate.seed = from_seed + 5
	for stage: int in range(MapOffer.SITE_FIRST, MapOffer.SITE_LAST + 1):
		var roll := fate.randf()
		var pick := fate.randi()
		var bare: Array = map.rows[stage - 1].filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine and not door.cairn and not door.site)
		var fights: Array = map.rows[stage - 1].filter(func(door: MapOffer) -> bool: return not door.site)
		if roll < omen and not bare.is_empty() and fights.size() >= 2:
			(bare[pick % bare.size()] as MapOffer).make_omen()
	# Elite hunts, on the same stages and by dice of their own: a fight, so never a room without one, and never where someone waits.
	var dread := RandomNumberGenerator.new()
	dread.seed = from_seed + 6
	for stage: int in range(MapOffer.SITE_FIRST, MapOffer.SITE_LAST + 1):
		var roll := dread.randf()
		var pick := dread.randi()
		var bare: Array = map.rows[stage - 1].filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine and not door.cairn and not door.site)
		if roll < elite and not bare.is_empty():
			(bare[pick % bare.size()] as MapOffer).elite = true
	return map


## His own cairn, where he last fell: on a stage of that row that holds no one else, in place of any other cairn there.
func raise_cairn(stage: int, gift: int, by: String) -> void:
	if stage < 2 or stage >= rows.size():
		return
	var row: Array = rows[stage - 1]
	var free: Array = row.filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine and not door.site)
	if free.is_empty():
		return
	for door: MapOffer in row:
		door.cairn = false
	var own: MapOffer = free[seed_used % free.size()]
	own.cairn = true
	own.cairn_gift = gift
	own.cairn_by = by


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
