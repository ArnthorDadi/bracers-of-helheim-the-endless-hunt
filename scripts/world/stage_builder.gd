class_name StageBuilder
extends RefCounted
## Fills a level with a stage: walls and torches, the floor, what stands and lies on it, and the dead who wait there.
## The level has its map, its depth and its realm by then, and nothing on it. Whatever is built is the level's: this is
## done with once it has built.

const TALL_WALL := 74.0
## Cells between two torches, at least.
const TORCH_GAP := 7.0
## How far apart the dead of a group stand, and the turn from one of them to the next in their spiral.
const RANK_GAP := 46.0
const GOLDEN_TURN := 2.39996
## Places tried for each of a group before the rest stand on any floor near by.
const SPIRAL_TRIES := 5
## From this stage on the kinds that leap and cast come in greater number.
const MORE_KINDS_FROM := 3
## Archers in a pack on the first stage they come, and at most.
const ARCHERS := 2
const MOST_ARCHERS := 4
const BLOATED_MORE := 3
const WOLF_PACK_SHARE := 0.6
const SHIELDS_EACH := 3
const HEXERS_EACH := 2
## In the rooms next to the start of the first stage the packs are smaller and have no elite. He meets them with one rune
## and nothing found.
const FIRST_PACK_SHARE := 0.5
## Share of the cells in front of a wall where something stands, and how far from the start the first may be.
const PROPPED := 0.16
const PROP_FREE := 3.0
## How much room a landmark keeps to itself, in cells.
const LANDMARK_ROOM := 2.2
## Cells between the middles of two patches of mud that cannot touch.
const MIRES_APART := 5
## What stands in each lord's arena, how many, how far from its middle the outer and the inner of them, how much floor
## each needs around it, and how far from a gate it stays.
const COVER_OF: Dictionary[StringName, Cover.Kind] = {&"jarl": Cover.Kind.PILLAR, &"garm": Cover.Kind.BRAZIER, &"seer": Cover.Kind.STONE}
const COVERS := 6
const COVER_RING := 330.0
const COVER_INNER := 0.62
const COVER_BERTH := 110.0
const COVER_FROM_GATE := 260.0
## What a drawing can name to stand on its floor (RoomTemplate.THINGS): a small thing, or a great one.
const THINGS: Dictionary[StringName, int] = {
	&"urn": Prop.Kind.URN, &"pillar": Prop.Kind.PILLAR, &"rune_stone": Prop.Kind.RUNE_STONE, &"ice_spikes": Prop.Kind.ICE_SPIKES,
	&"boulder": Prop.Kind.BOULDER, &"anvil": Prop.Kind.ANVIL, &"brazier": Prop.Kind.BRAZIER,
}
const GREAT_THINGS: Dictionary[StringName, int] = {
	&"skull": Landmark.Kind.SKULL, &"prow": Landmark.Kind.PROW, &"sword": Landmark.Kind.SWORD, &"tree": Landmark.Kind.TREE,
	&"statue": Landmark.Kind.STATUE, &"ribs": Landmark.Kind.RIBS, &"furnace": Landmark.Kind.FURNACE, &"stones": Landmark.Kind.STONES,
}

var _level: Level
var _map: DungeonMap
var _biome: Biome
var _depth: int
var _rng: RandomNumberGenerator
var _actors: Node2D
## Whether a cell of the floor is there for him to see.
var _shows: Callable


func _init(level: Level, shows := Callable()) -> void:
	_level = level
	_map = level.map
	_biome = level.biome
	_depth = level.depth
	_rng = level.rng
	_actors = level.actors
	_shows = shows


func build() -> void:
	_build_walls()
	_lay_floor()
	_dress_rooms()
	_stand_things()
	_stand_props()
	_lay_mires()
	_lay_plates()
	_populate()
	_stand_covers()


func _build_walls() -> void:
	var tall := {}
	for x: int in range(-1, DungeonMap.SIZE + 1):
		for y: int in range(-1, DungeonMap.SIZE + 1):
			var cell := Vector2i(x, y)
			if _map.is_floor(cell) or not _touches_floor(cell):
				continue
			# Walls that would hide floor behind them are cut low.
			var hides := false
			for behind: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-2, -1), Vector2i(-1, -2), Vector2i(-2, -2)]:
				hides = hides or _map.is_floor(cell + behind)
			var wall := Wall.create(cell, 14.0 if hides else TALL_WALL, _biome)
			_actors.add_child(wall)
			if not hides:
				tall[cell] = wall
	_hang_torches(tall)


