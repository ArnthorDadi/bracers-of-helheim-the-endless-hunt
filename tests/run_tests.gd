extends SceneTree
## godot --headless --script tests/run_tests.gd

var _failed := 0
var _passed := 0


func _initialize() -> void:
	Menace.calm()
	_test_stat_order()
	_test_tagged_mods()
	_test_links()
	_test_reading()
	_test_supports()
	_test_ailments()
	_test_dungeons()
	_test_bracer_rolls()
	_test_loot()
	_test_inventory()
	_test_fitting()
	_test_old_save()
	_test_audio_files()
	_test_corpses()
	_test_triangles()
	_test_kill_streak()
	# The tree takes nodes only once it runs.
	await process_frame
	_test_hit_stop()
	_test_home()
	_test_armor()
	_test_stash()
	_test_loot_pack()
	_test_slices()
	_test_draugr_poses()
	_test_health_bar()
	_test_life_bar()
	_test_carved_button()
	_test_screen_frame()
	_test_choice_card()
	_test_choice_screen()
	_test_dealt_card()
	_test_choice_row()
	_test_card_entrance()
	_test_hover_card()
	_test_button_note()
	_test_low_cards()
	_test_palette()
	_test_carved_letters()
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## How many colours each folder of menu scripts still writes out itself. Lower it when one moves to Palette; never raise it.
const COLORS_WRITTEN := {"ui": 154, "home": 70, "menu": 21}


func _check(label: String, actual: Variant, expected: Variant) -> void:
	var same: bool = is_equal_approx(actual, expected) if expected is float else actual == expected
	if same:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL %s: expected %s, got %s" % [label, expected, actual])


func _mod(kind: StatMod.Kind, value: float, tag: StringName = &"") -> StatMod:
	return StatMod.make(&"damage", kind, value, tag)


const PAIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(2, 3)]
const THREE: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2)]
const ALL: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]


func _bracer(links: Array[Vector2i], ids: Array) -> Bracer:
	var bracer := Bracer.new()
	bracer.links = links
	for i: int in ids.size():
		if ids[i] != &"":
			bracer.sockets[i] = RuneLibrary.find(ids[i])
	return bracer


func _test_stat_order() -> void:
	var mods: Array[StatMod] = [
		_mod(StatMod.Kind.FLAT, 10.0), _mod(StatMod.Kind.INCREASED, 0.5), _mod(StatMod.Kind.INCREASED, 0.5),
		_mod(StatMod.Kind.MORE, 0.5), _mod(StatMod.Kind.MORE, 0.5)]
	_check("flat, then increased adds, then more multiplies", StatMod.total(10.0, &"damage", mods, []), 90.0)
	_check("other stats are untouched", StatMod.total(10.0, &"radius", mods, []), 10.0)


func _test_tagged_mods() -> void:
	var mods: Array[StatMod] = [_mod(StatMod.Kind.INCREASED, 0.5, &"physical")]
	_check("physical bonus helps physical", StatMod.total(10.0, &"damage", mods, [&"physical"]), 15.0)
	_check("physical bonus skips fire", StatMod.total(10.0, &"damage", mods, [&"fire"]), 10.0)


func _test_links() -> void:
	_check("pairs", _bracer(PAIRS, []).group_of(0), [0, 1] as Array[int])
	_check("unlinked socket is alone", _bracer(THREE, []).group_of(3), [3] as Array[int])
	_check("links pass through sockets", _bracer(ALL, []).group_of(0).size(), 4)
	var worn := _bracer(PAIRS, [&"mjolnir", &"", &"splinter", &""]).resolve()
	_check("a support feeds the one skill whether linked to it or not", worn[0].projectiles, 3)
	var crowded := _bracer(ALL, [&"jotunn", &"mjolnir", &"splinter"])
	_check("the first skill rune is the one cast; a second lies idle and a support that does not fit it helps nothing",
		[crowded.resolve().size(), crowded.resolve()[0].rune.id, crowded.is_idle(0), crowded.is_idle(1), crowded.is_idle(2), crowded.resolve()[0].ignored.size(), BuildText.problem(2, crowded)],
		[1, &"jotunn", false, true, false, 1, "Wrong skill"])
	var flash_plain: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	var flash_spec: SkillSpec = _bracer(ALL, [&"jotunn", &"flash"]).resolve()[0]
	var flash_main: float = flash_plain.parts[RuneLibrary.find(&"jotunn").element]
	_check("a lightning support adds 15% of a skill's damage as lightning, and costs none of its own",
		[is_equal_approx(float(flash_spec.parts.get(&"lightning", 0.0)), flash_main * 0.15), is_equal_approx(flash_spec.parts[RuneLibrary.find(&"jotunn").element], flash_main),
			flash_plain.parts.has(&"lightning"), RuneArt.PICTURES.has(&"flash"), RuneLibrary.all().back().id],
		[true, true, false, true, &"spark"])
	_check("a second skill rune is not cast, and the support is the first one's", [_bracer(ALL, [&"jotunn", &"ember", &"nifl"]).resolve().size(), _bracer(ALL, [&"jotunn", &"ember", &"nifl"]).resolve()[0].supports.size()], [1, 1])


func _test_supports() -> void:
	var spec := _bracer(ALL, [&"mjolnir", &"splinter", &"leap", &"ember"]).resolve()[0]
	_check("splinter adds projectiles", spec.projectiles, 3)
	_check("leap adds chains", spec.chains, 2)
	_check("less damage multiplies", float(spec.parts[&"lightning"]), 22.0 * 0.5 * 0.75)
	_check("ember adds fire", float(spec.parts[&"fire"]), 22.0 * 0.5 * 0.75 * 0.2)
	var slam := _bracer(ALL, [&"jotunn", &"splinter", &"reach", &"haste"]).resolve()[0]
	_check("splinter ignored on a slam", slam.ignored.size(), 1)
	_check("ignored support has no penalty", slam.hit_damage(), 34.0 * 0.9)
	_check("reach widens", slam.radius, 95.0 * 1.22)
	_check("haste shortens cooldown", slam.cooldown, 0.6)
	var flight := _bracer(ALL, [&"mjolnir", &"recall", &"fang", &"oath"]).resolve()[0]
	_check("recall, fang and oath work together", [flight.returns, flight.pierces, flight.life_on_hit], [true, 2, 1.0])
	_check("each takes some damage", flight.hit_damage(), 22.0 * 0.65 * 0.7 * 0.8)
	var sink := _bracer(ALL, [&"jotunn", &"eye", &"maw", &"pyre"]).resolve()[0]
	_check("eye, maw and pyre change a slam", [sink.crit_chance, sink.pulls, sink.burning, sink.ignored.size()], [0.1, true, 0.3, 0])
	_check("and each takes some damage", sink.hit_damage(), 34.0 * 0.95 * 0.75 * 0.9)
	var sharp := _bracer(ALL, [&"mjolnir", &"eye", &"maw", &"pyre"]).resolve()[0]
	_check("a thrown hammer takes the eye, not the maw or the pyre", [sharp.crit_chance, sharp.pulls, sharp.burning, sharp.ignored.size()], [0.1, false, 0.0, 2])
	_check("the new supports are carved, not known from the start", [&"eye", &"maw", &"pyre"].map(func(id: StringName) -> Array: return [RuneLibrary.find(id) != null, RuneLibrary.STARTING.has(id)]), [[true, false], [true, false], [true, false]])
	var thunder := _bracer(ALL, [&"storm", &"leap", &"splinter", &"reach"]).resolve()[0]
	_check("a bolt jumps three times, and leap adds two", [thunder.chains, thunder.projectiles, thunder.ignored.size()], [5, 0, 2])
	_check("only leap takes its damage", thunder.hit_damage(), 26.0 * 0.75)
	_check("the bolt is carved for the price of a skill", [RuneLibrary.STARTING.has(&"storm"), Inventory.rune_price(RuneLibrary.find(&"storm"))], [false, Inventory.SKILL_PRICE])
	var quake := _bracer(ALL, [&"jotunn", &"echo", &"weight", &"rime"]).resolve()[0]
	_check("echo hits again", quake.aftershock, 0.25)
	_check("weight hits harder", float(quake.parts[&"physical"]), 34.0 * 0.9 * 1.45)
	_check("weight is slower", quake.cooldown, 0.75 / 0.8)
	_check("rime adds ice", float(quake.parts[&"ice"]), 34.0 * 0.9 * 1.45 * 0.12)
	var heaped := _bracer(ALL, [&"jotunn", &"weight", &"rage", &"ember", &"focus"]).resolve()[0]
	var one_heavy := _bracer(ALL, [&"jotunn", &"weight"]).resolve()[0]
	_check("support runes together add no more than their limit to a hit, and one alone under it is not held back",
		[is_equal_approx(heaped.hit_damage(), 34.0 * (1.0 + SkillSpec.SUPPORT_GAIN_MOST)), heaped.supports_held_back, heaped.parts.has(&"fire"),
			is_equal_approx(one_heavy.hit_damage(), 34.0 * 1.45), one_heavy.supports_held_back, heaped.artifacts_held_back],
		[true, true, true, true, false, false])
	var laden := Inventory.new()
	laden.bracer.sockets[0] = RuneLibrary.find(&"jotunn")
	laden.bless()
	var unladen: float = laden.bracer.resolve()[0].hit_damage()
	laden.take_artifact(&"whetstone")
	var one_relic: SkillSpec = laden.bracer.resolve()[0]
	for relic: StringName in [&"pelt", &"coal", &"tear", &"spark"]:
		laden.take_artifact(relic)
	var all_relics: SkillSpec = laden.bracer.resolve()[0]
	_check("artifacts together add no more than their limit to a hit, and one alone under it is not held back",
		[is_equal_approx(one_relic.hit_damage(), unladen * 1.15), one_relic.artifacts_held_back,
			is_equal_approx(all_relics.hit_damage(), unladen * (1.0 + SkillSpec.ARTIFACT_GAIN_MOST)), all_relics.artifacts_held_back, all_relics.supports_held_back],
		[true, false, true, true, false])
	var armed := Inventory.new()
	armed.growth.waiting = 1
	armed.growth.take(Growth.SIDE_BASE + 1)
	armed.bless()
	var side_plain: float = armed.side_specs()[0].hit_damage()
	for mighty: int in 20:
		armed.growth.taken.append(3 * Growth.TIER_STEP)
	armed.bless()
	_check("a side weapon gains no more than its limit from what he holds, while his own skill is not held back by it",
		[is_equal_approx(side_plain, 34.0 * Growth.side_power(1)), is_equal_approx(armed.side_specs()[0].hit_damage(), side_plain * (1.0 + Growth.SIDE_GAIN_MOST)),
			armed.stat(&"damage", 1.0) > 1.0 + Growth.SIDE_GAIN_MOST],
		[true, true, true])
	for id: StringName in [&"mjolnir", &"jotunn", &"nifl"]:
		var skill := RuneLibrary.find(id)
		var fits := RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(skill))
		_check("%s has more supports than sockets" % id, fits.size() > Bracer.MAX_SOCKETS, true)
	for said: Array in [[&"mjolnir", &"recall", "Comes back"], [&"mjolnir", &"fang", "Passes through: 0 to"], [&"jotunn", &"echo", "Second hit: 0 to"],
			[&"jotunn", &"weight", "Uses a second: 1.3 to"], [&"nifl", &"oath", "Health for each enemy hit: 0 to"]]:
		var skill := RuneLibrary.find(said[0])
		var lines := BuildText.changes(SkillSpec.build(skill, [], []), SkillSpec.build(skill, [RuneLibrary.find(said[1])], []))
		_check("the card says what %s does" % said[1], "\n".join(lines).contains(said[2]), true)


func _test_ailments() -> void:
	var ailments := Ailments.new()
	_check("no shock before the hit", ailments.damage_taken(), 1.0)
	ailments.apply_hit({&"lightning": 20.0}, 100.0)
	_check("shock scales with hit size", ailments.damage_taken(), 1.2)
	ailments.apply_hit({&"lightning": 500.0}, 100.0)
	_check("shock is capped", ailments.damage_taken(), 1.5)
	ailments.tick(3.0)
	_check("shock ends", ailments.damage_taken(), 1.0)
	for i: int in 5:
		ailments.apply_hit({&"fire": 10.0}, 100.0)
	_check("burn stack limit", ailments.burn_stacks(), 3)
	_check("burn damage", ailments.tick(1.0), 15.0)
	_check("burn stops on time", ailments.tick(5.0), 15.0)
	ailments.apply_hit({&"ice": 1.0}, 100.0)
	_check("chill slows", ailments.speed_factor(), 0.7)


func _test_dungeons() -> void:
	var unreachable := 0
	var too_close := 0
	var narrow := 0.0
	var few_spots := 0
	var bad_gates := 0
	var bad_nooks := 0
	var shapes := {}
	for map_seed: int in 150:
		var map := DungeonMap.new(map_seed)
		var field := map.distance_field(map.start)
		var floor_cells := 0
		var narrow_cells := 0
		for cell_index: int in field.size():
			var cell := Vector2i(cell_index % DungeonMap.SIZE, cell_index / DungeonMap.SIZE)
			if map.is_floor(cell) and field[cell_index] == DungeonMap.UNREACHED:
				unreachable += 1
			if map.is_floor(cell):
				floor_cells += 1
				narrow_cells += int(mini(_width(map, cell, Vector2i.RIGHT), _width(map, cell, Vector2i.DOWN)) <= 4)
		var boss := map.arena
		narrow = maxf(narrow, float(narrow_cells) / floor_cells)
		var rng := RandomNumberGenerator.new()
		rng.seed = map_seed
		few_spots += int(map.spread_spots(Level.PACKS, Level.PACK_GAP, Level.SAFE_CELLS, rng).size() < Level.PACKS)
		bad_gates += int(_count_gates(map) != (2 if map.shape == DungeonMap.Shape.RING else 1))
		bad_nooks += int(map.nooks.any(func(nook: Vector2i) -> bool: return not map.is_floor(nook)))
		shapes[map.shape] = true
		too_close += int(field[boss.y * DungeonMap.SIZE + boss.x] < 35)
	_check("every floor cell can be reached", unreachable, 0)
	_check("boss is far from the start", too_close, 0)
	_check("every map is mostly open, narrowest %.2f" % narrow, narrow < 0.15, true)
	_check("room for the packs", few_spots, 0)
	_check("a ring has two gates to the boss, other maps one", bad_gates, 0)
	_check("nooks can be entered", bad_nooks, 0)
	_check("all shapes come up", shapes.size(), DungeonMap.Shape.size())

	_test_rooms()
	var first := DungeonMap.new(5)
	_check("same seed, same dungeon", first._floor, DungeonMap.new(5)._floor)
	var cell := Vector2(12.25, 30.75)
	_check("grid and ground agree", DungeonMap.to_grid(DungeonMap.to_ground(cell)).is_equal_approx(cell), true)
	# Walk a circle straight at walls from many spots and check it never gets inside one.
	var inside := 0
	for spot: Vector2i in first.spread_spots(12, 6.0, 0, RandomNumberGenerator.new()):
		for i: int in 16:
			var at := DungeonMap.to_ground(Vector2(spot))
			for step: int in 200:
				at = first.constrain(at + Vector2.from_angle(TAU * i / 16.0) * 8.0, 16.0)
				inside += int(first.is_blocked(at))
	_check("walls stop walkers", inside, 0)


## The floors of a bare run: rooms grown from the start, the boss at the furthest end and side rooms at others.
func _test_rooms() -> void:
	var unreachable := 0
	var odd_count := 0
	var bad_gates := 0
	var rings := 0
	var bad_ends := 0
	var near_boss := 0
	var few_doors := 0
	var sizes := {}
	var shut := 0
	var narrow := 0
	var bad_doors := 0
	var bad_marks := 0
	var bad_spots := 0
	var shapes := {}
	for map_seed: int in 60:
		# As few as a floor may have and as many as the last stages do.
		var sides := 1 + map_seed % 3
		var fights := 4 + map_seed % 5
		var map := DungeonMap.new(map_seed, true, sides, fights)
		var plan := map.plan
		shapes[str(plan.rooms.map(func(room: RoomPlan.Room) -> Vector2i: return room.place))] = true
		sizes[plan.rooms.size()] = true
		var field := map.distance_field(map.start)
		for i: int in field.size():
			unreachable += int(map._floor[i] == 1 and field[i] == DungeonMap.UNREACHED)
		odd_count += int(plan.of_kind(RoomPlan.Kind.FIGHT).size() != fights or plan.of_kind(RoomPlan.Kind.SIDE).size() != sides or plan.of_kind(RoomPlan.Kind.BOSS).size() != 1)
		bad_gates += int(_count_gates(map) != 1)
		# No ring: one way fewer than there are rooms, and all are reached.
		rings += int(plan.ways.size() != plan.rooms.size() - 1)
		few_doors += int(plan.beside(plan.rooms[0]).size() < 2)
		var boss: RoomPlan.Room = plan.of_kind(RoomPlan.Kind.BOSS)[0]
		near_boss += int(boss.far < RoomPlan.BOSS_FAR or plan.rooms.any(func(room: RoomPlan.Room) -> bool: return room.far > boss.far))
		for way: Vector2i in plan.ways:
			var cut := plan.cut_of(way)
			var along := Vector2i.DOWN if cut.size.x > cut.size.y else Vector2i.RIGHT
			narrow += int(_width(map, cut.get_center() * DungeonMap.BLOCK, along) < RoomPlan.WAY * DungeonMap.BLOCK)
		for i: int in plan.rooms.size():
			var room := plan.rooms[i]
			shut += int(room.kind != RoomPlan.Kind.BOSS and not map.is_floor(room.middle()) and room.rocks.is_empty())
			if room.kind == RoomPlan.Kind.SIDE or room.kind == RoomPlan.Kind.BOSS:
				bad_ends += int(plan.beside(room).size() != 1)
			if room.kind == RoomPlan.Kind.SIDE:
				bad_doors += int(not map.is_floor(Vector2i(plan.door_of(room).round())) or map.room_at(Vector2i(plan.door_of(room).round())) != null)
			elif room.kind != RoomPlan.Kind.BOSS:
				bad_marks += int(not map.is_floor(Vector2i(room.far_corner().round())))
		var rng := RandomNumberGenerator.new()
		rng.seed = map_seed
		for spot: Vector2i in map.room_spots(rng):
			bad_spots += int(not map.is_floor(spot) or map.room_at(spot) == null or map.room_at(spot).kind in [RoomPlan.Kind.START, RoomPlan.Kind.SIDE, RoomPlan.Kind.BOSS])
	_check("rooms: every floor cell can be reached", unreachable, 0)
	_check("rooms: as many fights and side rooms as were asked for, and one boss", odd_count, 0)
	_check("rooms: one gate to the boss", bad_gates, 0)
	_check("rooms: no way leads round in a ring", rings, 0)
	_check("rooms: he can choose his way from the first step", few_doors, 0)
	_check("rooms: side rooms and the boss are at an end", bad_ends, 0)
	_check("rooms: nothing lies further in than the boss", near_boss, 0)
	_check("rooms: their middles are open", shut, 0)
	_check("rooms: a crowd fits through every way", narrow, 0)
	_check("rooms: the light of a side room lies in the way to it", bad_doors, 0)
	_check("rooms: what a room is known by stands on its floor", bad_marks, 0)
	_check("rooms: the dead wait in rooms, and not where he starts nor in a side room", bad_spots, 0)
	_check("rooms: no two floors alike", shapes.size(), 60)
	_check("rooms: small floors and large", sizes.has(7) and sizes.has(13), true)
	_check("rooms: same seed, same rooms", DungeonMap.new(9, true)._floor == DungeonMap.new(9, true)._floor, true)
	_check("a map has no rooms unless asked", DungeonMap.new(9).plan == null, true)


## Separate groups of open cells in the wall around the arena.
func _count_gates(map: DungeonMap) -> int:
	var gates := 0
	var radius := (DungeonMap.ARENA + DungeonMap.ARENA_WALL / 2.0) * DungeonMap.BLOCK
	var was_open := map.is_floor(Vector2i((Vector2(map.arena) + Vector2(0.5, 0.5) + Vector2.from_angle(0.0) * radius).round()))
	for i: int in range(1, 361):
		var open := map.is_floor(Vector2i((Vector2(map.arena) + Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 360.0) * radius).round()))
		gates += int(open and not was_open)
		was_open = open
	return gates


## Open cells in a row through `cell`.
func _width(map: DungeonMap, cell: Vector2i, along: Vector2i) -> int:
	var width := 1
	for way: int in [-1, 1]:
		var at := cell + along * way
		while map.is_floor(at):
			width += 1
			at += along * way
	return width


func _test_bracer_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var bad := 0
	for i: int in 400:
		var bracer := BracerForge.roll(i % 4 as Bracer.Rarity, 1 + i % 9, rng)
		var last := 0
		for link: Vector2i in bracer.links:
			last = maxi(last, link.y)
		bad += int(bracer.links.is_empty() or last >= bracer.socket_count or bracer.socket_count > (5 if bracer.rarity >= Bracer.Rarity.RARE else 4))
		var low: int = [0, 1, 3, 2][bracer.rarity]
		var high: int = [0, 2, 4, 3][bracer.rarity]
		bad += int(bracer.mods.size() < low or bracer.mods.size() > high)
	_check("rolled bracers are valid", bad, 0)


func _test_loot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var boss_runes := 0
	var early_runes := 0
	for i: int in 50:
		boss_runes += Loot.roll(Loot.Source.BOSS, 1, 0.0, [&"mjolnir"], rng).filter(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.RUNE and loot.rune.id != &"mjolnir" and not Loot.held.is_empty()).size()
		early_runes += Loot.roll(Loot.Source.DRAUGR, 1, 0.0, [&"mjolnir"], rng).filter(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.RUNE).size()
	_check("no boss's own roll and no early kill is sure of a rune he lacks: a support is a boss's offer, not what lies about", early_runes < 10, true)
	var chest := Loot.roll(Loot.Source.CHEST, 1, 0.0, [&"mjolnir", &"leap"], rng)
	_check("the first chest has a second skill", chest.any(func(loot: Loot) -> bool: return loot.rune != null and loot.rune.is_skill() and loot.rune.id != &"mjolnir"), true)
	var hammer := RuneLibrary.find(&"mjolnir")
	var kinds := {}
	for i: int in 400:
		for loot: Loot in Loot.roll(Loot.Source.ELITE, 1, 0.0, [], rng):
			kinds[loot.kind] = kinds.get(loot.kind, 0) + 1
	_check("artifacts and embers for the bracer are both rolled often, an orb for more sockets, bracers and armor never", [kinds.get(Loot.Kind.ARTIFACT, 0) > 60 and kinds.get(Loot.Kind.EMBER, 0) > 60 and kinds.get(Loot.Kind.THREAD, 0) == 0 and kinds.get(Loot.Kind.AWL, 0) == 0, kinds.get(Loot.Kind.BRACER, 0), kinds.get(Loot.Kind.ARMOR, 0)], [true, 0, 0])
	_check("the boss's roll holds an artifact", Loot.roll(Loot.Source.BOSS, 1, 0.0, [], rng).any(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.ARTIFACT), true)
	var plain := _count_top_rolls(0.0)
	_check("his bonus to better loot makes more of what he finds an artifact", _count_top_rolls(0.5) > plain * 1.2, true)


func _count_top_rolls(find: float) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var count := 0
	for i: int in 600:
		for loot: Loot in Loot.roll(Loot.Source.ELITE, 1, find, [], rng):
			count += int(loot.kind == Loot.Kind.ARTIFACT)
	return count


func _test_inventory() -> void:
	var bag := Inventory.new()
	_check("he starts with the hammer only", bag.owned_runes(), [&"mjolnir"] as Array[StringName])
	_check("a rune he does not have is never stored", [bag.stow(Loot.of_rune(RuneLibrary.find(&"splinter"))), bag.slots.count(null), bag.find_rune(&"splinter")], ["", Inventory.SLOTS, null])
	bag.stow(Loot.of_rune(RuneLibrary.find(&"mjolnir")))
	_check("repeat rune levels up", bag.bracer.sockets[0].level, 2)
	_check("levels add damage", bag.bracer.resolve()[0].hit_damage(), 22.0 * 1.15)
	bag.bracer.sockets[1] = RuneLibrary.find(&"splinter")

	var small := Bracer.new()
	small.socket_count = 1
	_check("nor is a bracer", [bag.stow(Loot.of_bracer(Bracer.new())), bag.slots.count(null)], ["", Inventory.SLOTS])
	bag.add_orbs(Orb.Kind.THREAD, 2)
	bag.add_orbs(Orb.Kind.EMBER, 3)
	_check("a smaller bracer from a chest keeps the skill he casts and destroys the rune that finds no socket", [bag.replace_with(Loot.of_bracer(small)) != "", bag.bracer == small, small.sockets[0].id, bag.owned_runes()],
		[true, true, &"mjolnir", [&"mjolnir"] as Array[StringName]])

	var target := BracerForge.roll(Bracer.Rarity.RARE, 5, bag.rng)
	_check("there is no orb for links or for sockets any more: a thread or an awl found or held is an ember, and none can be used",
		[bag.find_orb(Orb.Kind.THREAD), bag.find_orb(Orb.Kind.AWL), bag.find_orb(Orb.Kind.EMBER).count, Orb.create(Orb.Kind.THREAD).problem(target) != "", Orb.create(Orb.Kind.AWL).problem(target) != ""], [null, null, 5, true, true])
	_check("embers need a bracer with bonuses", bag.use_orb(Orb.Kind.EMBER, small, 5), false)
	var tight := Bracer.new()
	tight.socket_count = 2
	var mods := target.mods.duplicate()
	_check("an ember rerolls bonuses", bag.use_orb(Orb.Kind.EMBER, target, 5) and target.mods != mods and bag.find_orb(Orb.Kind.EMBER).count == 4, true)
	var squeeze: Array[Rune] = [RuneLibrary.find(&"splinter"), RuneLibrary.find(&"reach"), null, RuneLibrary.find(&"mjolnir"), RuneLibrary.find(&"ember")]
	var squeezed := Inventory._squeezed(squeeze, 2)
	_check("squeezed into two sockets the skill rune takes the last support's place and the rest is left out",
		[squeezed[0] == squeeze[0], squeezed[1] == squeeze[3], squeezed.count(null), squeezed.size()], [true, true, Bracer.MAX_SOCKETS - 2, Bracer.MAX_SOCKETS])
	var bagless := Inventory.new()
	bagless.bracer.socket_count = 2
	bagless.bracer.sockets[0] = RuneLibrary.find(&"mjolnir")
	var weak := Bracer.new()
	weak.socket_count = 2
	var picked := [bagless.pick_up(Loot.of_rune(RuneLibrary.find(&"splinter"))) != "", bagless.pick_up(Loot.of_rune(RuneLibrary.find(&"reach"))), bagless.pick_up(Loot.of_bracer(weak))]
	var relics := Inventory.new()
	var relic_dice := RandomNumberGenerator.new()
	relic_dice.seed = 3
	relics.bracer.sockets[0] = RuneLibrary.find(&"mjolnir")
	var thrown_before := relics.bracer.boons.size()
	var first := relics.take_found(Loot.of_artifact(&"gungnir"))
	var again := relics.take_found(Loot.of_artifact(&"gungnir"))
	_check("an artifact is taken once, for good, and his skills have it at once",
		[first, again, relics.artifacts.held, relics.bracer.boons.size() - thrown_before, relics.why_left(Loot.of_artifact(&"gungnir")) != ""],
		["Gungnir's Splinter is yours", "", [&"gungnir"] as Array[StringName], 2, true])
	relics.take_artifact(&"megingjord")
	_check("one that touches him and not his skills counts too", relics.stat(&"max_health", 100.0), 120.0)
	var three: Array[Loot] = [Loot.of_artifact(&"gungnir"), Loot.of_artifact(&"coal"), Loot.of_artifact(&"coal")]
	relics.fresh_artifacts(three, relic_dice)
	var ids := three.map(func(one: Loot) -> StringName: return one.artifact)
	_check("no pick offers one he holds or the same one twice",
		[three.all(func(one: Loot) -> bool: return one.kind == Loot.Kind.ARTIFACT), ids.has(&"gungnir"), ids.has(&"megingjord"), ids.count(&"coal"), ids[0] != ids[2]], [true, false, false, 1, true])
	for one: Array in Artifacts.ALL:
		relics.take_artifact(one[0])
	var none_left: Array[Loot] = [Loot.of_artifact(&"coal")]
	relics.fresh_artifacts(none_left, relic_dice)
	var kept_relics := Artifacts.new()
	kept_relics.unpack(relics.artifacts.pack() + ["no_such_thing"])
	_check("holding them all he is offered an ember, a save keeps them by id, and a fall takes them",
		[none_left[0].kind, kept_relics.held.size(), relics.after_run().artifacts.held.size()], [Loot.Kind.EMBER, Artifacts.ALL.size(), 0])
	var rolled: Array[Loot] = []
	for i: int in 300:
		rolled.append(Loot.choice(3, 0.0, relic_dice))
		rolled.append(Loot.treasure(3, relic_dice))
		rolled.append(Loot.prize(3, 0.0, relic_dice))
	_check("no pick rolls armor any more, and artifacts are rolled in its place",
		[rolled.any(func(one: Loot) -> bool: return one.kind == Loot.Kind.ARMOR), rolled.any(func(one: Loot) -> bool: return one.kind == Loot.Kind.ARTIFACT)], [false, true])
	_check("picked up, a rune goes into the bracer, a second opens a socket of its own, and a worse bracer is not taken: nothing is laid in a bag",
		[picked, bagless.bracer.sockets[1].id, bagless.bracer.socket_count, bagless.slots.count(null)], [[true, "A socket opens for Ymir's Reach", ""], &"splinter", 3, Inventory.SLOTS])
	_check("the awl is no loot any more, though its number stays for old saves", [Orb.USED, Orb.Kind.size() == Orb.TITLES.size() and Orb.Kind.size() == Orb.PICTURES.size()], [[Orb.Kind.EMBER] as Array[Orb.Kind], true])
	small.mods = [StatMod.make(&"max_health", StatMod.Kind.FLAT, -40.0)]
	_check("mythic drawback lowers health", bag.stat(&"max_health", 100.0), 60.0)
	var mythic_dice := RandomNumberGenerator.new()
	mythic_dice.seed = 4
	var mythic_seen := {}
	for mythic_try: int in 400:
		var mythic_made := BracerForge.roll(Bracer.Rarity.MYTHIC, 3, mythic_dice)
		mythic_seen[mythic_made.title] = mythic_made.mods.map(func(mod: StatMod) -> String: return mod.describe())
	_check("ten mythic bracers are forged, and ice and lightning have one each as fire has",
		[mythic_seen.size() - 2, mythic_seen.get("Skadi's Vow"), mythic_seen.get("Thrud's Girdle"), (mythic_seen.get("Muspel's Heart") as Array)[1]],
		[8, [(mythic_seen.get("Muspel's Heart") as Array)[0].replace("fire", "ice"), (mythic_seen.get("Muspel's Heart") as Array)[1]],
			[(mythic_seen.get("Muspel's Heart") as Array)[0].replace("fire", "lightning"), (mythic_seen.get("Muspel's Heart") as Array)[1]], (mythic_seen.get("Skadi's Vow") as Array)[1]])
	_check("two mythic bracers hit no harder: one dodges, one outlasts",
		[mythic_seen.get("Loki's Laugh"), mythic_seen.get("Idunn's Bough")],
		[["+1 dodge", "40% increased dodge recharge", "10% increased movement speed"], ["2.0 health a second", "+40 max health", "15% less damage"]])


## Runes from closed sockets move up into empty ones.
func _test_fitting() -> void:
	var bag := Inventory.new()
	bag.bracer = _bracer(ALL, [&"", &"haste", &"", &"mjolnir"])
	var small := Bracer.new()
	small.socket_count = 2
	bag.slots.fill(Bracer.new())
	bag.slots[0] = small
	_check("a rune finds an empty socket", [bag.lost_runes(small), bag.preview(small).power() > 0.0, bag.replace_with(Loot.of_bracer(small)) != ""], [0, true, true])
	_check("in the right order", small.sockets.map(func(rune: Rune) -> StringName: return &"" if rune == null else rune.id), [&"mjolnir", &"haste", &"", &"", &""])


## A save from before there was one bag must keep everything.
func _test_old_save() -> void:
	var rune := func(id: String, level: int) -> Dictionary: return {"id": id, "level": level}
	var worn := {"title": "Old", "rarity": 0, "socket_count": 4, "links": [[0, 1], [2, 3]], "mods": [], "sockets": [rune.call("mjolnir", 3), null, rune.call("jotunn", 1), null]}
	var satchel := [rune.call("leap", 2)]
	satchel.resize(8)
	var stash := []
	for i: int in 12:
		stash.append({"title": "B%d" % i, "rarity": 2, "socket_count": 3, "links": [[0, 1]], "mods": [["damage", 1, 0.2, ""]], "sockets": [null, null, null, null]})
	var path := "user://old_save_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "depth": 6, "threads": 4, "embers": 7, "bracer": worn, "satchel": satchel, "stash": stash}))
	file.close()
	var bag := Inventory.new()
	var loaded := SaveFile.read(path, bag)
	_check("an old save loads", [loaded["result"], loaded["depth"]], [SaveFile.Result.LOADED, 6])
	_check("the runes in its bracer keep their levels; the one that lay loose is left behind", [bag.find_rune(&"mjolnir").level, bag.find_rune(&"leap"), bag.owned_runes().size()], [3, null, 2])
	_check("its loose bracers are left behind", bag.slots.filter(func(item: RefCounted) -> bool: return item is Bracer).size(), 0)
	_check("its orbs are kept, its threads as embers", [bag.find_orb(Orb.Kind.THREAD), bag.find_orb(Orb.Kind.AWL), bag.find_orb(Orb.Kind.EMBER).count], [null, null, 11])
	SaveFile.write(path, bag, 6)
	var again := Inventory.new()
	SaveFile.read(path, again)
	_check("an old save has no gold", again.gold, 0)
	_check("and saved again in the new form", again.slots.map(SaveFile._pack_item), bag.slots.map(SaveFile._pack_item))
	bag.gold = 1240
	SaveFile.write(path, bag, 6)
	var seen := SaveFile.peek(path)
	_check("a menu can tell of a save without loading it", [seen["depth"], seen["gold"], seen["bracer"], seen["runes"], seen["color"], seen["age"] < 60],
		[6, 1240, "Old", 2, Gear.COLORS[0], true])
	_check("how long ago is said in the largest whole unit", [SaveFile.ago(0), SaveFile.ago(59), SaveFile.ago(60), SaveFile.ago(7300), SaveFile.ago(86400), SaveFile.ago(400000)],
		["just now", "just now", "1 minute ago", "2 hours ago", "1 day ago", "4 days ago"])
	_check("numbers are grouped in threes", [Title.grouped(0), Title.grouped(999), Title.grouped(1240), Title.grouped(1000000)], ["0", "999", "1,240", "1,000,000"])
	DirAccess.remove_absolute(path)
	_check("no save tells nothing", [SaveFile.peek(path), SaveFile.peek_depth(path)], [{}, 0])


