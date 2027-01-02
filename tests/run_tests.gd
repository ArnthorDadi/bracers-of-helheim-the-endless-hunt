extends SceneTree
## godot --headless --script tests/run_tests.gd

var _failed := 0
var _passed := 0


func _initialize() -> void:
	_test_stat_order()
	_test_tagged_mods()
	_test_links()
	_test_reading()
	_test_supports()
	_test_ailments()
	_test_dungeons()
	_test_inventory()
	_test_audio_files()
	_test_corpses()
	_test_triangles()
	# The tree takes nodes only once it runs.
	await process_frame
	_test_hit_stop()
	_test_home()
	_test_crits()
	_test_saves()
	_test_card_lesson()
	_test_souls()
	_test_growth()
	_test_sight()
	_test_words()
	_test_keys()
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
	_test_keeping()
	_test_hover_card()
	_test_button_note()
	_test_low_cards()
	_test_foes()
	_test_scripts()
	_test_docs()
	_test_layers()
	_test_shared_state()
	_test_palette()
	_test_carved_letters()
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## How many colours each folder of menu scripts still writes out itself. Lower it when one moves to Palette; never raise it.
const COLORS_WRITTEN := {"ui": 117, "home": 3, "menu": 19}
## The folders each folder of rules may use besides itself: the rules know nothing of the floor, and the floor nothing of
## the screens. The numbers know nothing at all. The screens (ui, home, menu) and the scripts in no folder may use them all.
const MAY_USE := {"numbers": [], "combat": ["numbers"], "runes": ["numbers", "combat"], "loot": ["numbers", "combat", "runes"], "world": ["numbers", "combat", "runes", "loot"]}
## The most files that may all need each other, one way around or another. The number only goes down.
const LOOP_MOST := 19
## Who may change what another script keeps for all (its static variables): the page on which he sets them.
const MAY_SET := {"Settings": "scripts/menu/settings_menu.gd"}
## Who still uses what it should not. Take a line away when it no longer does; never add one.
const STILL_USED: Array[String] = [
	"runes/skill_spec.gd uses loot/artifacts.gd",
	"world/floor_sign.gd uses ui/palette.gd",
	"world/floor_sign.gd uses ui/type_scale.gd",
	"world/health_bar.gd uses ui/life_bar.gd",
	"world/hels_hands.gd uses ui/rune_art.gd",
	"world/realm_picture.gd uses ui/palette.gd",
]


func _check(label: String, actual: Variant, expected: Variant) -> void:
	var same: bool = is_equal_approx(actual, expected) if expected is float else actual == expected
	if same:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL %s: expected %s, got %s" % [label, expected, actual])


func _mod(kind: StatMod.Kind, value: float, tag: StringName = &"") -> StatMod:
	return StatMod.make(&"damage", kind, value, tag)


func _bracer(ids: Array) -> Bracer:
	var bracer := Bracer.new()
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
	var worn := _bracer([&"mjolnir", &"", &"splinter", &""]).resolve()
	_check("a support feeds the one skill whether linked to it or not", worn[0].projectiles, 3)
	var flash_plain: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	var flash_spec: SkillSpec = _bracer([&"jotunn", &"flash"]).resolve()[0]
	var flash_main: float = flash_plain.parts[RuneLibrary.find(&"jotunn").element]
	_check("a lightning support adds 15% of a skill's damage as lightning, and costs none of its own",
		[is_equal_approx(float(flash_spec.parts.get(&"lightning", 0.0)), flash_main * 0.15), is_equal_approx(flash_spec.parts[RuneLibrary.find(&"jotunn").element], flash_main),
			flash_plain.parts.has(&"lightning"), RuneArt.PICTURES.has(&"flash"), RuneLibrary.all().back().id],
		[true, true, false, true, &"spark"])
	_check("a second skill rune is not cast, and the support is the first one's", [_bracer([&"jotunn", &"ember", &"nifl"]).resolve().size(), _bracer([&"jotunn", &"ember", &"nifl"]).resolve()[0].supports.size()], [1, 1])


func _test_supports() -> void:
	var hammer := RuneLibrary.find(&"mjolnir")
	var smash := RuneLibrary.find(&"jotunn")
	var lightning := RuneLibrary.find(&"storm")
	var spec := _bracer([&"mjolnir", &"splinter", &"leap", &"ember"]).resolve()[0]
	_check("splinter adds projectiles", spec.projectiles, 3)
	_check("leap adds chains", spec.chains, 2)
	_check("less damage multiplies", float(spec.parts[&"lightning"]), hammer.damage * 0.5 * 0.75)
	_check("ember adds fire", float(spec.parts[&"fire"]), hammer.damage * 0.5 * 0.75 * 0.2)
	var slam := _bracer([&"jotunn", &"splinter", &"reach", &"haste"]).resolve()[0]
	_check("splinter ignored on a slam", slam.ignored.size(), 1)
	_check("ignored support has no penalty", slam.hit_damage(), smash.damage * 0.9)
	_check("reach widens", slam.radius, 95.0 * 1.22)
	_check("haste shortens cooldown", slam.cooldown, smash.cooldown * 0.8)
	var flight := _bracer([&"mjolnir", &"recall", &"fang", &"oath"]).resolve()[0]
	_check("recall, fang and oath work together", [flight.returns, flight.pierces, flight.life_on_hit], [true, 2, 1.0])
	_check("each takes some damage", flight.hit_damage(), hammer.damage * 0.65 * 0.7 * 0.8)
	var sink := _bracer([&"jotunn", &"eye", &"maw", &"pyre"]).resolve()[0]
	_check("eye, maw and pyre change a slam", [sink.crit_chance, sink.pulls, sink.burning, sink.ignored.size()], [0.1, true, 0.3, 0])
	_check("and each takes some damage", sink.hit_damage(), smash.damage * 0.95 * 0.75 * 0.9)
	var sharp := _bracer([&"mjolnir", &"eye", &"maw", &"pyre"]).resolve()[0]
	_check("a thrown hammer takes the eye, not the maw or the pyre", [sharp.crit_chance, sharp.pulls, sharp.burning, sharp.ignored.size()], [0.1, false, 0.0, 2])
	_check("the new supports are carved, not known from the start", [&"eye", &"maw", &"pyre"].map(func(id: StringName) -> Array: return [RuneLibrary.find(id) != null, RuneLibrary.STARTING.has(id)]), [[true, false], [true, false], [true, false]])
	var thunder := _bracer([&"storm", &"leap", &"splinter", &"reach"]).resolve()[0]
	_check("a bolt jumps three times, and leap adds two", [thunder.chains, thunder.projectiles, thunder.ignored.size()], [5, 0, 2])
	_check("only leap takes its damage", thunder.hit_damage(), lightning.damage * 0.75)
	_check("the bolt is carved for the price of a skill", [RuneLibrary.STARTING.has(&"storm"), Saga.rune_price(RuneLibrary.find(&"storm"))], [false, Saga.SKILL_PRICE])
	var quake := _bracer([&"jotunn", &"echo", &"weight", &"rime"]).resolve()[0]
	_check("echo hits again", quake.aftershock, 0.25)
	_check("weight hits harder", float(quake.parts[&"physical"]), smash.damage * 0.9 * 1.45)
	_check("weight is slower", quake.cooldown, smash.cooldown / 0.8)
	_check("rime adds ice", float(quake.parts[&"ice"]), smash.damage * 0.9 * 1.45 * 0.12)
	var heaped := _bracer([&"jotunn", &"weight", &"rage", &"ember", &"focus"]).resolve()[0]
	var one_heavy := _bracer([&"jotunn", &"weight"]).resolve()[0]
	_check("support runes together add no more than their limit to a hit, and one alone under it is not held back",
		[is_equal_approx(heaped.hit_damage(), smash.damage * (1.0 + HunterNumbers.support_gain)), heaped.supports_held_back, heaped.parts.has(&"fire"),
			is_equal_approx(one_heavy.hit_damage(), smash.damage * 1.45), one_heavy.supports_held_back, heaped.artifacts_held_back],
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
			is_equal_approx(all_relics.hit_damage(), unladen * (1.0 + HunterNumbers.artifact_gain)), all_relics.artifacts_held_back, all_relics.supports_held_back],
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
		[is_equal_approx(side_plain, smash.damage * Growth.side_power(1)), is_equal_approx(armed.side_specs()[0].hit_damage(), side_plain * (1.0 + Growth.SIDE_GAIN_MOST)),
			armed.stat(&"damage", 1.0) > 1.0 + Growth.SIDE_GAIN_MOST],
		[true, true, true])
	for id: StringName in [&"mjolnir", &"jotunn", &"nifl"]:
		var skill := RuneLibrary.find(id)
		var fits := RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(skill))
		_check("%s has more supports than sockets" % id, fits.size() > Bracer.MAX_SOCKETS, true)
	for said: Array in [[&"mjolnir", &"recall", "Comes back"], [&"mjolnir", &"fang", "Passes through: 0 to"], [&"jotunn", &"echo", "Second hit: 0 to"],
			[&"jotunn", &"weight", "Uses a second: 0.8 to"], [&"nifl", &"oath", "Health for each enemy hit: 0 to"]]:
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
	_test_rooms()
	var first := DungeonMap.new(5)
	_check("same seed, same dungeon", first._floor, DungeonMap.new(5)._floor)
	var cell := Vector2(12.25, 30.75)
	_check("grid and ground agree", DungeonMap.to_grid(DungeonMap.to_ground(cell)).is_equal_approx(cell), true)
	# Walk a circle straight at walls from every room and check it never gets inside one.
	var inside := 0
	var walked := 0
	for room: RoomPlan.Room in first.plan.rooms:
		if not first.is_floor(room.heart()):
			continue
		walked += 1
		for i: int in 16:
			var at := DungeonMap.to_ground(Vector2(room.heart()))
			for step: int in 200:
				at = first.constrain(at + Vector2.from_angle(TAU * i / 16.0) * 8.0, 16.0)
				inside += int(first.is_blocked(at))
	_check("walls stop walkers", [inside, walked > 3], [0, true])


## The floors of a run: rooms grown from the start, the boss at the furthest end and side rooms at others.
func _test_rooms() -> void:
	_test_drawings()
	var unreachable := 0
	var twice := 0
	var drawn := {}
	var plain := 0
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
	var near_door := INF
	var shapes := {}
	var longs := 0
	var bayed := 0
	var off_floor := 0
	var least_safe := 1000
	var in_doorway := 0
	var unshown: Array[String] = []
	for map_seed: int in 60:
		# As few as a floor may have and as many as the last stages do.
		var sides := 1 + map_seed % 3
		var fights := 4 + map_seed % 5
		var map := DungeonMap.new(map_seed, sides, fights, Bare.BIOMES[map_seed % 3], 1 + map_seed / 3 % 3)
		var plan := map.plan
		var laid := plan.rooms.map(func(room: RoomPlan.Room) -> String: return room.template.name)
		longs += plan.rooms.filter(func(room: RoomPlan.Room) -> bool: return room.is_long()).size()
		bayed += int(not plan.bays.is_empty())
		for room: RoomPlan.Room in plan.rooms:
			for thing: Array in room.things:
				off_floor += int(not map.is_floor(thing[0]) or map.room_at(thing[0]) != room)
			if room.kind == RoomPlan.Kind.FIGHT:
				least_safe = mini(least_safe, map.clear_of_doors(room, Level.ENTRY_FREE).size())
			if room.has_corner():
				in_doorway += int(map.entries_of(room).any(func(entry: Vector2i) -> bool: return Vector2(entry).distance_to(room.far_corner()) < 2.0))
		# A role is missing from a floor only when none of the drawings laid on it has a set with it.
		for role: StringName in RoomPlan.SHOWN:
			var offered := plan.rooms.any(func(room: RoomPlan.Room) -> bool: return room.template.sets.any(func(one: Dictionary) -> bool: return one.values().has(role)))
			if offered and not plan.rooms.any(func(room: RoomPlan.Room) -> bool: return room.groups.any(func(group: Array) -> bool: return group[1] == role)):
				unshown.append("%d %s" % [map_seed, role])
		for name: String in laid:
			# A floor with more rooms than a realm has drawings for must take one twice.
			twice += int(laid.count(name) > 1 and fights <= 6)
			drawn[name] = true
		plain += plan.rooms.filter(func(room: RoomPlan.Room) -> bool: return room.template != null and (room.template.name == "plain" or not room.template.biomes.has(Bare.BIOMES[map_seed % 3]))).size()
		shapes[str(plan.rooms.map(func(room: RoomPlan.Room) -> Vector2i: return room.place))] = true
		sizes[plan.rooms.reduce(func(count: int, room: RoomPlan.Room) -> int: return count + room.places.size(), 0)] = true
		var field := map.distance_field(map.start)
		for i: int in field.size():
			unreachable += int(map._floor[i] == 1 and field[i] == DungeonMap.UNREACHED)
		odd_count += int(plan.of_kind(RoomPlan.Kind.FIGHT).reduce(func(count: int, room: RoomPlan.Room) -> int: return count + room.places.size(), 0) != fights or plan.of_kind(RoomPlan.Kind.SIDE).size() != sides or plan.of_kind(RoomPlan.Kind.BOSS).size() != 1)
		bad_gates += int(map.gates().size() != RoomPlan.WAY * DungeonMap.BLOCK)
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
			shut += int((not map.is_floor(room.heart()) or map.room_at(room.heart()) != room or map.room_at(room.holds()) != room))
			if room.kind == RoomPlan.Kind.SIDE or room.kind == RoomPlan.Kind.BOSS:
				bad_ends += int(plan.beside(room).size() != 1)
			if room.kind == RoomPlan.Kind.SIDE:
				bad_doors += int(not map.is_floor(Vector2i(plan.door_of(room).round())) or map.room_at(Vector2i(plan.door_of(room).round())) != null)
			elif room.kind != RoomPlan.Kind.BOSS and room.has_corner():
				bad_marks += int(not map.is_floor(Vector2i(room.far_corner().round())) or map.room_at(Vector2i(room.far_corner().round())) != room)
		for spot: Vector2i in map.room_spots():
			bad_spots += int(not map.is_floor(spot) or map.room_at(spot) == null or map.room_at(spot).kind in [RoomPlan.Kind.START, RoomPlan.Kind.SIDE, RoomPlan.Kind.BOSS])
			for door: Vector2i in map.doors_of(map.room_at(spot)) if map.room_at(spot) != null else []:
				near_door = minf(near_door, Vector2(spot).distance_to(Vector2(door)))
	_check("rooms: the dead do not wait right behind a door: %.1f cells" % near_door, near_door >= 4.0, true)
	_check("rooms: every floor cell can be reached", unreachable, 0)
	_check("rooms: as many fights and side rooms as were asked for, and one boss", odd_count, 0)
	_check("rooms: one gate to the boss", bad_gates, 0)
	_check("rooms: no way leads round in a ring", rings, 0)
	_check("rooms: he can choose his way from the first step", few_doors, 0)
	_check("rooms: side rooms and the boss are at an end", bad_ends, 0)
	_check("rooms: nothing lies further in than the boss", near_boss, 0)
	_check("rooms: each has open floor at its heart, and what a side room holds lies in it", shut, 0)
	_check("rooms: every one is laid from a drawing of its realm", plain, 0)
	_check("rooms: no drawing comes twice on a floor", twice, 0)
	_check("rooms: the floors use most of the drawings: %d" % drawn.size(), drawn.size() >= 40, true)
	_check("rooms: a crowd fits through every way", narrow, 0)
	_check("rooms: the light of a side room lies in the way to it", bad_doors, 0)
	_check("rooms: what a room is known by stands on its floor", bad_marks, 0)
	_check("rooms: the dead wait in rooms, and not where he starts nor in a side room", bad_spots, 0)
	_check("rooms: each has floor out of reach of every door for the dead to wait on: %d cells" % least_safe, least_safe >= 20, true)
	_check("rooms: what a room is known by never stands in a doorway", in_doorway, 0)
	_check("rooms: no two floors alike", shapes.size(), 60)
	_check("rooms: some floors have a long room, two places wide: %d" % longs, longs >= 5 and longs <= 40, true)
	_check("rooms: some ways have bays beside them: %d" % bayed, bayed >= 20, true)
	_check("rooms: what a drawing has standing in a room stands on its floor", off_floor, 0)
	_check("rooms: every kind of group waits somewhere on a floor whose drawings have it: %s" % [unshown], unshown.is_empty(), true)
	# What a hunt has had comes last.
	var had: Array[String] = ["barrow_pillared_hall", "barrow_grave_rows", "arena_barrow_ring", "start_landing"]
	var again := 0
	var taught_wrong := 0
	var taught := {}
	for map_seed: int in 20:
		again += DungeonMap.new(map_seed, 2, 5, Biome.Kind.BARROW, 1, had).plan.drawings().filter(func(drawing: String) -> bool: return had.has(drawing)).size()
		var first := DungeonMap.new(map_seed, 2, 5, Biome.Kind.BARROW, 1, [], true).plan
		for room: RoomPlan.Room in first.of_kind(RoomPlan.Kind.FIGHT):
			taught_wrong += int(room.template.teaches != clampi(room.far, 1, RoomPlan.TEACH_FAR) or room.is_long())
			if room.far == 1:
				taught[room.template.name] = true
	_check("rooms: a drawing the hunt has had does not come again while others fit", again, 0)
	_check("rooms: the rooms of the first lessons are the same for everyone: %s" % [taught.keys()], taught_wrong == 0 and taught.size() <= 2, true)
	_check("rooms: and come nowhere else", RoomTemplate.all().filter(func(one: RoomTemplate) -> bool: return one.teaches > 0).any(func(one: RoomTemplate) -> bool: return drawn.has(one.name)), false)
	_check("rooms: small floors and large", sizes.has(7) and sizes.has(13), true)
	_check("rooms: same seed, same rooms", DungeonMap.new(9)._floor == DungeonMap.new(9)._floor, true)
	_check("rooms: another realm, other rooms", DungeonMap.new(9)._floor != DungeonMap.new(9, 2, 5, Biome.Kind.ICE)._floor, true)