## `tall` has a wall for each cell. The boss's arena chooses first, so it always gets its own.
func _hang_torches(tall: Dictionary) -> void:
	var taken: Array[Vector2i] = []
	for cold: bool in [true, false]:
		for cell: Vector2i in tall:
			var side := _open_side(cell)
			if side == 0.0 or taken.any(func(other: Vector2i) -> bool: return Vector2(cell - other).length() < TORCH_GAP):
				continue
			var front := cell + (Vector2i(0, 1) if side < 0.0 else Vector2i(1, 0))
			if _map.in_arena(front) != cold:
				continue
			var torch := Torch.create(_level.player, side, Torch.COLD_FIRE if cold else Torch.FIRE)
			(tall[cell] as Wall).add_child(torch)
			(tall[cell] as Wall).bare = true
			_level.torches.append(torch)
			taken.append(cell)


## Which face of a wall looks onto floor: -1 for the left, 1 for the right, 0 for neither.
func _open_side(cell: Vector2i) -> float:
	if _map.is_floor(cell + Vector2i(0, 1)):
		return -1.0
	return 1.0 if _map.is_floor(cell + Vector2i(1, 0)) else 0.0


func _touches_floor(cell: Vector2i) -> bool:
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			if _map.is_floor(cell + Vector2i(dx, dy)):
				return true
	return false


## In squares, so the renderer can skip those out of sight.
func _lay_floor() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = _rng.seed
	noise.frequency = 0.16
	for x: int in range(0, DungeonMap.SIZE, FloorTiles.CELLS):
		for y: int in range(0, DungeonMap.SIZE, FloorTiles.CELLS):
			# Most of the grid is solid rock, and a square of it has nothing to draw.
			if not _has_floor(Rect2i(x, y, FloorTiles.CELLS, FloorTiles.CELLS)):
				continue
			var tiles := FloorTiles.create(_map, Vector2i(x, y), noise, _biome, _shows)
			_level.floor_pieces.append(tiles)
			_level.add_child(tiles)


func _has_floor(area: Rect2i) -> bool:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if _map.is_floor(Vector2i(x, y)):
				return true
	return false


## What makes a floor easy to read: a few of the rooms have a thing of their own to know them by (StageNumbers.monuments;
## in every room they would be nothing to look at), every side room holds something, and a light in the way there says what. The boss's gates burn red from the start.
func _dress_rooms() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _rng.seed * 41 + 577
	var marked := _rooms_apart(StageNumbers.monuments, dice)
	var kinds := Landmark.pick(marked.size(), _biome.kind, dice)
	for i: int in marked.size():
		var mark := Landmark.create(kinds[i], DungeonMap.to_ground(marked[i].far_corner()), _biome)
		_level.landmarks.append(mark)
		_map.props.append(mark.ground)
		_actors.add_child(mark)
	var sides := _map.plan.of_kind(RoomPlan.Kind.SIDE)
	# The first of them, as good as any: which places have a side room is by the map's dice.
	for i: int in mini(StageNumbers.chests, sides.size()):
		var side: RoomPlan.Room = sides.pop_front()
		var chest := Chest.create(_level, DungeonMap.to_ground(Vector2(side.holds())), true)
		_actors.add_child(chest)
		_light_way(_map.plan.door_of(side), Vector2(side.middle()), Artifacts.COLOR, &"chest", func() -> bool: return is_instance_valid(chest) and not chest.opened)
	if _level.has_shrine and not sides.is_empty():
		var side: RoomPlan.Room = sides.pop_front()
		var altar := Chest.create(_level, DungeonMap.to_ground(Vector2(side.holds())))
		altar.wants_blood = true
		_level.shrine = altar
		_actors.add_child(altar)
		_light_way(_map.plan.door_of(side), Vector2(side.middle()), Chest.BLOOD, &"blood", func() -> bool: return is_instance_valid(altar) and not altar.opened)
	for side: RoomPlan.Room in sides:
		var spring := Wellspring.create(_level, DungeonMap.to_ground(Vector2(side.holds())))
		_level.springs.append(spring)
		_map.props.append(spring.ground)
		_actors.add_child(spring)
		_light_way(_map.plan.door_of(side), Vector2(side.middle()), Wellspring.COLOR, &"spring", func() -> bool: return is_instance_valid(spring) and not spring.spent)
	# Just outside the arena, where its bars will stand.
	var lair: RoomPlan.Room = _map.plan.of_kind(RoomPlan.Kind.BOSS)[0]
	_light_way(_map.plan.gate_of(lair), Vector2(_map.arena), Seal.COLOR, &"boss", func() -> bool: return _level.is_guarded() and not _level.sealed)