func _test_audio_files() -> void:
	var missing: Array[StringName] = []
	for id: StringName in Sound.EFFECTS:
		if not ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % id):
			missing.append(id)
	for id: StringName in Sound.MUSIC:
		if not ResourceLoader.exists("res://assets/audio/music/%s.ogg" % id):
			missing.append(id)
	for id: StringName in Sound.VARIANTS:
		for take: int in range(2, Sound.VARIANTS[id] + 1):
			if not Sound.EFFECTS.has(id) or not ResourceLoader.exists("res://assets/audio/sfx/%s_%d.ogg" % [id, take]):
				missing.append(StringName("%s_%d" % [id, take]))
	for id: StringName in Sound.LAYERS:
		if not Sound.MUSIC.has(id) or not ResourceLoader.exists("res://assets/audio/music/%s.ogg" % Sound.LAYERS[id]):
			missing.append(Sound.LAYERS[id])
	_check("every sound has a file", missing.size(), 0)
	Sound.apply_settings()
	var muffled_bus := AudioServer.get_bus_index(&"Music")
	var muffles := 0
	for i: int in AudioServer.get_bus_effect_count(muffled_bus):
		muffles += int(AudioServer.get_bus_effect(muffled_bus, i) is AudioEffectLowPassFilter)
	_check("at low health the music is heard as through a wall, more so nearer death, and whole when he is well",
		[muffles, Sound.cutoff_for(0.0), is_equal_approx(Sound.cutoff_for(0.001), Sound.MUFFLED_FROM) or Sound.cutoff_for(0.001) < Sound.MUFFLED_FROM + 20.0,
			is_equal_approx(Sound.cutoff_for(1.0), Sound.MUFFLED_TO), Sound.cutoff_for(0.5) < Sound.cutoff_for(0.2), Sound.cutoff_for(7.0) >= Sound.MUFFLED_TO - 0.01],
		[1, Sound.OPEN, true, true, true, true])
	Sound.fight_on = false
	Sound.set_fight(true)
	var fight_heard := Sound.fight_on
	Sound.set_fight(false)
	_check("the dungeon's music has a fight layer that comes in faster than it leaves, and a boss's fall a victory call",
		[Sound.LAYERS.get(&"dungeon"), fight_heard, Sound.fight_on, Sound.FIGHT_IN < Sound.FIGHT_OUT, Sound.EFFECTS.has(&"victory"), Sound.bus_of(&"victory")],
		[&"dungeon_fight", true, false, true, true, &"Priority"])
	Sound.apply_settings()
	var music_bus := AudioServer.get_bus_index(&"Music")
	var ducks: Array[StringName] = []
	for i: int in AudioServer.get_bus_effect_count(music_bus):
		var effect := AudioServer.get_bus_effect(music_bus, i) as AudioEffectCompressor
		if effect != null:
			ducks.append(effect.sidechain)
	_check("the music steps back under his own hurt and a boss's roar: they play on a bus of their own that the music's compressor listens to",
		[Sound.bus_of(&"hurt"), Sound.bus_of(&"boss_roar"), Sound.bus_of(&"hit"), ducks, AudioServer.get_bus_send(AudioServer.get_bus_index(&"Priority")),
			AudioServer.get_bus_index(&"Priority") > music_bus, Sound.PRIORITY.all(func(id: StringName) -> bool: return Sound.EFFECTS.has(id))],
		[&"Priority", &"Priority", &"Effects", [&"Priority"] as Array[StringName], &"Effects", true, true])
	var take_dice := RandomNumberGenerator.new()
	take_dice.seed = 5
	var repeats := 0
	var heard := {}
	var last_take := -1
	for i: int in 300:
		var take := Sound.next_take(3, last_take, take_dice.randi())
		repeats += int(take == last_take)
		heard[take] = true
		last_take = take
	_check("a sound with three takes never plays the same one twice running, and plays them all; one take is always that one",
		[repeats, heard.size(), Sound.next_take(1, 0, 77), Sound.next_take(3, 2, 0), Sound.next_take(3, 2, 1)], [0, 3, 0, 0, 1])
	_check("the sounds heard most have other takes, and never a boss's tell nor his own hurt",
		[Sound.VARIANTS.has(&"hit") and Sound.VARIANTS.has(&"throw") and Sound.VARIANTS.has(&"draugr_die"),
			Sound.VARIANTS.keys().any(func(id: StringName) -> bool: return String(id).begins_with("boss") or id == &"hurt" or id == &"death")], [true, false])
	_check("one sound rings on a few voices at most: with room a new voice, when full the one that has rung longest",
		[Sound.oldest([0.1, 0.3] as Array[float], Sound.VOICES), Sound.oldest([0.1, 0.4, 0.2, 0.3] as Array[float], Sound.VOICES), Sound.oldest([0.05, 0.01] as Array[float], 2),
			Sound.FEW_VOICES[&"pickup"] < Sound.VOICES, Sound.VOICES * 3 <= Sound.PLAYERS],
		[-1, 1, 0, true, true])


## Thrown at every wall of a room, a body must lie down clear of the walls.
func _test_corpses() -> void:
	var map := DungeonMap.new(11)
	var jumps := 0
	var hidden := 0
	var restless := 0
	var upright := 0
	for i: int in 24:
		var holder := Node2D.new()
		var body := Node2D.new()
		body.scale = Vector2(2.25, 2.25)
		holder.add_child(body)
		var fling := Vector2.from_angle(TAU * i / 24.0) * (0.0 if i == 0 else 440.0)
		var corpse := Corpse.create(map, map.start_at(), body, fling, Color.WHITE)
		for frame: int in 240:
			if corpse.z_index == 0:
				var before := corpse._ground
				corpse._process(1.0 / 60.0)
				jumps += int(corpse._ground.distance_to(before) > 12.0)
		hidden += int(map.constrain(corpse._ground, 40.0).distance_to(corpse._ground) > 1.0)
		restless += int(corpse.z_index == 0)
		if i == 0:
			var lying: Color = corpse._body.modulate
			corpse.burn()
			corpse._process(Corpse.BURN_TIME * 0.2)
			var glowing: Color = corpse._body.modulate
			corpse._process(Corpse.BURN_TIME * 0.7)
			_check("a body that burns glows first, then chars and thins: lying %s, glowing %s" % [lying, glowing],
				[corpse.is_burning(), glowing.r > lying.r + 0.5, corpse._body.modulate.a < 0.4, corpse._pivot.scale.x < 1.0, corpse.is_queued_for_deletion()], [true, true, true, true, false])
			corpse._process(Corpse.BURN_TIME * 0.2)
			_check("and is gone when it has burnt", corpse.is_queued_for_deletion(), true)
		upright += int(absf(sin(corpse._pivot.rotation)) < 0.9)
		corpse.free()
		holder.free()
	_check("corpses never jump", jumps, 0)
	_check("corpses rest clear of walls", hidden, 0)
	_check("corpses come to rest", restless, 0)
	_check("corpses end up lying down", upright, 0)


## Real seconds until time runs at full speed again.
func _stop_length(stop: HitStop) -> float:
	var frames := 0
	while Engine.time_scale < 1.0 and frames < 600:
		stop._process(Engine.time_scale / 60.0)
		frames += 1
	return frames / 60.0


func _test_kill_streak() -> void:
	var streak := KillStreak.new()
	_check("no streak never ends", streak.run_down(100.0), false)
	var risen: Array[int] = []
	for i: int in 70:
		streak.run_down(KillStreak.WINDOW * 0.9)
		if streak.add():
			risen.append(streak.count)
	_check("tiers rise once each", risen, [10, 20, 35, 60] as Array[int])
	_check("quick kills keep it going", streak.count, 70)
	_check("the top tier stays", KillStreak.name_of(1000), "Ragnarök")
	_check("a pause ends it", streak.run_down(KillStreak.WINDOW), true)
	streak.clear()
	_check("a new one starts from nothing", [streak.add(), streak.count], [false, 1])


func _test_triangles() -> void:
	var shape := Triangles.new()
	shape.add_quad([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)], Color.RED)
	shape.add_quad([Vector2(8, 0), Vector2(9, 0), Vector2(9, 1), Vector2(8, 1)], Color.BLUE)
	_check("each corner is kept once", shape._points.size(), 8)
	_check("the second shape uses its own corners", Array(shape._indices.slice(6)), [4, 5, 6, 4, 6, 7])
	_check("each shape keeps its color", [shape._colors[3], shape._colors[4]], [Color.RED, Color.BLUE])


func _test_hit_stop() -> void:
	var stop := HitStop.new()
	root.add_child(stop)
	stop.strike(0.1)
	_check("a strike freezes time", Engine.time_scale, HitStop.FROZEN)
	_check("a freeze lasts as long as asked, in real time", absf(_stop_length(stop) - 0.1) < 0.02, true)
	stop.strike(0.1)
	_check("chain kills don't freeze again at once", Engine.time_scale, 1.0)
	for i: int in 25:
		stop._process(1.0 / 60.0)
	stop.strike(0.1)
	_check("after a rest it freezes again", Engine.time_scale, HitStop.FROZEN)
	_stop_length(stop)
	stop.strike(0.1, 0.5)
	_check("slow motion ignores the rest time", Engine.time_scale, HitStop.FROZEN)
	paused = true
	stop._process(1.0 / 60.0)
	_check("menus run at full speed", Engine.time_scale, 1.0)
	paused = false
	stop._process(1.0 / 60.0)
	_check("the stop goes on after the menu", Engine.time_scale, HitStop.FROZEN)
	_check("slow motion ends on time", absf(_stop_length(stop) - 0.6) < 0.05, true)
	stop.strike(0.1, 0.5)
	root.remove_child(stop)
	_check("leaving the game restores time", Engine.time_scale, 1.0)
	stop.free()


## What the bracer screen says about a build.
func _test_reading() -> void:
	var build := _bracer(ALL, [&"mjolnir", &"jotunn", &"splinter", &"reach"])
	_check("help travels only to skills it fits", build.flows(),
		[[Vector2i(0, 1), 2, 0], [Vector2i(1, 2), 2, 0], [Vector2i(1, 2), 3, 1], [Vector2i(2, 3), 3, 1]] as Array[Array])
	_check("a helping support has no problem", BuildText.problem(2, build), "")
	_check("a support on the wrong skill", BuildText.problem(1, _bracer(PAIRS, [&"jotunn", &"splinter"])), "Wrong skill")
	_check("a support with no skill in the bracer", BuildText.problem(2, _bracer(PAIRS, [&"", &"", &"reach"])), "No skill")
	_check("a support helps the skill without a link to it", [BuildText.problem(2, _bracer(PAIRS, [&"jotunn", &"", &"reach"])), BuildText.problem(3, _bracer(THREE, [&"jotunn", &"", &"", &"reach"]))], ["", ""])
	_check("keys follow socket order", _bracer(ALL, [&"mjolnir", &"splinter", &"jotunn"]).skill_number(2), 1)
	_check("the card shows what a support changes", BuildText.rune(build.sockets[2], 2, build).contains("Thrown at once: 1 to"), true)
	_check("the card warns about a useless support", BuildText.rune(RuneLibrary.find(&"splinter"), 1, _bracer(PAIRS, [&"jotunn", &"splinter"])).contains("Does nothing here"), true)
	var bag := Inventory.new()
	var other := BracerForge.roll(Bracer.Rarity.NORMAL, 1, bag.rng)
	bag.preview(other)
	_check("a preview changes nothing", [other.sockets.count(null), bag.bracer.sockets.count(null)], [5, 4])
	for id: StringName in RuneArt.PICTURES:
		var rows: Array = RuneArt.PICTURES[id]
		_check("picture of %s is square" % id, rows.size() == RuneArt.SIDE and rows.all(func(row: String) -> bool: return row.length() == RuneArt.SIDE), true)
	var relic_pictures := {}
	for relic_row: Array in Artifacts.ALL:
		relic_pictures["".join(RuneArt.PICTURES.get(StringName("relic_%s" % relic_row[0]), []))] = true
	_check("every artifact has a picture of its own, and no two are alike", [relic_pictures.size(), relic_pictures.has("")], [Artifacts.ALL.size(), false])
	var row_dice := RandomNumberGenerator.new()
	row_dice.seed = 5
	var in_a_row := true
	var link_counts := {}
	for rolled_at: int in 300:
		var rolled_arm := BracerForge.roll(rolled_at % 4 as Bracer.Rarity, 1 + rolled_at % 9, row_dice)
		link_counts[rolled_arm.links.size()] = true
		in_a_row = in_a_row and range(rolled_arm.links.size()).all(func(at: int) -> bool: return rolled_arm.links[at] == Vector2i(at, at + 1))
	var old_arm := Bracer.new()
	old_arm.socket_count = 4
	old_arm.links.assign([Vector2i(2, 3)])
	old_arm.pack_links()
	var short_arm := Bracer.new()
	short_arm.socket_count = 3
	short_arm.links.assign([Vector2i(0, 1), Vector2i(2, 3), Vector2i(1, 2)])
	short_arm.pack_links()
	_check("every socket is linked to the next: on every rolled bracer, on an old one with a single link further down, and never past the last socket",
		[in_a_row, link_counts.size() > 1, Array(old_arm.links), Array(short_arm.links)], [true, true, [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], [Vector2i(0, 1), Vector2i(1, 2)]])
	var hunt_bag := Inventory.new()
	hunt_bag.rng.seed = 11
	_check("a bag fresh from nothing wears a plain bracer with no grade", [hunt_bag.bracer.grade(), hunt_bag.bracer.grade_letter()], [-1, ""])
	_check("a plain bracer's title stands alone", hunt_bag.bracer.graded_title(), hunt_bag.bracer.title)
	hunt_bag.name_bracer()
	var named_arm := hunt_bag.bracer
	_check("the hunt's bracer begins asleep: one socket, no link, no grade, none of its bonuses, and its name says so",
		[named_arm.is_asleep(), named_arm.socket_count, named_arm.links.size(), named_arm.grade(), named_arm.mods.size(), named_arm.graded_title()],
		[true, 1, 0, -1, 0, "%s  ·  asleep" % named_arm.title])
	hunt_bag.add_orbs(Orb.Kind.EMBER, 1)
	_check("an ember has nothing to reroll on it yet", [hunt_bag.use_orb(Orb.Kind.EMBER, named_arm, 1), hunt_bag.find_orb(Orb.Kind.EMBER).count], [false, 1])
	hunt_bag.slots[hunt_bag.slots.find(hunt_bag.find_orb(Orb.Kind.EMBER))] = null
	_check("a socket given wakes it", [hunt_bag.grant_socket(), named_arm.is_asleep()], [true, false])
	_check("a named one says its grade beside its name", named_arm.graded_title(), "%s  ·  grade D" % named_arm.title)
	var grade_plate := ItemArt.grade_rect(Rect2(100, 50, 100, 100))
	_check("its grade stands in the top right corner of its picture", [grade_plate.end.x, grade_plate.position.y, grade_plate.size], [200.0, 50.0, Vector2(30, 30)])
	Menace.wild()
	_check("the first stage has under a third of the knobs, and the fourth has them in full", [is_equal_approx(Menace.eased(1.6, 1), 1.18), is_equal_approx(Menace.eased(1.8, 1), 1.24), Menace.eased(Menace.health, 4), Menace.eased(Menace.damage, 9)], [true, true, Menace.health, Menace.damage])
	_check("between them each stage is a step harder", [Menace.eased(1.6, 1) < Menace.eased(1.6, 2), Menace.eased(1.6, 2) < Menace.eased(1.6, 3), Menace.eased(1.6, 3) < 1.6], [true, true, true])
	_check("more kinds wait for the third stage", [Menace.kinds(1), Menace.kinds(2), Menace.kinds(3)], [false, false, true])
	_check("the swarm comes slower at first", [is_equal_approx(Menace.swarm_at(1), Menace.SWARM_FIRST), Menace.swarm_at(4)], [true, 1.0])
	_check("as shipped the screen is kept full of the weak, and every pack hunts him", [Menace.crowd, Menace.fodder_health < 0.6, Menace.fodder_damage < 1.0, Menace.hunted, Swarm.MOST >= 90, Swarm.FIRST <= 2.0],
		[1.0, true, true, true, true, true])
	Menace.calm()
	_check("calm has no floor, no weak ones and no hunt", [Menace.crowd, Menace.fodder_health, Menace.fodder_damage, Menace.hunted], [0.0, 1.0, 1.0, false])
	_check("calm is 1.0 on every stage, with no swarm", [Menace.eased(Menace.health, 7), Menace.kinds(9), Menace.swarm_at(5)], [1.0, false, 0.0])
	var halo := Glow.halo(Color(1.0, 0.5, 0.2), 32.0, 0.4)
	_check("a halo is as wide as asked, in its colour, added to what is under it and bright in the dark",
		[halo.scale.x * Glow.SIZE, halo.modulate, (halo.material as CanvasItemMaterial).blend_mode, (halo.material as CanvasItemMaterial).light_mode],
		[64.0, Color(1.0, 0.5, 0.2, 0.4), CanvasItemMaterial.BLEND_MODE_ADD, CanvasItemMaterial.LIGHT_MODE_UNSHADED])
	_check("every halo shares one picture and one material, so they draw in one go", [Glow.halo(Color.WHITE, 8.0).material == halo.material, Glow.halo(Color.WHITE, 8.0).texture == halo.texture], [true, true])
	halo.free()
	_check("an arrow to something right of the screen stands at its right edge, level with the middle", Hud.edge_point(Vector2(5000, 360), Vector2(640, 360), Rect2(40, 40, 1200, 640)), Vector2(1240, 360))
	_check("one to something below and left stands on the bottom edge", Hud.edge_point(Vector2(640 - 320, 360 + 3200), Vector2(640, 360), Rect2(40, 40, 1200, 640)), Vector2(640 - 32, 680))
	_check("a frame that ends higher holds the arrow higher", Hud.edge_point(Vector2(640, 5000), Vector2(640, 360), Rect2(40, 64, 1200, 552)), Vector2(640, 616))
	_check("something on the screen is pointed at where it is", Hud.edge_point(Vector2(700, 300), Vector2(640, 360), Rect2(40, 40, 1200, 640)), Vector2(700, 300))
	_check("woken, the hunt's bracer is at grade D with what it held", [named_arm.title, named_arm.grade_letter(), named_arm.socket_count, named_arm.links.size(), named_arm.main_rune().id, named_arm.mods.size()],
		[BracerForge.MYTHICS[0][0], "D", 2, 1, &"mjolnir", (BracerForge.MYTHICS[0][2] as Array).size()])
	_check("at grade D a bonus is 30 to 45% of its fullest, and one that counts things never falls under one",
		[named_arm.mods[0].value, named_arm.mods[1].value >= 0.09 and named_arm.mods[1].value <= 0.14], [1.0, true])
	var grades_seen: Array[String] = []
	var never_weaker := true
	while named_arm.socket_count < Bracer.MAX_SOCKETS:
		var was := named_arm.mods[1].value
		var was_grade := named_arm.grade()
		hunt_bag.grant_socket()
		never_weaker = never_weaker and named_arm.mods[1].value >= was and named_arm.grade() >= was_grade
		grades_seen.append(named_arm.grade_letter())
	_check("each socket opened never lowers the grade or a bonus, and with all five linked it is grade S at 90% or more",
		[never_weaker, grades_seen[-1], named_arm.mods[0].value, named_arm.mods[1].value >= 0.27 and named_arm.mods[1].value <= 0.3], [true, "S", 2.0, true])
	var steps_arm := Bracer.new()
	steps_arm.full.append(StatMod.make(&"damage", StatMod.Kind.INCREASED, 1.0))
	steps_arm.rolls.append(0.5)
	var by_steps: Array[String] = []
	for shape: Array in [[2, 1], [3, 1], [3, 2], [4, 2], [4, 3], [5, 3], [5, 4]]:
		steps_arm.socket_count = shape[0]
		steps_arm.links.clear()
		for i: int in shape[1]:
			steps_arm.links.append(Vector2i(i, i + 1))
		by_steps.append(steps_arm.grade_letter())
	_check("the grade by sockets and links", by_steps, ["D", "C", "C", "B", "A", "A", "S"] as Array[String])
	hunt_bag.add_orbs(Orb.Kind.EMBER, 1)
	var before_ember := named_arm.title
	_check("an ember gives a graded bracer three new bonuses in its grade's range, and its name and grade stay",
		[hunt_bag.use_orb(Orb.Kind.EMBER, named_arm, 1), named_arm.title == before_ember, named_arm.grade_letter(), named_arm.mods.size(),
		range(3).all(func(at: int) -> bool: return absf(named_arm.mods[at].value) >= absf(named_arm.full[at].value) * 0.89)], [true, true, "S", 3, true])
	hunt_bag.records["runs"] = 3
	var next_hunt := hunt_bag.after_run()
	_check("the next hunt begins with the next name in turn, asleep again with its one socket",
		[next_hunt.bracer.title, next_hunt.bracer.is_asleep(), next_hunt.bracer.socket_count, next_hunt.bracer.mods.size(), hunt_bag.after_run().bracer.title == next_hunt.bracer.title],
		[BracerForge.MYTHICS[3][0], true, 1, 0, true])
	# What is found while it sleeps, and what it offers as it wakes.
	var known_before := RuneLibrary.known
	var main_before := RuneLibrary.main
	RuneLibrary.known = [] as Array[StringName]
	RuneLibrary.main = &""
	var sleep_dice := RandomNumberGenerator.new()
	sleep_dice.seed = 21
	Loot.held = [&"mjolnir", &"splinter"] as Array[StringName]
	var slept: Array[Loot] = []
	for i: int in 300:
		slept.append(Loot.choice(1, 0.0, sleep_dice))
		slept.append(Loot.found_rune(sleep_dice))
		slept.append_array(Loot.roll(Loot.Source.CHEST, 1, 0.0, Loot.held, sleep_dice))
	_check("no chest and no hoard turns up a rune he lacks, nor an orb for sockets: only his own, which grow",
		[slept.any(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.AWL), slept.any(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.RUNE and not loot.rune.is_skill() and not Loot.held.has(loot.rune.id)), slept.any(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.RUNE and loot.rune.id == &"splinter")], [false, false, true])
	Loot.held = [] as Array[StringName]
	var hammer := RuneLibrary.find(&"mjolnir")
	var offered := Loot.rune_choices(hammer, [&"mjolnir"] as Array[StringName], sleep_dice)
	var offered_ids: Array[StringName] = []
	for loot: Loot in offered:
		if not offered_ids.has(loot.rune.id):
			offered_ids.append(loot.rune.id)
	_check("a waking bracer and a room of runes offer three supports, each another, each one that feeds his skill",
		[offered.size(), offered_ids.size(), offered.all(func(loot: Loot) -> bool: return not loot.rune.is_skill() and loot.rune.supports(hammer))], [Loot.RUNE_CHOICES, Loot.RUNE_CHOICES, true])
	var all_supports: Array[StringName] = []
	for rune: Rune in RuneLibrary.all():
		if not rune.is_skill():
			all_supports.append(rune.id)
	var all_runes := all_supports.duplicate()
	all_runes.append(&"mjolnir")
	var few := all_supports.slice(2)
	few.append(&"mjolnir")
	var few_offered := Loot.rune_choices(hammer, few, sleep_dice)
	_check("where fewer than three are left to find, runes he holds stand beside them to grow; with every rune his, all three are his own",
		[few_offered.size(), few_offered.filter(func(loot: Loot) -> bool: return not few.has(loot.rune.id)).size() <= 2, Loot.rune_choices(hammer, all_runes, sleep_dice).all(func(loot: Loot) -> bool: return all_runes.has(loot.rune.id))], [3, true, true])
	RuneLibrary.known = known_before
	RuneLibrary.main = main_before
	var prize_dice := RandomNumberGenerator.new()
	prize_dice.seed = 4
	var bracer_prizes := 0
	for i: int in 400:
		bracer_prizes += int(Loot.choice(5, 0.5, prize_dice).kind == Loot.Kind.BRACER) + int(Loot.prize(5, 0.5, prize_dice).kind == Loot.Kind.BRACER) + int(Loot.treasure(5, prize_dice).kind == Loot.Kind.BRACER)
		for source: Loot.Source in [Loot.Source.CHEST, Loot.Source.BOSS, Loot.Source.ELITE]:
			bracer_prizes += Loot.roll(source, 5, 0.5, [&"mjolnir"] as Array[StringName], prize_dice).filter(func(loot: Loot) -> bool: return loot.kind == Loot.Kind.BRACER).size()
	_check("no chest, boss, hoard or elite ever gives a bracer", bracer_prizes, 0)
	var hungry_dice := RandomNumberGenerator.new()
	hungry_dice.seed = 9
	var boss_fresh := Loot.fresh_support(RuneLibrary.find(&"mjolnir"), [&"mjolnir", &"splinter"] as Array[StringName], hungry_dice)
	_check("the support a boss offers by luck is one he lacks that feeds his skill: %s" % boss_fresh.rune.title,
		[boss_fresh.rune.is_skill(), boss_fresh.rune.id != &"splinter", boss_fresh.rune.supports(RuneLibrary.find(&"mjolnir"))], [false, true, true])
	var orb_dice := RandomNumberGenerator.new()
	orb_dice.seed = 31
	var is_orb := func(prize: Loot) -> bool: return Loot.ORBS.has(prize.kind)
	var most_orbs := 0
	var most_before := 0
	for i: int in 300:
		var three: Array[Loot] = [Loot.choice(3, 0.0, orb_dice), Loot.choice(3, 0.0, orb_dice), Loot.choice(3, 0.0, orb_dice)]
		most_before = maxi(most_before, three.filter(is_orb).size())
		Loot.one_orb(three, orb_dice)
		most_orbs = maxi(most_orbs, three.filter(is_orb).size())
	var all_orbs: Array[Loot] = [Loot.of(Loot.Kind.EMBER), Loot.of(Loot.Kind.AWL), Loot.of(Loot.Kind.THREAD)]
	Loot.one_orb(all_orbs, orb_dice)
	var few_orbs: Array[Loot] = [Loot.of(Loot.Kind.EMBER), Loot.of(Loot.Kind.THREAD), Loot.of(Loot.Kind.AWL)]
	Loot.one_orb(few_orbs, orb_dice)
	var lone: Array[Loot] = [Loot.of(Loot.Kind.EMBER), Loot.of_artifact(&"pelt"), Loot.of_artifact(&"whetstone")]
	Loot.one_orb(lone, orb_dice)
	_check("a pick of three holds at most one orb (the dice alone gave up to %d): the first stays, whichever it is; a rune and an artifact lie where the others were" % most_before,
		[most_orbs, most_before, all_orbs.map(func(prize: Loot) -> Loot.Kind: return prize.kind), few_orbs.map(func(prize: Loot) -> Loot.Kind: return prize.kind), lone[0].kind],
		[1, 3, [Loot.Kind.EMBER, Loot.Kind.RUNE, Loot.Kind.ARTIFACT], [Loot.Kind.EMBER, Loot.Kind.RUNE, Loot.Kind.ARTIFACT], Loot.Kind.EMBER])

	var one_held := Artifacts.new()
	var grown: Array = []
	for new_one: Array in [[&"draupnir", &"pickup"], [&"eye", &"sight"], [&"cloak", &"dodge_length"], [&"tail", &"dodge_recharge"]]:
		one_held.held = [new_one[0]]
		grown.append(roundi(StatMod.total(100.0, new_one[1], one_held.mods(), [])))
	_check("the ring widens his reach for pickups, the eye his sight on the map, the cloak his dodge, and the tail brings dodges back sooner", grown, [160, 150, 115, 115])
	var back_rolls: Array = [0.0, 0.3, 0.59, 0.7, 0.8, 0.95, 0.999]
	_check("who stands back in a boss fight: nobody before the maps of bows, then bows only, and deep down mostly bows with every spell kind among them",
		[Level.boss_fight_kind(1, 0.5), back_rolls.all(func(roll: float) -> bool: return Level.boss_fight_kind(2, roll) == Level.ARCHER),
		back_rolls.map(func(roll: float) -> PackedScene: return Level.boss_fight_kind(7, roll))],
		[null, true, [Level.ARCHER, Level.ARCHER, Level.ARCHER, Level.WARLOCK, Level.CHANTER, Level.HEXER, Level.HEXER]])
	var plain_growth := Growth.new()
	var mead_growth := Growth.new()
	var plain_paid := 0
	var mead_paid := 0
	for shard: int in 40:
		plain_paid += plain_growth.scaled(Growth.KILL, 1.0)
		mead_paid += mead_growth.scaled(Growth.KILL, 1.25)
	_check("shards pay whole points: forty of them pay forty, fifty with the mead, and a boss's ten pay twelve and keep the half", [plain_paid, mead_paid, Growth.new().scaled(Growth.BOSS, 1.25)], [40, 50, 12])
	var tinted: Array = Artifacts.ALL.filter(func(one: Array) -> bool: return Artifacts.tint(one[0]) != Artifacts.COLOR).map(func(one: Array) -> StringName: return one[3])
	_check("the artifacts that add an element are painted in a color of their own, each a different one, and no other is", [tinted, Artifacts.TINTS.values().filter(func(color: Color) -> bool: return Artifacts.TINTS.values().count(color) == 1).size()], [[&"added_fire", &"added_ice", &"added_lightning"], 3])
	_check("every rune has a picture and a tag", RuneLibrary.all().all(func(rune: Rune) -> bool: return RuneArt.PICTURES.has(rune.id) and rune.short != ""), true)