## The drawings rooms are laid from (data/rooms): each can be played, and there is one for every room a floor can ask for.
func _test_drawings() -> void:
	var all := RoomTemplate.all()
	var wrong: Array[String] = []
	for one: RoomTemplate in all:
		for problem: String in one.problems():
			wrong.append("%s: %s" % [one.name, problem])
	_check("drawings: every one can be played: %s" % [wrong], wrong.is_empty(), true)
	_check("drawings: the plain room that stands in for a missing one can be played", RoomTemplate.SIZES.all(func(size: StringName) -> bool: return RoomTemplate.plain(size).problems().is_empty()), true)
	var few: Array[String] = []
	var missing: Array[String] = []
	for realm: Biome.Kind in Bare.BIOMES:
		for in_round: int in [1, 2, 3]:
			var here := all.filter(func(one: RoomTemplate) -> bool: return one.fits(realm, in_round))
			for size: StringName in RoomTemplate.SIZES:
				var of_size := here.filter(func(one: RoomTemplate) -> bool: return one.size == size)
				of_size = of_size.filter(func(one: RoomTemplate) -> bool: return one.teaches == 0)
				if of_size.size() < {&"start": 2, &"side": 4, &"fight": 7, &"great": 2, &"long": 2, &"boss": 2}[size]:
					few.append("%s %d %s" % [realm, in_round, size])
				# Every set of sides a way can come in from: one for a side room, two at least for a start.
				for sides: int in range(1, 16):
					var needed: Array[Vector2i] = []
					for i: int in 4:
						if sides & (1 << i):
							needed.append(RoomTemplate.SIDES[i] * RoomTemplate.HALF)
					if (size == &"side" or size == &"boss") and needed.size() != 1 or size == &"start" and needed.size() < 2:
						continue
					# A long room has a way in wherever one can come, so it lies on any two places.
					if size == &"long":
						needed.clear()
						for side: Vector2i in RoomTemplate.SIDES:
							needed.append_array(RoomTemplate.doors_on(side, Vector2i(RoomTemplate.LONG / 2, RoomTemplate.HALF)))
						if of_size.any(func(one: RoomTemplate) -> bool: return one.turns_for(needed, Vector2i(RoomTemplate.LONG / 2, RoomTemplate.HALF)).is_empty() or one.turns_for([] as Array[Vector2i], Vector2i(RoomTemplate.HALF, RoomTemplate.LONG / 2)).is_empty()):
							missing.append("%s %d long" % [realm, in_round])
						break
					if not of_size.any(func(one: RoomTemplate) -> bool: return not one.turns_for(needed).is_empty()):
						missing.append("%s %d %s %s" % [realm, in_round, size, needed])
	_check("drawings: enough of each size in every realm and round: %s" % [few], few.is_empty(), true)
	_check("drawings: one for every set of doors: %s" % [missing], missing.is_empty(), true)
	var good := {"size": "fight", "doors": "NE", "sets": [{"1": "horde", "2": "ranged"}], "rows": [
		"###.....###", "###.....###", "###..1..###", "###.....###", "###........", "###...~....", "###........", "###.....2..", "###........", "###########", "###########"]}
	good["things"] = {"B": "brazier"}
	var bellows := RoomTemplate.read("test", JSON.stringify(good))
	_check("drawings: a good one has nothing wrong", bellows.problems(), [])
	var lies := {}
	for turn: int in RoomTemplate.TURNS:
		lies[bellows.grid(turn).marks] = true
	_check("drawings: one that is the same from no two sides lies eight ways", lies.size(), 8)
	_check("drawings: its doors turn with it", [bellows.doors_turned(1), bellows.doors_turned(4)], [[Vector2i.RIGHT * 5, Vector2i.DOWN * 5] as Array[Vector2i], [Vector2i.UP * 5, Vector2i.LEFT * 5] as Array[Vector2i]])
	_check("drawings: it is turned so that the ways come in where it has doors", [bellows.turns_for([Vector2i.LEFT * 5, Vector2i.DOWN * 5]).size(), bellows.turns_for([Vector2i.LEFT * 5, Vector2i.RIGHT * 5]).size(), bellows.turns_for([Vector2i.UP * 5]).size()], [2, 0, 4])
	_check("drawings: its marks turn with it", bellows.points_of("1", 2), [Vector2i(0, 3)] as Array[Vector2i])
	# What is wrong with a drawing is said: each of these changes one thing in the good one.
	var faults: Dictionary[String, Callable] = {
		"a part of its floor cannot be reached": func(rows: Array) -> void: rows[9] = "#.#########",
		"the way in from N does not come to floor": func(rows: Array) -> void: rows[0] = "###.o...###",
		"mud or spikes within": func(rows: Array) -> void: rows[1] = "###.~...###",
		"mud or spikes against rock": func(rows: Array) -> void: rows[5] = "###~.......",
		"group 1 stands within": func(rows: Array) -> void: rows[1] = "###..1..###",
		"group 1 stands in two places": func(rows: Array) -> void: rows[3] = "###..1..###",
		"rock inside the room is drawn as o": func(rows: Array) -> void: rows[6] = "###..#.....",
		"no mark is": func(rows: Array) -> void: rows[3] = "###..?..###",
		"A stands for nothing": func(rows: Array) -> void: rows[6] = "###....A...",
		"a thing has open floor all around it": func(rows: Array) -> void: rows[8] = "###...B....",
		"a thing stands within": func(rows: Array) -> void: rows[1] = "###..B..###",
		"a fight drawing is 11 rows": func(rows: Array) -> void: rows.pop_back(),
		"the way in from E has floor beside it": func(rows: Array) -> void:
			rows[2] = "###..1....#"
			rows[3] = "###.......#"
			rows[4] = "###.....###"
			rows[5] = "###...~.###"
			rows[6] = "###.....###",
	}
	var unseen: Array[String] = []
	for fault: String in faults:
		var bad := good.duplicate(true)
		faults[fault].call(bad.rows)
		if not RoomTemplate.read("bad", JSON.stringify(bad)).problems().any(func(problem: String) -> bool: return problem.begins_with(fault)):
			unseen.append(fault)
	for change: Array in [["sets", [{"1": "horde"}], "a set of a fight room has 2 groups"], ["sets", [{"1": "horde", "3": "horde"}], "a set names group 3"], ["sets", [{"1": "horde", "2": "giants"}], "no group is called giants"],
			["size", "side", "nobody waits in a room of this size"], ["biomes", ["swamp"], "no biome is called swamp"], ["doors", "NX", "no side is called X"],
			["doors", "N2E", "side N has no door 2"], ["things", {"B": "throne"}, "no thing is called throne"], ["weight", 0, "its weight is more than nothing"],
			["teaches", 1, "mud and spikes lie only where the dead wait, and not in a lesson"], ["size", "boss", "nobody waits in a room of this size"]]:
		var bad := good.duplicate(true)
		bad[change[0]] = change[1]
		if not RoomTemplate.read("bad", JSON.stringify(bad)).problems().any(func(problem: String) -> bool: return problem.begins_with(change[2])):
			unseen.append(change[2])
	_check("drawings: what is wrong with one is said: %s" % [unseen], unseen.is_empty(), true)
	var long := RoomTemplate.named("barrow_processional")
	_check("drawings: a long room has two doors on each long side, and lies along or across", [long.doors.size(), long.turns_for([Vector2i(-7, -5), Vector2i(12, 0)], Vector2i(12, 5)).size(), long.turns_for([Vector2i(5, -7), Vector2i(0, 12)], Vector2i(5, 12)).size()], [6, 4, 4])
	var arena := RoomTemplate.read("arena", JSON.stringify({"size": "boss", "rows": RoomTemplate.plain(&"boss").rows}))
	arena.rows[5] = ".......o..."
	_check("drawings: nothing stands in the middle of an arena", arena.problems().any(func(problem: String) -> bool: return problem.begins_with("the middle of an arena is open floor")), true)
	var ways := WayTemplate.all()
	var bad_ways: Array[String] = []
	for way: WayTemplate in ways:
		for problem: String in way.problems():
			bad_ways.append("%s: %s" % [way.name, problem])
	_check("drawings: every way can be walked: %s" % [bad_ways], bad_ways.is_empty() and ways.size() >= 4, true)
	_check("drawings: a way keeps its three blocks open", WayTemplate.read("bad", JSON.stringify({"rows": ["###", "...", ".#.", "...", "###"]})).problems().size(), 1)
	# The dice choose by weight: one of weight 3 beside one of weight 1 comes three times in four.
	var heavy := RoomTemplate.plain(&"fight")
	heavy.weight = 3.0
	var light := RoomTemplate.plain(&"fight")
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var times := 0
	for i: int in 400:
		times += int(RoomPlan._pick([heavy, light], dice) == heavy)
	_check("drawings: the dice choose by weight: %d of 400" % times, times > 270 and times < 330, true)


## Open cells in a row through `cell`.
func _width(map: DungeonMap, cell: Vector2i, along: Vector2i) -> int:
	var width := 1
	for way: int in [-1, 1]:
		var at := cell + along * way
		while map.is_floor(at):
			width += 1
			at += along * way
	return width