## Up to `count` rooms of the way that have a corner for it, no two of them next to each other while there are others.
func _rooms_apart(count: int, dice: RandomNumberGenerator) -> Array[RoomPlan.Room]:
	var left := _map.plan.of_kind(RoomPlan.Kind.FIGHT).filter(func(room: RoomPlan.Room) -> bool: return room.has_corner() and room.things.is_empty())
	var chosen: Array[RoomPlan.Room] = []
	while chosen.size() < count and not left.is_empty():
		var apart := left.filter(func(room: RoomPlan.Room) -> bool: return not _map.plan.ways.any(func(way: Vector2i) -> bool:
			var ends := [_map.plan.rooms[way.x], _map.plan.rooms[way.y]]
			return ends.has(room) and chosen.any(func(other: RoomPlan.Room) -> bool: return ends.has(other))))
		var from := left if apart.is_empty() else apart
		var room: RoomPlan.Room = from[dice.randi() % from.size()]
		left.erase(room)
		chosen.append(room)
	return chosen


## A light across a way at `at`, a place on the grid. The way leads to `to`.
func _light_way(at: Vector2, to: Vector2, color: Color, holds_what: StringName, holds: Callable) -> void:
	var way := (to - at).abs()
	var across := (Vector2(0, 1) if way.x > way.y else Vector2(1, 0)) * (RoomPlan.WAY * DungeonMap.BLOCK / 2.0 - 0.3)
	var light := Doorlight.create(DungeonMap.to_ground(at), DungeonMap.to_ground(across), color, holds_what, holds)
	_level.doorlights.append(light)
	_actors.add_child(light)


## What the drawings of the rooms have standing on their floors: an anvil, a brazier, a great skull. He walks around
## each, and so do the dead.
func _stand_things() -> void:
	for room: RoomPlan.Room in _map.plan.rooms:
		for thing: Array in room.things:
			var ground := DungeonMap.to_ground(Vector2(thing[0]) + Vector2(0.5, 0.5))
			if GREAT_THINGS.has(thing[1]):
				var mark := Landmark.create(GREAT_THINGS[thing[1]], ground, _biome)
				_level.great_things.append(mark)
				_actors.add_child(mark)
			else:
				var prop := Prop.create(THINGS[thing[1]], ground, _biome, hash(thing[0]) + _rng.seed)
				_actors.add_child(prop)
			_map.props.append(ground)


## Things to look at, against the walls at the back of the floor so nothing in front hides them: in a room where its
## drawing has them, and wherever its turn has left a wall behind one; in the ways, here and there.
## Their own dice: looks never change how a map plays.
func _stand_props() -> void:
	if _biome.props.is_empty():
		return
	var drawn := {}
	for room: RoomPlan.Room in _map.plan.rooms:
		for cell: Vector2i in room.cells_of(RoomTemplate.PROP):
			drawn[cell] = true
	var niches := {}
	for block: Vector2i in _map.plan.way_props:
		niches[block] = true
	var kept: Array[Vector2] = []
	for mark: Landmark in _level.landmarks + _level.great_things:
		kept.append(DungeonMap.to_grid(mark.ground))
	var dice := RandomNumberGenerator.new()
	for x: int in DungeonMap.SIZE:
		for y: int in DungeonMap.SIZE:
			var cell := Vector2i(x, y)
			if not _map.is_floor(cell) or Vector2(cell - _map.start).length() < PROP_FREE:
				continue
			var room := _map.room_at(cell)
			if room != null and not drawn.has(cell):
				continue
			var back := Vector2.ZERO
			for side: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1)]:
				if not _map.is_floor(cell + side):
					back += Vector2(side)
			dice.seed = hash(cell) + _rng.seed
			# In the niche of a way one stands in its back corner, and nowhere else in it.
			var in_niche: bool = niches.get(cell / DungeonMap.BLOCK, false)
			if back == Vector2.ZERO or room == null and not in_niche and dice.randf() > PROPPED:
				continue
			niches[cell / DungeonMap.BLOCK] = false
			if kept.any(func(place: Vector2) -> bool: return place.distance_to(Vector2(cell)) < LANDMARK_ROOM):
				continue
			var kind := _biome.props[dice.randi() % _biome.props.size()]
			var prop := Prop.create(kind, DungeonMap.to_ground(Vector2(cell) + back * 0.22), _biome, dice.randi())
			_level.props.append(prop)
			_actors.add_child(prop)