func _test_home() -> void:
	var nowhere := DungeonMap.new(DungeonMap.NOWHERE)
	var reached := nowhere.distance_field(nowhere.start)
	_check("before a hunt he stands in one empty room", range(DungeonMap.SIZE * DungeonMap.SIZE).filter(func(i: int) -> bool: return reached[i] != DungeonMap.UNREACHED).size(), DungeonMap.NOWHERE_FLOOR.get_area())
	var rng := RandomNumberGenerator.new()
	var fair := true
	var mixed := true
	var places := {}
	var dangers := {}
	var prizes := {}
	for i: int in 200:
		rng.seed = i
		var offers := MapOffer.three(rng)
		mixed = mixed and (offers[0].biome != offers[1].biome or offers[1].biome != offers[2].biome)
		for count: int in 3:
			var offer := offers[count]
			places[offer.biome] = true
			fair = fair and offer.dangers.size() == count and offer.prizes.size() == count
			for danger: MapOffer.Danger in offer.dangers:
				dangers[danger] = true
			for prize: MapOffer.Prize in offer.prizes:
				prizes[prize] = true
	_check("each danger brings a prize", fair, true)
	_check("the map never offers three of the same kind of place", mixed, true)
	_check("every biome turns up", places.size(), Biome.Kind.size())
	var looks := {}
	for kind: int in Biome.Kind.size():
		var biome := Biome.of(kind as Biome.Kind)
		looks[[biome.noun, biome.floor_low, biome.wall_left]] = true
		_check("biome %d knows which it is" % kind, biome.kind, kind)
	_check("each biome has its own name, floor and walls", looks.size(), Biome.Kind.size())
	_check("fire in the floor stays dimmer than an attack warning", FloorTiles.FIRE_MOST < 0.7, true)
	_check("only the ember forge has fire in its floor", [Biome.of(Biome.Kind.BARROW).fire.a, Biome.of(Biome.Kind.ICE).fire.a, Biome.of(Biome.Kind.FORGE).fire.a], [0.0, 0.0, 1.0])
	var lobe := Triangles.new()
	FloorTiles._add_lobe(lobe, Vector2i(3, 4), Vector2(0.95, 0.02), 0.25, Color.WHITE)
	var cell_shape := Geometry2D.convex_hull(FloorTiles._quad(Vector2i(3, 4), Vector2(-0.001, -0.001), Vector2(1.001, 1.001)))
	_check("snow at the edge of a drift stays inside its cell", Array(lobe._points).all(func(point: Vector2) -> bool: return Geometry2D.is_point_in_polygon(point, cell_shape)), true)
	_check("only the ember forge has vents and chains in its walls", range(Biome.Kind.size()).filter(func(kind: int) -> bool: return Biome.of(kind).vents.a > 0.0 and Biome.of(kind).chains.a > 0.0), [Biome.Kind.FORGE])
	for kind: int in Biome.Kind.size():
		var biome := Biome.of(kind as Biome.Kind)
		var littered := 0
		var same := true
		for x: int in 60:
			for y: int in 60:
				var what := FloorTiles.litter_on(Vector2i(x, y), biome)
				littered += int(what >= 0)
				same = same and what == FloorTiles.litter_on(Vector2i(x, y), biome) and (what < 0 or biome.litter.has(what))
		_check("%s: things lie on about a tenth of the floor, the same each time: %d of 3600" % [biome.noun, littered], same and littered > 250 and littered < 470, true)
		_check("%s has things to stand by its walls" % biome.noun, biome.props.is_empty(), false)
		var stained := biome.floor_low.lerp(biome.floor_high, 0.5).lerp(biome.arena, biome.arena_strength)
		_check("%s: the boss's floor is plainly red: %s" % [biome.noun, stained], stained.r > stained.g * 1.3 and stained.r > stained.b * 1.15, true)
	var cold := MapOffer.new()
	cold.biome = Biome.Kind.ICE
	cold.dangers.append(MapOffer.Danger.SWARM)
	_check("a map is named for its dangers and its biome", [MapOffer.new().title(), cold.title()], ["Quiet barrow", "Restless ice cave"])
	_check("every danger and prize turns up", [dangers.size(), prizes.size()], [MapOffer.Danger.size(), MapOffer.Prize.size()])
	_check("every danger and prize has words", [MapOffer.DANGERS.size(), MapOffer.PRIZES.size()], [MapOffer.Danger.size(), MapOffer.Prize.size()])
	_check("a plain map has no prize", MapOffer.new().reward_loot(3).size(), 0)
	var doors := MapOffer.three(rng)
	var door_prizes := doors.map(func(door: MapOffer) -> int: return door.reward)
	_check("three doors have three different prizes", [door_prizes.has(MapOffer.Reward.NONE), door_prizes[0] != door_prizes[1], door_prizes[1] != door_prizes[2], door_prizes[0] != door_prizes[2]], [false, true, true, true])
	var prize_room := MapOffer.new()
	prize_room.reward = MapOffer.Reward.RUNES
	_check("a room of runes and a room of artifacts lay nothing on the ground: their prize is a choice", [prize_room.reward_loot(3).size(), prize_room.is_choice()], [0, true])
	prize_room.reward = MapOffer.Reward.ARTIFACTS
	_check("which a room of gold, embers or rest is not", [prize_room.reward_loot(3).size(), prize_room.is_choice(), MapOffer.new().is_choice()], [0, true, false])
	prize_room.reward = MapOffer.Reward.GOLD
	_check("a room of gold pays more deeper down, and says how much", [prize_room.reward_loot(1)[0].amount, prize_room.reward_loot(4)[0].amount, MapOffer.reward_words(MapOffer.Reward.GOLD, 4), prize_room.is_choice()],
		[MapOffer.REWARD_GOLD, MapOffer.REWARD_GOLD + 3 * MapOffer.REWARD_GOLD_GROWTH, "%d gold" % (MapOffer.REWARD_GOLD + 3 * MapOffer.REWARD_GOLD_GROWTH), false])
	prize_room.reward = MapOffer.Reward.ORBS
	_check("a room of orbs gives five embers", prize_room.reward_loot(1).map(func(loot: Loot) -> Loot.Kind: return loot.kind), [Loot.Kind.EMBER, Loot.Kind.EMBER, Loot.Kind.EMBER, Loot.Kind.EMBER, Loot.Kind.EMBER])
	var sure_room := MapOffer.new()
	sure_room.prizes = [MapOffer.Prize.RUNES] as Array[MapOffer.Prize]
	_check("any room's boss offers a support rune one time in five, and for certain where the door says so", [prize_room.support_odds(), sure_room.support_odds()], [MapOffer.SUPPORT_ODDS, 1.0])
	var twice := MapOffer.new()
	twice.reward = MapOffer.Reward.RUNES
	twice.prizes = [MapOffer.Prize.RUNES, MapOffer.Prize.SOULS] as Array[MapOffer.Prize]
	twice.keep_word()
	sure_room.reward = MapOffer.Reward.GOLD
	sure_room.keep_word()
	var worded := true
	for stage: int in range(1, Run.LENGTH + 1):
		for door: MapOffer in MapOffer.doors(stage, rng):
			worded = worded and not (door.prizes.has(MapOffer.Prize.RUNES) and (door.reward == MapOffer.Reward.RUNES or door.reward == MapOffer.Reward.NONE))
	_check("no door promises a support for certain where the room gives three of them or the hunt ends: another bonus stands there",
		[twice.prizes, sure_room.prizes, worded], [[MapOffer.Prize.FORTUNE, MapOffer.Prize.SOULS] as Array[MapOffer.Prize], [MapOffer.Prize.RUNES] as Array[MapOffer.Prize], true])
	var worker := Inventory.new()
	var worked_rune := worker.bracer.main_rune()
	var worked_level := worked_rune.level
	var loose := RuneLibrary.find(&"reach")
	worker.growth.main = worked_rune.id
	var worker_side: int = worker.growth.side_offers()[0]
	var not_his := worker.raise_side(worker_side)
	worker.growth.waiting = 1
	worker.take_rise(worker_side)
	var growth_level := worker.growth.level()
	var raised: Array[bool] = []
	for i: int in Growth.SIDE_MOST:
		raised.append(worker.raise_side(worker_side))
	_check("a rest site's work raises a rune in his bracer by a level, never one that is not there; a side weapon he holds by a level up to its highest, never one he lacks",
		[worker.raise_rune(worked_rune), worked_rune.level, worker.raise_rune(loose), worker.raise_rune(null), not_his, raised, worker.growth.held(worker_side), worker.growth.level() - growth_level],
		[true, worked_level + 1, false, false, false, [true, true, true, true, false], Growth.SIDE_MOST, Growth.SIDE_MOST - 1])
	var seller := Inventory.new()
	seller.take_rune(Loot.of_rune(RuneLibrary.find(&"splinter")))
	seller.take_rune(Loot.of_rune(RuneLibrary.find(&"reach")))
	seller.bracer.sockets[1].level = 3
	seller.growth.main = seller.bracer.main_rune().id
	var seller_side: int = seller.growth.side_offers()[0]
	seller.growth.waiting = 1
	seller.take_rise(seller_side)
	seller.raise_side(seller_side)
	var seller_level := seller.growth.level()
	var skill_sold := seller.sell_support(0)
	var support_sold := seller.sell_support(1)
	var again_sold := seller.sell_support(1)
	var side_sold := seller.sell_side(seller_side)
	_check("a merchant pays for a support rune and for a side weapon, more for each level, never for the skill he casts or an empty socket; the socket stays open and his level is as it was",
		[skill_sold, support_sold, again_sold, side_sold, seller.sell_side(seller_side), seller.gold, seller.bracer.socket_count, seller.bracer.first_empty(), seller.bracer.supports().size(), seller.growth.held(seller_side), seller.growth.level() - seller_level, seller.growth.side_offers().has(seller_side)],
		[0, Inventory.SELL_SUPPORT + 2 * Inventory.SELL_SUPPORT_LEVEL, 0, Inventory.SELL_SIDE + Inventory.SELL_SIDE_LEVEL, 0, Inventory.SELL_SUPPORT + 2 * Inventory.SELL_SUPPORT_LEVEL + Inventory.SELL_SIDE + Inventory.SELL_SIDE_LEVEL, 3, 1, 1, 0, 0, true])
	var room_card := Loot.of_room(MapOffer.Reward.GOLD, 4)
	_check("a room's prize can stand as a card beside a support rune, in its own words and colour",
		[room_card.kind, room_card.title(), room_card.says(), room_card.color(), room_card.gear(), HoardView.tag(room_card)],
		[Loot.Kind.ROOM, "%d gold" % MapOffer.reward_gold(4), "What this room promised", MapOffer.REWARD_COLORS[MapOffer.Reward.GOLD], null, "This room's prize"])
	_check("an enemy drawn over the hunter hides him: just in front, not behind, beside or far in front",
		[Draugr.covers(Vector2(10, 30), Vector2.ZERO), Draugr.covers(Vector2(10, -30), Vector2.ZERO), Draugr.covers(Vector2(80, 30), Vector2.ZERO), Draugr.covers(Vector2(0, 200), Vector2.ZERO)],
		[true, false, false, false])
	_check("a pile over the hunter is thinned together, each one thinner the more there are, down to a floor",
		[Draugr.cover_alpha(1), Draugr.cover_alpha(2) < Draugr.cover_alpha(1), Draugr.cover_alpha(3) < Draugr.cover_alpha(2), Draugr.cover_alpha(40)],
		[Draugr.COVER_ALPHA, true, true, Draugr.COVER_FLOOR])
	_check("a bigger enemy hides the hunter from further off",
		[Draugr.covers(Vector2(60, 30), Vector2.ZERO), Draugr.covers(Vector2(60, 30), Vector2.ZERO, 1.6)], [false, true])
	var orb_row := Rect2(BracerScreen.BAG_AT.x, 230, BracerScreen.orbs_width(), 104)
	_check("an orb's card sits right of the short orb row, and a card with no room to the right goes left",
		[HoverCard.place_beside(orb_row, Vector2(360, 250), Vector2(1280, 720)).x > orb_row.end.x,
		HoverCard.place_beside(Rect2(900, 230, 300, 104), Vector2(360, 250), Vector2(1280, 720)).x < 900.0], [true, true])
	_check("an orb's card hangs from the top of the orb row, so the bracer's bonuses above stay in sight",
		[HoverCard.place_beside(orb_row, Vector2(360, 280), Vector2(1280, 720), true).y, HoverCard.place_beside(orb_row, Vector2(360, 280), Vector2(1280, 720)).y < 230.0], [230.0, true])
	var newer := Inventory.new()
	var dodges_before := newer.stat(&"dodges", 1.0)
	for id: StringName in [&"bristle", &"spur", &"nail", &"ash"]:
		newer.artifacts.take(id)
	_check("the four newer artifacts give a dodge, speed, bursting dead and fire behind a dodge",
		[newer.stat(&"dodges", 1.0) - dodges_before, is_equal_approx(newer.stat(&"move_speed", 100.0), 106.0), newer.stat(&"explode", 0.0), newer.stat(&"fire_trail", 0.0)],
		[1.0, true, 0.08, 0.25])
	var volley: SkillSpec = _bracer(ALL, [&"mjolnir", &"volley"]).resolve()[0]
	var volley_plain: SkillSpec = _bracer(ALL, [&"mjolnir"]).resolve()[0]
	var tide: SkillSpec = _bracer(ALL, [&"jotunn", &"tide"]).resolve()[0]
	var tide_plain: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	var fork: SkillSpec = _bracer(ALL, [&"storm", &"fork"]).resolve()[0]
	var fork_plain: SkillSpec = _bracer(ALL, [&"storm"]).resolve()[0]
	_check("the three two-fold supports each give both of their things, for less damage",
		[volley.projectiles - volley_plain.projectiles, volley.pierces - volley_plain.pierces, float(volley.parts[&"lightning"]) < float(volley_plain.parts[&"lightning"]),
		is_equal_approx(tide.radius, tide_plain.radius * 1.12), tide.cooldown < tide_plain.cooldown, fork.chains - fork_plain.chains, is_equal_approx(fork.crit_chance - fork_plain.crit_chance, 0.08),
		[volley.ignored.size(), tide.ignored.size(), fork.ignored.size()]],
		[1, 1, true, true, true, 1, true, [0, 0, 0]])
	var fire_slam: SkillSpec = _bracer(ALL, [&"surtr", &"reach", &"splinter"]).resolve()[0]
	var plain_slam: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	var fire_bag := Inventory.new()
	fire_bag.bracer.sockets[0] = RuneLibrary.find(&"surtr")
	var fire_hit := float(RuneLibrary.find(&"surtr").damage)
	var fire_whole := fire_hit * (1.0 + Ailments.BURN_FRACTION * Ailments.BURN_DURATION)
	_check("the fire slam's hit and its burning together come to a little more than the Jötunn's blow, never to half as much again",
		[fire_whole > RuneLibrary.find(&"jotunn").damage, fire_whole <= RuneLibrary.find(&"jotunn").damage * 1.25], [true, true])
	_check("the fifth skill is a slam of fire: softer than the Jötunn's, fed by area supports and not by thrown ones, and the gifts for blasts know it",
		[fire_slam.parts.keys(), float(fire_slam.parts[&"fire"]) < float(plain_slam.parts[&"physical"]), fire_slam.radius > plain_slam.radius, fire_slam.ignored.size(),
		is_equal_approx(fire_slam.cooldown, plain_slam.cooldown), Blessings.BLAST_RUNES.has(&"surtr"), RuneLibrary.find(&"surtr").is_skill()],
		[[&"fire"], true, true, 1, true, true, true])
	var fall_gifts := Blessings.new()
	fall_gifts.taken = [36, 37] as Array[int]
	var fall_tags: Array[StringName] = RuneLibrary.find(&"surtr").tags
	var slam_only: Array[StringName] = RuneLibrary.find(&"jotunn").tags
	_check("the fifth skill has two gifts of its own, which touch no other skill",
		[Blessings.RUNED.get(36), Blessings.RUNED.get(37), is_equal_approx(StatMod.total(1.0, &"speed", fall_gifts.mods(), fall_tags), 1.4), is_equal_approx(StatMod.total(10.0, &"damage", fall_gifts.mods(), fall_tags), 15.0),
		StatMod.total(1.0, &"speed", fall_gifts.mods(), slam_only), StatMod.total(10.0, &"damage", fall_gifts.mods(), slam_only)],
		[&"surtr", &"surtr", true, true, 1.0, 10.0])
	var pile: Array[Vector2] = []
	for pile_at: int in 4:
		pile.append(DamageNumber.spread(Vector2(100.0 + pile_at * 3.0, 50.0), pile))
	var pile_clear := true
	for first: int in pile.size():
		for second: int in range(first + 1, pile.size()):
			pile_clear = pile_clear and (absf(pile[first].x - pile[second].x) >= DamageNumber.CROWD.x or absf(pile[first].y - pile[second].y) >= DamageNumber.CROWD.y)
	var deep: Array[Vector2] = []
	for deep_at: int in 12:
		deep.append(DamageNumber.spread(Vector2(100.0, 50.0), deep))
	_check("damage numbers of one blast into a pack step up clear of each other, one alone stays where it is, and none climbs without end",
		[pile_clear, DamageNumber.spread(Vector2(300.0, 50.0), pile), deep.back().y >= 50.0 - DamageNumber.CROWD_STEP * DamageNumber.CROWD_STEPS],
		[true, Vector2(300.0, 50.0), true])
	var names_taken: Array[Vector2] = [Vector2(100.0, 50.0)]
	var second_lift := Draugr.name_lift(Vector2(140.0, 54.0), names_taken)
	names_taken.append(Vector2(140.0, 54.0 - second_lift))
	var third_lift := Draugr.name_lift(Vector2(120.0, 52.0), names_taken)
	_check("the names of elites standing together step up clear of each other, and one standing apart keeps its place",
		[second_lift > 0.0, absf(54.0 - second_lift - 50.0) >= Draugr.NAME_STEP, third_lift > second_lift, Draugr.name_lift(Vector2(400.0, 50.0), names_taken),
			Draugr.name_lift(Vector2(100.0, 50.0), [Vector2(100.0, 50.0), Vector2(100.0, 35.0), Vector2(100.0, 20.0), Vector2(100.0, 5.0), Vector2(100.0, -10.0)] as Array[Vector2]) <= Draugr.NAME_STEP * Draugr.NAME_STEPS],
		[true, true, true, 0.0, true])
	_check("the hunter's mark above the pack shows only when several stand over him",
		[Player.beacon_shows(0), Player.beacon_shows(Player.BEACON_FROM - 1), Player.beacon_shows(Player.BEACON_FROM), Player.beacon_shows(20)], [false, false, true, true])
	var rows_band := FallView.band_rect(100.0, 5, 1280.0)
	_check("the strip behind the numbers of an ending holds every row and spans the screen",
		[rows_band.position.x, rows_band.size.x, rows_band.position.y <= 100.0 - 24.0, rows_band.end.y >= 100.0 + 4 * FallView.ROW_HEIGHT + 6.0], [-640.0, 1280.0, true, true])
	var priced := Artifacts.new()
	priced.take(&"pelt")
	var priced_mods := priced.mods()
	var priced_count := 0
	for priced_row: Array in Artifacts.ALL:
		priced_count += 1 if Artifacts.has_price(priced_row[0]) else 0
	_check("an artifact with a price changes two things, one to his cost, and the page of stats knows it by either",
		[priced_mods.size(), priced_mods[0].stat, priced_mods[1].stat, priced_mods[1].value > 0.0, Artifacts.has_price(&"whetstone"), Artifacts.touches(&"pelt", &"damage_taken"),
			Artifacts.touches(&"pelt", &"damage"), Artifacts.touches(&"whetstone", &"damage_taken"), priced_count],
		[2, &"damage", &"damage_taken", true, false, true, true, false, 17])
	_check("a chest's card says in its corner when an artifact has a price",
		[HoardView.tag(Loot.of_artifact(&"pelt")), HoardView.tag(Loot.of_artifact(&"whetstone"))], ["Artifact, at a price", "Artifact"])
	var focus: SkillSpec = _bracer(ALL, [&"jotunn", &"focus"]).resolve()[0]
	var slam_plain: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	var mercy: SkillSpec = _bracer(ALL, [&"storm", &"mercy"]).resolve()[0]
	var kiss: SkillSpec = _bracer(ALL, [&"storm", &"kiss"]).resolve()[0]
	var storm_plain: SkillSpec = _bracer(ALL, [&"storm"]).resolve()[0]
	_check("Vidar's Heel makes a blast small and hard, Eir's Mercy heals and hastens, Hel's Kiss adds ice and crit, and none is ignored where it fits",
		[is_equal_approx(focus.radius, slam_plain.radius * 0.8), focus.hit_damage() > slam_plain.hit_damage() * 1.2, mercy.life_on_hit, mercy.cooldown < storm_plain.cooldown,
			is_equal_approx(kiss.crit_chance - storm_plain.crit_chance, 0.05), kiss.parts.has(&"ice"),
			[focus.ignored.size(), mercy.ignored.size(), kiss.ignored.size()], _bracer(ALL, [&"mjolnir", &"focus"]).resolve()[0].ignored.size()],
		[true, true, 1.0, true, true, true, [0, 0, 0], 1])
	var quiet_gifts := Inventory.new()
	var quiet_before: Array = [quiet_gifts.stat(&"pickup", 1.0), quiet_gifts.stat(&"shard_worth", 1.0), quiet_gifts.stat(&"stage_time", 0.0), quiet_gifts.stat(&"dodge_recharge", 1.0)]
	quiet_gifts.blessings.taken.assign([38, 39, 40, 41])
	_check("the four gifts of reach, learning, time and footwork each change what they say, and are plain gifts",
		[is_equal_approx(quiet_gifts.stat(&"pickup", 1.0), quiet_before[0] * 1.3), is_equal_approx(quiet_gifts.stat(&"shard_worth", 1.0), quiet_before[1] * 1.12),
			quiet_gifts.stat(&"stage_time", 0.0) - quiet_before[2], is_equal_approx(quiet_gifts.stat(&"dodge_recharge", 1.0), quiet_before[3] * 1.2),
			Blessings.title(38), Blessings.is_joined(40), Blessings.is_runed(41)],
		[true, true, 20.0, true, "Gná's Reach", false, false])
	var gifts_without_picture: Array[String] = []
	for pictured: int in Blessings.ALL.size():
		if not RuneArt.PICTURES.has(BlessingView.picture_of(pictured)):
			gifts_without_picture.append(Blessings.title(pictured))
	_check("every gift's card has a picture: its rune's, or that of the artifact or support that changes the same thing",
		[gifts_without_picture, BlessingView.picture_of(20), BlessingView.picture_of(0), BlessingView.picture_of(12)], [[] as Array[String], &"mjolnir", &"relic_whetstone", &"relic_tooth"])
	var spear: SkillSpec = _bracer(ALL, [&"hrim", &"fang"]).resolve()[0]
	var spear_leap: SkillSpec = _bracer(ALL, [&"hrim", &"leap"]).resolve()[0]
	var spear_bag := Inventory.new()
	spear_bag.bracer.sockets[0] = RuneLibrary.find(&"hrim")
	spear_bag.blessings.taken.assign([42, 43])
	spear_bag.bless()
	var spear_gifted: SkillSpec = spear_bag.bracer.resolve()[0]
	var spear_plain: SkillSpec = _bracer(ALL, [&"hrim"]).resolve()[0]
	_check("Hrímnir's Spear is a thrown skill of ice that passes through and does not leap, a spear and no hammer, and its two gifts are its own",
		[spear.rune.shape, spear.parts.has(&"ice"), spear.pierces, spear.ignored.size(), spear_leap.ignored.size(), spear_leap.chains, Hammer.is_spear(spear.rune), Hammer.is_spear(RuneLibrary.find(&"mjolnir")),
			spear_gifted.pierces - spear_plain.pierces, is_equal_approx(spear_gifted.hit_damage(), spear_plain.hit_damage() * 1.5), Blessings.rune_of(42), BlessingView.picture_of(43)],
		[Rune.Shape.PROJECTILE, true, 2, 0, 1, 0, true, false, 2, true, &"hrim", &"hrim"])
	_check("a spear leaves a thin wake, a hammer its broad streak",
		[Hammer.trail_width(RuneLibrary.find(&"hrim")) < Hammer.trail_width(RuneLibrary.find(&"mjolnir")), Hammer.trail_width(RuneLibrary.find(&"mjolnir"))], [true, 16.0])
	var spiteful: SkillSpec = _bracer(ALL, [&"jotunn", &"spite"]).resolve()[0]
	var glaring: SkillSpec = _bracer(ALL, [&"jotunn", &"glare"]).resolve()[0]
	var spite_bare: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	_check("Loki's Spite adds fire and lightning, Sól's Glare fire and a keen edge, each for a little less, and both have pictures of their own",
		[spiteful.parts.has(&"fire"), spiteful.parts.has(&"lightning"), is_equal_approx(spiteful.hit_damage(), spite_bare.hit_damage() * 0.92 * 1.2),
			glaring.parts.has(&"fire"), is_equal_approx(glaring.crit_chance, spite_bare.crit_chance + 0.05), is_equal_approx(glaring.hit_damage(), spite_bare.hit_damage() * 0.95 * 1.08),
			RuneArt.PICTURES.has(&"spite"), RuneArt.PICTURES.has(&"glare"), RuneArt.PICTURES[&"spite"] != RuneArt.PICTURES[&"ember"]],
		[true, true, true, true, true, true, true, true, true])
	var quick: SkillSpec = _bracer(ALL, [&"jotunn", &"gold"]).resolve()[0]
	var heavy: SkillSpec = _bracer(ALL, [&"jotunn", &"rage"]).resolve()[0]
	var bare: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	_check("Sif's Gold is quick and keen for less, Modi's Rage slow and heavy, and both have pictures",
		[quick.cooldown < bare.cooldown, quick.crit_chance > bare.crit_chance, quick.hit_damage() < bare.hit_damage(),
			is_equal_approx(heavy.hit_damage(), bare.hit_damage() * 1.25), heavy.cooldown > bare.cooldown, RuneArt.PICTURES.has(&"gold"), RuneArt.PICTURES.has(&"rage")],
		[true, true, true, true, true, true, true])
	_check("the rune stone's list says when it runs on, and its window leaves a row for Done",
		[RuneStoneView.more_words(0.0, 0.0), RuneStoneView.more_words(0.0, 44.0), RuneStoneView.more_words(44.0, 44.0), RuneStoneView.more_words(20.0, 44.0),
			RuneStoneView.list_room(18.0, 2.0) < RuneStoneView.ROOM - 18.0, RuneStoneView.list_room(46.0, 6.0)],
		["", "More runes below", "More runes above", "More runes above and below", true, RuneStoneView.ROOM - 52.0])
	var stone_order := RuneStoneView.in_order(RuneLibrary.all())
	var first_support := stone_order.find(stone_order.filter(func(rune: Rune) -> bool: return not rune.is_skill())[0])
	_check("the rune stone lists the skills first and loses no rune",
		[stone_order.size() == RuneLibrary.all().size(), stone_order.slice(0, first_support).all(func(rune: Rune) -> bool: return rune.is_skill()),
			stone_order.slice(first_support).any(func(rune: Rune) -> bool: return rune.is_skill()), stone_order[first_support - 1].id],
		[true, true, false, &"lance"])
	var lesson_harm: Dictionary[String, float] = {"a draugr": 0.4, "a Draugr Archer": 1.9}
	var lesson_tips: Dictionary[String, String] = {"a Draugr Archer": "Archers: Step off the red line before they loose."}
	var plain_harm: Dictionary[String, float] = {"a draugr": 0.9}
	_check("a fall says again what to do about the kind that hurt him most, and nothing when that kind has no such words",
		[FallView.lesson_words(lesson_harm, lesson_tips), FallView.lesson_words(plain_harm, lesson_tips), FallView.lesson_words({}, lesson_tips)],
		["Archers: Step off the red line before they loose.", "", ""])
	var far_bag := Inventory.new()
	var far_sight := far_bag.stat(&"sight", 100.0)
	var far_dodge := far_bag.stat(&"dodge_length", 100.0)
	far_bag.blessings.taken.assign([44, 45, 46])
	_check("three more gifts kill nothing: he sees further, a dodge carries further, a kill gives health back, and each has a picture",
		[is_equal_approx(far_bag.stat(&"sight", 100.0), far_sight * 1.25), is_equal_approx(far_bag.stat(&"dodge_length", 100.0), far_dodge * 1.15),
			is_equal_approx(far_bag.stat(&"life_on_kill", 0.0), 2.0), [44, 45, 46].map(BlessingView.picture_of),
			[44, 45, 46].any(Blessings.is_joined), [44, 45, 46].any(Blessings.is_runed)],
		[true, true, true, [&"relic_eye", &"relic_cloak", &"relic_fang"], false, false])
	var page_places: Array[Rect2] = [Rect2(0, 0, 50, 20), Rect2(60, 0, 50, 20), Rect2(0, 20, 50, 20), Rect2(60, 20, 50, 20)]
	_check("the Stats page counts the artifact names that end on the page, and the last place says how many more there are",
		[StatsView.on_page(page_places, 40.0), StatsView.on_page(page_places, 39.0), StatsView.on_page(page_places, 10.0), StatsView.rest_words(7)],
		[4, 2, 0, "+7 more"])
	var stride_bag := Inventory.new()
	var stride_dodge := stride_bag.stat(&"dodge_length", 100.0)
	var stride_reach := stride_bag.stat(&"pickup", 100.0)
	stride_bag.blessings.taken.assign([47, 48])
	_check("two joined gifts for the quiet ones: a far longer dodge from Hermod's Leap and Loki's Step, a far longer reach from Hlidskjalf's View and Gná's Reach, each with a picture",
		[is_equal_approx(stride_bag.stat(&"dodge_length", 100.0), stride_dodge * 1.4), is_equal_approx(stride_bag.stat(&"pickup", 100.0), stride_reach * 1.6),
			Blessings.parents(47), Blessings.parents(48), [47, 48].map(BlessingView.picture_of).has(&"")],
		[true, true, [45, 5] as Array[int], [44, 38] as Array[int], false])
	var blast_bag := Inventory.new()
	blast_bag.artifacts.held.assign([&"scale", &"cinder"])
	_check("two artifacts give what only a gift gave: a blast strikes again and leaves fire, and those gifts now show the artifacts' pictures",
		[is_equal_approx(blast_bag.stat(&"aftershock", 0.0), 0.1), is_equal_approx(blast_bag.stat(&"burning", 0.0), 0.12), Artifacts.ALL.size(),
			BracerScreen.artifact_rows(Artifacts.ALL.size()) * 3 >= BracerScreen.artifacts_shown(Artifacts.ALL.size()), BlessingView.picture_of(32), BlessingView.picture_of(33)],
		[true, true, 43, true, &"relic_scale", &"relic_cinder"])
	var dead_seen: Array[StringName] = []
	var blast_seen: Array[StringName] = []
	for dead_try: int in 40:
		var dead_dice := RandomNumberGenerator.new()
		dead_dice.seed = dead_try
		for dead_rune: StringName in [&"mjolnir", &"jotunn"]:
			var dead_bag := Inventory.new()
			dead_bag.bracer = _bracer(ALL, [dead_rune])
			var dead_three: Array[Loot] = [Loot.of_artifact(&"scale"), Loot.of_artifact(&"cinder"), Loot.of_artifact(Artifacts.roll(dead_dice))]
			dead_bag.fresh_artifacts(dead_three, dead_dice)
			for dead_one: Loot in dead_three:
				(dead_seen if dead_rune == &"mjolnir" else blast_seen).append(dead_one.artifact)
	_check("a pick never holds an artifact that does nothing for the skill he carries: the two for blasts go to one who blasts, and become others for one who throws",
		[dead_seen.has(&"scale") or dead_seen.has(&"cinder"), dead_seen.size(), blast_seen.count(&"scale"), blast_seen.count(&"cinder"),
			Artifacts.fits(&"scale", [&"surtr"] as Array[StringName]), Artifacts.fits(&"whetstone", [] as Array[StringName])],
		[false, 120, 40, 40, true, true])
	var thrower: Array[StringName] = [&"hrim"]
	var smasher: Array[StringName] = [&"surtr"]
	var bolter: Array[StringName] = [&"storm"]
	var fit_of := func(carried: Array[StringName]) -> Array:
		return Artifacts.ALL.filter(func(one: Array) -> bool: return not Artifacts.fits(one[0], carried)).map(func(one: Array) -> StringName: return one[0])
	var smash_gifts := Blessings.new()
	var smash_offered: Array[int] = []
	for smash_try: int in 60:
		var smash_dice := RandomNumberGenerator.new()
		smash_dice.seed = smash_try
		smash_offered.append_array(smash_gifts.offer(smash_dice, smasher))
	_check("no pick holds what the shape of his skill cannot use: more thrown and passing through are for a throw, leaps for a throw or a bolt, a blast's for a blast; and the gifts follow",
		[fit_of.call(thrower), fit_of.call(smasher), fit_of.call(bolter), fit_of.call([] as Array[StringName]),
			smash_offered.has(13), smash_offered.has(9), Blessings.fits(13, thrower), Blessings.fits(13, [] as Array[StringName])],
		[[&"scale", &"cinder", &"net"], [&"gungnir", &"gleipnir", &"feather", &"quiver", &"grip", &"claw"], [&"gungnir", &"feather", &"quiver", &"scale", &"cinder", &"grip", &"net"], [],
			false, true, true, true])
	var misfit_bag := Inventory.new()
	misfit_bag.bracer = _bracer(ALL, [&"mjolnir"])
	var bare_bag := Inventory.new()
	bare_bag.bracer = _bracer(ALL, [])
	var tide_prize := Loot.of_rune(RuneLibrary.find(&"tide"))
	var fork_prize := Loot.of_rune(RuneLibrary.find(&"fork"))
	_check("a pick's card says when a support would not feed the skill he casts, in the Gear screen's words; a fitting one, a skill rune and an empty hand say what kind of thing it is",
		[misfit_bag.misfit(tide_prize.rune), misfit_bag.misfit(fork_prize.rune), misfit_bag.misfit(RuneLibrary.find(&"jotunn")), bare_bag.misfit(tide_prize.rune),
			HoardView.card_tag(tide_prize, true), HoardView.card_tag(fork_prize, false), TitleCard.width_of(HoardView.MISFIT, 14) <= HoardView.TAG_ROOM],
		[true, false, false, false, "Doesn't fit your skill", "Support rune", true])
	var corner_view := HoardView.new()
	corner_view.inventory = misfit_bag
	var slam_prize := Loot.of_rune(RuneLibrary.find(&"jotunn"))
	var own_prize := Loot.of_rune(RuneLibrary.find(&"mjolnir"))
	_check("a pick's card says what a rune means for what he carries: a new skill replaces his, one he has levels up, and an artifact says only what it is",
		[misfit_bag.replaces_skill(slam_prize.rune), misfit_bag.replaces_skill(own_prize.rune), bare_bag.replaces_skill(slam_prize.rune), misfit_bag.replaces_skill(fork_prize.rune),
			corner_view.corner_of(slam_prize), corner_view.corner_of(own_prize), corner_view.corner_of(tide_prize)[0], corner_view.corner_of(fork_prize)[0], corner_view.corner_of(Loot.of_artifact(&"fang")),
			[HoardView.LEVELS, HoardView.REPLACES].all(func(words: String) -> bool: return TitleCard.width_of(words, 14) <= HoardView.TAG_ROOM)],
		[true, false, false, false, ["Replaces your skill", HoardView.GOLD], ["Levels up yours", ItemTile.BETTER], "Doesn't fit your skill", "Support rune", ["Artifact", HoardView.QUIET], true])
	corner_view.free()
	_check("the Gear screen names every artifact while its list has room, and past that the last place counts the rest",
		[BracerScreen.artifacts_shown(1), BracerScreen.artifacts_shown(30), BracerScreen.artifacts_shown(31), BracerScreen.artifacts_shown(40),
			BracerScreen.artifact_rows(BracerScreen.ARTIFACT_ROOM) * 3, StatsView.rest_words(40 - BracerScreen.artifacts_shown(40))],
		[1, 30, 29, 29, 30, "+11 more"])
	var tooth_bag := Inventory.new()
	var tooth_before := tooth_bag.bracer.spec_at(0).life_on_hit
	var find_before := tooth_bag.stat(&"find", 1.0)
	tooth_bag.take_artifact(&"tooth")
	tooth_bag.take_artifact(&"ring")
	_check("two artifacts give what no other does: health from every enemy a skill hits, and rarer loot; each has its picture and fits every skill",
		[tooth_bag.bracer.spec_at(0).life_on_hit - tooth_before, is_equal_approx(tooth_bag.stat(&"find", 1.0) - find_before, 0.3),
			RuneArt.PICTURES.has(&"relic_tooth"), RuneArt.PICTURES.has(&"relic_ring"),
			[&"mjolnir", &"jotunn", &"nifl", &"storm", &"surtr", &"hrim"].all(func(skill: StringName) -> bool: return Artifacts.fits(&"tooth", [skill] as Array[StringName]) and Artifacts.fits(&"ring", [skill] as Array[StringName]))],
		[1.0, true, true, true, true])
	var horn_bag := Inventory.new()
	var warned_before := horn_bag.stat(&"warn", 0.0)
	horn_bag.take_artifact(&"horn")
	_check("something gives sight of ambushes, so the Stats page's line on them can change: Gjallarhorn, with its picture, for every skill",
		[warned_before, horn_bag.stat(&"warn", 0.0) > 0.0, RuneArt.PICTURES.has(&"relic_horn"), Artifacts.fits(&"horn", [&"storm"] as Array[StringName]),
			Artifacts.ALL.filter(func(one: Array) -> bool: return one[3] == &"warn").size()],
		[0.0, true, true, true, 1])
	_check("a gift's card says how many of how many he carries, and when this pick is the last of them",
		[BlessingView.carry_words(0, 5, 1), BlessingView.carry_words(1, 5, 1), BlessingView.carry_words(4, 5, 1), BlessingView.carry_words(2, 5, 2), BlessingView.carry_words(3, 5, 2)],
		["New to this hunt.", "You carry 1 of 5. This adds another.", "You carry 4 of 5. This adds the last.", "You carry 2 of 5. This adds two more.", "You carry 3 of 5. This adds the last two."])
	var stacker := Blessings.new()
	stacker.taken.assign([0, 0, 0, 0, 4])
	var four := StatsView.gift_card(stacker, 0)
	var one := StatsView.gift_card(stacker, 4)
	stacker.taken.append(0)
	_check("a held gift's card on the Stats page says how many of how many, and when he has them all",
		[four.contains("You carry 4 of 5, and each gives this."), one.contains("You carry 1 of 4."), StatsView.gift_card(stacker, 0).contains("You carry all 5, and each gives this.")],
		[true, true, true])
	var grip_bag := Inventory.new()
	grip_bag.artifacts.held.assign([&"grip", &"net"])
	_check("two artifacts give what only a support rune gave: a throw that comes back and a blast that pulls, each for the skills that use it and each with a picture",
		[grip_bag.artifacts.mods().any(func(mod: StatMod) -> bool: return mod.stat == &"returns"), grip_bag.artifacts.mods().any(func(mod: StatMod) -> bool: return mod.stat == &"pull"),
			Artifacts.fits(&"grip", [&"mjolnir"] as Array[StringName]), Artifacts.fits(&"grip", [&"jotunn"] as Array[StringName]),
			Artifacts.fits(&"net", [&"jotunn"] as Array[StringName]), Artifacts.fits(&"net", [&"mjolnir"] as Array[StringName]),
			RuneArt.PICTURES.has(&"relic_grip"), RuneArt.PICTURES.has(&"relic_net"), RuneArt.PICTURES[&"relic_grip"] != RuneArt.PICTURES[&"relic_tyr_hand"]],
		[true, true, true, false, true, false, true, true, true])
	var scorch := Scorch.create(Vector2(10, 20), 12.0)
	_check("a burnt body's mark lies on the floor under what stands there, dark at first and gone when its time is up",
		[scorch.position, scorch.z_index < 0, Scorch.strength(0.0), Scorch.strength(Scorch.LIFE - Scorch.FADE / 2.0), Scorch.strength(Scorch.LIFE)],
		[Vector2(10, 20), true, 1.0, 0.5, 0.0])
	var many: Array[Scorch] = []
	for mark_try: int in Scorch.MOST + 5:
		many.append(Scorch.create(Vector2.ZERO, 12.0))
	_check("only so many marks lie at once: past that the oldest goes", [Scorch.lying(), many[0].is_queued_for_deletion() or scorch.is_queued_for_deletion(), many.back().is_queued_for_deletion()], [Scorch.MOST, true, false])
	(many.pop_back() as Scorch).free()
	var after_gone := Scorch.create(Vector2.ZERO, 12.0)
	_check("a mark that is already gone, with its stage or its time, is no trouble to the next", [Scorch.lying(), is_instance_valid(after_gone)], [Scorch.MOST, true])
	after_gone.free()
	for mark: Scorch in many:
		mark.free()
	scorch.free()
	var win_view := FallView.new()
	win_view._relics = "Artifacts lost: something from an earlier fall"
	win_view.show_win(Inventory.new(), false, false, [] as Array[int], {} as Dictionary[int, int], 3, [&"horn", &"mead"] as Array[StringName])
	var win_named := win_view._relics
	win_view.show_win(Inventory.new(), false, false)
	_check("a won hunt names the artifacts he carried, and none when he had none, whatever an earlier fall said",
		[win_named, win_view._relics], ["Artifacts carried: Gjallarhorn, Kvasir's Mead", ""])
	var many_names: PackedStringArray = ["a", "b", "c", "d", "e", "f", "g", "h", "i"]
	_check("a long list on the ending screen names six and counts the rest, a short one names all, none says nothing",
		[FallView.listed("Lost", many_names), FallView.listed("Lost", many_names.slice(0, 6)), FallView.listed("Lost", PackedStringArray())],
		["Lost: a, b, c, d, e, f, +3 more", "Lost: a, b, c, d, e, f", ""])
	_check("the ember's words speak of the graded bracer he wears, not of magic or rare ones",
		[Orb.TEXTS[Orb.Kind.EMBER].contains("grade"), Orb.TEXTS[Orb.Kind.EMBER].contains("magic"), Orb.TEXTS[Orb.Kind.EMBER].contains("rare")], [true, false, false])
	var body_bag := Inventory.new()
	var body_before := [body_bag.stat(&"max_health", 100.0), body_bag.stat(&"move_speed", 1.0), body_bag.stat(&"life_on_kill", 0.0), body_bag.stat(&"dodges", 2.0), body_bag.stat(&"dodge_recharge", 1.0), body_bag.stat(&"damage_taken", 1.0)]
	for body_id: StringName in [&"hide", &"wing", &"collar", &"boot"]:
		body_bag.artifacts.take(body_id)
	_check("four more artifacts with a price, of the hunter himself: health for speed, speed for health, health from kills for harder blows, dodges that come back slower",
		[is_equal_approx(body_bag.stat(&"max_health", 100.0), body_before[0] + 30.0), is_equal_approx(body_bag.stat(&"move_speed", 1.0), body_before[1] * 1.07),
			is_equal_approx(body_bag.stat(&"life_on_kill", 0.0), body_before[2] + 3.0), is_equal_approx(body_bag.stat(&"dodges", 2.0), body_before[3] + 2.0),
			is_equal_approx(body_bag.stat(&"dodge_recharge", 1.0), body_before[4] * 0.6), is_equal_approx(body_bag.stat(&"damage_taken", 1.0), body_before[5] * 1.08),
			[&"hide", &"wing", &"collar", &"boot"].all(func(id: StringName) -> bool: return Artifacts.has_price(id) and RuneArt.PICTURES.has(StringName("relic_" + id)) and Artifacts.fits(id, [&"surtr"] as Array[StringName]))],
		[true, true, true, true, true, true, true])
	var bolt := RuneLibrary.find(&"storm")
	var hammer := RuneLibrary.find(&"mjolnir")
	var slam := RuneLibrary.find(&"jotunn")
	var jumpers: Array[Rune] = []
	for jump_id: StringName in [&"skein", &"ire", &"errand"]:
		jumpers.append(RuneLibrary.find(jump_id))
	var with_errand: SkillSpec = _bracer(ALL, [&"storm", &"errand"]).resolve()[0]
	var bare_bolt: SkillSpec = _bracer(ALL, [&"storm"]).resolve()[0]
	_check("three more supports for skills that jump: they feed the bolt and the hammer and not the slam, each has a picture, and the errand's three jumps come at a price",
		[jumpers.all(func(rune: Rune) -> bool: return rune != null and rune.supports(bolt) and rune.supports(hammer) and not rune.supports(slam) and RuneArt.PICTURES.has(rune.id)),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(bolt)).size(),
			with_errand.chains - bare_bolt.chains, is_equal_approx(with_errand.hit_damage(), bare_bolt.hit_damage() * 0.7)],
		[true, 20, 3, true])
	var ice_spear := RuneLibrary.find(&"hrim")
	var thrown: Array[Rune] = []
	for thrown_id: StringName in [&"ullr", &"barb", &"hail"]:
		thrown.append(RuneLibrary.find(thrown_id))
	var with_hail: SkillSpec = _bracer(ALL, [&"mjolnir", &"hail"]).resolve()[0]
	var bare_hammer: SkillSpec = _bracer(ALL, [&"mjolnir"]).resolve()[0]
	_check("three more supports for what is thrown: they feed the spear and the hammer and not the slam or the bolt, each has a picture, and the hail's three more come at more than half the damage",
		[thrown.all(func(rune: Rune) -> bool: return rune != null and rune.supports(ice_spear) and rune.supports(hammer) and not rune.supports(slam) and not rune.supports(bolt) and RuneArt.PICTURES.has(rune.id)),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(ice_spear)).size(),
			with_hail.projectiles - bare_hammer.projectiles, is_equal_approx(with_hail.hit_damage(), bare_hammer.hit_damage() * 0.4)],
		[true, 22, 3, true])
	var frost_burst := RuneLibrary.find(&"nifl")
	var blasts: Array[Rune] = []
	for blast_id: StringName in [&"quake", &"well", &"gale"]:
		blasts.append(RuneLibrary.find(blast_id))
	var with_gale: SkillSpec = _bracer(ALL, [&"jotunn", &"gale"]).resolve()[0]
	var bare_slam: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	_check("three more supports for blasts: they feed the slam and the frost burst and not the hammer or the bolt, each has a picture, and the gale's width comes at a price",
		[blasts.all(func(rune: Rune) -> bool: return rune != null and rune.supports(slam) and rune.supports(frost_burst) and not rune.supports(hammer) and not rune.supports(bolt) and RuneArt.PICTURES.has(rune.id)),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(slam)).size(),
			is_equal_approx(with_gale.radius, bare_slam.radius * 1.12), is_equal_approx(with_gale.hit_damage(), bare_slam.hit_damage() * 0.9)],
		[true, 24, true, true])
	var claim := RuneLibrary.find(&"claim")
	var claim_bracer := _bracer(ALL, [&"jotunn", &"claim"])
	var with_claim: SkillSpec = claim_bracer.resolve()[0]
	var no_claim: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	_check("Hel's Claim feeds every kind of skill, has a picture, and makes a skill slay what it leaves under 8% health for a tenth less damage, which its card says",
		[claim != null and RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.is_skill()).all(func(rune: Rune) -> bool: return claim.supports(rune)), RuneArt.PICTURES.has(&"claim"),
			is_equal_approx(with_claim.cull, 0.08), is_zero_approx(no_claim.cull), is_equal_approx(with_claim.hit_damage(), no_claim.hit_damage() * 0.9),
			"\n".join(BuildText.skill(claim_bracer.sockets[0], 0, claim_bracer)).contains("Slays enemies left under 8% health")],
		[true, true, true, true, true, true])
	var lance := RuneLibrary.find(&"lance")
	var lance_plain: SkillSpec = _bracer(ALL, [&"lance"]).resolve()[0]
	var lance_fang: SkillSpec = _bracer(ALL, [&"lance", &"fang"]).resolve()[0]
	var lance_leap: SkillSpec = _bracer(ALL, [&"lance", &"leap"]).resolve()[0]
	_check("Gungnir's Flight is a seventh skill: a physical spear that passes through 3 with no support and more with one, does not leap, costs what a skill costs, and has a picture",
		[lance != null and lance.is_skill(), lance.shape, lance.element, Hammer.is_spear(lance), lance_plain.pierces, lance_fang.pierces, lance_leap.chains, lance_leap.ignored.size(),
			Inventory.rune_price(lance) == Inventory.rune_price(RuneLibrary.find(&"hrim")), RuneArt.PICTURES.has(&"lance"), RuneLibrary.STARTING.has(&"lance"),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.is_skill()).size(), RuneLibrary.find(&"hrim").pierces],
		[true, Rune.Shape.PROJECTILE, &"physical", true, 3, 5, 0, 1, true, true, false, 7, 0])
	var lance_gifts := Blessings.new()
	lance_gifts.taken = [49, 50] as Array[int]
	var lance_tags: Array[StringName] = lance.tags
	var ice_tags: Array[StringName] = RuneLibrary.find(&"hrim").tags
	_check("Gungnir's Flight has two gifts of its own, held once each: it is ready 35% faster and throws one more spear, and neither touches the ice spear",
		[Blessings.rune_of(49), Blessings.rune_of(50), int(Blessings.ALL[49][5]), int(Blessings.ALL[50][5]), BlessingView.picture_of(49),
			is_equal_approx(StatMod.total(1.0, &"speed", lance_gifts.mods(), lance_tags), 1.35), is_equal_approx(StatMod.total(1.0, &"projectiles", lance_gifts.mods(), lance_tags), 2.0),
			is_equal_approx(StatMod.total(1.0, &"speed", lance_gifts.mods(), ice_tags), 1.0), is_equal_approx(StatMod.total(1.0, &"projectiles", lance_gifts.mods(), ice_tags), 1.0)],
		[&"lance", &"lance", 1, 1, &"lance", true, true, true, true])
	var sided := Growth.new()
	sided.hunt = 5
	sided.main = &"mjolnir"
	var side_first := sided.offer()
	var side_one: int = side_first[2]
	sided.waiting = 20
	sided.take(side_one)
	var side_second_words := sided.words(side_one)
	for again: int in Growth.SIDE_MOST - 1:
		sided.take(side_one)
	var side_full := sided.taken.size()
	sided.take(side_one)
	var side_other: int = sided.side_offers()[0]
	sided.take(side_other)
	var side_twin := Growth.new()
	side_twin.unpack(sided.pack())
	var sided_none := Growth.new()
	sided_none.waiting = 1
	sided_none.take(Growth.SIDE_BASE + 99)
	_check("the first level offers a side weapon as its last card, never his main rune; it rises to level %d and no further, he holds %d at most, and a saved hunt keeps them" % [Growth.SIDE_MOST, Growth.SIDE_CAP],
		[side_first.size(), side_first[0] < Growth.RISES.size(), side_first[1] < Growth.RISES.size(), Growth.is_side(side_one), Growth.side_rune(side_one).id != &"mjolnir",
			not sided.side_offers().has(Growth.SIDE_BASE), sided.held(side_one), sided.taken.size() == side_full + 1, sided.sides(), sided.side_offers(), sided.taken.size(),
			side_twin.sides() == sided.sides() and side_twin.held(side_one) == Growth.SIDE_MOST, sided_none.taken.size(), sided.mods().size(),
			side_second_words.contains("35%") and side_second_words.contains("25%")],
		[3, true, true, true, true, true, Growth.SIDE_MOST, true, [side_one, side_other] as Array[int], (range(Growth.SIDE_BASE, Growth.SIDE_BASE + Growth.SIDE.size()).filter(func(rise: int) -> bool: return rise != Growth.SIDE_BASE and rise != side_one)) as Array[int], Growth.SIDE_MOST + 1,
			true, 0, 0, true])
	var side_bag := Inventory.new()
	side_bag.growth.waiting = 10
	side_bag.growth.take(Growth.SIDE_BASE + 1)
	var side_weak: float = side_bag.side_specs()[0].hit_damage()
	var side_cool: float = side_bag.side_specs()[0].cooldown
	for again: int in Growth.SIDE_MOST - 1:
		side_bag.growth.take(Growth.SIDE_BASE + 1)
	side_bag.growth.take(Growth.SIDE_BASE)
	_check("a side weapon fires alone with no support, at a quarter of its power and at 65% at its highest level, as often as ever; one that is his main rune stays silent",
		[side_bag.side_specs().size(), side_bag.side_specs()[0].rune.id, side_bag.side_specs()[0].supports.size(), is_equal_approx(side_bag.side_specs()[0].hit_damage(), side_weak * Growth.side_power(Growth.SIDE_MOST) / Growth.side_power(1)),
			is_equal_approx(side_bag.side_specs()[0].cooldown, side_cool), is_equal_approx(Growth.side_power(1), 0.25), is_equal_approx(Growth.side_power(Growth.SIDE_MOST), 0.65),
			side_bag.bracer.main_rune().id, side_bag.growth.sides().size()],
		[1, &"jotunn", 0, true, true, true, true, &"mjolnir", 2])
	var tiers_seen := [0, 0, 0, 0]
	var lucky_seen := [0, 0, 0, 0]
	var tier_same := true
	for hunt_seed: int in 400:
		for lucky: bool in [false, true]:
			var roller := Growth.new()
			roller.hunt = hunt_seed
			roller.taken.append(0)
			roller.luck = 2.0 if lucky else 1.0
			var rolled := roller.offer()
			tier_same = tier_same and rolled == roller.offer()
			for card: int in rolled:
				if not Growth.is_side(card):
					(lucky_seen if lucky else tiers_seen)[Growth.tier(card)] += 1
	var rare_bag := Growth.new()
	rare_bag.waiting = 4
	rare_bag.take(0)
	rare_bag.take(2000)
	rare_bag.take(3001)
	rare_bag.take(4000 + 0)
	var rare_twin := Growth.new()
	rare_twin.unpack(rare_bag.pack())
	var rare_damage := 0.0
	for mod: StatMod in rare_bag.mods():
		if mod.stat == Growth.RISES[0][2]:
			rare_damage = mod.value
	_check("a rise is offered common most often, rarer ones less and less, and luck brings more of them; the same hunt rolls the same: %s, lucky %s" % [tiers_seen, lucky_seen],
		[tiers_seen[0] > tiers_seen[1], tiers_seen[1] > tiers_seen[2], tiers_seen[2] > tiers_seen[3], tiers_seen[3] > 0, lucky_seen[0] < tiers_seen[0], lucky_seen[3] > tiers_seen[3], tier_same],
		[true, true, true, true, true, true, true])
	_check("a rarer rise is worth more of the same: an epic one twice, a legendary one three times; a saved hunt keeps how rare each was, and a rarity that does not exist is not taken",
		[rare_bag.taken, rare_bag.held(0), is_equal_approx(rare_bag.worth(0), 3.0), is_equal_approx(rare_damage, float(Growth.RISES[0][4]) * 3.0), is_equal_approx(rare_bag.worth(1), 3.0),
			rare_twin.taken == rare_bag.taken, rare_bag.waiting, Growth.title(2000) == Growth.RISES[0][0], rare_bag.words(2000), rare_bag.words(1000), Growth.tier(3001), Growth.kind(3001),
			LevelView.held_text(2000, 2, 3.0), StatMod.scaled("Skills are 3% faster", 1.5)],
		[[0, 2000, 3001] as Array[int], 2, true, true, true, true, 1, true, StatMod.scaled(Growth.RISES[0][1], 2.0), StatMod.scaled(Growth.RISES[0][1], 1.5), 3, 1,
			"Now %s, with this %s." % [StatMod.times(Growth.RISES[0][1], 3.0), StatMod.times(Growth.RISES[0][1], 5.0)], "Skills are 4.5% faster"])
	var redeal := Growth.new()
	redeal.hunt = 9
	redeal.taken.append(0)
	redeal.waiting = 2
	var dealt_first := redeal.offer()
	var redeal_no_level := Growth.new().reroll()
	var dealt: Array = [dealt_first]
	var redeals := 0
	while redeal.reroll():
		redeals += 1
		dealt.append(redeal.offer())
	var dealt_same: bool = redeal.offer() == dealt[-1]
	var level_before_skip := redeal.level()
	var skip_gift := redeal.skip_xp()
	redeal.take(Growth.SKIP)
	redeal.xp = Growth.need(redeal.level()) - 2
	redeal.take(Growth.SKIP)
	var redeal_twin := Growth.new()
	redeal_twin.unpack(redeal.pack())
	_check("he may have a level's cards dealt anew %d times a hunt and no more, and each deal differs; a skipped level counts as a level, gives no rise and a quarter of the way to the next, never a whole level; a saved hunt keeps both" % Growth.REROLLS,
		[redeals, redeal.rerolls_left(), redeal_no_level, dealt_same, dealt.all(func(one: Array) -> bool: return dealt.count(one) == 1), level_before_skip, redeal.level(), redeal.waiting,
			redeal.mods().size(), skip_gift == roundi(Growth.need(level_before_skip) * 0.25), redeal.xp == Growth.need(redeal.level()) - 1, redeal.sides().size(),
			redeal_twin.rerolled, redeal_twin.taken == redeal.taken, redeal_twin.level(), redeal_twin.xp == redeal.xp],
		[Growth.REROLLS, 0, false, true, true, 4, 4, 0, 1, true, true, 0, Growth.REROLLS, true, 4, true])
	var evo_bag := Inventory.new()
	var evo := evo_bag.growth
	evo.main = &"mjolnir"
	evo.waiting = 20
	for again: int in Growth.SIDE_MOST - 1:
		evo.take(Growth.SIDE_BASE + 1)
	evo.take(0)
	var evo_young := evo.ripe()
	evo.take(Growth.SIDE_BASE + 1)
	var evo_words := evo.words(Growth.SIDE_BASE + 2)
	var evo_before: SkillSpec = evo_bag.side_specs()[0]
	var evo_level := evo.level()
	var evo_ripe := evo.ripe()
	var evo_was := evo.evolve()
	var evo_after: SkillSpec = evo_bag.side_specs()[0]
	var evo_twin := Growth.new()
	evo_twin.unpack(evo.pack())
	var evo_lone := Growth.new()
	evo_lone.waiting = 10
	for again: int in Growth.SIDE_MOST:
		evo_lone.take(Growth.SIDE_BASE + 1)
	var evo_fake := Growth.new()
	evo_fake.unpack([0, 0, 1, Growth.SIDE_BASE + 1, -11])
	_check("a side weapon at its highest level evolves at a chest when he holds its rise, and not before or without it: %s becomes %s, hits %d%% as hard and waits less; once only, his level stays, and a saved hunt keeps it" % [Growth.side_rune(Growth.SIDE_BASE + 1).title, evo.side_title(Growth.SIDE_BASE + 1), roundi(Growth.EVOLVED_POWER * 100.0)],
		[evo_young, evo_ripe, evo_was, evo.is_evolved(Growth.SIDE_BASE + 1), evo.side_title(Growth.SIDE_BASE + 1), evo.ripe(), evo.evolve(), evo.level() == evo_level,
			is_equal_approx(evo_after.hit_damage(), evo_before.hit_damage() * Growth.EVOLVED_POWER / Growth.side_power(Growth.SIDE_MOST)), is_equal_approx(evo_after.cooldown, evo_before.cooldown * Growth.EVOLVED_WAIT),
			evo_twin.evolved, evo_twin.taken == evo.taken, evo_lone.ripe(), evo_fake.evolved.size(), Growth.evolves_with(Growth.SIDE_BASE + 1), evo_words.contains("Evolves with %s." % Growth.RISES[7][0]),
			Growth.EVOLVED.size() == Growth.SIDE.size()],
		[-1, Growth.SIDE_BASE + 1, Growth.SIDE_BASE + 1, true, "Ymir's Fist", -1, -1, true, true, true, [1] as Array[int], true, -1, 0, 0, true, true])
	var ways: Array = []
	for place: int in Growth.SIDE.size():
		var way_bag := Inventory.new()
		way_bag.bracer.sockets[0] = RuneLibrary.find(&"mjolnir" if place != 0 else &"jotunn")
		for again: int in Growth.SIDE_MOST:
			way_bag.growth.taken.append(Growth.SIDE_BASE + place)
		var plain: SkillSpec = way_bag.side_specs()[0]
		way_bag.growth.evolved.append(place)
		var grown: SkillSpec = way_bag.side_specs()[0]
		ways.append([grown.returns and not plain.returns, grown.aftershock > plain.aftershock, grown.pulls and not plain.pulls, grown.chains == plain.chains + 3,
			grown.burning > plain.burning, grown.projectiles == plain.projectiles + 2, grown.cull > plain.cull].find(true) == place and Growth.evolved_words(Growth.SIDE_BASE + place) != "")
	_check("each evolved side weapon does one thing of its own that it did not before: comes back, hits again, pulls, jumps further, burns the ground, throws more, slays the weak",
		[ways], [[true, true, true, true, true, true, true]])
	var rest_first := 0
	var rest_camp := 0
	var rest_between := 0
	var first_differ := true
	for map_seed: int in 200:
		var laid := HuntMap.build(map_seed)
		for door: MapOffer in laid.rows[0]:
			rest_first += 1 if door.reward == MapOffer.Reward.REST else 0
		first_differ = first_differ and laid.rows[0].map(func(door: MapOffer) -> int: return door.reward).all(func(kind: int) -> bool:
			return kind != MapOffer.Reward.NONE and laid.rows[0].filter(func(door: MapOffer) -> bool: return door.reward == kind).size() == 1)
		for door: MapOffer in laid.rows[Run.LENGTH - 2]:
			rest_camp += 1 if door.reward == MapOffer.Reward.REST else 0
		for row: int in range(1, Run.LENGTH - 2):
			for door: MapOffer in laid.rows[row]:
				rest_between += 1 if door.reward == MapOffer.Reward.REST else 0
	_check("no room of the first stage gives rest, for he sets out whole, and its three prizes still differ; every room of the last stage before the end boss gives rest; between them rest stands as it did: %d" % rest_between,
		[rest_first, first_differ, rest_camp, rest_between > 200], [0, true, 200 * HuntMap.COLUMNS, true])
	var end_door: MapOffer = HuntMap.build(3).rows[Run.LENGTH - 1][0]
	var way_door: MapOffer = HuntMap.build(3).rows[3][0]
	_check("the end boss's stage promises no prize, for the hunt ends with him, and its card says so; a stage on the way still names its prize; the legend has a word for every prize",
		[end_door.reward, end_door.ender >= 0, MapTableView._describe(end_door, true).contains("The end of the hunt"), MapTableView._describe(end_door, true).contains("Prize:"),
			MapTableView._describe(way_door, true).contains("Prize:"), MapOffer.REWARD_NAMES.size() == MapOffer.Reward.size(), MapOffer.REWARD_NAMES.slice(1).all(func(word: String) -> bool: return word != "")],
		[MapOffer.Reward.NONE, true, true, false, true, true, true])
	var sites_all := 0
	var sites_wrong := 0
	var sites_rows_two := 0
	var sites_none := 0
	var site_seen: MapOffer = null
	for map_seed: int in 200:
		var laid := HuntMap.build(map_seed)
		for door: MapOffer in HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, 0.0, 0.0, 0.0, 0.0).rows.reduce(func(all: Array, row: Array) -> Array: return all + row, []):
			sites_none += 1 if door.site else 0
		for row: int in laid.rows.size():
			var here: Array = laid.rows[row].filter(func(door: MapOffer) -> bool: return door.site and not door.trove and not door.shop and not door.omen)
			sites_all += here.size()
			sites_rows_two += 1 if here.size() > 1 else 0
			for door: MapOffer in here:
				site_seen = door
				if row + 1 < MapOffer.SITE_FIRST or row + 1 > MapOffer.SITE_LAST or door.smith or door.shrine or door.cairn or door.reward != MapOffer.Reward.NONE or not door.dangers.is_empty() or door.gifts() != 0 or door.rest() != 0.0:
					sites_wrong += 1
	_check("rest sites stand on the hunt's map: rooms with no fight, one a row at most, never on the first two stages nor the last two, never where someone waits; none when their odds are nought: %d on 200 maps" % sites_all,
		[sites_all > 200, sites_wrong, sites_rows_two, sites_none, site_seen.title(), site_seen.color() == MapOffer.SITE_COLOR, MapTableView._describe(site_seen, true).contains("No fight here"), MapTableView._describe(site_seen, true).contains("Prize:")],
		[true, 0, 0, 0, "Rest site", true, true, false])
	var troves := 0
	var troves_wrong := 0
	var trove_rest_same := true
	var trove_seen: MapOffer = null
	for map_seed: int in 200:
		var laid := HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, MapOffer.SITE_ODDS, MapOffer.TROVE_ODDS, 0.0, 0.0)
		var no_troves := HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, MapOffer.SITE_ODDS, 0.0, 0.0, 0.0)
		for row: int in laid.rows.size():
			for column: int in laid.rows[row].size():
				var door: MapOffer = laid.rows[row][column]
				var plain: MapOffer = no_troves.rows[row][column]
				trove_rest_same = trove_rest_same and not plain.trove and (door.trove or (door.site == plain.site and door.reward == plain.reward and door.dangers == plain.dangers))
				if door.trove:
					troves += 1
					trove_seen = door
					if row + 1 < MapOffer.SITE_FIRST or row + 1 > MapOffer.SITE_LAST or door.smith or door.shrine or door.cairn or plain.site or door.gifts() != 0 or not door.dangers.is_empty():
						troves_wrong += 1
	_check("treasure rooms stand on the hunt's map as rest sites do, never in a rest site's place nor where someone waits, and every other room stays what it was: %d on 200 maps" % troves,
		[troves > 100, troves_wrong, trove_rest_same, trove_seen.title(), trove_seen.color() == MapOffer.TROVE_COLOR, MapTableView._describe(trove_seen, true).contains("one of its three")],
		[true, 0, true, "Treasure room", true, true])
	var shops := 0
	var shops_wrong := 0
	var shop_rest_same := true
	var shop_seen: MapOffer = null
	for map_seed: int in 200:
		var laid := HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, MapOffer.SITE_ODDS, MapOffer.TROVE_ODDS, MapOffer.SHOP_ODDS, 0.0)
		var no_shops := HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, MapOffer.SITE_ODDS, MapOffer.TROVE_ODDS, 0.0, 0.0)
		for row: int in laid.rows.size():
			for column: int in laid.rows[row].size():
				var door: MapOffer = laid.rows[row][column]
				var plain: MapOffer = no_shops.rows[row][column]
				shop_rest_same = shop_rest_same and not plain.shop and (door.shop or (door.site == plain.site and door.trove == plain.trove and door.reward == plain.reward and door.dangers == plain.dangers))
				if door.shop:
					shops += 1
					shop_seen = door
					if row + 1 < MapOffer.SITE_FIRST or row + 1 > MapOffer.SITE_LAST or door.smith or door.shrine or door.cairn or plain.site or door.trove or door.gifts() != 0 or not door.dangers.is_empty():
						shops_wrong += 1
	var purse := Inventory.new()
	purse.gold = 50
	_check("merchants stand on the hunt's map as the other rooms without a fight do, never in the place of one nor where someone waits, and every other room stays what it was; gold is spent only when he has it: %d on 200 maps" % shops,
		[shops > 100, shops_wrong, shop_rest_same, shop_seen.title(), shop_seen.color() == MapOffer.SHOP_COLOR, MapTableView._describe(shop_seen, true).contains("laid out his wares"),
			purse.spend_gold(60), purse.gold, purse.spend_gold(50), purse.gold],
		[true, 0, true, "Merchant", true, true, false, 50, true, 0])
	var log_path := "user://test_runs_%d.jsonl" % OS.get_process_id()
	DirAccess.remove_absolute(log_path)
	var tries: Array[Dictionary] = []
	for i: int in 6:
		tries.append({"kind": "stage", "stage": 1, "outcome": "cleared", "boss_fell": true, "boss_seconds": 50.0 + i, "lowest": 0.8, "hits": 2})
		tries.append({"kind": "stage", "stage": 2, "outcome": "died" if i < 4 else "cleared", "boss_fell": i >= 4, "boss_seconds": 80.0, "lowest": 0.0 if i < 4 else 0.2, "hits": 9, "killer": "Garm" if i < 3 else "Draugr"})
	tries.append({"kind": "stage", "stage": 3, "outcome": "quit", "boss_fell": false, "lowest": 0.5, "hits": 4})
	tries.append({"kind": "hunt", "stage": 2, "outcome": "died"})
	for row: Dictionary in tries:
		RunLog.append(log_path, row)
	var read_back := RunLog.read(log_path)
	var told := RunLog.stages(read_back)
	for i: int in 40:
		RunLog.append(log_path, {"kind": "room", "stage": i}, 600)
	var kept := RunLog.read(log_path)
	DirAccess.remove_absolute(log_path)
	_check("the log of his hunts is read back as it was written, drops its older half when it grows too long, and says of each stage how it went",
		[read_back.size(), RunLog.beside(""), RunLog.beside("user://save.json"), RunLog.append("", {}), told.size(),
			told[0]["verdict"], told[0]["cleared"], roundi(told[0]["boss_seconds"] * 10.0), told[1]["verdict"], told[1]["died"], told[1]["killer"], told[2]["verdict"], told[2]["quit"],
			kept.size() < 30, int(kept[-1]["stage"]), RunLog.table(read_back).contains("hard"), RunLog.median([3.0, 1.0, 2.0] as Array[float])],
		[14, "", "user://save_runs.jsonl", false, 3, "easy", 6, 525, "hard", 4, "Garm", "too few", 1, true, 39, true, 2.0])
	var omens := 0
	var omens_wrong := 0
	var omen_rest_same := true
	var omen_seen: MapOffer = null
	for map_seed: int in 200:
		var laid := HuntMap.build(map_seed)
		var no_omens := HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, MapOffer.SITE_ODDS, MapOffer.TROVE_ODDS, MapOffer.SHOP_ODDS, 0.0)
		for row: int in laid.rows.size():
			var fights: Array = laid.rows[row].filter(func(door: MapOffer) -> bool: return not door.site)
			for column: int in laid.rows[row].size():
				var door: MapOffer = laid.rows[row][column]
				var plain: MapOffer = no_omens.rows[row][column]
				omen_rest_same = omen_rest_same and not plain.omen and (door.omen or (door.site == plain.site and door.trove == plain.trove and door.shop == plain.shop and door.reward == plain.reward and door.dangers == plain.dangers))
				if door.omen:
					omens += 1
					omen_seen = door
					if row + 1 < MapOffer.SITE_FIRST or row + 1 > MapOffer.SITE_LAST or door.smith or door.shrine or door.cairn or plain.site or door.shop or door.trove or door.gifts() != 0 or fights.is_empty():
						omens_wrong += 1
	_check("omens stand on the hunt's map as the other rooms without a fight do, never in the place of one nor where someone waits, only in a row where a fight still waits behind another door, and every other room stays what it was: %d on 200 maps" % omens,
		[omens > 100, omens_wrong, omen_rest_same, omen_seen.title(), omen_seen.color() == MapOffer.OMEN_COLOR, MapTableView._describe(omen_seen, true).contains("each choice a trade")],
		[true, 0, true, "Omen", true, true])
	var elites := 0
	var elites_wrong := 0
	var elite_rest_same := true
	var elite_seen: MapOffer = null
	for map_seed: int in 200:
		var laid := HuntMap.build(map_seed)
		var no_elites := HuntMap.build(map_seed, MapOffer.SMITH_ODDS, MapOffer.SHRINE_ODDS, MapOffer.CAIRN_ODDS, MapOffer.SITE_ODDS, MapOffer.TROVE_ODDS, MapOffer.SHOP_ODDS, MapOffer.OMEN_ODDS, 0.0)
		for row: int in laid.rows.size():
			var here := 0
			for column: int in laid.rows[row].size():
				var door: MapOffer = laid.rows[row][column]
				var plain: MapOffer = no_elites.rows[row][column]
				elite_rest_same = elite_rest_same and not plain.elite and door.site == plain.site and door.reward == plain.reward and door.dangers == plain.dangers and door.smith == plain.smith
				if door.elite:
					elites += 1
					here += 1
					elite_seen = door
					if row + 1 < MapOffer.SITE_FIRST or row + 1 > MapOffer.SITE_LAST or door.smith or door.shrine or door.cairn or door.site or MapTableView.meetings(door) != ([3] as Array[int]):
						elites_wrong += 1
			elites_wrong += int(here > 1)
	var plain_room := MapOffer.new()
	var count_dice := RandomNumberGenerator.new()
	_check("elite hunts stand on the hunt's map on doors with a fight and no one waiting, one a row at most, never on the first two stages nor the last two, and change no other room; their boss gives a choice of artifacts of his own: %d on 200 maps" % elites,
		[elites > 100, elites_wrong, elite_rest_same, elite_seen.elite, plain_room.elite, MapTableView.MEETINGS[3][2]],
		[true, 0, true, true, false, "Elite hunt"])
	var slots := Growth.new()
	slots.hunt = 5
	slots.main = &"mjolnir"
	var most_weapons := 0
	var side_levels := 0
	for step: int in 60:
		slots.waiting = 1
		var slot_cards := slots.offer()
		var pick: int = slot_cards[0]
		for card: int in slot_cards:
			if Growth.is_side(card):
				pick = card
		slots.take(pick)
		side_levels += int(Growth.is_side(pick))
		most_weapons = maxi(most_weapons, slots.sides().size())
	_check("a level of a side weapon takes no place among them: after every level of both, he holds two weapons, and the card says a level as a level",
		[most_weapons, slots.sides().size(), side_levels, slots.side_offers().size(), LevelView.held_text(Growth.SIDE_BASE, 2)],
		[Growth.SIDE_CAP, Growth.SIDE_CAP, Growth.SIDE_CAP * Growth.SIDE_MOST, 0, "Now level 2, with this level 3. Highest: 5."])
	var no_steps: Array[int] = []
	var two_steps: Array[int] = [1, 2]
	_check("the map marks where he stands: nowhere before his first step, then the last stage of his road", [MapTableView.here(no_steps), MapTableView.here(two_steps)], [Vector2i(-1, -1), Vector2i(1, 2)])
	# Hunts as the log holds them: [outcome, stage, seconds of fighting, seconds since the last one ended].
	var keen: Array[Dictionary] = []
	var sour: Array[Dictionary] = []
	var smooth: Array[Dictionary] = []
	var clock := 1000.0
	for n: int in 8:
		clock += 300.0 + 60.0
		keen.append({"kind": "hunt", "outcome": "died", "stage": 2 + n, "seconds": 300.0, "at": clock})
		sour.append({"kind": "hunt", "outcome": "abandoned" if n % 2 == 0 else "died", "stage": 1, "seconds": 300.0, "at": clock + n * 5000.0})
		smooth.append({"kind": "hunt", "outcome": "won" if n < 6 else "died", "stage": 10, "seconds": 300.0, "at": clock})
	var keen_mood := RunLog.mood(keen)
	_check("the log says how he took his hunts: engaged when he goes again at once after a fall and gets further, frustrated when he gives them up, breezing when he mostly wins, nothing on too few",
		[keen_mood["says"], keen_mood["again"], keen_mood["falls_followed"], is_equal_approx(keen_mood["pause"], 60.0), keen_mood["reached_lately"] > keen_mood["reached_before"], keen_mood["early"],
			RunLog.mood(sour)["says"], RunLog.mood(sour)["abandoned"], RunLog.mood(smooth)["says"], RunLog.mood(keen.slice(0, 3))["says"], RunLog.table(keen).contains("He seems: engaged.")],
		["engaged", 7, 7, true, true, 1, "frustrated", 4, "breezing", "too few", true])
	var chooser := Inventory.new()
	var before_known := RuneLibrary.known
	var before_main := RuneLibrary.main
	chooser.known.append(&"storm")
	chooser.known.append(&"leap")
	var refused := [chooser.choose_main(&"nifl"), chooser.choose_main(&"haste"), chooser.main_rune]
	var took := chooser.choose_main(&"jotunn")
	RuneLibrary.known = chooser.known
	var slam_pool := RuneLibrary.pool().map(func(rune: Rune) -> StringName: return rune.id)
	var next_hunt := chooser.after_run()
	chooser.choose_main(&"storm")
	var bolt_pool := RuneLibrary.pool().map(func(rune: Rune) -> StringName: return rune.id)
	var main_path := "user://main_rune_test.json"
	SaveFile.write(main_path, chooser, 1)
	var reader := Inventory.new()
	SaveFile.read(main_path, reader)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main_path))
	RuneLibrary.known = before_known
	RuneLibrary.main = before_main
	_check("he chooses his main rune among the skill runes he knows; the bracer of the next hunt holds it, a hunt turns up only it and the known supports that feed it, and the choice is saved",
		[refused, took, chooser.bracer.main_rune().id, next_hunt.main_rune, next_hunt.bracer.main_rune().id, slam_pool, bolt_pool, reader.main_rune,
			RuneLibrary.known_skills(chooser.known).map(func(rune: Rune) -> StringName: return rune.id)],
		[[false, false, &"mjolnir"], true, &"storm", &"jotunn", &"jotunn", [&"jotunn", &"reach", &"haste", &"ember", &"weight"], [&"storm", &"leap", &"haste", &"ember", &"weight"], &"storm",
			[&"mjolnir", &"jotunn", &"storm"]])
	var claw_bag := Artifacts.new()
	claw_bag.take(&"claw")
	claw_bag.take(&"bargain")
	var claw_mods := claw_bag.mods()
	_check("two more artifacts with a price: a wider leap that hits softer, and worthier shards that leave him open; a leap is no use to a blast",
		[claw_mods.size(), Artifacts.touches(&"claw", &"chains"), Artifacts.touches(&"claw", &"damage"), Artifacts.touches(&"bargain", &"shard_worth"), Artifacts.touches(&"bargain", &"damage_taken"),
			Artifacts.fits(&"claw", [&"mjolnir"] as Array[StringName]), Artifacts.fits(&"claw", [&"surtr"] as Array[StringName]), Artifacts.fits(&"bargain", [&"surtr"] as Array[StringName]),
			RuneArt.PICTURES.has(&"relic_claw"), RuneArt.PICTURES.has(&"relic_bargain")],
		[4, true, true, true, true, true, false, true, true, true])
	_check("the rune stone stands in one column while the rows fit, in two when one would scroll, and past what two hold the list scrolls and says so",
		[RuneStoneView.columns(4), RuneStoneView.columns(16), RuneStoneView.columns(24), RuneStoneView.columns(RuneLibrary.all().size()),
			RuneStoneView.more_words(0.0, 40.0) == "More runes below"],
		[1, 1, 2, 2, true])
	_check("the stop before a stage says which stage it is and the numbers he weighs his orbs by, and why to use them now",
		[BracerScreen.ready_words(4), BracerScreen.READY_HINT.contains("orbs"),
			BracerScreen.ready_rows(86.6, 112.0, 0.85, 0.2, 263.0, 2, 1.5).map(func(row: PackedStringArray) -> String: return " = ".join(row))],
		["Make ready for stage 4", true,
			["Health = 87 / 112", "Damage you take = 85%", "Critical hits = 20%", "Run speed = 263", "Dodges = 2", "Health a second = 1.5"]])
	_check("gold, souls and renown each have a picture in their own colour, and it stands before the count on the line of the words",
		[RuneArt.PICTURES.has(&"coin") and RuneArt.PICTURES.has(&"soul") and RuneArt.PICTURES.has(&"renown"),
			RuneArt.RESOURCE_COLORS[&"coin"] == Loot.GOLD_COLOR and RuneArt.RESOURCE_COLORS[&"soul"] == Palette.SOUL and RuneArt.RESOURCE_COLORS[&"renown"] == Palette.RENOWN,
			RuneArt.count_place(Vector2(24, 62), 17), RuneArt.count_room(17)],
		[true, true, Rect2(24, 45, 20, 20), 25.0])
	var hunt_map := HuntMap.build(77)
	var hunt_twin := HuntMap.build(77)
	var hunt_other := HuntMap.build(78)
	var map_sizes: Array = hunt_map.rows.map(func(row: Array) -> int: return row.size())
	var map_sound := true
	var map_crosses := false
	var map_branches := 0
	for row: int in hunt_map.links.size():
		var ways_in := {}
		var before := -1
		for column: int in hunt_map.links[row].size():
			var out: Array = hunt_map.links[row][column]
			map_sound = map_sound and not out.is_empty()
			map_branches += out.size() - 1
			for to: int in out:
				ways_in[to] = true
				map_sound = map_sound and to >= 0 and to < hunt_map.rows[row + 1].size() and absi(to - column) <= 1 or hunt_map.rows[row + 1].size() == 1
				map_crosses = map_crosses or to < before
				before = maxi(before, to)
		map_sound = map_sound and ways_in.size() == hunt_map.rows[row + 1].size()
	var same_map := true
	var differs := false
	for row: int in hunt_map.rows.size():
		for column: int in hunt_map.rows[row].size():
			var map_one: MapOffer = hunt_map.rows[row][column]
			var map_two: MapOffer = hunt_twin.rows[row][column]
			same_map = same_map and map_one.biome == map_two.biome and map_one.dangers == map_two.dangers and map_one.reward == map_two.reward
			differs = differs or map_one.dangers.size() != (hunt_other.rows[row][column] as MapOffer).dangers.size() or map_one.biome != (hunt_other.rows[row][column] as MapOffer).biome
	same_map = same_map and str(hunt_map.links) == str(hunt_twin.links)
	_check("the hunt's map has a row for every stage, three doors a row and the end boss alone at the top",
		[map_sizes.size(), map_sizes.slice(0, Run.LENGTH - 1).all(func(count: int) -> bool: return count == HuntMap.COLUMNS), map_sizes[-1], (hunt_map.rows[-1][0] as MapOffer).ender >= 0],
		[Run.LENGTH, true, 1, true])
	_check("every stage has a road on and a road in, roads lead to neighbours and never cross, and some branch",
		[map_sound, map_crosses, map_branches > 0], [true, false, true])
	_check("the same seed lays out the same hunt, another seed another", [same_map, differs], [true, true])
	var no_path: Array[int] = []
	var one_step: Array[int] = [1]
	var whole_way: Array[int] = []
	whole_way.resize(Run.LENGTH)
	whole_way.fill(0)
	var lost: Array[int] = [9]
	_check("he starts at any door of the first row, then only where a road leads; a path the map does not know leaves the row open; past the top there is nothing",
		[hunt_map.reachable(no_path), hunt_map.reachable(one_step) == hunt_map.links[0][1], hunt_map.reachable(lost), hunt_map.reachable(whole_way),
			hunt_map.offers(one_step).size() == hunt_map.links[0][1].size(), hunt_map.column_of(one_step, hunt_map.rows[1][2]), hunt_map.column_of(one_step, MapOffer.new())],
		[[0, 1, 2], true, [0, 1, 2], [], true, 2, -1])
	var strips_sound := true
	var nodes_sound := true
	for open: int in Realm.COUNT + 1:
		# From the bottom up, each on the one before, and together the whole sheet.
		var foot := MapTableView.CHART.size.y
		for place: int in Realm.COUNT + 1:
			var ground := MapTableView.strip(place, open)
			strips_sound = strips_sound and is_equal_approx(ground.end.y, foot) and ground.size.y >= 60.0
			foot = ground.position.y
		strips_sound = strips_sound and is_zero_approx(foot)
	for stage: int in range(1, Run.LENGTH):
		var ground := MapTableView.strip(Realm.of(stage), Realm.of(stage))
		for column: int in HuntMap.COLUMNS:
			var at := MapTableView.node_at(stage, column, 3)
			# Under the heading of the place, over its foot, clear of the names at the left, with room for who waits there at the right.
			nodes_sound = nodes_sound and at.y - MapTableView.NODE / 2.0 >= ground.position.y + 50.0 and at.y + MapTableView.NODE / 2.0 < ground.end.y - 10.0
			nodes_sound = nodes_sound and at.x - MapTableView.NODE / 2.0 > 110.0 and at.x + MapTableView.NODE / 2.0 + 50.0 < MapTableView.CHART.size.x
			nodes_sound = nodes_sound and (column == 0 or at.x - MapTableView.node_at(stage, column - 1, 3).x > MapTableView.NODE)
		nodes_sound = nodes_sound and (Realm.of(stage) != Realm.of(stage + 1) or MapTableView.node_at(stage, 0, 3).y - MapTableView.node_at(stage + 1, 0, 3).y > MapTableView.NODE)
	_check("whichever place lies open, the four strips fill the map from the bottom up, and every stage stands inside its own", [strips_sound, nodes_sound], [true, true])
	_check("the hunt is three places of three stages, then the way out", [range(1, Run.DEPTHS + 1).map(Realm.of), Realm.first_stage(1), Realm.COUNT * Realm.STAGES + 1, Realm.stages_left(1), Realm.stages_left(Run.LENGTH)],
		[[0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], 4, Run.LENGTH, 9, 0])
	_check("each place is one of its own ground, its name and its prey, and all its doors lead there", [
		range(1, Run.LENGTH).all(func(stage: int) -> bool: return hunt_map.rows[stage - 1].all(func(door: MapOffer) -> bool: return door.biome == Realm.BIOMES[Realm.of(stage)])),
		range(Realm.COUNT).map(Realm.prey), range(Realm.COUNT + 1).map(Realm.title)],
		[true, [2, 1, 0], ["Niflheim's edge", "Muspelheim's edge", "Midgard's barrows", "The way out"]])
	_check("every boss waits as often as before, three times, once in each place", range(Realm.COUNT).all(func(place: int) -> bool:
		var held := Realm.BOSSES.slice(place * Realm.STAGES, (place + 1) * Realm.STAGES)
		held.sort()
		return held == ([0, 1, 2] as Array[int])), true)
	_check("each place has a line of its own, short enough for the map, and no letter the carved script lacks", [Lore.PLACES_SAY.size(),
		Lore.PLACES_SAY.all(func(line: String) -> bool: return TitleCard.width_of(line, TypeScale.SMALL) < 470.0),
		range(Realm.COUNT + 1).all(func(place: int) -> bool: return RuneTitle.missing(Realm.title(place).to_upper()) == "")], [Realm.COUNT + 1, true, true])
	var met_all := HuntMap.build(77, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0)
	var met_none := HuntMap.build(77, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
	var met_rows_right := true
	var met_stages_same := true
	for row: int in met_all.rows.size():
		var smiths := 0
		var shrines := 0
		var cairns := 0
		for column: int in met_all.rows[row].size():
			var met_door: MapOffer = met_all.rows[row][column]
			smiths += int(met_door.smith)
			shrines += int(met_door.shrine)
			cairns += int(met_door.cairn)
			met_rows_right = met_rows_right and MapTableView.meetings(met_door).size() <= 1
			var bare_door: MapOffer = met_none.rows[row][column]
			met_rows_right = met_rows_right and MapTableView.meetings(bare_door).is_empty()
			met_stages_same = met_stages_same and bare_door.biome == met_door.biome and bare_door.dangers == met_door.dangers and bare_door.reward == met_door.reward
		var middle := row >= 1 and row < met_all.rows.size() - 1
		met_rows_right = met_rows_right and [smiths, shrines, cairns] == ([1, 1, 1] if middle else [0, 0, 0])
	_check("the smith, the shrine and the cairn are set on the map when it is drawn: one of each a row at most, each on its own stage, none before the first stage nor on the end boss's, and the stages stay as they were",
		[met_rows_right, met_stages_same, str(met_all.links) == str(met_none.links)], [true, true, true])
	met_none.raise_cairn(4, 3, "Leif")
	var own_cairn: Array = met_none.rows[3].filter(func(door: MapOffer) -> bool: return door.cairn)
	met_all.raise_cairn(4, 3, "Leif")
	var own_among: Array = met_all.rows[3].filter(func(door: MapOffer) -> bool: return door.cairn)
	met_none.raise_cairn(1, 3, "Leif")
	met_none.raise_cairn(Run.LENGTH, 3, "Leif")
	_check("his own cairn stands on a stage of the row where he fell, in place of another's and never with the smith or a shrine, and not on the first or last row",
		[own_cairn.size(), (own_cairn[0] as MapOffer).cairn_gift, (own_cairn[0] as MapOffer).cairn_by, own_among.size(), (own_among[0] as MapOffer).cairn_gift,
			(own_among[0] as MapOffer).smith or (own_among[0] as MapOffer).shrine,
			met_none.rows[0].any(func(door: MapOffer) -> bool: return door.cairn) or met_none.rows[-1].any(func(door: MapOffer) -> bool: return door.cairn)],
		[1, 3, "Leif", 1, 3, false, false])
	_check("a stage that is not his to take says why", [MapTableView.peek_words(2, 4), MapTableView.peek_words(4, 4), MapTableView.peek_words(8, 4)],
		["Behind you", "No road leads here", "Stage 8, ahead"])
	var coin_tag := RuneArt.inline(&"coin", Color(1.0, 0.8, 0.4), 20)
	var coin_path := coin_tag.get_slice("]", 1).get_slice("[", 0)
	var gold_door := MapOffer.new()
	gold_door.reward = MapOffer.Reward.GOLD
	var bare_door := MapOffer.new()
	_check("a door's prize line carries the prize's picture, which rich text finds by its path; a door without a prize has none",
		[coin_tag.begins_with("[img=23x23]"), load(coin_path) == RuneArt.picture(&"coin", Color(1.0, 0.8, 0.4)),
			MapTableView._describe(gold_door).contains(coin_tag + " Prize: "), MapTableView._describe(bare_door).contains("[img")],
		[true, true, true, false])
	var sparked: SkillSpec = _bracer(ALL, [&"jotunn", &"spark"]).resolve()[0]
	var unsparked: SkillSpec = _bracer(ALL, [&"jotunn"]).resolve()[0]
	_check("Magni's Spark adds lightning and a keen edge for a little less damage, and has a picture of its own",
		[sparked.parts.has(&"lightning"), is_equal_approx(sparked.crit_chance, unsparked.crit_chance + 0.05),
			is_equal_approx(sparked.hit_damage(), unsparked.hit_damage() * 0.95 * 1.08), RuneArt.PICTURES.has(&"spark"),
			RuneArt.PICTURES[&"spark"] != RuneArt.PICTURES[&"flash"], RuneLibrary.all().filter(func(rune: Rune) -> bool: return not rune.is_skill()).size()],
		[true, true, true, true, true, 36])
	_check("one more of a thing is told in the singular", [StatMod.make(&"projectiles", StatMod.Kind.FLAT, 1.0).describe(), StatMod.make(&"projectiles", StatMod.Kind.FLAT, 2.0).describe(), StatMod.make(&"chains", StatMod.Kind.FLAT, 1.0).describe()],
		["+1 projectile", "+2 projectiles", "+1 projectile jump"])
	prize_room.reward = MapOffer.Reward.REST
	_check("rest does not lie on the ground", prize_room.reward_loot(1).size(), 0)
	_check("every prize has its words and its color", [MapOffer.REWARDS.size(), MapOffer.REWARD_COLORS.size()], [MapOffer.Reward.size(), MapOffer.Reward.size()])
	var socketed := Inventory.new()
	var sockets_given := 0
	while socketed.grant_socket():
		sockets_given += 1
	_check("sockets are given until the bracer has them all, each linked", [socketed.bracer.socket_count, sockets_given, socketed.bracer.links.size()], [Bracer.MAX_SOCKETS, Bracer.MAX_SOCKETS - 1, Bracer.MAX_SOCKETS - 1])

	var bag := Inventory.new()
	var first := RuneLibrary.find(&"splinter")
	_check("a sleeping bracer has no socket for a support he finds: the rune would open it", [bag.open_socket_for(first), bag.opens_socket(first)], [1, true])
	var opened: Array[int] = []
	var said: Array[bool] = []
	for id: StringName in [&"splinter", &"reach", &"ember", &"weight"]:
		var support := Loot.of_rune(RuneLibrary.find(id))
		said.append(bag.opens_socket(support.rune) and bag.rune_fate(support.rune).begins_with("Opens a new socket"))
		bag.take_rune(support)
		opened.append(bag.bracer.socket_count)
	_check("each support he lacks opens its own socket, linked, and says so before he takes it: up to five",
		[opened, said, bag.bracer.linked_sockets(), bag.bracer.supports().size()], [[2, 3, 4, 5], [true, true, true, true], 5, 4])
	var fifth := RuneLibrary.find(&"haste")
	_check("a fifth support opens nothing: it takes the place of one he has", [bag.opens_socket(fifth), bag.open_socket_for(fifth), bag.swap_choices(fifth).size()], [false, -1, 4])
	bag.destroy_support(2)
	_check("a socket once open stays open: the next support fills it, and opens none", [bag.bracer.socket_count, bag.bracer.first_empty(), bag.opens_socket(fifth), bag.open_socket_for(fifth)], [5, 2, false, 2])
	_check("nor does one he has: it grows", bag.opens_socket(RuneLibrary.find(&"reach")), false)


func _test_armor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var bad := 0
	var keen := Inventory.new()
	keen.artifacts.take(&"tyr_hand")
	keen.boons.ranks[8] = 2
	_check("Tyr's Hand and the well both sharpen his eye", snappedf(keen.stat(&"crit_chance", 0.0), 0.001), 0.14)
	_check("a critical hit lands twice as hard", Player.crit_parts({&"physical": 10.0, &"fire": 2.0}), {&"physical": 20.0, &"fire": 4.0})
	_check("armor in an older save is dropped when it is read, and the save still counts as sound", [SaveFile._unpack_item({"slot": 0, "title": "Grim Gaze", "rarity": 2, "mods": [["find", 1, 0.3, ""]], "locked": true}), SaveFile._is_item({"slot": 2, "title": "x", "grade": 2})], [null, true])
	var bag := Inventory.new()
	var lucky := 0
	var usual := 0
	for i: int in 4000:
		usual += Loot.roll(Loot.Source.DRAUGR, 1, 0.0, [], rng).size()
		lucky += Loot.roll(Loot.Source.DRAUGR, 1, 0.0, [], rng, 2.0).size()
	_check("luck makes draugr drop more", lucky > usual * 1.6, true)


func _test_stash() -> void:
	var bag := Inventory.new()
	var armor := Bracer.new()
	bag.slots[0] = armor
	bag.slots[3] = Bracer.new()
	bag.add_orbs(Orb.Kind.EMBER, 5)
	var path := "user://stash_save_%d.json" % OS.get_process_id()
	_check("a kind of enemy is met once", [bag.meet("Wolves"), bag.meet("Wolves"), bag.met], [true, false, ["Wolves"] as Array[String]])
	SaveFile.write(path, bag, 2)
	var again := Inventory.new()
	_check("his gold and orbs are saved, and gear that lay loose is left behind", [SaveFile.read(path, again)["result"], again.gold, again.find_orb(Orb.Kind.EMBER).count, again.slots.any(func(item: RefCounted) -> bool: return item is Gear or item is Rune), bag.slots[0] is Gear],
		[SaveFile.Result.LOADED, bag.gold, bag.find_orb(Orb.Kind.EMBER).count, false, true])
	_check("and which tips he has seen", again.met, ["Wolves"] as Array[String])
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var refused := 0
	for harm: Array in [["gold", -5], ["gold", "much"], ["gold", 1e300], ["met", null], ["met", [3]]]:
		var bad := good.duplicate(true)
		bad[harm[0]] = harm[1]
		refused += int(not SaveFile._is_valid(bad))
	for odd: Variant in [1, "x", [], null]:
		for index: int in [0, 3]:
			var bad := good.duplicate(true)
			bad["slots"][index]["locked"] = odd
			refused += int(not SaveFile._is_valid(bad))
	_check("a damaged save is refused", refused, 13)
	var with_stash := good.duplicate(true)
	with_stash["stash"] = [good["slots"].duplicate(true)]
	_check("a save from when there was a stash is still sound, and the stash is left behind", SaveFile._is_valid(with_stash), true)
	# As the game wrote them before there were locks and a stash.
	for version: int in [2, 3]:
		var old := good.duplicate(true)
		old["version"] = version
		for item: Variant in old["slots"] + [old["bracer"]]:
			if item != null:
				item.erase("locked")
		for key: String in ["met", "gold"]:
			old.erase(key)
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(old))
		file.close()
		var upgraded := Inventory.new()
		upgraded.gold = 7
		_check("a version %d save loads, without the gear that lay loose" % version, [SaveFile.read(path, upgraded)["result"], upgraded.slots[3], upgraded.bracer != null, upgraded.gold],
			[SaveFile.Result.LOADED, null, true, 0])
	# As the game wrote it before there were tips.
	var before_tips := good.duplicate(true)
	before_tips["version"] = 4
	before_tips.erase("met")
	var tipless := FileAccess.open(path, FileAccess.WRITE)
	tipless.store_string(JSON.stringify(before_tips))
	tipless.close()
	var unmet := Inventory.new()
	unmet.met.append("Wolves")
	_check("a version 4 save has seen no tips yet", [SaveFile.read(path, unmet)["result"], unmet.met.size(), unmet.gold], [SaveFile.Result.LOADED, 0, bag.gold])
	# As the game wrote it when maps had no end.
	var endless := good.duplicate(true)
	endless["version"] = 7
	endless["depth"] = 23
	endless["records"] = {"kills": 5, "streak": 4, "time": 90}
	var endless_file := FileAccess.open(path, FileAccess.WRITE)
	endless_file.store_string(JSON.stringify(endless))
	endless_file.close()
	var deep := Inventory.new()
	_check("a version 7 save becomes a hunt under way, at its last stage at most", [SaveFile.read(path, deep), deep.records, deep.gold], [{"result": SaveFile.Result.LOADED, "depth": Run.LENGTH}, {"kills": 5, "streak": 4, "time": 90, "runs": 0, "wins": 0, "deepest": Run.LENGTH - 1}, bag.gold])
	var hunter := Inventory.new()
	hunter.add_gold(90)
	hunter.bracer.sockets[1] = RuneLibrary.find(&"nifl")
	hunter.add_orbs(Orb.Kind.EMBER, 2)
	hunter.met.append("Wolves")
	hunter.beat(20, 6, 100)
	hunter.deeds.refill(2, RandomNumberGenerator.new())
	hunter.end_run(4, false)
	_check("a fall at stage 4 counts three stages cleared", hunter.records, {"kills": 20, "streak": 6, "time": 100, "runs": 1, "wins": 0, "deepest": 3})
	_check("what he carries is still his until he stands up", [hunter.gold, hunter.owned_runes().size()], [90, 2])
	var risen := hunter.after_run()
	_check("the next hunter has his start and his memory, nothing more", [risen.gold, risen.owned_runes().size(), risen.slots.count(null), risen.bracer.socket_count, risen.met, risen.records["runs"], risen.deeds.active.size()], [0, 1, Inventory.SLOTS, 1, ["Wolves"], 1, 3])
	hunter.new_run()
	_check("nothing survives a hunt", [hunter.gold, hunter.owned_runes().size(), hunter.slots.count(null), hunter.met, hunter.deeds.active.size()], [0, 1, Inventory.SLOTS, ["Wolves"], 3])
	_check("bosses take turns on the way, and the map picks who ends the hunt", [range(1, 7).map(func(stage: int) -> int: return Level.boss_of(stage, 77)), range(4).map(func(end_seed: int) -> int: return Level.boss_of(Run.LENGTH, end_seed)), Level.boss_of(Run.LENGTH, -1)], [[0, 1, 2, 0, 2, 1], [0, 1, 2, 0], 2])
	hunter.end_run(Run.LENGTH, true)
	_check("a won hunt counts its last stage", [hunter.records["runs"], hunter.records["wins"], hunter.records["deepest"]], [2, 1, Run.LENGTH])
	hunter.end_run(Run.DEPTHS, false)
	_check("a fall below the last map is no new hunt and no loss", [hunter.records["runs"], hunter.records["wins"], hunter.records["deepest"]], [2, 1, Run.LENGTH])
	hunter.end_run(Run.DEPTHS, true)
	_check("a win there is remembered as how deep he got", [hunter.records["runs"], hunter.records["wins"], hunter.records["deepest"]], [2, 1, Run.DEPTHS])
	var end_words := FallView.new()
	hunter.souls = 4
	hunter.renown = 9
	end_words.show_win(hunter, false, true)
	_check("a first win says what stirs below, and what he keeps", [end_words._title, end_words._story, end_words._rows.map(func(row: Array) -> Array: return [row[0], row[1]]), end_words._closing],
		["The hunt is won", FallView.STIRS, [["Hunts won", 1], ["Hunts begun", 2], ["Souls kept", 4], ["Renown kept", 9]], FallView.WIN_WORDS])
	end_words.show_win(hunter, false, true, [] as Array[int], {} as Dictionary[int, int], 12)
	_check("a win tells the level the hunt ended on, and says nothing of level 1", end_words._rows.map(func(row: Array) -> Array: return [row[0], row[1]]),
		[["Hunts won", 1], ["Hunts begun", 2], ["Level reached", 12], ["Souls kept", 4], ["Renown kept", 9]])
	_check("the bolt has thunder of its own, and a critical hit a sound", [Player.CAST_SOUNDS[Rune.Shape.BOLT], Sound.EFFECTS.has(&"thunder"), Sound.EFFECTS.has(&"crit"), ResourceLoader.exists("res://assets/audio/sfx/crit.ogg"), ResourceLoader.exists("res://assets/audio/sfx/thunder.ogg")], [&"thunder", true, true, true, true])
	_check("the early stages are as they were, and the late ones harder each time", [Run.late_health(1), Run.late_health(3), Run.late_damage(3), snappedf(Run.late_health(4), 0.01), snappedf(Run.late_health(10), 0.01), snappedf(Run.late_damage(10), 0.01), Run.late_health(11) > Run.late_health(10)], [1.0, 1.0, 1.0, 1.18, 3.19, 1.23, true])
	_check("late draugr run faster each stage", [Run.late_haste(3), snappedf(Run.late_haste(4), 0.001), snappedf(Run.late_haste(10), 0.01)], [1.0, 1.025, 1.19])
	var bolt_rune := RuneLibrary.find(&"storm")
	var most_rows := RuneLibrary.all().size() - RuneLibrary.STARTING.size() + 1
	var tight := RuneStoneView.row_fit(most_rows)
	_check("the rune stone's rows stand closer when there are many, down to the closest they go, after which the list scrolls",
		[RuneStoneView.row_fit(5), most_rows * (tight.x + RuneStoneView.gap_fit(most_rows)) <= RuneStoneView.ROOM or tight.x == 18, tight.y >= 14],
		[Vector2i(46, 26), true, true])
	_check("the rune stone says what stands between him and a rune", [RuneStoneView.price_line(bolt_rune, 8), RuneStoneView.price_line(bolt_rune, 12)], ["4 more renown carves it", "Click to carve it for 12 renown"])
	var curse_bag := Inventory.new()
	curse_bag.renown = 0
	curse_bag.take_trophy(2)
	var curse_plain := [curse_bag.renown, curse_bag.trophy_is_cursed, FallView.trophy_row(curse_bag)[2]]
	curse_bag.take_trophy(2, true)
	var curse_first := [curse_bag.renown, curse_bag.trophy_is_cursed, FallView.trophy_row(curse_bag)[2]]
	curse_bag.take_trophy(2, true)
	curse_bag.take_trophy(0, true)
	_check("an end boss slain behind a cursed door is a second trophy, paid once", [curse_plain, curse_first, curse_bag.renown, curse_bag.cursed_trophies, curse_bag.after_run().cursed_trophies, FallView.trophy_row(curse_bag)[2]],
		[[3, false, " of 3   Garm's first fall: +3 renown"], [8, true, " of 3   Garm slain cursed: +5 renown"], 16, [1, 0, 1], [1, 0, 1], " of 3   Hrodvar's first fall, cursed: +8 renown"])
	_check("a last door says what its trophy still pays", [MapTableView.trophy_words(0, true), MapTableView.trophy_words(2, true), MapTableView.trophy_words(2, true, true), MapTableView.trophy_words(2, false, true), MapTableView.trophy_words(1, false, false)],
		["Never slain: +8 renown", "Never slain cursed: +5 renown", "Slain 2 times, and cursed", "Slain 2 times, and cursed", "Slain once"])
	SaveFile.write("user://curse_test.json", curse_bag, 1)
	var curse_again := Inventory.new()
	SaveFile.read("user://curse_test.json", curse_again)
	DirAccess.remove_absolute("user://curse_test.json")
	_check("cursed trophies are kept in the save", curse_again.cursed_trophies, [1, 0, 1])
	# A wall's corner pokes a fifth of a cell into the line between them: an arrow or a hammer would stop there.
	var corner_map := DungeonMap.new(11)
	corner_map._floor.fill(0)
	for corner_cell: Vector2i in [Vector2i(61, 53), Vector2i(61, 52), Vector2i(61, 51), Vector2i(62, 51), Vector2i(62, 50), Vector2i(61, 50)]:
		corner_map._floor[corner_cell.y * DungeonMap.SIZE + corner_cell.x] = 1
	var corner_him := DungeonMap.to_ground(Vector2(61.24, 53.24))
	var corner_archer := DungeonMap.to_ground(Vector2(61.79, 50.0))
	_check("no sight past a wall's corner, either way", [corner_map.has_line(corner_him, corner_archer), corner_map.has_line(corner_archer, corner_him)], [false, false])
	_check("sight along an open row, to the cell itself and round a clear corner", [corner_map.has_line(corner_him, DungeonMap.to_ground(Vector2(61.0, 50.2))), corner_map.has_line(corner_him, corner_him),
		corner_map.has_line(DungeonMap.to_ground(Vector2(61.1, 51.0)), corner_archer), corner_map.has_line(corner_him, DungeonMap.to_ground(Vector2(60.0, 53.0)))], [true, true, true, false])
	var sight_rng := RandomNumberGenerator.new()
	sight_rng.seed = 7
	var sight_map := DungeonMap.new(101)
	var sight_wrong := 0
	var sight_clear := 0
	for sight_try: int in 3000:
		var sight_cell := Vector2i(sight_rng.randi_range(0, DungeonMap.SIZE - 1), sight_rng.randi_range(0, DungeonMap.SIZE - 1))
		if not sight_map.is_floor(sight_cell):
			continue
		var sight_from := DungeonMap.to_ground(Vector2(sight_cell) + Vector2(sight_rng.randf_range(-0.4, 0.4), sight_rng.randf_range(-0.4, 0.4)))
		var sight_to := sight_from + Vector2.from_angle(sight_rng.randf() * TAU) * sight_rng.randf_range(60.0, 400.0)
		if not sight_map.has_line(sight_from, sight_to):
			continue
		sight_clear += 1
		var sight_steps := ceili(sight_from.distance_to(sight_to) / 2.0)
		for sight_step: int in range(1, sight_steps + 1):
			if sight_map.is_blocked(sight_from.lerp(sight_to, float(sight_step) / sight_steps)):
				sight_wrong += 1
				break
	_check("whatever is in sight can be hit: no wall lies on a clear line (%d lines)" % sight_clear, [sight_wrong, sight_clear > 300], [0, true])
	var ways_known: Array[String] = []
	for boss_name: String in Level.BOSS_TITLES + Level.END_TITLES + ([Hel.TITLE] as Array[String]):
		ways_known.append(Level.way_of(boss_name))
	_check("every boss has a line on how he fights, the crowned ones a longer one", [ways_known.all(func(way: String) -> bool: return way.length() > 30 and way.length() < 140), ways_known.slice(3, 6).all(func(way: String) -> bool: return way.contains("rages")),
		Level.way_of(Level.END_TITLES[1]).contains("she rages"), Level.way_of("A Wolf"), Level.way_of(Level.END_TITLES[2], true) == Level.BOSS_WAYS[2],
		Level.BOSS_WAYS.all(func(way: String) -> bool: return way.length() <= 90), Level.HEL_WAY.length() <= 90], [true, true, true, "", true, true, true])
	var post_bag := Inventory.new()
	post_bag.take_trophy(0)
	post_bag.take_trophy(2, true)
	_check("the marks of the end bosses tell who was slain, and who behind a cursed door", [PreyMark.state(post_bag, 0), PreyMark.state(post_bag, 1), PreyMark.state(post_bag, 2), PreyMark.state(null, 0)],
		[PreyMark.State.SLAIN, PreyMark.State.NONE, PreyMark.State.CURSED, PreyMark.State.NONE])
	var oath_bag := Inventory.new()
	oath_bag.renown = 0
	oath_bag.swear(0)
	oath_bag.swear(2)
	oath_bag.swear(1)
	oath_bag.swear(1)
	var oath_door := MapOffer.new()
	oath_door.dangers = [MapOffer.Danger.TOUGH] as Array[MapOffer.Danger]
	oath_door.sworn = Oaths.dangers(oath_bag.oaths)
	var oath_sworn: Array[int] = oath_bag.oaths.duplicate()
	oath_bag.keep_oaths()
	var oath_next := oath_bag.after_run()
	_check("oaths lie on every map on top of its own dangers, leave the door's mood alone, pay when the hunt is won, and stand for the next hunt",
		[oath_sworn, is_equal_approx(oath_door.times(MapOffer.Danger.TOUGH, 1.4), 1.96), oath_door.times(MapOffer.Danger.WRATH, 1.6), oath_door.times(MapOffer.Danger.HASTE, 1.2), oath_door.dangers.size(), oath_door.gifts(),
			oath_bag.renown, oath_bag.most_oaths, FallView.oath_row(oath_bag), oath_next.oaths, oath_next.most_oaths, Oaths.line(0, false), Oaths.line(2, true)],
		[[0, 2], true, 1.6, 1.0, 1, 1, 5, 2, ["Oaths kept", 2, " of 5   +5 renown  the most yet", FallView.GOLD], [0, 2], 2, "Iron +2: Draugr +40% health", "Sworn: Wrath  +3 renown"])
	var deal_gifts := Blessings.new()
	deal_gifts.taken = [0, 8] as Array[int]
	var deal_most: int = Blessings.ALL[0][5]
	var deal_full := Blessings.new()
	for deal_i: int in deal_most - 1:
		deal_full.taken.append(0)
	_check("Hel's bargain doubles a plain gift with room for two, never a joined or rune gift", [deal_gifts.can_double(1), deal_gifts.can_double(14), deal_gifts.can_double(20), deal_full.can_double(0), Blessings.BARGAIN_STAGES,
		BlessingView.describe(deal_gifts, 1, true).contains("Hel's bargain: given twice, for 30% of your health")], [true, false, false, false, [5, 8], true])
	var curse_rng := RandomNumberGenerator.new()
	curse_rng.seed = 5
	var curse_even := MapOffer.doors(4, curse_rng)
	var curse_odd := MapOffer.doors(5, curse_rng)
	_check("a cursed door makes blows land 25% harder, and the gods give twice behind it only before every other stage",
		[curse_even[2].is_cursed(), curse_even[2].harm(), curse_even[1].harm(), curse_even[2].gifts(), curse_odd[2].gifts(), curse_even[1].gifts()], [true, 1.25, 1.0, 2, 1, 1])
	var stride_gifts := Blessings.new()
	stride_gifts.taken = [11, 11] as Array[int]
	var stride_rng := RandomNumberGenerator.new()
	var stride_seen := false
	for stride_try: int in 40:
		stride_rng.seed = stride_try
		stride_seen = stride_seen or stride_gifts.offer(stride_rng).has(11)
	_check("the gift of speed is held twice at most, so no hunt is built from it", [int(Blessings.ALL[11][5]), stride_gifts.is_open(11), stride_seen], [2, false, false])
	var anvil := Inventory.new()
	anvil.add_orbs(Orb.Kind.EMBER, 2)
	var anvil_done := anvil.smith_work()
	_check("the smith on the road hands over embers, on top of what he has",
		[anvil_done, anvil.find_orb(Orb.Kind.EMBER).count, anvil.find_orb(Orb.Kind.THREAD)],
		[true, 2 + Inventory.SMITH_EMBERS, null])
	var altar := MapOffer.new()
	var altar_plain := altar.souls()
	altar.shrine = true
	altar.prizes = [MapOffer.Prize.SOULS] as Array[MapOffer.Prize]
	_check("a shrine of Hel adds 2 souls to what the map's boss yields, on top of the door's own", [altar_plain, altar.souls()], [0, MapOffer.EXTRA_SOULS + MapOffer.SHRINE_SOULS])
	_check("the track marks a road by who was met on it, the smith first", [MapTableView.met_colors(0).size(), MapTableView.met_colors(MapOffer.MET_SHRINE), MapTableView.met_colors(MapOffer.MET_SMITH | MapOffer.MET_SHRINE)],
		[0, [MapOffer.SHRINE_COLOR] as Array[Color], [MapOffer.SMITH_COLOR, MapOffer.SHRINE_COLOR] as Array[Color]])
	_check("a new hunt remembers no road of the last", [Inventory.new().road.size()], [0])
	_check("the end screens tell who was met on the way, and nothing when nobody was", [FallView.met_text({} as Dictionary[int, int]), FallView.met_text({2: 1, 4: 2, 5: 3, 7: 1} as Dictionary[int, int])],
		["", "Met on the way: Brokk 3 times, Hel's shrine twice"])
	_check("and a cairn among them, with its own mark on the track", [FallView.met_text({3: 4} as Dictionary[int, int]), MapTableView.met_colors(MapOffer.MET_CAIRN | MapOffer.MET_SMITH)], ["Met on the way: a cairn once", [MapOffer.SMITH_COLOR, MapOffer.CAIRN_COLOR] as Array[Color]])
	var glinting := Label.new()
	var glint_band := Flourish.glint(glinting, Color.GOLD)
	_check("a glint is a band inside what it crosses, starting out of sight left of it and never catching the mouse", [glint_band.get_parent() == glinting, glinting.clip_contents, glint_band.position.x < 0.0, glint_band.mouse_filter], [true, true, true, Control.MOUSE_FILTER_IGNORE])
	glinting.free()
	_check("a sworn oath's card in the stats says what it does and what it pays", [StatsView.oath_card(Oaths.BLOOD).contains("All healing is halved"), StatsView.oath_card(Oaths.BLOOD).contains("+3 renown if the hunt is won.")], [true, true])
	_check("a boss's fight names the sworn oaths in their own order, and says nothing when none stand", [Hud.sworn_line([] as Array[int]), Hud.sworn_line([Oaths.BLOOD, 1] as Array[int])], ["", "Sworn: Haste, Blood"])
	_check("a gift given twice says its doubled sum", [Blessings.twice_text(0), Blessings.twice_text(3), Blessings.twice_text(5), Blessings.twice_text(8), Blessings.twice_text(13), Blessings.twice_text(4)],
		["+50% damage", "+2.4 health a second", "+2 dodges", "Adds 40% of damage as lightning. Lightning shocks.", "Thrown things pass through 2 more enemies", "20% less damage taken"])
	_check("and its card shows the sum in place of the single gift only when it is given twice", [BlessingView.describe(Blessings.new(), 0, true).contains("\n+50% damage\n"), BlessingView.describe(Blessings.new(), 0, true).contains("+25% damage"), BlessingView.describe(Blessings.new(), 0, false, true).contains("\n+50% damage\n"), BlessingView.describe(Blessings.new(), 0).contains("+25% damage"), BlessingView.describe(Blessings.new(), 8, true).contains("Adds 40% of damage as lightning. Lightning shocks.")], [true, false, true, true, true])
	var plaque_bag := Inventory.new()
	plaque_bag.trophies = [0, 1, 3] as Array[int]
	plaque_bag.cursed_trophies = [0, 0, 2] as Array[int]
	_check("a boss's plaque says whose it is and how often he fell", [PreyMark.words(plaque_bag, 0), PreyMark.words(plaque_bag, 1), PreyMark.words(plaque_bag, 2)],
		[["Hrodvar, King Under the Barrow", "Not yet slain"] as Array[String], ["Gullveig, Thrice Burned", "Slain once"] as Array[String], ["Garm, Unchained", "Slain 3 times, 2 of them cursed"] as Array[String]])
	_check("the breath after a blow caps a swarm at 2.5 blows a second and never slows a lone draugr", [Player.HIT_GRACE, Player.HIT_GRACE < Draugr.WINDUP + Draugr.RECOVER], [0.4, true])
	var first_blow_bag := Inventory.new()
	_check("the first rune's hammer fells a plain draugr of the first map in one blow", (first_blow_bag.bracer.resolve()[0] as SkillSpec).hit_damage() >= Draugr.FIRST_HEALTH, true)
	var barrow_bag := Inventory.new()
	barrow_bag.raise_cairn(4, "a Draugr")
	var barrow_none := barrow_bag.grave_stage
	barrow_bag.take_blessing(1)
	barrow_bag.take_blessing(2)
	barrow_bag.raise_cairn(1, "a Wolf")
	var barrow_first := [barrow_bag.grave_stage, barrow_bag.grave_gift, barrow_bag.grave_by]
	barrow_bag.raise_cairn(Run.LENGTH, "Hrodvar")
	var barrow_next := barrow_bag.after_run()
	_check("he who falls with no gift leaves no cairn; else it keeps his last plain gift, on a stage that has doors, and outlives the hunt",
		[barrow_none, barrow_first, barrow_bag.grave_stage, barrow_next.grave_stage, barrow_next.grave_gift, barrow_next.grave_by, barrow_next.blessings.taken.size()],
		[0, [2, 2, "a Wolf"], Run.LENGTH - 1, Run.LENGTH - 1, 2, "Hrodvar", 0])
	var barrow_path := "user://test_barrow.json"
	SaveFile.write(barrow_path, barrow_next, 1)
	var barrow_read := Inventory.new()
	SaveFile.read(barrow_path, barrow_read)
	barrow_next.empty_cairn()
	barrow_next.grave_stage = 40
	barrow_next.grave_gift = 9999
	SaveFile.write(barrow_path, barrow_next, 1)
	var barrow_bad := Inventory.new()
	SaveFile.read(barrow_path, barrow_bad)
	DirAccess.remove_absolute(barrow_path)
	_check("his cairn is saved, and one that makes no sense is read as none", [barrow_read.grave_stage, barrow_read.grave_gift, barrow_read.grave_by, barrow_bad.grave_stage, barrow_bad.grave_gift],
		[Run.LENGTH - 1, 2, "Hrodvar", 0, -1])
	_check("a boss stands twice as long on the first stage, a fifth longer on the last and below it, evenly between", [Boss.sturdy(1), Boss.sturdy(Run.LENGTH), Boss.sturdy(Run.DEPTHS), Boss.sturdy(5) < Boss.sturdy(4)], [2.0, 1.2, 1.2, true])
	var told_bag := Inventory.new()
	var told_none := FallView.cairn_text(told_bag, 4)
	told_bag.take_blessing(1)
	_check("the fall screen says where his cairn will stand and what it keeps, and nothing without a gift or below the hunt",
		[told_none, FallView.cairn_text(told_bag, 4), FallView.cairn_text(told_bag, 1), FallView.cairn_text(told_bag, Run.DEPTHS)],
		["", "Your cairn on stage 4 keeps %s for you" % Blessings.title(1), "Your cairn on stage 2 keeps %s for you" % Blessings.title(1), ""])
	var track_bag := Inventory.new()
	var track_none := MapTableView.cairn_stage(track_bag, 1)
	track_bag.take_blessing(1)
	track_bag.raise_cairn(4, "a Draugr")
	_check("the table's track shows his cairn while it is ahead or at the doors, not once he is past it, and says what it keeps",
		[track_none, MapTableView.cairn_stage(track_bag, 1), MapTableView.cairn_stage(track_bag, 4), MapTableView.cairn_stage(track_bag, 5), MapTableView.cairn_words(track_bag)],
		[0, 4, 4, 0, "Your cairn keeps %s" % Blessings.title(1)])
	_check("three deeds on the map table end above the oaths' row", MapTableView.DEEDS_AT + 2.0 * MapTableView.DEED_HEIGHT + 6.0 < 131.0, true)
	_check("a map won from under 15% health is told as won by a thread, a last stand in its own words, and nothing above it",
		[Player.thread_words(0.16), Player.thread_words(0.15).begins_with("By a thread: you stood at 15% health"), Player.thread_words(0.004).contains("at 1% health"), Player.thread_words(0.0).contains("last stand")],
		["", true, true, true])
	_check("a fall says how close the boss was under a quarter of his health, closer still under a tenth, and nothing above",
		[FallView.near_words("Garm", 0.26), FallView.near_words("Garm", 0.25), FallView.near_words("Garm", 0.101), FallView.near_words("Garm", 0.04), FallView.near_words("Garm", 0.0)],
		["", "So close: Garm had 25% of his health left.", "So close: Garm had 11% of his health left.", "A blow or two more: Garm had 4% of his health left.", ""])
	_check("the end screens remember stages won by a thread, beside who was met or alone, and the track draws no mark for it",
		[FallView.met_text({2: 8} as Dictionary[int, int]), FallView.met_text({2: 9, 3: 8, 5: 2} as Dictionary[int, int]), FallView.met_text({1: 8, 2: 8, 3: 8} as Dictionary[int, int]), MapTableView.met_colors(MapOffer.WON_THREAD).size()],
		["Won by a thread once", "Met on the way: Brokk once, Hel's shrine once   ·   Won by a thread twice", "Won by a thread 3 times", 0])
	var well_prices := Boons.new()
	var all_ranks := func(priced: int) -> int: return range(1, int(Boons.ALL[priced][5]) + 1).reduce(func(sum: int, rank: int) -> int: return sum + int(Boons.ALL[priced][6]) * rank, 0)
	_check("Mending costs what Iron hide and Wrath cost, and Vigor, the weakest of the four, less",
		[well_prices.cost(1), well_prices.cost(2), well_prices.cost(3), well_prices.cost(0), all_ranks.call(1), all_ranks.call(0)], [3, 3, 3, 2, 45, 30])
	var finder := Inventory.new()
	var finds: Array[int] = []
	finder.gift_found.connect(func(gift: int) -> void: finds.append(gift))
	finder.take_blessing(0)
	finder.take_blessing(15)
	finder.new_run()
	finder.take_blessing(15)
	finder.take_blessing(14)
	var grown := Growth.new()
	var grown_levels := [grown.earn(Growth.FIRST - 1), grown.earn(1), grown.level(), grown.waiting, grown.xp]
	var grown_offer := grown.offer()
	var grown_twin := Growth.new()
	grown_twin.hunt = grown.hunt
	grown_twin.waiting = 1
	var grown_same := grown_offer == grown_twin.offer() and grown_offer == grown.offer()
	grown.take(grown_offer[0])
	grown.take(grown_offer[1])
	var grown_two := grown.earn(Growth.need(2) + Growth.need(3) + 5)
	grown.take(0)
	grown.take(0)
	var grown_back := Growth.new()
	grown_back.unpack(grown.pack())
	var grown_bad := Growth.new()
	grown_bad.unpack([5, 1, 7, 99, -1, 2])
	var grown_bag := Inventory.new()
	grown_bag.growth.earn(Growth.FIRST)
	grown_bag.take_rise(0)
	var grown_damage := grown_bag.stat(&"damage", 100.0)
	grown_bag.new_run()
	_check("kills fill a bar, a full bar is a level with one rise to choose from three, a rise is chosen once a level, and a save keeps it all",
		[grown_levels, grown_offer.size(), grown_same, grown_two, grown.level(), grown.xp, grown.taken.size(), grown_back.pack() == grown.pack(), grown_bad.taken, grown_bad.waiting],
		[[0, 1, 2, 1, 0], 3, true, 2, 4, 5, 3, true, [2] as Array[int], 1])
	_check("a rise is small, it is in his stats, and a new hunt has none", [is_equal_approx(grown_damage, 102.0), is_equal_approx(grown_bag.stat(&"damage", 100.0), 100.0), grown_bag.growth.level(),
		Growth.need(1), Growth.need(2)], [true, true, 1, Growth.FIRST, Growth.FIRST + Growth.STEP])
	_check("a joined gift is found once, on the first hunt that holds it, and a new hunt keeps the tally",
		[finds, finder.found, Blessings.found_words(15, 1), Blessings.found_words(19, Blessings.JOINED.size())],
		[[15, 14] as Array[int], [15, 14] as Array[int], "Never held before: Fimbulwinter. 1 of 10 joined gifts found.", "Never held before: Einherjar's Feast. Every joined gift found."])
	var finder_gifts := Blessings.new()
	_check("its card says so until then",
		[BlessingView.describe(finder_gifts, 15, false, false, true).contains("Never held before."), BlessingView.describe(finder_gifts, 15).contains("Never held before.")], [true, false])
	var found_path := "user://found_test.json"
	SaveFile.write(found_path, finder, 1)
	var found_again := Inventory.new()
	SaveFile.read(found_path, found_again)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(found_path))
	_check("and the save keeps it", found_again.found, [15, 14] as Array[int])
	var quiet_road := MapOffer.new()
	var hard_road := MapOffer.new()
	hard_road.dangers = [MapOffer.Danger.TOUGH] as Array[MapOffer.Danger]
	_check("only a road without dangers gives rest", [quiet_road.rest(), hard_road.rest(), MapTableView._describe(quiet_road, true).contains("wounds close by 15%"), MapTableView._describe(quiet_road).contains("Nothing out of the ordinary.")], [0.15, 0.0, true, true])
	_check("a gift the Norns smiled on says so on its card", [BlessingView.describe(Blessings.new(), 1, false, true).contains("The Norns smile: given twice, freely"), Blessings.LUCK_ODDS, Blessings.LUCKY_CARD], [true, 0.125, 1])
	_check("two oaths are no danger of a door, and each oath says what it does", [Oaths.dangers([0, Oaths.FURY, Oaths.BLOOD] as Array[int]), Oaths.renown([Oaths.FURY, Oaths.BLOOD] as Array[int]), Oaths.line(Oaths.FURY, false), Oaths.told(Oaths.BLOOD)],
		[[MapOffer.Danger.TOUGH], 6, "Fury +3: Bosses rage at once", "Oath of Blood. All healing is halved: wounds stay with him. +3 renown if the hunt is won."])
	oath_bag.swear(1)
	_check("a fall names the oaths it broke, in their own order", [Oaths.names(oath_bag.oaths), FallView.broken_row(oath_bag)],
		["Iron, Haste, Wrath", ["Oaths broken", 3, "  Iron, Haste, Wrath: 7 renown lost", FallView.RED]])
	oath_bag.swear(Oaths.FURY)
	_check("past three broken oaths the fall counts them without their names", FallView.broken_row(oath_bag), ["Oaths broken", 4, "  10 renown lost", FallView.RED])
	oath_bag.swear(Oaths.FURY)
	SaveFile.write("user://oath_test.json", oath_bag, 1)
	var oath_again := Inventory.new()
	SaveFile.read("user://oath_test.json", oath_again)
	DirAccess.remove_absolute("user://oath_test.json")
	_check("sworn oaths and the most kept are in the save", [oath_again.oaths, oath_again.most_oaths], [[0, 2, 1], 2])
	var harm_done: Dictionary[String, float] = {"a Draugr": 0.4, "Garm, Hound of Hel": 1.26, "a Draugr Archer": 1.2}
	var harm_none: Dictionary[String, float] = {}
	_check("a fall names who struck last and who hurt him most over the hunt",
		[FallView.slain_words("a Draugr", harm_done), FallView.slain_words("Garm, Hound of Hel", harm_done), FallView.slain_words("a Draugr", harm_none), FallView.slain_words("", harm_none), FallView.slain_words("", harm_done)],
		["Slain by a Draugr   ·   hurt most by Garm: 126% of your health", "Slain by Garm, Hound of Hel, who hurt you most this hunt: 126% of your health", "Slain by a Draugr", "", "Hurt most by Garm: 126% of your health"])
	var way_marks := MapTableView.track(5, false)
	var way_below := MapTableView.track(11, true)
	_check("the way on shows the whole hunt: what is done, where he goes, who waits ahead", [way_marks.size(), way_marks[0], way_marks[4], way_marks[5], way_marks[9], way_below.size(), way_below[9], way_below[10]],
		[10, ["Hrodvar", MapTableView.TRACK_DONE], ["Garm", MapTableView.TRACK_NOW], ["Gullveig", MapTableView.TRACK_AHEAD], ["The last", MapTableView.TRACK_AHEAD], 11, ["The last", MapTableView.TRACK_DONE], ["Helheim", MapTableView.TRACK_NOW]])
	var way_true: Array = range(1, Run.LENGTH).map(func(stage: int) -> bool: return Level.waits(stage, MapOffer.new()).begins_with(MapTableView.track(1, false)[stage - 1][0]))
	_check("and names the boss each door's card names", way_true.all(func(same: bool) -> bool: return same), true)
	var runed := Blessings.new()
	var hammer_only: Array[StringName] = [&"mjolnir"]
	var two_skills: Array[StringName] = [&"mjolnir", &"storm"]
	runed.taken = [0, 3] as Array[int]
	var third_time := [runed.runed_now(hammer_only), runed.runed_now([] as Array[StringName]), runed.runed_now([&"nifl"] as Array[StringName])]
	runed.taken = [0] as Array[int]
	third_time.append(runed.runed_now(hammer_only))
	runed.taken = [0, 20] as Array[int]
	third_time.append_array([runed.runed_now(hammer_only), runed.runed_now(two_skills)])
	_check("every third offering holds a gift for a skill rune he carries and has none for", third_time, [20, -1, 22, -1, 28, 23])
	# He holds all he can of the gifts for skills that jump, so the hammer opens no other gift than its own.
	runed.taken = [0, 3, 34, 34, 35, 35, 0, 0] as Array[int]
	var plain_rng := RandomNumberGenerator.new()
	plain_rng.seed = 77
	var runed_rng := RandomNumberGenerator.new()
	runed_rng.seed = 77
	var plain_three := runed.offer(plain_rng)
	var runed_three := runed.offer(runed_rng, hammer_only)
	_check("a rune gift takes the last place and draws no random number", [runed_three.slice(0, 2) == plain_three.slice(0, 2), runed_three[2], plain_rng.randi() == runed_rng.randi(), plain_three.any(Blessings.is_runed)], [true, 20, true, false])
	runed.taken = [20, 23] as Array[int]
	var runed_mods := runed.mods()
	var hammer_tags: Array[StringName] = RuneLibrary.find(&"mjolnir").tags
	var bolt_tags: Array[StringName] = RuneLibrary.find(&"storm").tags
	var slam_tags: Array[StringName] = RuneLibrary.find(&"jotunn").tags
	_check("a rune gift touches its own skill only", [StatMod.total(10.0, &"damage", runed_mods, hammer_tags), StatMod.total(10.0, &"damage", runed_mods, bolt_tags), StatMod.total(10.0, &"damage", runed_mods, slam_tags),
		StatMod.total(3.0, &"chains", runed_mods, bolt_tags), StatMod.total(0.0, &"chains", runed_mods, hammer_tags)], [15.0, 10.0, 10.0, 6.0, 0.0])
	runed.taken = [28, 29, 30, 31] as Array[int]
	var second_mods := runed.mods()
	var frost_tags: Array[StringName] = RuneLibrary.find(&"nifl").tags
	_check("each skill has a second rune gift, and it too touches its own skill only",
		[StatMod.total(1.0, &"projectiles", second_mods, hammer_tags), StatMod.total(1.0, &"projectiles", second_mods, bolt_tags),
			StatMod.total(1.0, &"speed", second_mods, slam_tags), StatMod.total(1.0, &"speed", second_mods, hammer_tags),
			StatMod.total(10.0, &"damage", second_mods, frost_tags), StatMod.total(10.0, &"damage", second_mods, bolt_tags), StatMod.total(10.0, &"damage", second_mods, hammer_tags),
			[28, 29, 30, 31].map(Blessings.rune_of), [28, 29, 30, 31].all(func(gift: int) -> bool: return int(Blessings.ALL[gift][5]) == 1)],
		[2.0, 1.0, 1.4, 1.0, 15.0, 15.0, 10.0, [&"mjolnir", &"jotunn", &"nifl", &"storm"], true])
	var blast_seen := {false: 0, true: 0}
	for blast_carried: bool in [false, true]:
		var blast_dice := RandomNumberGenerator.new()
		blast_dice.seed = 5
		var blast_gifts := Blessings.new()
		var blast_bracer: Array[StringName] = [&"mjolnir", &"storm"]
		if blast_carried:
			blast_bracer = [&"mjolnir", &"nifl"]
		for blast_try: int in 200:
			for offered: int in blast_gifts.offer(blast_dice, blast_bracer):
				blast_seen[blast_carried] += int(Blessings.BLAST.has(offered))
	var blast_runes: Array[StringName] = []
	for blast_id: StringName in [&"mjolnir", &"jotunn", &"nifl", &"storm", &"surtr", &"hrim"]:
		if RuneLibrary.find(blast_id).tags.has(&"area"):
			blast_runes.append(blast_id)
	var chain_seen := {false: 0, true: 0}
	for chain_carried: bool in [false, true]:
		var chain_dice := RandomNumberGenerator.new()
		chain_dice.seed = 5
		var chain_gifts := Blessings.new()
		var chain_bracer: Array[StringName] = [&"jotunn", &"nifl"]
		if chain_carried:
			chain_bracer = [&"jotunn", &"storm"]
		for chain_try: int in 200:
			for offered: int in chain_gifts.offer(chain_dice, chain_bracer):
				chain_seen[chain_carried] += int(Blessings.CHAIN.has(offered))
	var chain_runes: Array[StringName] = []
	for chain_id: StringName in [&"mjolnir", &"jotunn", &"nifl", &"storm", &"surtr", &"hrim"]:
		if RuneLibrary.find(chain_id).tags.has(&"chain"):
			chain_runes.append(chain_id)
	runed.taken = [34, 34, 35] as Array[int]
	var chain_mods := runed.mods()
	_check("gifts for skills that jump are offered only to one who carries such a skill, and touch those skills only",
		[chain_seen[false], chain_seen[true] > 0, chain_runes == Blessings.CHAIN_RUNES,
			StatMod.total(0.0, &"chains", chain_mods, bolt_tags), StatMod.total(0.0, &"chains", chain_mods, hammer_tags), StatMod.total(0.0, &"chains", chain_mods, slam_tags),
			is_equal_approx(StatMod.total(1.0, &"speed", chain_mods, bolt_tags), 1.15), StatMod.total(1.0, &"speed", chain_mods, frost_tags)],
		[0, true, true, 2.0, 2.0, 0.0, true, 1.0])
	runed.taken = [32, 33, 33] as Array[int]
	var blast_mods := runed.mods()
	_check("gifts for blasts are offered only to one who carries a skill that blasts, and touch those skills only",
		[blast_seen[false], blast_seen[true] > 0, blast_runes == Blessings.BLAST_RUNES,
			StatMod.total(0.0, &"aftershock", blast_mods, frost_tags), StatMod.total(0.0, &"aftershock", blast_mods, hammer_tags),
			is_equal_approx(StatMod.total(0.0, &"burning", blast_mods, slam_tags), 0.6), StatMod.total(0.0, &"burning", blast_mods, bolt_tags)],
		[0, true, true, 0.25, 0.0, true, 0.0])
	_check("a rune gift's card names what it is for", [BlessingView.describe(runed, 21).contains("For a rune on your bracer"), BlessingView.describe(runed, 21).contains("Given once"), StatsView.gift_card(runed, 20).contains("rune on your bracer")], [true, true, true])
	var slayer := Inventory.new()
	slayer.renown = 0
	_check("the first fall of an end boss pays renown, the next does not", [slayer.take_trophy(1), slayer.renown, slayer.take_trophy(1), slayer.renown, slayer.trophies, slayer.take_trophy(-1), slayer.after_run().trophies], [true, 3, false, 3, [0, 2, 0], false, [0, 2, 0]])
	_check("a door says what its end boss is worth", [MapTableView.trophy_words(0), MapTableView.trophy_words(1), MapTableView.trophy_words(4)], ["Never slain: +3 renown", "Slain once", "Slain 4 times"])
	var slayer_row: Array = FallView.trophy_row(slayer)
	slayer.take_trophy(0)
	var slayer_first: Array = FallView.trophy_row(slayer.after_run())
	var slayer_words := FallView.new()
	slayer_words.show_win(slayer, false, false)
	var slayer_below := FallView.new()
	slayer_below.show_win(slayer, true, false)
	_check("the win screen says which end boss fell and how many have", [slayer_row.slice(0, 3), slayer_first.slice(0, 3), slayer_words._rows.back()[0], slayer_below._rows.back()[0]],
		[["End bosses slain", 1, " of 3   Gullveig, 2 times now"], ["End bosses slain", 2, " of 3   Hrodvar's first fall: +3 renown"], "End bosses slain", "Renown kept"])
	slayer.trophies[0] = 0
	SaveFile.write("user://trophy_test.json", slayer, 1)
	var slayer_again := Inventory.new()
	SaveFile.read("user://trophy_test.json", slayer_again)
	DirAccess.remove_absolute("user://trophy_test.json")
	_check("trophies are kept in the save", slayer_again.trophies, [0, 2, 0])
	var last_doors := MapOffer.doors(Run.LENGTH, RandomNumberGenerator.new())
	var enders := last_doors.map(func(door: MapOffer) -> int: return door.ender)
	enders.sort()
	_check("the three last doors lead to three end bosses", enders, [0, 1, 2])
	_check("and say who", last_doors.map(func(door: MapOffer) -> String: return Level.waits(Run.LENGTH, door)), last_doors.map(func(door: MapOffer) -> String: return Level.END_TITLES[door.ender]))
	var early_doors := MapOffer.doors(2, RandomNumberGenerator.new())
	_check("on the way every door leads to the same boss, and none below the last map", [early_doors.map(func(door: MapOffer) -> int: return door.ender), Level.waits(2, early_doors[0]), Level.waits(Run.LENGTH + 1, early_doors[0])], [[-1, -1, -1], "Gullveig, the Bone Seer", ""])
	var paying := MapOffer.new()
	paying.prizes = [MapOffer.Prize.SOULS, MapOffer.Prize.RENOWN] as Array[MapOffer.Prize]
	_check("a door can pay in souls and renown, which a fall does not take", [paying.souls(), paying.renown(), MapOffer.new().souls(), MapOffer.new().renown()], [2, 2, 0, 0])
	var roads := MapOffer.three(RandomNumberGenerator.new())
	_check("only the road with two dangers is watched by the gods twice", roads.map(func(road: MapOffer) -> int: return road.gifts()), [1, 1, 2])
	_check("and its card says so, on the way only", [MapTableView._describe(roads[2], true).contains("The gods give twice"), MapTableView._describe(roads[2]).contains("give twice"), MapTableView._describe(roads[1], true).contains("give twice")], [true, false, false])
	var poor := Inventory.new()
	_check("far from anything, the end says how far", FallView.next_steps(poor), ["6 more renown carves Leaping Bolt.", "2 more souls pay for Vigor, under Upgrades."] as Array[String])
	poor.renown = 6
	poor.souls = 1
	_check("within reach, it says so", FallView.next_steps(poor), ["Your renown can carve Leaping Bolt now, under Runes.", "1 more soul pays for Vigor, under Upgrades."] as Array[String])
	_check("the gifts of a hunt are named once each", [FallView.gifts_text("Gifts lost", [0, 5, 0] as Array[int]), FallView.gifts_text("Gifts lost", [] as Array[int])], ["Gifts lost: Thor's Fury x2, Loki's Step", ""])
	poor.end_run(3, false)
	var first_deep := poor.went_deeper
	poor.end_run(3, false)
	_check("a hunt that clears more stages than any before is a record, once", [first_deep, poor.went_deeper, poor.records["deepest"]], [true, false, 2])
	end_words.show_win(hunter, true, false)
	_check("Hel's fall has an ending of its own", [end_words._title, end_words._story.size(), end_words._color], ["Hel has fallen", 3, FallView.HEL])
	_check("the place below has a name, and is past the last stage", [Run.title(Run.DEPTHS), Run.title(Run.LENGTH), Run.is_depths(Run.LENGTH), Run.is_depths(Run.DEPTHS), Run.is_last(Run.DEPTHS)], ["Helheim", "Stage 10 of 10", false, true, true])
	_check("the hunt has an end", [Run.is_last(Run.LENGTH - 1), Run.is_last(Run.LENGTH), Run.title(3)], [false, true, "Stage 3 of %d" % Run.LENGTH])
	# As the game wrote it before it kept records.
	var before_records := good.duplicate(true)
	before_records["version"] = 6
	before_records.erase("records")
	var recordless := FileAccess.open(path, FileAccess.WRITE)
	recordless.store_string(JSON.stringify(before_records))
	recordless.close()
	var proud := Inventory.new()
	proud.records["kills"] = 99
	_check("a version 6 save has no records yet", [SaveFile.read(path, proud)["result"], proud.records, proud.gold], [SaveFile.Result.LOADED, {"kills": 0, "streak": 0, "time": 0, "runs": 0, "wins": 0, "deepest": int(good["depth"]) - 1}, bag.gold])
	var runner := Inventory.new()
	_check("the first cleared map sets every record and beats none", [runner.beat(30, 8, 200), runner.records], [[], {"kills": 30, "streak": 8, "time": 200, "runs": 0, "wins": 0, "deepest": 0}])
	_check("more kills and a faster clear beat two of them", [runner.beat(41, 8, 150), runner.records], [["kills", "time"], {"kills": 41, "streak": 8, "time": 150, "runs": 0, "wins": 0, "deepest": 0}])
	_check("a worse map beats nothing and loses nothing", [runner.beat(10, 3, 900), runner.records], [[], {"kills": 41, "streak": 8, "time": 150, "runs": 0, "wins": 0, "deepest": 0}])
	SaveFile.write(path, runner, 3)
	var rerun := Inventory.new()
	_check("records are saved", [SaveFile.read(path, rerun)["result"], rerun.records], [SaveFile.Result.LOADED, runner.records])
	_check("deeper bosses leave more souls, the last one a handful more", [Inventory.souls_for(1), Inventory.souls_for(3), Inventory.souls_for(9), Inventory.souls_for(Run.LENGTH)], [1, 2, 4, 4 + Inventory.WIN_SOULS])
	var blessed := Inventory.new()
	var plain_hit: float = blessed.bracer.resolve()[0].parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	_check("without souls the well gives nothing", [blessed.buy_boon(0), blessed.boons.ranks[0], blessed.boons.mods().size()], [false, 0, 0])
	blessed.earn_souls(40)
	_check("a rank is bought with souls, and the next costs as much again", [blessed.boons.cost(0), blessed.buy_boon(0), blessed.souls, blessed.boons.cost(0), blessed.stat(&"max_health", 100.0)], [2, true, 38, 4, 115.0])
	_check("a boon with one rank is full after it", [blessed.buy_boon(7), blessed.boons.cost(7), blessed.buy_boon(7), blessed.souls, blessed.stat(&"dodges", 1.0)], [true, 0, false, 26, 2.0])
	blessed.buy_boon(3)
	var wrath_hit: float = blessed.bracer.resolve()[0].parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	_check("wrath makes his skills hit harder", is_equal_approx(wrath_hit, plain_hit * 1.06), true)
	blessed.buy_boon(5)
	_check("storm adds lightning to them", blessed.bracer.resolve()[0].parts.get(&"lightning", 0.0) > 0.0, true)
	var other_bracer := Bracer.new()
	other_bracer.sockets[0] = RuneLibrary.find(&"jotunn")
	blessed.bracer = other_bracer
	_check("another bracer on his arm has his boons too", blessed.bracer.boons.size(), 4)
	_check("and so has one he only looks at", blessed.preview(Bracer.new()).boons.size(), 4)
	SaveFile.write(path, blessed, 2)
	var reblessed := Inventory.new()
	_check("souls and boons are saved", [SaveFile.read(path, reblessed)["result"], reblessed.souls, reblessed.boons.ranks, reblessed.bracer.boons.size()], [SaveFile.Result.LOADED, blessed.souls, blessed.boons.ranks, 4])
	blessed.gold = 77
	var after_fall := blessed.after_run()
	_check("a fall takes his gold and leaves his souls and boons", [after_fall.gold, after_fall.souls, after_fall.boons.ranks, after_fall.bracer.boons.size()], [0, blessed.souls, blessed.boons.ranks, 4])
	blessed.new_run()
	_check("the bracer of a new hunt has them from the start", [blessed.bracer.boons.size(), blessed.stat(&"max_health", 100.0)], [4, 115.0])
	var soulless := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	soulless["version"] = 8
	soulless.erase("souls")
	soulless.erase("boons")
	var soulless_file := FileAccess.open(path, FileAccess.WRITE)
	soulless_file.store_string(JSON.stringify(soulless))
	soulless_file.close()
	var unblessed := Inventory.new()
	_check("a version 8 save has no souls and no boons yet", [SaveFile.read(path, unblessed)["result"], unblessed.souls, unblessed.boons.mods().size()], [SaveFile.Result.LOADED, 0, 0])
	var carver := Inventory.new()
	_check("he starts knowing two skills and five supports", [carver.known.size(), carver.known.has(&"mjolnir"), carver.known.has(&"jotunn"), carver.known.has(&"nifl")], [7, true, true, false])
	_check("no renown carves nothing", [carver.learn_rune(&"nifl"), carver.known.size()], [false, 7])
	carver.earn_renown(Inventory.SKILL_PRICE + Inventory.SUPPORT_PRICE)
	_check("a skill costs two supports", [carver.learn_rune(&"nifl"), carver.renown, carver.learn_rune(&"oath"), carver.renown, carver.known.size()], [true, Inventory.SUPPORT_PRICE, true, 0, 9])
	carver.earn_renown(50)
	_check("a known rune and an unheard-of one are not carved", [carver.learn_rune(&"nifl"), carver.learn_rune(&"nonsense"), carver.renown], [false, false, 50])
	_check("while nobody says what he knows, every rune can be found", RuneLibrary.pool().size(), RuneLibrary.all().size())
	RuneLibrary.known = carver.known
	RuneLibrary.main = &""
	var found_ids := RuneLibrary.pool().map(func(rune: Rune) -> StringName: return rune.id)
	_check("only known runes can be found", [found_ids.size(), found_ids.has(&"oath"), found_ids.has(&"leap")], [9, true, false])
	var chest_dice := RandomNumberGenerator.new()
	chest_dice.seed = 5
	var dropped_ids := {}
	for roll: int in 300:
		for loot: Loot in Loot.roll(Loot.Source.CHEST, 3, 0.0, [&"mjolnir"], chest_dice):
			if loot.rune != null:
				dropped_ids[loot.rune.id] = true
	_check("and chests hold no others", dropped_ids.keys().all(func(id: StringName) -> bool: return carver.known.has(id)) and dropped_ids.size() > 3, true)
	var lone_skill: Array[StringName] = [&"mjolnir", &"splinter"]
	RuneLibrary.known = lone_skill
	_check("a chest opens even when he knows one skill only", Loot.roll(Loot.Source.CHEST, 1, 0.0, [&"mjolnir"], chest_dice).size() > 0, true)
	RuneLibrary.known = []
	SaveFile.write(path, carver, 2)
	var recarved := Inventory.new()
	var same_list := recarved.known
	_check("renown and known runes are saved, into the list he already had", [SaveFile.read(path, recarved)["result"], recarved.renown, recarved.known, is_same(same_list, recarved.known)], [SaveFile.Result.LOADED, 50, carver.known, true])
	var next_hunter := carver.after_run()
	_check("a fall leaves his renown and what he knows", [next_hunter.renown, is_same(next_hunter.known, carver.known)], [50, true])
	var unknowing := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	unknowing["version"] = 9
	unknowing.erase("renown")
	unknowing.erase("known")
	unknowing["deeds"] = [[0, 40, 3, 0, 54]]
	var unknowing_file := FileAccess.open(path, FileAccess.WRITE)
	unknowing_file.store_string(JSON.stringify(unknowing))
	unknowing_file.close()
	var relearner := Inventory.new()
	_check("a version 9 save starts with the first runes, no renown, and deeds that pay renown", [SaveFile.read(path, relearner)["result"], relearner.renown, relearner.known.size(), relearner.deeds.active[0].renown], [SaveFile.Result.LOADED, 0, 7, 2])
	var ungraded := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	ungraded["version"] = 10
	ungraded["renown"] = 0
	ungraded["known"] = ["mjolnir"]
	ungraded["deeds"] = []
	ungraded["boons"] = [1, 0, 0, 0, 0, 0, 0, 0]
	ungraded["armor"] = [null, {"slot": 1, "title": "Grim Hide", "rarity": 3, "mods": [["max_health", 0, 60.0, ""], ["move_speed", 1, -0.1, ""]], "locked": false}, null]
	var ungraded_file := FileAccess.open(path, FileAccess.WRITE)
	ungraded_file.store_string(JSON.stringify(ungraded))
	ungraded_file.close()
	var regraded := Inventory.new()
	_check("a version 10 save gets a ninth boon, and the armor in it is dropped", [SaveFile.read(path, regraded)["result"], regraded.boons.ranks], [SaveFile.Result.LOADED, [1, 0, 0, 0, 0, 0, 0, 0, 0]])
	var ungifted := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	ungifted["version"] = 11
	ungifted["boons"] = [1, 0, 0, 0, 0, 0, 0, 0, 0]
	ungifted["armor"] = [null, null, null]
	var ungifted_file := FileAccess.open(path, FileAccess.WRITE)
	ungifted_file.store_string(JSON.stringify(ungifted))
	ungifted_file.close()
	var gifted := Inventory.new()
	_check("a version 11 save has no blessings yet", [SaveFile.read(path, gifted)["result"], gifted.blessings.taken], [SaveFile.Result.LOADED, [] as Array[int]])
	gifted.take_blessing(0)
	gifted.take_blessing(0)
	gifted.take_blessing(5)
	_check("blessings stack, and reach his skills and himself", [gifted.stat(&"damage", 100.0), gifted.stat(&"dodges", 1.0), gifted.bracer.skill_mods().size() >= 2], [150.0, 2.0, true])
	var gift_path := "user://test_gifts_%d.json" % OS.get_process_id()
	SaveFile.write(gift_path, gifted, 3)
	var regifted := Inventory.new()
	_check("blessings are saved with the hunt", [SaveFile.read(gift_path, regifted)["result"], regifted.blessings.taken, regifted.stat(&"dodges", 1.0)], [SaveFile.Result.LOADED, [0, 0, 5] as Array[int], 2.0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gift_path))
	_check("a new hunt has none of them", [gifted.after_run().blessings.taken.size(), gifted.after_run().stat(&"dodges", 1.0)], [0, 1.0])
	var gift_rng := RandomNumberGenerator.new()
	gift_rng.seed = 3
	var full_hands := Blessings.new()
	full_hands.taken = [5, 5] as Array[int]
	var all_offers: Array[int] = []
	for i: int in 60:
		var three := full_hands.offer(gift_rng)
		if three.size() != 3 or three[0] == three[1] or three[1] == three[2] or three[0] == three[2]:
			all_offers.append(-1)
		all_offers.append_array(three)
	_check("three different gifts are offered, never one he can hold no more of", [all_offers.has(-1), all_offers.has(5), all_offers.has(0)], [false, false, true])
	_check("no joined gift is offered to one who has not earned it", all_offers.any(func(gift: int) -> bool: return Blessings.is_joined(gift)), false)
	var paired := Blessings.new()
	paired.taken = [0, 8] as Array[int]
	var paired_offer := paired.offer(gift_rng)
	_check("holding both of its gifts, the joined one is offered first, with two others", [paired_offer[0], paired_offer.size(), Blessings.is_joined(paired_offer[1]), Blessings.is_joined(paired_offer[2])], [14, 3, false, false])
	paired.taken.append(14)
	_check("it is given once", [paired.is_open(14), paired.offer(gift_rng).has(14)], [false, false])
	_check("its strength is in his stats", StatMod.total(0.0, &"chains", paired.mods(), [] as Array[StringName]), 2.0)
	var rotten := Blessings.new()
	rotten.taken = [24, 3, 25] as Array[int]
	var rotten_first := rotten.offer(gift_rng)[0]
	rotten.taken.append_array([26, 11])
	_check("Rot with Idunn's Apple opens Corpse-Gnawer, Trail with Sleipnir's Stride opens Sleipnir's Embers, and each adds to what its gift does",
		[rotten_first, rotten.offer(gift_rng)[0], rotten.leads_to(24), is_equal_approx(StatMod.total(0.0, &"explode", rotten.mods(), [] as Array[StringName]), 0.32), rotten.is_open(27)],
		[26, 27, [] as Array[Array], true, true])
	var joined_ok := true
	for joined: int in Blessings.JOINED:
		var both := Blessings.parents(joined)
		joined_ok = joined_ok and both.size() == 2 and both[0] != both[1] and not Blessings.is_joined(both[0]) and not Blessings.is_joined(both[1]) and int(Blessings.ALL[joined][5]) == 1
	_check("a level card says what he has of a rise and what choosing it makes it",
		[LevelView.held_text(1, 0), LevelView.held_text(1, 1), LevelView.held_text(3, 2), LevelView.held_text(5, 1), LevelView.held_text(5, 3), LevelView.held_text(0, 4)],
		["New to this hunt.", "Now +3, with this +6.", "Now 3%, with this 4.5%.", "Now +0.1, with this +0.2.", "Now +0.3, with this +0.4.", "Now +8%, with this +10%."])
	var well_bag := Inventory.new()
	well_bag.boons.ranks[0] = 2
	well_bag.boons.ranks[1] = 5
	well_bag.boons.ranks[6] = 2
	well_bag.boons.ranks[7] = 1
	var well_rows := WellView.new()
	well_rows.inventory = well_bag
	_check("a row of the well says how far a boon is and what he has of it once that is more than one rank",
		[well_rows.gives_text(0), well_rows.gives_text(1), well_rows.gives_text(6), well_rows.gives_text(7), well_rows.gives_text(8)],
		["2 of 5   +15 max health, you have +30", "5 of 5   +0.4 health a second, you have +2",
			"2 of 2   Thrown things pass through 1 more, you have 2", "1 of 1   +1 dodge", "0 of 5   +3% chance of a critical hit"])
	well_bag.souls = 0
	_check("and at its end why he cannot have the next rank: he has it in full, or is short of souls",
		[well_rows.locked_text(1), well_rows.locked_text(0), well_rows.locked_text(8)], ["Full", "%d, need %d more" % [well_bag.boons.cost(0), well_bag.boons.cost(0)], "%d, need %d more" % [well_bag.boons.cost(8), well_bag.boons.cost(8)]])
	well_bag.souls = 100
	_check("with the souls for it, nothing stands in his way", well_rows.locked_text(0), "")
	well_rows.free()
	_check("every place has its dead and its line, and a name gets the right article",
		[Lore.FOLK.size(), Lore.LINES.size(), Biome.Kind.size(), Lore.a("Eldthrall"), Lore.a("Hrimthrall Archer"), Lore.a(Lore.WOLF),
			Lore.LINES.values().all(func(line: Array) -> bool: return line.size() == 2 and not (line[1] as String).contains("Hrodvar"))],
		[3, 3, 3, "an Eldthrall", "a Hrimthrall Archer", "a Fenris Whelp", true])
	var q_key := InputEventKey.new()
	q_key.physical_keycode = KEY_Q
	q_key.pressed = true
	var esc_key := InputEventKey.new()
	esc_key.physical_keycode = KEY_ESCAPE
	esc_key.pressed = true
	var rebind_wheel := InputEventMouseButton.new()
	rebind_wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	rebind_wheel.pressed = true
	var rebind_side := InputEventMouseButton.new()
	rebind_side.button_index = MOUSE_BUTTON_XBUTTON1
	rebind_side.pressed = true
	var shipped_dodge := Keys.code_of(&"dodge")
	var rebind_took := Keys.bind(&"dodge", q_key)
	var rebind_after_swap := [Keys.code_of(&"dodge"), Keys.code_of(&"skill_3"), Keys.chosen().size(), Keys.is_default()]
	var rebind_again := Keys.bind(&"dodge", q_key)
	Keys.bind(&"map", rebind_side)
	var rebind_kept := Keys.chosen()
	var w_key := InputEventKey.new()
	w_key.physical_keycode = KEY_W
	var p_key := InputEventKey.new()
	p_key.physical_keycode = KEY_P
	Keys.reset()
	var walks_shipped := [InputMap.action_has_event(&"ui_up", w_key), InputMap.action_has_event(&"ui_up", p_key)]
	Keys.bind(&"move_up", p_key)
	var walks_own := [InputMap.action_has_event(&"ui_up", w_key), InputMap.action_has_event(&"ui_up", p_key)]
	var enter_key := InputEventKey.new()
	enter_key.physical_keycode = KEY_ENTER
	enter_key.keycode = KEY_ENTER
	Keys.bind(&"move_up", enter_key)
	var walks_enter: bool = InputMap.action_has_event(&"ui_up", enter_key)
	Keys.reset()
	_check("the keys he walks with walk the menus too, a key of his own takes the shipped one's place there, and a menu's own key is not lent",
		[walks_shipped, walks_own, walks_enter, InputMap.action_has_event(&"ui_up", w_key), InputMap.action_has_event(&"ui_up", p_key)], [[true, false], [false, true], false, true, false])
	Keys.reset()
	var rebind_back := [Keys.code_of(&"dodge") == shipped_dodge, Keys.is_default()]
	rebind_kept["no_such_action"] = "k:65"
	rebind_kept["stats"] = "nonsense"
	Keys.apply(rebind_kept)
	var rebind_laid := [Keys.code_of(&"dodge"), Keys.code_of(&"map"), Keys.name_of(&"map"), Keys.name_of(&"map", true), Keys.name_of(&"skill_1", true), Keys.code_of(&"stats") != ""]
	Keys.reset()
	_check("a key of his own: a clash changes places, nothing is left without a key, reset brings the shipped keys rebind_back, the file's choices are rebind_laid over them, Esc and the rebind_wheel are refused",
		[rebind_took, rebind_after_swap, rebind_again, rebind_back, rebind_laid, Keys.usable(q_key), Keys.usable(esc_key), Keys.usable(rebind_wheel), Keys.usable(rebind_side), Keys.is_default()],
		[&"skill_3", ["k:%d" % KEY_Q, shipped_dodge, 2, false], &"", [true, true], ["k:%d" % KEY_Q, "m:%d" % MOUSE_BUTTON_XBUTTON1, "Mouse button 8", "M8", "LMB", true], true, false, false, true, true])
	var arrow := Pointer.image(Pointer.Kind.ARROW)
	var ring := Pointer.image(Pointer.Kind.AIM)
	var arrow_gold := 0
	var ring_gold := 0
	for y: int in Pointer.SIZE:
		for x: int in Pointer.SIZE:
			arrow_gold += int(arrow.get_pixel(x, y).a > 0.9 and arrow.get_pixel(x, y).r > 0.9)
			ring_gold += int(ring.get_pixel(x, y).a > 0.9 and ring.get_pixel(x, y).r > 0.9)
	_check("the game's own pointer: an arrowhead whose tip is the hot spot, an aiming ring with a dot at its middle, both rimmed dark and clear at the far corner",
		[arrow.get_size(), arrow.get_pixelv(Pointer.ARROW_SPOT + Vector2(1, 2)).a > 0.9, arrow.get_pixel(1, 1).r < 0.2 and arrow.get_pixel(1, 1).a > 0.5, arrow.get_pixel(38, 2).a, arrow_gold > 250,
			ring.get_pixelv(Pointer.AIM_SPOT).a > 0.9, ring.get_pixelv(Pointer.AIM_SPOT + Vector2(6, 0)).a, ring.get_pixelv(Pointer.AIM_SPOT + Vector2(Pointer.AIM_RING, 0)).a > 0.9, ring_gold > 120],
		[Vector2i(Pointer.SIZE, Pointer.SIZE), true, true, 0.0, true, true, 0.0, true, true])
	var why_view := BlessingView.new()
	why_view.inventory = Inventory.new()
	var why_three: Array[int] = [0, 2, 5]
	var why_lines: Array[String] = []
	why_view.set_offers(why_three)
	why_lines.append(why_view.line)
	why_view.set_offers(why_three, false, 2)
	why_lines.append(why_view.line)
	why_view.inventory.blessings.taken.append(0)
	why_view.set_offers(why_three)
	why_lines.append(why_view.line)
	why_view.free()
	_check("the first gift of a hunt says why the gods give, Hel's bargain says why she does, and later gifts say neither",
		[why_lines[0].begins_with(Lore.WHY_GODS), why_lines[1].begins_with(Lore.WHY_HEL), why_lines[2], Lore.WHY_GODS.contains("Hrodvar") or Lore.WHY_HEL.contains("Hrodvar")],
		[true, true, "Choose one. It is yours until the hunt ends.", false])
	var named := {}
	var named_twice: Array[String] = []
	var named_all: Array = Blessings.ALL.map(func(row: Array) -> String: return row[0]) + RuneLibrary.all().map(func(rune: Rune) -> String: return rune.title) \
		+ BracerForge.MYTHICS.map(func(row: Array) -> String: return row[0]) + Boons.ALL.map(func(row: Array) -> String: return row[0]) \
		+ Growth.RISES.map(func(row: Array) -> String: return row[0])
	for name_read: String in named_all:
		if named.has(name_read):
			named_twice.append(name_read)
		named[name_read] = true
	_check("no gift, rune, mythic bracer, boon, rise or best armor shares its name with another", [named_twice, named.size() > 80], [[] as Array[String], true])
	_check("every joined gift is born of two plain ones, and every gift is plain, joined or for a rune", [joined_ok, Blessings.JOINED.size(), Blessings.RUNED.size(), Blessings.ALL.size()], [true, 10, 14, 51])
	var hoard_dice := RandomNumberGenerator.new()
	hoard_dice.seed = 9
	var hoard_tiers := [0, 0, 0]
	for hoard_try: int in 2000:
		hoard_tiers[Chest.tier_of(hoard_dice.randf())] += 1
	var hoard_crown := Loot.treasure(4, hoard_dice)
	var hoard_kinds := {}
	for hoard_try: int in 300:
		hoard_kinds[Loot.prize(3, 0.0, hoard_dice).kind] = true
	var hoard_row: Array[Loot] = [hoard_crown, Loot.of_gold(5), Loot.of_rune(RuneLibrary.find(&"nifl")), Loot.of(Loot.Kind.BLOOD), Loot.of(Loot.Kind.EMBER)]
	hoard_row.sort_custom(func(a: Loot, b: Loot) -> bool: return HoardView.worth(a) < HoardView.worth(b))
	_check("most hoards are plain, about one in four is rich and one in twelve a king's; a chest holds three prizes, a hoard's never blood, and the best lands last",
		[Chest.tier_of(0.0), Chest.tier_of(0.079), Chest.tier_of(0.2), Chest.tier_of(0.36), [Chest.PRIZES, hoard_kinds.has(Loot.Kind.BLOOD), hoard_kinds.size()], hoard_tiers[0] > 1200, hoard_tiers[1] > 440 and hoard_tiers[1] < 640, hoard_tiers[2] > 110 and hoard_tiers[2] < 210,
			hoard_crown.kind == Loot.Kind.ARTIFACT, hoard_row.map(func(prize: Loot) -> Loot.Kind: return prize.kind).slice(0, 4), hoard_row[4] == hoard_crown],
		[Chest.Tier.KINGLY, Chest.Tier.KINGLY, Chest.Tier.RICH, Chest.Tier.PLAIN, [[3, 3, 3], false, 4], true, true, true, true, [Loot.Kind.GOLD, Loot.Kind.BLOOD, Loot.Kind.EMBER, Loot.Kind.RUNE], true])
	var rot_bag := Inventory.new()
	var rot_plain := [rot_bag.stat(&"explode", 0.0), rot_bag.stat(&"fire_trail", 0.0)]
	rot_bag.take_blessing(24)
	rot_bag.take_blessing(24)
	rot_bag.take_blessing(25)
	var rot_rng := RandomNumberGenerator.new()
	var rot_seen: Array[int] = []
	for rot_try: int in 60:
		rot_rng.seed = rot_try
		rot_seen.append_array(Blessings.new().offer(rot_rng))
	_check("two gifts change the fight, not the figures: the slain burst and the dodge burns, both plain gifts anyone may be offered",
		[rot_plain, is_equal_approx(rot_bag.stat(&"explode", 0.0), 0.24), is_equal_approx(rot_bag.stat(&"fire_trail", 0.0), 0.5), Blessings.is_joined(24) or Blessings.is_runed(24) or Blessings.is_joined(25) or Blessings.is_runed(25),
			rot_seen.has(24), rot_seen.has(25), Blessings.twice_text(24), Blessings.twice_text(25), rot_bag.blessings.can_double(24), rot_bag.blessings.can_double(25)],
		[[0.0, 0.0], true, true, false, true, true, "The slain burst, for 24% of their health", "Your dodge leaves fire: 100% of your hardest hit", false, true])
	var seeker := Blessings.new()
	seeker.taken = [8] as Array[int]
	var ways_bag := Blessings.new()
	ways_bag.taken = [7] as Array[int]
	var ways_said: Dictionary = BlessingView.card_words(ways_bag, 0)
	_check("what a gift opens now stands first on its card and colours the line; what it may open later is quiet",
		[ways_said["note"].begins_with("Opens "), ways_said["note"].contains("   With "), ways_said["note_color"], BlessingView.card_words(Blessings.new(), 0)["note_color"],
			BlessingView.card_words(Blessings.new(), 0, true)["note_color"], BlessingView.card_words(Blessings.new(), 0, true)["tag"], BlessingView.card_words(Blessings.new(), 0, false, true)["tag"]],
		[true, true, Palette.GOLD, Palette.QUIET, BlessingView.BARGAIN, "Hel's bargain", "Norns' gift"])
	_check("a card says what a gift leads to", [BlessingView.describe(seeker, 0).contains("Opens Mjolnir's Wrath"), BlessingView.describe(seeker, 0).contains("With Surtr's Brand: Ragnarok's Ember"), BlessingView.describe(seeker, 4).contains("pens") or BlessingView.describe(seeker, 4).contains("With "), BlessingView.describe(seeker, 14).contains("Joined gift of Thor's Fury and Thor's Spark")], [true, true, false, true])
	seeker.taken = [8, 0, 0, 14] as Array[int]
	_check("a gift he holds says what it gives and what it is on the way to", [StatsView.gift_card(seeker, 0).contains("+25% damage"), StatsView.gift_card(seeker, 0).contains("You carry 2"), StatsView.gift_card(seeker, 0).contains("With Surtr's Brand, opens Ragnarok's Ember"), StatsView.gift_card(seeker, 0).contains("Mjolnir"), StatsView.gift_card(seeker, 14).contains("Joined gift of Thor's Fury and Thor's Spark")], [true, true, true, false, true])
	seeker.taken = [8, 0] as Array[int]
	_check("and when a joined gift is within reach", StatsView.gift_card(seeker, 8).contains("Mjolnir's Wrath is within reach"), true)
	var misknown := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	misknown["version"] = SaveFile.VERSION
	misknown["renown"] = 0
	misknown["known"] = ["mjolnir", "nonsense"]
	misknown["blessings"] = []
	_check("a rune nobody has heard of is refused", SaveFile._is_valid(misknown), false)
	var drowned := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	drowned["version"] = SaveFile.VERSION
	drowned["souls"] = -3
	drowned["boons"] = [0, 0]
	drowned["blessings"] = []
	_check("damaged souls and boons are refused", SaveFile._is_valid(drowned), false)
	var bent := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	bent["records"].erase("time")
	var bent_file := FileAccess.open(path, FileAccess.WRITE)
	bent_file.store_string(JSON.stringify(bent))
	bent_file.close()
	_check("a save with a record missing is not read", SaveFile.peek(path).get("depth", 0), 0)
	# As the game wrote it before there were deeds.
	var before_deeds := good.duplicate(true)
	before_deeds["version"] = 5
	before_deeds.erase("deeds")
	var deedless := FileAccess.open(path, FileAccess.WRITE)
	deedless.store_string(JSON.stringify(before_deeds))
	deedless.close()
	var idle := Inventory.new()
	idle.deeds.refill(2, RandomNumberGenerator.new())
	_check("a version 5 save has no deeds yet", [SaveFile.read(path, idle)["result"], idle.deeds.active.size(), idle.gold], [SaveFile.Result.LOADED, 0, bag.gold])
	var doer := Inventory.new()
	doer.deeds.refill(4, RandomNumberGenerator.new())
	for i: int in 7:
		doer.deeds.killed()
	SaveFile.write(path, doer, 4)
	var redone := Inventory.new()
	_check("deeds and how far they have come are saved", [SaveFile.read(path, redone)["result"], redone.deeds.pack()], [SaveFile.Result.LOADED, doer.deeds.pack()])
	var forged := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	forged["deeds"][0][3] = 99
	var bad := FileAccess.open(path, FileAccess.WRITE)
	bad.store_string(JSON.stringify(forged))
	bad.close()
	_check("a deed in a place that does not exist is not read", SaveFile.peek(path).get("depth", 0), 0)
	DirAccess.remove_absolute(path)
	var deeds := Deeds.new()
	var paid: Array[int] = []
	deeds.done.connect(func(deed: Deeds.Deed) -> void: paid.append(deed.kind))
	deeds.refill(3, RandomNumberGenerator.new())
	_check("there are three deeds, one of each kind", deeds.active.map(func(deed: Deeds.Deed) -> int: return deed.kind), [Deeds.Kind.SLAY, Deeds.Kind.PLACE, Deeds.Kind.PERIL])
	var slay := deeds.active[0]
	for i: int in slay.need - 1:
		deeds.killed()
	_check("a deed pays nothing until it is done", [paid.size(), slay.progress()], [0, "%d / %d" % [slay.need - 1, slay.need]])
	deeds.killed()
	deeds.killed()
	_check("it pays once, at the last kill", paid, [Deeds.Kind.SLAY])
	var plain := MapOffer.new()
	plain.biome = (deeds.active[1].biome + 1) % Biome.Kind.size() as Biome.Kind
	_check("a quiet map elsewhere counts for nothing", [deeds.wants(plain)], [false])
	deeds.cleared(plain)
	var hard := MapOffer.new()
	hard.biome = deeds.active[1].biome as Biome.Kind
	hard.dangers.append(MapOffer.Danger.SWARM)
	_check("a dangerous map in the right place counts for two", [paid.size(), deeds.wants(hard)], [1, true])
	deeds.cleared(hard)
	_check("both are paid when he walks out", paid, [Deeds.Kind.SLAY, Deeds.Kind.PLACE, Deeds.Kind.PERIL])
	deeds.refill(9, RandomNumberGenerator.new())
	_check("at home three new ones wait, worth more deeper down", [deeds.active.size(), deeds.active.all(func(deed: Deeds.Deed) -> bool: return deed.have == 0), deeds.active[0].renown > slay.renown], [3, true, true])