func _test_inventory() -> void:
	var bag := Inventory.new()
	_check("he starts with the hammer only", bag.owned_runes(), [&"mjolnir"] as Array[StringName])
	bag.take_rune(Loot.of_rune(RuneLibrary.find(&"mjolnir")))
	_check("repeat rune levels up", bag.bracer.sockets[0].level, 2)
	_check("levels add damage", bag.bracer.resolve()[0].hit_damage(), RuneLibrary.find(&"mjolnir").damage * 1.15)
	bag.take_rune(Loot.of_rune(RuneLibrary.find(&"splinter")))
	_check("a skill he finds destroys the one he casts and keeps its supports", [bag.take_rune(Loot.of_rune(RuneLibrary.find(&"jotunn"))), bag.owned_runes()], ["%s replaces %s" % [RuneLibrary.find(&"jotunn").title, RuneLibrary.find(&"mjolnir").title], [&"jotunn", &"splinter"] as Array[StringName]])
	var relics := Inventory.new()
	relics.bracer.sockets[0] = RuneLibrary.find(&"mjolnir")
	var thrown_before := relics.bracer.boons.size()
	var first := relics.take_artifact(&"gungnir")
	var again := relics.take_artifact(&"gungnir")
	_check("an artifact is taken once, for good, and his skills have it at once",
		[first, again, relics.artifacts.held, relics.bracer.boons.size() - thrown_before],
		["Gungnir's Splinter is yours", "", [&"gungnir"] as Array[StringName], 2])
	relics.take_artifact(&"megingjord")
	_test_choice()
	_test_open_floor()
	_check("one that touches him and not his skills counts too", relics.stat(&"max_health", 100.0), 120.0)
	var left := relics.artifacts.open([&"coal"] as Array[StringName])
	_check("no pick offers one he holds, one already in it, or one the game leaves out", [left.has(&"gungnir"), left.has(&"coal"), Artifacts.LEFT_OUT.any(left.has), left.has(&"whetstone")], [false, false, false, true])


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
	var build := _bracer([&"mjolnir", &"jotunn", &"splinter", &"reach"])
	_check("the card shows what a support changes", BuildText.rune(build.sockets[2], 2, build).contains("Thrown at once: 1 to"), true)
	_check("the card warns about a useless support", BuildText.rune(RuneLibrary.find(&"splinter"), 1, _bracer([&"jotunn", &"splinter"])).contains("Does nothing here"), true)
	for id: StringName in RuneArt.PICTURES:
		var rows: Array = RuneArt.PICTURES[id]
		_check("picture of %s is square" % id, rows.size() == RuneArt.SIDE and rows.all(func(row: String) -> bool: return row.length() == RuneArt.SIDE), true)
	var relic_pictures := {}
	for relic_row: Array in Artifacts.ALL:
		relic_pictures["".join(RuneArt.PICTURES.get(StringName("relic_%s" % relic_row[0]), []))] = true
	_check("every artifact has a picture of its own, and no two are alike", [relic_pictures.size(), relic_pictures.has("")], [Artifacts.ALL.size(), false])
	var row_dice := RandomNumberGenerator.new()
	row_dice.seed = 5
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
	var known_before := RuneLibrary.known
	var main_before := RuneLibrary.main
	RuneLibrary.know([])
	RuneLibrary.choose(&"")
	var sleep_dice := RandomNumberGenerator.new()
	sleep_dice.seed = 21
	var hammer := RuneLibrary.find(&"mjolnir")
	var offered := Loot.rune_choices(hammer, [&"mjolnir"] as Array[StringName], sleep_dice)
	var offered_ids: Array[StringName] = []
	for loot: Loot in offered:
		if not offered_ids.has(loot.rune.id):
			offered_ids.append(loot.rune.id)
	_check("a pick of runes offers three supports, each another, each one that feeds his skill",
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
	RuneLibrary.know(known_before)
	RuneLibrary.choose(main_before)
	var prize_dice := RandomNumberGenerator.new()
	prize_dice.seed = 4
	var hungry_dice := RandomNumberGenerator.new()
	hungry_dice.seed = 9
	var orb_dice := RandomNumberGenerator.new()
	orb_dice.seed = 31
	var one_held := Artifacts.new()
	var grown: Array = []
	for new_one: Array in [[&"draupnir", &"pickup"], [&"cloak", &"dodge_length"], [&"tail", &"dodge_recharge"]]:
		one_held.held = [new_one[0]]
		grown.append(roundi(StatMod.total(100.0, new_one[1], one_held.mods(), [])))
	_check("the ring widens his reach for pickups, the cloak his dodge, and the tail brings dodges back sooner", grown, [160, 115, 115])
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
	_check("an enemy drawn over the hunter hides him: just in front, not behind, beside or far in front",
		[Draugr.covers(Vector2(10, 30), Vector2.ZERO), Draugr.covers(Vector2(10, -30), Vector2.ZERO), Draugr.covers(Vector2(80, 30), Vector2.ZERO), Draugr.covers(Vector2(0, 200), Vector2.ZERO)],
		[true, false, false, false])
	_check("a pile over the hunter is thinned together, each one thinner the more there are, down to a floor",
		[Draugr.cover_alpha(1), Draugr.cover_alpha(2) < Draugr.cover_alpha(1), Draugr.cover_alpha(3) < Draugr.cover_alpha(2), Draugr.cover_alpha(40)],
		[Draugr.COVER_ALPHA, true, true, Draugr.COVER_FLOOR])
	_check("a bigger enemy hides the hunter from further off",
		[Draugr.covers(Vector2(60, 30), Vector2.ZERO), Draugr.covers(Vector2(60, 30), Vector2.ZERO, 1.6)], [false, true])
	var newer := Inventory.new()
	var dodges_before := newer.stat(&"dodges", 1.0)
	for id: StringName in [&"bristle", &"spur", &"nail", &"ash"]:
		newer.artifacts.take(id)
	_check("the four newer artifacts give a dodge, speed, bursting dead and fire behind a dodge",
		[newer.stat(&"dodges", 1.0) - dodges_before, is_equal_approx(newer.stat(&"move_speed", 100.0), 106.0), newer.stat(&"explode", 0.0), newer.stat(&"fire_trail", 0.0)],
		[1.0, true, 0.08, 0.25])
	var volley: SkillSpec = _bracer([&"mjolnir", &"volley"]).resolve()[0]
	var volley_plain: SkillSpec = _bracer([&"mjolnir"]).resolve()[0]
	var tide: SkillSpec = _bracer([&"jotunn", &"tide"]).resolve()[0]
	var tide_plain: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	var fork: SkillSpec = _bracer([&"storm", &"fork"]).resolve()[0]
	var fork_plain: SkillSpec = _bracer([&"storm"]).resolve()[0]
	_check("the three two-fold supports each give both of their things, for less damage",
		[volley.projectiles - volley_plain.projectiles, volley.pierces - volley_plain.pierces, float(volley.parts[&"lightning"]) < float(volley_plain.parts[&"lightning"]),
		is_equal_approx(tide.radius, tide_plain.radius * 1.12), tide.cooldown < tide_plain.cooldown, fork.chains - fork_plain.chains, is_equal_approx(fork.crit_chance - fork_plain.crit_chance, 0.08),
		[volley.ignored.size(), tide.ignored.size(), fork.ignored.size()]],
		[1, 1, true, true, true, 1, true, [0, 0, 0]])
	var fire_hit := float(RuneLibrary.find(&"surtr").damage)
	var fire_whole := fire_hit * (1.0 + Ailments.BURN_FRACTION * Ailments.BURN_DURATION)
	_check("the fire slam's hit and its burning together come to a little more than the Jötunn's blow, never to half as much again",
		[fire_whole > RuneLibrary.find(&"jotunn").damage, fire_whole <= RuneLibrary.find(&"jotunn").damage * 1.25], [true, true])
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
	var focus: SkillSpec = _bracer([&"jotunn", &"focus"]).resolve()[0]
	var slam_plain: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	var mercy: SkillSpec = _bracer([&"storm", &"mercy"]).resolve()[0]
	var kiss: SkillSpec = _bracer([&"storm", &"kiss"]).resolve()[0]
	var storm_plain: SkillSpec = _bracer([&"storm"]).resolve()[0]
	_check("Vidar's Heel makes a blast small and hard, Eir's Mercy heals and hastens, Hel's Kiss adds ice and crit, and none is ignored where it fits",
		[is_equal_approx(focus.radius, slam_plain.radius * 0.8), focus.hit_damage() > slam_plain.hit_damage() * 1.2, mercy.life_on_hit, mercy.cooldown < storm_plain.cooldown,
			is_equal_approx(kiss.crit_chance - storm_plain.crit_chance, 0.05), kiss.parts.has(&"ice"),
			[focus.ignored.size(), mercy.ignored.size(), kiss.ignored.size()], _bracer([&"mjolnir", &"focus"]).resolve()[0].ignored.size()],
		[true, true, 1.0, true, true, true, [0, 0, 0], 1])
	_check("a spear leaves a thin wake, a hammer its broad streak",
		[Hammer.trail_width(RuneLibrary.find(&"hrim")) < Hammer.trail_width(RuneLibrary.find(&"mjolnir")), Hammer.trail_width(RuneLibrary.find(&"mjolnir"))], [true, 16.0])
	var spiteful: SkillSpec = _bracer([&"jotunn", &"spite"]).resolve()[0]
	var glaring: SkillSpec = _bracer([&"jotunn", &"glare"]).resolve()[0]
	var spite_bare: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	_check("Loki's Spite adds fire and lightning, Sól's Glare fire and a keen edge, each for a little less, and both have pictures of their own",
		[spiteful.parts.has(&"fire"), spiteful.parts.has(&"lightning"), is_equal_approx(spiteful.hit_damage(), spite_bare.hit_damage() * 0.92 * 1.2),
			glaring.parts.has(&"fire"), is_equal_approx(glaring.crit_chance, spite_bare.crit_chance + 0.05), is_equal_approx(glaring.hit_damage(), spite_bare.hit_damage() * 0.95 * 1.08),
			RuneArt.PICTURES.has(&"spite"), RuneArt.PICTURES.has(&"glare"), RuneArt.PICTURES[&"spite"] != RuneArt.PICTURES[&"ember"]],
		[true, true, true, true, true, true, true, true, true])
	var quick: SkillSpec = _bracer([&"jotunn", &"gold"]).resolve()[0]
	var heavy: SkillSpec = _bracer([&"jotunn", &"rage"]).resolve()[0]
	var bare: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	_check("Sif's Gold is quick and keen for less, Modi's Rage slow and heavy, and both have pictures",
		[quick.cooldown < bare.cooldown, quick.crit_chance > bare.crit_chance, quick.hit_damage() < bare.hit_damage(),
			is_equal_approx(heavy.hit_damage(), bare.hit_damage() * 1.25), heavy.cooldown > bare.cooldown, RuneArt.PICTURES.has(&"gold"), RuneArt.PICTURES.has(&"rage")],
		[true, true, true, true, true, true, true])
	var stone_order := Cards.runes()
	var first_support := stone_order.find(stone_order.filter(func(rune: Rune) -> bool: return not rune.is_skill())[0])
	_check("the collection has the skills first, and every rune a hunt has a use for",
		[stone_order.size() == RuneLibrary.all().size() - Bare.NO_RUNES.size(), stone_order.slice(0, first_support).all(func(rune: Rune) -> bool: return rune.is_skill()),
			stone_order.slice(first_support).any(func(rune: Rune) -> bool: return rune.is_skill()), stone_order[first_support - 1].id],
		[true, true, false, &"hrim"])
	var blast_bag := Inventory.new()
	blast_bag.artifacts.held.assign([&"scale", &"cinder"])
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
	var with_errand: SkillSpec = _bracer([&"storm", &"errand"]).resolve()[0]
	var bare_bolt: SkillSpec = _bracer([&"storm"]).resolve()[0]
	_check("three more supports for skills that jump: they feed the bolt and the hammer and not the slam, each has a picture, and the errand's three jumps come at a price",
		[jumpers.all(func(rune: Rune) -> bool: return rune != null and rune.supports(bolt) and rune.supports(hammer) and not rune.supports(slam) and RuneArt.PICTURES.has(rune.id)),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(bolt)).size(),
			with_errand.chains - bare_bolt.chains, is_equal_approx(with_errand.hit_damage(), bare_bolt.hit_damage() * 0.7)],
		[true, 20, 3, true])
	var ice_spear := RuneLibrary.find(&"hrim")
	var thrown: Array[Rune] = []
	for thrown_id: StringName in [&"ullr", &"barb", &"hail"]:
		thrown.append(RuneLibrary.find(thrown_id))
	var with_hail: SkillSpec = _bracer([&"mjolnir", &"hail"]).resolve()[0]
	var bare_hammer: SkillSpec = _bracer([&"mjolnir"]).resolve()[0]
	_check("three more supports for what is thrown: they feed the spear and the hammer and not the slam or the bolt, each has a picture, and the hail's three more come at more than half the damage",
		[thrown.all(func(rune: Rune) -> bool: return rune != null and rune.supports(ice_spear) and rune.supports(hammer) and not rune.supports(slam) and not rune.supports(bolt) and RuneArt.PICTURES.has(rune.id)),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(ice_spear)).size(),
			with_hail.projectiles - bare_hammer.projectiles, is_equal_approx(with_hail.hit_damage(), bare_hammer.hit_damage() * 0.4)],
		[true, 22, 3, true])
	var frost_burst := RuneLibrary.find(&"nifl")
	var blasts: Array[Rune] = []
	for blast_id: StringName in [&"quake", &"well", &"gale"]:
		blasts.append(RuneLibrary.find(blast_id))
	var with_gale: SkillSpec = _bracer([&"jotunn", &"gale"]).resolve()[0]
	var bare_slam: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	_check("three more supports for blasts: they feed the slam and the frost burst and not the hammer or the bolt, each has a picture, and the gale's width comes at a price",
		[blasts.all(func(rune: Rune) -> bool: return rune != null and rune.supports(slam) and rune.supports(frost_burst) and not rune.supports(hammer) and not rune.supports(bolt) and RuneArt.PICTURES.has(rune.id)),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.supports(slam)).size(),
			is_equal_approx(with_gale.radius, bare_slam.radius * 1.12), is_equal_approx(with_gale.hit_damage(), bare_slam.hit_damage() * 0.9)],
		[true, 24, true, true])
	var claim := RuneLibrary.find(&"claim")
	var claim_bracer := _bracer([&"jotunn", &"claim"])
	var with_claim: SkillSpec = claim_bracer.resolve()[0]
	var no_claim: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	_check("Hel's Claim feeds every kind of skill, has a picture, and makes a skill slay what it leaves under 8% health for a tenth less damage, which its card says",
		[claim != null and RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.is_skill()).all(func(rune: Rune) -> bool: return claim.supports(rune)), RuneArt.PICTURES.has(&"claim"),
			is_equal_approx(with_claim.cull, 0.08), is_zero_approx(no_claim.cull), is_equal_approx(with_claim.hit_damage(), no_claim.hit_damage() * 0.9),
			"\n".join(BuildText.skill(claim_bracer.sockets[0], 0, claim_bracer)).contains("Slays enemies left under 8% health")],
		[true, true, true, true, true, true])
	var lance := RuneLibrary.find(&"lance")
	var lance_plain: SkillSpec = _bracer([&"lance"]).resolve()[0]
	var lance_fang: SkillSpec = _bracer([&"lance", &"fang"]).resolve()[0]
	var lance_leap: SkillSpec = _bracer([&"lance", &"leap"]).resolve()[0]
	_check("Gungnir's Flight is a seventh skill: a physical spear that passes through nobody with no support and 2 with one, does not leap, costs what a skill costs, and has a picture",
		[lance != null and lance.is_skill(), lance.shape, lance.element, Hammer.is_spear(lance), lance_plain.pierces, lance_fang.pierces, lance_leap.chains, lance_leap.ignored.size(),
			Saga.rune_price(lance) == Saga.rune_price(RuneLibrary.find(&"hrim")), RuneArt.PICTURES.has(&"lance"), RuneLibrary.STARTING.has(&"lance"),
			RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.is_skill()).size(), RuneLibrary.find(&"hrim").pierces],
		[true, Rune.Shape.PROJECTILE, &"physical", true, 0, 2, 0, 1, true, true, false, 7, 0])
	_check("a pick holds nothing that the shape of his skill cannot use: more thrown is for a throw, leaps for a throw or a bolt, a blast's for a blast",
		[&"mjolnir", &"jotunn", &"storm"].map(func(skill: StringName) -> Array: return [&"gungnir", &"claw", &"scale", &"cinder", &"net", &"grip"].filter(func(id: StringName) -> bool: return Artifacts.fits(id, [skill] as Array[StringName]))),
		[[&"gungnir", &"claw", &"grip"], [&"scale", &"cinder", &"net"], [&"claw"]])
	var corner_view := HoardView.new()
	corner_view.choice = Choice.new(Inventory.new(), [] as Array[Loot])
	var corner := func(id: StringName) -> String: return corner_view.corner_of(Loot.of_rune(RuneLibrary.find(id)))[0]
	_check("a pick's card says what a rune means for what he carries: a new skill replaces his, one he has levels up, a support that would not feed it says so",
		[corner.call(&"jotunn"), corner.call(&"mjolnir"), corner.call(&"tide"), corner.call(&"leap"), corner_view.corner_of(Loot.of_artifact(&"whetstone"))[0]],
		["Replaces your skill", "Levels up yours", "Doesn't fit your skill", "Support rune", "Artifact"])
	corner_view.free()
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
	var sided_none := Growth.new()
	sided_none.waiting = 1
	sided_none.take(Growth.SIDE_BASE + 99)
	_check("the first level offers a side weapon as its last card, never his main rune; it rises to level %d and no further, and he holds %d at most" % [Growth.SIDE_MOST, Growth.SIDE_CAP],
		[side_first.size(), side_first[0] < Growth.RISES.size(), side_first[1] < Growth.RISES.size(), Growth.is_side(side_one), Growth.side_rune(side_one).id != &"mjolnir",
			not sided.side_offers().has(Growth.SIDE_BASE), sided.held(side_one), sided.taken.size() == side_full + 1, sided.sides(), sided.side_offers(), sided.taken.size(),
			sided_none.taken.size(), sided.mods().size(),
			side_second_words.contains("35%") and side_second_words.contains("25%")],
		[3, true, true, true, true, true, Growth.SIDE_MOST, true, [side_one, side_other] as Array[int], (range(Growth.SIDE_BASE, Growth.SIDE_BASE + Growth.SIDE.size()).filter(func(rise: int) -> bool: return rise != Growth.SIDE_BASE and rise != side_one and not Bare.NO_RUNES.has(Growth.side_rune(rise).id))) as Array[int], Growth.SIDE_MOST + 1,
			0, 0, true])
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
	var rare_damage := 0.0
	for mod: StatMod in rare_bag.mods():
		if mod.stat == Growth.RISES[0][2]:
			rare_damage = mod.value
	_check("a rise is offered common most often, rarer ones less and less, and luck brings more of them; the same hunt rolls the same: %s, lucky %s" % [tiers_seen, lucky_seen],
		[tiers_seen[0] > tiers_seen[1], tiers_seen[1] > tiers_seen[2], tiers_seen[2] > tiers_seen[3], tiers_seen[3] > 0, lucky_seen[0] < tiers_seen[0], lucky_seen[3] > tiers_seen[3], tier_same],
		[true, true, true, true, true, true, true])
	_check("a rarer rise is worth more of the same: an epic one twice, a legendary one three times, and a rarity that does not exist is not taken",
		[rare_bag.taken, rare_bag.held(0), is_equal_approx(rare_bag.worth(0), 3.0), is_equal_approx(rare_damage, float(Growth.RISES[0][4]) * 3.0), is_equal_approx(rare_bag.worth(1), 3.0),
			rare_bag.waiting, Growth.title(2000) == Growth.RISES[0][0], rare_bag.words(2000), rare_bag.words(1000), Growth.tier(3001), Growth.kind(3001),
			LevelView.held_text(2000, 2, 3.0), StatMod.scaled("Skills are 3% faster", 1.5)],
		[[0, 2000, 3001] as Array[int], 2, true, true, true, 1, true, StatMod.scaled(Growth.RISES[0][1], 2.0), StatMod.scaled(Growth.RISES[0][1], 1.5), 3, 1,
			"Now %s, with this %s." % [StatMod.times(Growth.RISES[0][1], 3.0), StatMod.times(Growth.RISES[0][1], 5.0)], "Skills are 4.5% faster"])
	var redeal := Growth.new()
	redeal.hunt = 9
	redeal.taken.append(0)
	redeal.waiting = 2
	var dealt: Array = [redeal.offer()]
	while redeal.reroll():
		dealt.append(redeal.offer())
	var before_skip := redeal.level()
	redeal.take(Growth.SKIP)
	_check("he may have a level's cards dealt anew %d times a run and no more, and each deal differs; a skipped level counts as a level, gives no rise and a part of the way to the next" % Growth.REROLLS,
		[dealt.size() - 1, redeal.rerolls_left(), dealt.all(func(one: Array) -> bool: return dealt.count(one) == 1), redeal.level(), redeal.waiting, redeal.mods().size(), redeal.xp],
		[Growth.REROLLS, 0, true, before_skip, 1, 1, roundi(Growth.need(before_skip) * Growth.SKIP_SHARE)])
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
	var evo_lone := Growth.new()
	evo_lone.waiting = 10
	for again: int in Growth.SIDE_MOST:
		evo_lone.take(Growth.SIDE_BASE + 1)
	_check("a side weapon at its highest level evolves at a chest when he holds its rise, and not before or without it: %s becomes %s, hits %d%% as hard and waits less; once only, and his level stays" % [Growth.side_rune(Growth.SIDE_BASE + 1).title, evo.side_title(Growth.SIDE_BASE + 1), roundi(Growth.EVOLVED_POWER * 100.0)],
		[evo_young, evo_ripe, evo_was, evo.is_evolved(Growth.SIDE_BASE + 1), evo.side_title(Growth.SIDE_BASE + 1), evo.ripe(), evo.evolve(), evo.level() == evo_level,
			is_equal_approx(evo_after.hit_damage(), evo_before.hit_damage() * Growth.EVOLVED_POWER / Growth.side_power(Growth.SIDE_MOST)), is_equal_approx(evo_after.cooldown, evo_before.cooldown * Growth.EVOLVED_WAIT),
			evo_lone.ripe(), Growth.evolves_with(Growth.SIDE_BASE + 1), evo_words.contains("Evolves with %s." % Growth.RISES[7][0]),
			Growth.EVOLVED.size() == Growth.SIDE.size()],
		[-1, Growth.SIDE_BASE + 1, Growth.SIDE_BASE + 1, true, "Ymir's Fist", -1, -1, true, true, true, -1, 0, true, true])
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
	# Hunts as the log holds them: [outcome, stage, seconds of fighting, seconds since the last one ended].
	var keen: Array[Dictionary] = []
	var claw_bag := Artifacts.new()
	claw_bag.take(&"claw")
	claw_bag.take(&"bargain")
	var claw_mods := claw_bag.mods()
	_check("two more artifacts with a price: a wider leap that hits softer, and worthier shards that leave him open; a leap is no use to a blast",
		[claw_mods.size(), Artifacts.touches(&"claw", &"chains"), Artifacts.touches(&"claw", &"damage"), Artifacts.touches(&"bargain", &"shard_worth"), Artifacts.touches(&"bargain", &"damage_taken"),
			Artifacts.fits(&"claw", [&"mjolnir"] as Array[StringName]), Artifacts.fits(&"claw", [&"surtr"] as Array[StringName]), Artifacts.fits(&"bargain", [&"surtr"] as Array[StringName]),
			RuneArt.PICTURES.has(&"relic_claw"), RuneArt.PICTURES.has(&"relic_bargain")],
		[4, true, true, true, true, true, false, true, true, true])
	var differs := false
	var sparked: SkillSpec = _bracer([&"jotunn", &"spark"]).resolve()[0]
	var unsparked: SkillSpec = _bracer([&"jotunn"]).resolve()[0]
	_check("Magni's Spark adds lightning and a keen edge for a little less damage, and has a picture of its own",
		[sparked.parts.has(&"lightning"), is_equal_approx(sparked.crit_chance, unsparked.crit_chance + 0.05),
			is_equal_approx(sparked.hit_damage(), unsparked.hit_damage() * 0.95 * 1.08), RuneArt.PICTURES.has(&"spark"),
			RuneArt.PICTURES[&"spark"] != RuneArt.PICTURES[&"flash"], RuneLibrary.all().filter(func(rune: Rune) -> bool: return not rune.is_skill()).size()],
		[true, true, true, true, true, 36])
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
	var fifth := RuneLibrary.find(&"haste")
	_check("a fifth support opens nothing: it takes the place of one he has", [bag.opens_socket(fifth), bag.open_socket_for(fifth), bag.swap_choices(fifth).size()], [false, -1, 4])
	_check("nor does one he has: it grows", bag.opens_socket(RuneLibrary.find(&"reach")), false)