## Mud where the drawings of the rooms have it. StageNumbers.patches is the most a floor holds: a room's mud is laid whole or not
## at all, room after room in an order of its own dice, so the map is built the same with or without it.
func _lay_mires() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _rng.seed * 31 + 977
	for pool: Array in _pools(_drawn(RoomTemplate.MIRE, StageNumbers.patches, dice)):
		var kind := Mire.kind_of(_biome, _level.mires.size())
		for cell: Vector2i in pool:
			# From the middle of a tile, for it is cut from whole tiles.
			var mire := Mire.create(DungeonMap.to_ground(Vector2(cell)), dice.randi(), Mire.REACH, kind, _map)
			_level.mires.append(mire)
			_actors.add_child(mire)


## These cells in groups: patches on two of one group may touch, so they are of one kind.
static func _pools(cells: Array[Vector2i]) -> Array[Array]:
	var pools: Array[Array] = []
	for cell: Vector2i in cells:
		var joined: Array = [cell]
		for pool: Array in pools.duplicate():
			if pool.any(func(other: Vector2i) -> bool: return maxi(absi(other.x - cell.x), absi(other.y - cell.y)) < MIRES_APART):
				pools.erase(pool)
				joined = pool + joined
		pools.append(joined)
	return pools


## Spike plates in a barrow's floor, where the drawings have them, and no more than StageNumbers.plates on a floor: whole rooms
## of them, as the mud. Their own dice.
func _lay_plates() -> void:
	if _biome.kind != Biome.Kind.BARROW:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = _rng.seed * 37 + 1231
	for cell: Vector2i in _drawn(RoomTemplate.PLATE, StageNumbers.plates, dice):
		var plate := SpikePlate.create(DungeonMap.to_ground(Vector2(cell) + Vector2(0.5, 0.5)), _level)
		_level.plates.append(plate)
		_actors.add_child(plate)


## The cells of this mark in the drawings of the rooms where the dead wait, `most` of them at most: all of a room's or none.
func _drawn(mark: String, most: int, dice: RandomNumberGenerator) -> Array[Vector2i]:
	var rooms := _map.plan.of_kind(RoomPlan.Kind.FIGHT)
	var found: Array[Vector2i] = []
	while not rooms.is_empty():
		var room: RoomPlan.Room = rooms.pop_at(dice.randi() % rooms.size())
		var cells := room.cells_of(mark)
		if found.size() + cells.size() <= most:
			found.append_array(cells)
	return found


func _populate() -> void:
	if Bare.has_champions(_depth):
		_place_champions()
	elif Bare.is_finale(_depth):
		_level.coming.assign(Bare.lords_of(_depth))
		var first_lord: Vector2i = _level.coming.pop_front()
		_level.stand_boss(first_lord.x)
		_level.boss.stand_together(first_lord.y)
	else:
		_level.stand_boss(Level.boss_of(_depth))
	var first := first_packs(_map.room_spots())
	for room: RoomPlan.Room in _map.plan.of_kind(RoomPlan.Kind.FIGHT):
		for group: Array in room.groups:
			muster(room, group[0], group[1], first.has(group[0]))
	_plan_waves()


## What stands in the lord's arena, in a ring around its middle: pillars for Hrodvar, braziers for Garm, rune stones
## for Gullveig, and all three where they gather. None where no lord waits. Clear of the middle, where he stands and
## calls the dead, and of the gates, where the hunter comes in.
func _stand_covers() -> void:
	if _level.boss == null:
		return
	var kinds: Array[Cover.Kind] = [COVER_OF.get(_level.boss.kind, Cover.Kind.PILLAR)]
	if Bare.is_finale(_depth):
		kinds = [Cover.Kind.PILLAR, Cover.Kind.BRAZIER, Cover.Kind.STONE]
	var dice := RandomNumberGenerator.new()
	dice.seed = _rng.seed * 29 + 811
	var middle := _map.boss_at()
	var gates := _map.gates().map(func(gate: Vector2i) -> Vector2: return DungeonMap.to_ground(Vector2(gate)))
	var first := dice.randf() * TAU
	for i: int in COVERS:
		var at := middle + Vector2.from_angle(first + TAU * i / COVERS) * (COVER_RING if i % 2 == 0 else COVER_RING * COVER_INNER)
		# On floor with floor all round it, so there is a way past on every side.
		var is_open := range(8).all(func(side: int) -> bool: return _map.in_arena(DungeonMap.to_cell(at + Vector2.from_angle(TAU * side / 8.0) * COVER_BERTH)))
		if not is_open or gates.any(func(gate: Vector2) -> bool: return gate.distance_to(at) < COVER_FROM_GATE):
			continue
		var cover := Cover.create(kinds[i % kinds.size()], at, _biome, dice.randi())
		_actors.add_child(cover)
		_level.covers.append(cover)
		_map.props.append(at)