func _test_loot_pack() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var bag := Inventory.new()
	bag.stow(Loot.of(Loot.Kind.EMBER))
	var gold := {}
	for depth: int in [1, 10]:
		for i: int in 300:
			for loot: Loot in Loot.roll(Loot.Source.BOSS, depth, 0.0, [], rng):
				gold[depth] = gold.get(depth, 0) + loot.amount
	_check("deeper bosses have more gold", gold[10] > gold[1] * 1.8, true)


func _test_slices() -> void:
	var angles := {}
	for x: int in 12:
		var chest := Chest.new()
		chest.ground = DungeonMap.to_ground(Vector2(20 + x * 3, 40))
		chest._ready()
		angles[chest._angle] = true
		chest._light.free()
		chest.free()
	_check("chests stand at every angle", angles.size(), Chest.ANGLES.size())

	# A hollow box, two slices high.
	var hollow := func(x: int, y: int, _z: int) -> Color:
		return Color.GRAY if x in [0, 4] or y in [0, 4] else Color.TRANSPARENT
	var box := Slices.build(Vector3i(5, 5, 2), 3.0, 0.0, hollow)
	var picture := box._picture.get_image()
	_check("slices lie side by side", picture.get_size(), Vector2i(10, 5))
	_check("a hollow stays open", picture.get_pixel(2, 2).a, 0.0)
	_check("the side towards the light is brighter", picture.get_pixel(0, 2).v > picture.get_pixel(4, 2).v, true)