func _test_crits() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var keen := Inventory.new()
	keen.artifacts.take(&"tyr_hand")
	keen.saga.boons.ranks[8] = 2
	_check("Tyr's Hand and the well both sharpen his eye", snappedf(keen.stat(&"crit_chance", 0.0), 0.001), 0.14)
	_check("a critical hit lands twice as hard", Casting.crit_parts({&"physical": 10.0, &"fire": 2.0}), {&"physical": 20.0, &"fire": 4.0})


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The collection teaches its cards once after a first hunt, and never one whose save is from before the lesson.
func _test_card_lesson() -> void:
	var path := "user://test_lesson_%d.json" % OS.get_process_id()
	var old := Saga.new()
	old.met.assign(["lesson: fall", "Spearmen"])
	_check("a save from before the lesson owes none", old.owes_cards_lesson(), false)
	old.owe_cards_lesson()
	old.owe_cards_lesson()
	SaveFile.write(path, old)
	var again := Saga.new()
	var read := again.open(path)
	_check("one that is owed is owed once, and still after the game was closed", [read, again.owes_cards_lesson(), again.met.count(Saga.CARDS_OWED)], [SaveFile.Result.LOADED, true, 1])
	again.end_cards_lesson()
	var third := Saga.new()
	third.open(path)
	_check("once given it is gone for good, and the rest he was told stays", [third.owes_cards_lesson(), third.met], [false, ["lesson: fall", "Spearmen"] as Array[String]])
	DirAccess.remove_absolute(path)
	RuneLibrary.know([])

	var told := Saga.new()
	told.met.assign(["Spearmen", Saga.SIDE + "nifl", "lesson: fall"])
	told.owe_cards_lesson()
	told.forget_met()
	SaveFile.write(path, told)
	var later := Saga.new()
	later.open(path)
	var his := Cards.new(later)
	_check("hints asked for again are all told anew, and no card turns face down, also after the game was closed",
		[later.met.size(), later.owes_cards_lesson(), his.has_met("Spearmen"), his.has_held(&"nifl"), his.has_met("Archers"), later.meet("Spearmen")], [0, false, true, true, false, true])
	var slayer := Saga.new()
	slayer.note_kill("Wolves", Keeping.WORN)
	slayer.note_best(Saga.SIDE + "nifl", Keeping.WORN)
	_check("one he has slain and one he has held are his, though an older game forgot that he met them", [Cards.new(slayer).has_met("Wolves"), Cards.new(slayer).has_held(&"nifl")], [true, true])
	DirAccess.remove_absolute(path)
	RuneLibrary.know([])

	var bag := Saga.new()
	var deck := Cards.new(bag)
	var lesson := CardLesson.new()
	var ups := Cards.Kind.UPGRADES
	_check("with nothing to teach it says nothing and lights nothing", [lesson.is_on(), lesson.words(deck, ups, false)[0], lesson.wants_ribbon(Cards.Kind.ENEMIES)], [false, "", false])
	lesson.step = CardLesson.Step.FOUND
	lesson.turned_to(Cards.Kind.ARTIFACTS)
	_check("another ribbon than the lit one teaches nothing new", [lesson.step, lesson.wants_ribbon(Cards.Kind.ARTIFACTS)], [CardLesson.Step.FOUND, true])
	lesson.turned_to(ups)
	_check("with no souls he is told who pays them, and led to no card", [CardLesson.to_buy(deck), lesson.words(deck, ups, false)], [-1, ["Souls buy cards. Bosses pay them.", ""] as Array[String]])
	bag.souls = bag.boons.cheapest()
	_check("what a first hunt leaves him buys Vigor", [bag.souls, CardLesson.to_buy(deck), lesson.words(deck, ups, false)[0]], [2, CardLesson.VIGOR, "Souls buy cards. You have 2."])
	bag.boons.ranks[CardLesson.VIGOR] = Boons.most(CardLesson.VIGOR)
	bag.souls = 3
	_check("one who has all of Vigor is led to another he can pay for", deck.can_buy(ups, CardLesson.to_buy(deck)), true)
	lesson.free()