## Named ones around the middle of the arena, no two alike.
func _place_champions() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _level.map_seed_used * 53 + 211
	var names: Array = range(Foes.elites().size())
	for i: int in StageNumbers.champions:
		var champion := _level.spawn(Foes.of(&"draugr").scene(), _map.boss_at() + Vector2.from_angle(TAU * i / StageNumbers.champions) * 130.0)
		champion.is_champion = true
		champion.make_elite(names.pop_at(dice.randi() % names.size()))
		_level.guards.append(champion)


## The spots he is likely to reach first, on the first stage only. He may take any door: behind each of them it is as easy.
func first_packs(packs: Array[Vector2i]) -> Array[Vector2i]:
	if _depth > 1:
		return []
	return packs.filter(func(spot: Vector2i) -> bool: return _map.room_at(spot).far == 1)


## A group of the dead at its mark in a room. Its drawing says who they are, the numbers say how many, and they stand
## as a host does: shields toward the middle of the room, and those who shoot and cast behind.
func muster(room: RoomPlan.Room, spot: Vector2i, wanted: StringName, is_first: bool) -> void:
	var role := wanted if _comes(wanted) else &"horde"
	var pack_at := DungeonMap.to_ground(Vector2(spot) + Vector2(0.5, 0.5))
	var size := float(StageNumbers.pack + StageNumbers.round_pack * (Bare.round_of(_depth) - 1) + _rng.randi_range(0, 4))
	# Who, and how far back each stands: 0 in front, 2 behind.
	var host: Array[Array] = []
	for i: int in roundi(size * (WOLF_PACK_SHARE if role == &"wolves" else FIRST_PACK_SHARE if is_first else 1.0)):
		var scene := Foes.of(&"wolf").scene() if role == &"wolves" else kind_at(i, role)
		host.append([scene, 2 if scene == Foes.of(&"archer").scene() else 1])
	# In the last round each group has a named one, before that most of them.
	var is_led := _rng.randf() < 0.6 or Bare.round_of(_depth) >= 3
	var leads := -1
	if is_led and not is_first:
		leads = host.size()
		host.append([Foes.of(&"wolf").scene() if role == &"wolves" else Foes.of(&"draugr").scene(), 1])
	if not is_first:
		if role == &"shields":
			for i: int in SHIELDS_EACH:
				host.append([Foes.of(&"shield_bearer").scene(), 0])
		# Never with the shield-bearers: her shields on theirs would be too much.
		if role == &"horde" and _depth >= _from(&"chanter"):
			host.append([Foes.of(&"chanter").scene(), 2])
		if role == &"ranged":
			if _depth >= _from(&"warlock"):
				host.append([Foes.of(&"warlock").scene(), 2])
			for i: int in HEXERS_EACH if _depth >= _from(&"hexer") else 0:
				host.append([Foes.of(&"hexer").scene(), 2])
	var places := places_around(room, pack_at, host.size())
	# The nearest to the middle of the room first.
	var heart := DungeonMap.to_ground(Vector2(room.heart()) + Vector2(0.5, 0.5))
	places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(heart) < b.distance_squared_to(heart))
	var order: Array = range(host.size())
	order.sort_custom(func(a: int, b: int) -> bool: return host[a][1] < host[b][1] or host[a][1] == host[b][1] and a < b)
	var pack: Array[Draugr] = []
	for i: int in order.size():
		var enemy := _level.spawn(host[order[i]][0], places[i])
		if order[i] == leads:
			enemy.make_elite(_rng.randi() % Foes.elites().size())
		pack.append(enemy)
	for enemy: Draugr in pack:
		enemy.pack = pack