func _test_draugr_poses() -> void:
	var draugr: Draugr = load("res://scenes/draugr.tscn").instantiate()
	_check("a draugr stands while it chases", draugr._pose(), Draugr.Pose.STAND)
	draugr._state = Draugr.State.WINDUP
	draugr._timer = Draugr.WINDUP
	_check("it draws its claws back first", draugr._pose(), Draugr.Pose.COIL)
	draugr._timer = Draugr.LUNGE_TIME / 2.0
	_check("the claws are out as it lunges", draugr._pose(), Draugr.Pose.CLAW)
	draugr._state = Draugr.State.RECOVER
	draugr._timer = Draugr.RECOVER
	_check("and as the strike lands", draugr._pose(), Draugr.Pose.CLAW)
	draugr._timer = 0.1
	_check("then it stands again", draugr._pose(), Draugr.Pose.STAND)
	_check("the sheet has each pose from both sides", (draugr.get_node("Body/Torso") as Sprite2D).hframes, Draugr.Pose.size() * 2)
	var steps: Array[int] = []
	for quarter: int in 5:
		draugr._walk = TAU * quarter / 4.0
		steps.append(draugr._step())
	_check("a walk goes through its four steps and starts again", steps, [1, 2, 3, 4, 1] as Array[int])
	var sheet := (draugr.get_node("Body/Legs") as Sprite2D).texture.get_image()
	# Within two of his own dots of the frame's foot: the ink around him needs the room under it.
	var lowest := sheet.get_region(Rect2i(0, sheet.get_height() - 8, sheet.get_width() / 10, 8))
	_check("the feet reach the ground", lowest.is_invisible(), false)
	# Only gets a parent in a level.
	draugr._bar.free()
	draugr.free()

	var jarl: Jarl = load("res://scenes/jarl.tscn").instantiate()
	jarl._state = Draugr.State.WINDUP
	jarl._timer = Jarl.SLAM_TIME
	_check("the Jarl lifts his arms to slam", jarl._pose(), Draugr.Pose.LIFT)
	jarl._attack = Jarl.Attack.LEAP
	jarl._timer = Jarl.LEAP_TIME
	_check("but not while he crouches to leap", jarl._pose(), Draugr.Pose.STAND)
	jarl._state = Draugr.State.RECOVER
	jarl._timer = Jarl.REST
	_check("and smashes as he lands", jarl._pose(), Draugr.Pose.SMASH)
	jarl._attack = Jarl.Attack.SLAM
	var early := range(50).map(func(_i: int) -> Jarl.Attack: return jarl._choose(300.0))
	_check("he keeps his axe until he has called the dead", early.has(Jarl.Attack.THROW), false)
	jarl._summons_left = 1
	var later := range(50).map(func(_i: int) -> Jarl.Attack: return jarl._choose(300.0))
	_check("then he throws it at times", later.has(Jarl.Attack.THROW) and later.has(Jarl.Attack.LEAP), true)
	jarl._attack = Jarl.Attack.THROW
	later = range(50).map(func(_i: int) -> Jarl.Attack: return jarl._choose(300.0))
	_check("but never twice in a row", later.has(Jarl.Attack.THROW), false)
	jarl._state = Draugr.State.WINDUP
	_check("he draws it back first", jarl._pose(), Draugr.Pose.COIL)
	_check("his axe fits in the frame", _is_cut_off(jarl), false)
	var seer: Seer = load("res://scenes/seer.tscn").instantiate()
	_check("her staff and antlers fit in the frame", _is_cut_off(seer), false)
	seer._bar.free()
	seer.free()
	for scene: String in ["wolf", "garm"]:
		var wolf: Draugr = load("res://scenes/%s.tscn" % scene).instantiate()
		var wolf_sheet := (wolf.get_node("Body/Legs") as Sprite2D).texture.get_image()
		var width := wolf_sheet.get_width() / Wolf.Frame.size()
		var clipped := false
		for x: int in wolf_sheet.get_width():
			for y: int in wolf_sheet.get_height():
				if (x % width == 0 or x % width == width - 1 or y == 0) and wolf_sheet.get_pixel(x, y).a > 0.0:
					clipped = true
		_check("a %s fits in its frame" % scene, clipped, false)
		wolf._bar.free()
		wolf.free()
	# Only gets a parent in a level.
	jarl._bar.free()
	jarl.free()