## What outlasts a run is saved, a run is not, and every save the game ever wrote still loads.
func _test_saves() -> void:
	var path := "user://test_save_%d.json" % OS.get_process_id()
	var bag := Inventory.new()
	_check("a kind of enemy is met once", [bag.saga.meet("Wolves"), bag.saga.meet("Wolves"), bag.saga.met], [true, false, ["Wolves"] as Array[String]])
	bag.saga.earn_souls(40)
	bag.saga.buy_boon(0)
	bag.saga.earn_souls(30)
	bag.saga.learn_rune(&"storm")
	bag.saga.choose_main(&"storm")
	bag.saga.take_trophy(1)
	bag.take_artifact(&"whetstone")
	bag.saga.end_run(4, false)
	_check("the save is written", SaveFile.write(path, bag.saga), true)
	var again := Inventory.new()
	var same_list := again.saga.known
	_check("and read back: tips, souls, upgrades, runes, trophies, records and the artifacts he has seen",
		[SaveFile.read(path, again.saga), again.saga.met, again.saga.souls, again.saga.boons.ranks, again.saga.known, again.saga.trophies, again.saga.records, again.saga.seen, again.saga.main_rune],
		[SaveFile.Result.LOADED, bag.saga.met, bag.saga.souls, bag.saga.boons.ranks, bag.saga.known, bag.saga.trophies, bag.saga.records, bag.saga.seen, &"storm"])
	_check("the runes go into the list he already had, for the rune library looks at that one", is_same(same_list, again.saga.known), true)
	_check("what he wore on the run is not in it", [again.artifacts.has(&"whetstone"), again.growth.level()], [false, 1])
	again.new_run()
	_check("the next run begins with the rune he chose and nothing else", again.owned_runes(), [&"storm"] as Array[StringName])
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var refused: Array[String] = []
	var harms: Array[Array] = [["met", null], ["met", [3]], ["souls", -3], ["souls", "much"], ["souls", 1e300], ["boons", [0, 500]], ["renown", -1], ["known", ["mjolnir", "nonsense"]],
		["records", {"runs": 1}], ["version", SaveFile.VERSION + 1], ["version", "new"]]
	for harm: Array in harms:
		var bad := good.duplicate(true)
		bad[harm[0]] = harm[1]
		_write_text(path, JSON.stringify(bad))
		if not SaveFile.can_read(path):
			refused.append(harm[0])
	_check("a damaged save is refused, and so is one from a newer game", refused.size(), harms.size())
	_write_text(path, "{ half a fi")
	var untouched := Saga.new()
	untouched.souls = 7
	_check("a broken file is set aside and changes nothing", [SaveFile.read(path, untouched), untouched.souls, FileAccess.file_exists(path)], [SaveFile.Result.BROKEN, 7, false])
	for left: String in DirAccess.get_files_at("user://"):
		if left.begins_with(path.get_file() + ".broken"):
			DirAccess.remove_absolute("user://" + left)
	_check("no file is no save", [SaveFile.read(path, untouched), SaveFile.can_read(path)], [SaveFile.Result.MISSING, false])
	var slayer := Inventory.new()
	slayer.saga.note_kill("Wolves", Keeping.WORN)
	slayer.saga.note_kill("Wolves", Keeping.PLAIN)
	slayer.saga.note_kill("Wolves", Keeping.WORN)
	slayer.saga.note_kill("", Keeping.MINT)
	slayer.new_run()
	SaveFile.write(path, slayer.saga)
	var reslayer := Saga.new()
	SaveFile.read(path, reslayer)
	Keeping.limit(reslayer.best, reslayer.known)
	var risen: Array = [Keeping.within(Saga.BEST_ENEMY + "Wolves", Keeping.MINT), Keeping.within(Saga.BEST_ENEMY + "Archers", Keeping.MINT), Keeping.within(Saga.BEST_ENEMY + "Archers", Keeping.WORN)]
	Keeping.lift()
	_check("the slain are counted by kind and outlast the run and the save, with the best of each; a kind rises one step above the best slain, and one never slain only worn",
		[reslayer.kills_of("Wolves"), reslayer.kills_of("Archers"), reslayer.kills.size(), reslayer.best_of(Saga.BEST_ENEMY + "Wolves"), risen, Keeping.DEAD_HEALTH[Keeping.WORN], Keeping.DEAD_PAYS[Keeping.MINT] > Keeping.DEAD_PAYS[Keeping.PLAIN]],
		[3, 0, 1, Keeping.PLAIN, [Keeping.MINT, Keeping.WORN, Keeping.WORN], 1.0, true])
	DirAccess.remove_absolute(path)
	var raiser := Saga.new()
	raiser.met.assign(["Wolves"])
	raiser.seen.assign([&"whetstone"])
	raiser.best = {"artifact: whetstone": Keeping.MINT, "enemy: Wolves": Keeping.PLAIN, "enemy: Archers": Keeping.PLAIN, "rune: leap": Keeping.PLAIN, "artifact: gungnir": Keeping.WORN}
	raiser.best_then = {"artifact: whetstone": Keeping.PLAIN, "artifact: gungnir": Keeping.WORN}
	_check("what a hunt raised is every card of his collection kept better than when it began, the dead first; one he cannot see there, or kept no better, is none",
		[Cards.new(raiser).raised()],
		[[["enemy: Wolves", Keeping.WORN, Keeping.PLAIN], ["artifact: whetstone", Keeping.PLAIN, Keeping.MINT]]])
	# One that grew rarer on the hunt is raised too, though it is kept worse: the collection shows the rarer one.
	var rarer := Saga.new()
	rarer.seen.assign([&"whetstone", &"gungnir"])
	rarer.note_best("artifact: whetstone", Keeping.MINT, 1)
	rarer.note_best("artifact: gungnir", Keeping.PLAIN, 3)
	rarer.best_then = rarer.best.duplicate()
	rarer.rarest_then = rarer.rarest.duplicate()
	rarer.rarest_kept_then = rarer.rarest_kept.duplicate()
	rarer.note_best("artifact: whetstone", Keeping.WORN, 3)
	rarer.note_best("artifact: gungnir", Keeping.MINT, 1)
	var grown := Cards.new(rarer).raised()
	_check("a card that grew rarer is raised, as the card his collection showed and the one it shows now; a better kept one of a lower rarity is not",
		[grown, RaisedView.sort_of(grown[0], false), RaisedView.sort_of(grown[0], true), RaisedView.words_of(grown[0])],
		[[["artifact: whetstone", Keeping.MINT, Keeping.WORN, 1, 3]], "Rare mint", "Legendary worn", "%s: rare mint > legendary worn" % Artifacts.title(&"whetstone")])
	# A rise of a level is a card like the others: one step a hunt, its worse keepings kept out for souls, and raised.
	var stat_bag := Saga.new()
	stat_bag.souls = 100
	stat_bag.note_best(Saga.RISE + "0", Keeping.MINT, 1)
	stat_bag.best_then = stat_bag.best.duplicate()
	stat_bag.rarest_then = stat_bag.rarest.duplicate()
	Keeping.limit({Saga.RISE + "1": Keeping.WORN}, [])
	var stepped := [Keeping.within(Growth.card_key(0), Keeping.MINT), Keeping.within(Growth.card_key(1), Keeping.MINT), Keeping.within(Growth.card_key(Growth.SIDE_BASE), Keeping.MINT)]
	var paid := [stat_bag.bar(Saga.RISE + "0", Keeping.WORN), stat_bag.bar(Saga.RISE + "0", Keeping.PLAIN), stat_bag.souls, Saga.card_price(Saga.RISE + "0")]
	Keeping.limit(stat_bag.best, [], stat_bag.barred)
	stat_bag.note_best(Saga.RISE + "2", Keeping.PLAIN, 0)
	_check("a rise comes one step above the best he has chosen, its worse keepings are kept out for a support's price, and with both out it is mint and legendary more often; one he chose better is raised",
		[stepped, paid, Keeping.within(Growth.card_key(0), Keeping.WORN), is_equal_approx(Keeping.legendary_chance(Growth.card_key(0), 0.04), 0.1), Cards.new(stat_bag).raised(), RaisedView.words_of([Saga.RISE + "2", Keeping.WORN, Keeping.PLAIN])],
		[[Keeping.WORN, Keeping.PLAIN, Keeping.WORN], [true, true, 100 - 6 - 12, 6], Keeping.MINT, true, [[Saga.RISE + "2", Keeping.WORN, Keeping.PLAIN]], "Eye: worn > plain"])
	Keeping.limit({"enemy: Wolves": Keeping.WORN, "enemy: Archers": Keeping.WORN}, [], {}, {"enemy: Archers": 2})
	_check("one of the dead rises no rarer than one step above the rarest of his kind ever slain, and one never slain common",
		[Keeping.within_rare("enemy: Wolves", 3), Keeping.within_rare("enemy: Archers", 3), Keeping.within_rare("enemy: Spearmen", 3), Keeping.within_rare("enemy: Archers", 1)], [1, 3, 0, 1])
	Keeping.lift()
	# Thumbs on glass: the stick pushes him as far as the thumb has gone, and a finger is no strike.
	var pad := TouchPad.new()
	var auto_was := Settings.auto_fire
	pad._thumb = 0
	pad._from = Vector2(200.0, 500.0)
	pad._at = pad._from + Vector2(TouchPad.STICK_REACH * 0.5, 0.0)
	var half_push := pad.push()
	pad._at = pad._from + Vector2(0.0, -TouchPad.STICK_REACH * 3.0)
	var full_push := pad.push()
	pad._at = pad._from + Vector2(TouchPad.STICK_REACH * 0.1, 0.0)
	var no_push := pad.push()
	pad._run()
	var still := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	pad._at = pad._from + Vector2(0.0, -TouchPad.STICK_REACH * 3.0)
	pad._run()
	var runs := Input.is_action_pressed(&"move_up") and not Input.is_action_pressed(&"move_down")
	pad.let_go()
	var pointer_strikes := func() -> bool:
		return InputMap.action_get_events(&"skill_1").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton)
	var struck_before: bool = pointer_strikes.call()
	TouchPad.turn_on()
	_check("the stick pushes him as far as the thumb has gone and no further, a thumb at rest not at all; fingers strike by themselves and a press of the pointer is no strike",
		[half_push, full_push, no_push, still, runs, Input.is_action_pressed(&"move_up"), struck_before, pointer_strikes.call(), Settings.auto_fire, pad.is_shown()],
		[Vector2(0.5, 0.0), Vector2(0.0, -1.0), Vector2.ZERO, Vector2.ZERO, true, false, true, false, true, false])
	TouchPad.on = false
	Settings.auto_fire = auto_was
	InputMap.load_from_project_settings()
	pad.free()
	var graded := Inventory.new()
	graded.take_artifact(&"whetstone", Keeping.WORN)
	graded.saga.note_best(Saga.BEST_RUNE + "leap", Keeping.MINT)
	graded.saga.note_best(Saga.BEST_RUNE + "leap", Keeping.WORN)
	graded.new_run()
	graded.take_artifact(&"whetstone", Keeping.PLAIN)
	SaveFile.write(path, graded.saga)
	var regraded := Saga.new()
	var spoiled: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check("the best keeping he has held of a card outlasts the run and the save: plain beats worn, and nothing beats mint",
		[SaveFile.read(path, regraded), regraded.best_of(Saga.BEST_ARTIFACT + "whetstone"), regraded.best_of(Saga.BEST_RUNE + "leap"), regraded.best_of(Saga.BEST_RUNE + "reach")],
		[SaveFile.Result.LOADED, Keeping.PLAIN, Keeping.MINT, Keeping.WORN])
	var buyer := Saga.new()
	buyer.souls = 100
	buyer.learn_rune(&"reach")
	buyer.note_best(Saga.SIDE + "nifl", Keeping.PLAIN)
	Keeping.limit(buyer.best, buyer.known)
	var reached: Array = [Keeping.within(Saga.BEST_RUNE + "reach", Keeping.MINT), Keeping.within(Saga.BEST_RUNE + "reach", Keeping.WORN),
		Keeping.within(Saga.BEST_ARTIFACT + "whetstone", Keeping.MINT), Keeping.within(Saga.SIDE + "nifl", Keeping.MINT)]
	# What he takes on the hunt does not move what that hunt can turn up.
	buyer.note_best(Saga.BEST_RUNE + "reach", Keeping.PLAIN)
	reached.append(Keeping.within(Saga.BEST_RUNE + "reach", Keeping.MINT))
	var capped: Array[Loot] = Loot.keep([Loot.of_artifact(&"whetstone")] as Array[Loot], RandomNumberGenerator.new(), 100.0)
	Keeping.limit(buyer.best, buyer.known)
	reached.append(Keeping.within(Saga.BEST_RUNE + "reach", Keeping.MINT))
	Keeping.lift()
	_check("a bought card is worn, and a hunt turns a card up one step above the best he held when it began, never two",
		[buyer.best_of(Saga.BEST_RUNE + "reach"), reached, capped[0].kept],
		[Keeping.PLAIN, [Keeping.PLAIN, Keeping.WORN, Keeping.WORN, Keeping.MINT, Keeping.PLAIN, Keeping.MINT], Keeping.WORN])
	spoiled["best"] = {"rune: leap": 9, "rune: reach": "x", "artifact: whetstone": 2}
	_write_text(path, JSON.stringify(spoiled))
	_check("a keeping that is none is left out of what is read", [SaveFile.read(path, regraded), regraded.best], [SaveFile.Result.LOADED, {"artifact: whetstone": 2}])
	# As the game wrote it while a run was saved too.
	var old := good.duplicate(true)
	old.merge({"version": 12, "depth": 6, "gold": 300, "orbs": [1, 2, 3, 4, 5, 6], "slots": [null], "armor": [null, null, null], "artifacts": ["whetstone", "gone_thing"], "blessings": [1, 3], "oaths": [0],
		"bracer": {"sockets": [{"id": "jotunn", "level": 3}, null], "links": [[0, 1]], "mods": []}}, true)
	old.erase("main")
	old.erase("seen")
	_write_text(path, JSON.stringify(old))
	var moved := Inventory.new()
	_check("a save with a run in it keeps what outlasts a run and leaves the run behind; the skill he cast is the one he begins with",
		[SaveFile.read(path, moved.saga), moved.saga.souls, moved.saga.boons.ranks, moved.saga.known, moved.saga.main_rune, moved.saga.seen, moved.artifacts.has(&"whetstone")],
		[SaveFile.Result.LOADED, bag.saga.souls, bag.saga.boons.ranks, bag.saga.known, &"jotunn", [&"whetstone"] as Array[StringName], false])
	# Each part, and the first version that wrote it.
	var parts := {"met": 5, "records": 6, "souls": 9, "boons": 9, "known": 10}
	var unread: Array[int] = []
	var wrong: Array[int] = []
	for version: int in range(1, SaveFile.VERSION):
		var older := old.duplicate(true)
		older["version"] = version
		for part: String in parts:
			if version < parts[part]:
				older.erase(part)
		if version >= 6 and version < 8:
			older["records"] = {"kills": 5, "streak": 4, "time": 90}
		if version >= 9 and version < 11:
			older["boons"] = [1, 0, 0, 0, 0, 0, 0, 0]
		_write_text(path, JSON.stringify(older))
		var reader := Saga.new()
		if SaveFile.read(path, reader) != SaveFile.Result.LOADED:
			unread.append(version)
		elif reader.boons.ranks.size() != Boons.COUNT or (version < 9 and reader.souls != 0) or (version < 10 and reader.known != RuneLibrary.STARTING) or (version < 8 and reader.records["deepest"] != 5):
			wrong.append(version)
	_check("every older save loads, with a start for what it had not heard of", [unread, wrong], [[] as Array[int], [] as Array[int]])
	DirAccess.remove_absolute(path)
	RuneLibrary.choose(&"")