## Places for so many of the dead around `at`, in a spiral as seeds lie in a sunflower. All on the floor of the room,
## and none within ENTRY_FREE of where he can step in.
func places_around(room: RoomPlan.Room, at: Vector2, count: int) -> Array[Vector2]:
	var entries := _map.entries_of(room).map(func(cell: Vector2i) -> Vector2: return DungeonMap.to_ground(Vector2(cell)))
	var is_free := func(place: Vector2) -> bool:
		return _level.is_in_room(room, place) and entries.all(func(entry: Vector2) -> bool: return entry.distance_to(place) >= Level.ENTRY_FREE) \
			and not Array(_map.props).any(func(prop: Vector2) -> bool: return prop.distance_to(place) < DungeonMap.PROP_RADIUS + Draugr.RADIUS)
	var turn := _rng.randf() * TAU
	var places: Array[Vector2] = []
	for i: int in count * SPIRAL_TRIES:
		if places.size() == count:
			return places
		var place := at + Vector2.from_angle(turn + i * GOLDEN_TURN) * RANK_GAP * sqrt(i + 0.5)
		if _map.is_blocked(place):
			continue
		# Off the walls first, as `spawn` would push him.
		place = _map.constrain(place, Draugr.RADIUS)
		if is_free.call(place):
			places.append(place)
	# No room for them all there: the rest stand on the nearest floor that will do, and make room for each other as they
	# wake.
	var free: Array[Vector2] = []
	for cell: Vector2i in _map.clear_of_doors(room, Level.ENTRY_FREE):
		if is_free.call(DungeonMap.to_ground(Vector2(cell))):
			free.append(DungeonMap.to_ground(Vector2(cell)))
	free.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	for i: int in count - places.size():
		places.append(at if free.is_empty() else free[i % free.size()])
	return places


## The rooms next to the start are one fight each. In those further in more rise when the first are nearly slain, and in the
## great room twice.
func _plan_waves() -> void:
	for room: RoomPlan.Room in _map.plan.of_kind(RoomPlan.Kind.FIGHT):
		for wave: int in 0 if room.far < 2 else 2 if room.great or room.is_long() else 1:
			_level.ambushes.append(DungeonMap.to_ground(Vector2(room.heart())))


## Whether any of those a group is named for comes yet on this stage. A group whose kind does not is a horde.
func _comes(role: StringName) -> bool:
	match role:
		&"ranged":
			return _depth >= mini(_from(&"archer"), mini(_from(&"warlock"), _from(&"hexer")))
		&"shields":
			return _depth >= _from(&"shield_bearer")
		&"wolves":
			return _depth >= _from(&"wolf")
		&"bloated":
			return _depth >= _from(&"bloated")
	return true


## Of the draugr at this place in a group of this role: those it is named for first, then nobodies.
func kind_at(index: int, role: StringName) -> PackedScene:
	var named := 0
	match role:
		&"ranged":
			named = archers_in_pack()
			if index < named:
				return Foes.of(&"archer").scene()
		&"bloated":
			named = bloated_in_pack()
			if index < named:
				return Foes.of(&"bloated").scene()
		&"horde":
			named = leapers_in_pack()
			if index < named:
				return Foes.of(&"leaper").scene()
	return _common(index - named)


## Of those who are nobody special, by their place among them. They are not all alike: every third has a
## spear, and every sixth leaps. In the forges every sixth is a son of Muspel.
func _common(index: int) -> PackedScene:
	if index % 3 == 1 and _depth >= _from(&"spearman"):
		return Foes.of(&"spearman").scene()
	if index % 6 == 2 and _biome.kind == Biome.Kind.FORGE and _depth >= _from(&"muspel"):
		return Foes.of(&"muspel").scene()
	if index % 6 == 5 and _depth >= _from(&"leaper"):
		return Foes.of(&"leaper").scene()
	return Foes.of(&"draugr").scene()


## The stage a kind first comes on (Foe). The dev menu can turn it.
static func _from(kind: StringName) -> int:
	return FoeNumbers.kind_row(kind)[3]


## One more every second stage.
func archers_in_pack() -> int:
	var first := _from(&"archer")
	return 0 if _depth < first else mini(ARCHERS + (_depth - first) / 2, MOST_ARCHERS)


## One more after BLOATED_MORE stages, up to two.
func bloated_in_pack() -> int:
	var first := _from(&"bloated")
	return 0 if _depth < first else mini(1 + (_depth - first) / BLOATED_MORE, 2)


func leapers_in_pack() -> int:
	return 0 if _depth < _from(&"leaper") else 1 if _depth < MORE_KINDS_FROM else 2