func _test_health_bar() -> void:
	var bar := HealthBar.new()
	bar.update(40.0, 100.0, 0.016)
	_check("the first blow already shows on a small bar: it slides, flashes, shakes and swells, and what was lost waits", [bar._share, bar._shown > 0.8, bar._lost, bar._flash > 0.8, bar._shake_left > 0.0, bar._swell > 0.0 or Settings.screen_effects == 0.0], [0.4, true, 1.0, true, true, true])
	for i: int in 20:
		bar.update(40.0, 100.0, 0.1)
	_check("and then all of it is still", [bar._lost, bar._shown, bar._is_still()], [0.4, 0.4, true])
	bar.update(39.5, 100.0, 0.016)
	_check("a burn takes from it without a shake", [bar._shake_left, bar._flash, bar._lost > bar._shown], [0.0, 0.0, true])
	bar.update(59.25, 150.0, 0.016)
	_check("more health from gear is no blow", [bar._shake_left, is_equal_approx(bar._shown, 0.395)], [0.0, true])
	bar.update(-5.0, 100.0, 0.1)
	_check("a bar never goes below empty", bar._share, 0.0)
	bar.update(100.0, 100.0, 0.1)
	_check("healing leaves no strip", bar._lost <= bar._shown, true)
	bar.free()
	var number := DamageNumber.create(Vector2.ZERO, -12.4, Color.RED)
	_check("damage to the player has a minus", number._text, "-12")
	number.free()