## What outlasts a run: souls and what they buy, the runes they carve, bosses felled, runs counted.
func _test_souls() -> void:
	var hunter := Saga.new()
	hunter.end_run(4, false)
	_check("a fall at stage 4 counts three stages cleared", hunter.records, {"runs": 1, "wins": 0, "deepest": 3})
	hunter.end_run(StageNumbers.length, true)
	_check("a won run counts its last stage", hunter.records, {"runs": 2, "wins": 1, "deepest": StageNumbers.length})
	hunter.end_run(2, false)
	_check("and a worse one after it takes nothing back", hunter.records, {"runs": 3, "wins": 1, "deepest": StageNumbers.length})
	_check("bosses take turns", range(1, 7).map(func(stage: int) -> int: return Level.boss_of(stage)), [0, 1, 2, 0, 1, 2])
	_check("deeper bosses leave more souls, the last one a handful more", [Saga.souls_for(1), Saga.souls_for(3), Saga.souls_for(StageNumbers.length)], [2, 2, 2 + (StageNumbers.length - 1) / 3 + Saga.WIN_SOULS])
	_check("no boss leaves less than the cheapest upgrade costs", Saga.souls_for(1) >= Boons.new().cheapest(), true)
	# Every card is rare as well as kept: the collection shows the rarest, and the best kept at that rarity.
	var collector := Saga.new()
	collector.note_best("rune: nifl", Keeping.MINT, 2)
	collector.note_best("rune: nifl", Keeping.WORN, 3)
	var worn_legendary := [collector.rarest_of("rune: nifl"), collector.shown_kept("rune: nifl"), collector.best_of("rune: nifl")]
	collector.note_best("rune: nifl", Keeping.PLAIN, 3)
	collector.note_best("rune: nifl", Keeping.MINT, 0)
	_check("a worn legendary is shown before a mint epic, and a better kept legendary after it; the best keeping ever held is remembered beside it",
		[worn_legendary, collector.rarest_of("rune: nifl"), collector.shown_kept("rune: nifl")], [[3, Keeping.WORN, Keeping.MINT], 3, Keeping.PLAIN])
	var old_save := Saga.new()
	old_save.best["rune: nifl"] = Keeping.MINT
	var before_rarity := [old_save.rarest_of("rune: nifl"), old_save.shown_kept("rune: nifl")]
	old_save.note_best("rune: nifl", Keeping.WORN, 0)
	_check("what he held before cards had a rarity is common and shown as well kept as it was", [before_rarity, old_save.shown_kept("rune: nifl")], [[0, Keeping.MINT], Keeping.MINT])
	_check("a rarer card gives more, on top of how it was kept", [Keeping.card_times(Keeping.PLAIN, 0), is_equal_approx(Keeping.card_times(Keeping.MINT, Keeping.LEGENDARY), 1.25 * 1.5),
		is_equal_approx(Artifacts.gives_kept(&"whetstone", Keeping.PLAIN, Keeping.LEGENDARY)[0].value, 0.15 * 1.5), Keeping.sort(Keeping.MINT, 3, "Artifact"), Keeping.label(Keeping.PLAIN, 2), Keeping.rare_of(0.0, Keeping.RARE_CHANCE), Keeping.rare_of(0.99, Keeping.RARE_CHANCE)],
		[1.0, true, true, "Mint legendary artifact", "Epic", 3, 0])
	var cased := DealtCard.new()
	cased.rank = 3
	cased.kept = DealtCard.Kept.CASED
	var in_case := cased.is_cased()
	cased.rank = 2
	var epic_mint := cased.is_cased()
	cased.rank = 3
	cased.kept = DealtCard.Kept.PLAINLY
	_check("only a card that is legendary and mint lies in a case", [in_case, epic_mint, cased.is_cased()], [true, false, false])
	cased.free()
	var riser := Inventory.new()
	riser.growth.waiting = 2
	riser.take_rise(Growth.kept_as(0 + 3 * Growth.TIER_STEP, Keeping.WORN))
	var rare_side := Growth.kept_as(Growth.SIDE_BASE + 2 + 2 * Growth.TIER_STEP, Keeping.MINT)
	_check("a rise he chose and a side weapon are remembered by how rare they were",
		[riser.saga.rarest_of(Saga.RISE + "0"), riser.saga.shown_kept(Saga.RISE + "0"), Growth.is_side(rare_side), Growth.tier(rare_side), Growth.kind(rare_side) - Growth.SIDE_BASE], [3, Keeping.WORN, true, 2, 2])
	# A kill is told of by no signal, for there can be many in a frame. It is still not lost.
	var kept_at := "user://test_saga_%d.json" % OS.get_process_id()
	var on_disk := func() -> int:
		var read := Saga.new()
		SaveFile.read(kept_at, read)
		return read.kills_of("Wolves")
	var known_then := RuneLibrary.known
	var fighter := Saga.new()
	fighter.open(kept_at)
	fighter.note_kill("Wolves", Keeping.WORN)
	fighter.note_kill("Wolves", Keeping.WORN)
	var told_late: Array[int] = [on_disk.call()]
	fighter.tick(Saga.SAVE_WITHIN / 2.0)
	told_late.append(on_disk.call())
	fighter.tick(Saga.SAVE_WITHIN / 2.0)
	told_late.append(on_disk.call())
	fighter.note_kill("Wolves", Keeping.WORN)
	fighter.close()
	told_late.append(on_disk.call())
	fighter.earn_souls(1)
	fighter.note_kill("Wolves", Keeping.WORN)
	fighter.close()
	told_late.append(on_disk.call())
	_check("kills are written within seconds and when the saga is let go, and nothing after that", told_late, [0, 0, 2, 3, 3] as Array[int])
	DirAccess.remove_absolute(kept_at)
	# A folder that is not there cannot be written to.
	var lost: Array[int] = [0, 0]
	var unlucky := Saga.new()
	unlucky.unwritten.connect(func() -> void: lost[0] += 1)
	unlucky.changed.connect(func() -> void: lost[1] += 1)
	unlucky.open("user://no_such_folder/saga.json")
	unlucky.note_kill("Wolves", Keeping.WORN)
	unlucky.tick(Saga.SAVE_WITHIN)
	unlucky.tick(Saga.SAVE_WITHIN)
	_check("what could not be written is still owed and told of once, and no page hears of a kill", [lost, unlucky._owes], [[1, 0] as Array[int], true])
	RuneLibrary.know(known_then)
	RuneLibrary.choose(&"")
	var slayer := Saga.new()
	_check("the first fall of a boss is told from the next", [slayer.take_trophy(1), slayer.take_trophy(1), slayer.take_trophy(9), slayer.trophies],
		[true, false, false, [0, 2, 0] as Array[int]])
	var blessed := Inventory.new()
	var plain_hit: float = blessed.bracer.resolve()[0].parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	var lucky := Inventory.new()
	var unbought := lucky.spare()
	lucky.saga.boons.ranks[Boons.SECOND_CHANCE] = 1
	var saves: Array = [lucky.spare(), lucky.spare()]
	lucky.new_run()
	_check("the second chance saves him once a hunt, and only when he has bought it; it changes no stat",
		[unbought, saves, lucky.spare(), lucky.saga.boons.mods().size(), Boons.offered().has(Boons.SECOND_CHANCE)], [false, [true, false], true, 0, true])
	_check("without souls the well gives nothing", [blessed.saga.buy_boon(0), blessed.saga.boons.ranks[0], blessed.saga.boons.mods().size()], [false, 0, 0])
	blessed.saga.earn_souls(40)
	_check("a rank is bought with souls, and the next costs as much again", [blessed.saga.boons.cost(0), blessed.saga.buy_boon(0), blessed.saga.souls, blessed.saga.boons.cost(0), blessed.stat(&"max_health", 100.0)], [2, true, 38, 4, 103.0])
	_check("a boon with one rank is full after it", [blessed.saga.buy_boon(7), blessed.saga.boons.cost(7), blessed.saga.buy_boon(7), blessed.saga.souls, blessed.stat(&"dodges", 1.0)], [true, 0, false, 26, 2.0])
	blessed.saga.buy_boon(3)
	var wrath_hit: float = blessed.bracer.resolve()[0].parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	_check("wrath makes his skills hit harder", is_equal_approx(wrath_hit, plain_hit * 1.06), true)
	blessed.saga.buy_boon(5)
	_check("storm adds lightning to them", blessed.bracer.resolve()[0].parts.get(&"lightning", 0.0) > 0.0, true)
	var other_bracer := Bracer.new()
	other_bracer.sockets[0] = RuneLibrary.find(&"jotunn")
	blessed.bracer = other_bracer
	_check("another bracer on his arm has his boons too", blessed.bracer.boons.size(), 4)
	var other_run := blessed.bracer
	blessed.new_run()
	_check("the bracer of a new run has them from the start", [blessed.bracer != other_run, blessed.bracer.boons.size()], [true, 4])
	var carver := Inventory.new()
	_check("he starts knowing two skills and five supports", [carver.saga.known.size(), carver.saga.known.has(&"mjolnir"), carver.saga.known.has(&"jotunn"), carver.saga.known.has(&"nifl")], [7, true, true, false])
	_check("no souls carve nothing", [carver.saga.learn_rune(&"nifl"), carver.saga.known.size()], [false, 7])
	carver.saga.earn_souls(Saga.SKILL_PRICE + Saga.SUPPORT_PRICE)
	_check("a skill costs two supports", [carver.saga.learn_rune(&"nifl"), carver.saga.souls, carver.saga.learn_rune(&"eye"), carver.saga.souls, carver.saga.known.size()], [true, Saga.SUPPORT_PRICE, true, 0, 9])
	carver.saga.earn_souls(50)
	_check("a known rune and an unheard-of one are not carved", [carver.saga.learn_rune(&"nifl"), carver.saga.learn_rune(&"nonsense"), carver.saga.souls], [false, false, 50])
	_check("while nobody says what he knows, every rune can be found", RuneLibrary.pool().size(), RuneLibrary.all().size() - Bare.NO_RUNES.size())
	RuneLibrary.know(carver.saga.known)
	RuneLibrary.choose(&"")
	var found_ids := RuneLibrary.pool().map(func(rune: Rune) -> StringName: return rune.id)
	_check("only known runes can be found", [found_ids.size(), found_ids.has(&"eye"), found_ids.has(&"leap")], [9, true, false])
	RuneLibrary.know([])
	_check("he chooses his main rune among the skill runes he knows, and his next run begins with it", [carver.saga.choose_main(&"storm"), carver.saga.choose_main(&"oath"), carver.saga.choose_main(&"jotunn"), _begun_with(carver), RuneLibrary.main],
		[false, false, true, &"jotunn", &"jotunn"])
	RuneLibrary.choose(&"")
	var well_prices := Boons.new()
	var all_ranks := func(priced: int) -> int: return range(1, int(Boons.ALL[priced][5]) + 1).reduce(func(sum: int, rank: int) -> int: return sum + int(Boons.ALL[priced][6]) * rank, 0)
	_check("Mending costs what Iron hide and Wrath cost, and Vigor, the weakest of the four, less",
		[well_prices.cost(1), well_prices.cost(2), well_prices.cost(3), well_prices.cost(0), all_ranks.call(1), all_ranks.call(0)], [3, 3, 3, 2, 45, 30])
	var well_bag := Saga.new()
	well_bag.boons.ranks[0] = 2
	well_bag.boons.ranks[1] = 5
	well_bag.boons.ranks[6] = 2
	well_bag.boons.ranks[7] = 1
	_check("an upgrade says how far a boon is and what he has of it once that is more than one rank",
		[CardFace.gives_text(well_bag, 0), CardFace.gives_text(well_bag, 1), CardFace.gives_text(well_bag, 6), CardFace.gives_text(well_bag, 7), CardFace.gives_text(well_bag, 8)],
		["2 of 5   +3 max health, you have +6", "5 of 5   +0.4 health a second, you have +2",
			"2 of 2   Thrown things pass through 1 more, you have 2", "1 of 1   +1 dodge", "0 of 5   +3% chance of a critical hit"])
	well_bag.souls = 0
	_check("and why he cannot have the next rank: he has it in full, or is short of souls",
		[CardFace.soul_line(well_bag, 1), CardFace.soul_line(well_bag, 0)], ["You have it in full", "%d more souls buy it" % well_bag.boons.cost(0)])
	well_bag.souls = 100
	_check("with the souls for it, a click buys it", CardFace.soul_line(well_bag, 0), "Click to buy it for %d souls" % well_bag.boons.cost(0))
	_check("the bolt has thunder of its own, and a critical hit a sound", [Casting.SOUNDS[Rune.Shape.BOLT], Sound.EFFECTS.has(&"thunder"), Sound.EFFECTS.has(&"crit"), ResourceLoader.exists("res://assets/audio/sfx/crit.ogg"), ResourceLoader.exists("res://assets/audio/sfx/thunder.ogg")], [&"thunder", true, true, true, true])
	var bolt_rune := RuneLibrary.find(&"storm")
	var carve_bag := Saga.new()
	carve_bag.souls = 8
	var carve_short := CardFace.rune_line(bolt_rune, carve_bag)
	carve_bag.souls = 12
	_check("the collection says what stands between him and a rune, and what a click on one he knows does",
		[carve_short, CardFace.rune_line(bolt_rune, carve_bag), CardFace.rune_line(RuneLibrary.find(&"mjolnir"), carve_bag), CardFace.rune_line(RuneLibrary.find(&"jotunn"), carve_bag), CardFace.rune_line(RuneLibrary.find(&"reach"), carve_bag)],
		["4 more souls buy it", "Click to buy it for 12 souls", "Your main rune: every hunt begins with it", "Click to make it your main rune", "You know it: a hunt can turn it up"])
	# The cards of his collection, with no page to show them.
	var buyer_saga := Saga.new()
	buyer_saga.souls = Saga.SKILL_PRICE + 2
	var deck := Cards.new(buyer_saga)
	var skills := Cards.Kind.MAINS
	_check("a card is offered for souls, then as his main rune, then not at all, and what is not offered cannot be taken",
		[deck.can_buy(skills, &"nifl"), deck.take(skills, &"nifl"), deck.has(skills, &"nifl"), deck.can_buy(skills, &"nifl"), deck.take(skills, &"nifl"), deck.offer(skills, &"nifl"), deck.take(skills, &"nifl"),
			deck.take(Cards.Kind.UPGRADES, 0), deck.take(Cards.Kind.UPGRADES, 0), deck.take(Cards.Kind.ENEMIES, "Wolves"), buyer_saga.souls],
		[true, Cards.Taken.NEW, true, false, Cards.Taken.CHOSEN, [], Cards.Taken.NOTHING, Cards.Taken.NEW, Cards.Taken.NOTHING, Cards.Taken.NOTHING, 0])
	_check("a card that has become his is new until he looks at it, and then until it is kept better",
		[deck.is_new(skills, &"nifl"), deck.look(skills, &"nifl"), deck.look(skills, &"nifl"), deck.is_raised(skills, &"nifl"), buyer_saga.looked],
		[true, true, false, false, ["1:nifl"] as Array[String]])
	RuneLibrary.choose(&"")
	buyer_saga.note_best(Saga.BEST_RUNE + "nifl", Keeping.PLAIN)
	_check("one kept better since is raised, and its worse keeping is beside it", [deck.is_new(skills, &"nifl"), deck.is_raised(skills, &"nifl"), deck.keepings(skills, &"nifl"), deck.pips(skills, &"nifl")],
		[false, true, [Keeping.WORN, Keeping.PLAIN] as Array[int], 2])
	var keyed := true
	for kind: int in Cards.Kind.size():
		for key: Variant in deck.keys_of(kind):
			var back := Cards.at_key(Cards.key_of(kind, key))
			keyed = keyed and (back.is_empty() if kind == Cards.Kind.UPGRADES else back[1] == key)
	_check("every card is found again by the key it is kept under", keyed, true)


## The levels of a run.
func _test_growth() -> void:
	var grown := Growth.new()
	var grown_levels := [grown.earn(Growth.need(1) - 1), grown.earn(1), grown.level(), grown.waiting, grown.xp]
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
	_check("kills fill a bar, a full bar is a level with one rise to choose from three, and a rise is chosen once a level",
		[grown_levels, grown_offer.size(), grown_same, grown_two, grown.level(), grown.xp, grown.taken.size()], [[0, 1, 2, 1, 0], Growth.OFFERED, true, 2, 4, 5, 3])
	var grown_bag := Inventory.new()
	grown_bag.growth.earn(Growth.need(1))
	grown_bag.take_rise(0)
	var grown_damage := grown_bag.stat(&"damage", 100.0)
	grown_bag.new_run()
	_check("a rise is in his stats, and a new run has none", [grown_damage > 100.0, is_equal_approx(grown_bag.stat(&"damage", 100.0), 100.0), grown_bag.growth.level()], [true, true, 1])
	_check("a level card says what he has of a rise and what choosing it makes it",
		[LevelView.held_text(1, 0), LevelView.held_text(1, 1), LevelView.held_text(3, 2), LevelView.held_text(5, 1), LevelView.held_text(5, 3), LevelView.held_text(0, 4)],
		["New to this hunt.", "Now +3, with this +6.", "Now 3%, with this 4.5%.", "Now +0.1, with this +0.2.", "Now +0.3, with this +0.4.", "Now +8%, with this +10%."])


## Walls and what is seen past them.
func _test_sight() -> void:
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
	for sight_try: int in 9000:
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


func _test_words() -> void:
	_check("the breath after a blow caps a swarm at 2.5 blows a second and never slows a lone draugr", [Player.HIT_GRACE, Player.HIT_GRACE < Draugr.WINDUP + Draugr.RECOVER], [0.4, true])
	_check("every place has its dead and its line, and a name gets the right article",
		[Lore.FOLK.size(), Lore.LINES.size(), Biome.Kind.size(), Lore.a("Eldthrall"), Lore.a("Hrimthrall Archer"), Lore.a(Foes.of(&"wolf").spoken),
			Lore.LINES.values().all(func(line: Array) -> bool: return line.size() == 2 and not (line[1] as String).contains("Hrodvar"))],
		[3, 3, 3, "an Eldthrall", "a Hrimthrall Archer", "a Fenris Whelp", true])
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
	var named := {}
	var named_twice: Array[String] = []
	var names: Array = Cards.runes().map(func(rune: Rune) -> String: return rune.title)
	for table: Array in [Artifacts.here().map(func(one: Array) -> String: return one[1]), Boons.ALL.map(func(one: Array) -> String: return one[0]), Growth.RISES.map(func(one: Array) -> String: return one[0])]:
		names.append_array(table)
	for one: String in names:
		if named.has(one):
			named_twice.append(one)
		named[one] = true
	_check("no rune, artifact, boon or rise shares its name with another", [named_twice, named.size() > 80], [[] as Array[String], true])
	_check("every boss has a name and a line on how he fights, short enough for his card",
		[Foes.bosses().size(), Foes.bosses().all(func(foe: Foe) -> bool: return foe.advice.length() > 30 and foe.advice.length() <= 90)], [3, true])


func _test_keys() -> void:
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
	jarl.level = Level.new()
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
	jarl.level.free()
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


func _test_foes() -> void:
	var odd: Array[StringName] = []
	for foe: Foe in Foes.all:
		var carded := foe.page > 0 or foe.rank == Foe.Rank.BOSS
		if foe.word == "" or foe.told == "" or foe.health <= 1.0 or foe.damage <= 0.0 or foe.speed <= 0.0 or not ResourceLoader.exists(foe.scene_path()) \
				or carded != (foe.title != "") or carded != (foe.advice != "") or (foe.learned != "") != (foe.rank == Foe.Rank.BOSS) or Foes.of(foe.id) != foe:
			odd.append(foe.id)
	_check("every kind of the dead has all that is told of it", odd, [] as Array[StringName])
	# The card of one seen for the first time has a row for each thing he does. A lord's words say it.
	var rowless: Array[StringName] = []
	for foe: Foe in Foes.all:
		var rows_fit := foe.does.all(func(row: Array) -> bool: return row.size() == 4 and RuneArt.PICTURES.has(row[0]) and row[1] != "" and row[2] != "" and row[3] in [&"", &"near", &"far", &"falls", &"company"])
		if (foe.page > 0) != (not foe.does.is_empty()) or not rows_fit:
			rowless.append(foe.id)
	_check("every kind with a card of its own says what it does, each with a picture and a way to show it", rowless, [] as Array[StringName])
	# A save knows them by these names, and the lords by their order.
	_check("the names a save knows them by stand, the lords last", Foes.with_cards().map(func(foe: Foe) -> String: return foe.title), ["Draugr", "Spearmen", "Leapers", "Archers", "Wolves", "Shield-bearers", "Bloated draugr", "Hexers", "Chanters",
		"Seidkonur", "Sons of Muspel", "Volatile elites", "Twin-souled elites", "Hrodvar, the Barrow Jarl", "Gullveig, the Bone Seer", "Garm, Hound of Hel"])


## One that cannot be read says so only when something asks for it, and a play part that cannot be read still ends well.
func _test_scripts() -> void:
	var broken: Array[String] = []
	var folders: Array[String] = ["res://scripts", "res://tests"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				var script := load(folder.path_join(file)) as GDScript
				if script == null or not script.can_instantiate():
					broken.append(file)
	_check("every script can be read, the play parts too", broken, [] as Array[String])


## The pages that say how the game is now name files, scripts and what is in them. Those that are history may name what is
## gone: the research, the overhaul plan, and the last part of the inventory. Numbers and behaviour are not checked.
func _test_docs() -> void:
	var gone: Array[String] = []
	var pages: Array[String] = ["res://docs/economy.md", "res://docs/rooms.md", "res://docs/ui/style.md", "res://docs/ui/ux-rules.md", "res://docs/ui/inventory.md"]
	for file: String in DirAccess.get_files_at("res://docs/decisions"):
		pages.append("res://docs/decisions".path_join(file))
	var classes := {}
	for named: Dictionary in ProjectSettings.get_global_class_list():
		classes[String(named["class"])] = named["path"]
	var link := RegEx.create_from_string("\\]\\(([^)#:]+)\\)")
	var code := RegEx.create_from_string("`([^`\\n]+)`")
	var member := RegEx.create_from_string("^([A-Z]\\w+)\\.(\\w+)")
	for page: String in pages:
		var text := FileAccess.get_file_as_string(page).get_slice("# How it was before the overhaul", 0)
		_check("%s is there" % page, text != "", true)
		for found: RegExMatch in link.search_all(text):
			if not FileAccess.file_exists(page.get_base_dir().path_join(found.get_string(1)).simplify_path()):
				gone.append("%s: %s" % [page.get_file(), found.get_string(1)])
		for found: RegExMatch in code.search_all(text):
			var words := found.get_string(1)
			var of := member.search(words)
			if words.get_extension() in ["gd", "gdshader"] and not words.contains(" "):
				# A page may leave out the folder, or the "scripts" before it.
				var there := ["res://", "res://scripts/", "res://scripts/menu/", "res://scripts/world/"].any(func(folder: String) -> bool: return FileAccess.file_exists(folder + words))
				if not there:
					gone.append("%s: %s" % [page.get_file(), words])
			elif of != null and classes.has(of.get_string(1)):
				# What it inherits is not looked for: a page names the script that holds the thing.
				var source := FileAccess.get_file_as_string(classes[of.get_string(1)])
				if RegEx.create_from_string("\\b(func|var|const|signal|enum|class) %s\\b|\\benum [^}]*\\b%s\\b" % [of.get_string(2), of.get_string(2)]).search(source) == null:
					gone.append("%s: %s" % [page.get_file(), words])
			elif of != null and not ClassDB.class_exists(of.get_string(1)):
				gone.append("%s: %s" % [page.get_file(), words])
	_check("what the docs name is there", gone, [] as Array[String])


func _test_layers() -> void:
	var home_of := {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		home_of[String(entry["class"])] = String(entry["path"]).trim_prefix("res://scripts/")
	var quoted := RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"")
	var named := RegEx.create_from_string("\\b[A-Z]\\w+\\b")
	var found: Array[String] = []
	for folder: String in MAY_USE:
		for file: String in DirAccess.get_files_at("res://scripts/" + folder):
			if not file.ends_with(".gd"):
				continue
			for line: String in FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file]).split("\n"):
				for word: RegExMatch in named.search_all(quoted.sub(line, "", true).get_slice("#", 0)):
					var used: String = home_of.get(word.get_string(), "")
					var link := "%s/%s uses %s" % [folder, file, used]
					var from := used.get_base_dir()
					if from != "" and from != folder and not MAY_USE[folder].has(from) and not found.has(link):
						found.append(link)
	_check("no rule learns of the floor, and the floor of no screen", found.filter(func(link: String) -> bool: return not STILL_USED.has(link)), [] as Array[String])
	# A file of a loop cannot be read, tried or changed without all the others.
	var uses := {}
	for name: String in home_of:
		var all: Dictionary = {}
		for line: String in FileAccess.get_file_as_string("res://scripts/" + home_of[name]).split("\n"):
			for word: RegExMatch in named.search_all(quoted.sub(line, "", true).get_slice("#", 0)):
				if home_of.has(word.get_string()) and word.get_string() != name:
					all[word.get_string()] = true
		uses[name] = all
	var reached := {}
	for name: String in uses:
		var seen := {}
		var next: Array = uses[name].keys()
		while not next.is_empty():
			var one: String = next.pop_back()
			if not seen.has(one):
				seen[one] = true
				next.append_array(uses[one].keys())
		reached[name] = seen
	var most: Array = []
	for name: String in reached:
		var loop: Array = reached[name].keys().filter(func(other: String) -> bool: return reached[other].has(name))
		if loop.size() > most.size():
			most = loop
	_check("the most files that all need each other, %d, is no more than it was: %s" % [most.size(), ", ".join(most)], most.size() <= LOOP_MOST, true)
	_check("what is no longer used is off the list", STILL_USED.filter(func(link: String) -> bool: return not found.has(link)), [] as Array[String])