func _test_life_bar() -> void:
	var bar := LifeBar.new()
	bar.update(100.0, 100.0, 0.016)
	_check("a new bar has not been hit", [bar._numbers.size(), bar._flash], [0, 0.0])
	bar.update(60.0, 100.0, 0.016)
	_check("a hit shows its number at the new edge", [bar._numbers[0][0], is_equal_approx(bar._numbers[0][2], 0.6)], ["-40", true])
	_check("the bar slides down and the chunk waits", [bar._shown > 0.8, bar._chunk], [true, 1.0])
	for i: int in 180:
		bar.update(60.0, 100.0, 0.016)
	_check("then both arrive", [snappedf(bar._shown, 0.01), snappedf(bar._chunk, 0.01), bar._numbers.size()], [0.6, 0.6, 0])
	_check("and the swelling is over", absf(bar._swell) < 0.01, true)
	bar.update(50.0, 100.0, 0.016)
	bar.update(100.0, 100.0, 0.016)
	_check("healing sparkles", bar._sparks.size() > 10, true)
	_check("full again after being low", bar._numbers[-1][0], "Full!")
	bar.update(100.0, 140.0, 0.016)
	_check("more health from gear is not a hit", [bar._numbers.size(), snappedf(bar._shown, 0.01)], [2, 0.71])
	_check("green, then red", [LifeBar.color_at(1.0), LifeBar.color_at(0.0)], [LifeBar.COLORS[-1][1], LifeBar.COLORS[0][1]])


## Only the feet may touch the edge of a frame, at the bottom.
func _is_cut_off(boss: Boss) -> bool:
	var frames := (boss.get_node("Body/Torso") as Sprite2D).texture.get_image()
	var size := frames.get_height() / 3
	for x: int in frames.get_width():
		for y: int in frames.get_height():
			if (x % size == 0 or x % size == size - 1 or y % size == 0) and frames.get_pixel(x, y).a > 0.0:
				return true
	return false


func _test_palette() -> void:
	# Words must be readable on a card and on the game dimmed behind a screen, at its brightest: a white frame.
	var dimmed_game := Color.WHITE.lerp(Palette.DARK, Palette.DIM_ALPHA)
	var least := 21.0
	for color: Color in Palette.WORDS:
		least = minf(least, minf(Palette.contrast(color, Palette.PANEL), Palette.contrast(color, dimmed_game)))
	_check("every word colour reads on a panel and on the brightest dimmed game", least >= Palette.LEAST_CONTRAST, true)
	_check("black on white is the widest contrast", Palette.contrast(Color.BLACK, Color.WHITE), 21.0)
	_check("a card's edge shows on its fill, and is too dim for words", [Palette.contrast(Palette.BORDER, Palette.PANEL) > 3.0, Palette.contrast(Palette.BORDER, Palette.PANEL) < Palette.LEAST_CONTRAST], [true, true])
	# 12 in the 720-high frame is 18 px on a 1080 screen: the least a line may be.
	var tiny: PackedStringArray = []
	var sized := RegEx.new()
	sized.compile("font_size(?:\",\\s*|=)(\\d+)")
	for folder: String in ["res://scripts/ui", "res://scripts/home", "res://scripts/menu"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for found: RegExMatch in sized.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
					if int(found.get_string(1)) < 12:
						tiny.append("%s: %s" % [file, found.get_string(1)])
	_check("no words are written smaller than 18 px on a 1080 screen", [tiny, TypeScale.PLAIN.min() >= 12], [PackedStringArray(), true])
	# The colours still written out in the menus' own scripts, by folder. The number only goes down: a new
	# colour belongs in Palette, and one moved there lowers its folder's number here.
	var written := {}
	for folder: String in ["ui", "home", "menu"]:
		var count := 0
		for file: String in DirAccess.get_files_at("res://scripts/%s" % folder):
			if not file.ends_with(".gd") or file == "palette.gd":
				continue
			for line: String in FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file]).split("\n"):
				if not line.strip_edges().begins_with("#"):
					count += line.count("Color(")
		written[folder] = count
	_check("no new colour is written outside Palette: ui %d, home %d, menu %d" % [written["ui"], written["home"], written["menu"]],
		[written["ui"] <= COLORS_WRITTEN["ui"], written["home"] <= COLORS_WRITTEN["home"], written["menu"] <= COLORS_WRITTEN["menu"]], [true, true, true])
	var loud: PackedStringArray = []
	for folder: String in ["res://scripts", "res://scripts/ui", "res://scripts/home", "res://scripts/menu"]:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd") or file == "ui_sound.gd":
				continue
			for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
				# The hoard's reels tick with the move sound at their own pitch: a toy's sound, not a menu's.
				if line.contains("Sound.play(&\"ui_") and not line.contains("_turned(reel)"):
					loud.append(file)
	_check("no screen plays a menu sound itself: a move, a choice, a step back and a refusal come from UiSound", loud, PackedStringArray())
	_check("the marked choice is lighter or darker than money by a clear step", Palette.contrast(Palette.LIT, Palette.GOLD) > 1.25, true)
	_check("the dim and the outline leave a little through", [snappedf(Palette.dim().a, 0.01), snappedf(Palette.outline().a, 0.01), snappedf(Palette.SHADE.a, 0.01)], [0.88, 0.9, 0.78])
	_check("the plain sizes, largest first", [TypeScale.PLAIN, TypeScale.PLAIN.min() >= 12], [[46, 30, 26, 22, 18, 16, 14], true])
	_check("each carved height has its weight", TypeScale.WEIGHTS, {50.0: 7.5, 36.0: 5.6, 24.0: 3.8, 21.0: 3.4, 15.0: 2.4})
	_check("a height between them gets a weight in step", TypeScale.weight_of(20.0), 3.2)
	_check("rich text's quiet is the palette's", BuildText.QUIET, Palette.QUIET.to_html(false))
	_check("the outline thins under a card's name", [TypeScale.outline_of(TypeScale.LEAD), TypeScale.outline_of(TypeScale.LIST)], [6, 5])


func _test_carved_letters() -> void:
	_check("the set has every digit and the marks a price or a question needs", RuneTitle.missing("0123456789 ' . , ! ? % + / ( ) - : ABCDEFGHIJKLMNOPQRSTUVWXYZ"), "")
	_check("what it lacks is named once", RuneTitle.missing("ab a ~"), "ab~")
	_check("an unknown character still takes room, as a crossed box", RuneTitle.width_of("A~", 20.0) > RuneTitle.width_of("A", 20.0) + 5.0, true)
	_check("a space draws nothing", RuneTitle.strokes_of(" ", Vector2.ZERO, 20.0).size(), 0)
	# Every label written in the scripts that a menu may carve: buttons, rows, switches, sliders and short headings.
	var asked := RegEx.create_from_string("\\badd_(item|row|switch|slider|heading)\\(\"([^\"]*)\"")
	var lost: Array[String] = []
	var seen := 0
	for folder: String in ["res://scripts/menu", "res://scripts/home", "res://scripts/ui"]:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for found: RegExMatch in asked.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
				var text := found.get_string(2)
				if found.get_string(1) == "heading" and text.length() > MenuList.HEADING_WORDS:
					continue
				seen += 1
				# A number or a name is filled in where the label has a %d or a %s.
				var missing := RuneTitle.missing(text.replace("%d", "1").replace("%s", "A").to_upper())
				if missing != "":
					lost.append("%s: %s" % [text, missing])
	# The sparring menu's rows are the kinds' names.
	for kind: Array in Sparring.KINDS:
		if RuneTitle.missing(str(kind[0]).to_upper()) != "":
			lost.append(str(kind[0]))
	_check("no carved label in the scripts loses a character", lost, [])
	_check("and the search finds the labels", seen >= 30, true)


func _test_carved_button() -> void:
	var box := VBoxContainer.new()
	root.add_child(box)
	var buy := CarvedButton.new("Buy an ember")
	var done := CarvedButton.new("Done")
	box.add_child(buy)
	box.add_child(done)
	var said: Array[String] = []
	buy.chosen.connect(said.append.bind("chosen"))
	buy.refused.connect(said.append.bind("refused"))
	var letters := RuneTitle.width_of("BUY AN EMBER", TypeScale.CARVED_BUTTON)
	_check("a carved button is as wide as its letters, its margins and its step out", buy.get_combined_minimum_size().x, CarvedButton.MARGIN * 2.0 + CarvedButton.STEP + 2.0 + letters)
	var plain := buy.get_combined_minimum_size().x
	buy.trailing = "60 gold"
	_check("and wider for a price at its end", buy.get_combined_minimum_size().x > plain + 40.0, true)
	UiSound.heard.clear()
	buy.pressed.emit()
	buy.locked = "Need 20 more gold"
	_check("a locked one still takes the keys, so he can read why", [buy.disabled, buy.focus_mode == Control.FOCUS_ALL, buy.is_locked()], [false, true, true])
	buy.pressed.emit()
	buy.locked = ""
	buy.pressed.emit()
	_check("pressed, it is chosen; locked, it refuses; unlocked, it is chosen again", said, ["chosen", "refused", "chosen"])
	_check("and each sounds its part", UiSound.heard, [&"accept", &"deny", &"accept"] as Array[StringName])
	UiSound.heard.clear()
	done.mark_quietly()
	_check("marked quietly, it takes the focus without a sound", [done.has_focus(), UiSound.heard.size()], [true, 0])
	buy.grab_focus()
	_check("marked by a move, it sounds, and quiet was for that once only", [buy.has_focus(), UiSound.heard], [true, [&"move"] as Array[StringName]])
	_check("it moves while the game is paused", buy.process_mode, Node.PROCESS_MODE_ALWAYS)
	box.queue_free()


func _test_screen_frame() -> void:
	var before := paused
	var hud := Control.new()
	hud.add_to_group(ScreenFrame.HUD_GROUP)
	var unseen := Control.new()
	unseen.add_to_group(ScreenFrame.HUD_GROUP)
	unseen.visible = false
	var frame := ScreenFrame.new()
	var over := ScreenFrame.new()
	for node: Node in [hud, unseen, frame, over]:
		root.add_child(node)
	frame.size = Vector2(1920, 1000)
	frame.heading = "Mimir's well"
	frame.add_purse(&"soul", "60 souls", Palette.SOUL)
	var said: Array[String] = []
	frame.opened.connect(said.append.bind("opened"))
	frame.closed.connect(said.append.bind("closed"))
	_check("a screen's box is 1280 by 720 in the middle of any window", frame.box(), Rect2(320, 140, 1280, 720))
	_check("its content sits inside the margins, under the heading", [frame.content.position, frame.content.size.x], [Vector2(400, 280), 1120.0])
	_check("the content ends above the line of keys", frame.content.position.y + frame.content.size.y, frame.box().end.y - ScreenFrame.BOTTOM - ScreenFrame.HINT_ROOM)
	_check("the heading loses no letter", RuneTitle.missing(frame.heading.to_upper()), "")
	paused = false
	frame.open()
	_check("open, it pauses the game and hides the HUD", [frame.visible, paused, hud.visible, ScreenFrame.top() == frame], [true, true, false, true])
	var back := InputEventAction.new()
	back.action = &"ui_cancel"
	back.pressed = true
	UiSound.heard.clear()
	_check("Esc steps back out of it", frame.back(), true)
	_check("with the sound of a step back, and the game and the HUD return", [frame.visible, paused, hud.visible, unseen.visible, UiSound.heard, ScreenFrame.any_open()], [false, false, true, false, [&"back"] as Array[StringName], false])
	frame.closable = false
	_check("a choice he must make does not offer a way back", frame.hint, "")
	frame.open()
	_check("nor take one", [frame.back(), frame.visible], [false, true])
	over.open()
	frame.close()
	_check("with two open, closing the lower one leaves the game paused and the HUD away", [paused, hud.visible, ScreenFrame.top() == over], [true, false, true])
	over.close()
	_check("and closing the last brings them back", [paused, hud.visible], [false, true])
	paused = true
	frame.open()
	frame.close()
	_check("closed over a game that was paused already, it leaves it paused", paused, true)
	paused = false
	over.open()
	over.free()
	_check("freed while open, it lets the game go on and the HUD back", [paused, hud.visible, ScreenFrame.any_open()], [false, true, false])
	_check("it says when it opens and closes", said, ["opened", "closed", "opened", "closed", "opened", "closed"])
	said.clear()
	frame.open()
	ScreenFrame.close_all()
	_check("a hunt given up closes every screen, and each says so", [frame.visible, ScreenFrame.any_open(), paused, said], [false, false, false, ["opened", "closed"]])
	for node: Node in [hud, unseen, frame]:
		node.queue_free()
	paused = before


func _test_choice_card() -> void:
	var card := ChoiceCard.new()
	root.add_child(card)
	card.title = "Megingjord"
	card.cost = "100 gold"
	var said: Array[String] = []
	card.chosen.connect(said.append.bind("chosen"))
	card.refused.connect(said.append.bind("refused"))
	_check("a card has room for a name and two lines, and its name is in the tree for a reader", [card.get_combined_minimum_size(), card.text], [ChoiceCard.SIZE, "Megingjord"])
	card.title = "A name far too long for any card, written out to the very end and then some more beyond it"
	_check("a long name does not widen the card", card.get_combined_minimum_size(), ChoiceCard.SIZE)
	var cut := ChoiceCard.fit(card.title, TypeScale.LEAD, 300.0)
	_check("it is cut to its room and says so", [cut.ends_with("…"), TitleCard.width_of(cut, TypeScale.LEAD) <= 300.0, cut.length() > 10], [true, true, true])
	_check("a name that fits is left whole", ChoiceCard.fit("Grit", TypeScale.LEAD, 300.0), "Grit")
	card.reveal = 0.5
	_check("arriving, it is half seen", card.modulate.a, 0.5)
	card.reveal = 1.0
	UiSound.heard.clear()
	card.pressed.emit()
	card.locked = "Need 40 more gold"
	_check("one he cannot pay for is not open, yet takes the keys", [card.is_open(), card.disabled, card.focus_mode == Control.FOCUS_ALL], [false, false, true])
	card.pressed.emit()
	card.locked = ""
	card.sold = true
	_check("nor is one sold", card.is_open(), false)
	card.pressed.emit()
	card.sold = false
	card.pressed.emit()
	_check("taken, it is chosen; locked or sold, it refuses", said, ["chosen", "refused", "refused", "chosen"])
	_check("and each sounds its part", UiSound.heard, [&"accept", &"deny", &"deny", &"accept"] as Array[StringName])
	UiSound.heard.clear()
	card.mark_quietly()
	_check("marked quietly, it takes the focus without a sound", [card.has_focus(), UiSound.heard.size(), card.process_mode], [true, 0, Node.PROCESS_MODE_ALWAYS])
	card.queue_free()


## The collectable card of the level up and the hoard: it leans to the mouse, sways under the keys, says all it has to.
func _test_dealt_card() -> void:
	var card := DealtCard.new()
	root.add_child(card)
	card.title = "Megingjord"
	_check("a dealt card stands upright, and its name is in the tree for a reader", [card.get_combined_minimum_size(), card.text, DealtCard.FACE.y > DealtCard.FACE.x], [DealtCard.FACE, "Megingjord", true])
	for i: int in 30:
		card._process(1.0 / 60.0)
	_check("unmarked it lies flat", [card.is_marked(), card.tilt()], [false, Vector2.ZERO])
	card.position = -card.get_global_mouse_position() - Vector2(4000, 4000)
	card.mark_quietly()
	for i: int in 30:
		card._process(1.0 / 60.0)
	var swayed := card.tilt().length()
	_check("marked by the keys it sways", [card.is_marked(), swayed > 0.05, swayed < 0.6], [true, true, true])
	card.position = card.get_global_mouse_position() - DealtCard.FACE * Vector2(0.95, 0.1)
	card.position = card.position + card.get_local_mouse_position() - DealtCard.FACE * Vector2(0.95, 0.1)
	for i: int in 60:
		card._process(1.0 / 60.0)
	_check("under the mouse it leans that way: right and up", [card.tilt().x > 0.8, card.tilt().y < -0.7], [true, true])
	var effects := Settings.screen_effects
	Settings.screen_effects = 0.0
	for i: int in 90:
		card._process(1.0 / 60.0)
	_check("with screen effects off it lies still", card.tilt().length() < 0.01, true)
	Settings.screen_effects = effects
	var said: Array[String] = []
	card.chosen.connect(said.append.bind("chosen"))
	card.refused.connect(said.append.bind("refused"))
	card.pressed.emit()
	card.locked = "Not yet"
	card.pressed.emit()
	_check("it is taken and refused as every card", said, ["chosen", "refused"])
	card.locked = ""
	# Nothing it has to say is cut: every artifact and rune in the hoard's size, every rise and side weapon in the level's.
	var cut: PackedStringArray = []
	for one: Array in Artifacts.ALL:
		card.body = Artifacts.says(one[0])
		if not card.says_all():
			cut.append(one[1])
	for rune: Rune in RuneLibrary.all():
		card.body = rune.short
		if not card.says_all():
			cut.append(rune.title)
	card.queue_free()
	var large := DealtCard.new(LevelView.CARD)
	root.add_child(large)
	var growth := Growth.new()
	for rise: int in range(Growth.RISES.size()) + range(Growth.SIDE_BASE, Growth.SIDE_BASE + Growth.SIDE.size()):
		for held: int in [0, 3]:
			growth.taken.clear()
			for i: int in held:
				growth.taken.append(rise)
			large.body = growth.words(rise)
			large.held = LevelView.held_text(rise, growth.held(rise), growth.worth(rise))
			if not large.says_all():
				cut.append(Growth.title(rise))
	large.queue_free()
	_check("nothing a dealt card has to say is cut", cut, PackedStringArray())
	_check("a prize with a boon and a price looks legendary, a rune epic, the rest plain",
		[HoardView.rank_of(Loot.of_artifact(&"gungnir")), HoardView.rank_of(Loot.of_artifact(&"whetstone")), HoardView.rank_of(Loot.of_rune(RuneLibrary.find(&"haste"))), HoardView.rank_of(Loot.of_gold(5))], [3, 0, 2, 0])
	var faint: PackedStringArray = []
	for tint: Color in Palette.WORDS + [Growth.TIERS[1][2], Growth.TIERS[2][2], Growth.TIERS[3][2]]:
		if Palette.contrast(Palette.inked(tint, Paper.EDGE), Paper.EDGE) < Palette.LEAST_CONTRAST:
			faint.append(tint.to_html())
	_check("every colour inked onto paper can be read on it", faint, PackedStringArray())


## Dealt face down, a card flies in, trembles if it is rare, turns over and bursts; or all at once for who will not wait.
func _test_card_entrance() -> void:
	var run := func(card: DealtCard, time: float) -> void:
		for i: int in roundi(time * 60.0):
			card._process(1.0 / 60.0)
	var plain := DealtCard.new()
	var great := DealtCard.new()
	great.rank = 3
	for card: DealtCard in [plain, great]:
		root.add_child(card)
	_check("a card nobody dealt lies still", [plain.is_settled(), plain._sparks.size()], [true, 0])
	var jolts: Array[float] = []
	great.jolted.connect(jolts.append)
	great.enter(0.1, Vector2(0, 400), 0, 1.4)
	great.mark_quietly()
	_check("dealt, it is not seen until its turn", [great.is_settled(), great._paper.visible], [false, false])
	run.call(great, 0.6)
	_check("it slaps down on its place, its back up, without its light", [great._paper.visible, great._paper.position.length() < 1.0, jolts.size(), great._charge < 0.05, great.tilt()], [true, true, 1, true, Vector2.ZERO])
	run.call(great, 0.7)
	_check("a legendary one trembles before it turns", [great._charge > 0.6, great._sparks.size()], [true, 0])
	run.call(great, 0.5)
	_check("and turned, it bursts and lies face up", [great.is_settled(), great._sparks.size() > 40, jolts.size(), jolts.max() > 8.0], [true, true, 2, true])
	run.call(great, 3.0)
	_check("its sparks go out, and a little shine stays", [great._sparks.size(), great._charge > 0.2], [0, true])
	plain.enter(0.0, Vector2(0, 400), 0, 0.6)
	plain.settle()
	_check("one who will not wait sees it all at once, burst and all", [plain.is_settled(), plain._sparks.size()], [true, DealtCard.SPARKS[0]])
	_check("the rarer, the more of it", [DealtCard.SPARKS, DealtCard.JOLT, DealtCard.RAYS, DealtCard.CHARGE].all(func(steps: Array) -> bool:
		return range(3).all(func(i: int) -> bool: return steps[i] <= steps[i + 1])), true)
	plain.queue_free()
	great.queue_free()
	var before := paused
	var screen := ChoiceScreen.new()
	root.add_child(screen)
	screen.in_row = true
	for rank: int in [3, 0, 2]:
		var card := DealtCard.new()
		card.rank = rank
		screen.add_card(card)
	screen.open()
	var turns: Array = range(3).map(func(i: int) -> float: return (screen.card(i) as DealtCard)._turns_at)
	_check("the plainest turns first and the best last, the whole deal under three seconds", [turns[1] < turns[2], turns[2] < turns[0], turns[0] < 3.0, screen.is_settled()], [true, true, true, false])
	screen.settle()
	_check("a deal is ended at once", screen.is_settled(), true)
	screen.close()
	screen.queue_free()
	paused = before


## Cards side by side: left and right walk them, up and down go to the buttons and back to the card he was on.
func _test_choice_row() -> void:
	var before := paused
	var screen := ChoiceScreen.new()
	root.add_child(screen)
	screen.in_row = true
	screen.deaf = 0.0
	for i: int in 3:
		screen.add_card(DealtCard.new())
	for label: String in ["Again", "Skip"]:
		screen.add_button(CarvedButton.new(label))
	screen.start = 1
	screen.open()
	var to := func(from: int, side: Side) -> int:
		var stop := screen._stops[from]
		return screen._stops.find(stop.get_node(stop.get_focus_neighbor(side)))
	_check("left and right walk a row of cards, round the ends", [to.call(1, SIDE_LEFT), to.call(1, SIDE_RIGHT), to.call(0, SIDE_LEFT), to.call(2, SIDE_RIGHT)], [0, 2, 2, 0])
	screen.cursor = 2
	_check("down goes to the buttons, one by one, and back to the card he was on", [to.call(2, SIDE_BOTTOM), to.call(3, SIDE_BOTTOM), to.call(4, SIDE_BOTTOM), to.call(2, SIDE_TOP), to.call(3, SIDE_TOP)], [3, 4, 2, 4, 3 - 1])
	var walked: Array[int] = []
	for i: int in 3:
		screen.step(1)
		walked.append(screen.cursor)
	screen.step(-1)
	walked.append(screen.cursor)
	_check("W and S walk the same way", walked, [3, 4, 2, 4] as Array[int])
	screen.close()
	screen.queue_free()
	paused = before


func _test_choice_screen() -> void:
	var before := paused
	var screen := ChoiceScreen.new()
	root.add_child(screen)
	screen.closable = false
	var took: Array[int] = []
	screen.chosen.connect(took.append)
	var skip := CarvedButton.new("Skip")
	screen.add_button(skip)
	for name: String in ["Grit", "Blood", "Surtr's Fall"]:
		var card := ChoiceCard.new()
		card.title = name
		screen.add_card(card)
	screen.card(1).locked = "Not yet"
	var skipped: Array[bool] = []
	skip.chosen.connect(skipped.append.bind(true))
	_check("cards stand above the buttons, whatever was added first", [screen.count(), screen.card(0).get_index(), skip.get_index()], [4, 0, 3])
	screen.start = 1
	UiSound.heard.clear()
	screen.open()
	_check("opened, the mark is where the screen asked, without a sound", [screen.cursor, UiSound.heard.size()], [1, 0])
	_check("it does not listen at once", screen.is_listening(), false)
	screen.press(0)
	_check("and a press then takes nothing", [took, screen.visible], [[], true])
	_check("the cards have not arrived yet", screen.card(2).reveal, 0.0)
	screen.deaf = 0.0
	_check("listening", screen.is_listening(), true)
	screen.step(1)
	screen.step(1)
	_check("down walks the cards and then the buttons", screen.cursor, 3)
	screen.step(1)
	_check("and from the last to the first", screen.cursor, 0)
	screen.step(-1)
	_check("up from the first is the last", screen.cursor, 3)
	_check("each stop knows its neighbours for the arrows too", [screen.card(0).get_node(screen.card(0).focus_neighbor_top) == skip, skip.get_node(skip.focus_neighbor_bottom) == screen.card(0)], [true, true])
	screen.press(1)
	_check("a card he cannot have is not taken", took, [])
	screen.press(2)
	screen.press(3)
	_check("a card taken says which; a button says its own", [took, skipped], [[2], [true]])
	screen.cursor = 2
	var pause := Button.new()
	root.add_child(pause)
	pause.grab_focus()
	_check("something over it takes the mark away", screen.cursor, -1)
	screen.deaf = ChoiceScreen.DEAF
	screen.resumed()
	_check("when that closes, the mark is back on the card he was on, and it waits again", [screen.cursor, screen.is_listening()], [2, false])
	pause.free()
	screen.deal(false)
	_check("cards dealt anew at his own asking do not make it wait", [screen.card(0).reveal, screen.is_listening()], [0.0, false])
	screen.deaf = 0.0
	screen.deal(false)
	_check("nor stop it listening", screen.is_listening(), true)
	_check("a stop's place is known to a test that would click it", screen.card_rect(0).size.y, ChoiceCard.SIZE.y)
	screen.clear()
	_check("cleared, it holds nothing", [screen.count(), screen.cursor], [0, -1])
	screen.close()
	screen.queue_free()
	paused = before


func _test_hover_card() -> void:
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	root.add_child(holder)
	var card := HoverCard.new()
	var rune := Button.new()
	var bare := Button.new()
	var other := Button.new()
	rune.position = Vector2(100, 300)
	rune.size = Vector2(60, 60)
	bare.position = Vector2(100, 400)
	other.position = Vector2(100, 500)
	for node: Control in [rune, bare, other, card]:
		holder.add_child(node)
	var asked: Array[int] = []
	var tell := func() -> Dictionary:
		asked.append(1)
		return {"title": "Mjolnir's Call", "color": Palette.ICE, "text": "22 damage"}
	card.watch(rune, tell)
	card.watch(rune, tell)
	card.watch(bare, func() -> Dictionary: return {})
	card.watch(other, func() -> Dictionary: return {"text": "No name given"})
	_check("a card starts put away", card.visible, false)
	rune.grab_focus()
	_check("the mark on a thing opens its card; watching it twice asks once", [card.visible, card._title.text, asked.size()], [true, "Mjolnir's Call", 1])
	_check("it stands right of the thing, a gap away", card.position.x, rune.position.x + rune.size.x + HoverCard.GAP)
	rune.mouse_entered.emit()
	rune.mouse_exited.emit()
	_check("the mouse leaving does not close it while the mark stays", card.visible, true)
	rune.mouse_entered.emit()
	bare.grab_focus()
	_check("nor the mark leaving while the mouse stays", card.visible, true)
	rune.mouse_exited.emit()
	_check("with both gone it is put away", card.visible, false)
	rune.grab_focus()
	bare.grab_focus()
	_check("the mark moving to a thing with nothing to tell puts it away", card.visible, false)
	other.grab_focus()
	_check("a thing that gives no name still opens a card, and nothing breaks", [card.visible, card._title.text, card._text.text], [true, "", "No name given"])
	rune.grab_focus()
	other.mouse_exited.emit()
	_check("the one he left saying so does not close the card of the one he is on", [card.visible, card._title.text], [true, "Mjolnir's Call"])
	rune.visible = false
	_check("a thing hidden under its card takes the card with it", card.visible, false)
	rune.visible = true
	rune.grab_focus()
	rune.free()
	_check("and so does one that is freed", card.visible, false)
	_check("its edge is the palette's, its name wears the thing's colour, its words are body size", [card._style.border_color, card._title.get_theme_color(&"font_color"), card._text.get_theme_font_size(&"normal_font_size")], [Palette.BORDER, Palette.ICE, TypeScale.BODY])
	holder.queue_free()


func _test_button_note() -> void:
	var row := CarvedButton.new("Piercing")
	root.add_child(row)
	row.note_at = 250.0
	row.note = "2 of 2   Thrown things pass through 1 more, you have 2"
	row.locked = "12, need 11 more"
	var font := ThemeDB.fallback_font
	var needs := 250.0 + font.get_string_size(row.note, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x + 16.0 + font.get_string_size(row.locked, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x + CarvedButton.MARGIN
	_check("a row with a note is wide enough that the note never runs under the words at its end", row.custom_minimum_size.x >= needs, true)
	_check("the well's longest row fits the well", needs <= WellView.WIDTH, true)
	row.free()


func _test_low_cards() -> void:
	var card := ChoiceCard.new()
	var whole := card.custom_minimum_size.y
	card.low = true
	var room := ScreenFrame.BOX.y - ScreenFrame.CONTENT_AT - ScreenFrame.TOP - ScreenFrame.BOTTOM - ScreenFrame.HINT_ROOM
	_check("a low card is half a card, and whole again when asked", [card.custom_minimum_size.y, whole], [ChoiceCard.LOW, ChoiceCard.SIZE.y])
	_check("as many whole cards as a rest site shows fit the screen, and twice as many low ones",
		[SiteView.WHOLE_CARDS * (ChoiceCard.SIZE.y + ChoiceScreen.GAP) <= room + ChoiceScreen.GAP, 2 * SiteView.WHOLE_CARDS * (ChoiceCard.LOW + ChoiceScreen.GAP) <= room + ChoiceScreen.GAP], [true, true])
	_check("a rest site never has more choices than fit as low cards: rest, every socket, every side weapon", 1 + Bracer.MAX_SOCKETS + Growth.SIDE_CAP <= 2 * SiteView.WHOLE_CARDS, true)
	var button_high := TypeScale.CARVED_BUTTON + 25.0 + ChoiceScreen.GAP
	_check("the merchant's wares fit as whole cards over two buttons, and all he could ever sell as low cards over one",
		[MapOffer.SHOP_ARTIFACTS + 2 <= MerchantView.WHOLE_CARDS, MerchantView.WHOLE_CARDS * (ChoiceCard.SIZE.y + ChoiceScreen.GAP) + 2.0 * button_high <= room + ChoiceScreen.GAP,
			(Bracer.MAX_SOCKETS + Growth.SIDE_CAP) * (ChoiceCard.LOW + ChoiceScreen.GAP) + button_high <= room + ChoiceScreen.GAP], [true, true, true])
	card.low = false
	_check("and stands whole again", card.custom_minimum_size.y, ChoiceCard.SIZE.y)
	card.free()