## What a script keeps for all is changed in that script and nowhere else: whoever asks why it changed has one file to read.
## The checks and tools may set what is not a number of the run; those they turn through Balance and Build too.
func _test_shared_state() -> void:
	var home_of := {}
	var kept := RegEx.create_from_string("(?m)^static var (\\w+)")
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		home_of[String(entry["class"])] = String(entry["path"]).trim_prefix("res://")
	var shared := {}
	for name: String in home_of:
		shared[name] = kept.search_all(FileAccess.get_file_as_string("res://" + home_of[name])).map(func(one: RegExMatch) -> String: return one.get_string(1))
	var changed := RegEx.create_from_string("\\b([A-Z]\\w+)\\.(\\w+)(?:\\[[^\\]]*\\])*(?:\\s*(?:[-+*/%|&]|\\*\\*)?=(?!=)|\\.(?:append|append_array|push_back|push_front|insert|erase|remove_at|pop_back|pop_front|pop_at|clear|assign|fill|resize|sort|sort_custom|shuffle|reverse|merge|set|get_or_add)\\()")
	var found: Array[String] = []
	for file: String in _scripts_in("res://scripts") + _scripts_in("res://tests") + _scripts_in("res://tools"):
		var at := 0
		for line: String in FileAccess.get_file_as_string("res://" + file).split("\n"):
			at += 1
			if line.strip_edges().begins_with("#"):
				continue
			for one: RegExMatch in changed.search_all(line):
				var name := one.get_string(1)
				if not shared.has(name) or not shared[name].has(one.get_string(2)) or home_of[name] == file or MAY_SET.get(name, "") == file:
					continue
				if file.begins_with("scripts/") or String(home_of[name]).begins_with("scripts/numbers/"):
					found.append("%s:%d changes %s.%s" % [file, at, name, one.get_string(2)])
	_check("what a script keeps for all is changed by that script alone", found, [] as Array[String])
	# A number in no row could not be turned, and one in two groups would be turned in one and read in the other.
	var numbers: Array = []
	for group: Script in Balance.groups():
		numbers.append_array(shared[String(group.get_global_name())])
	var rows: Array = Balance.NUMBERS.map(func(row: Array) -> String: return String(row[0]))
	numbers.sort()
	rows.sort()
	_check("every number of the run is in one group and can be turned", numbers, rows)
	_check("the checks left what is kept for all as they found it",
		[Balance.is_tuned(), Build.deathless, Keeping.is_limited(), RuneLibrary.known, RuneLibrary.main], [false, false, false, [] as Array[StringName], &""])


func _scripts_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file).trim_prefix("res://"))
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(inner)))
	return found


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
	card.suit = DealtCard.Suit.ARTIFACT
	for one: Array in Artifacts.ALL:
		card.body = Artifacts.says(one[0])
		if not card.says_all():
			cut.append(one[1])
	card.suit = DealtCard.Suit.RUNE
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
			large.suit = DealtCard.Suit.WEAPON if Growth.is_side(rise) else DealtCard.Suit.RISE
			large.body = growth.words(rise)
			large.held = LevelView.held_text(rise, growth.held(rise), growth.worth(rise))
			if not large.says_all():
				cut.append(Growth.title(rise))
	large.queue_free()
	_check("nothing a dealt card has to say is cut", cut, PackedStringArray())
	var faint: PackedStringArray = []
	for tint: Color in Palette.WORDS + [Growth.TIERS[1][2], Growth.TIERS[2][2], Growth.TIERS[3][2]]:
		for suit: DealtCard.Suit in DealtCard.Suit.values():
			var page := DealtCard.page_of(suit)
			if Palette.contrast(DealtCard.printed(tint, suit), page) < Palette.LEAST_CONTRAST:
				faint.append("%s on %s" % [tint.to_html(), DealtCard.Suit.keys()[suit]])
	_check("every colour inked onto paper can be read on it, whatever kind of card it is", faint, PackedStringArray())
	var pages := {}
	for suit: DealtCard.Suit in DealtCard.Suit.values():
		pages[DealtCard.page_of(suit)] = true
		if Palette.contrast(DealtCard.words_of(suit), DealtCard.page_of(suit)) < 10.0:
			faint.append("words on %s" % DealtCard.Suit.keys()[suit])
	_check("a rise, a rune, an artifact and a side weapon are each of a game of its own, and its words stand out on each", [pages.size(), faint], [4, PackedStringArray()])
	var dealt := DealtCard.new()
	root.add_child(dealt)
	dealt.rank = 3
	dealt.enter(0.0, Vector2(-300, 0), 0, 1.0)
	for i: int in 30:
		dealt._process(1.0 / 60.0)
	var hidden := dealt._fan
	dealt.settle()
	for i: int in 60:
		dealt._process(1.0 / 60.0)
	var fanned := dealt._fan
	dealt.rank = 1
	_check("its sheets stay hidden while it lies face down, fan out once shown, and anew when its rank changes", [hidden, fanned > 0.95, dealt._fan], [0.0, true, 0.0])
	_check("a card is kept plainly unless told otherwise, and one in a case says all it said before", [dealt.kept, DealtCard.Kept.size()], [DealtCard.Kept.PLAINLY, 3])
	dealt.kept = DealtCard.Kept.CASED
	dealt.body = "Strikes harder."
	var lesser := dealt.is_cased()
	dealt.rank = 3
	var great := dealt.is_cased()
	dealt.kept = DealtCard.Kept.BADLY
	_check("only a legendary card lies in a case, and not one kept badly", [lesser, great, dealt.is_cased()], [false, true, false])
	dealt.kept = DealtCard.Kept.CASED
	_check("a case takes no room from its words", [dealt.says_all(), dealt.window().position.y], [true, DealtCard.WINDOW_TOP[DealtCard.Suit.RISE]])
	dealt.queue_free()


## How a card was kept changes what it gives, whatever it shows: a rise, a side weapon, an artifact, a rune.
func _test_keeping() -> void:
	var worn := Growth.kept_as(1 + Growth.TIER_STEP, Keeping.WORN)
	var mint := Growth.kept_as(Growth.SIDE_BASE + 1, Keeping.MINT)
	_check("a rise kept badly is the rise it was, as rare as it was, and worth three quarters; a plain one is the number it always was",
		[Growth.kind(worn), Growth.tier(worn), Growth.kept(worn), Growth.is_rise(worn), is_equal_approx(Growth.tier_times(worn), 1.5 * 0.75), Growth.kept_as(7, Keeping.PLAIN), Growth.kept(Growth.SKIP)],
		[1, 1, Keeping.WORN, true, true, 7, Keeping.PLAIN])
	var bag := Growth.new()
	bag.waiting = 3
	bag.take(worn)
	bag.take(mint)
	bag.take(Growth.SIDE_BASE + 1)
	_check("he holds what he took by its kind, and a side weapon from a case fires harder: %s" % bag.side_share(mint),
		[bag.held(1), is_equal_approx(bag.worth(1), 1.125), Growth.is_side(mint), bag.sides(), bag.held(Growth.SIDE_BASE + 1), is_equal_approx(bag.side_share(mint), Growth.SIDE_SHARE * 1.25 + Growth.SIDE_STEP),
			bag.words(worn) == StatMod.scaled(Growth.says(1), 1.125)],
		[1, true, true, [Growth.SIDE_BASE + 1] as Array[int], 2, true, true])
	var seen := [0, 0, 0]
	var lucky := 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i: int in 4000:
		seen[Keeping.roll(dice)] += 1
		lucky += int(Keeping.roll(dice, 2.0) == Keeping.MINT)
	_check("most cards are plain, a quarter worn, a tenth in a case, and luck finds more cases: %s, %d" % [seen, lucky],
		[seen[0] > seen[1], seen[1] > seen[2], absf(seen[1] / 4000.0 - Keeping.CHANCE_WORN) < 0.03, absf(seen[2] / 4000.0 - Keeping.CHANCE_MINT) < 0.03, lucky > seen[2] * 1.5],
		[true, true, true, true, true])
	var stone := Artifacts.gives_kept(&"whetstone", Keeping.MINT)
	var splinter := Artifacts.gives_kept(&"gungnir", Keeping.MINT)
	var held := Artifacts.new()
	held.take(&"whetstone", Keeping.WORN)
	_check("an artifact from a case gives more; one with a price gives its whole thing and costs less; the horn and the cauldron are as they are",
		[is_equal_approx(stone[0].value, 0.15 * 1.25), splinter[0].value, is_equal_approx(splinter[1].value, -0.2), Artifacts.says_kept(&"whetstone", Keeping.WORN), Artifacts.says_kept(&"gungnir", Keeping.MINT),
			Artifacts.keeps(&"horn"), Artifacts.gives_kept(&"kettle", Keeping.WORN)[0].value, is_equal_approx(held.mods()[0].value, 0.15 * 0.75), Artifacts.says_kept(&"whetstone", Keeping.PLAIN) == Artifacts.says(&"whetstone")],
		[true, 1.0, true, "+11.25% damage", "Throws 1 more of whatever you throw. Each hit is 20% softer.", false, 50.0, true, true])
	var purse := Inventory.new()
	purse.new_run()
	var rune := Loot.fresh(purse.bracer.main_rune(), purse.owned_runes())[0].duplicate() as Rune
	var prize := Loot.of_rune(rune)
	prize.kept = Keeping.MINT
	var said := purse.take_rune(prize)
	_check("a rune from a case is a quarter of a level ahead, and its card says so: %s" % prize.says(),
		[said != "", is_equal_approx(rune.grade, 0.25), is_equal_approx(rune.level_mod().value, 0.25 * rune.per_level), prize.says().contains("Mint: "), Loot.of_rune(rune).says() == rune.short],
		[true, true, true, true, true])
	_check("the words for it: %s, %s" % [Keeping.named(Keeping.WORN, "Rare"), Keeping.named(Keeping.MINT, "")], [Keeping.named(Keeping.WORN, "Rare"), Keeping.named(Keeping.MINT, ""), Keeping.named(Keeping.PLAIN, "Rare"), DealtCard.kept_as(Keeping.MINT)],
		["Worn rare", "Mint", "Rare", DealtCard.Kept.CASED])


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
	row.free()


func _test_low_cards() -> void:
	var card := ChoiceCard.new()
	var whole := card.custom_minimum_size.y
	card.low = true
	_check("a low card is half a card, and whole again when asked", [card.custom_minimum_size.y, whole], [ChoiceCard.LOW, ChoiceCard.SIZE.y])
	card.low = false
	_check("and stands whole again", card.custom_minimum_size.y, ChoiceCard.SIZE.y)
	card.free()


func _begun_with(bag: Inventory) -> StringName:
	bag.new_run()
	return bag.bracer.main_rune().id


## Being offered a few things and taking one: what it would do is read before, and is what it does.
func _test_open_floor() -> void:
	var map := DungeonMap.open()
	var middle := map.start_at()
	_check("an open floor has no rooms, no arena and no gate, and nothing in his way for a long throw", [map.plan.rooms.is_empty(), map.in_arena(map.start), range(16).all(func(i: int) -> bool:
		return map.has_line(middle, middle + Vector2.from_angle(TAU * i / 16.0) * 1400.0))], [true, false, true])


func _test_choice() -> void:
	var numbers := func(of: Inventory) -> Array: return [of.max_health(), of.bracer.power(), of.crit_chance(), of.run_speed(), of.owned_runes(), of.artifacts.held.duplicate(), of.bracer.socket_count]
	var as_tried := true
	var untouched := true
	var moved := 0
	for prize: Loot in [Loot.of_artifact(&"hide"), Loot.of_artifact(&"whetstone"), Loot.of_rune(RuneLibrary.find(&"haste")), Loot.of_rune(RuneLibrary.find(&"mjolnir")), Loot.of_rune(RuneLibrary.find(&"jotunn"))]:
		for kept: int in [Keeping.WORN, Keeping.PLAIN, Keeping.MINT]:
			var bag := Inventory.new()
			var offered := Choice.new(bag, [prize] as Array[Loot])
			prize.kept = kept
			if prize.kind == Loot.Kind.RUNE:
				prize.rune.grade = 0.0
			var before: Array = numbers.call(bag)
			var tried: Array = numbers.call(bag.tried(prize))
			untouched = untouched and numbers.call(bag) == before and bag.saga.best.is_empty() and bag.saga.seen.is_empty()
			offered.take(prize)
			as_tried = as_tried and numbers.call(bag) == tried
			moved += int(tried != before)
	_check("what a prize would make of him is what it makes of him, however its card was kept, and reading it changes nothing", [as_tried, untouched, moved], [true, true, 15])
	var full := Inventory.new()
	for id: StringName in [&"splinter", &"reach", &"haste", &"leap"]:
		full.take_rune(Loot.of_rune(RuneLibrary.find(id)))
	var fifth := Loot.of_rune(RuneLibrary.find(&"fang"))
	var asks := Choice.new(full, [fifth] as Array[Loot])
	var gives_up := full.find_rune(&"haste")
	var swapped := full.tried(fifth, gives_up).owned_runes()
	_check("a support with no socket asks which it replaces, and until he says so his numbers stay", [asks.swaps(fifth).size(), full.tried(fifth) == full, full.find_rune(&"haste") == gives_up], [4, true, true])
	var heard: Array[Choice] = []
	asks.made.connect(func(choice: Choice) -> void: heard.append(choice))
	asks.take(fifth, gives_up)
	asks.leave()
	_check("a choice is answered once", [heard.size(), asks.prize == fifth, full.owned_runes() == swapped, full.find_rune(&"haste")], [1, true, true, null])
	var left := Choice.new(full, [Loot.of_artifact(&"hide")] as Array[Loot])
	left.leave()
	_check("and may be left", [left.is_made, left.prize, full.artifacts.held], [true, null, [] as Array[StringName]])
	var best := Choice.new(full, [Loot.of_rune(RuneLibrary.find(&"splinter")), Loot.of_artifact(&"hide")] as Array[Loot])
	best.take_best()
	_check("with nobody to choose, the best is taken", full.artifacts.held, [&"hide"] as Array[StringName])
