extends SceneTree
## Scripted checks. Parts are independent, so they can run at the same time.
## godot --headless --fixed-fps 60 --script tests/playtest.gd -- <part> [output folder]
## <part> is a build name below, "climb" plus a seed (three maps in a row, wearing better loot as it drops), "screen", "home", "armor", "stats", "gold", "save", "title", or "quit". Without --headless it saves screenshots.
## Trust pass or fail only with --headless: in a window, the real mouse interrupts scripted clicks.

const BUILDS := {
	"start": [&"mjolnir", &""],
	"hammer_storm": [&"mjolnir", &"splinter", &"leap", &"ember"],
	"wide_slam": [&"jotunn", &"reach", &"haste", &"ember"],
	"frost_nova": [&"nifl", &"reach", &"haste", &"ember"],
	"hammer_return": [&"mjolnir", &"recall", &"fang", &"weight"],
	"slam_echo": [&"jotunn", &"echo", &"rime", &"oath"],
	"still": [&"mjolnir", &""],
}
const MAP_SECONDS := 260.0
## A sworn hunt takes longer: its foes and bosses hold more health.
const SWORN_SECONDS := 400.0
const STEP := 1.0 / 60.0

var _part := "screen"
var _out := "user://"
var _main: Main
var _failed := false
var _field: PackedInt32Array = []
var _field_goal := Vector2i(-1, -1)
# The way to the boss while he fights, so a fight drifts onward instead of circling in place.
var _push_field: PackedInt32Array = []
var _push_goal := Vector2i(-1, -1)
var _push_map: Object = null
var _stall_foe: Draugr = null
var _stall_health := 0.0
var _stall_since := 0.0
var _fell_at := -1.0
var _fell_gap := 0.0
var _taken_at := -1.0
var _seen := {}
## Corpses on the map when its boss was dead.
var _bodies := 0


func _initialize() -> void:
	# The checks are about what enemies do. How hard they hit is set in Menace and tried by hand.
	# MENACE=wild in the environment plays a part with the knobs as shipped.
	if OS.get_environment("MENACE") != "wild":
		Menace.calm()
		Inventory.plain_start = true
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_part = args[0]
	if args.size() > 1:
		_out = args[1]
	# A hunt's bracer sleeps until its first boss falls. The checks stand on one that is awake: only the
	# hunts of "climb" and the check of the waking itself begin as a hunt does.
	Inventory.awake_start = not _part.begins_with("climb")
	seed(1)
	Settings.path = ""
	Bare.path = ""
	Bare.old_path = ""
	_run.call_deferred()


func _run() -> void:
	if BUILDS.has(_part):
		await _one_map(BUILDS[_part])
	if _part.begins_with("climb"):
		await _climb(int(_part.trim_prefix("climb")))
	if _part == "bare":
		await _check_intro()
		await _check_bare()
		await _check_shut_rooms()
	elif _part.begins_with("bare"):
		await _bare_run(int(_part.trim_prefix("bare")))
	if _part == "screen":
		await _check_screen()
		await _check_hit_stops()
		await _check_hit_reactions()
		await _check_skill_looks()
		await _check_loot_reveal()
		await _check_supports()
		await _check_danger()
		await _check_boss_moments()
		await _check_viking_moves()
		await _check_enemy_attacks()
		await _check_travel()
		await _check_kill_streak()
		await _check_fall()
		await _check_skill_bar()
		await _check_packs()
		await _check_swarm()
		await _check_seal()
		await _check_archers()
		await _check_marks()
		await _check_axe()
		await _check_bloated()
		await _check_last_stand()
		await _check_seer()
		await _check_wolves()
		await _check_chanter()
		await _check_garm()
		await _check_shield_bearer()
		await _check_tips()
		await _check_elite_deaths()
		await _check_hexer()
		await _check_sparring()
		await _check_dodge()
		await _check_torches()
		await _check_end_bosses()
		await _check_hel()
		await _check_endings()
		await _check_new_supports()
		await _check_bolt()
		await _check_crit_feel()
		await _check_cursed_door()
		await _check_gifts_listed()
		await _check_door_pay()
		await _check_hardest_blow()
		await _check_stone_teasers()
		await _check_who_waits()
		await _check_rune_gift()
		await _check_trophy_won()
		await _check_hunt_again()
		await _check_oath_teeth()
		await _check_bargain()
		await _check_norns()
		await _check_quiet_road()
		await _check_smith()
		await _check_road_sounds()
		await _check_shrine()
		await _check_road_marks()
		await _check_flourish()
		await _check_stat_oaths()
		await _check_cairn()
		await _check_own_cairn()
		await _check_thread()
		await _check_rot_and_trail()
		await _check_hoard()
		await _check_levels()
		await _check_realms()
		await _check_auto_fire()
		await _check_settings_rows()
		await _check_pointer()
		await _check_break_down_click()
		await _check_rebind()
		await _check_menu_standards()
		await _check_leaper()
		await _check_ranged_threat()
		await _check_exp_shards()
		await _check_menace()
		await _check_swarm_stage()
		await _check_clock()
		await _check_pointers()
		await _check_chest_pick()
		await _check_boss_pick()
		await _check_crafting_stop()
		await _check_rune_pick()
		await _check_paper_look()
		# Late, so the dice it rolls shift few checks: a check earlier in the list changed how a wolf leapt.
		await _check_side_weapons()
		await _check_orb_counters()
	if _part == "dodge":
		await _check_dodge()
	if _part == "bosses":
		await _open()
		await _check_axe()
		await _check_garm()
		await _check_seer()
		await _check_end_bosses()
		await _check_boss_moments()
	if _part == "hrim":
		await _check_hrim()
		await _check_range_ring()
	if _part == "lock":
		await _check_lock_on()
	if _part == "spear":
		await _check_windups()
		await _check_spearman()
		await _check_muspel()
		await _check_leaper()
	if _part == "levels":
		await _open()
		await _check_levels()
	if _part == "hud":
		await _open()
		await _check_stats()
		await _check_clock()
		await _check_crafting_stop()
	if _part == "near":
		await _check_near()
	if _part == "finds":
		await _check_plain_start()
		await _check_scarce_health()
		await _check_finds()
	if _part == "rounds":
		await _check_rounds()
	if _part == "rooms":
		await _check_shut_rooms()
		await _check_shrine_and_waves()
	if _part == "dev":
		await _check_dev()
	if _part == "floor":
		await _check_bare_floor()
	if _part == "mud":
		await _check_mud()
		await _check_bare_floor()
		await _check_arc()
		await _check_spikes()
	if _part == "home":
		await _check_home()
		await _check_offers()
		await _check_keys_alone()
	if _part == "armor":
		await _check_armor_effects()
	if _part == "stats":
		await _check_stats()
	if _part == "gold":
		await _check_gold()
		await _check_filter()
	if _part == "save":
		await _check_save()
	if _part == "title":
		await _check_title()
		await _check_menu_pages()
	if _part == "quit":
		await _open_title("")
		await _choose("Quit")
		await create_timer(1.0).timeout
		_expect("Quit closes the game", false)
	quit(1 if _failed else 0)


## Saving is off by default, so tests never touch the real save.
func _open(save_path: String = "", bare: StringName = &"") -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = save_path
	_main.bare = bare
	# The hunt's map opens by itself before a hunt: only its own checks let it.
	_main.shows_way = false
	_main.shows_intro = false
	root.add_child(_main)
	await process_frame
	_main.player.use_mouse = false
	# The boss's arena is the open floor many checks stand on: its gates shut only in their own check and for the bots.
	_main.level.locks = false
	# His gift dice are thrown anew each game. Left so, a check failed now and then: the last card at Hel's stage was one she cannot double.
	_main.player.inventory.rng.seed = 7
	# The smith comes by chance and changes what he wears: only his own check lets him.
	_main.smith_odds = 0.0
	# Rest sites take a stage's fight away: only their own check lets them stand.
	_main.site_odds = 0.0
	_main.trove_odds = 0.0
	_main.shop_odds = 0.0
	_main.omen_odds = 0.0
	_main.elite_odds = 0.0
	_main.run_log_path = ""
	# The stop to make ready waits for a click: only its own check lets it.
	_main.ready_stop = false
	# The roads of the hunt's map leave one to three doors, by its own dice: only their own checks walk them.
	_main.roads = false
	# The doors were drawn from the map before this was said.
	var fresh_doors := RandomNumberGenerator.new()
	fresh_doors.randomize()
	_main._offers = MapOffer.doors(_main.level.depth, fresh_doors)
	_main.shrine_odds = 0.0
	_main.cairn_odds = 0.0
	_main.own_cairns = false
	# The hoard's ceremony stops the fight for seconds: only its own check lets it.
	_main.ceremonies = false
	# The Norns too: one offering in eight would change its title and what a gift gives.
	_main.luck_odds = 0.0
	# And levels, whose rises would change what a blow does: only hunts and their own check have them.
	_main.level.levels = false


func _close() -> void:
	paused = false
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"skill_1", &"dodge"]:
		Input.action_release(action)
	_main.queue_free()
	await process_frame


## The start menu stands, and the game behind it is gone.
func _at_menu() -> bool:
	return root.find_children("*", "Main", false, false).is_empty() and root.find_children("*", "Title", false, false).size() == 1


func _close_menu() -> void:
	for title: Node in root.find_children("*", "Title", false, false):
		title.queue_free()
	await process_frame


## The hunt's map as it opens before a hunt, but closing it leads nowhere.
func _open_way() -> void:
	_main.shows_way = true
	_main._open_way()
	_main.shows_way = false
	_main._at_map = false
	await process_frame


func _one_map(runes: Array) -> void:
	await _open()
	_main.level.locks = true
	var inventory := _main.player.inventory
	inventory.bracer.links = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]
	inventory.bracer.socket_count = runes.size()
	for i: int in runes.size():
		inventory.bracer.sockets[i] = null if runes[i] == &"" else RuneLibrary.find(runes[i])
	inventory.changed.emit()
	# These parts are about a build's sounds and the way through a map. Since kills stopped dropping
	# healing, whether the bot lives through the first boss turns on chance, so here he is hit softer.
	if _part != "still" and OS.get_environment("MENACE") != "wild":
		Menace.damage = 0.7
	_main.start_map(1, 11)
	var time := await _play_map(_part == "still")
	if _part == "still":
		_expect("standing still gets you killed", _main.player.is_dead())
	elif _part != "start":
		# The starting runes alone may fail: picked up loot is meant to be worn.
		_expect("map finished", _main._next_stage == 2)
	_check_bodies(runes)
	_check_fight_sounds()
	print("%s: %.0fs, %d health, %d kills, boss %s" % [_part, time, int(_main.player.health), _main.level.kills,
		"%d%%" % roundi(100.0 * _main.level.boss.health / _main.level.boss.max_health) if _main.level.boss != null else "dead"])
	await _close()


## Kills leave bodies until the next map, except that frost shatters them.
func _check_bodies(runes: Array) -> void:
	if _main.level.depth == 1:
		return
	_expect("bodies on the cleared map: %d" % _bodies, _bodies < 10 if runes.has(&"nifl") or runes.has(&"rime") else _bodies > 0)
	_expect("bodies are gone once no stage stands", not _main.level.actors.get_children().any(func(node: Node) -> bool: return node is Corpse))


## A finished map must have made these sounds.
func _check_fight_sounds() -> void:
	var expected: Array[StringName] = [&"hit", &"draugr_die", &"draugr_wake", &"step", &"pickup"]
	if _part == "still":
		expected = [&"throw", &"hit", &"swipe", &"hurt", &"death"]
	elif _part == "start":
		# He may fall before he gets to any loot.
		expected.erase(&"pickup")
	else:
		expected.append_array([&"boss_roar", &"boss_slam", &"boss_fall", &"portal", &"portal_enter", &"land", &"drop_rare", &"pickup_rare", &"chest"])
		expected.append({&"mjolnir": &"throw", &"jotunn": &"slam", &"nifl": &"frost"}[BUILDS[_part][0]])
	var silent := expected.filter(func(id: StringName) -> bool: return not Sound.play_counts.has(id))
	_expect("sounds were heard, missing: %s" % [silent], silent.is_empty())
	# With the starting runes, time can run out in the middle of the boss fight.
	var level := _main.level
	var fighting := level.boss != null and level.awake.has(level.boss) and not _main.player.is_dead()
	_expect("boss music plays for the boss only", Sound.music_playing == (&"title" if level.is_home else &"boss" if fighting else &"dungeon"))


func _map_limit() -> float:
	return MAP_SECONDS if _main.level.oaths.is_empty() else SWORN_SECONDS


func _climb(map_seed: int) -> void:
	seed(map_seed)
	await _open()
	_main.level.locks = true
	_main.player.inventory.rng.seed = map_seed
	# One of the hunts is sworn, so every round shows how hard the oaths make it.
	# CLIMB_OATHS=0,2 swears those instead, to try one alone; CLIMB_OATHS=none swears nothing.
	var asked_oaths := OS.get_environment("CLIMB_OATHS")
	if asked_oaths == "none":
		pass
	elif asked_oaths != "":
		for asked_oath: String in asked_oaths.split(","):
			_main.player.inventory.swear(int(asked_oath))
	elif map_seed == 23:
		for sworn_oath: int in Oaths.ALL.size():
			_main.player.inventory.swear(sworn_oath)
	print("oaths: %s" % Oaths.names(_main.player.inventory.oaths))
	# CLIMB_WELL=1:5,0:2 gives him those ranks of the well's boons (boon:ranks), to weigh one boon against another.
	for asked_boon: String in OS.get_environment("CLIMB_WELL").split(",", false):
		_main.player.inventory.boons.ranks[int(asked_boon.get_slice(":", 0))] = int(asked_boon.get_slice(":", 1))
	print("well: %s" % [_main.player.inventory.boons.ranks])
	# CLIMB_GIFTS=24,24 hands him those gifts before the first map, to weigh one gift against none.
	for asked_gift: String in OS.get_environment("CLIMB_GIFTS").split(",", false):
		_main.player.inventory.take_blessing(int(asked_gift))
	print("given: %s" % [_main.player.inventory.blessings.taken])
	# CLIMB_LEVELS=0 hunts without levels, to weigh them against none.
	_main.level.levels = OS.get_environment("CLIMB_LEVELS") != "0"
	print("levels: %s" % _main.level.levels)
	# One of the hunts takes the cursed door every time, so every round weighs it against the quiet one.
	var climb_door := 2 if map_seed == 22 and OS.get_environment("CLIMB_DOOR") == "" else clampi(int(OS.get_environment("CLIMB_DOOR")), 0, 2)
	print("door: %d" % climb_door)
	_main.start_map(1, map_seed)
	var way_on: MapTableView = _main.map_view
	# The gifts he holds, kept here because a won hunt empties his bag.
	var gift_names: PackedStringArray = []
	for stage: int in range(1, Run.LENGTH + 1):
		var wins_before: int = _main.player.inventory.records["wins"]
		# How the stage hurt him: [hits, shares of his health lost, the largest, his lowest health, who hit hardest].
		var wounds: Array = [0, 0.0, 0.0, 1.0, ""]
		# What the boss's own fight took, and how much of that came from others than the boss.
		var boss_wounds: Array = [0.0, 0.0]
		var hunted := _main.player
		# Every blow of the stage as [frame, share of his health], to tell how fast a death came.
		var blows: Array = []
		var count_wound := func(share: float) -> void:
			wounds[0] += 1
			wounds[1] += share
			if share > wounds[2]:
				wounds[2] = share
				wounds[4] = hunted.last_hit_by
			wounds[3] = minf(wounds[3], hunted.health / hunted.max_health())
			blows.append([Engine.get_process_frames(), share])
			var boss_now := _main.level.boss
			if boss_now != null and _main.level.awake.has(boss_now):
				boss_wounds[0] += share
				if hunted.last_hit_by != boss_now.spoken_name():
					boss_wounds[1] += share
		hunted.hurt.connect(count_wound)
		# Frames in which the boss was awake and standing: how long his fight lasted.
		var boss_frames: Array = [0]
		var count_boss := func() -> void:
			var boss_up := _main.level.boss
			if boss_up != null and is_instance_valid(boss_up) and _main.level.awake.has(boss_up):
				boss_frames[0] += 1
		process_frame.connect(count_boss)
		var time := await _play_map(false)
		process_frame.disconnect(count_boss)
		hunted.hurt.disconnect(count_wound)
		if hunted.is_dead() and not blows.is_empty():
			# How much of his health the last two and the last five seconds took, and in how many blows.
			var died_at: int = blows.back()[0]
			var last: Array = [0.0, 0, 0.0, 0]
			for blow: Array in blows:
				if died_at - int(blow[0]) <= 120:
					last[0] += blow[1]
					last[1] += 1
				if died_at - int(blow[0]) <= 300:
					last[2] += blow[1]
					last[3] += 1
			print("death %d: his last 2 s took %.0f%% in %d blows, his last 5 s %.0f%% in %d blows" % [stage, last[0] * 100.0, last[1], last[2] * 100.0, last[3]])
		var bag := _main.player.inventory
		var won: bool = bag.records["wins"] > wins_before
		var cleared := won or _main._next_stage > stage
		print("stage %d: %s after %.0fs, %d health, prize %s, power %d, %d runes, %d sockets, %d gold" % [stage,
			"cleared" if cleared else ("died" if _main.player.is_dead() else "ran out of time"), time, roundi(_main.player.health),
			MapOffer.REWARDS[_main.level.offer.reward], _power(), bag.owned_runes().size(), bag.bracer.socket_count, bag.gold])
		print("level %d: %d, rises %s" % [stage, bag.growth.level(), bag.growth.taken])
		print("wounds %d: %d hits took %.0f%% of his health, lowest %.0f%%, hardest %.0f%% from %s, last from %s, boss %s" % [stage, wounds[0], wounds[1] * 100.0,
			wounds[3] * 100.0, wounds[2] * 100.0, wounds[4], hunted.last_hit_by, _main.level.boss.spoken_name() if _main.level.boss != null else "down"])
		# Who took it from him, over the whole hunt so far: the wounds line only names the hardest blow.
		var harm_names: Array = hunted.harm.keys()
		harm_names.sort_custom(func(one: String, other: String) -> bool: return hunted.harm[one] > hunted.harm[other])
		var harm_words: PackedStringArray = []
		for harm_name: String in harm_names:
			harm_words.append("%s %.0f%%" % [harm_name, float(hunted.harm[harm_name]) * 100.0])
		print("harm %d: %s; the boss fight lasted %.0fs and took %.0f%%, of it %.0f%% from his helpers" % [stage, ", ".join(harm_words), boss_frames[0] / 60.0, boss_wounds[0] * 100.0, boss_wounds[1] * 100.0])
		if won or not cleared or stage >= maxi(1, int(OS.get_environment("CLIMB_STAGES")) if OS.get_environment("CLIMB_STAGES") != "" else Run.LENGTH):
			# What the gods gave him, so a weak hunt can be told from a weak build.
			print("gifts: %s" % ", ".join(gift_names))
			break
		# Through the first door, whatever it holds; CLIMB_DOOR=2 takes the cursed one instead, to weigh the doors.
		way_on._cards[climb_door].pressed.emit()
		await process_frame
		# And a gift, as often as the gods give behind that door: another card each stage, so no hunt is
		# built from one card alone (the first card every time once gave four gifts of speed and no hunt won).
		# Before stages 5 and 8 that is the last card, Hel's bargain.
		while _main.blessing_view.visible:
			var gift_held: int = _main.player.inventory.blessings.taken.size()
			var gift_cards: Array = _main.blessing_view._cards
			gift_cards[stage % gift_cards.size()].pressed.emit()
			await process_frame
			var gifts_now: Array[int] = _main.player.inventory.blessings.taken
			for gift_at: int in range(gift_held, gifts_now.size()):
				gift_names.append(Blessings.title(gifts_now[gift_at]))
	await _close()


## "bare" and a number: the bot plays the bare run, as hard as it ships, with each skill in turn. For weighing, not a check.
func _bare_run(map_seed: int) -> void:
	Menace.wild()
	Menace.mire = 1.0
	# BARE=1.2,0.8 tries the dead with 1.2 times their health and 0.8 times their damage; BARE_SKILLS=mjolnir,storm only those skills.
	var knobs := OS.get_environment("BARE").split_floats(",", false)
	if knobs.size() == 2:
		for row: Array in Bare.KINDS:
			for column: int in 2:
				Bare.set_kind(row[0], column, row[3 + column] * knobs[column])
	var only := OS.get_environment("BARE_SKILLS").split(",", false)
	for skill: Array in Bare.SKILLS:
		if not only.is_empty() and not only.has(String(skill[0])):
			continue
		seed(map_seed)
		await _open("", skill[0])
		_main.level.locks = true
		_main.level.levels = Bare.level_ups
		# How much of his health each stage took, in how many hits, and how much of it once its boss was up.
		var took: Array = [0, 0.0, 0.0]
		_main.player.hurt.connect(func(share: float) -> void:
			took[0] += 1
			took[1] += share
			if _main.level.sealed:
				took[2] += share)
		for stage: int in range(1, Bare.length + 1):
			took.assign([0, 0.0, 0.0])
			var time := await _play_map(false)
			var won := _main.fall_screen.is_ending()
			print("bare %s stage %d: %s after %.0fs, lowest %.0f%%, killer %s, boss %s, %d kills" % [skill[0], stage,
				"won" if won else "cleared" if _main.level.depth > stage else "died" if _main.player.is_dead() else "out of time", time,
				_main.player.lowest * 100.0, _main.player.last_hit_by if _main.player.is_dead() else "-",
				"%d%%" % roundi(100.0 * _main.level.boss.health / _main.level.boss.max_health) if _main.level.boss != null else "down", _main.level.kills])
			print("    level %d, %d of the dead left standing" % [_main.player.inventory.growth.level(), _main.level.left()])
			print("    %d hits took %.0f%%, %.0f%% of it with the boss up; so far %s" % [took[0], took[1] * 100.0, took[2] * 100.0, _main.player.harm])
			# BARE_ON=1 goes on after a fall, with the levels he had, to see how the later stages stand.
			if not won and _main.level.depth == stage and OS.get_environment("BARE_ON") != "" and stage < Bare.length:
				_main._start_bare_stage(stage + 1)
				await process_frame
				continue
			if won or _main.level.depth == stage:
				break
		await _close()


## What a run hands out: artifacts from a chest room and from champions, support runes from bosses, and all of it stays
## his until the run ends, whatever he turns in the dev menu.
func _check_finds() -> void:
	await _open("", &"mjolnir")
	_main.ceremonies = true
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	var view := _main.hoard_view
	var chest_of := func() -> Chest:
		for node: Node in level.actors.get_children():
			if node is Chest and not node.is_queued_for_deletion():
				return node
		return null
	var with_chest := 0
	for i: int in 9:
		_main._start_bare_stage(i + 1)
		await process_frame
		var box: Chest = chest_of.call()
		with_chest += int(level.chests_here == 1 + int(level.has_shrine) and not box.wants_blood and box != null and level.map.room_at(DungeonMap.to_cell(box.ground)).kind == RoomPlan.Kind.SIDE
			and level.springs.size() == int(level.has_spring) and level.map.plan.of_kind(RoomPlan.Kind.SIDE).size() == 1 + int(level.has_spring) + int(level.has_shrine) and level.foes_in(level.map.room_at(DungeonMap.to_cell(box.ground))).is_empty())
	_expect("every stage has a chest in a side room of its own, and nobody in it: %d of 9" % with_chest, with_chest == 9)
	_main._start_bare_stage(1)
	await process_frame
	var chest: Chest = chest_of.call()
	player.place(chest.ground + Vector2(90.0, 40.0))
	await _frames(30)
	await _screenshot("finds_room")
	player.place(chest.ground + Vector2(30.0, 0.0))
	await _until_shown(view)
	_expect("it offers three artifacts, no two alike", view.visible and paused and view._prizes.size() == 3 and view._prizes.all(func(one: Loot) -> bool: return one.kind == Loot.Kind.ARTIFACT)
		and view._prizes[0].artifact != view._prizes[1].artifact and view._prizes[1].artifact != view._prizes[2].artifact and view._prizes[0].artifact != view._prizes[2].artifact)
	await _wait_real(4.0)
	await _screenshot("finds_chest")
	var relic := view._prizes[0].artifact
	view.chosen.emit(view._prizes[0])
	view.hide()
	await process_frame
	_expect("the one he takes is his", not paused and bag.artifacts.held == ([relic] as Array[StringName]))
	# Switched off in the dev menu, an artifact is offered by nobody; with none left a chest is empty and holds nobody up.
	var left_on: Array[StringName] = [&"whetstone", &"tyr_hand"]
	left_on.erase(relic)
	_main.dev_menu.switch_all(false)
	for id: StringName in left_on:
		_main.dev_menu.switch_artifact(id, true)
	var offered: Dictionary[StringName, bool] = {}
	for i: int in 20:
		for great: bool in [false, true]:
			for one: Loot in level.relic_prizes(Vector2(i * 50.0, 0.0), great):
				offered[one.artifact] = true
	_expect("only those switched on are offered: %s" % [offered.keys()], offered.size() == left_on.size() and left_on.all(func(id: StringName) -> bool: return offered.has(id)))
	_expect("what he holds stays his", bag.artifacts.has(relic))
	_main.dev_menu.switch_all(false)
	level.open_hoard(player.ground)
	await _frames(5)
	_expect("with all of them off a chest is empty and the fight goes on", not view.visible and not paused)
	_main.dev_menu.switch_all(true)
	_expect("and all can be switched on again", Bare.switched_off.is_empty() and level.relic_prizes(Vector2.ZERO, false).size() == 3)
	# A boss's runes, until every socket is taken.
	for stage: int in range(1, 5):
		if stage > 1:
			_main._start_bare_stage(stage)
			await process_frame
		player._grace_left = 1e6
		await _fell_all()
		await _until_shown(view)
		_expect("stage %d: its boss lays out three runes that fit his skill" % stage, view.visible and view._prizes.size() == 3 and view._prizes.all(func(one: Loot) -> bool: return one.kind == Loot.Kind.RUNE and not one.rune.is_skill() and one.rune.supports(bag.bracer.main_rune())))
		_expect("stage %d: the way on waits for him" % stage, level.picks_wait())
		if stage == 1:
			await _wait_real(4.0)
			await _screenshot("finds_boss")
		var rune := view._prizes[0].rune.id
		view.chosen.emit(view._prizes[0])
		view.hide()
		await _frames(3)
		_expect("stage %d: %s feeds his skill" % [stage, rune], bag.bracer.supports().size() == stage and bag.find_rune(rune) != null and not level.picks_wait())
	_expect("every support that fits can turn up: %d" % RuneLibrary.pool().filter(func(one: Rune) -> bool: return not one.is_skill() and one.supports(bag.bracer.main_rune())).size(), RuneLibrary.known.is_empty())
	_expect("his bracer gives nothing of its own", bag.bracer.mods.is_empty())
	# The dev menu dresses him again: what he found stays, what he set there comes and goes.
	var runes := bag.owned_runes()
	_main.dev_menu.turn(&"pack", 10.0) if _main.dev_menu.has_method(&"turn") else null
	_main.dev_menu.hold(&"whetstone", relic != &"whetstone")
	_expect("he keeps what he found when he turns something in the dev menu", bag.owned_runes() == runes and bag.artifacts.has(relic) and (relic == &"whetstone" or bag.artifacts.has(&"whetstone")))
	_main.dev_menu.hold(&"whetstone", false)
	_expect("and what he set there goes again", bag.owned_runes() == runes and bag.artifacts.held.size() == (0 if relic == &"whetstone" else 1))
	# Champions.
	_main._start_bare_stage(7)
	await process_frame
	for guard: Draugr in level.guards.duplicate():
		guard.take_hit({&"physical": 1e9}, Vector2.ZERO)
	await _until_shown(view)
	_expect("champions leave three great artifacts", view.visible and view._prizes.size() == 3 and view._prizes.all(func(one: Loot) -> bool: return one.kind == Loot.Kind.ARTIFACT and Artifacts.row(one.artifact).size() > 6))
	await _wait_real(4.0)
	await _screenshot("finds_champions")
	view.chosen.emit(view._prizes[0])
	view.hide()
	await process_frame
	_main._start_bare()
	await process_frame
	_expect("a new run begins with none of it", bag.artifacts.held.is_empty() and bag.bracer.supports().is_empty() and level.depth == 1)
	_main.ceremonies = false
	await _close()


func _until_shown(view: Control) -> void:
	for i: int in 200:
		await process_frame
		if view.visible:
			return


func _wait_real(seconds: float) -> void:
	await _frames(roundi(seconds * 60.0))


## Three rounds: the dead grow, the bosses learn, champions hold two arenas, and all three bosses end it together.
func _check_rounds() -> void:
	await _open("", &"jotunn")
	var level := _main.level
	var player := _main.player
	level.locks = true
	_expect("which round a stage is in", [1, 3, 4, 6, 7, 9].map(func(stage: int) -> int: return Bare.round_of(stage)) == [1, 1, 2, 2, 3, 3])
	_expect("champions on 7 and 8, all the bosses so far on 3, 6 and 9", range(1, 10).filter(Bare.has_champions) == [7, 8] and range(1, 10).filter(Bare.is_finale) == [3, 6, 9]
		and [3, 6, 9].map(func(stage: int) -> int: return Bare.lords_of(stage).size()) == [3, 6, 9])
	_expect("the first round's boss knows nothing new", not level.boss.has_learned() and level.boss.max_health == 1120.0)
	# Hrodvar's lines.
	_main._start_bare_stage(4)
	await process_frame
	var jarl := level.boss as Jarl
	_expect("in the second round he has as much more health and damage as the round gives: %.0f, %.1f" % [jarl.max_health, jarl.damage], jarl.has_learned() and is_equal_approx(jarl.max_health, roundf(1120.0 * (1.0 + Bare.round_health / 100.0))) and is_equal_approx(jarl.damage, snappedf(44.0 * (1.0 + Bare.round_damage / 100.0), 0.1)))
	await _alone_with(jarl)
	for between: bool in [false, true]:
		player.place(jarl.ground + Vector2(200.0, 0.0))
		player.health = player.max_health()
		player._grace_left = 0.0
		jarl._begin_attack(Jarl.Attack.QUAKE)
		if between:
			player.place(jarl.ground + Vector2.from_angle(TAU / 16.0) * 200.0)
		await _frames(40)
		await _screenshot("rounds_quake")
		await _frames(35)
		_expect("the ground splits %s" % ["beside him" if between else "under him"], (player.health == player.max_health()) == between and jarl._state != Draugr.State.WINDUP)
	# His leap lands right on him: from one and the same spot there is no way to aim, and that must not hold the game.
	player.place(jarl.ground)
	print("same spot: %s" % (player.ground == jarl.ground))
	jarl._begin_attack(Jarl.Attack.QUAKE)
	_expect("he splits the ground from the very spot the hunter stands on", jarl._splits.all(func(end: Vector2) -> bool: return end.distance_to(jarl.ground) > 100.0))
	# Gullveig's ring.
	_main._start_bare_stage(5)
	await process_frame
	var seer := level.boss as Seer
	await _alone_with(seer)
	player.place(level.map.boss_at() + Vector2(60.0, 0.0))
	seer.ground = level.map.boss_at() + Vector2(-260.0, 0.0)
	player.health = player.max_health()
	player._grace_left = 0.0
	seer._begin_attack(Seer.Attack.RING)
	await _frames(30)
	await _screenshot("rounds_ring")
	var curses := level.actors.get_children().filter(func(node: Node) -> bool: return node is Curse).size()
	_expect("a ring of curses lies around him: %d" % curses, curses >= 6)
	# The ring has burst, and the last has not.
	await _frames(26)
	_expect("in its middle none reaches him", player.health == player.max_health())
	await _frames(36)
	_expect("the last one lies in the middle", player.health < player.max_health())
	# Garm's fire.
	_main._start_bare_stage(6)
	await process_frame
	var garm := _only_lord(2, 2) as Garm
	await _alone_with(garm)
	garm.ground = level.map.boss_at() + Vector2(-220.0, 0.0)
	player.place(level.map.boss_at() + Vector2(40.0, 0.0))
	garm._charges_left = 1
	garm._begin_attack(Garm.Attack.CHARGE)
	await _frames(20)
	player.place(level.map.boss_at() + Vector2(40.0, 200.0))
	await _frames(70)
	await _screenshot("rounds_fire")
	player.health = player.max_health()
	player._grace_left = 0.0
	player.place(level.map.boss_at() + Vector2(0.0, 0.0))
	await _frames(28)
	var burned := player.max_health() - player.health
	_expect("the way he charged burns: %.1f" % burned, burned > 0.0 and player.last_hit_by == garm.title)
	garm.take_hit({&"physical": 1e9}, Vector2.ZERO)
	await _frames(2)
	_expect("and goes out when he falls", level.actors.get_children().all(func(node: Node) -> bool: return not node is FireTrail))
	# The champions.
	_main._start_bare_stage(7)
	await process_frame
	var names: Array = level.guards.map(func(one: Draugr) -> String: return one.elite_name)
	_expect("champions hold the arena, no two alike: %s" % [names], level.boss == null and level.guards.size() == 4 and names.all(func(one: String) -> bool: return names.count(one) == 1))
	_expect("with their own health: %.0f" % level.guards[0].max_health, level.guards.all(func(one: Draugr) -> bool: return is_equal_approx(one.max_health, roundf(Bare.champion_health * (1.0 + 2.0 * Bare.round_health / 100.0)))))
	_expect("they wait", level.is_timed() == (level.timed and Bare.minutes > 0.0) and level.is_guarded() and level.guards.all(func(one: Draugr) -> bool: return not level.awake.has(one)))
	for enemy: Draugr in level.enemies.duplicate():
		if not level.is_guard(enemy):
			enemy.take_hit({&"physical": 1e9}, Vector2.ZERO)
	player.place(level.map.boss_at())
	await _frames(5)
	_expect("he walks in, the gates shut and they wake", level.sealed and not level.seals.is_empty() and level.guards.all(func(one: Draugr) -> bool: return level.awake.has(one)))
	await _frames(60)
	await _screenshot("rounds_champions")
	for i: int in 4:
		_expect("no way on while %d stand" % level.guards.size(), level.portal == null and level.sealed)
		player.health = player.max_health()
		level.guards[0].take_hit({&"physical": 1e9}, Vector2.ZERO)
		await _frames(3)
	_expect("the last of them opens it", level.portal != null and not level.sealed and level.boss_fell and level.seals.is_empty())
	# The finale: the third comes when the second is at half his health, or when either of them falls.
	for way: String in ["half", "first falls", "second falls", "at once"]:
		_main._start_bare_stage(3)
		await process_frame
		var first := level.boss
		await _alone_with(first)
		_expect("%s: one stands there at first" % way, level.lords().size() == 1 and level.coming.size() == 2 and first is Jarl)
		_harm_to(first, 0.55)
		await _frames(100)
		_expect("%s: above half he is alone" % way, level.lords().size() == 1)
		if way == "at once":
			first.take_hit({&"physical": 1e9}, Vector2.ZERO)
			await _frames(5)
			_expect("felled at once: no way on yet", level.portal == null and level.is_guarded() and level.sealed)
			await _until_lords(2)
			_expect("felled at once: the other two come", level.lords().size() == 2 and level.boss is Seer)
		else:
			_harm_to(first, 0.49)
			await _frames(20)
			_expect("%s: his circle shows before he comes" % way, level.lords().size() == 1 and level._entering > 0.0)
			await _until_lords(2)
			_expect("%s: at half the second joins" % way, level.lords().size() == 2 and level.lords()[1] is Seer and level.boss == first)
			await _frames(100)
			_expect("%s: and no third yet" % way, level.lords().size() == 2)
			var second := level.lords()[1]
			if way == "half":
				_harm_to(second, 0.49)
			else:
				(first if way == "first falls" else second).take_hit({&"physical": 1e9}, Vector2.ZERO)
			await _until_lords(3 if way == "half" else 2)
			_expect("%s: the third joins" % way, level.lords().size() == (3 if way == "half" else 2) and level.coming.is_empty() and level.lords().any(func(one: Boss) -> bool: return one is Garm))
			if way == "half":
				await _frames(150)
				await _screenshot("rounds_finale")
		for i: int in level.lords().size():
			_expect("%s: no way on while %d stand" % [way, level.lords().size()], level.portal == null and level.sealed and level.boss != null)
			level.lords()[0].take_hit({&"physical": 1e9}, Vector2.ZERO)
			await _frames(3)
		_expect("%s: the last to fall opens it" % way, level.portal != null and not level.sealed and level.boss == null and level.guards.is_empty())
	# The later ones: those of the earlier phases come first and are as they were, and no more than three stand at once.
	for stage: int in [6, 9]:
		_main._start_bare_stage(stage)
		await process_frame
		await _alone_with(level.boss)
		var met: Array[Boss] = []
		var came: Array = []
		var most := 0
		for i: int in 4000:
			player.health = player.max_health()
			for lord: Boss in level.lords():
				if not met.has(lord):
					met.append(lord)
					came.append([Level.BOSS_TITLES.find(lord.title), roundi(lord.max_health), lord.has_learned()])
					lord._timer = 100.0
			most = maxi(most, level.lords().size())
			if level.lords().size() == Bare.lords_most or level.coming.is_empty() and level._entering < 0.0:
				if i % 40 == 0 and not level.lords().is_empty():
					if stage == 9 and met.size() == 6:
						await _screenshot("phases_nine")
					level.lords()[0].take_hit({&"physical": 1e9}, Vector2.ZERO)
			else:
				for lord: Boss in level.lords():
					lord.health = minf(lord.health, lord.max_health * 0.49)
			await process_frame
			met = met.filter(func(one: Variant) -> bool: return is_instance_valid(one))
			if not level.is_guarded():
				break
		var wanted: Array = []
		for one: Vector2i in Bare.lords_of(stage):
			wanted.append([one.x, roundi([1120.0, 1140.0, 1000.0][one.x] * (1.0 + (one.y - 1) * Bare.round_health / 100.0)), one.y > 1])
		_expect("stage %d: %d bosses, each as in its own phase, three at once at most: %s" % [stage, wanted.size(), came], came == wanted and most == 3)
		_expect("stage %d: then the way on opens" % stage, level.portal != null and not level.sealed)
	await _close()


## Sends him into the arena with one of the bosses, and everyone else away. Nothing hurts him for good.
func _alone_with(boss: Boss) -> void:
	var level := _main.level
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != boss:
			level.enemies.erase(enemy)
			level.awake.erase(enemy)
			enemy.queue_free()
	level.ambushes.clear()
	_main.player.skills.clear()
	_main.player.place(level.map.boss_at() + Vector2(150.0, 0.0))
	_main.player.health = _main.player.max_health()
	boss.summoned = 0
	await _frames(3)
	boss._timer = 100.0


## One of the bosses in place of whoever stands in the arena, and nobody else to come.
func _only_lord(kind: int, from_round: int) -> Boss:
	var level := _main.level
	var was := level.boss
	level.enemies.erase(was)
	level.awake.erase(was)
	was.queue_free()
	level.boss = null
	level._lords.clear()
	level.coming.assign([Vector2i(kind, from_round)])
	level._enters_at = level.map.boss_at()
	level._enter()
	return level.boss


## Everyone who keeps the way shut falls, those who have yet to come too.
func _fell_all() -> void:
	for i: int in 1500:
		for one: Draugr in _main.level.enemies.duplicate():
			if _main.level.is_guard(one):
				one.take_hit({&"physical": 1e9}, Vector2.ZERO)
		if not _main.level.is_guarded():
			return
		await process_frame


func _harm_to(boss: Boss, share: float) -> void:
	_main.player.health = _main.player.max_health()
	boss.health = boss.max_health * share


func _until_lords(count: int) -> void:
	for i: int in 200:
		_main.player.health = _main.player.max_health()
		await process_frame
		if _main.level.lords().size() == count and _main.level._entering < 0.0:
			return


## In a bare run: the dead hurt him from a little way off, a boss's touch is twice a draugr's, and each boss strikes near him.
func _check_near() -> void:
	await _open("", &"jotunn")
	var level := _main.level
	var player := _main.player
	player.skills.clear()
	level.locks = false
	var foe: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.kind == &"draugr" and one.elite_name == "")[0]
	var touch := func(who: Draugr, gap: float) -> float:
		who._state = Draugr.State.RECOVER
		who._touch_wait = 0.0
		player.health = player.max_health()
		player._grace_left = 0.0
		player.ground = who.ground + Vector2(gap, 0.0)
		who._touch(0.016)
		return player.max_health() - player.health
	_expect("30 health", player.max_health() == 30.0)
	_expect("a draugr hurts him from a step away, for half its blow", is_equal_approx(touch.call(foe, 49.0), 3.0) and touch.call(foe, 52.0) == 0.0)
	foe._state = Draugr.State.WINDUP
	foe._touch_wait = 0.0
	player._grace_left = 0.0
	player.health = player.max_health()
	player.ground = foe.ground + Vector2(30.0, 0.0)
	foe._touch(0.016)
	_expect("not while it winds up, so its blow lands", player.health == player.max_health())
	for stage: int in [1, 2, 3]:
		_main._start_bare_stage(stage)
		await process_frame
		var boss := level.boss if stage < 3 else _only_lord(2, 1)
		await _alone_with(boss)
		_expect("%s: his touch takes twice a draugr's" % boss.short_name, is_equal_approx(touch.call(boss, boss.touch_range() - 1.0), 6.0))
		# Stood beside, he strikes at whoever is near before long.
		boss._state = Draugr.State.CHASE
		boss._timer = 0.0
		var hardest := 0.0
		var touched := 0
		for i: int in 900:
			player.place(level.map.constrain(boss.ground + Vector2(boss.touch_range() - 4.0, 0.0), Player.RADIUS)) if boss._state == Draugr.State.CHASE else null
			player.health = player.max_health()
			await process_frame
			var lost := player.max_health() - player.health
			hardest = maxf(hardest, lost)
			touched += 1 if is_equal_approx(lost, 6.0) else 0
			if stage == 2 and boss._state == Draugr.State.WINDUP and boss._attack == Seer.Attack.SWEEP and boss._timer < 0.25 and boss._timer > 0.2:
				await _screenshot("near_sweep")
			if hardest > 6.0 and touched > 0:
				break
		_expect("%s: he strikes who stands near, and touches him: %.1f, %d" % [boss.short_name, hardest, touched], is_equal_approx(hardest, 15.0) and touched > 0)


## The bare run: a skill and the fight. Nine stages in a row, nothing to pick up or choose, and a fall or a win starts it over.
func _check_bare() -> void:
	await _open("", &"jotunn")
	var level := _main.level
	var player := _main.player
	var chests := func() -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest).size()
	_expect("a bare run begins in the fight, with the skill he chose", Bare.on and not level.is_home and level.depth == 1 and player.skills.size() == 1 and player.skills[0].rune.id == &"jotunn")
	_expect("he strikes as his rune says: every %.2fs for %d" % [player.skills[0].cooldown, roundi(player.skills[0].hit_damage())],
		is_equal_approx(player.skills[0].cooldown, 1.3) and is_equal_approx(player.skills[0].hit_damage(), 59.0) and is_equal_approx(RuneLibrary.find(&"jotunn").damage, 59.0))
	# A number of an enemy is the number: what it says is what he has, and what his blow takes.
	var off: Array = level.enemies.filter(func(one: Draugr) -> bool:
		var has := Bare.numbers_of(Bare.ELITES[one.elite_at] if one.elite_at >= 0 else one.kind)
		return one.max_health != has.x or one.damage != has.y or absf(one._speed / has.z - 1.0) > 0.16)
	_expect("each has the plain numbers of its kind: %s" % [off], off.is_empty())
	var before_blow := player.health
	player._grace_left = 0.0
	player.take_damage(Bare.numbers_of(&"draugr").y)
	_expect("a blow takes its number from him", is_equal_approx(before_blow - player.health, 6.0))
	player.health = player.max_health()
	player._grace_left = 0.0
	_expect("it says how long it is", Run.title(1) == "Stage 1 of 9")
	_expect("no bonus, no gift, no side weapon and no last stand", player.inventory.bracer.boons.is_empty() and player.side_skills.is_empty() and not player.has_last_stand)
	_expect("one chest stands on the map, and the bosses and the dead do", chests.call() == 1 + int(level.has_shrine) and level.boss != null and level.enemies.size() > 10)
	await _check_bare_rooms()
	var foe: Draugr = level.enemies[0]
	foe.max_health = 1000.0
	foe.health = 1000.0
	foe.take_hit({&"ice": 5.0, &"fire": 5.0, &"lightning": 5.0}, Vector2.ZERO)
	_expect("no hit burns, chills or shocks", foe.ailments.burn_stacks() == 0 and not foe.ailments.is_chilled() and foe.ailments.shock == 0.0)
	await _press(&"bracer")
	_expect("there is no gear to look at", not _main.bracer_screen.visible and not paused)
	var places: Array = [level.biome.kind]
	var bosses: Array = [level.boss_kind]
	for stage: int in range(1, Bare.length + 1):
		player.health = 20.0
		# Champions, or bosses who join one after the other: until nobody keeps the way shut.
		for i: int in 1500:
			if not level.is_guarded():
				break
			for enemy: Draugr in level.enemies.duplicate():
				if level.is_guard(enemy):
					enemy.take_hit({&"physical": 1000000.0}, Vector2.ZERO)
			player.health = 20.0
			await process_frame
		for i: int in 240:
			await process_frame
			# Whoever is still up does not decide this check.
			player.health = 20.0
		if stage == Bare.length:
			break
		_expect("stage %d: its boss leaves the way on and no choice" % stage, level.portal != null and not _main.hoard_view.visible and not level.picks_wait() and level.streak.count == 0)
		_expect("stage %d: he earns nothing" % stage, player.inventory.gold == 0 and player.inventory.souls == 0 and player.inventory.growth.taken.is_empty())
		player.ground = level.portal.ground + Vector2(200.0, 0.0)
		await process_frame
		await process_frame
		player.ground = level.portal.ground
		for i: int in 200:
			await process_frame
			if level.depth > stage or _main.fall_screen.is_ending():
				break
		# An artifact he found may leave him less than that at most.
		_expect("the next stage follows at once, and he brings his wounds: %.1f health, stage %d" % [player.health, level.depth], level.depth == stage + 1 and player.health == minf(20.0, player.max_health()) and player.health < Bare.health and not paused)
		places.append(level.biome.kind)
		bosses.append(level.boss_kind)
	places.sort()
	bosses.sort()
	_expect("each place three times, a boss each on the first two stages of two phases, and Hrodvar first where all wait: %s %s" % [places, bosses], places == [0, 0, 0, 1, 1, 1, 2, 2, 2] and bosses == [-1, -1, 0, 0, 0, 0, 0, 1, 1])
	_expect("the last boss wins the run", _main.fall_screen.is_ending())
	await _check_valkyrie()
	await _press(&"use")
	await process_frame
	_expect("a key fights it again from the first stage", level.depth == 1 and not level.is_home and not _main.fall_screen.is_ending() and _main._bare_seconds < 1.0)
	player.take_damage(1000000.0)
	player.take_damage(1000000.0)
	player.fall_now("a check")
	await process_frame
	_expect("a fall is a fall", player.is_dead() and _main.fall_screen.buttons().size() == 2)
	await _check_hands()
	await _press(&"use")
	await process_frame
	_expect("he stands on the floor again, whole and seen", not is_instance_valid(player.last_scene) and player._body.visible and player._body._torso.position == player._body._torso_at and player.z_index == 0 and player.self_modulate.a == 1.0
		and (player._body.get_node(^"Paper").material as ShaderMaterial).get_shader_parameter(&"hole") == Vector4.ZERO and not Sound.hushed and _main.hud.modulate.a == 1.0 and player.tally.kills == 0)
	_expect("and he fights again at once", level.depth == 1 and not player.is_dead() and not level.is_home and player.skills[0].rune.id == &"jotunn")
	await _close()
	await _open()
	_expect("the whole game is as it was after a bare run", not Bare.on and _main.level.is_home and Run.title(1) == "Stage 1 of 10")
	await _close()


## He begins with a hammer that stops at the first it hits, and a bracer that gives nothing.
func _check_plain_start() -> void:
	Inventory.plain_start = false
	await _open("", &"mjolnir")
	var player := _main.player
	var bracer := player.inventory.bracer
	var plain := func() -> bool:
		return bracer.mods.is_empty() and bracer.boons.is_empty() and bracer.full.is_empty() and bracer.graded_title() == "Worn Bracer"
	_expect("his bracer gives nothing: %s" % bracer.graded_title(), plain.call() and player.max_health() == Bare.health and player.crit_chance() == 0.0 and player.skills[0].hit_damage() == Bare.RUNES[&"mjolnir"][0])
	# Three in a row before him, two of them shoulder to shoulder.
	for enemy: Draugr in _main.level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var row: Array[Draugr] = []
	for x: float in [90.0, 100.0, 150.0]:
		var foe := _main.level.spawn(Level.DRAUGR, player.ground + Vector2(x, 0.0))
		foe.max_health = 5000.0
		foe.health = 5000.0
		foe.set_process(false)
		row.append(foe)
	player.aim = player.ground + Vector2(300, 0)
	player._cast(0)
	await _frames(50)
	_expect("the hammer hits one and stops: %s" % [row.map(func(foe: Draugr) -> float: return 5000.0 - foe.health)], row.filter(func(foe: Draugr) -> bool: return foe.health < 5000.0).size() == 1)
	_main.level.levels = false
	player.inventory.grant_socket()
	_expect("nor when a socket opens", bracer.socket_count == 2 and plain.call())
	Inventory.plain_start = true
	await _close()


## In a bare run what he sends from afar flies at one enemy, and nothing shoots through.
func _check_lock_on() -> void:
	var auto := Settings.auto_fire
	for skill: StringName in [&"mjolnir", &"storm", &"jotunn", &"nifl", &"surtr", &"hrim"]:
		await _open("", skill)
		var level := _main.level
		var player := _main.player
		Settings.auto_fire = false
		Bare.deathless = true
		level.levels = false
		for enemy: Draugr in level.enemies.duplicate():
			enemy.ground = Vector2(-9999, -9999)
		var home := player.ground
		var foes: Array[Draugr] = []
		var places: Dictionary[Draugr, Vector2] = {}
		for off: Vector2 in [Vector2(80, 0), Vector2(160, 0), Vector2(0, 170)]:
			var foe := level.spawn(Level.DRAUGR, home + off)
			foe.max_health = 5000.0
			foe.health = 5000.0
			foes.append(foe)
			places[foe] = home + off
		var pin := func() -> void:
			for foe: Draugr in foes:
				if is_instance_valid(foe):
					foe.set_process(false)
					foe.ground = places[foe]
		process_frame.connect(pin)
		pin.call()
		var lost := func() -> Array:
			var gone := foes.map(func(foe: Draugr) -> bool: return foe.health < 5000.0)
			for foe: Draugr in foes:
				foe.health = 5000.0
			return gone
		# He points past the far one, well beside it.
		var past := home + Vector2(240, 50)
		player.aim = past
		await _frames(3)
		if [&"jotunn", &"nifl", &"surtr"].has(skill):
			_expect("%s lands where he points, and marks no one" % skill, player.locked() == null and player.lock_target(player.skills[0]) == null)
		elif skill == &"hrim":
			player.spear.thrust(0)
			_expect("a thrust goes where he points", is_equal_approx(player.aim.x, past.x))
			lost.call()
			await _frames(40)
			var mark := player.locked()
			player.spear.throw(0)
			await _frames(30)
			_expect("the thrown spear flies at the marked one", mark == foes[1] and lost.call()[1])
		else:
			var mark := player.locked()
			player._cast(0)
			await _frames(40)
			var hit: Array = lost.call()
			var only: Array = [false, true, false] if skill == &"mjolnir" else [true, true, true]
			_expect("%s flies at the one nearest his pointer, past the one before it: %s" % [skill, hit], mark == foes[1] and hit == only)
			_expect("the mark is under it", (player.get_node(^"LockMark") as LockMark).visible)
		if skill == &"mjolnir":
			# The one it flies at runs aside: it follows.
			player.aim = past
			player._cast(0)
			places[foes[1]] = home + Vector2(150, 110)
			await _frames(40)
			_expect("the hammer follows one that moves", lost.call() == [false, true, false])
			# It falls while the hammer is on its way: the next one near is struck.
			player.aim = past
			player._cast(0)
			await _frames(4)
			places[foes[1]] = Vector2(-9999, -9999)
			level.enemies.erase(foes[1])
			await _frames(50)
			_expect("and finds another when its own is gone", lost.call().has(true))
			level.enemies.append(foes[1])
			places[foes[1]] = home + Vector2(160, 0)
			# Three at once: one for each.
			player.skills[0].projectiles = 3
			player.aim = past
			await _frames(2)
			player._cast(0)
			await _frames(60)
			_expect("three hammers strike three enemies", lost.call() == [true, true, true])
			player.skills[0].projectiles = 1
			# And a leap still goes on.
			player.skills[0].chains = 1
			player.aim = past
			player._cast(0)
			await _frames(60)
			_expect("a leap goes on to one more", lost.call().count(true) == 2)
			# Side weapons fly at theirs too, however many stand before it.
			player._refresh()
			player.inventory.growth.taken.assign([Growth.SIDE_BASE + Growth.SIDE.find(&"hrim")])
			player.inventory.changed.emit()
			player.side_cooldowns[0] = 99.0
			await _frames(2)
			player._cast_side(0, foes[2])
			await _frames(40)
			_expect("so does a side weapon", lost.call() == [false, false, true])
			# Nobody there: it flies where he points.
			for foe: Draugr in foes:
				places[foe] = Vector2(-9999, -9999)
			await _frames(2)
			player.aim = past
			player._cast(0)
			_expect("with no one there it flies where he points", player.locked() == null and is_equal_approx(player.aim.x, past.x))
			var shoots := func(mods: Array[StatMod]) -> bool: return mods.any(func(mod: StatMod) -> bool: return mod.stat == &"pierces")
			_expect("nothing that shoots through is found", not RuneLibrary.pool().any(func(rune: Rune) -> bool: return shoots.call(rune.mods) or rune.id == &"lance")
				and not Artifacts.here().any(func(one: Array) -> bool: return shoots.call(Artifacts.gives(one[0]))) and not Bare.SKILLS.any(func(row: Array) -> bool: return row[0] == &"lance")
				and not Growth.new().side_offers().has(Growth.SIDE_BASE + Growth.SIDE.find(&"lance")))
			_expect("what leaps is", RuneLibrary.pool().any(func(rune: Rune) -> bool: return rune.id == &"leap") and Artifacts.can_be_found(&"claw") and Artifacts.can_be_found(&"gleipnir"))
		process_frame.disconnect(pin)
		Bare.deathless = false
		await _close()
	Settings.auto_fire = auto


## The ring that shows how far his own hand strikes: for each weapon, just inside it he strikes and just outside he does not.
func _check_range_ring() -> void:
	var auto := Settings.auto_fire
	for skill: Array in Bare.SKILLS:
		await _open("", skill[0])
		var player := _main.player
		var ring := player.get_node(^"RangeRing") as RangeRing
		Settings.auto_fire = false
		await _frames(30)
		var hidden := not ring.visible
		for enemy: Draugr in _main.level.enemies.duplicate():
			enemy.ground = Vector2(-9999, -9999)
		Settings.auto_fire = true
		await _frames(30)
		var foe := _main.level.spawn(Level.DRAUGR, player.ground)
		var mark := func(at: float) -> bool:
			foe.ground = player.ground + Vector2(at + foe.radius, 0)
			return foe.ground.distance_to(player.ground) - foe.radius <= RangeRing.reach_of(player)
		var struck := player.auto_mark(foe, RangeRing.reach_of(player))
		_expect("%s: a ring at %d, only with auto attack on" % [skill[0], roundi(ring.reach)], hidden and ring.visible and struck == foe and is_equal_approx(ring.reach, RangeRing.reach_of(player))
			and mark.call(ring.reach - 2.0) and not mark.call(ring.reach + 2.0))
		if skill[0] == Spear.RUNE:
			player.spear.throw(0)
			await _frames(2)
			_expect("none while the spear is out", RangeRing.reach_of(player) == 0.0)
		await _close()
	Settings.auto_fire = auto


## Hrimnir's Spear in a bare run: three thrusts, a spin from holding the key, and a throw he calls back.
func _check_hrim() -> void:
	await _open("", &"hrim")
	var level := _main.level
	var player := _main.player
	var spear := player.spear
	var auto := Settings.auto_fire
	Settings.auto_fire = false
	level.levels = false
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	# The way with the most room from where he stands. Everything below is laid out along it.
	var way := Vector2.RIGHT
	var room := 0.0
	for i: int in 16:
		var line := Vector2.from_angle(TAU * i / 16.0)
		var clear := 0.0
		while clear < 460.0 and not level.map.is_blocked(player.ground + line * clear):
			clear += 10.0
		if clear > room:
			room = clear
			way = line
	var turn := way.angle()
	Bare.deathless = true
	var stand := func(offset: Vector2) -> Draugr:
		var foe := level.spawn(Level.DRAUGR, player.ground + offset.rotated(turn))
		foe.ground = player.ground + offset.rotated(turn)
		foe.set_process(false)
		foe.max_health = 5000.0
		foe.health = 5000.0
		return foe
	var home := player.ground
	# Each stays where it was put, awake or not.
	var places: Dictionary[Draugr, Vector2] = {}
	var pin := func() -> void:
		for foe: Draugr in places:
			if is_instance_valid(foe):
				foe.set_process(false)
				foe.ground = places[foe]
	process_frame.connect(pin)
	var near: Draugr = stand.call(Vector2(70, 0))
	var far: Draugr = stand.call(Vector2(125, 0))
	var side: Draugr = stand.call(Vector2(0, 100))
	var distant: Draugr = stand.call(Vector2(260, 0))
	var all: Array[Draugr] = [near, far, side, distant]
	for foe: Draugr in all:
		places[foe] = foe.ground
	var lost := func() -> Array:
		var gone := all.map(func(foe: Draugr) -> float: return snappedf(5000.0 - foe.health, 0.1))
		for foe: Draugr in all:
			foe.health = 5000.0
		player.ground = home
		player._velocity = Vector2.ZERO
		return gone
	var tap := func(action: StringName) -> void:
		Input.action_press(action)
		await process_frame
		await process_frame
		Input.action_release(action)
		await process_frame
	player.aim = home + Vector2(300, 0).rotated(turn)
	var hits: Array = []
	for i: int in 4:
		await tap.call(&"skill_1")
		player.aim = home + Vector2(300, 0).rotated(turn)
		hits.append(lost.call())
		await _frames(50 if i == 2 else 24)
	_expect("two quick thrusts and a heavy one, each through all in its way, and then again: %s" % [hits],
		hits == [[25.0, 25.0, 0.0, 0.0], [25.0, 25.0, 0.0, 0.0], [30.0, 30.0, 0.0, 0.0], [25.0, 25.0, 0.0, 0.0]])
	await _frames(70)
	await tap.call(&"skill_1")
	await _frames(70)
	_expect("the three begin anew when he waits", spear.combo == 0)
	lost.call()
	# A press while the last thrust still holds him is not lost.
	await tap.call(&"skill_1")
	lost.call()
	await _frames(10)
	await tap.call(&"skill_1")
	var early: Array = lost.call()
	await _frames(20)
	_expect("a press a little early is kept", early[0] == 0.0 and lost.call()[0] == 25.0)
	await _frames(80)
	# Held: one thrust, the wind-up, and at the release a spin around him.
	Input.action_press(&"skill_1")
	await _frames(40)
	lost.call()
	var slow := spear.drag()
	await _frames(35)
	var waits: Array = lost.call()
	Input.action_release(&"skill_1")
	await _frames(3)
	var spun: Array = lost.call()
	_expect("held, it winds up, and let go it spins around him: %s" % [spun], slow == Spear.DRAG and waits == [0.0, 0.0, 0.0, 0.0] and spun == [50.0, 50.0, 50.0, 0.0])
	await _frames(60)
	Input.action_press(&"skill_1")
	await _frames(40)
	lost.call()
	Input.action_release(&"skill_1")
	await _frames(5)
	_expect("let go too early, nothing comes of it", lost.call() == [0.0, 0.0, 0.0, 0.0] and spear.charge == 0.0)
	await _frames(40)
	# Thrown through all of them, it stays there and he is without it. Called, it hits them again.
	await tap.call(&"skill_2")
	await _frames(40)
	var out: Array = lost.call()
	var gone := spear.is_out() and spear.thrown[0].is_stuck() and not spear.visible
	await tap.call(&"skill_1")
	await _frames(40)
	var back: Array = lost.call()
	_expect("thrown, it goes through all and stays: %s, and called back it hits them again: %s" % [out, back],
		gone and out == [25.0, 25.0, 0.0, 25.0] and back == out and not spear.is_out())
	await _frames(20)
	await tap.call(&"skill_2")
	await _frames(roundi(60.0 * (ThrownSpear.STAYS + 1.5)))
	_expect("it comes by itself if he forgets it", not spear.is_out())
	lost.call()
	# Straight out of a dodge the thrust reaches further.
	places[distant] = home + Vector2(190, 0).rotated(turn)
	pin.call()
	spear._lunge_left = 0.2
	spear.thrust(0)
	var lunged: Array = lost.call()
	await _frames(40)
	spear.combo = 0
	spear.thrust(0)
	_expect("out of a dodge it reaches further", lunged[3] == 25.0 and lost.call()[3] == 0.0)
	await _frames(40)
	# What was made for throws is worth something here too.
	var spec := player.skills[0]
	spec.chains = 1
	spec.returns = true
	places[distant] = home + Vector2(145, 0).rotated(turn)
	places[side] = home + Vector2(145, 90).rotated(turn)
	spear.combo = 0
	pin.call()
	spear.thrust(0)
	await _frames(20)
	var more: Array = lost.call()
	_expect("a leap goes on to another, and a return strikes twice: %s" % [more], more == [50.0, 50.0, 25.0, 50.0])
	_expect("and their words say so", RuneLibrary.find(&"splinter").description.ends_with("Your spear: more points.") and Artifacts.says(&"claw").ends_with("Your spear: thrusts leap."))
	# With auto attack on, his own hand thrusts only at what it reaches.
	player._refresh()
	Settings.auto_fire = true
	for foe: Draugr in all:
		places[foe] = home + Vector2(300, 0).rotated(turn)
	await _frames(40)
	var idle: Array = lost.call()
	places[near] = home + Vector2(90, 0).rotated(turn)
	await _frames(30)
	_expect("his own hand thrusts at what is in reach", idle == [0.0, 0.0, 0.0, 0.0] and lost.call()[0] >= 25.0)
	Settings.auto_fire = false
	# A new stage while it is out: he has it in his hand there.
	await _frames(60)
	await tap.call(&"skill_2")
	process_frame.disconnect(pin)
	_main._start_bare_stage(2)
	await _frames(3)
	_expect("he has it again on the next stage", not spear.is_out() and spear.visible)
	Settings.auto_fire = auto
	Bare.deathless = false
	await _close()
	# For the others nothing is changed.
	await _open("", &"mjolnir")
	_expect("no spear for one with a hammer", not _main.player.spear.visible)
	_main.player.inventory.growth.taken.assign([Growth.SIDE_BASE + Growth.SIDE.find(&"hrim")])
	_main.player.inventory.changed.emit()
	var thrown: SkillSpec = _main.player.side_skills[0]
	_expect("as a side weapon it is thrown, as before: %.2f each %.2f s" % [thrown.hit_damage(), thrown.cooldown], is_equal_approx(thrown.hit_damage(), 50.0 * Growth.side_power(1)) and is_equal_approx(thrown.cooldown, 1.05))
	await _close()


## Health is hard to come by: wounds go with him from stage to stage, and little closes them.
func _check_scarce_health() -> void:
	await _open("", &"mjolnir")
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	# Through the portal he takes his wounds with him. A new run begins whole.
	player.health = 11.0
	_main._travel()
	await process_frame
	_expect("he brings his wounds to the next stage: %.1f" % player.health, level.depth == 2 and player.health == 11.0)
	_main._start_bare()
	await process_frame
	_expect("and a new run begins whole", level.depth == 1 and player.health == player.max_health())
	# How often a stage has a spring, whole and nearly dead.
	var often := func(stage: int, share: float) -> float:
		return range(4000).filter(func(map_seed: int) -> bool: return Bare.finds_spring(stage, share, map_seed * 7919 + 13)).size() / 40.0
	var odds: Array = [often.call(1, 0.05), often.call(3, 0.05), often.call(4, 1.0), often.call(9, 0.5), often.call(4, 0.05)]
	_expect("springs come from phase 2 on, one stage in three, a little oftener to the nearly dead: %s" % [odds],
		odds[0] == 0.0 and odds[1] == 0.0 and absf(odds[2] - 33.0) < 3.0 and absf(odds[3] - 33.0) < 3.0 and absf(odds[4] - 45.0) < 3.0)
	var chance := Bare.spring_chance
	var shrines := Bare.shrine_chance
	Bare.shrine_chance = 0.0
	Bare.spring_chance = 100.0
	_main._start_bare_stage(4)
	var sure := [level.springs.size(), level.map.plan.of_kind(RoomPlan.Kind.SIDE).size()]
	Bare.spring_chance = 0.0
	_main._start_bare_stage(4)
	_expect("a stage has a room for the spring only when there is one", sure == [1, 2] and level.springs.is_empty() and level.map.plan.of_kind(RoomPlan.Kind.SIDE).size() == 1)
	Bare.spring_chance = chance
	Bare.shrine_chance = shrines
	# Nothing that heals for nothing is ever offered.
	var dice := RandomNumberGenerator.new()
	var found := {}
	for i: int in 2000:
		found[Artifacts.roll(dice)] = true
	var lives := [&"regen", &"life_on_kill", &"life_on_hit"]
	_expect("no artifact that adds life is found, and the two new ones are", found.keys().all(func(id: StringName) -> bool:
		return not Artifacts.gives(id).any(func(mod: StatMod) -> bool: return lives.has(mod.stat) or mod.stat == &"max_health" and mod.value > 0.0)) and found.has(&"kettle") and found.has(&"herbs"))
	_expect("nor a rune that does", RuneLibrary.pool().all(func(rune: Rune) -> bool: return not rune.mods.any(func(mod: StatMod) -> bool: return lives.has(mod.stat))))
	var offered := {}
	for i: int in 400:
		var growth := Growth.new()
		growth.hunt = i
		for rise: int in growth.offer():
			offered[Growth.kind(rise)] = true
	_expect("nor a level's gift", not offered.has(Growth.BLOOD) and offered.has(Growth.HIDE) and offered.size() >= Growth.RISES.size() - 1)
	player.health = 10.0
	bag.growth.waiting = 1
	_main._rise(Growth.HIDE)
	_expect("more max health does not fill itself: %s" % Growth.says(Growth.HIDE), player.max_health() == 33.0 and player.health == 10.0 and Growth.says(Growth.HIDE) == "+3 max health")
	# The herbs make a spring worth half as much again.
	var plain := Wellspring.gives(player)
	bag.take_artifact(&"herbs")
	_expect("a spring gives three tenths, and with the herbs half as much again: %.2f, %.2f" % [plain, Wellspring.gives(player)], is_equal_approx(plain, 33.0 * 0.3) and is_equal_approx(Wellspring.gives(player), 33.0 * 0.45))
	# Fifty kills, one health, for good.
	bag.take_artifact(&"kettle")
	var kill := func(count: int) -> void:
		for i: int in count:
			var foe := level.spawn(Level.DRAUGR, player.ground + Vector2(600, 0))
			level.on_enemy_died(foe)
			foe.queue_free()
	level.levels = false
	kill.call(49)
	var before := [player.max_health(), player.health]
	kill.call(1)
	_expect("the fiftieth kill gives 1 max health and heals 1", before == [33.0, 10.0] and player.max_health() == 34.0 and player.health == 11.0)
	kill.call(30)
	_main._travel()
	kill.call(20)
	_expect("it lasts, and the count goes on over the stages", player.max_health() == 35.0 and player.health == 12.0)
	_main._start_bare()
	_expect("until the run ends", player.max_health() == 30.0 and bag.artifacts.grown == 0)
	await _close()


## What makes the rooms easy to find a way through: a mark in each, a light before each, and an arrow to the boss.
func _check_bare_rooms() -> void:
	var level := _main.level
	var player := _main.player
	var plan := level.map.plan
	var kinds := level.landmarks.map(func(mark: Landmark) -> int: return mark.kind)
	kinds.sort()
	var twice := range(1, kinds.size()).any(func(i: int) -> bool: return kinds[i] == kinds[i - 1])
	var sides := plan.of_kind(RoomPlan.Kind.SIDE).size()
	_expect("%d rooms: a monument in %d of them, no two the same" % [plan.rooms.size(), kinds.size()], kinds.size() == Bare.monuments and kinds.size() < plan.of_kind(RoomPlan.Kind.FIGHT).size() and not twice
		and level.landmarks.all(func(mark: Landmark) -> bool: return level.map.room_at(DungeonMap.to_cell(mark.ground)).kind == RoomPlan.Kind.FIGHT))
	_expect("every side room holds something, with a light before it, and the gate is lit", sides == 1 + int(level.has_shrine) and level.springs.is_empty() and level.chests_here == sides and level.doorlights.size() == sides + 1
		and level.doorlights.all(func(light: Doorlight) -> bool: return light.is_lit() and level.map.is_floor(DungeonMap.to_cell(light.ground))))
	await process_frame
	await _check_finding_the_way()
	var deep: Deep = _main.get_children().filter(func(node: Node) -> bool: return node is Deep)[0]
	_expect("eyes lie in the dark beside the rooms, none on a floor: %d pairs" % deep.pairs.size(), deep.pairs.size() > 10
		and deep.pairs.all(func(pair: Array) -> bool: return not level.map.is_floor(DungeonMap.to_cell(pair[0]))))
	# It lies on the map: a place in it goes over the screen as the floor does.
	_expect("the background goes with the map, under all of it", deep.follow_viewport_enabled and deep._sheet.get_rect().encloses(root.canvas_transform.affine_inverse() * root.get_visible_rect()) and deep._sheet.position.posmod(Deep.BLOCK) == Vector2.ZERO)
	_expect("a boss's health stands in his bar: %s" % Hud.health_words(1119.2, 1568.0), Hud.health_words(1119.2, 1568.0) == "1,120 / 1,568" and Hud.health_words(-3.0, 450.0) == "0 / 450" and Hud.health_words(1234567.0, 1234567.0) == "1,234,567 / 1,234,567")
	_expect("they open, blink and go", Deep.lids(1.5) == 1.0 and Deep.lids(3.0) == 0.0 and Deep.lids(12.0) == 0.0)
	var spring := Wellspring.create(level, player.ground + Vector2(30, 0))
	level.add_effect(spring)
	await process_frame
	await process_frame
	_expect("a spring waits for one who is hurt", not spring.spent)
	player.health = 20.0
	await process_frame
	await process_frame
	_expect("and gives back health, once", spring.spent and is_equal_approx(player.health, 20.0 + player.max_health() * 0.3))
	spring.queue_free()
	player.health = player.max_health()


## He knows the rooms next to those he has been in, and no more. The boss is his to find.
func _check_finding_the_way() -> void:
	var level := _main.level
	var player := _main.player
	var plan := level.map.plan
	var arrows := func() -> Array: return _main.hud.pointers().filter(func(one: Dictionary) -> bool: return one["boss"])
	var drawn := func(room: RoomPlan.Room) -> float: return plan.rooms.map(func(one: RoomPlan.Room) -> float:
		return level.map.cells_of(one).map(func(cell: Vector2i) -> float: return _main.minimap._image.get_pixelv(cell).a).max())[plan.rooms.find(room)]
	var next := plan.beside(plan.rooms[0])
	_expect("at the start he knows the rooms next door and no others: %d of %d" % [level.known.size(), plan.rooms.size()], level.been == [plan.rooms[0]] and level.known.size() == 1 + next.size() and level.known.size() < plan.rooms.size())
	_expect("so does the map: those faint, the rest dark", plan.rooms.all(func(one: RoomPlan.Room) -> bool:
		return drawn.call(one) == 0.0 if not level.known.has(one) else drawn.call(one) > Minimap.KNOWN + 0.05 if one == plan.rooms[0] else is_equal_approx(snappedf(drawn.call(one), 0.01), Minimap.KNOWN)))
	_expect("no arrow gives the boss away", arrows.call().is_empty() and not level.knows(level.map.boss_at()))
	var before_him: RoomPlan.Room = plan.beside(plan.of_kind(RoomPlan.Kind.BOSS)[0])[0]
	var from := player.ground
	var locked := level.locks
	level.locks = false
	player.ground = level.map.constrain(DungeonMap.to_ground(Vector2(before_him.middle())), Player.RADIUS)
	await process_frame
	await process_frame
	_expect("one room from him it does", level.knows(level.map.boss_at()) and level.boss != null and _main.hud.pointers().size() >= arrows.call().size()
		and (arrows.call().size() == 1 or _main.hud.get_viewport_rect().has_point(level.get_global_transform_with_canvas() * Iso.to_screen(level.boss.ground))))
	player.ground = from
	level.locks = locked
	for enemy: Draugr in level.awake.duplicate():
		enemy.queue_free()
		level.enemies.erase(enemy)
		level.awake.erase(enemy)
	await process_frame


## A shrine's chest costs blood and never the last of it. Further in, the dead come in waves. No clock runs.
func _check_shrine_and_waves() -> void:
	var chance := Bare.shrine_chance
	Bare.shrine_chance = 100.0
	await _open("", &"mjolnir")
	_main.ceremonies = true
	var level := _main.level
	var player := _main.player
	Settings.auto_fire = false
	level.levels = false
	_expect("no clock runs on a floor of rooms", not level.is_timed() and Bare.minutes == 0.0)
	Bare.minutes = 5.0
	_expect("but one can be set", level.is_timed() and level.stage_time() == 300.0)
	Bare.minutes = 0.0
	var shrine := level.shrine
	_expect("a shrine stands in a side room of its own", shrine != null and level.map.room_at(DungeonMap.to_cell(shrine.ground)).kind == RoomPlan.Kind.SIDE and level.doorlights.any(func(light: Doorlight) -> bool: return light.holds_what == &"blood"))
	player.health = player.max_health() * 0.2
	player.ground = shrine.ground + Vector2(30, 0)
	await _frames(20)
	_expect("she does not take the last of his health", not shrine.opened and player.health == player.max_health() * 0.2)
	player.ground = shrine.ground + Vector2(120, 0)
	await _frames(5)
	player.health = player.max_health()
	player.ground = shrine.ground + Vector2(30, 0)
	await _until_shown(_main.hoard_view)
	_expect("from one who has it she takes a fifth, and offers three artifacts: %.1f" % player.health, shrine.opened and is_equal_approx(player.health, player.max_health() * 0.8) and _main.hoard_view._prizes.size() == 3)
	await _close()
	Bare.shrine_chance = chance
	await _open("", &"mjolnir")
	level = _main.level
	player = _main.player
	Bare.deathless = true
	level.levels = false
	level.locks = true
	var fights := level.map.plan.of_kind(RoomPlan.Kind.FIGHT)
	_expect("the rooms next to the start are one fight, those further in have more to come", fights.all(func(room: RoomPlan.Room) -> bool: return level._ambushes_in(room).is_empty() == (room.far < 2)))
	_expect("on the first stage every door next to the start leads to an easy room", fights.all(func(room: RoomPlan.Room) -> bool:
		return room.far > 1 or level.foes_in(room).all(func(foe: Draugr) -> bool: return foe.elite_at < 0)))
	var deep: RoomPlan.Room = fights.filter(func(room: RoomPlan.Room) -> bool: return room.far >= 2)[0]
	var waves := level._ambushes_in(deep).size()
	player.ground = level.map.constrain(DungeonMap.to_ground(Vector2(deep.middle())), Player.RADIUS)
	await _frames(20)
	_expect("they do not rise while the first are many", level.shut_room == deep and level._ambushes_in(deep).size() == waves and level.graves == 0)
	# One of them may part in two as he falls.
	for i: int in 200:
		for foe: Draugr in level.foes_in(deep).slice(Level.WAVE_AT):
			foe.take_hit({&"physical": 1e6}, Vector2.ZERO)
		await process_frame
		if level.graves > 0:
			break
	_expect("but when few are left, and the room stays shut", level.shut_room == deep and level._ambushes_in(deep).size() == waves - 1 and level.graves > 0)
	Settings.auto_fire = true
	Bare.deathless = false
	await _close()


## Each stage of a run opens with a scene that names its phase and stage while the game stands still. A key skips it.
func _check_intro() -> void:
	await _open("", &"mjolnir")
	var intro := _main.run_intro
	var key := InputEventKey.new()
	key.keycode = KEY_D
	key.physical_keycode = KEY_D
	key.pressed = true
	_expect("a scripted run begins without its opening scene, and none runs unseen", not intro.visible and not paused and not intro.is_processing())
	# The run that began before it has told of the place too.
	_main.hud._messages.clear()
	_main._start_bare(true)
	_main._input(key)
	_expect("a run opens with its phase and stage, and the game stands still", intro.visible and paused and intro._phase == "PHASE 1" and intro._stage == "STAGE 1" and _main.level.depth == 1)
	await _frames(5)
	_expect("a key held from the menu does not skip it", intro.visible and intro._age < RunIntro.CLOSE_AT)
	var frames := 0
	while intro.visible and frames < 600:
		await process_frame
		frames += 1
	_expect("it is short: %.1f seconds" % (frames / 60.0), frames < 220)
	_expect("then the stage opens from the dark and he drops in", not paused and (_main.get_node("Interface/TravelView") as TravelView)._hole() < 0.1 and _main.player._arrive_left > 0.0)
	_expect("and the place is told of once", _main.hud._messages.filter(func(message: Array) -> bool: return String(message[0]).begins_with("Midgard")).size() == 1)
	_main._start_bare(true)
	await _frames(20)
	_main._input(key)
	frames = 0
	while intro.visible and frames < 600:
		await process_frame
		frames += 1
	_expect("a key skips the rest", frames < 40 and not paused)
	# From stage to stage: the same scene, and he brings his wounds through it.
	_main.player.health = 11.0
	_main._start_bare_stage(2, true, true)
	_expect("the next stage has its own", intro.visible and paused and intro._stage == "STAGE 2" and _main.level.depth == 2)
	await _frames(20)
	_main._input(key)
	while intro.visible:
		await process_frame
	_expect("and he stands on it with the health he had: %.1f" % _main.player.health, not paused and _main.player.health == 11.0 and not _main.hud._card.is_shown())
	_main._start_bare_stage(3, true, true)
	await _frames(20)
	_main._input(key)
	while intro.visible:
		await process_frame
	_expect("what a skipped one had to warn of is said on the stage", _main.hud._card.is_shown() and _main.hud._card._line == Bare.omen(3))
	var late := RunIntro.new()
	root.add_child(late)
	late.open(5, 9)
	_expect("the fifth stage is the second of phase 2", late._phase == "PHASE 2" and late._stage == "STAGE 2")
	late.open(4, 9)
	_expect("the phase is not named twice: %s" % late._line, not late._line.contains("Phase") and late._line != "")
	late.queue_free()
	await _close()


## A room shuts behind him, everyone in it wakes, and it opens when they are slain. No one comes from outside.
func _check_shut_rooms() -> void:
	seed(11)
	await _open("", &"mjolnir")
	var level := _main.level
	var player := _main.player
	Bare.deathless = true
	Settings.auto_fire = false
	level.locks = true
	level.levels = Bare.level_ups
	var stood := level.enemies.size()
	await _frames(400)
	_expect("no swarm: nobody comes while he stands at the start: %d" % level.enemies.size(), level.enemies.size() == stood and level.awake.is_empty() and level.swarm.groups == 0 and level.shut_room == null)
	var tight: Array = level.map.plan.rooms.filter(func(one: RoomPlan.Room) -> bool: return one.kind == RoomPlan.Kind.FIGHT)
	var sides := level.map.plan.of_kind(RoomPlan.Kind.SIDE)
	_expect("every room of the way has its dead: %s" % [tight.map(func(one: RoomPlan.Room) -> int: return level.foes_in(one).size())], tight.all(func(one: RoomPlan.Room) -> bool: return level.foes_in(one).size() >= 4))
	_expect("a side room has none, and no ambush", not sides.is_empty() and sides.all(func(one: RoomPlan.Room) -> bool: return level.foes_in(one).is_empty() and level._ambushes_in(one).is_empty()))
	_expect("and all of the dead stand in one", level.enemies.all(func(one: Draugr) -> bool: return one == level.boss or level.map.room_at(DungeonMap.to_cell(one.ground)) != null))
	var room: RoomPlan.Room = tight[0]
	var doors := level.map.doors_of(room)
	# Whoever walks to the boss or to him goes around what stands on the floor, from wherever he begins.
	var stuck := 0
	for stage_map: int in 6:
		var other := DungeonMap.new(300 + stage_map, true)
		for one: RoomPlan.Room in other.plan.rooms:
			if one.kind != RoomPlan.Kind.BOSS:
				other.props.append(DungeonMap.to_ground(one.far_corner() if one.kind != RoomPlan.Kind.SIDE else Vector2(one.middle())))
		var field := other.distance_field(DungeonMap.to_cell(other.boss_at()))
		for prop: Vector2 in other.props:
			for i: int in 8:
				var at := other.constrain(prop + Vector2.from_angle(TAU * i / 8.0) * 75.0, Player.RADIUS)
				var from := at
				for frame: int in 90:
					at = other.constrain(at + other.follow(field, at) * 4.0, Player.RADIUS)
				stuck += int(at.distance_to(from) < 180.0)
	_expect("nobody is held up by what stands on the floor: %d" % stuck, stuck == 0)
	_expect("it has doors: %d cells" % doors.size(), doors.size() >= RoomPlan.WAY * DungeonMap.BLOCK)
	player.ground = DungeonMap.to_ground(Vector2(doors[2]))
	await _frames(40)
	_expect("on its threshold it is open, and they sleep", level.shut_room == null and level.awake.is_empty())
	level.ambushes.assign([DungeonMap.to_ground(Vector2(room.middle()))])
	player.ground = level.map.constrain(DungeonMap.to_ground(Vector2(room.middle())) + Vector2(260, 0), Player.RADIUS)
	await _frames(3)
	_expect("inside, it shuts behind him: %d bars" % level.seals.size(), level.shut_room == room and level.seals.size() == doors.size())
	await _frames(150)
	_expect("and all of them wake: %d of %d" % [level.awake.size(), level.foes_in(room).size()], level.foes_in(room).all(func(one: Draugr) -> bool: return level.awake.has(one)))
	await _screenshot("room_shut")
	# Along every door, outwards: he stays in, and so do they.
	var out := 0
	for door: Vector2i in doors:
		var way := Vector2.ZERO
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			if level.map.is_floor(door + side) and room.has_block((door + side) / DungeonMap.BLOCK):
				way = -Vector2(side)
		player.ground = DungeonMap.to_ground(Vector2(door) - way)
		for turn: float in [-0.7, 0.0, 0.7]:
			player._step(DungeonMap.to_ground(way).rotated(turn) * 4.0)
			out += int(level.map.room_at(DungeonMap.to_cell(player.ground)) != room)
	_expect("no way out of it, straight or aslant: %d" % out, out == 0)
	var edge := DungeonMap.to_ground(Vector2(doors[0]))
	_expect("one of the dead cannot leave it either, but can come in", level.kept_in(DungeonMap.to_ground(Vector2(room.middle())), edge) != edge and level.kept_in(edge, DungeonMap.to_ground(Vector2(room.middle()))) != edge)
	player.ground = level.map.constrain(DungeonMap.to_ground(Vector2(room.middle())) + Vector2(260, 0), Player.RADIUS)
	await _frames(2)
	var shards := func() -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is ExpShard and not node.is_queued_for_deletion()).size()
	var waves := 0
	var fell := 0
	for i: int in 900:
		for foe: Draugr in level.foes_in(room):
			fell += 1
			foe.take_hit({&"physical": 1e6}, Vector2.ZERO)
		await process_frame
		waves += int(level.graves > 0)
		if level.shut_room == null:
			break
	_expect("slain, all of them and those who rose after, it opens: %d" % fell, level.shut_room == null and level.seals.is_empty() and level.cleared_rooms.has(room) and level.foes_in(room).is_empty() and level.ambushes.is_empty())
	await _frames(120)
	var growth := player.inventory.growth
	_expect("what they left comes to him, and brings a level: level %d, %d of %d, %d left, %s" % [growth.level(), growth.xp, Growth.need(growth.level()), shards.call(), level.levels], shards.call() == 0 and growth.level() >= 2)
	player.ground = edge
	await _frames(5)
	var side_at := DungeonMap.to_ground(Vector2((sides[0] as RoomPlan.Room).middle() + Vector2i(2, 2)))
	player.ground = side_at
	await _frames(10)
	_expect("a side room never shuts", level.shut_room == null and level.map.room_at(DungeonMap.to_cell(player.ground)) == sides[0])
	player.ground = DungeonMap.to_ground(Vector2(room.middle()) + Vector2(2, 2))
	level.spawn(Level.DRAUGR, player.ground + Vector2(100, 0))
	await _frames(10)
	_expect("it does not shut again", level.shut_room == null)
	_main._start_bare_stage(2)
	_expect("the next stage begins open", level.shut_room == null and level.cleared_rooms.is_empty())
	Settings.auto_fire = true
	Bare.deathless = false
	await _close()


## The dev menu: what is turned there holds at once, is kept, and goes back.
func _check_dev() -> void:
	Bare.path = "user://playtest_dev_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(Bare.path)
	await _open("", &"mjolnir")
	var menu: DevMenu = _main.dev_menu
	var player := _main.player
	var level := _main.level
	var key := InputEventKey.new()
	key.physical_keycode = KEY_P
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	_expect("P opens it over the stopped fight", menu.visible and paused)
	_expect("nothing is changed at first", not Bare.is_tuned())
	# Everything on the pages is explained, and asking changes nothing.
	var silent: Array = Bare.NUMBERS.filter(func(row: Array) -> bool: return DevWords.number(row).length() < 40 or DevWords.number_now(_main, row[0]) == "")
	silent.append_array(Bare.KINDS.filter(func(row: Array) -> bool: return DevWords.KINDS.get(row[0], "") == "" or DevWords.enemy(_main, row[0]) == "" or DevWords.enemy_short(_main, row[0]) == ""))
	_expect("every number and every enemy is explained: %s" % [silent], silent.is_empty())
	var asked_before := [player.skills[0].hit_damage(), player.max_health(), player.inventory.artifacts.held.size(), level.depth, level.enemies.size()]
	for one: Array in Artifacts.ALL:
		DevWords.artifact(_main, one[0], false)
		DevWords.with_artifact(_main, one[0])
	for rune: Rune in RuneLibrary.all():
		if not rune.is_skill() and rune.supports(player.inventory.bracer.main_rune()):
			DevWords.rune(_main, rune.id, 1)
	player.inventory.changed.emit()
	_expect("asking changes nothing", asked_before == [player.skills[0].hit_damage(), player.max_health(), player.inventory.artifacts.held.size(), level.depth, level.enemies.size()])
	var common: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.kind == &"draugr" and one.elite_name == "")[0]
	_expect("what it says of an enemy is what that enemy has, and of the boss", DevWords.enemy_short(_main, &"draugr").begins_with("%d health, %d damage" % [common.max_health, common.damage])
		and DevWords.enemy_short(_main, &"jarl").begins_with("%d health, %d damage" % [level.boss.max_health, level.boss.damage]))
	var quick := DevWords.skill_with(_main, &"haste", 1)
	_expect("a rune that makes him faster does so at this pace too", is_equal_approx(quick.cooldown, player.skills[0].cooldown / 1.25) and quick.hit_damage() < player.skills[0].hit_damage())
	# Q and E go around the pages, each with a list, pictures and words for every row.
	var seen: Array[int] = []
	for i: int in DevMenu.TITLES.size():
		seen.append(menu._tab)
		var mute: Array = menu._list.get_child(0).get_children().filter(func(row: Node) -> bool:
			if menu._about.has(row):
				menu._about[row as Control].call()
			else:
				menu.choose_foe(row.get_meta(&"kind"))
			return menu._lit != row or menu._title.text == "" or menu._does.text == "" or menu._now.text == "" or menu._picture.get_child_count() == 0)
		_expect("every row of %s has a picture and words: %s" % [DevMenu.TITLES[menu._tab], mute], mute.is_empty() and menu._list.get_child(0).get_child_count() > 4)
		await _press(&"skill_4")
		await process_frame
	_expect("E goes through all the pages and around: %s" % [seen], seen == ([0, 1, 2, 3, 4, 5, 6] as Array[int]) and menu._tab == 0)
	await _press(&"skill_3")
	await process_frame
	_expect("Q goes the other way, and a click on a tab opens it", menu._tab == DevMenu.Page.TOOLS)
	await _click(menu.tabs.button(DevMenu.Page.RUNES))
	await process_frame
	_expect("the game's own words are away meanwhile", menu._tab == DevMenu.Page.RUNES and not _main.hud.visible and not _main.minimap.visible)
	# A place, then the rune that goes in it. Pointing at one tells about it before it is chosen.
	var places := func() -> Array: return menu._page.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.is_visible_in_tree() and one.has_node(^"Line/Words") and not menu._list.is_ancestor_of(one) and not menu._own.is_ancestor_of(one))
	await _click(places.call()[1])
	await process_frame
	await process_frame
	var tile := menu._list.get_child(0).get_child(3) as Button
	var over := InputEventMouseMotion.new()
	over.position = tile.get_global_rect().get_center()
	over.global_position = over.position
	root.push_input(over)
	# Without a window there is no mouse to point with.
	if DisplayServer.get_name() == "headless":
		tile.mouse_entered.emit()
	await process_frame
	_expect("passing over it is not yet pointing at it", menu._lit != tile)
	await _frames(20)
	var named := (tile.get_node(^"Line/Words").get_child(0) as Label).text
	_expect("pointing at a rune tells about it before it is chosen: %s" % named, menu._place == 1 and menu._list.get_child(0).get_child_count() > 15 and menu._title.text == named and menu._now.text.contains("Without") and Bare.supports[0] == &"")
	await _screenshot("dev_runes")
	await _click(tile)
	await process_frame
	await process_frame
	_expect("pressing it takes it", RuneLibrary.find(Bare.supports[0]).title == named and player.inventory.bracer.supports().size() == 1 and (places.call()[1].get_node(^"Line/Words").get_child(0) as Label).text == named)
	menu.choose_rune(1, &"")
	# A number is turned in its field, and one still being typed holds when the page is left.
	menu.show_tab(DevMenu.Page.PLAYER)
	await process_frame
	await process_frame
	var typed := menu._list.find_children("*", "SpinBox", true, false)[0] as SpinBox
	await _click(typed.get_line_edit())
	typed.get_line_edit().text = "140"
	await _press(&"skill_4")
	await process_frame
	_expect("a number being typed holds when he leaves", is_equal_approx(Bare.health, 140.0) and menu._tab == DevMenu.Page.ENEMIES)
	menu.turn(&"health", 30.0)
	await _check_dev_parts(menu)
	# Every number of the table can be turned and is what it was turned to.
	var stuck: Array = Bare.NUMBERS.filter(func(row: Array) -> bool:
		var goal: float = row[3] + row[5] * 2.0
		Bare.set_number(row[0], goal)
		var took := is_equal_approx(float(Bare.number(row[0])), goal)
		Bare.set_number(row[0], float(Bare.shipped(row[0])))
		return not took)
	_expect("each number turns: %s" % [stuck], stuck.is_empty() and Bare.changed().is_empty())
	var foe: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.kind == &"draugr" and one.elite_name == "")[0]
	var was := [foe.max_health, foe.damage, level.boss.max_health, level.boss.damage, player.skills[0].hit_damage(), player.skills[0].cooldown]
	player.health = player.max_health() * 0.5
	foe.health = foe.max_health * 0.5
	menu.turn_kind(foe.kind, 0, 26.0)
	menu.turn_kind(foe.kind, 1, 11.0)
	menu.turn_kind(level.boss.kind, 0, 2000.0)
	menu.turn(&"health", 300.0)
	_expect("the dead who stand there follow, as hurt as they were, and the boss", foe.max_health == 26.0 and is_equal_approx(foe.health, 13.0) and foe.damage == 11.0 and level.boss.max_health == 2000.0 and level.boss.damage == was[3])
	_expect("so does he: %d of %d" % [player.health, player.max_health()], is_equal_approx(player.max_health(), 300.0) and is_equal_approx(player.health, 150.0) and is_equal_approx(player.skills[0].hit_damage(), was[4]))
	# A new one is as strong as those who were turned.
	seed(4)
	var late := level.spawn(Level.DRAUGR, foe.ground)
	_expect("whoever comes later is as strong", late.max_health == 26.0 and late.damage == 11.0)
	Bare.supports[0] = &"splinter"
	Bare.levels[0] = 5
	Bare.levels[1] = 3
	menu._dress()
	_expect("a support rune and levels change his skill", player.skills[0].projectiles == 3 and player.inventory.bracer.supports().size() == 1 and player.inventory.bracer.supports()[0].level == 3 and player.inventory.bracer.main_rune().level == 5 and player.inventory.bracer.mods.is_empty())
	for page: int in [DevMenu.Page.PLAYER, DevMenu.Page.STAGES, DevMenu.Page.TOOLS]:
		menu.show_tab(page)
		await _frames(3)
		await _screenshot("dev_%s" % DevMenu.TITLES[page].to_lower())
	Bare.deathless = true
	player.take_damage(1000.0)
	_expect("he can be kept from harm", is_equal_approx(player.health, 150.0))
	Bare.deathless = false
	var told := Bare.told(_main.bare)
	_expect("it says what was changed", told.contains("support = splinter, level 3") and told.contains("health = 300.0 (was 30.0)") and not told.contains("run_speed"))
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	_expect("P goes back to the fight", not menu.visible and not paused)
	var text := FileAccess.get_file_as_string(Bare.path)
	_expect("the file has every number, rune and enemy, a line each, those not turned as remarks", text.contains("\nhealth=300.0\n") and text.contains("\n;run_speed=235.0\n") and text.contains("supports=[\"splinter\", ") and text.contains("\n;archer={\"health\": 9.0, \"damage\": 9.0, \"speed\": 190.0, \"first_stage\": 2}\n"))
	# As if the game was started again.
	Bare.reset()
	_expect("a reset is the shipped game", not Bare.is_tuned())
	Bare._loaded = false
	Bare.load_once()
	_expect("all of it is kept", is_equal_approx(Bare.health, 300.0) and Bare.numbers_of(&"draugr") == Vector3(26.0, 11.0, 185.0) and Bare.supports[0] == &"splinter" and Bare.levels[0] == 5)
	menu.go_to_stage(3)
	await process_frame
	_expect("it goes to a stage, with the build", level.depth == 3 and not paused and player.skills[0].projectiles == 3)
	_main.bare = &"jotunn"
	_main._start_bare()
	await process_frame
	_expect("a support that does not fit the skill is left out", player.skills[0].rune.id == &"jotunn" and player.inventory.bracer.supports().is_empty())
	menu.open()
	menu.reset()
	menu.close()
	_expect("reset, he and the dead are as shipped", not Bare.is_tuned() and is_equal_approx(player.max_health(), 30.0) and player.skills[0].rune.id == &"jotunn")
	# One kind alone, and artifacts.
	menu.open()
	_main._start_bare_stage(2)
	paused = true
	var archer: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one is Archer and one.elite_name == "")[0]
	var plain: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.kind == &"draugr" and one.elite_name == "")[0]
	var elite: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.elite_name != "")[0]
	var one_was := [archer.max_health, archer.damage, archer._speed, plain.max_health, elite.max_health, level.boss.max_health, level.boss._speed]
	menu.turn_kind(&"archer", 0, 30.0)
	menu.turn_kind(&"archer", 1, 0.0)
	menu.turn_kind(&"archer", 2, 95.0)
	menu.turn_kind(Bare.ELITES[elite.elite_at], 0, 200.0)
	menu.turn_kind(level.boss.kind, 0, 500.0)
	_expect("one kind is turned and no other: archers, elites, this boss", archer.max_health == 30.0 and archer.damage == 0.0 and is_equal_approx(archer._speed, one_was[2] * 0.5)
		and plain.max_health == one_was[3] and elite.max_health == 200.0 and level.boss.max_health == 500.0 and level.boss._speed == one_was[6])
	menu.turn_kind(&"archer", 1, 9.0)
	_expect("a blow turned to nothing comes back", is_equal_approx(archer.damage, one_was[1]))
	var fresh := level.spawn(Level.ARCHER, archer.ground)
	var fresh_boss := level.spawn(Level.BOSSES[level.boss_kind], archer.ground)
	_expect("who comes later is the same, a boss's pace too", is_equal_approx(fresh.max_health, archer.max_health) and is_equal_approx(fresh.damage, archer.damage) and is_equal_approx(fresh_boss._speed, level.boss._speed) and is_equal_approx(fresh_boss.max_health, level.boss.max_health))
	menu._foe = &"draugr"
	menu._scrolled.clear()
	menu.show_tab(DevMenu.Page.ENEMIES)
	await _frames(4)
	await _screenshot("dev_enemies_first")
	await _click(menu._list.get_child(0).get_child(1) as Button)
	await _frames(2)
	_expect("a click on an enemy brings its numbers", menu._foe == &"archer" and menu._title.text == "Archer" and menu._own.get_child_count() == 4 and is_equal_approx((menu._own.find_children("*", "SpinBox", true, false)[0] as SpinBox).value, 30.0))
	await _screenshot("dev_enemies")
	menu._back.pressed.emit()
	await _frames(2)
	_expect("one enemy goes back to what it ships as, and no other", archer.max_health == 9.0 and not menu._back.visible and not Bare.kinds.has(&"archer") and level.boss.max_health == 500.0 and (menu._own.find_children("*", "SpinBox", true, false)[0] as SpinBox).value == 9.0)
	menu._own.find_children("*", "SpinBox", true, false)[0].value = 30.0
	_expect("a slider turns it", archer.max_health == 30.0 and menu._back.visible)
	# Every kind has its usual first stage, and one can be let in early or kept out.
	_expect("the first stages are those of a hunt, but leapers and spearmen come at once", Bare._first_stage(&"archer") == Level.ARCHERS_FROM and Bare._first_stage(&"leaper") == 1 and Bare._first_stage(&"spearman") == 1 and Bare._first_stage(&"bloated") == Level.BLOATED_FROM and Bare._first_stage(&"warlock") == Level.WARLOCKS_FROM
		and Bare._first_stage(&"wolf") == Level.WOLVES_FROM and Bare._first_stage(&"chanter") == Level.CHANTERS_FROM and Bare._first_stage(&"shield_bearer") == Level.SHIELDS_FROM and Bare._first_stage(&"hexer") == Level.HEXERS_FROM)
	menu.turn_kind(&"hexer", 3, 1.0)
	menu.turn_kind(&"archer", 3, Bare.NEVER)
	_main._start_bare_stage(2)
	_expect("hexers can come early and archers never", level.enemies.any(func(one: Draugr) -> bool: return one.kind == &"hexer") and not level.enemies.any(func(one: Draugr) -> bool: return one is Archer))
	menu.show_tab(DevMenu.Page.ARTIFACTS)
	await process_frame
	await process_frame
	menu.hold(&"mask", true)
	menu.hold(&"gungnir", true)
	_expect("artifacts are his at once", is_equal_approx(player.max_health(), 15.0) and is_equal_approx(player.health, 15.0) and player.inventory.artifacts.held.size() == 2)
	menu._about[menu._list.get_child(0).get_child(3) as Control].call()
	await _frames(2)
	var fourth := menu._list.get_child(0).get_child(3)
	var fourth_id: StringName = Artifacts.ALL[3][0]
	var its_switch := fourth.get_node(^"Line/Switch") as Button
	var was_held := Bare.artifacts.duplicate()
	var middle := its_switch.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = middle
		click.global_position = middle
		root.push_input(click, true)
	await _frames(2)
	_expect("a click on its switch takes it out of the run, and does not hold it", Bare.switched_off == ([fourth_id] as Array[StringName]) and its_switch.text == "Off" and Bare.artifacts == was_held and menu._does.text.contains("Switched off"))
	await _screenshot("dev_artifacts")
	_expect("a long list scrolls", menu._list.get_v_scroll_bar().max_value > menu._list.size.y * 2.0)
	_expect("all of it is told", Bare.told(_main.bare).contains("artifacts = mask, gungnir") and Bare.told(_main.bare).contains("hexer: first_stage = 1 (was 7)"))
	menu.close()
	Bare.reset()
	Bare._loaded = false
	Bare.load_once()
	_main._start_bare()
	_expect("so is what was switched off", Bare.switched_off == ([fourth_id] as Array[StringName]) and Bare.is_tuned())
	_expect("and kept for the next run", player.inventory.artifacts.held.size() == 2 and Bare.kind_row(&"hexer")[3] == 1 and Bare.kind_row(&"archer")[0] == 30.0)
	menu.hold(&"gungnir", false)
	_expect("one can be put away", player.inventory.artifacts.held == ([&"mask"] as Array[StringName]))
	menu.open()
	menu.show_tab(0)
	menu.reset()
	menu.close()
	_expect("a reset takes them all", Bare.switched_off.is_empty() and not Bare.is_tuned() and player.inventory.artifacts.held.is_empty() and is_equal_approx(player.max_health(), 30.0))
	# Rises, as in a hunt: a level gained offers a choice, and what he takes is his.
	_expect("levels are on as it ships", Bare.level_ups and level.levels)
	_main._start_bare()
	_main.ceremonies = true
	level.shard_luck = 100.0
	var growth := player.inventory.growth
	for kills: int in Growth.need(1):
		var foe_near := level.spawn(Level.DRAUGR, player.ground + Vector2(260, 0))
		foe_near.take_hit({&"physical": 100000.0}, Vector2.ZERO, Vector2.RIGHT)
		for node: Node in level.actors.get_children():
			if node is ExpShard and not node.is_queued_for_deletion():
				(node as ExpShard).take()
	await process_frame
	await process_frame
	_expect("with level ups on, kills bring a level and its choice", growth.level() == 2 and _main.level_view.visible and paused)
	_main.level_view.rise_chosen.emit(_main.level_view.offers()[0])
	_main.level_view.close()
	paused = false
	_expect("what he takes is his", growth.taken.size() == 1)
	Bare.reset()
	_main._start_bare()
	_expect("a new run starts without it", player.inventory.growth.taken.is_empty() and level.levels)
	level.shard_luck = 1.0
	var stood := level.enemies.size()
	var felled := menu.kill(false)
	_expect("it fells all but the boss: %d of %d" % [felled, stood], felled >= stood - 1 and level.boss != null and level.boss.health > 0.0)
	# What is turned is in the file while the menu is still open, and one pulled from the repo holds when it is read.
	menu.open()
	menu.turn(&"run_speed", 300.0)
	menu.choose_rune(0, &"storm")
	await _frames(40)
	var now := FileAccess.get_file_as_string(Bare.path)
	_expect("what nobody turned is only a remark there, so it follows the game", now.contains("\n;health=30.0\n") and now.contains("\n;draugr={\"health\": 13.0") and now.contains("\n;mjolnir={") and not now.contains("\nhealth="))
	_expect("a change is in the file at once, and the skill", now.contains("\nrun_speed=300.0\n") and now.contains("skill=\"storm\""))
	menu.close()
	_expect("and back when it closes", _main.hud.visible)
	_write(Bare.path, now.replace("run_speed=300.0", "run_speed=320").replace(";wolf={\"health\": 9.0", "wolf={\"health\": 22"))
	menu.open()
	menu.close()
	_expect("looking alone does not write over it", FileAccess.get_file_as_string(Bare.path).contains("run_speed=320"))
	Bare.load_now()
	_expect("a file changed elsewhere holds", is_equal_approx(Bare.run_speed, 320.0) and Bare.kind_row(&"wolf")[0] == 22.0 and Bare.skill == &"storm")
	# A merge left unfinished is not written over.
	var torn := "<<<<<<< HEAD\n[numbers]\nhealth=200.0\n=======\nhealth=300.0\n>>>>>>> other\n"
	_write(Bare.path, torn)
	Bare.load_now()
	Bare.health = 500.0
	_expect("a file that cannot be read is left alone", Bare.unreadable and not Bare.save() and FileAccess.get_file_as_string(Bare.path) == torn)
	# What was turned before the file was in the repo comes along, once.
	DirAccess.remove_absolute(Bare.path)
	Bare.old_path = Bare.path + ".before"
	_write(Bare.old_path, "[numbers]\n\nhealth=250.0\n\n[build]\n\nsupports=Array[StringName]([&\"splinter\", &\"\", &\"\", &\"\"])\nlevels=Array[int]([3, 1, 1, 1, 1])\nlevel_ups=false\nartifacts=Array[StringName]([&\"pelt\"])\nkinds=Dictionary[StringName, Array]({\n&\"archer\": [3.0, 1.0, 1.0, 2]\n})\n")
	Bare.load_now()
	_expect("the old file is taken over, its times made plain numbers", is_equal_approx(Bare.health, 250.0) and Bare.supports[0] == &"splinter" and Bare.levels[0] == 3 and Bare.artifacts == ([&"pelt"] as Array[StringName]) and Bare.kind_row(&"archer")[0] == 27.0 and Tuning.count() == 0
		and FileAccess.get_file_as_string(Bare.path).contains("health=250.0") and not FileAccess.file_exists(Bare.old_path))
	DirAccess.remove_absolute(Bare.old_path + ".old")
	Bare.old_path = ""
	# So is one from when the repo had them as times something: harder, slower and with one enemy and one rune turned.
	_write(Bare.path, "[numbers]\nharm=1.0\nfoe_health=1.3\nboss_health=0.5\nwait=1.05\nthrough=1\ncrowd=1.5\n\n[enemies]\nwolf=[2.0, 0.5, 1.0, 1]\nelite=[0.5, 1.0, 1.0, 0]\n\n[runes]\nmjolnir={\"damage\": 44.0, \"cooldown\": 0.45}\n")
	Bare.load_now()
	_expect("an older file of the repo is made plain", Bare.numbers_of(&"draugr") == Vector3(26.0, 12.0, 185.0) and Bare.numbers_of(&"wolf") == Vector3(36.0, 10.0, 315.0) and Bare.kind_row(&"wolf")[3] == 1 and Bare.numbers_of(&"swift").x == 61.0
		and Bare.patches == 6 and Bare.numbers_of(&"jarl") == Vector3(1120.0, 88.0, 125.0) and Bare.spikes == 8.0 and is_equal_approx(RuneLibrary.find(&"mjolnir").cooldown, 1.5) and absf(RuneLibrary.find(&"mjolnir").damage - 146.67) < 0.01 and RuneLibrary.find(&"mjolnir").pierces == 0)
	_write(Bare.path, "[numbers]\nmud=0.5\nspring_heal=0.3\nspring_might=2.0\nspring_time=20.0\n")
	Bare.load_now()
	_expect("so are the mud and the spring", Bare.patches == 3 and Bare.plates == 2 and Bare.spring_share == 30.0)
	# One number of an enemy and of a rune turned: the others of the two are not held on to.
	Bare.reset()
	Bare.set_kind(&"wolf", 0, 22.0)
	Tuning.turn(Tuning.Of.RUNE, &"mjolnir", Tuning.rows(Tuning.Of.RUNE, &"mjolnir")[0], 60.0)
	Bare.save()
	var few := FileAccess.get_file_as_string(Bare.path)
	Bare.load_now()
	_expect("only what was turned is kept, and it is read back", few.contains("\nwolf={\"health\": 22.0}\n") and few.contains("\nmjolnir={\"damage\": 60.0}\n") and Bare.numbers_of(&"wolf") == Vector3(22.0, 10.0, 315.0) and is_equal_approx(RuneLibrary.find(&"mjolnir").damage, 60.0) and Bare.changed().is_empty())
	# A game without the file plays as it ships.
	DirAccess.remove_absolute(Bare.path)
	Bare.load_now()
	_expect("without a file the game is as it ships", not Bare.unreadable and not Bare.is_tuned())
	Bare.reset()
	Bare.skill = &"mjolnir"
	await _close()
	DirAccess.remove_absolute(Bare.path)
	Bare.path = ""


## Every number inside each rune, artifact and rise: it turns, it is told, it is kept, and it is what he fights with.
func _check_dev_parts(menu: DevMenu) -> void:
	var player := _main.player
	var bag := player.inventory
	var off: Array[String] = []
	var mute: Array[String] = []
	var total := 0
	for of: Tuning.Of in [Tuning.Of.RUNE, Tuning.Of.ARTIFACT, Tuning.Of.UPGRADE]:
		for id: StringName in Tuning.ids(of):
			for row: Array in Tuning.rows(of, id):
				total += 1
				var scale := 100.0 if row[2] else 1.0
				if row[6] * scale < row[3] or row[6] * scale > row[4] or DevWords.part(id, row).length() < 40:
					mute.append("%s %s" % [id, row[0]])
				# To the least and then the most it goes: what the game reads must follow.
				for goal: float in [row[3] / scale, row[4] / scale]:
					Tuning.turn(of, id, row, goal)
					var got := NAN
					match of:
						Tuning.Of.RUNE:
							var rune := RuneLibrary.find(id)
							var its := rune.mods.filter(func(mod: StatMod) -> bool: return mod.stat == row[0])
							got = its[0].value if not its.is_empty() else float(rune.get(row[0]))
						Tuning.Of.ARTIFACT:
							got = Artifacts.gives(id).filter(func(mod: StatMod) -> bool: return mod.stat == row[0])[0].value
						Tuning.Of.UPGRADE:
							var rise := DevWords._rise(id)
							got = Growth.gives(rise).value if rise >= 0 else Growth.number(id, row[0])
					if not is_equal_approx(got, goal):
						off.append("%s %s" % [id, row[0]])
				Tuning.turn(of, id, row, row[6])
	_expect("all %d numbers inside runes, artifacts and rises turn: %s" % [total, off], off.is_empty() and total > 200 and Tuning.count() == 0)
	_expect("each is explained and ships within its limits: %s" % [mute], mute.is_empty())
	_expect("nothing turned, the words are the game's own", RuneLibrary.find(&"splinter").description.begins_with("+2 projectiles") and Artifacts.says(&"gungnir") == Artifacts.row(&"gungnir")[2] and Growth.says(0) == "+2% damage")
	var row_of := func(of: Tuning.Of, id: StringName, part: StringName) -> Array: return Tuning.rows(of, id).filter(func(one: Array) -> bool: return one[0] == part)[0]
	var turn := func(of: Tuning.Of, id: StringName, part: StringName, to: float) -> void: menu.turn_part(of, id, row_of.call(of, id, part), to)
	var was: SkillSpec = player.skills[0]
	var plain := [was.hit_damage(), was.projectiles, was.chains, was.radius]
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"damage", 98.0)
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"projectiles", 3.0)
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"chains", 2.0)
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"radius", 32.0)
	var now: SkillSpec = player.skills[0]
	_expect("his main rune follows at once", is_equal_approx(now.hit_damage(), plain[0] * 2.0) and now.projectiles == plain[1] + 2 and now.chains == plain[2] + 2 and is_equal_approx(now.radius, plain[3] * 2.0))
	menu.choose_rune(1, &"splinter")
	turn.call(Tuning.Of.RUNE, &"splinter", &"projectiles", 5.0)
	turn.call(Tuning.Of.RUNE, &"splinter", &"damage", -0.25)
	_expect("so does a support, and its words: %s" % RuneLibrary.find(&"splinter").description, player.skills[0].projectiles == 8 and is_equal_approx(player.skills[0].hit_damage(), plain[0] * 2.0 * 0.75) and RuneLibrary.find(&"splinter").description == "Throws 5 more. 25% less damage.")
	menu.hold(&"mask", true)
	turn.call(Tuning.Of.ARTIFACT, &"mask", &"max_health", 70.0)
	_expect("so does an artifact: %s" % Artifacts.says(&"mask"), is_equal_approx(player.max_health(), Bare.health + 70.0) and Artifacts.says(&"mask").contains("+70 max health"))
	bag.growth.taken.assign([1, 1 + Growth.TIER_STEP * 3])
	turn.call(Tuning.Of.UPGRADE, &"hide", &"max_health", 10.0)
	turn.call(Tuning.Of.UPGRADE, &"rarity", &"times_3", 5.0)
	_expect("so does what he took at a level, and how much a legendary one is", is_equal_approx(player.max_health(), Bare.health + 70.0 + 10.0 + 50.0) and bag.growth.words(1 + Growth.TIER_STEP * 3) == "+50 max health")
	turn.call(Tuning.Of.UPGRADE, &"levels", &"first", 5.0)
	turn.call(Tuning.Of.UPGRADE, &"levels", &"step", 1.0)
	turn.call(Tuning.Of.UPGRADE, &"side", &"share", 1.0)
	turn.call(Tuning.Of.UPGRADE, &"shards", &"pays", 4.0)
	bag.growth.taken.assign([Growth.SIDE_BASE + 1])
	menu._dress()
	_expect("and levels, experience and side weapons", Growth.need(3) == 7 and Growth.pays(Growth.KILL) == 4 and Growth.pays(Growth.BOSS) == 10 and is_equal_approx(bag.side_specs()[0].hit_damage(), 59.0))
	turn.call(Tuning.Of.RUNE, &"claim", &"cull", 0.5)
	var held_back: float = player.skills[0].hit_damage()
	turn.call(Tuning.Of.RUNE, &"splinter", &"damage", 8.0)
	var stopped: float = player.skills[0].hit_damage()
	menu.turn(&"support_gain", 20.0)
	_expect("the most that supports add can be lifted", stopped > held_back and is_equal_approx(player.skills[0].hit_damage(), plain[0] * 2.0 * 9.0) and is_equal_approx(stopped, plain[0] * 2.0 * 1.6))
	# In the menu itself: the panel has a slider for each, and turning one is turning the number.
	menu._scrolled.clear()
	for page: int in [DevMenu.Page.RUNES, DevMenu.Page.ARTIFACTS, DevMenu.Page.UPGRADES]:
		menu.show_tab(page)
		await _frames(3)
		if page == DevMenu.Page.RUNES:
			menu._place = 0
			menu._fill()
			await _frames(3)
			_expect("the panel has every number of the rune and its level", menu._own.get_child_count() == Tuning.rows(Tuning.Of.RUNE, &"mjolnir").size() + 1 and menu._back.visible)
			await _screenshot("dev_runes_main")
			var fields := menu._own.find_children("*", "SpinBox", true, false)
			(fields[1] as SpinBox).value = 30.0
			_expect("a slider turns it", is_equal_approx(RuneLibrary.find(&"mjolnir").damage, 30.0))
			menu._back.pressed.emit()
			await _frames(2)
			_expect("one rune goes back to what it ships as, and no other", is_equal_approx(RuneLibrary.find(&"mjolnir").damage, 49.0) and not menu._back.visible and Tuning.is_turned(Tuning.Of.RUNE, &"splinter") and is_equal_approx((menu._own.find_children("*", "SpinBox", true, false)[1] as SpinBox).value, 49.0))
			menu._place = 1
			menu._fill()
			await _frames(3)
			await _screenshot("dev_runes_support")
		elif page == DevMenu.Page.UPGRADES:
			for at: int in [3, 5]:
				await _click(menu._list.get_child(0).get_child(at) as Button)
				await _frames(3)
				await _screenshot("dev_upgrades_%d" % at)
			_expect("a click on an upgrade brings its numbers", menu._title.text == "Might" and menu._own.get_child_count() == 1)
	var told := Bare.told(_main.bare)
	_expect("it is told as the menu shows it", told.contains("rune splinter: projectiles = 5 (was 2)") and told.contains("artifact mask: max_health = 70 (was -15)") and told.contains("upgrade side: share = 100% (was 25%)"))
	_expect("it is written", Bare.save())
	var turned := Tuning.changes()
	Bare.reset()
	_expect("a reset takes all of it back", Tuning.count() == 0 and is_equal_approx(RuneLibrary.find(&"claim").mods[0].value, 0.08))
	Bare.load_now()
	_expect("and read again it is the same", Tuning.changes() == turned and turned.size() == 10)
	Bare.on = false
	_expect("the full game has none of it", RuneLibrary.find(&"splinter").mods[0].value == 2.0 and Growth.need(1) == Growth.FIRST)
	Bare.on = true
	# A file from before it had these.
	var file := FileAccess.get_file_as_string(Bare.path)
	_write(Bare.path, file.left(file.find("[runes]")))
	Bare.load_now()
	_expect("an older file still holds", Tuning.count() == 0 and is_equal_approx(Bare.support_gain, 20.0))
	Bare.reset()
	bag.growth.taken.clear()
	menu._place = 1
	menu.show_tab(DevMenu.Page.ENEMIES)
	await _frames(3)
	menu._dress()


## Plays until the map is finished, the player dies, or time runs out.
func _play_map(still: bool) -> float:
	var level := _main.level
	var depth := level.depth
	var time := 0.0
	# Out of the portal he stands before three doors, on the same map still.
	var wins_at_start: int = _main.player.inventory.records["wins"]
	while level.depth == depth and _main._next_stage == 0 and _main.player.inventory.records["wins"] == wins_at_start and not _main.player.is_dead() and not _main.fall_screen.is_ending() and time < _map_limit():
		if level.portal != null:
			_bodies = maxi(_bodies, level.actors.get_children().filter(func(node: Node) -> bool: return node is Corpse).size())
		if still:
			_fight_from(level.nearest_enemy(_main.player.ground, 900.0), true)
			if time > 1.0 and level.awake.is_empty():
				for i: int in 8:
					level.raise_draugr(_main.player.ground + Vector2.from_angle(TAU * i / 8.0) * 150.0)
		else:
			_steer()
		await process_frame
		time += STEP
		_watch_stall(time)
		# How long the way on takes once the boss is down: the walk to the portal, its wait and its pull.
		if level.portal != null and _fell_at < 0.0:
			_fell_at = time
			_fell_gap = level.portal.ground.distance_to(_main.player.ground)
		if level.portal != null and level.portal.is_taking() and _taken_at < 0.0:
			_taken_at = time
		await _capture_moments(time)
	if _fell_at >= 0.0 and _part.begins_with("climb"):
		print("way on %d: the portal took him %.1fs after the boss fell (it stood %.0f away), the doors came %.1fs after" % [depth, _taken_at - _fell_at, _fell_gap, time - _fell_at])
	_fell_at = -1.0
	_taken_at = -1.0
	if time >= _map_limit():
		var bag := _main.player.inventory
		print("stuck at %s, goal %s, %d free slots, enemy in sight: %s" % [DungeonMap.to_grid(_main.player.ground), _field_goal,
			bag.slots.count(null), level.nearest_enemy(_main.player.ground, 420.0)])
		# What he was walking to and how far it still was, so a stuck hunt can be told from a slow one.
		var stuck_goal := "the boss's place"
		var stuck_gap := level.map.boss_at().distance_to(_main.player.ground)
		for stuck_node: Node in level.actors.get_children():
			var stuck_at := Vector2.INF
			var stuck_name := ""
			if stuck_node is Drop and (stuck_node as Drop)._wanted():
				stuck_at = (stuck_node as Drop).ground
				stuck_name = "a drop (%s)" % (stuck_node as Drop).loot.title()
			elif stuck_node is Chest and not (stuck_node as Chest).opened and level.boss != null:
				stuck_at = (stuck_node as Chest).ground
				stuck_name = "a chest"
			if stuck_at.is_finite() and stuck_at.distance_to(_main.player.ground) < stuck_gap:
				stuck_gap = stuck_at.distance_to(_main.player.ground)
				stuck_goal = stuck_name
		print("stuck on the way to %s, %.0f away, on a wall: %s, map seed %d, boss awake: %s, %d enemies left" % [stuck_goal, stuck_gap,
			level.map.is_blocked(_main.player.ground), level.map_seed_used, level.boss != null and level.awake.has(level.boss), level.enemies.size()])
	return time


func _capture_moments(time: float) -> void:
	var level := _main.level
	var moments := {"pack": level.awake.size() > 4, "start": time > 0.5, "boss": level.boss != null and level.awake.has(level.boss) and level.boss.health < level.boss.max_health * 0.6,
		"loot": level.portal != null and level.portal._age > 0.6, "dead": _main.player.is_dead()}
	for moment: String in moments:
		if moments[moment] and not _seen.has(moment):
			_seen[moment] = true
			await _screenshot("%s_%s" % [_part, moment])


## Says so when he has fought the same enemy for a long while without hurting it: that is how the bot gets stuck.
func _watch_stall(time: float) -> void:
	var stalled_foe := _main.level.nearest_enemy(_main.player.ground, 420.0)
	if stalled_foe == null or stalled_foe != _stall_foe or not is_equal_approx(stalled_foe.health, _stall_health):
		_stall_foe = stalled_foe
		_stall_health = stalled_foe.health if stalled_foe != null else 0.0
		_stall_since = time
		return
	if time - _stall_since > 20.0:
		_stall_since = time
		print("stall: map %d, %s at %s, he at %s, gap %.0f, health %.0f of %.0f, awake %s, state %s, ward %.1f, trait %s, his skill %s" % [_main.level.map_seed_used, stalled_foe.spoken_name(), DungeonMap.to_grid(stalled_foe.ground),
			DungeonMap.to_grid(_main.player.ground), stalled_foe.ground.distance_to(_main.player.ground), stalled_foe.health, stalled_foe.max_health, _main.level.awake.has(stalled_foe),
			stalled_foe._state, stalled_foe.ward_left, stalled_foe.elite_trait, _main.player.skills[0].rune.id if not _main.player.skills.is_empty() else &"none"])


## Fights what it sees, then loots, then opens chests, then heads for the boss.
func _steer() -> void:
	var level := _main.level
	var player := _main.player
	var enemy := level.nearest_enemy(player.ground, 420.0)
	# A boss who has charged to the far side of his arena is still the fight.
	if enemy == null and level.sealed and level.boss == null and not level.guards.is_empty():
		enemy = level.guards[0]
	if enemy == null and level.boss != null and level.awake.has(level.boss) and level.boss.ground.distance_to(player.ground) < 900.0:
		enemy = level.boss
	if enemy != null:
		_fight_from(enemy, false)
		return
	Input.action_release(&"skill_1")
	var goal := level.map.boss_at() if level.portal == null else level.portal.ground
	var best := INF
	# A room lets him go when it is cleared: to whoever is left in it, wherever they stand.
	for foe: Draugr in level.foes_in(level.shut_room) if level.shut_room != null else []:
		if foe.ground.distance_to(player.ground) < best:
			best = foe.ground.distance_to(player.ground)
			goal = foe.ground
	for node: Node in level.actors.get_children() if level.shut_room == null else []:
		var at := Vector2.INF
		if node is Drop and (node as Drop)._wanted():
			at = (node as Drop).ground
		elif node is ExpShard:
			at = (node as ExpShard).ground
		elif node is Chest and not (node as Chest).opened and not (node as Chest).wants_blood and level.is_guarded():
			at = (node as Chest).ground
		if at.is_finite() and at.distance_to(player.ground) < best:
			best = at.distance_to(player.ground)
			goal = at
	var cell := DungeonMap.to_cell(goal)
	if cell != _field_goal or level.map.is_blocked(goal):
		_field_goal = cell
		_field = level.map.distance_field(cell)
	var move := level.map.follow(_field, player.ground)
	if DungeonMap.to_cell(player.ground) == cell:
		move = player.ground.direction_to(goal)
		# The portal only takes players who walk into it.
		if level.portal != null and best == INF and player.ground.distance_to(goal) < Portal.REACH and not level.portal._armed:
			move = Vector2.RIGHT
			_field_goal = Vector2i(-1, -1)
	_walk(move)


## Which way the hunt goes on from where he stands: to the boss's place, or the portal once it is there.
## Nothing while the boss is up, since then the fight is the goal.
func _onward() -> Vector2:
	var level := _main.level
	if level.shut_room != null or level.boss != null and level.awake.has(level.boss):
		return Vector2.ZERO
	var cell := DungeonMap.to_cell(level.map.boss_at() if level.portal == null else level.portal.ground)
	if cell != _push_goal or level.map != _push_map:
		_push_goal = cell
		_push_map = level.map
		_push_field = level.map.distance_field(cell)
	return level.map.follow(_push_field, _main.player.ground)


## Circles at a good distance and steps out of telegraphed attacks.
func _fight_from(enemy: Draugr, still: bool) -> void:
	var player := _main.player
	var move := Vector2.ZERO
	# Standing in a warned blow: a player rolls out of it, so the bot does too. Walking alone was too
	# slow for a burst's short fuse, and what the bursts took from him said more of him than of them.
	var warned := false
	if enemy != null:
		player.aim = enemy.ground
		if not still:
			var melee := not player.skills.is_empty() and player.skills[0].rune.shape in [Rune.Shape.SLAM, Rune.Shape.NOVA]
			var away := enemy.ground.direction_to(player.ground)
			var wanted := (70.0 if melee else 230.0) + enemy.radius
			move = away * clampf((wanted - enemy.ground.distance_to(player.ground)) / 40.0, -1.0, 1.0) + away.orthogonal() * 0.7
			# With no one pressing him he walks on to the boss's place and shoots as he goes, as a player
			# pushes on through a swarm that never ends: stepping up to every enemy he saw and circling
			# there, three hunts in six ran out of time without ever waking the boss.
			var onward := _onward()
			# Not with a hammer or a nova: those must step up to what they kill.
			if not melee and onward != Vector2.ZERO and enemy.ground.distance_to(player.ground) > wanted + 40.0:
				move = onward
			for node: Node in _main.level.actors.get_children():
				if node is Telegraph:
					var gap := player.ground - Iso.to_ground((node as Telegraph).position)
					if gap.length() < (node as Telegraph)._radius + 25.0:
						move = gap.normalized() + away.orthogonal() * 0.2
						warned = true
				elif node is Curse:
					# They follow him, so he keeps running the same way, until one lies ahead.
					var to_curse := Iso.to_ground((node as Curse).position) - player.ground
					if to_curse.length() < Curse.RADIUS + 40.0:
						move = away.orthogonal() * (-1.0 if to_curse.dot(away.orthogonal()) > 35.0 else 1.0)
				elif node is Lane:
					# Off to the nearest side.
					var lane := node as Lane
					var from := Iso.to_ground(lane.position)
					var side := player.ground - Geometry2D.get_closest_point_to_segment(player.ground, from, from + lane._to)
					if side.length() < lane._radius + 22.0:
						move = side.normalized() if side.length() > 1.0 else lane._to.orthogonal().normalized()
						warned = true
	_walk(move)
	Input.action_press(&"skill_1")
	var close := _main.level.awake.filter(func(other: Draugr) -> bool: return other.ground.distance_to(player.ground) < 85.0).size()
	if not still and (close >= 4 or warned) and player.dodges >= 1.0 and not Input.is_action_pressed(&"dodge"):
		Input.action_press(&"dodge")
	else:
		Input.action_release(&"dodge")


func _walk(move: Vector2) -> void:
	_axis(&"move_left", &"move_right", move.x)
	_axis(&"move_up", &"move_down", move.y)


func _power() -> int:
	var sum := 0.0
	for spec: SkillSpec in _main.player.skills:
		sum += spec.power()
	return roundi(sum)


## Bracers in the bag.
func _spare() -> Array:
	return _main.player.inventory.slots.filter(func(item: RefCounted) -> bool: return item is Bracer)


func _orbs(kind: Orb.Kind) -> int:
	var orb := _main.player.inventory.find_orb(kind)
	return 0 if orb == null else orb.count


func _axis(negative: StringName, positive: StringName, value: float) -> void:
	Input.action_press(negative, clampf(-value, 0.0, 1.0))
	Input.action_press(positive, clampf(value, 0.0, 1.0))


func _open_title(save_path: String) -> void:
	var title: Title = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	title.save_path = save_path
	root.add_child(title)
	await process_frame
	await process_frame


## Clicks the visible button whose text starts like this.
func _choose(text: String) -> void:
	for button: Node in root.find_children("*", "Button", true, false):
		if (button as Button).is_visible_in_tree() and (button as Button).text.begins_with(text) and not button.get_parent().is_queued_for_deletion():
			await _click(button as Button)
			await process_frame
			return
	_expect("button exists: " + text, false)


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		root.push_input(event)
		await process_frame


## True when the menu on screen has a small line that starts like this.
func _note_shown(text: String) -> bool:
	return root.find_children("*", "Label", true, false).any(func(label: Node) -> bool:
		return (label as Label).is_visible_in_tree() and (label as Label).text.begins_with(text) and not label.get_parent().is_queued_for_deletion())


func _has_button(text: String) -> bool:
	return root.find_children("*", "Button", true, false).any(func(button: Node) -> bool:
		return (button as Button).is_visible_in_tree() and (button as Button).text.begins_with(text) and not button.get_parent().is_queued_for_deletion())


## Waits for the fade, then returns the running game.
func _wait_for_main() -> Main:
	# Long enough for the walk through the gate.
	for i: int in int(TitleGate.ENTER_TIME * 60.0) + 40:
		await process_frame
	var found := root.find_children("*", "Main", false, false)
	return found[0] as Main if found.size() == 1 and root.find_children("*", "Title", false, false).is_empty() else null


## Which moments freeze time, and that nothing leaves it slow.
func _check_hit_stops() -> void:
	await _open()
	_main.start_map(10, 11)
	var level := _main.level
	var player := _main.player
	var near := player.ground + Vector2(60, 0)
	var frozen := func() -> bool: return Engine.time_scale < 1.0
	player.take_damage(player.max_health() * 0.3)
	_expect("a plain hit never freezes time", not frozen.call())
	level.spawn(Level.DRAUGR, near).take_hit({&"physical": 1e6}, Vector2.RIGHT)
	_expect("one plain kill never freezes time", not frozen.call())
	player.place(player.ground)
	player._grace_left = 0.0
	player.take_damage(1.0, true)
	_expect("a heavy hit freezes time", frozen.call())
	level.hit_stop.cancel()
	var elite := level.spawn(Level.DRAUGR, near)
	elite.make_elite(0)
	elite.take_hit({&"physical": 1e6}, Vector2.RIGHT)
	_expect("an elite kill freezes time", frozen.call())
	level.hit_stop.cancel()
	await process_frame
	for i: int in Level.MASS_KILL:
		level.spawn(Level.DRAUGR, near).take_hit({&"physical": 1e6}, Vector2.RIGHT)
	_expect("many kills at once freeze time", frozen.call())
	level.hit_stop.cancel()
	var boss_purse := _main.player.inventory.gold
	_expect("a boss is never slain outright, however weak", not level.boss.cull(1.0, Vector2.RIGHT) and level.boss.health > 0.0)
	level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	_expect("the boss dies in slow motion", frozen.call() and level.hit_stop._slow_left > 0.5)
	_expect("the boss's fall pays the gold a swept map paid, at once: +%d" % (_main.player.inventory.gold - boss_purse),
		_main.player.inventory.gold == boss_purse + Main.SWEEP_GOLD + Main.SWEEP_GOLD_PER_DEPTH * level.depth)
	var tally := _main.hud._clear
	_expect("the first map cleared is nobody's best yet", tally.bests().is_empty() and _main.player.inventory.records["kills"] == level.kills and _main.player.inventory.records["time"] >= 1)
	_expect("and the map is counted up: %s" % [tally.rows()], tally.is_shown() and tally.rows()[0] == ["Kills", level.kills] and tally.rows()[-1][0] == "Gold found")
	var stragglers := level.left()
	_expect("with the boss down, %d are still on the map and it is not swept" % stragglers, stragglers == level.enemies.size() and not level.is_swept and not tally.is_swept())
	var sweep_purse := _main.player.inventory.gold
	for straggler: Draugr in level.enemies.duplicate():
		level.enemies.erase(straggler)
		level.awake.erase(straggler)
		straggler.queue_free()
	level.ambushes.clear()
	# By hand, because waiting here would let the portal take him home.
	level._process(0.01)
	_expect("an empty map is not swept at once, for twins may still rise", not level.is_swept)
	level._process(Level.SWEEP_WAIT)
	_expect("once nothing is left the map is swept; its gold was the boss's, so it pays nothing more", level.is_swept and tally.is_swept() and _main.player.inventory.gold == sweep_purse)
	level._process(1.0)
	_expect("and it is swept only once", level.is_swept and _main.player.inventory.gold == sweep_purse)
	_main.start_map(10, 11)
	_expect("a new map runs at full speed", not frozen.call())
	player._grace_left = 0.0
	_kill(player)
	_expect("the player dies in slow motion", player.is_dead() and frozen.call())
	_main._begin_anew()
	_expect("a restart runs at full speed", not frozen.call())
	await _close()


## A hit must rock the body away from the blow, and it must recover fully.
func _check_hit_reactions() -> void:
	await _open()
	_main.start_map(5, 11)
	var level := _main.level
	for elite: int in [-1, 1]:
		# On the left it faces right, on the right it faces left.
		var side := 1.0 if elite < 0 else -1.0
		var enemy := level.spawn(Level.DRAUGR, _main.player.ground + Vector2(200 * side, 0))
		var asleep := enemy._body.scale.y
		if elite >= 0:
			enemy.make_elite(elite)
			asleep *= float(Draugr.ELITES[elite][2])
		_expect("sleepers are drawn at full size", is_equal_approx(enemy._body.scale.y, asleep))
		level.wake(enemy)
		await process_frame
		await process_frame
		var height := enemy._body.scale.y
		enemy._walk = 0.0
		enemy.take_hit({&"physical": enemy.max_health * 0.3}, Vector2(90 * side, 0))
		await process_frame
		await process_frame
		_expect("a hit squashes the body and tips it away", enemy._body.scale.y < height * 0.95 and enemy._body.rotation * side > 0.05)
		_expect("a hit throws sparks", level.actors.get_children().any(func(node: Node) -> bool: return node is Sparks))
		for i: int in 40:
			await process_frame
		_expect("the body recovers", is_equal_approx(enemy._body.scale.y, height))
		var facing := signf(enemy._body.scale.x)
		enemy.take_hit({&"physical": 1e6}, Vector2(90 * side, 0))
		var corpses := level.actors.get_children().filter(func(node: Node) -> bool: return node is Corpse)
		var body := (corpses.back() as Corpse)._body
		_expect("the corpse keeps its size and facing", is_equal_approx(body.scale.y, height) and signf(body.scale.x) == facing and facing == -side)
		await process_frame
	await _close()


## Every skill leaves its own mark. Marks stay in the area, off the walls, and clean up.
func _check_skill_looks() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	# In a corner, where much of the area is wall.
	var corner := Vector2i.ZERO
	for i: int in DungeonMap.SIZE * DungeonMap.SIZE:
		var cell := Vector2i(i % DungeonMap.SIZE, i / DungeonMap.SIZE)
		if level.map.is_floor(cell) and not level.map.is_floor(cell + Vector2i.LEFT) and not level.map.is_floor(cell + Vector2i.UP):
			corner = cell
			break
	var at := DungeonMap.to_ground(Vector2(corner))
	var before := level.actors.get_child_count()
	GroundCrack.smash(level, at, 140.0, Color.WHITE)
	IceSpike.burst(level, at, 240.0)
	var spikes := 0
	var outside := 0
	for node: Node in level.actors.get_children():
		if node is GroundCrack:
			for point: Vector2 in (node as GroundCrack)._lines:
				outside += int(point.length() > 140.5 or level.map.is_blocked(at + point))
		if node is IceSpike:
			spikes += 1
			var spot := Iso.to_ground((node as IceSpike).position)
			outside += int(spot.distance_to(at) > 240.5 or level.map.is_blocked(spot))
	_expect("spikes also rise in a corner", spikes > 4)
	_expect("marks stay in the area and off the walls", outside == 0)
	for i: int in 180:
		await process_frame
	_expect("marks clean up", level.actors.get_child_count() <= before)

	var bag := _main.player.inventory
	for id: StringName in [&"jotunn", &"nifl", &"mjolnir"]:
		bag.bracer.sockets.fill(null)
		bag.bracer.sockets[0] = RuneLibrary.find(id)
		bag.changed.emit()
		_main.player._cast(0)
	var made := func(type: Variant) -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, type))
	_expect("each skill shows its own mark", made.call(GroundCrack).size() == 1 and made.call(IceSpike).size() > 8 and made.call(Hammer).size() == 1)
	var hammer: Hammer = made.call(Hammer)[0]
	for i: int in 12:
		await process_frame
	var length := hammer.position.distance_to(hammer._trail[0])
	for i: int in 30:
		hammer._process(0.0005)
	_expect("the trail keeps its length during a freeze", length > 60.0 and hammer.position.distance_to(hammer._trail[0]) > length - 12.0)
	await _close()


## Supports that change how a skill hits, against still targets in a row.
func _check_supports() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var way := Vector2.ZERO
	for i: int in 16:
		var ray := Vector2.from_angle(TAU * i / 16.0)
		if way == Vector2.ZERO and level.map.has_line(player.ground, player.ground + ray * 520.0):
			way = ray
	_expect("there is room to throw", way != Vector2.ZERO)
	var plain := await _hits_on_row([&"mjolnir"], way, 130.0)
	_expect("a plain hammer stops at the first", plain[0] > 0.0 and plain[1] == 0.0)
	var fang := await _hits_on_row([&"mjolnir", &"fang"], way, 130.0)
	_expect("fang passes through two", fang.min() > 0.0)
	var recall := await _hits_on_row([&"mjolnir", &"recall"], way, 130.0)
	_expect("recall hits the first twice", recall[0] > plain[0] * 1.2)
	_expect("the hammer is caught", not level.actors.get_children().any(func(node: Node) -> bool: return node is Hammer))
	var both := await _hits_on_row([&"mjolnir", &"fang", &"recall"], way, 130.0)
	_expect("fang and recall hit all three both ways", both.min() > fang.min() * 1.1)
	await _hits_on_row([&"mjolnir", &"fang", &"oath"], way, 130.0)
	_expect("oath heals for each hit", is_equal_approx(player.health, 53.0))
	await _hits_on_row([&"mjolnir", &"fang", &"recall", &"oath"], way, 130.0)
	_expect("but only so much for each use", is_equal_approx(player.health, 50.0 + SkillUse.MAX_HEALING))
	var slam := await _hits_on_row([&"jotunn"], way, 60.0)
	var echo := await _hits_on_row([&"jotunn", &"echo"], way, 60.0)
	_expect("echo hits the ground again", slam[0] > 0.0 and is_equal_approx(echo[0], slam[0] * 0.9 * 1.25))
	# Another skill must not refill what one use can heal.
	await _hits_on_row([&"jotunn", &"echo", &"oath"], way, 1.0, true)
	_expect("each use has its own limit", is_equal_approx(player.health, 50.0 + SkillUse.MAX_HEALING))
	# Leaving the map before the second hit. The same map again, so it would land on the target.
	player._cast(0)
	_main.start_map(1, 11)
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var target := level.spawn(Level.DRAUGR, player.ground)
	target.set_process(false)
	for i: int in 40:
		await process_frame
	_expect("an aftershock does not follow to the next map", target.health == target.max_health)
	# Hel's Claim: a skill that slays what its hit leaves weak enough.
	var claimed := SkillUse.of(SkillSpec.new())
	claimed.spec.cull = 0.15
	target.health = target.max_health * 0.2
	var spared := not claimed.finish(target, Vector2.RIGHT) and is_equal_approx(target.health, target.max_health * 0.2)
	target.health = target.max_health * 0.15
	var kills_then := level.kills
	_expect("a skill with Hel's Claim leaves an enemy over 15% health alone and slays one at 15%, and a skill without it slays no one",
		spared and claimed.finish(target, Vector2.RIGHT) and target.health <= 0.0 and level.kills == kills_then + 1
		and not SkillUse.of(SkillSpec.new()).finish(level.spawn(Level.DRAUGR, player.ground + Vector2(40, 0)), Vector2.RIGHT))
	# Gungnir's Flight: one throw goes through a line of four.
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	player.inventory.bracer.sockets[0] = RuneLibrary.find(&"lance")
	player.inventory.changed.emit()
	await process_frame
	var row: Array[Draugr] = []
	for place: int in 4:
		var stood := level.spawn(Level.DRAUGR, player.ground + Vector2(70 + place * 45, 0))
		stood.set_process(false)
		stood.max_health = 1000.0
		stood.health = 1000.0
		row.append(stood)
	player.aim = player.ground + Vector2(300, 0)
	player._cast(0)
	for i: int in 40:
		await process_frame
	_expect("Gungnir's Flight goes through a line of four with one throw, and stops there: %d hurt" % row.filter(func(enemy: Draugr) -> bool: return enemy.health < enemy.max_health).size(),
		player.skills[0].rune.id == &"lance" and player.skills[0].pierces == 3 and row.all(func(enemy: Draugr) -> bool: return enemy.health < enemy.max_health))
	await _close()


## Uses the first rune once on three still targets, and with `twice` a plain skill after it. Returns the health each lost.
func _hits_on_row(runes: Array[StringName], way: Vector2, gap: float, twice := false) -> Array[float]:
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	bag.bracer.links = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]
	bag.bracer.socket_count = 4
	bag.bracer.sockets.fill(null)
	for i: int in runes.size():
		bag.bracer.sockets[i] = RuneLibrary.find(runes[i])
	bag.changed.emit()
	var row: Array[Draugr] = []
	for i: int in 3:
		var target := level.spawn(Level.DRAUGR, player.ground + way * gap * (i + 1))
		target.max_health = 100000.0
		target.health = target.max_health
		# They stand still and do no harm.
		target._speed = 0.0
		target.knockback_taken = 0.0
		target.damage = 0.0
		row.append(target)
	player.health = 50.0
	player.aim = player.ground + way * gap
	player._cast(0)
	if twice:
		# A plain skill used before the second hit lands.
		await process_frame
		player.skills.append(SkillSpec.build(RuneLibrary.find(&"nifl"), [], []))
		player.cooldowns.append(0.0)
		player._cast(player.skills.size() - 1)
	for i: int in 150:
		await process_frame
	var hits: Array[float] = []
	for target: Draugr in row:
		hits.append(target.max_health - target.health)
		level.enemies.erase(target)
		level.awake.erase(target)
		target.queue_free()
	return hits


## A chest rattles first, then gives its gold and one prize, and both can be taken.
func _check_loot_reveal() -> void:
	await _open()
	# With every socket there, whatever the chest holds can be taken: a rune needs a free socket,
	# and no bracer is found to bring one any more.
	while _main.player.inventory.grant_socket():
		pass
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var drops := func(shown: bool) -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Drop and (node.visible or not shown)).size()
	level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest).map(func(node: Node) -> void: node.free())
	var chest := Chest.create(level, player.ground)
	level.add_effect(chest)
	for i: int in 5:
		await process_frame
	_expect("a touched chest rattles first", chest.opened and drops.call(false) == 0)
	for i: int in 24:
		await process_frame
	# No ceremony here, so he is handed the best of its three, beside its gold.
	_expect("then it gives its gold and one prize: %d" % drops.call(false), drops.call(false) == 2)
	var bag := player.inventory
	var owned := func() -> Array: return [_orbs(Orb.Kind.AWL), _orbs(Orb.Kind.EMBER), _spare().size()]
	var expected: Array = owned.call()
	for node: Node in level.actors.get_children():
		if node is Drop:
			var slot := [Loot.Kind.AWL, Loot.Kind.EMBER, Loot.Kind.BRACER].find((node as Drop).loot.kind)
			if slot >= 0:
				expected[slot] += 1
	player.health = 1.0
	for i: int in 90:
		await process_frame
	_expect("all of it ends up with the player: %s, expected %s" % [owned.call(), expected], drops.call(false) == 0 and owned.call() == expected)
	Drop._streak_ends = 0
	var first := Drop._streak_pitch()
	_expect("quick pickups climb in pitch", first == 1.0 and Drop._streak_pitch() > first)
	await _close()


## Hits and low health redden the edges, the heart beats, and both end with the danger.
func _check_danger() -> void:
	await _open()
	_main.start_map(1, 11)
	for enemy: Draugr in _main.level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var player := _main.player
	var view: DangerView = _main.get_node("Interface/DangerView")
	var red := func() -> float: return (view.material as ShaderMaterial).get_shader_parameter(&"strength")
	var beats := func() -> int: return int(Sound.play_counts.get(&"heartbeat", 0))
	var wait := func(frames: int) -> void:
		for i: int in frames:
			await process_frame
	await wait.call(3)
	_expect("no red at full health", red.call() == 0.0)
	player.take_damage(player.max_health() * 0.2)
	await wait.call(3)
	var life := _main.hud._health
	var left := player.health / player.max_health()
	_expect("a hit reddens the edges", red.call() > 0.4)
	_expect("lost health lingers on the bar", life._chunk > left + 0.15)
	var before: int = beats.call()
	await wait.call(90)
	_expect("both fade again", red.call() == 0.0 and absf(life._chunk - player.health / player.max_health()) < 0.01 and beats.call() == before)
	player.health = player.max_health() * 0.05
	await wait.call(180)
	var heard: int = beats.call() - before
	_expect("the heart beats at low health, never fast enough to flicker: %d in 3 s" % heard, heard >= 4 and heard <= 6)
	paused = true
	before = beats.call()
	await wait.call(90)
	_expect("the heart rests while paused", beats.call() == before)
	paused = false
	for share: float in [1.0, 0.3]:
		await wait.call(60)
		var low_point: float = red.call()
		var high_point := low_point
		var flashes := 0
		for i: int in 240:
			player.health = player.max_health() * share
			player.take_damage(player.max_health() * 0.08)
			await process_frame
			var now: float = red.call()
			if now > low_point + 0.05 and high_point >= 0.0:
				flashes += 1
				high_point = -1.0
				low_point = now
			elif high_point < 0.0 and now < low_point:
				high_point = now
			low_point = maxf(low_point, now) if high_point < 0.0 else minf(low_point, now)
		_expect("a crowd at %d%% health never flashes more than 3 times a second: %d in 4 s" % [share * 100.0, flashes], flashes > 0 and flashes <= 12)
	Settings.screen_effects = 0.0
	await wait.call(2)
	_expect("screen effects can be turned off", red.call() == 0.0)
	Settings.screen_effects = 1.0
	player.heal(1000.0)
	await wait.call(60)
	_expect("healing ends the danger", red.call() == 0.0)
	var bar := TrailBar.new()
	bar.update(100.0, 100.0, 0.016)
	bar.update(100.0, 135.0, 0.016)
	_expect("a bigger maximum is not a hit", bar._trail == bar._share and bar._shake_left == 0.0)
	for i: int in 180:
		bar.update(100.0 - i * 0.1, 135.0, 0.016)
	_expect("the pale part drains during burn", bar._trail - bar._share < 0.06)
	await _close()


## Lightning that strikes the enemy at his aim and jumps on, weaker each time.
func _check_bolt() -> void:
	await _open()
	_main.start_map(2, 11)
	var thunderer := _main.player
	var storm_arm := thunderer.inventory.bracer
	for i: int in storm_arm.sockets.size():
		storm_arm.sockets[i] = null
	storm_arm.links = [Vector2i(0, 1)] as Array[Vector2i]
	storm_arm.sockets[0] = RuneLibrary.find(&"storm")
	thunderer._refresh()
	for foe: Draugr in _main.level.enemies:
		foe.max_health = 9000.0
		foe.health = 9000.0
	var crowd: Array[Draugr] = _main.level.enemies.filter(func(enemy: Draugr) -> bool: return not enemy is Boss).slice(0, 7)
	for i: int in crowd.size():
		crowd[i].ground = _main.level.map.constrain(crowd[0].ground + Vector2(i * 30.0, 0), 14.0)
	thunderer.place(_main.level.map.constrain(crowd[0].ground + Vector2(-150, 0), 14.0))
	var wounds := func() -> Array:
		var lost: Array = _main.level.enemies.map(func(enemy: Draugr) -> int: return roundi(9000.0 - enemy.health)).filter(func(amount: int) -> bool: return amount > 0)
		lost.sort()
		return lost
	thunderer.aim = crowd[0].ground
	thunderer._strike_bolt(SkillUse.of(thunderer.skills[0]))
	var bolt_wounds: Array = wounds.call()
	_expect("a bolt strikes four enemies, each softer than the last: %s" % [bolt_wounds], bolt_wounds.size() == 4 and bolt_wounds[3] > bolt_wounds[2] and bolt_wounds[2] > bolt_wounds[1] and bolt_wounds[1] > bolt_wounds[0])
	_expect("and is seen", _main.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is Bolt))
	for foe: Draugr in _main.level.enemies:
		foe.health = 9000.0
	storm_arm.sockets[1] = RuneLibrary.find(&"leap")
	thunderer._refresh()
	thunderer._strike_bolt(SkillUse.of(thunderer.skills[0]))
	_expect("leap sends it to two more", (wounds.call() as Array).size() == 6)
	thunderer.aim = thunderer.ground + Vector2(0, -2000)
	var unhurt: Array = wounds.call()
	thunderer._strike_bolt(SkillUse.of(thunderer.skills[0]))
	_expect("aimed at nothing, it strikes nobody", wounds.call() == unhurt)
	await _close()


## Winning the last map takes its boss as a trophy, pays for the first, and the win screen says so.
func _check_trophy_won() -> void:
	await _open()
	var trophy_door := MapOffer.new()
	trophy_door.ender = 2
	_main.start_map(Run.LENGTH, 11, trophy_door)
	var trophy_bag: Inventory = _main.player.inventory
	trophy_bag.trophies.fill(0)
	trophy_bag.renown = 0
	_main.level.portal = Portal.create(_main.level, _main.player.ground)
	_main.level.add_effect(_main.level.portal)
	_main.level.portal._taking = 0.1
	_main._travel()
	await process_frame
	var trophy_last: Array = _main.fall_screen.view._rows.back()
	_expect("the win took the boss behind the door as a trophy and paid for it: %s" % [trophy_last.slice(0, 3)],
		_main.player.inventory.trophies == ([0, 0, 1] as Array[int]) and _main.player.inventory.renown >= Inventory.TROPHY_RENOWN and trophy_last[0] == "End bosses slain" and trophy_last[1] == 1
		and String(trophy_last[2]).contains("Garm's first fall"))
	_main.fall_screen.close_ending()
	await _close()


## The quiet door gives back 15% of his health on the way; a door with a danger gives none.
func _check_quiet_road() -> void:
	await _open()
	_main.luck_odds = 0.0
	_main.start_map(2, 7)
	await process_frame
	var road_full: float = _main.player.max_health()
	var road_got: Array[float] = []
	for road_door: int in [0, 1]:
		_main.player.health = road_full * 0.5
		_main._choose_next(3 + road_door)
		_main.map_view._cards[road_door].pressed.emit()
		await process_frame
		# Measured before the gifts: Freyja's Grace heals too, and made this fail one run in a few.
		road_got.append(_main.player.health / road_full - 0.5)
		while _main.blessing_view.visible:
			_main.blessing_view._cards[0].pressed.emit()
			await process_frame
			await process_frame
	_main.luck_odds = Blessings.LUCK_ODDS
	_expect("a quiet road closes his wounds by 15%% and a road with a danger by nothing: %.2f and %.2f" % [road_got[0], road_got[1]],
		absf(road_got[0] - 0.15) < 0.03 and absf(road_got[1]) < 0.03)
	await _close()


## Rarely a fallen hunter's cairn stands on a road that holds neither smith nor shrine: one plain gift, at once.
func _check_cairn() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	_main.smith_odds = 1.0
	_main.shrine_odds = 1.0
	_main.cairn_odds = 1.0
	_main._choose_next(Run.LENGTH)
	var mound_last := 0
	for mound_offer: MapOffer in _main._offers:
		mound_last += int(mound_offer.cairn)
	_main._choose_next(3)
	await process_frame
	var mound_door := -1
	var mound_alone := true
	var mound_meetings := 0
	for mound_at: int in _main._offers.size():
		var mound_offer: MapOffer = _main._offers[mound_at]
		mound_meetings += int(mound_offer.smith) + int(mound_offer.shrine) + int(mound_offer.cairn)
		if mound_offer.cairn:
			mound_door = mound_at
			mound_alone = not mound_offer.smith and not mound_offer.shrine
	var mound_tag: bool = mound_door >= 0 and _main.map_view._cards[mound_door].find_child("CairnTag", true, false) != null
	_expect("with all three about, each door holds one meeting, the cairn its own, never before an end boss, named on its card: %d %d %s %d %s" % [mound_meetings, mound_door, mound_alone, mound_last, mound_tag],
		mound_meetings == 3 and mound_door >= 0 and mound_alone and mound_last == 0 and mound_tag)
	var mound_before: int = _main.player.inventory.blessings.taken.size()
	var mound_heard: int = int(Sound.play_counts.get(&"cairn", 0))
	_main.map_view._cards[maxi(mound_door, 0)].pressed.emit()
	await process_frame
	var mound_offered: int = 0
	while _main.blessing_view.visible:
		mound_offered += 1
		_main.blessing_view._cards[0].pressed.emit()
		await process_frame
		await process_frame
	var mound_got: int = _main.player.inventory.blessings.taken.size() - mound_before - mound_offered
	var mound_told := false
	for mound_line: Array in _main.hud._messages:
		mound_told = mound_told or str(mound_line[0]).begins_with("From a fallen hunter's cairn: ")
	_expect("the cairn has a sound of its own, once: %d" % (int(Sound.play_counts.get(&"cairn", 0)) - mound_heard), int(Sound.play_counts.get(&"cairn", 0)) - mound_heard == 1)
	_expect("the cairn gives one gift on top of the door's own, says which, and the hunt remembers it: %d %s %s" % [mound_got, mound_told, _main.player.inventory.road],
		mound_got == 1 and mound_told and int(_main.player.inventory.road.get(3, 0)) & MapOffer.MET_CAIRN != 0)
	_main.smith_odds = MapOffer.SMITH_ODDS
	_main.shrine_odds = MapOffer.SHRINE_ODDS
	_main.cairn_odds = MapOffer.CAIRN_ODDS
	await _close()


## Where he last fell, his own cairn stands on a door of that stage and gives back the gift it kept, once.
## A map cleared after a close call pays one soul more and says so; a map cleared in good health does not.
func _check_thread() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	var thread_bag: Inventory = _main.player.inventory
	_expect("a new map forgets the last one's close call", is_equal_approx(_main.player.lowest, 1.0))
	var souls_then := thread_bag.souls
	_main._give_reward()
	var plain_souls := thread_bag.souls - souls_then
	_main.hud._messages.clear()
	_main.player.take_damage(_main.player.max_health() * 0.45, false, "a Draugr")
	_main.player._grace_left = 0.0
	_main.player.take_damage(_main.player.max_health() * 0.45, false, "a Draugr")
	_expect("two heavy blows leave him at a tenth of his health, and the map remembers", _main.player.lowest < Player.THREAD and _main.player.lowest > 0.0)
	_main.player.heal(1000.0)
	souls_then = thread_bag.souls
	_main._give_reward()
	var said := ""
	for thread_message: Array in _main.hud._messages:
		if str(thread_message[0]).begins_with("By a thread"):
			said = thread_message[0]
	_expect("cleared after that, even healed, it pays one soul more and says so: %s" % said, thread_bag.souls - souls_then == plain_souls + 1 and said.contains("+ 1 soul"))
	_expect("and the hunt remembers the stage for its end: %s" % FallView.met_text(thread_bag.road), FallView.met_text(thread_bag.road).contains("Won by a thread once"))
	await _close()


## One chest on each map is a hoard, opened with a ceremony that stops the fight and shows what it held.
func _check_hoard() -> void:
	await _open()
	_main.ceremonies = true
	_main.start_map(3, 5)
	await process_frame
	var hoard_level := _main.level
	var hoard_chests := hoard_level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest)
	var hoards := hoard_chests.filter(func(node: Node) -> bool: return (node as Chest).hoard)
	_expect("one chest of the %d on a map is its hoard" % hoard_chests.size(), hoards.size() == 1 and hoard_chests.size() == Level.CHESTS)
	var hoard_chest: Chest = hoards[0]
	hoard_chest.forced_tier = Chest.Tier.KINGLY
	for hoard_foe: Draugr in hoard_level.enemies.duplicate():
		hoard_foe.set_process(false)
	_main.player.ground = hoard_chest.ground + Vector2(20.0, 10.0)
	var hoard_frames := 0
	while not _main.hoard_view.visible and hoard_frames < 120:
		await process_frame
		hoard_frames += 1
	var hoard_view := _main.hoard_view
	_expect("touched, it rattles, then the fight stands still and its ceremony opens: after %d frames" % hoard_frames, hoard_view.visible and paused and hoard_frames > 20)
	_expect("a chest's pick keeps the chest and shows his bracer and his numbers too", not hoard_view.is_boss() and hoard_view.player == _main.player
		and not HoardView.bracer_lines(hoard_view.inventory.bracer).is_empty() and HoardView.stat_lines(hoard_view.player).size() == 7)
	var numbers_now := HoardView.stat_lines(hoard_view.player)
	var with_hide := HoardView.stat_lines_with(hoard_view.player, Loot.of_artifact(&"hide"))
	var with_orb := HoardView.stat_lines_with(hoard_view.player, Loot.of(Loot.Kind.EMBER))
	var with_haste := HoardView.stat_lines_with(hoard_view.player, Loot.of_rune(RuneLibrary.find(&"haste")))
	_expect("his numbers show what the prize under the cursor would make of them, and trying it on leaves him as he was: health %s to %s, attack power %s to %s with a support" % [numbers_now[0][1], with_hide[0][1], numbers_now[1][1], with_haste[1][1]],
		with_hide[0][1] == "%d / %d" % [ceili(_main.player.health), roundi(_main.player.max_health()) + 40] and with_hide[6][1] == "%d" % (_main.player.inventory.artifacts.held.size() + 1)
		and with_orb == numbers_now and with_haste[1][1] != numbers_now[1][1] and HoardView.stat_lines(hoard_view.player) == numbers_now
		and not _main.player.inventory.artifacts.has(&"hide") and _main.player.inventory.find_rune(&"haste") == null)
	_expect("and each changed number is marked up or down: by the most health he can have, by the figure before a percent sign",
		HoardView.way(numbers_now[0][1], with_hide[0][1]) == 1 and HoardView.way("100 / 180", "100 / 160") == -1 and HoardView.way("5%", "20%") == 1
		and HoardView.way("212", "212") == 0 and HoardView.way("3", "2") == -1)
	# Its gold spills at once, beside the choice. These are the prizes.
	var hoard_drops := func() -> Array: return _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Drop and (node as Drop).loot.kind != Loot.Kind.GOLD)
	_expect("a king's hoard offers three prizes, all artifacts, and gives nothing but its gold yet: %d prizes" % hoard_view._prizes.size(),
		hoard_view.tier == Chest.Tier.KINGLY and hoard_drops.call().is_empty() and hoard_view._prizes.size() == 3
			and hoard_view._prizes.all(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.ARTIFACT))
	var hoard_worths: Array = hoard_view._prizes.map(func(prize: Loot) -> int: return HoardView.worth(prize))
	var hoard_sorted := hoard_worths.duplicate()
	hoard_sorted.sort()
	_expect("the reels are set the least first, the best last", hoard_worths == hoard_sorted)
	for hoard_wait: int in 90:
		await process_frame
	_expect("the reels land one at a time, the third not before it has caught light: %d of %d after a second and a half" % [hoard_view.landed(), hoard_view._prizes.size()], hoard_view.landed() == 1 and not hoard_view._lit and not hoard_view.is_choosing())
	var hoard_press := func(action: StringName) -> void:
		for hoard_down: bool in [true, false]:
			var hoard_key := InputEventAction.new()
			hoard_key.action = action
			hoard_key.pressed = hoard_down
			Input.parse_input_event(hoard_key)
			await process_frame
			await process_frame
	await hoard_press.call(&"skill_1")
	_expect("a key lands them all at once, and he is to take one: the best is marked", hoard_view.is_choosing() and hoard_view.landed() == 3 and hoard_view._lit and hoard_view._cursor == 2)
	await hoard_press.call(&"skill_1")
	_expect("no key but his choice closes it", hoard_view.visible and paused)
	await hoard_press.call(&"ui_right")
	_expect("right of the last reel is the first", hoard_view._cursor == 0)
	# The prizes stand side by side as cards, each saying what it is and does, with the way out below them.
	var cards: Array = [hoard_view._card(0), hoard_view._card(1), hoard_view._card(2)]
	await hoard_press.call(&"ui_left")
	var last_card := hoard_view._cursor
	await hoard_press.call(&"ui_down")
	var way_out := hoard_view._cursor
	await hoard_press.call(&"ui_up")
	var back_on := hoard_view._cursor
	await hoard_press.call(&"ui_right")
	_expect("the prizes stand side by side as cards that left and right walk, up and down go to Leave them all and back, and every card names its kind and says what it does: %s" % [[last_card, way_out, back_on, hoard_view._cursor]],
		cards[0].position.y == cards[1].position.y and cards[1].position.x > cards[0].end.x and cards[2].position.x > cards[1].end.x and cards[2].end.y < hoard_view.leave_rect().position.y
		and cards[0].size.y > cards[0].size.x and last_card == 2 and way_out == 3 and back_on == 2 and hoard_view._cursor == 0
		and range(3).all(func(i: int) -> bool: return hoard_view._cards[i].title == hoard_view._prizes[i].title() and hoard_view._cards[i].is_marked() == (i == 0) and hoard_view._cards[i].says_all())
		and hoard_view._prizes.all(func(prize: Loot) -> bool: return HoardView.tag(prize) != "" and HoardView.card_words(prize) != ""))
	var hoard_taken: Loot = hoard_view._prizes[0]
	# The ring of the chest's opening stands still while the choice holds the fight, so count from there.
	var hoard_rings := func() -> int: return _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Burst and (node as Burst).position.distance_to(Iso.to_screen(_main._hoard_at)) < 2.0).size()
	var hoard_rings_before: int = hoard_rings.call()
	await hoard_press.call(&"ui_accept")
	var hoard_out: Array = hoard_drops.call()
	_expect("taking one closes it, the fight goes on, and that prize alone is his, worn at once if it is gear: %s" % hoard_taken.title(),
		not hoard_view.visible and not paused and hoard_out.size() <= 1 and (hoard_out.is_empty() or (hoard_out[0] as Drop).loot == hoard_taken))
	_expect("and the chest gives it up in two rings of light", hoard_rings.call() == hoard_rings_before + 2)
	_main.ceremonies = false
	_main.start_map(3, 5)
	await process_frame
	var hoard_plain: Chest = _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest and (node as Chest).hoard)[0]
	var plain_prizes: Array[Loot] = []
	_main.level.hoard_opened.connect(func(prizes: Array[Loot], _tier: int, _at: Vector2, _golden: bool, _title: String) -> void: plain_prizes.assign(prizes), CONNECT_ONE_SHOT)
	_main.level.open_hoard(hoard_plain.ground, Chest.Tier.RICH)
	await process_frame
	# A rune goes straight into its socket and leaves nothing on the ground. Which prize is best hangs on where the chest stands.
	var on_ground := int(HoardView.best(plain_prizes).kind != Loot.Kind.RUNE)
	_expect("without the ceremony he is handed one prize, and nothing stops: %d of %d on the ground" % [on_ground, plain_prizes.size()],
		not _main.hoard_view.visible and not paused and plain_prizes.size() == Chest.PRIZES[Chest.Tier.RICH] and hoard_drops.call().size() == on_ground)
	var all_chests: Array = _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest)
	var counted_before := [_main.level.chests_here, _main.level.chests_opened]
	var small_chest: Chest = all_chests.filter(func(chest: Chest) -> bool: return not chest.hoard)[0]
	_main.player._grace_left = 100000.0
	_main.player.ground = small_chest.ground
	for frame: int in 4:
		await process_frame
	_expect("the top left says how many chests stand on the map and how many he has opened: %d, then %d of them; '%s'" % [counted_before[0], _main.level.chests_opened, Hud.top_line("Stage 3", 7, _main.level.chests_opened, _main.level.chests_here)],
		counted_before == [all_chests.size(), 0] and all_chests.size() >= 2 and small_chest.opened and _main.level.chests_opened == 1
		and Hud.top_line("Stage 3", 7, 1, 5) == "Stage 3    Kills 7    Chests 1 / 5" and Hud.top_line("Stage 3", 7, 0, 0) == "Stage 3    Kills 7")
	_main.ceremonies = false


## The two gifts that change how a fight goes: the slain burst, and the dodge leaves fire.
func _check_rot_and_trail() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	var rot_level := _main.level
	var rot_player := _main.player
	rot_player.inventory.take_blessing(24)
	rot_player.inventory.take_blessing(25)
	rot_level.raise_draugr(rot_player.ground + Vector2(60.0, 0.0))
	var rot_slain: Draugr = rot_level.awake.back()
	rot_level.raise_draugr(rot_player.ground + Vector2(110.0, 0.0))
	var rot_near: Draugr = rot_level.awake.back()
	rot_slain.set_process(false)
	rot_near.set_process(false)
	rot_near.max_health = 1000.0
	rot_near.health = 1000.0
	var rot_worth := rot_slain.max_health * 0.12
	rot_slain.take_hit({&"physical": 1e6}, Vector2.ZERO)
	for rot_frame: int in 20:
		await process_frame
	_expect("Nidhogg's Rot: one slain beside another bursts on him for 12%% of its health: %.1f of %.1f" % [1000.0 - rot_near.health, rot_worth], absf(1000.0 - rot_near.health - rot_worth) < 0.01)
	_expect("Logi's Trail: his dodge would burn for half of his hardest hit: %.1f" % rot_player.fire_damage(), is_equal_approx(rot_player.fire_damage(), rot_player.skills[0].hit_damage() * 0.5) and rot_player.fire_damage() > 0.0)
	rot_near.health = 1000.0
	var rot_press := InputEventAction.new()
	rot_press.action = &"dodge"
	rot_press.pressed = true
	Input.parse_input_event(rot_press)
	await process_frame
	await process_frame
	_expect("and a dodge lights it", rot_level.actors.get_children().any(func(node: Node) -> bool: return node is FireTrail))
	rot_press = InputEventAction.new()
	rot_press.action = &"dodge"
	rot_press.pressed = false
	Input.parse_input_event(rot_press)
	await process_frame
	rot_player.inventory.blessings.taken.clear()
	rot_player.inventory.bless()
	await _close()


func _check_own_cairn() -> void:
	await _open()
	_main.own_cairns = true
	_main.start_map(2, 7)
	await process_frame
	var kept_bag: Inventory = _main.player.inventory
	kept_bag.grave_stage = 3
	kept_bag.grave_gift = 1
	kept_bag.grave_by = "a Draugr"
	_main._choose_next(4)
	var kept_elsewhere := 0
	for kept_offer: MapOffer in _main._offers:
		kept_elsewhere += int(kept_offer.cairn)
	_main._choose_next(3)
	await process_frame
	var kept_door := -1
	var kept_count := 0
	for kept_at: int in _main._offers.size():
		if _main._offers[kept_at].cairn_gift == 1:
			kept_door = kept_at
			kept_count += 1
	var kept_tag: Label = _main.map_view._cards[maxi(kept_door, 0)].find_child("CairnTag", true, false)
	_expect("his own cairn stands on one door of the stage he fell on, not on another stage, and names what it keeps: %d %d %d %s" % [kept_elsewhere, kept_door, kept_count, kept_tag.text if kept_tag != null else "none"],
		kept_elsewhere == 0 and kept_door >= 0 and kept_count == 1 and kept_tag != null and kept_tag.text.contains(Blessings.title(1)))
	var kept_before: int = kept_bag.blessings.taken.size()
	var kept_picks := 0
	_main.map_view._cards[maxi(kept_door, 0)].pressed.emit()
	await process_frame
	while _main.blessing_view.visible:
		kept_picks += 1
		_main.blessing_view._cards[0].pressed.emit()
		await process_frame
		await process_frame
	var kept_told := false
	for kept_line: Array in _main.hud._messages:
		kept_told = kept_told or str(kept_line[0]) == "Your own cairn, where a Draugr felled you, kept this for you: %s" % Blessings.title(1)
	var kept_got: int = kept_bag.blessings.taken.size() - kept_before - kept_picks
	_expect("it gives back the gift it kept, on top of the door's own, says who felled him, and is then gone: %d %s %d" % [kept_got, kept_told, kept_bag.grave_stage],
		kept_got == 1 and kept_bag.blessings.held(1) >= 1 and kept_told and kept_bag.grave_stage == 0 and kept_bag.grave_gift == -1)
	await _close()


## The stats screen names the oaths this hunt is sworn under, after every older row, and none when none stand.
func _check_stat_oaths() -> void:
	await _open()
	var vow_bag: Inventory = _main.player.inventory
	for vow_old: int in vow_bag.oaths.duplicate():
		vow_bag.swear(vow_old)
	_main.start_map(2, 7)
	await process_frame
	_main.toggle_stats()
	await process_frame
	var vow_plain: int = _main.stats_view._rows.size()
	_main.toggle_stats()
	await process_frame
	vow_bag.swear(Oaths.FURY)
	vow_bag.swear(Oaths.BLOOD)
	_main.toggle_stats()
	await process_frame
	var vow_rows: Array = _main.stats_view._rows
	var vow_said: Array[String] = []
	for vow_at: int in range(vow_plain, vow_rows.size()):
		vow_said.append("%s|%s" % [vow_rows[vow_at].value, vow_rows[vow_at].card_title])
	var vow_inside := true
	for vow_at: int in range(vow_plain, vow_rows.size()):
		vow_inside = vow_inside and vow_rows[vow_at].position.x + vow_rows[vow_at].size.x <= StatsView.LEFT
	_expect("the stats name the sworn oaths after the older rows, left of the columns: %s %s" % [vow_said, vow_inside],
		vow_said == (["Fury|Oath of Fury", "Blood|Oath of Blood"] as Array[String]) and vow_inside)
	_main.toggle_stats()
	await process_frame
	vow_bag.swear(Oaths.FURY)
	vow_bag.swear(Oaths.BLOOD)
	await _close()


## What is rare on the way glints: the smith's and the shrine's tags and the Norns' card, and it moves.
func _check_flourish() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	_main.smith_odds = 1.0
	_main.shrine_odds = 1.0
	_main.luck_odds = 1.0
	_main._choose_next(3)
	await process_frame
	var glint_tags := 0
	var glint_plain := 0
	for glint_card: Button in _main.map_view._cards:
		for glint_name: String in ["SmithTag", "ShrineTag"]:
			var glint_tag: Node = glint_card.find_child(glint_name, true, false)
			glint_tags += int(glint_tag != null and glint_tag.has_node("Glint"))
		glint_plain += int(glint_card.find_child("BossTag", true, false).has_node("Glint"))
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	var glint_cards := 0
	var glint_band: Control = null
	for glint_at: int in _main.blessing_view._cards.size():
		if _main.blessing_view._cards[glint_at].has_node("Glint"):
			glint_cards += 1
			glint_band = _main.blessing_view._cards[glint_at].get_node("Glint")
	var glint_from := glint_band.position.x if glint_band != null else 0.0
	for i: int in 40:
		await process_frame
	var glint_moved := glint_band != null and glint_band.position.x > glint_from + 50.0
	_expect("the smith's tag, the shrine's tag and the Norns' card glint and nothing else does, and the glint crosses the card: %d %d %d %s" % [glint_tags, glint_plain, glint_cards, glint_moved],
		glint_tags == 2 and glint_plain == 0 and glint_cards == 1 and glint_moved)
	while _main.blessing_view.visible:
		_main.blessing_view._cards[0].pressed.emit()
		await process_frame
		await process_frame
	_main.smith_odds = MapOffer.SMITH_ODDS
	_main.shrine_odds = MapOffer.SHRINE_ODDS
	_main.luck_odds = Blessings.LUCK_ODDS
	await _close()


## The hunt remembers on which roads he met the smith and the shrine, for the marks on its track.
func _check_road_marks() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	_main.smith_odds = 1.0
	_main.shrine_odds = 1.0
	for trail_stage: int in [3, 4]:
		_main._choose_next(trail_stage)
		await process_frame
		var trail_door := 0
		for trail_at: int in _main._offers.size():
			var trail_offer: MapOffer = _main._offers[trail_at]
			if (trail_offer.smith and trail_stage == 3) or (trail_offer.shrine and trail_stage == 4):
				trail_door = trail_at
		_main.map_view._cards[trail_door].pressed.emit()
		await process_frame
		while _main.blessing_view.visible:
			_main.blessing_view._cards[0].pressed.emit()
			await process_frame
			await process_frame
	var trail_road: Dictionary[int, int] = _main.player.inventory.road
	_expect("the hunt remembers the smith on the way to stage 3 and the shrine on the way to stage 4: %s" % [trail_road],
		trail_road == ({3: MapOffer.MET_SMITH, 4: MapOffer.MET_SHRINE} as Dictionary[int, int]))
	_main.smith_odds = MapOffer.SMITH_ODDS
	_main.shrine_odds = MapOffer.SHRINE_ODDS
	await _close()


## Rarely a shrine of Hel stands on a road on the way: it drinks a fifth of his health and the boss there yields more souls.
func _check_shrine() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	_main.smith_odds = 1.0
	_main.shrine_odds = 1.0
	_main._choose_next(Run.LENGTH)
	var altar_last := 0
	for altar_offer: MapOffer in _main._offers:
		altar_last += int(altar_offer.shrine)
	_main._choose_next(3)
	await process_frame
	var altar_door := 0
	var altar_count := 0
	var altar_shared := 0
	for altar_at: int in _main._offers.size():
		var altar_offer: MapOffer = _main._offers[altar_at]
		altar_shared += int(altar_offer.shrine and altar_offer.smith)
		if altar_offer.shrine:
			altar_door = altar_at
			altar_count += 1
	var altar_tags := 0
	for altar_card: Button in _main.map_view._cards:
		altar_tags += int(altar_card.find_child("ShrineTag", true, false) != null)
	_expect("a shrine stands on one road of three, never the smith's, never before an end boss, named on its card: %d %d %d %d" % [altar_count, altar_shared, altar_last, altar_tags],
		altar_count == 1 and altar_shared == 0 and altar_last == 0 and altar_tags == 1)
	var altar_pays: int = _main._offers[altar_door].souls() - (MapOffer.EXTRA_SOULS if _main._offers[altar_door].prizes.has(MapOffer.Prize.SOULS) else 0)
	var altar_quiet: bool = _main._offers[altar_door].dangers.is_empty()
	_main.player.health = _main.player.max_health()
	var altar_full: float = _main.player.max_health()
	var altar_heard: int = int(Sound.play_counts.get(&"shrine", 0))
	var altar_hexes: int = int(Sound.play_counts.get(&"hex", 0))
	_main.map_view._cards[altar_door].pressed.emit()
	await process_frame
	var altar_left: float = _main.player.health / altar_full
	while _main.blessing_view.visible:
		_main.blessing_view._cards[0].pressed.emit()
		await process_frame
		await process_frame
	var altar_told := false
	for altar_line: Array in _main.hud._messages:
		altar_told = altar_told or str(altar_line[0]).begins_with("Hel's shrine drank 20 health")
	_expect("the shrine has a sound of its own, once, and no longer the hexer's: %d %d" % [int(Sound.play_counts.get(&"shrine", 0)) - altar_heard, int(Sound.play_counts.get(&"hex", 0)) - altar_hexes],
		int(Sound.play_counts.get(&"shrine", 0)) - altar_heard == 1 and int(Sound.play_counts.get(&"hex", 0)) == altar_hexes)
	_expect("the shrine drinks a fifth of his health at the door, says so, and its boss yields 2 more souls: %.2f %s %d (quiet %s)" % [altar_left, altar_told, altar_pays, altar_quiet],
		absf(altar_left - 0.8) < 0.01 and altar_told and altar_pays == MapOffer.SHRINE_SOULS)
	_main.smith_odds = MapOffer.SMITH_ODDS
	_main.shrine_odds = MapOffer.SHRINE_ODDS
	await _close()


## The Norns, the quiet road and the smith each have a sound of their own, and the road says what it gave.
func _check_road_sounds() -> void:
	await _open()
	_main.start_map(2, 7)
	# A sound just played by the check before is not played again at once.
	for chime_wait: int in 45:
		await process_frame
	var chime_before: Array[int] = []
	for chime_name: StringName in [&"rest", &"norns", &"anvil"]:
		chime_before.append(int(Sound.play_counts.get(chime_name, 0)))
	_main.luck_odds = 1.0
	_main.smith_odds = 1.0
	_main._fate.seed = 5
	_main.player.health = _main.player.max_health() * 0.5
	_main._choose_next(3)
	# The quiet door, whoever waits behind it.
	for chime_offer: MapOffer in _main._offers:
		chime_offer.smith = chime_offer == _main._offers[0]
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	while _main.blessing_view.visible:
		_main.blessing_view._cards[0].pressed.emit()
		await process_frame
		await process_frame
	var chime_got: Array[int] = []
	var chime_at := 0
	for chime_name: StringName in [&"rest", &"norns", &"anvil"]:
		chime_got.append(int(Sound.play_counts.get(chime_name, 0)) - chime_before[chime_at])
		chime_at += 1
	var chime_told := false
	for chime_line: Array in _main.hud._messages:
		chime_told = chime_told or str(chime_line[0]).begins_with("The quiet road closed your wounds: +")
	_expect("the quiet road, the Norns and the smith each sound once, and the road says what it gave: %s %s" % [chime_got, chime_told],
		chime_got == ([1, 1, 1] as Array[int]) and chime_told)
	_main.smith_odds = MapOffer.SMITH_ODDS
	_main.luck_odds = Blessings.LUCK_ODDS
	await _close()


## Rarely a smith waits on one of the roads on the way: he hands over an orb of each kind.
func _check_smith() -> void:
	await _open()
	var anvil_bag: Inventory = _main.player.inventory
	_main.luck_odds = 0.0
	_main.start_map(2, 7)
	await process_frame
	_main._choose_next(3)
	var anvil_none := 0
	for anvil_offer: MapOffer in _main._offers:
		anvil_none += int(anvil_offer.smith)
	_main.smith_odds = 1.0
	_main._choose_next(Run.LENGTH)
	var anvil_last := 0
	for anvil_offer: MapOffer in _main._offers:
		anvil_last += int(anvil_offer.smith)
	_main._choose_next(3)
	await process_frame
	var anvil_door := -1
	var anvil_count := 0
	for anvil_at: int in _main._offers.size():
		if _main._offers[anvil_at].smith:
			anvil_door = anvil_at
			anvil_count += 1
	var anvil_tags := 0
	for anvil_card: Button in _main.map_view._cards:
		anvil_tags += int(anvil_card.find_child("SmithTag", true, false) != null)
	_expect("with no luck no smith waits, never before an end boss, else on one road of three, named on its card: %d %d %d %d" % [anvil_none, anvil_last, anvil_count, anvil_tags],
		anvil_none == 0 and anvil_last == 0 and anvil_count == 1 and anvil_tags == 1)
	var anvil_count_of := func() -> Array:
		return range(Orb.Kind.size()).map(func(kind: int) -> int: return 0 if anvil_bag.find_orb(kind as Orb.Kind) == null else anvil_bag.find_orb(kind as Orb.Kind).count)
	var anvil_was: Array = anvil_count_of.call()
	_main.map_view._cards[maxi(anvil_door, 0)].pressed.emit()
	await process_frame
	while _main.blessing_view.visible:
		_main.blessing_view._cards[0].pressed.emit()
		await process_frame
		await process_frame
	var anvil_now: Array = anvil_count_of.call()
	_expect("through the smith's door he has embers more, %s to %s" % [anvil_was, anvil_now],
		anvil_now[Orb.Kind.EMBER] == anvil_was[Orb.Kind.EMBER] + Inventory.SMITH_EMBERS and anvil_now[Orb.Kind.THREAD] == 0 and anvil_now[Orb.Kind.AWL] == 0)
	_main.smith_odds = MapOffer.SMITH_ODDS
	_main.luck_odds = Blessings.LUCK_ODDS
	await _close()


## Rarely the Norns smile on an offering: its middle gift comes twice and costs nothing. Never when Hel bargains.
func _check_norns() -> void:
	await _open()
	var norn_bag: Inventory = _main.player.inventory
	_main.start_map(5, 7)
	await process_frame
	_main.luck_odds = 0.0
	_main._choose_next(6)
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	# The cards are laid out a frame after they are made.
	await process_frame
	var norn_none: int = _main.blessing_view._lucky
	var gift_rows: Array = _main.blessing_view._cards
	var seeker_words := BlessingView.card_words(Blessings.new(), 0)
	_expect("the gods' gifts stand as a column of wide cards, the name to the left and what it gives to the right: %d cards" % gift_rows.size(),
		gift_rows.size() >= 2 and gift_rows[0].position.x == gift_rows[1].position.x and gift_rows[1].position.y >= gift_rows[0].position.y + gift_rows[0].size.y
		and gift_rows[0].size.x > 3.0 * gift_rows[0].size.y and _main.blessing_view.content.get_global_rect().encloses(gift_rows[-1].get_global_rect())
		and (gift_rows[0] as ChoiceCard).title == Blessings.title(_main.blessing_view._offers[0]) and (gift_rows[0] as ChoiceCard).body == Blessings.text(_main.blessing_view._offers[0])
		and seeker_words["title"] == Blessings.title(0) and seeker_words["body"] == Blessings.text(0) and seeker_words["held"] == "New to this hunt.")
	_main.blessing_view._cards[0].pressed.emit()
	await process_frame
	await process_frame
	_main.luck_odds = 1.0
	_main._choose_next(7)
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	var norn_card: int = _main.blessing_view._lucky
	var norn_before: int = norn_bag.blessings.taken.size()
	var norn_health: float = _main.player.health
	_main.blessing_view._cards[1].pressed.emit()
	await process_frame
	await process_frame
	# Dice that end the offering on a gift he can take twice, so that Hel has something to bargain with.
	_main.player.inventory.rng.seed = 3
	_main._choose_next(8)
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	var norn_with_hel: Array[int] = [_main.blessing_view._lucky, _main.blessing_view._bargain]
	_main.blessing_view._cards[0].pressed.emit()
	await process_frame
	await process_frame
	_main.luck_odds = Blessings.LUCK_ODDS
	var norn_taken: Array[int] = norn_bag.blessings.taken
	_expect("the Norns smile on the middle gift when the dice say so, and give it twice for nothing: %d gifts more" % (norn_taken.size() - norn_before - 1),
		norn_none == -1 and norn_card == 1 and norn_taken.size() == norn_before + 3 and norn_taken[norn_before] == norn_taken[norn_before + 1] and _main.player.health >= norn_health)
	_expect("the Norns stay away when Hel bargains: %s" % [norn_with_hel], norn_with_hel == ([-1, 2] as Array[int]))
	await _close()


## Before stages 5 and 8 the last gift is Hel's bargain: twice the gift for 30% of his health. The other cards stay as they are.
func _check_bargain() -> void:
	await _open()
	var deal_bag: Inventory = _main.player.inventory
	_main.start_map(3, 7)
	await process_frame
	_main._choose_next(4)
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	var deal_plain: int = _main.blessing_view._bargain
	_main.blessing_view._cards[0].pressed.emit()
	await process_frame
	await process_frame
	_main.player.health = _main.player.max_health()
	_main._choose_next(5)
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	var deal_card: int = _main.blessing_view._bargain
	var deal_before: int = deal_bag.blessings.taken.size()
	_main.blessing_view._cards[2].pressed.emit()
	await process_frame
	await process_frame
	var deal_taken: Array[int] = deal_bag.blessings.taken
	var deal_share: float = _main.player.health / _main.player.max_health()
	_expect("Hel's bargain is the last card before stage 5, not before stage 4", deal_plain == -1 and deal_card == 2)
	_expect("the bargain gives the gift twice and takes 30%% of his health: %d gifts more, health at %d%%" % [deal_taken.size() - deal_before, roundi(deal_share * 100.0)],
		deal_taken.size() == deal_before + 2 and deal_taken[-1] == deal_taken[-2] and deal_share > 0.65 and deal_share <= 0.75 and _main.level.depth == 5)
	await _close()


## Two oaths are no danger of a door: under Fury a boss rages from the start, under Blood healing is halved.
func _check_oath_teeth() -> void:
	await _open()
	var teeth_bag: Inventory = _main.player.inventory
	for teeth_sworn: int in teeth_bag.oaths.duplicate():
		teeth_bag.swear(teeth_sworn)
	_main.start_map(2, 7)
	await process_frame
	var teeth_calm: bool = _main.level.boss.is_raging
	_main.player.health = 10.0
	_main.player.heal(20.0)
	var teeth_whole: float = _main.player.health
	teeth_bag.swear(Oaths.FURY)
	teeth_bag.swear(Oaths.BLOOD)
	_main.start_map(2, 7)
	await process_frame
	_main.player.health = 10.0
	_main.player.heal(20.0)
	_expect("the Oath of Fury makes a boss rage from the start, and only then", not teeth_calm and _main.level.boss.is_raging and _main.level.offer.sworn.is_empty())
	_expect("the Oath of Blood halves healing: %d against %d" % [_main.player.health, teeth_whole], is_equal_approx(teeth_whole, 30.0) and is_equal_approx(_main.player.health, 20.0))
	teeth_bag.swear(Oaths.FURY)
	teeth_bag.swear(Oaths.BLOOD)
	await _close()


## From a fall he can go straight into a new hunt, under the oaths he had sworn and with nothing else.
func _check_hunt_again() -> void:
	await _open()
	var again_bag: Inventory = _main.player.inventory
	again_bag.swear(1)
	_main.start_map(3, 7)
	await process_frame
	again_bag.take_blessing(0)
	_main.player.harm["a Draugr"] = 0.5
	_kill(_main.player)
	await process_frame
	var again_words := ""
	for way: CarvedButton in _main.fall_screen.buttons():
		again_words += "%s [%s]  " % [way.text, way.trailing]
	root.gui_release_focus()
	var deaf_at_first: bool = _main.fall_screen.visible and not _main.fall_screen.is_armed() and _main.fall_screen.buttons().size() == 2 and _main.fall_screen.buttons().all(func(way: CarvedButton) -> bool: return way.focus_mode == Control.FOCUS_NONE)
	_expect("the buttons of a fall hear nothing at first: the keys he fought with choose nothing", deaf_at_first and root.gui_get_focus_owner() == null)
	var again_press := InputEventAction.new()
	again_press.action = &"use"
	again_press.pressed = true
	Input.parse_input_event(again_press)
	await process_frame
	await process_frame
	var again_now: Inventory = _main.player.inventory
	_expect("a fall offers the menu or a new hunt at once: %s" % again_words, again_words.contains("Back to the menu") and again_words.contains("Hunt again at once") and not again_words.contains("?"))
	_expect("hunt again starts stage 1 at once, with his oaths and nothing else", not _main.player.is_dead() and not _main.level.is_home and _main.level.depth == 1
		and again_now.oaths == ([1] as Array[int]) and again_now.blessings.taken.is_empty() and _main.player.harm.is_empty()
		and _main.level.offer.sworn == ([MapOffer.Danger.HASTE] as Array[MapOffer.Danger]) and _main.level.offer.dangers.is_empty())
	await _close()


## Every third offering holds a gift for a skill rune on his bracer, and taking it changes that skill.
func _check_rune_gift() -> void:
	await _open()
	_main.start_map(3, 5)
	await process_frame
	var runed_bag: Inventory = _main.player.inventory
	runed_bag.blessings.taken = [0, 3] as Array[int]
	var damage_was: float = (runed_bag.bracer.resolve()[0] as SkillSpec).parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	_main._choose_next(4)
	_main.map_view._cards[0].pressed.emit()
	await process_frame
	var runed_cards: Array = _main.blessing_view._cards
	_expect("the third offering is open with three gifts", _main.blessing_view.visible and runed_cards.size() == 3)
	runed_cards[2].pressed.emit()
	await process_frame
	var damage_now: float = (runed_bag.bracer.resolve()[0] as SkillSpec).parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	_expect("its last gift is for the hammer on his bracer, and the hammer hits harder: %.1f -> %.1f" % [damage_was, damage_now],
		runed_bag.blessings.taken == ([0, 3, 20] as Array[int]) and # Bare before; then Thor's Fury a quarter more, and the forging half again.
		is_equal_approx(damage_now, damage_was * 1.25 * 1.5))
	await _close()


## The door names who waits behind it, and that is who he meets.
func _check_who_waits() -> void:
	await _open()
	for wanted_ender: int in Level.BOSSES.size():
		var end_door := MapOffer.new()
		end_door.ender = wanted_ender
		_main.start_map(Run.LENGTH, 11, end_door)
		_expect("behind the last door waits who it named: %s" % _main.level.boss.title, _main.level.boss.title == Level.waits(Run.LENGTH, end_door))
	for early_stage: int in [1, 2, 3]:
		_main.start_map(early_stage, 11)
		_expect("and on the way too: %s" % _main.level.boss.title, _main.level.boss.title == Level.waits(early_stage, MapOffer.new()))
	_main.go_home(Run.LENGTH)
	await _open_way()
	var end_table: MapTableView = _main.map_view
	var named: Array = end_table._cards.map(func(card: Button) -> String: return (card.get_node("BossTag") as Label).text.strip_edges())
	_expect("the cards of the last doors name three different bosses: %s" % [named], named.size() == 3 and named[0] != named[1] and named[1] != named[2] and named[0] != named[2])
	end_table.close()
	_main.player.inventory.trophies[Level.END_TITLES.find(named[0])] = 2
	await _open_way()
	var worth: Array = end_table._cards.map(func(card: Button) -> String: return (card.get_node("TrophyTag") as Label).text.strip_edges())
	_expect("each last door says what its boss is worth: %s" % [worth], # The third door is the cursed one, which pays for both trophies at once.
		worth == ["Slain 2 times", "Never slain: +3 renown", "Never slain: +8 renown"])
	_main.player.inventory.trophies.fill(0)
	end_table.close()
	_main.start_map(Run.LENGTH, 11)
	_expect("the map knows which boss it holds", _main.level.boss_kind >= 0 and Level.END_TITLES[_main.level.boss_kind] == _main.level.boss.title)
	await _close()


## At the rune stone a locked rune shows what it would do, and how far off it is.
func _check_stone_teasers() -> void:
	var shelf := Inventory.new()
	shelf.renown = 8
	shelf.souls = shelf.boons.cost(0) + 1
	var path := "user://playtest_teasers_%d.json" % OS.get_process_id()
	SaveFile.write(path, shelf, 1)
	await _open_title(path)
	await _choose("Runes")
	await process_frame
	var stone := root.find_children("*", "RuneStoneView", true, false)[0] as RuneStoneView
	var carver := stone.inventory
	var locked_rows := stone._shown.keys().filter(func(row: Button) -> bool: return stone.locked(row))
	var open_rows := stone._shown.keys().filter(func(row: Button) -> bool: return not stone.locked(row))
	_expect("with 8 renown skills are out of reach and supports are not: %d and %d" % [locked_rows.size(), open_rows.size()], locked_rows.size() > 0 and open_rows.size() > 0)
	# The mark reaches a rune out of reach as it does any other, and the card tells of it: the keys read what the mouse reads.
	(locked_rows[0] as Button).grab_focus()
	await process_frame
	var known_before := carver.known.size()
	(locked_rows[0] as Button).pressed.emit()
	_expect("a rune out of reach still says what it does, and how far off it is, and a press carves nothing",
		stone._card.visible and stone._card._text.text.contains("4 more renown carves it") and stone._card._text.text.contains("damage") and carver.known.size() == known_before and carver.renown == 8)
	(open_rows[0] as Button).grab_focus()
	await process_frame
	_expect("one within reach says what it costs, and its card stands clear of the list",
		stone._card._text.text.contains("Click to carve it for 6 renown") and not stone._card.get_global_rect().intersects(stone._scroll.get_global_rect()))
	stone._done.stops()[0].grab_focus()
	await process_frame
	_expect("the card goes when he looks away", not stone._card.visible)
	stone.close()
	await process_frame
	# The upgrades, on the shared screen: keys alone buy one and leave.
	await _choose("Upgrades")
	await process_frame
	var well := root.find_children("*", "WellView", true, false)[0] as WellView
	carver = well.inventory
	var press := func(action: StringName) -> void:
		for down: bool in [true, false]:
			var key := InputEventAction.new()
			key.action = action
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame
			await process_frame
	_expect("the upgrades open with the mark on Done and the menu's rows away", well.visible and well.cursor == Boons.COUNT and not _has_button("Sparring"))
	await press.call(&"ui_down")
	var wrapped := well.cursor
	await press.call(&"ui_accept")
	_expect("down from Done wraps to the first boon, and accept buys a rank: %d souls left" % carver.souls, wrapped == 0 and carver.boons.ranks[0] == 1 and carver.souls == 1 and well.visible and well.cursor == 0)
	UiSound.heard.clear()
	await press.call(&"ui_accept")
	_expect("one he cannot pay for refuses, with a sound and the reason on its row", carver.boons.ranks[0] == 1 and carver.souls == 1 and UiSound.heard == ([&"deny"] as Array[StringName]) and well.cursor == 0 and well._rows[0].is_locked() and well._rows[0].locked == well.locked_text(0) and well.locked_text(0).contains("need"))
	await press.call(&"ui_cancel")
	await process_frame
	var kept := Inventory.new()
	SaveFile.read(path, kept)
	_expect("Esc leaves for the menu, on the row it was opened from, and what he bought is saved", not is_instance_valid(well) and not paused and _has_button("Sparring") and (root.gui_get_focus_owner() as Button).text == "Upgrades"
		and kept.boons.ranks[0] == 1 and kept.souls == 1)
	await _close_menu()
	DirAccess.remove_absolute(path)


## However hard a blow, it leaves a hale man standing, and the next can still kill him.
func _check_hardest_blow() -> void:
	await _open()
	_main.start_map(2, 11)
	var struck := _main.player
	struck.has_last_stand = false
	struck.health = struck.max_health()
	struck._grace_left = 0.0
	struck.take_damage(100000.0, true, "a test")
	_expect("one blow takes at most half his health: %d of %d left" % [roundi(struck.health), roundi(struck.max_health())], is_equal_approx(struck.health, struck.max_health() * (1.0 - Player.HARDEST_BLOW)))
	struck._grace_left = 0.0
	struck.take_damage(1.0, false, "a test")
	_expect("a small blow is not changed", is_equal_approx(struck.health, struck.max_health() * 0.5 - struck.damage_taken()))
	struck.health = struck.max_health()
	await _close()


## A door that pays in souls and renown gives them when its boss is down.
func _check_door_pay() -> void:
	await _open()
	var rich_door := MapOffer.new()
	rich_door.dangers = [MapOffer.Danger.HASTE, MapOffer.Danger.TOUGH] as Array[MapOffer.Danger]
	rich_door.prizes = [MapOffer.Prize.SOULS, MapOffer.Prize.RENOWN] as Array[MapOffer.Prize]
	_main.start_map(2, 11, rich_door)
	var purse := _main.player.inventory
	var souls_then := purse.souls
	var renown_then := purse.renown
	_main._give_reward()
	_expect("its boss yields 2 more souls and the clearing 2 renown", purse.souls == souls_then + Inventory.souls_for(2) + 2 and purse.renown == renown_then + 2)
	_main.start_map(2, 11)
	souls_then = purse.souls
	renown_then = purse.renown
	_main._give_reward()
	_expect("a plain door pays the boss's own souls only", purse.souls == souls_then + Inventory.souls_for(2) and purse.renown == renown_then)
	await _close()


## The stats list the gifts of the hunt, and say where a number's gifts come from.
func _check_gifts_listed() -> void:
	await _open()
	_main.start_map(2, 11)
	var gifted_one := _main.player
	gifted_one.inventory.blessings.taken.clear()
	gifted_one.inventory.bless()
	var ledger := _main.stats_view
	_main.toggle_stats()
	await process_frame
	var plain_rows := ledger._rows.size()
	_expect("with no gifts the stats have no such list", not ledger._headings.any(func(heading: Array) -> bool: return heading[0] == "Gifts of the gods"))
	_main.toggle_stats()
	await process_frame
	for boon_gift: int in [2, 2, 5]:
		gifted_one.inventory.take_blessing(boon_gift)
	_main.toggle_stats()
	await process_frame
	var gift_rows: Array = ledger._rows.slice(plain_rows).map(func(row: StatsView.Row) -> String: return row.value)
	_expect("each gift he holds is listed once, after the other rows: %s" % [gift_rows], gift_rows == ["Freyja's Grace x2", "Loki's Step"] and ledger._headings.any(func(heading: Array) -> bool: return heading[0] == "Gifts of the gods"))
	_expect("and health says the gods gave some of it", ledger._rows[0].card.contains("Gifts of the gods"))
	var band_end: float = ledger._rows[-1].position.y + ledger._rows[-1].size.y
	_expect("the list stays on the screen", band_end < ledger.size.y)
	_main.toggle_stats()
	gifted_one.inventory.blessings.taken.clear()
	gifted_one.inventory.bless()
	await _close()


## Behind a door with two dangers the gods give twice, and only then does it open.
func _check_cursed_door() -> void:
	await _open()
	_main.start_map(3, 11)
	var pilgrim := _main.player
	pilgrim.inventory.blessings.taken.clear()
	var dire := MapOffer.new()
	dire.dangers = [MapOffer.Danger.SWARM, MapOffer.Danger.TOUGH] as Array[MapOffer.Danger]
	_main._next_stage = 4
	_main._choose(dire)
	await process_frame
	var godsend := _main.blessing_view
	_expect("a cursed door shows a first gift", godsend.visible and paused and godsend.heading == "A gift of the gods")
	godsend._cards[0].pressed.emit()
	await process_frame
	_expect("then a second, before it opens", godsend.visible and paused and godsend.heading.begins_with("A second gift") and pilgrim.inventory.blessings.taken.size() == 1 and _main.level.depth == 3)
	godsend._cards[0].pressed.emit()
	await process_frame
	_expect("with both in hand he is through", not godsend.visible and not paused and pilgrim.inventory.blessings.taken.size() == 2 and _main.level.depth == 4 and _main.level.offer == dire)
	var mild := MapOffer.new()
	mild.dangers = [MapOffer.Danger.HASTE] as Array[MapOffer.Danger]
	_main._next_stage = 5
	_main._choose(mild)
	await process_frame
	godsend._cards[0].pressed.emit()
	await process_frame
	_expect("a door with one danger gives one", not godsend.visible and pilgrim.inventory.blessings.taken.size() == 3 and _main.level.depth == 5)
	# As shipped he stops to make ready once the gods have given: the Gear page, orbs open, and Continue alone goes on.
	_main.ready_stop = true
	var gear := _main.bracer_screen
	_expect("on a stage crafting is closed", not gear.can_craft())
	_main._next_stage = 6
	_main._choose(mild)
	await process_frame
	godsend._cards[0].pressed.emit()
	await process_frame
	await process_frame
	_expect("after the gift he stops to make ready: the Gear page, paused, the door not yet open, orbs to be used, his numbers shown",
		gear.visible and paused and _main.level.depth == 5 and gear.can_craft() and gear._continue.visible
		and gear._ready_line.text == "Make ready for stage 6" and gear._ready_values.text.begins_with("%d / %d" % [roundi(pilgrim.health), roundi(pilgrim.max_health())]))
	_main._step_back()
	await process_frame
	_expect("Esc does not leave it", gear.visible and paused and _main.level.depth == 5)
	_main.toggle_stats()
	await process_frame
	var on_stats := _main.stats_view.visible and not gear.visible
	_main._step_back()
	await process_frame
	await process_frame
	_expect("the Stats page is a tab away, and leaving it leads back", on_stats and gear.visible and not _main.stats_view.visible and paused)
	gear._continue.pressed.emit()
	await process_frame
	_expect("Continue opens the door, and crafting closes again", not gear.visible and not paused and _main.level.depth == 6 and not gear.can_craft() and not gear._continue.visible)
	_main.ready_stop = false
	# As shipped the hunt's map binds him: only the stages a road leads to are his to take.
	_main.roads = true
	# Brokk on every row between the first and the last, set when the map is drawn.
	_main.smith_odds = 1.0
	_main._map = null
	pilgrim.inventory.hunt_seed = 77
	_main.start_map(3, 11)
	pilgrim = _main.player
	pilgrim.inventory.hunt_seed = 77
	pilgrim.inventory.hunt_path.assign([1, 1, 0])
	_main._choose_next(4)
	await process_frame
	var chart: MapTableView = _main.map_view
	var ways := _main.hunt_map().reachable(pilgrim.inventory.hunt_path)
	var open_nodes := chart._open_nodes()
	_expect("the way on shows the place he has reached, its nine stages and no other's, and only those his road leads to are open: %d" % ways.size(),
		chart.visible and paused and chart._nodes.size() == Realm.STAGES * HuntMap.COLUMNS and not ways.is_empty()
		and open_nodes.size() == ways.size() and chart._cards.size() == ways.size() and _main._offers.size() == ways.size()
		and get_root().gui_get_focus_owner() == open_nodes[0] and chart._cards[0].visible)
	# A door must be taken: Esc pauses over the map, the menu lies over it, and closing it gives the mark back.
	await _press(&"ui_cancel")
	var paused_over_map: bool = chart.visible and _main.pause_menu.visible and not _has_button("Save and leave") and _main.pause_menu.get_index() > chart.get_index()
	await _press(&"ui_cancel")
	await process_frame
	await process_frame
	_expect("Esc on the way on pauses over the map and never leaves it; the menu lies over the map, and closing it gives the mark back",
		paused_over_map and chart.visible and not _main.pause_menu.visible and paused and get_root().gui_get_focus_owner() == open_nodes[0])
	var smiths_ahead: Array = range(1, Run.LENGTH - 1).map(func(row: int) -> int: return _main.hunt_map().rows[row].filter(func(door: MapOffer) -> bool: return door.smith).size())
	_expect("the smith stands on the map from the start, on stages far ahead too, and every stage of the place is on the sheet",
		smiths_ahead.all(func(count: int) -> bool: return count == 1) and chart._chart.visible
		and chart._nodes.all(func(node: Button) -> bool: return chart._chart.get_global_rect().encloses(node.get_global_rect())))
	_expect("the hound has fallen, so the next place comes out of the dark", chart._revealed < 1.0)
	for i: int in int(MapTableView.REVEAL * 60.0) + 10:
		await process_frame
	_expect("and stands in full light", chart._revealed == 1.0 and open_nodes[0].modulate.a == 1.0)
	await _press(&"ui_up")
	_expect("with no oaths to swear on the way, up stays on the stage", get_root().gui_get_focus_owner() == open_nodes[0])
	chart._point_at(5, 2)
	await process_frame
	_expect("a stage ahead can be read but not taken", chart._peek != null and chart._peek.disabled and (chart._peek.get_node("PeekTag") as Label).text.strip_edges() == "Stage 6, ahead"
		and chart._cards.all(func(card: Button) -> bool: return not card.visible))
	chart._point_at(3, ways[0])
	await process_frame
	_expect("pointing back at an open stage shows its own card again", chart._peek == null and chart._cards[0].visible)
	open_nodes[-1].pressed.emit()
	await process_frame
	_expect("taking a stage marks it on his path", not chart.visible and pilgrim.inventory.hunt_path == ([1, 1, 0, ways[-1]] as Array[int]) and _main._door_stage == 4)
	var gifts_shown := 0
	while godsend.visible and gifts_shown < 3:
		gifts_shown += 1
		godsend._cards[0].pressed.emit()
		await process_frame
	_expect("and the door behind it is the one the map showed", _main.level.depth == 4 and _main.level.offer == _main.hunt_map().rows[3][ways[-1]])
	# Given up over the way on, the hunt ends there: the map is not asked again and nothing is counted twice.
	_main._choose_next(5)
	await process_frame
	var deeds_before: Array = pilgrim.inventory.deeds.active.map(func(deed: Deeds.Deed) -> String: return deed.progress())
	_main.pause_menu.open(true, false)
	await process_frame
	var given_up := pilgrim.inventory
	_main._give_up()
	await process_frame
	await process_frame
	_expect("giving up over the way on ends the hunt at the start menu, with the map put away and no deed counted again",
		_at_menu() and not ScreenFrame.any_open() and not paused
		and given_up.deeds.active.map(func(deed: Deeds.Deed) -> String: return deed.progress()) == deeds_before)
	await _close_menu()


## A critical hit is heard and felt apart from a plain one, and so is the moment a crowned boss turns.
func _check_crit_feel() -> void:
	await _open()
	_main.start_map(10, 11)
	var arena: Level = _main.level
	var struck: Draugr = arena.enemies.filter(func(enemy: Draugr) -> bool: return not enemy is Boss)[0]
	struck.max_health = 9000.0
	struck.health = 9000.0
	# Within hearing.
	_main.player.place(arena.map.constrain(struck.ground + Vector2(60, 0), 14.0))
	var crit_sounds := func() -> int: return int(Sound.play_counts.get(&"crit", 0))
	var heard_before: int = crit_sounds.call()
	arena.hit_stop.cancel()
	struck.take_hit({&"physical": 10.0}, Vector2.RIGHT)
	_expect("a plain hit has no sound of a critical one and stops nothing", crit_sounds.call() == heard_before and arena.hit_stop._freeze_left == 0.0 and struck._flash == struck.hit_flash)
	await create_timer(0.2).timeout
	struck.take_hit({&"physical": 10.0}, Vector2.RIGHT, Vector2.RIGHT, true)
	_expect("a critical hit is heard, stops time for a blink and flashes brighter", crit_sounds.call() == heard_before + 1 and arena.hit_stop._freeze_left > 0.0 and arena.hit_stop._slow_left == 0.0 and struck._flash > struck.hit_flash)
	var held := arena.hit_stop._freeze_left
	struck.take_hit({&"physical": 10.0}, Vector2.RIGHT, Vector2.RIGHT, true)
	_expect("a second one right after does not stop it longer", arena.hit_stop._freeze_left == held)
	arena.hit_stop.cancel()
	var rings := func() -> int: return _main.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is Burst).size()
	var rings_before: int = rings.call()
	arena.boss._rage()
	_expect("a boss that turns holds the fight still and sends out a ring", arena.hit_stop._freeze_left > 0.1 and arena.hit_stop._slow_left > 0.0 and rings.call() == rings_before + 1)
	arena.hit_stop.cancel()
	await _close()


## The supports carved later: a pull to the middle, fire left on the ground, and a sharper eye.
func _check_new_supports() -> void:
	await _open()
	_main.start_map(2, 9)
	var caster := _main.player
	var rune_arm := caster.inventory.bracer
	for i: int in rune_arm.sockets.size():
		rune_arm.sockets[i] = null
	rune_arm.links = [Vector2i(0, 1)] as Array[Vector2i]
	rune_arm.sockets[0] = RuneLibrary.find(&"jotunn")
	rune_arm.sockets[1] = RuneLibrary.find(&"maw")
	caster._refresh()
	var pulled: Draugr = _main.level.enemies.filter(func(enemy: Draugr) -> bool: return not enemy is Boss and enemy.knockback_taken >= 1.0)[0]
	pulled.max_health = 9000.0
	pulled.health = 9000.0
	var sink_middle := _main.level.map.constrain(pulled.ground + Vector2(70, 0), 14.0)
	var sink_before := pulled.ground.distance_to(sink_middle)
	caster._hit_area(SkillUse.of(caster.skills[0]), sink_middle, 150.0)
	for i: int in 12:
		await process_frame
	_expect("a pulling slam drags an enemy to its middle: %d to %d" % [sink_before, pulled.ground.distance_to(sink_middle)], sink_before > 30.0 and pulled.ground.distance_to(sink_middle) < sink_before * 0.6)
	rune_arm.sockets[1] = RuneLibrary.find(&"pyre")
	caster._refresh()
	var unburnt := pulled.health
	caster._burn_ground(caster.skills[0], pulled.ground)
	for i: int in 50:
		await process_frame
	_expect("a burning slam leaves fire that hurts whoever stays: %d" % roundi(unburnt - pulled.health), pulled.health < unburnt)
	rune_arm.sockets[1] = RuneLibrary.find(&"eye")
	caster._refresh()
	_expect("the eye adds its chance to the skill, and a sure hit is critical", is_equal_approx(caster.skills[0].crit_chance, 0.1) and caster.rolls_crit(1.0) and not caster.rolls_crit(0.0))
	await _close()


## A won hunt ends on a screen of its own, which a key closes, and a fall says what he keeps.
func _check_endings() -> void:
	await _open()
	var ended_bag := _main.player.inventory
	ended_bag.souls = 3
	_main.fall_screen.show_ending(false, true)
	await _press(&"bracer")
	_expect("the ending holds the screen at first", _main.fall_screen.is_ending() and not _main.bracer_screen.visible)
	_main.fall_screen.view._age = Main.ENDING_WAIT + 0.1
	await _press(&"bracer")
	await process_frame
	_expect("then any key leads to the start menu, and does nothing else", _at_menu() and not paused)
	await _close_menu()
	await _open()
	ended_bag = _main.player.inventory
	ended_bag.souls = 3
	_main.start_map(2, 4)
	_main.player.has_last_stand = false
	_main.player._grace_left = 0.0
	_main.player.health = 1.0
	_main.player.take_damage(1e9, true, "a test")
	await process_frame
	var kept_rows := _main.fall_screen.view._rows.map(func(row: Array) -> String: return "%s %d" % [row[0], row[1]])
	_expect("a fall says what he keeps", _main.player.is_dead() and kept_rows.has("Souls kept 3") and _main.fall_screen.view._next.size() == 2 and kept_rows.has("Renown kept %d" % ended_bag.renown) and _main.fall_screen.view._closing == FallView.FALL_WORDS)
	await _close()


## Below the last map waits the true boss, for those who have won before.
func _check_hel() -> void:
	await _open()
	var hunter_bag := _main.player.inventory
	_main.start_map(Run.LENGTH, 1)
	var crowned_health := _main.level.boss.max_health
	_main.player.health = 40.0
	hunter_bag.records["wins"] = 1
	_main._descend()
	var queen := _main.level.boss as Hel
	_expect("the way down leads to Hel, and wounds go with him", queen != null and _main.level.depth == Run.DEPTHS and is_equal_approx(_main.player.health, 40.0) and _main.hud._card.is_shown())
	_expect("she is far stronger than any who end a hunt, and calls the dead three times", queen.max_health > crowned_health * 1.5 and queen._summons_left == 3 and queen.is_end and queen.title == "Hel, Queen of the Dead")
	_main.player._grace_left = 0.0
	_main.player.place(_main.level.map.constrain(queen.ground + Vector2(-380, 0), 14.0))
	_main.level.wake(queen)
	queen._begin_attack(Seer.Attack.SPEARS)
	await process_frame
	var lanes := _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Lane).size()
	_expect("her spears come in a full ring", lanes == Hel.RING and queen._spear_ends.size() == Hel.RING)
	queen._state = Draugr.State.CHASE
	queen._timer = 99.0
	_main.player.place(_main.level.map.constrain(queen.ground + Vector2(-90, 0), 14.0))
	_main.player.health = _main.player.max_health()
	_main.player._grace_left = 0.0
	queen._think(0.016)
	_expect("coming close makes her gather a blast", queen._blast_left > 0.0 and _main.level.actors.get_children().any(func(node: Node) -> bool: return node is Telegraph))
	queen._think(Hel.BLAST_TIME)
	_expect("which hurts whoever stayed", _main.player.health < _main.player.max_health() and queen._blast_wait > 0.0 and queen._state == Draugr.State.RECOVER)
	queen.health = queen.max_health * 0.3
	for i: int in 4:
		await process_frame
	_expect("nearly down, she rages", queen.is_raging)
	await _close()


## The boss of the last stage is one of three, crowned: stronger, with a name of his own, a third call and a rage.
func _check_end_bosses() -> void:
	await _open()
	var crowned_titles := {}
	for end_seed: int in 3:
		_main.start_map(Run.LENGTH, end_seed)
		crowned_titles[_main.level.boss.title] = _main.level.boss.is_end
	_expect("three bosses can end a hunt, each crowned", crowned_titles.size() == 3 and not crowned_titles.values().has(false))
	_main.start_map(Run.LENGTH - 1, 5)
	var uncrowned := _main.level.boss
	var way_health := uncrowned.max_health
	_expect("the boss on the way is not", not uncrowned.is_end and uncrowned.title != uncrowned.end_title and uncrowned._summons_left == 2)
	_main.start_map(Run.LENGTH, Level.boss_of(Run.LENGTH - 1, 0))
	var ender := _main.level.boss
	_expect("the one who ends it is the same kind, stronger, and calls the dead three times",
		ender.get_script() == uncrowned.get_script() and is_equal_approx(ender.max_health, way_health * 1.32 * Run.LATE_HEALTH * Boss.END_HEALTH * Boss.sturdy(Run.LENGTH) / Boss.sturdy(Run.LENGTH - 1)) and ender._summons_left == 3 and ender.title == ender.end_title)
	_main.player.place(_main.level.map.constrain(ender.ground + Vector2(-400, 0), 14.0))
	_main.player._grace_left = 99.0
	_main.level.wake(ender)
	for i: int in 5:
		await process_frame
	_expect("he does not rage while he is strong", not ender.is_raging)
	var crowd_before := _main.level.enemies.size()
	ender.health = ender.max_health * 0.39
	for i: int in 5:
		await process_frame
	_expect("nearly down, he rages and has called the dead twice", ender.is_raging and ender._summons_left == 1 and _main.level.enemies.size() > crowd_before)
	await _close()


## The boss makes an entrance and an end, and the camera always comes back.
func _check_boss_moments() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var camera := player.camera
	var card := _main.hud._card
	var wait := func(frames: int) -> void:
		for i: int in frames:
			player.health = player.max_health()
			await process_frame
	var drops := func(shown: bool) -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Drop and (node.visible or not shown)).size()
	level.wake(level.boss)
	await wait.call(30)
	_expect("the boss gets an entrance", card.is_shown() and camera.zoom.x > 1.05 and _main.hud._boss_filled > 0.2 and _main.hud._boss_filled < 1.0)
	await wait.call(170)
	_expect("the entrance ends", not card.is_shown() and camera.zoom.x < 1.005 and _main.hud._boss_filled == 1.0)
	# Far apart, or the player picks loot up before it is counted.
	player.place(level.map.start_at())
	level.boss.ground = level.map.boss_at()
	(level.boss as Jarl)._begin_attack(Jarl.Attack.SLAM)
	var killer := InFrame.new()
	killer.act = func() -> void: level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	level.add_effect(killer)
	await wait.call(2)
	_expect("the words land, they don't just appear", card.is_shown() and card._age < TitleCard.LAND)
	await wait.call(18)
	_expect("a dead boss warns of no attack", not level.actors.get_children().any(func(node: Node) -> bool: return node is Telegraph or node is Lane))
	# His gold and blood and what the map promised. The rest is a choice of three (see _check_boss_pick).
	var spilled: int = drops.call(false)
	_expect("the boss's gold waits for the burst: %d drops" % spilled, card.is_shown() and spilled >= 1 and drops.call(true) == 0)
	await wait.call(150)
	# A room with no prize of its own: his gold and blood are all there is.
	_expect("then all of it comes out, and nothing more where the room promised nothing", drops.call(true) == spilled and drops.call(false) == spilled and Sound.play_counts.has(&"boss_fall"))
	level.build(1, 11)
	player.place(level.map.constrain(level.boss.ground + Vector2(-400, 0), 14.0))
	level.wake(level.boss)
	await wait.call(35)
	_expect("the camera leans, but not far", camera._lean.length() > 20.0 and camera._lean.length() <= ShakeCamera.MAX_LEAN)
	var leaned := camera._lean
	level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await wait.call(1)
	_expect("a kill during the entrance doesn't make the camera jump", leaned.distance_to(camera._lean) < 6.0)
	level.build(1, 11)
	level.wake(level.boss)
	await wait.call(20)
	_main.start_map(1, 12)
	await wait.call(1)
	_expect("a new map drops the card and the camera look", not card.is_shown() and camera.zoom == Vector2.ONE)
	Settings.screen_effects = 0.0
	level.wake(level.boss)
	await wait.call(20)
	_expect("the camera stays put with screen effects off", camera.zoom == Vector2.ONE and camera.offset == Vector2.ZERO)
	Settings.screen_effects = 1.0
	await _close()


## The boss is alone in his arena, and nobody is awake or near when a map starts.
func _check_packs() -> void:
	await _open()
	var level := _main.level
	var in_arena := 0
	var nearest := INF
	var fewest := 1000
	var hidden := 1000
	# Draugr stood in the arena of the first three, and one woke at once in the next two.
	for map_seed: int in [5, 45, 144, 226, 1342] + range(1, 25):
		_main.start_map(1, map_seed)
		fewest = mini(fewest, level.enemies.size())
		hidden = mini(hidden, level.ambushes.size())
		for enemy: Draugr in level.enemies:
			if enemy != level.boss:
				in_arena += int(level.map.in_arena(DungeonMap.to_cell(enemy.ground)))
				nearest = minf(nearest, enemy.ground.distance_to(_main.player.ground))
	_expect("the boss is alone in his arena", in_arena == 0)
	for depth: int in [1, 2]:
		_main.start_map(depth, 11)
		var packs: Array = []
		for enemy: Draugr in level.enemies:
			if not enemy.pack.is_empty() and not packs.has(enemy.pack):
				packs.append(enemy.pack)
		var small := packs.filter(func(pack: Array) -> bool: return pack.size() < Level.PACK_SIZE)
		_expect("small packs on map %d: %d of %d" % [depth, small.size(), packs.size()], small.size() == (Level.FIRST_PACKS if depth == 1 else 0))
		_expect("without an elite", not small.any(func(pack: Array) -> bool: return pack.any(func(enemy: Draugr) -> bool: return enemy.elite_name != "")))
	_expect("the start is safe, nearest enemy at %d" % nearest, nearest > Level.WAKE_RANGE + 150.0)
	_expect("every map has a crowd: %d or more" % fewest, fewest > 40)
	_expect("every map has ambushes: %d or more" % hidden, hidden >= 3)
	await _close()


## One draugr sees him and the whole pack comes. Others climb out of the ground.
func _check_swarm() -> void:
	await _open()
	# On the first map the nearest packs are smaller.
	_main.start_map(2, 11)
	var level := _main.level
	var player := _main.player
	# The nearest pack.
	var nearest := level.enemies[1]
	for enemy: Draugr in level.enemies:
		if enemy != level.boss and enemy.ground.distance_to(player.ground) < nearest.ground.distance_to(player.ground):
			nearest = enemy
	var pack: Array[Draugr] = nearest.pack.duplicate()
	pack.erase(nearest)
	pack.push_front(nearest)
	_expect("packs are big: %d" % pack.size(), pack.size() >= Level.PACK_SIZE)
	# Alone in sight, with the rest too far off to see him.
	var scout := pack[0]
	for i: int in range(1, pack.size()):
		_expect_quiet(pack[i].ground.distance_to(player.ground) > Level.WAKE_RANGE, "the pack starts out of sight")
	scout.ground = player.ground + Vector2(Level.WAKE_RANGE - 60.0, 0)
	if not level.map.has_line(scout.ground, player.ground):
		scout.ground = player.ground + Vector2(90, 0)
	var far: Array = pack.slice(1).map(func(enemy: Draugr) -> float: return enemy.ground.distance_to(player.ground))
	player.health = 1e6
	for i: int in 20:
		await process_frame
	_expect("the one who sees him howls", level.awake.has(scout) and level.actors.get_children().any(func(node: Node) -> bool: return node is Howl))
	_expect("the call takes time to reach the others", level.awake.size() < pack.size())
	for i: int in 280:
		await process_frame
	_expect("then the whole pack is awake", pack.all(func(enemy: Draugr) -> bool: return level.awake.has(enemy)))
	_expect("and only that pack", level.awake.size() == pack.size())
	var closer := 0
	for i: int in range(1, pack.size()):
		closer += int(pack[i].ground.distance_to(player.ground) < far[i - 1] - 60.0)
	_expect("and all of them come: %d of %d" % [closer, pack.size() - 1], closer == pack.size() - 1)

	_main.start_map(1, 11)
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var before := level.enemies.size()
	level.ambushes.assign([player.ground + Vector2(40, 0)])
	for i: int in 20:
		await process_frame
	var graves := level.actors.get_children().filter(func(node: Node) -> bool: return node is Grave)
	_expect("graves open around him: %d" % graves.size(), graves.size() >= 5 and level.ambushes.is_empty())
	_expect("never right under him", graves.all(func(grave: Grave) -> bool: return grave._ground.distance_to(player.ground) > 100.0))
	_expect("nobody is there without a warning", level.enemies.size() == before)
	for i: int in 110:
		await process_frame
	_expect("each lets out one draugr, awake", level.enemies.size() == before + graves.size() and level.awake.size() == graves.size())
	# A new map must not get the old one's dead.
	level.ambushes.assign([player.ground])
	for i: int in 15:
		await process_frame
	_main.start_map(1, 12)
	before = level.enemies.size()
	for i: int in 120:
		await process_frame
	_expect("graves stay on their own map", level.enemies.size() == before)
	await _close()


func _expect_quiet(passed: bool, what: String) -> void:
	if not passed:
		_expect(what, false)


## The dodge is quick, safe and limited, and a long run becomes a sprint.
func _check_dodge() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	for i: int in 40:
		await process_frame
	var way := Vector2.ZERO
	for i: int in 16:
		var ray := Vector2.from_angle(TAU * i / 16.0)
		if way == Vector2.ZERO and level.map.has_line(player.ground, player.ground + ray * 700.0):
			way = ray
	player.aim = player.ground + way * 300.0
	level.raise_draugr(player.ground + way * 90.0)
	var target := level.awake[0]
	target._speed = 0.0
	var from := player.ground
	var target_from := target.ground
	Input.action_press(&"dodge")
	await process_frame
	await process_frame
	_expect("a dodge starts at once, the way he looks", player.is_dodging() and way.dot(from.direction_to(player.ground)) > 0.99)
	player.take_damage(50.0)
	_expect("nothing hurts him in it", player.health == player.max_health())
	var seen_of_him := player._body.find_children("*", "Sprite2D", true, false).filter(func(piece: Node) -> bool: return (piece as Sprite2D).is_visible_in_tree()).size()
	_expect("it leaves an image behind, of all his pieces", seen_of_him > 3 and level.actors.get_children().any(func(node: Node) -> bool: return node is Ghost and node.get_child(0).get_child_count() == seen_of_him))
	_expect("and a streak in the air", level.actors.get_children().any(func(node: Node) -> bool: return node is DashTrail))
	for i: int in 30:
		await process_frame
	var length := from.distance_to(player.ground)
	_expect("it is long but not endless: %d" % length, length > 190.0 and length < 260.0 and not player.is_dodging())
	_expect("enemies in the way are pushed aside, unhurt", target.ground.distance_to(target_from) > 30.0 and target.health == target.max_health)
	_expect("he has his own colour again", _main.player._body.modulate == Color.WHITE)
	Input.action_release(&"dodge")
	await process_frame
	Input.action_press(&"dodge")
	await process_frame
	await process_frame
	_expect("he has only one", not player.is_dodging() and player.dodges < 1.0)
	Input.action_release(&"dodge")
	# Some of the time has passed already.
	for i: int in 180:
		await process_frame
	_expect("it is not back after 3 seconds", player.dodges < 1.0)
	for i: int in 60:
		await process_frame
	_expect("but after 4", player.dodges == 1.0)

	player.place(from)
	var speed := func() -> float: return player._velocity.length()
	_walk(way)
	await process_frame
	await process_frame
	var walking: float = speed.call()
	for i: int in 55:
		await process_frame
	_expect("a long run becomes a sprint", speed.call() > walking * 1.3 and player.sprint() == 1.0)
	player._cast(0)
	await process_frame
	await process_frame
	_expect("an attack ends it", is_equal_approx(speed.call(), walking))
	# Against walls all around, at a normal and at a very low frame rate.
	var thrown := 0
	var walls := 0
	for time: float in [STEP, 0.1]:
		for i: int in 32:
			player.place(from)
			player._dodge_way = Vector2.from_angle(TAU * i / 32.0)
			for step: int in 150:
				player._dodge_left = Player.DODGE_TIME
				var before := player.ground
				player._dodge(time)
				var moved := player.ground - before
				walls += int(moved.length() < 1.0)
				# Slipping off a corner may push him back a pixel or two.
				thrown += int(moved.length() > Player.DODGE_SPEED * (1.0 + Player.DODGE_BURST) * time + 1.0 or moved.dot(player._dodge_way) < -3.0)
				if moved.length() < 1.0:
					break
	_expect("dodges reach the walls: %d" % walls, walls > 20)
	_expect("and are never thrown about by them: %d" % thrown, thrown == 0)
	# Runs on against the last wall.
	player._dodge_left = 0.0
	player._run_time = 0.0
	_walk(player._dodge_way)
	for i: int in 70:
		await process_frame
	_expect("nobody sprints against a wall", player.sprint() < 0.1)
	_walk(way)
	player.place(from)
	for i: int in 60:
		await process_frame
	_expect("the view looks ahead", player.camera._ahead.length() > 20.0)
	_kill(player)
	for i: int in 200:
		await process_frame
	_expect("and comes back when he falls", player.camera._ahead.length() < 2.0)
	await _close()


## Using a skill shows its rune on the floor, and the bar tells when a slow one is ready again.
func _check_skill_bar() -> void:
	await _open()
	var player := _main.player
	var bar := _main.hud._skills
	# He has one skill: the first skill rune. A slow one goes there.
	player.inventory.bracer.sockets[0] = RuneLibrary.find(&"nifl")
	player.inventory.changed.emit()
	var skill := -1
	for i: int in player.skills.size():
		if player.skills[i].cooldown >= SkillBar.SLOW:
			skill = i
	_expect("there is a slow skill to test", skill >= 0)
	if skill < 0:
		await _close()
		return
	var id := player.skills[skill].rune.id
	await process_frame
	player._cast(skill)
	await process_frame
	await process_frame
	var marks := _main.level.actors.get_children().filter(func(child: Node) -> bool: return child is RuneMark)
	_expect("his rune burns on the floor, under enemy warnings", marks.size() == 1 and marks[0].z_index < -1)
	_expect("the skill kicks", bar._kicks[id] > 0.0 and bar._flashes[id] == 0.0)
	var flashed := 0.0
	for i: int in ceili(player.skills[skill].cooldown * 60.0) + 3:
		await process_frame
		if player.cooldowns[skill] > 0.0:
			flashed = maxf(flashed, bar._flashes[id])
	_expect("it flashes when ready, not before", flashed == 0.0 and bar._flashes[id] > 0.0)
	_expect("the rune on the floor is gone", not is_instance_valid(marks[0]))
	player._cast(skill)
	await process_frame
	var rune := player.inventory.bracer.sockets[1]
	player.inventory.bracer.sockets[1] = null
	player.inventory.changed.emit()
	await process_frame
	player.inventory.bracer.sockets[1] = rune
	player.inventory.changed.emit()
	await process_frame
	_expect("a rune put back doesn't flash", bar._flashes[id] == 0.0)
	player._cast(skill)
	await process_frame
	_main._begin_anew()
	for i: int in 5:
		await process_frame
	_expect("a new map doesn't flash", bar._flashes.values().max() == 0.0)
	await _close()


## The run is won, and 240 frames of it have gone by: she has come, and he is on his way or gone.
func _check_valkyrie() -> void:
	var player := _main.player
	var screen := _main.fall_screen
	_expect("there is no portal: a valkyrie comes for him, and nothing hurts him", player.last_scene is Valkyrie and _main.level.portal == null and player.won and screen.page.words == RunPage.WIN_WORDS and _main.hud.modulate.a == 0.0)
	player.take_damage(1000.0)
	player.fall_now("a check")
	_expect("not even the last hour", not player.is_dead())
	player.inventory.growth.waiting += 1
	_main._level_up()
	_expect("no level is offered any more", not _main.level_view.visible and not paused)
	player.inventory.growth.waiting -= 1
	await _press(&"use")
	for i: int in 60:
		await process_frame
	_expect("the page says what was won, and the mark is on fighting again", player.last_scene.is_done() and not player._body.visible and screen.page != null and screen.page._numbers[0][2] == "9 of 9" and screen.is_armed() and screen.buttons().size() == 2 and root.gui_get_focus_owner() == screen.buttons()[0] and not Sound.hushed)


## He lies dead in a bare run: the hands take him, the words stand, and then the page.
func _check_hands() -> void:
	var player := _main.player
	var screen := _main.fall_screen
	var hands := player.last_scene as HelsHands
	_expect("time all but stops, the music is out and nothing else is on the screen", Engine.time_scale < 0.2 and Sound.hushed and _main.hud.modulate.a == 0.0 and screen.page != null)
	await _press(&"skill_1")
	_expect("the key he fought with takes him nowhere", screen.page != null and screen.page.page_age() < 0.0 and hands._age < HelsHands.OPENS)
	while hands._age < 1.0:
		await process_frame
	_expect("the floor is open, and he is still seen", hands._open() == 1.0 and player._body.visible and hands._told == 2)
	await _press(&"move_left")
	_expect("nor does a key he runs with", screen.page.page_age() < 0.0)
	await _press(&"use")
	_expect("another takes him to the page, and no further", player.is_dead() and screen.page != null and screen.page.page_age() >= 0.0 and hands.is_done() and not player._body.visible and not screen.is_armed())
	for i: int in 60:
		await process_frame
	_expect("where the mark is on fighting again, and the music is back", screen.is_armed() and root.gui_get_focus_owner() == screen.buttons()[0] and screen.buttons()[0].text == "Fight again" and not Sound.hushed)


## Falling shows who did it and what was achieved, but never keeps the player from going again.
func _check_fall() -> void:
	await _open()
	_main.start_map(3, 11)
	var level := _main.level
	var player := _main.player
	var fall := _main.fall_screen.view
	for i: int in 5:
		level.raise_draugr(player.ground + Vector2(60, 0))
		level.awake.back().take_hit({&"physical": 1e9}, Vector2.ZERO)
	level.wake(level.boss)
	level.boss.health = level.boss.max_health * 0.231
	level.raise_draugr(player.ground + Vector2(40, 0))
	var elite: Draugr = level.awake.back()
	elite.make_elite(2)
	elite.damage = 1e9
	_main.player.health = 1.0
	for i: int in 200:
		await process_frame
		if player.is_dead():
			break
	_expect("the killer is named", fall._killer.begins_with("Slain by an Ancient Draugr") and fall._killer.contains("hurt you most") and fall._killer.ends_with("% of your health") and fall._title == "You fell at stage 3 of %d" % Run.LENGTH)
	_expect("the end is summed up: %s" % [fall._rows], fall._rows.map(func(row: Array) -> Array: return [row[1], row[2]]) == [[5, ""], [5, ""], [24, "%"], [2, ""], [0, ""], [0, ""]])
	level.kills += 10
	for i: int in 150:
		await process_frame
	_expect("rows come one by one, and what happens later doesn't count", fall._rows_heard == 6 and fall._rows[0][1] == 5 and fall._rows[3][2].contains("further than ever"))
	var screen: FallScreen = _main.fall_screen
	for i: int in 300:
		if screen.is_armed() and root.gui_get_focus_owner() != null:
			break
		await process_frame
	var ways := screen.buttons()
	await _press(&"bracer")
	var under_menu: bool = _main.bracer_screen.visible and not screen.is_armed() and root.gui_get_focus_owner() != ways[0] and ways[0].focus_mode == Control.FOCUS_NONE
	await _press(&"bracer")
	for i: int in 30:
		await process_frame
	_expect("under the bracer screen the ways on are no stops, so no key of its presses one; they are back when it closes", under_menu and not _main.bracer_screen.visible and screen.is_armed())
	_expect("then the ways on stand under it as buttons, the mark on the first, side by side and on the screen",
		screen.is_armed() and ways.size() == 2 and root.gui_get_focus_owner() == ways[0] and ways[0].text == "Back to the menu" and ways[1].text == "Hunt again at once"
		and screen.get_global_rect().encloses(ways[0].get_global_rect()) and screen.get_global_rect().encloses(ways[1].get_global_rect()) and ways[0].get_global_rect().end.x <= ways[1].get_global_rect().position.x)
	await _press(&"ui_right")
	var on_second: bool = root.gui_get_focus_owner() == ways[1]
	await _press(&"ui_left")
	await _press(&"ui_accept")
	await process_frame
	await process_frame
	_expect("the arrows walk them, and Enter on the first takes him to the start menu", on_second and _at_menu() and not paused)
	await _close_menu()
	await _open()
	level = _main.level
	player = _main.player
	fall = _main.fall_screen.view
	_main.start_map(3, 11)
	await process_frame
	player._grace_left = 0.0
	_kill(player)
	for i: int in 150:
		await process_frame
	_main._begin_anew()
	await process_frame
	player._grace_left = 0.0
	_kill(player)
	_expect("a new map starts a new count", fall._rows.size() == 4 and fall._rows[0][1] == 0 and fall._killer == "" and fall._age == 0.0)
	for i: int in 60:
		await process_frame
	var press := InputEventAction.new()
	press.action = &"use"
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	await process_frame
	_expect("he can go again before the rows are done", not player.is_dead() and fall._age < 1.5)
	# At this depth, rounding used to give 101.
	_main.start_map(20, 11)
	level.wake(level.boss)
	player._grace_left = 0.0
	_kill(player)
	_expect("an unhurt boss has 100% left", fall._rows.any(func(row: Array) -> bool: return String(row[0]).ends_with("health left") and row[1] == 100))
	await _close()


## Quick kills count up on the screen until the player takes too long.
func _check_kill_streak() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var view := _main.hud._streak
	var slay := func(kills: int) -> void:
		for i: int in kills:
			level.raise_draugr(_main.player.ground + Vector2(60, 0))
			level.awake.back().take_hit({&"physical": 1e9}, Vector2.ZERO)
		await process_frame
		await process_frame
	await slay.call(2)
	_expect("two kills are no streak", level.streak.count == 2 and not view.is_shown())
	var chimes := int(Sound.play_counts.get(&"streak", 0))
	await slay.call(9)
	_expect("eleven are", view.is_shown() and view._count == 11 and view._tier_pop > 0.0 and int(Sound.play_counts.get(&"streak", 0)) == chimes + 1)
	_main.toggle_bracer()
	for i: int in 400:
		await process_frame
	_expect("a streak waits while the game is paused", level.streak.count == 11)
	_main.toggle_bracer()
	for i: int in 320:
		await process_frame
	_expect("then it runs out", level.streak.count == 0 and _main.hud._messages.any(func(message: Array) -> bool: return message[0] == "Bloodlust: 11 kills in a row"))
	await slay.call(1)
	_expect("a new kill doesn't cut its end short", view.is_shown() and view._count == 11 and view._ended > 0.0)
	for i: int in 60:
		await process_frame
	_expect("and leaves the screen", not view.is_shown())
	await slay.call(11)
	_expect("the next streak reaches its tier anew", view._count == 12 and view._tier_pop > 0.0)
	_main._begin_anew()
	_expect("a new map ends it, but not in silence", level.streak.count == 0 and not view.is_shown()
		and _main.hud._messages.any(func(message: Array) -> bool: return message[0] == "Bloodlust: 12 kills in a row"))
	await _close()


## A portal pulls the player in, the view closes, and he drops onto the next map.
func _check_travel() -> void:
	await _open()
	var view: TravelView = _main.get_node("Interface/TravelView")
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	_expect("a new map opens from the dark", view.visible and view._hole() < 0.05)
	Input.action_press(&"move_right")
	var from := player.ground
	for i: int in 6:
		await process_frame
	Input.action_release(&"move_right")
	_expect("he moves at once while he drops in", player.ground.x > from.x + 10.0 and player._body.position.y < -100.0)
	for i: int in 60:
		await process_frame
	_expect("then stands in a clear view", not view.visible and player._body.position.y > -5.0 and Sound.play_counts.has(&"land"))
	level.portal = Portal.create(level, player.ground + Vector2(20, 0))
	level.portal._armed = true
	level.portal._age = Portal.DELAY
	level.add_effect(level.portal)
	var portal := level.portal
	var path := "user://playtest_travel_%d.json" % OS.get_process_id()
	_main.save_path = path
	player.take_damage(1.0)
	player._grace_left = 0.0
	for i: int in 200:
		await process_frame
		if portal.is_taking():
			break
	_kill(player)
	_expect("he is safe from the moment the portal has him", portal.taken_share() == 0.0 and not player.is_dead())
	_expect("leaving the game on the way keeps the cleared map", SaveFile.peek_depth(path) == 2)
	for i: int in 200:
		await process_frame
		if portal.taken_share() > 0.8:
			break
	_expect("the portal pulls him in and the view closes", player.ground.distance_to(portal.ground) < 1.0 and player._body.scale.y < 1.3 and view.visible and view._hole() < 0.3)
	_expect("no trace of the last hit", player._body.modulate.b > 2.0)
	_main.toggle_bracer()
	for i: int in 60:
		await process_frame
	_expect("the journey waits while the game is paused", level.depth == 1)
	_main.toggle_bracer()
	for i: int in 60:
		if _main._next_stage == 2:
			break
		await process_frame
	var way_on: MapTableView = _main.map_view
	_expect("the portal leaves him before three doors", not level.is_home and _main._next_stage == 2 and way_on.visible)
	_expect("and the next stage is saved", SaveFile.peek_depth(path) == 2)
	# Home by hand, not through a door: the checks after this one count on the dice as they fall this way.
	_main._next_stage = 0
	way_on.close()
	_main.go_home(2)
	_expect("wherever he goes next, he stands free", level.depth == 2 and level.portal == null and not player._taken)
	_main.save_path = ""
	DirAccess.remove_absolute(path)
	for i: int in 60:
		await process_frame
	_expect("whole again", not view.visible and is_equal_approx(player.self_modulate.a, 1.0) and player._body.modulate == Color.WHITE and absf(player._body.rotation) < 0.2)
	_main._begin_anew()
	_expect("after a hunt no stage stands, and the next is the first", level.is_home and level.depth == 1)
	await process_frame
	_kill(player)
	for i: int in 30:
		await process_frame
	_expect("dying in the drop leaves him on the ground", player.is_dead() and player._body.position.y > -5.0)
	await _close()


## Enemies coil before they strike and lunge when they do.
func _check_enemy_attacks() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var claws := func() -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Claw)
	level.raise_draugr(player.ground + Vector2(40, 0))
	var enemy := level.awake[0]
	# Runs until that state, and returns how far the body went to the right and to the left.
	var until := func(state: Draugr.State) -> Vector2:
		var went := Vector2.ZERO
		for i: int in 200:
			if enemy._state == state:
				break
			went = Vector2(maxf(went.x, enemy._body.position.x), minf(went.y, enemy._body.position.x))
			await process_frame
		return went
	await until.call(Draugr.State.WINDUP)
	# The player is to the left, so coiling moves the body right.
	var went: Vector2 = await until.call(Draugr.State.RECOVER)
	_expect("a draugr coils before it strikes", went.x > 8.0)
	_expect("the strike lands at the end of its lunge", enemy._body.position.x < -12.0)
	_expect("its claws leave marks", claws.call().size() == 1 and claws.call()[0]._color == Claw.BLOOD)
	await until.call(Draugr.State.CHASE)
	_expect("then it stands where it is", enemy._body.position.length() < 0.01 and claws.call().is_empty())
	await until.call(Draugr.State.WINDUP)
	player.place(player.ground + Vector2(-90, 0))
	await until.call(Draugr.State.RECOVER)
	_expect("a dodged strike draws no blood", claws.call()[0]._color == Claw.MISS)
	enemy.make_elite(1)
	await until.call(Draugr.State.WINDUP)
	player.health = player.max_health()
	await until.call(Draugr.State.RECOVER)
	_expect("an elite's hit freezes the lunge, not the coil", Engine.time_scale < 0.5 and enemy._thrust() > 0.9 and claws.call().back()._color == Claw.BLOOD)
	var reached := enemy._body.position.x
	enemy.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	var corpse: Corpse = level.actors.get_children().filter(func(node: Node) -> bool: return node is Corpse).back()
	_expect("a body falls from where it lunged", reached < -12.0 and corpse._pivot.position.x == reached)
	player._grace_left = 100.0
	var boss := level.boss as Jarl
	level.wake(boss)
	for leap: bool in [false, true]:
		boss._begin_attack(Jarl.Attack.LEAP if leap else Jarl.Attack.SLAM)
		var least := INF
		var most := 0.0
		for i: int in 200:
			if boss._state != Draugr.State.WINDUP:
				break
			await process_frame
			if boss._roar_left <= 0.0:
				least = minf(least, boss._body.scale.y / boss._full_scale.y)
				most = maxf(most, boss._body.scale.y / boss._full_scale.y)
		_expect("the boss %s" % ("crouches, then leaps" if leap else "rears up before a slam"), most > 1.1 and (least < 0.85 or not leap))
		_expect("the landing squashes him", boss._body.scale.y < boss._full_scale.y * 0.85 and boss._body.position.y == 0.0)
	await _close()


## The viking's body has weight, but his feet obey at once.
func _check_viking_moves() -> void:
	await _open()
	_main.start_map(1, 11)
	for enemy: Draugr in _main.level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var player := _main.player
	var body := player._body
	var puffs := func() -> int: return _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Dust).size()
	var wait := func(frames: int) -> void:
		for i: int in frames:
			await process_frame
	# Until he has landed and the dust is gone.
	await wait.call(90)
	var start := player.ground
	Input.action_press(&"move_right")
	await wait.call(2)
	_expect("he sets off at full speed", player.ground.x - start.x > Player.SPEED / 60.0 * 2.0 * 0.95)
	_expect("setting off kicks up extra dust", puffs.call() == 2)
	await wait.call(28)
	_expect("he leans into the run", body._lean > 0.08)
	var before: int = puffs.call()
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	await wait.call(1)
	_expect("a sharp turn kicks up dust", puffs.call() > before)
	Input.action_release(&"move_left")
	var stopped := player.ground
	await wait.call(60)
	_expect("he slides a little and settles", player.ground.distance_to(stopped) > 5.0 and player.ground.distance_to(stopped) < 30.0 and absf(body._lean) < 0.005 and absf(body._stretch) < 0.005)
	for shape: Rune.Shape in Player.CAST_SOUNDS:
		body.swing(shape, Vector2.RIGHT)
		var most := 0.0
		for i: int in 60:
			await process_frame
			most = maxf(most, absf(body._stretch))
		_expect("attack %d moves the whole body and settles: %.2f" % [shape, most], most > 0.03 and most < 0.3 and body._lunge.length() < 0.1 and absf(body._stretch) < 0.005)
	body.swing(Rune.Shape.SLAM, Vector2.RIGHT)
	await wait.call(4)
	_kill(player)
	_expect("he falls flat, not squashed", is_equal_approx(body.rotation, PI / 2.0) and body.position == Vector2.ZERO and is_equal_approx(absf(body.scale.x), body.scale.y))
	_main._begin_anew()
	await wait.call(3)
	_expect("he gets up without a trace of it", body.modulate == Color.WHITE and absf(body.rotation) < 0.01)
	# From behind he is turned about, so the bracer changes sides: his legs once ran the other way with it.
	var astray: Array[Vector2] = []
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]:
		var runner: VikingBody = (load("res://scenes/viking_body.tscn") as PackedScene).instantiate()
		root.add_child(runner)
		for i: int in 40:
			runner.animate(STEP, way.normalized(), way.normalized())
		if runner._legs.global_transform.x.x * way.x <= 0.0 or runner._from_behind != (way.y < 0.0):
			astray.append(way)
		runner.free()
	_expect("his legs run the way he goes, seen from behind too: %s" % [astray], astray.is_empty())
	# His scarf once shook: the longer he had lived, the wilder.
	var old: VikingBody = (load("res://scenes/viking_body.tscn") as PackedScene).instantiate()
	root.add_child(old)
	old._time = 600.0
	var wildest := 0.0
	for i: int in 120:
		var tail: float = old._pieces[&"scarf_b"].rotation
		old.animate(STEP, Vector2.RIGHT * (0.9 + 0.1 * sin(i * 0.7)), Vector2.RIGHT)
		wildest = maxf(wildest, absf(old._pieces[&"scarf_b"].rotation - tail))
	old.free()
	_expect("his scarf waves, it does not shake: %.2f in a frame at most" % wildest, wildest > 0.01 and wildest < 0.1)
	await _close()


## Every map has torches, but never more lights than the renderer takes on the floor.
func _check_torches() -> void:
	await _open()
	var level := _main.level
	var fewest := 1000
	var cold_everywhere := true
	# On map 58 the other torches used to crowd out the boss's.
	for map_seed: int in [1, 2, 3, 4, 58]:
		_main.start_map(1, map_seed)
		fewest = mini(fewest, level.torches.size())
		cold_everywhere = cold_everywhere and level.torches.any(func(torch: Torch) -> bool: return torch._color == Torch.COLD_FIRE)
	_expect("every map has torches: %d or more" % fewest, fewest >= 12)
	_expect("every boss room has cold fire", cold_everywhere)
	var most := 0
	var lit_beside := true
	# A map is wide: out in the open no torch is in view, and none has to shine.
	var beside := 0
	for spot: Vector2i in level.map.spread_spots(10, 10.0, 0, RandomNumberGenerator.new()):
		_main.player.place(DungeonMap.to_ground(Vector2(spot)))
		_main.player._grace_left = 100.0
		for i: int in 45:
			await process_frame
		most = maxi(most, level.torches.filter(func(torch: Torch) -> bool: return torch._light.enabled).size())
		var in_view := level.torches.filter(func(torch: Torch) -> bool: return torch.visible)
		beside += int(not in_view.is_empty())
		lit_beside = lit_beside and (in_view.is_empty() or in_view.any(func(torch: Torch) -> bool: return torch._strength == 1.0))
	_expect("torches near the player shine: %d at most, at %d spots" % [most, beside], lit_beside and beside > 0 and most <= 15)
	var mist: ColorRect = _main.get_node("Level/Ambience")._mist
	var covered := true
	var before := root.size
	for shape: Vector2i in [Vector2i(1720, 720), Vector2i(1024, 768), before]:
		root.size = shape
		for i: int in 3:
			await process_frame
		var seen := root.get_canvas_transform().affine_inverse() * root.get_visible_rect()
		covered = covered and mist.get_global_rect().encloses(seen)
	_expect("mist fills the view in any window", covered)
	await _close()


func _check_title() -> void:
	var path := "user://playtest_title_%d.json" % OS.get_process_id()
	Settings.path = "user://playtest_settings_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(Settings.path)
	await _open_title(path)
	_expect("title music plays", Sound.music_playing == &"title" and Sound._node._music != null and Sound._node._music.playing)
	_expect("no Continue without a save", not _has_button("Continue"))
	for i: int in 240:
		await process_frame
	await _screenshot("title_first")

	await _choose("Settings")
	await _choose("Damage numbers")
	await _choose("V-Sync")
	await _screenshot("title_settings")
	var file := ConfigFile.new()
	file.load(Settings.path)
	_expect("settings are saved", file.get_value("game", "damage_numbers") == false and file.get_value("video", "vsync") == false and file.has_section_key("game", "auto_fire"))
	Settings.damage_numbers = true
	Settings._loaded = false
	Settings.load_once()
	_expect("settings are read back", not Settings.damage_numbers)
	await _choose("Back")

	await process_frame
	_expect("the first page is two rows under the gate, not a list", _main_menu_page() == null and ["New hunt", "Bare run", "Sparring", "Upgrades", "Runes", "Collection", "Settings", "Quit"].all(_has_button))
	await _check_menu_rows()
	# The lists are the pages opened from it. Sparring has plain rows, and starts on its first.
	SparMenu.last = 0
	await _choose("Sparring")
	await process_frame
	var page := _main_menu_page()
	var buttons := page.find_children("*", "Button", false, false)
	var first := buttons[0] as Button
	var margin := func(button: Button) -> float: return button.get_theme_stylebox(&"normal").content_margin_left
	_expect("rows come in one after another", first.modulate.a > (buttons[2] as Control).modulate.a and margin.call(first) > MenuList.MARGIN + MenuList.STEP)
	for i: int in 60:
		await process_frame
	_expect("only the chosen button steps out", margin.call(first) > MenuList.MARGIN + 13.0 and is_equal_approx(margin.call(buttons[1]), MenuList.MARGIN)
		and (buttons[2] as Control).modulate.a == 1.0)
	var redraws := [0]
	first.draw.connect(func() -> void: redraws[0] += 1)
	for i: int in 20:
		await process_frame
	_expect("a still menu draws nothing anew", redraws[0] == 0)
	# Not drawn as a box on the title: its alpha is how brightly the chosen row is marked.
	var highlight := first.get_theme_stylebox(&"focus") as StyleBoxFlat
	page._flashes[first] = 1.0
	await process_frame
	_expect("a press lights the button up", highlight.bg_color.a > 0.4)
	await _choose("Back")
	await process_frame
	_expect("back from a page, the row is there again, on the choice it was left at", (root.gui_get_focus_owner() as Button).text == "Sparring")
	await _check_lightning()
	(root.find_children("*", "Button", true, false).filter(func(button: Node) -> bool: return (button as Button).text == "New hunt")[0] as Button).grab_focus()
	await process_frame

	# Keys only.
	await _press(&"ui_accept")
	var art := (root.find_children("*", "Title", true, false).back() as Title)._art
	for i: int in 15:
		await process_frame
	_expect("the picture rushes the gate, under lightning", art.zoom() > 1.0 and art._light() > 0.0 and not _has_button("New hunt"))
	_main = await _wait_for_main()
	await process_frame
	_expect("New hunt opens the hunt's map at once, with the keyboard", _main != null and _main.level.is_home and _main.level.depth == 1 and _main.map_view.visible and paused)
	await _press(&"ui_cancel")
	await process_frame
	_expect("Esc on it leads back to the menu, and no hunt is begun", _at_menu() and not paused and not _has_button("Continue"))
	await _choose("New hunt")
	_main = await _wait_for_main()
	await process_frame
	await _press(&"ui_accept")
	await process_frame
	_expect("Enter on it is the first stage of the hunt", not _main.level.is_home and _main.level.depth == 1 and not paused and not _main.map_view.visible and _main.player.inventory.hunt_path.size() == 1)
	_main.shows_way = false
	_main.start_map(1)
	var number := DamageNumber.create(Vector2.ZERO, 5.0, Color.WHITE)
	_expect("dungeon music takes over", Sound.music_playing == &"dungeon")
	_expect("hidden damage numbers stay hidden", not number.visible)
	number.free()
	_main.start_map(3)
	_main.player.inventory.stow(Loot.of(Loot.Kind.EMBER))
	await _press(&"ui_cancel")
	_expect("Esc pauses", paused and _main.pause_menu.visible)
	await _screenshot("pause")
	await _press(&"bracer")
	_expect("bracer stays shut while paused", not _main.bracer_screen.visible)
	await _choose("Settings")
	var before := _main._darkness.color
	for slider: Node in root.find_children("*", "HSlider", true, false):
		if (slider as HSlider).is_visible_in_tree():
			(slider as HSlider).value = 1.0
	_expect("volume sliders reach the mixer", Sound.play_counts.has(&"ui_press")
		and is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")), Sound.BOOST))
	_expect("dungeon light changes at once", _main._darkness.color != before)
	await _choose("Controls")
	_expect("settings lead to what the keys do", not root.find_children("*", "ControlsMenu", true, false).is_empty() and _has_button("Back") and not _has_button("Controls"))
	await _press(&"ui_cancel")
	_expect("Esc leaves the controls for settings", paused and _has_button("Controls"))
	await _press(&"ui_cancel")
	_expect("Esc leaves settings first", paused and _has_button("Continue"))
	await _press(&"ui_cancel")
	_expect("Esc resumes", not paused and not _main.pause_menu.visible)
	await _press(&"bracer")
	await _press(&"ui_cancel")
	_expect("Esc closes the bracer", not paused and not _main.bracer_screen.visible)
	await _press(&"ui_cancel")
	await _choose("Save and leave")
	await process_frame
	_expect("title music returns", Sound.music_playing == &"title")
	_expect("leaving shows the title, unpaused", not paused and _has_button("Continue") and _note_shown("Stage 3"))

	await _choose("New hunt")
	for i: int in 30:
		await process_frame
	await _screenshot("title_confirm")
	await _choose("Keep my hunt")
	_expect("keeping the hunt keeps it", SaveFile.peek_depth(path) == 3 and _has_button("Continue"))
	for i: int in 220:
		await process_frame
	await _screenshot("title_continue")
	await _choose("Continue")
	_main = await _wait_for_main()
	_expect("Continue restores the game", _main != null and _main.level.depth == 3 and _orbs(Orb.Kind.EMBER) == 1)
	await process_frame
	_expect("on the hunt's map, where he left it", _main.map_view.visible and _main.level.is_home and paused)
	_main.map_view._open_nodes()[0].pressed.emit()
	await process_frame
	var plain_stage := not _main._offers.any(func(offer: MapOffer) -> bool: return offer.site)
	_expect("and he may make ready before the stage he takes", _main._readying or not _main.level.is_home or not plain_stage)
	_main.leave()
	await process_frame
	var scene := (root.find_children("*", "Title", true, false).back() as Title)._art
	var chosen := func(text: String) -> void:
		for button: Node in root.find_children("*", "Button", true, false):
			if (button as Button).text == text and (button as Button).is_visible_in_tree():
				(button as Button).grab_focus()
		for i: int in 40:
			await process_frame
	await chosen.call("Quit")
	_expect("about to quit, the doors slam and he turns to you", scene.mood() == TitleGate.Mood.LEAVE and scene._open < 0.1 and scene._slammed and not scene._viking._from_behind)
	await chosen.call("Continue")
	for i: int in 30:
		await process_frame
	_expect("a row that starts the hunt opens the doors", scene.mood() == TitleGate.Mood.READY and scene._open > 0.4)
	for i: int in 260:
		await process_frame
	_expect("and wait there, and what is inside comes to look", scene._shade > 0.5 and scene._roared)
	await chosen.call("Sparring")
	_expect("on the sparring row he practises", scene.mood() == TitleGate.Mood.SPAR and scene._strokes == 1 and scene._shade < 0.5)
	for i: int in int(TitleGate.STROKE_REST * 60.0) + 5:
		await process_frame
	_expect("and again while the row stays chosen", scene._strokes >= 2)
	await chosen.call("Settings")
	var strokes := scene._strokes
	for i: int in 150:
		await process_frame
	_expect("another row ends the practice, and lights the marks round the doorway", scene._strokes == strokes and scene._marks == 1.0)
	await _choose("New hunt")
	_expect("another page calms the picture", scene.mood() == TitleGate.Mood.CALM)
	_expect("the warning says what would be lost, and starts on the safe row", _note_shown("Stage %d" % SaveFile.peek_depth(path)) and (root.gui_get_focus_owner() as Button).text == "Keep my hunt")
	var runs_before: int = _read(path).records["runs"]
	await _choose("Give it up")
	_main = await _wait_for_main()
	_expect("a new hunt starts at the first stage with nothing from the last, which counts as a hunt", _main != null and _main.level.depth == 1 and _orbs(Orb.Kind.EMBER) == 0 and _main.player.inventory.records["runs"] == runs_before + 1)
	_main.leave()
	await process_frame
	await _choose("Settings")
	await _choose("Delete my progress")
	_expect("deleting asks first, on the safe row", (root.gui_get_focus_owner() as Button).text == "Keep it" and FileAccess.file_exists(path))
	await _choose("Keep it")
	_expect("which leads back", _has_button("Delete my progress") and FileAccess.file_exists(path))
	await _choose("Delete my progress")
	await _choose("Delete it")
	_expect("the old progress is set aside, not destroyed", not FileAccess.file_exists(path) and FileAccess.file_exists(path + Title.OLD) and _has_button("New hunt") and not _has_button("Continue"))
	await _choose("Settings")
	_expect("and with nothing to delete the row is gone", not _has_button("Delete my progress"))
	await _close_menu()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + Title.OLD)
	# The game the title starts keeps a log of its hunts beside its save.
	DirAccess.remove_absolute(RunLog.beside(path))
	DirAccess.remove_absolute(Settings.path)


func _read(path: String) -> Inventory:
	var bag := Inventory.new()
	SaveFile.read(path, bag)
	return bag


## The two rows of the menu by keys alone: along a row and round it, and across to the nearest of the other.
func _check_menu_rows() -> void:
	(root.find_children("*", "Button", true, false).filter(func(button: Node) -> bool: return (button as Button).text == "New hunt")[0] as Button).grab_focus()
	var on := func() -> String: return (root.gui_get_focus_owner() as Button).text
	var walked: Array[String] = [on.call()]
	for step: StringName in [&"ui_right", &"ui_right", &"ui_right", &"ui_left", &"ui_down", &"ui_down", &"ui_up"]:
		await _press(step)
		walked.append(on.call())
	_expect("the keys walk both rows: %s" % [walked], walked.slice(0, 5) == (["New hunt", "Bare run", "Sparring", "New hunt", "Sparring"] as Array[String])
		and walked[5] in ["Collection", "Settings"] and walked[6] == "Sparring" and walked[7] == walked[5])
	await _press(&"ui_up")
	await _press(&"ui_right")


## The menu's pages: what he spends and chooses there is saved, and the collection shows what he has found.
func _check_menu_pages() -> void:
	var path := "user://playtest_pages_%d.json" % OS.get_process_id()
	var first := Inventory.new()
	first.take_trophy(1)
	first.renown = Inventory.SKILL_PRICE
	first.found.append(14)
	first.seen.append(&"whetstone")
	SaveFile.write(path, first, 1)
	await _open_title(path)
	await _choose("Runes")
	await process_frame
	var stone := root.find_children("*", "RuneStoneView", true, false)[0] as RuneStoneView
	var bag := stone.inventory
	_expect("the page lists the runes he does not know", stone.visible and bag.known.size() == RuneLibrary.STARTING.size()
		and stone._shown.size() == RuneLibrary.all().size() - RuneLibrary.STARTING.size()
		and stone._done.stops().size() == 1 and stone.content.get_global_rect().encloses(stone._done.get_global_rect()))
	await process_frame
	# With the price of a skill every rune can be carved, so every row is a stop.
	var stone_left := stone._menu.stops()
	var stone_right: Array[Control] = stone._menu2.stops() if stone._menu2 != null else ([] as Array[Control])
	_expect("on the stone's two columns down stays in the column, right crosses to the row beside, and the last row of each leads to Done",
		stone_right.size() >= 2 and stone_left.size() >= 2
		and stone_right[0].get_node(stone_right[0].focus_neighbor_bottom) == stone_right[1]
		and stone_left[1].get_node(stone_left[1].focus_neighbor_right) == stone_right[1]
		and stone_right[1].get_node(stone_right[1].focus_neighbor_left) == stone_left[1]
		and stone_left[-1].get_node(stone_left[-1].focus_neighbor_bottom) == stone._done.stops()[0]
		and stone_right[-1].get_node(stone_right[-1].focus_neighbor_bottom) == stone._done.stops()[0])
	await _choose(RuneStoneView.text_of(RuneLibrary.find(&"nifl"), stone._menu2 != null))
	var pool_ids := func() -> Array: return RuneLibrary.pool().map(func(rune: Rune) -> StringName: return rune.id)
	_expect("renown carves a skill rune: it joins the row he chooses his main rune from, and no hunt turns it up while another is his main rune",
		bag.known.has(&"nifl") and bag.renown == 0 and stone._main_of.values().any(func(rune: Rune) -> bool: return rune.id == &"nifl")
		and not pool_ids.call().has(&"nifl") and not pool_ids.call().has(&"oath"))
	var frost_pick: Button = stone._main_of.keys().filter(func(pick: Button) -> bool: return stone._main_of[pick].id == &"nifl")[0]
	frost_pick.grab_focus()
	await process_frame
	var frost_says: String = stone._card._text.text
	frost_pick.pressed.emit()
	await process_frame
	var frost_pool: Array = pool_ids.call()
	_expect("a click on a known skill rune makes it his main rune: the bracer holds it, and a hunt turns up it and the supports that feed it, no other skill: %s" % [frost_pool],
		frost_says.contains("Click to make it your main rune") and bag.main_rune == &"nifl" and bag.bracer.main_rune().id == &"nifl" and RuneLibrary.main == &"nifl"
		and frost_pool.has(&"nifl") and frost_pool.has(&"reach") and not frost_pool.has(&"mjolnir") and not frost_pool.has(&"jotunn") and not frost_pool.has(&"splinter"))
	await _screenshot("home_main_rune")
	bag.choose_main(&"mjolnir")
	stone._refresh()
	await process_frame
	await _press(&"ui_cancel")
	await process_frame
	var kept := _read(path)
	_expect("Esc leaves for the menu, and what he carved and chose is saved", _has_button("Collection") and not ScreenFrame.any_open() and not paused and kept.known.has(&"nifl") and kept.renown == 0 and kept.main_rune == &"mjolnir")

	await _choose("Collection")
	await process_frame
	var shelf := root.find_children("*", "CollectionView", true, false)[0] as CollectionView
	var things := shelf.content.get_children().filter(func(child: Node) -> bool: return child is CollectionView.Thing)
	_expect("the collection has every boss, artifact, rune and joined gift, all inside the page: %d" % things.size(),
		things.size() == Level.END_TITLES.size() + CollectionView.artifacts().size() + RuneLibrary.all().size() + Blessings.JOINED.size()
		and things.all(func(thing: Control) -> bool: return shelf.content.get_global_rect().encloses(thing.get_global_rect()) and not thing.get_global_rect().intersects(shelf._done.get_global_rect())))
	_expect("and only what he has slain, held or carved is lit", things.filter(func(thing: CollectionView.Thing) -> bool: return thing.lit).size() == 1 + 1 + bag.known.size() + 1)
	var reached := {}
	var at_line := shelf._done as Control
	for line: int in shelf._lines.size():
		await _press(&"ui_down")
		at_line = root.gui_get_focus_owner()
		reached[at_line] = true
		await _press(&"ui_right")
		await _press(&"ui_left")
		reached[root.gui_get_focus_owner()] = true
	_expect("the keys reach every line of it and come round to Done", reached.size() == shelf._lines.size() and root.gui_get_focus_owner() == shelf._done)
	var unseen := things.filter(func(thing: CollectionView.Thing) -> bool: return not thing.lit)
	(unseen[2] as Control).grab_focus()
	await process_frame
	_expect("one not found says so and keeps its name to itself", shelf._card.visible and shelf._card._text.text.contains("Chests, bosses"))
	await _screenshot("title_collection")
	await _press(&"ui_cancel")
	await process_frame
	_expect("Esc leaves for the menu", _has_button("Collection") and not ScreenFrame.any_open())
	await _close_menu()

	# On a hunt the bracer holds the skill it began with.
	first.known.append(&"nifl")
	SaveFile.write(path, first, 3)
	await _open_title(path)
	await _choose("Runes")
	await process_frame
	stone = root.find_children("*", "RuneStoneView", true, false)[0] as RuneStoneView
	var other: Button = stone._main_of.keys().filter(func(pick: Button) -> bool: return stone._main_of[pick].id == &"nifl")[0]
	other.grab_focus()
	await process_frame
	var refusal: bool = stone._card._text.text.contains("once this hunt is over")
	other.pressed.emit()
	await process_frame
	_expect("while a hunt is under way the main rune stands, and the page says why", refusal and stone.inventory.main_rune == &"mjolnir" and _read(path).main_rune == &"mjolnir")
	await _press(&"ui_cancel")
	await _close_menu()
	DirAccess.remove_absolute(path)


## Pressing during natural lightning must not add up to more than three flashes.
func _check_lightning() -> void:
	var art := (root.find_children("*", "Title", true, false).back() as Title)._art
	var peaks := func(press_at: int) -> int:
		art._flash = 1.0
		art._glow = 0.0
		var count := 1
		var last := 1.0
		var rising := false
		for i: int in 60:
			if i == press_at:
				art.strike()
			art._process(1.0 / 60.0)
			var light := art._light()
			if rising and light < last:
				count += 1
			rising = light > last
			last = light
		return count
	var counts := range(0, 60, 3).map(peaks)
	_expect("at most three flashes a second, whenever he presses: %s" % [counts], counts.max() <= 3)
	art._flash = 0.0
	art._glow = 0.0
	art.strike()
	_expect("starting a game brings lightning", art._light() > 0.0)
	art._glow = 0.0


func _main_menu_page() -> MenuList:
	return (root.find_children("*", "Title", true, false).back() as Title)._page


func _check_save() -> void:
	# Its own file, since several runs may be going at once.
	var path := "user://playtest_save_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	await _open(path)
	var bag := _main.player.inventory
	_expect("new game starts at depth 1", _main.level.is_home and _main.level.depth == 1 and bag.owned_runes().size() == 1)
	_main.start_map(4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	bag.slots[bag.slots.find(null)] = BracerForge.roll(Bracer.Rarity.MYTHIC, 4, rng)
	bag.replace_with(Loot.of_bracer(BracerForge.roll(Bracer.Rarity.RARE, 4, rng)))
	bag.bracer.sockets[bag.bracer.first_empty()] = RuneLibrary.find(&"nifl")
	bag.stow(Loot.of(Loot.Kind.EMBER))
	# What lies loose is not carried over: there is no bag. The bracer, its runes and the orbs are.
	var before := str(([bag.bracer] + bag.slots.map(func(item: RefCounted) -> RefCounted: return item as Orb)).map(SaveFile._pack_item))
	await _close()

	await _open(path)
	_expect("relaunch restores depth, the bracer with its runes and the orbs, and leaves loose gear behind", _fingerprint() == before and _main.level.depth == 4)
	# Two skill runes were saved in the bracer. Both are still there, and the first is the one he casts.
	_expect("saved runes are in the bracer and the first skill is his", _main.player.skills.size() == 1 and _main.player.skills[0].rune == _main.player.inventory.bracer.main_rune()
		and _main.player.inventory.bracer.sockets.filter(func(rune: Rune) -> bool: return rune != null and rune.is_skill()).size() == 2 and _main.player.health == _main.player.max_health())
	await _close()

	var odd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	odd["slots"][0] = {"orb": 0, "slot": 0, "title": "Odd", "rarity": 1, "mods": []}
	var short: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	short["slots"] = [null]
	for text: String in [JSON.stringify(odd), JSON.stringify(short), "{ half a fi", "[]", "{\"version\": 1, \"depth\": 3}",
			FileAccess.get_file_as_string(path).replace("\"socket_count\": ", "\"socket_count\": 9")]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		await _open(path)
		var kept := ""
		for name: String in DirAccess.get_files_at("user://"):
			if name.begins_with(path.get_file() + ".broken-"):
				kept = FileAccess.get_file_as_string("user://" + name)
				DirAccess.remove_absolute("user://" + name)
		_expect("damaged save is kept aside, new game starts", kept == text and _main.level.depth == 1)
		await _close()
		if text == "[]":
			await _open(path)
			_expect("game after a damaged save can be saved", _main.level.depth == 1)
			_main.start_map(4)
			await _close()
	DirAccess.remove_absolute(path)


## The way around: the hunt's map, a stage, the doors after it, and the start menu when a hunt is over.
func _check_home() -> void:
	var path := "user://playtest_home_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	await _open(path)
	var level := _main.level
	var player := _main.player
	_expect("before a hunt no stage stands, and nothing waits", level.is_home and level.enemies.is_empty() and level.ambushes.is_empty() and level.props.is_empty() and level.portal == null)
	_main._step_back()
	_expect("there is nothing to give up before a hunt", _main.pause_menu.visible and not _has_button("Give up"))
	await _press(&"ui_cancel")
	await _open_way()
	var table: MapTableView = _main.map_view
	_expect("the hunt's map opens and pauses", table.visible and paused and table._cards.size() == 3)
	var pictured := 0
	for card: Button in table._cards:
		for child: Node in card.get_children():
			if child is BiomePicture and Rect2(Vector2.ZERO, card.size).encloses((child as BiomePicture).get_rect()):
				pictured += 1
	_expect("every card shows a picture of its place, inside the card", pictured == 3)
	_expect("no map is counted up before a hunt", not _main.hud._clear.is_shown())
	var deeds := _main.player.inventory.deeds
	var tagged := table._cards.filter(func(card: Button) -> bool: return card.has_node("DeedTag")).size()
	_expect("three deeds wait on it, and %d of the maps count for one" % tagged, deeds.active.size() == 3 and tagged >= 2)
	var purse := _main.player.inventory.gold
	var slay := deeds.active[0]
	for i: int in slay.need:
		deeds.killed()
	_expect("a deed pays its renown the moment it is done, and no gold", slay.is_done() and _main.player.inventory.gold == purse and _main.player.inventory.renown == slay.renown and slay.renown > 0)
	_main.player.inventory.renown = 0
	slay.have = 0
	await _press(&"bracer")
	_expect("the bracer stays shut meanwhile", not _main.bracer_screen.visible)
	await _screenshot("home_maps")
	var offer := _main._offers[2]
	await _click(table._cards[2])
	_expect("a choice is the first stage at once", not table.visible and not paused and not level.is_home and level.offer == offer and offer.dangers.size() == 2 and level.depth == 1 and not level.enemies.is_empty())
	_expect("the first stage is not a cleared one", SaveFile.peek_depth(path) == 1)

	level.wake(level.boss)
	player._grace_left = 100.0
	# No prize of the room's own here: a rune or an artifact handed to him would change the numbers checked below.
	level.offer.reward = MapOffer.Reward.NONE
	level.boss.take_hit({&"physical": 1e9}, Vector2.ZERO)
	level.portal._age = Portal.DELAY
	await _enter_portal()
	var doors: MapTableView = _main.map_view
	_expect("a cleared map leads to three doors, and the next stage is saved", not level.is_home and doors.visible and paused and _main._next_stage == 2 and SaveFile.peek_depth(path) == 2)
	doors.close()
	await process_frame
	await process_frame
	_expect("he cannot back out of choosing", doors.visible and paused)
	var door_prize := _main._offers[0].reward
	player.health = 40.0
	doors._cards[0].pressed.emit()
	await process_frame
	var gift_cards := _main.blessing_view._cards
	_expect("behind the door the gods offer three gifts, and Esc does not refuse them", _main.blessing_view.visible and paused and gift_cards.size() == 3 and level.depth == 1)
	await _press(&"ui_cancel")
	_expect("he must choose: Esc pauses over them, with no way to leave them behind", _main.blessing_view.visible and _main.pause_menu.visible and not _has_button("Save and leave"))
	await _press(&"ui_cancel")
	_expect("and comes back to them", _main.blessing_view.visible and not _main.pause_menu.visible and paused)
	# One that leaves his health alone.
	player.inventory.rng.seed = 5
	_main.blessing_view.set_offers([0, 1, 4] as Array[int])
	_main.blessing_view._cards[0].pressed.emit()
	await process_frame
	_expect("the gift is his, and his skills hit harder for it", player.inventory.blessings.taken == ([0] as Array[int]) and not _main.blessing_view.visible and is_equal_approx(player.skills[0].hit_damage(), 22.0 * 1.25))
	# The quiet road closed them by 15% of his health on the way.
	var door_rest := player.max_health() * MapOffer.QUIET_REST
	_expect("his wounds go through the door with him, less what the quiet road closed: %d" % roundi(player.health), absf(player.health - (40.0 + door_rest)) < 2.0)
	level.offer.reward = MapOffer.Reward.REST
	player.health = 20.0
	var souls_had := player.inventory.souls
	_main._give_reward()
	_expect("the boss of the second stage leaves a soul", player.inventory.souls == souls_had + Inventory.souls_for(2) and Inventory.souls_for(2) == 1)
	_expect("a room of rest gives half his health back", absf(player.health - 20.0 - player.max_health() * MapOffer.REWARD_REST) < 2.0)
	level.offer.reward = door_prize
	_expect("the door he takes is the next stage, with the prize it showed", not level.is_home and level.depth == 2 and level.offer.reward == door_prize and door_prize != MapOffer.Reward.NONE and not doors.visible and not paused and _main._next_stage == 0)
	_main.go_home(2)
	_main.start_map(2)
	player._grace_left = 0.0
	_kill(player)
	await process_frame
	_expect("a fall is saved at once, so leaving does not undo it", SaveFile.peek_depth(path) == 1)
	await _press(&"restart")
	await process_frame
	_expect("a fall leads to the start menu, and the next hunt is at its first stage", _at_menu() and SaveFile.peek_depth(path) == 1 and _has_button("New hunt") and not _has_button("Continue"))
	await _close_menu()
	await _open(path)
	level = _main.level
	player = _main.player
	doors = _main.map_view
	_main.start_map(2)
	level.portal = Portal.create(level, player.ground)
	level.add_effect(level.portal)
	level.portal._taking = 0.1
	_main._save()
	await _press(&"ui_cancel")
	await _choose("Give up the hunt")
	# It asks once more.
	await _choose("Give up")
	_expect("giving up inside the portal keeps the cleared map", not level.is_home and _main._next_stage == 3 and doors.visible and SaveFile.peek_depth(path) == 3)
	_main._next_stage = 0
	doors.close()
	await process_frame
	await process_frame
	_main.start_map(2)
	await _press(&"ui_cancel")
	await _choose("Give up the hunt")
	# It asks once more.
	await _choose("Give up")
	await process_frame
	_expect("giving up on the map ends the hunt, at the start menu", _at_menu() and not paused and SaveFile.peek_depth(path) == 1 and not _has_button("Continue"))
	await _close_menu()
	await _open(path)
	level = _main.level
	player = _main.player
	doors = _main.map_view
	var hunts_ended: int = player.inventory.records["runs"]
	player.inventory.add_gold(77)
	_main.start_map(Run.LENGTH)
	level.portal = Portal.create(level, player.ground)
	level.add_effect(level.portal)
	level.portal._taking = 0.1
	_main._travel()
	await process_frame
	_expect("clearing the last stage wins the hunt, and a new one begins with nothing", level.is_home and level.depth == 1 and player.inventory.gold == 0 and player.inventory.records["wins"] == 1 and player.inventory.records["runs"] == hunts_ended + 1 and player.inventory.records["deepest"] == Run.LENGTH)
	_expect("a first win ends on its own screen, which hints at what is below", _main.fall_screen.is_ending() and _main.fall_screen.view._title == "The hunt is won" and _main.fall_screen.view._story == FallView.STIRS)
	for i: int in int(Main.ENDING_WAIT * 60.0) + 30:
		await process_frame
	await _press(&"use")
	await process_frame
	_expect("a key leads from it to the start menu", _at_menu() and _has_button("New hunt") and not _has_button("Continue"))
	await _close_menu()

	# A save from before the collection: nothing of it is lost, and what he holds counts as found.
	var bag := Inventory.new()
	bag.take_artifact(&"whetstone")
	bag.souls = 7
	bag.take_trophy(2)
	SaveFile.write(path, bag, 4)
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	old.erase("seen")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	await _open(path)
	var loaded := _main.player.inventory
	_expect("an older save goes on where it was, with what he owned", _main.level.depth == 4 and loaded.souls == 7 and loaded.trophies[2] == 1 and loaded.artifacts.held.has(&"whetstone") and loaded.seen == ([&"whetstone"] as Array[StringName]))
	await _close()
	DirAccess.remove_absolute(path)


## The sheet must notice every bonus that gear can have, and tell which item it comes from.
func _check_stats() -> void:
	await _open()
	var sheet := _main.stats_view
	var bag := _main.player.inventory
	await _press(&"stats")
	_expect("C opens the stats", sheet.visible and paused)
	await process_frame
	var first_line: Control = root.gui_get_focus_owner()
	await _press(&"ui_down")
	var next_line: Control = root.gui_get_focus_owner()
	_expect("the mark starts on the first line and the keys walk the sheet, its card telling where each number comes from",
		first_line == sheet._rows[0] and next_line is StatsView.Row and next_line != first_line and sheet._card.visible and sheet._card._text.text != "")
	sheet._rows[0].grab_focus()
	await _press(&"ui_up")
	var at_last: bool = root.gui_get_focus_owner() == sheet._rows[-1]
	await _press(&"ui_down")
	_expect("the sheet goes round: up from the first line is the last, down from it the first", at_last and root.gui_get_focus_owner() == sheet._rows[0])
	await _press(&"stats")
	_expect("and closes them", not sheet.visible and not paused)
	await _press(&"bracer")
	await _press(&"stats")
	_expect("C goes from gear to stats", _main.menu_tabs.current == MenuTabs.Tab.STATS and sheet.visible and not _main.bracer_screen.visible and paused)
	await _press(&"bracer")
	_expect("I goes back to gear", _main.menu_tabs.current == MenuTabs.Tab.GEAR and not sheet.visible and _main.bracer_screen.visible and paused)
	await _press(&"stats")
	await _press(&"ui_cancel")
	_expect("Esc closes the stats", not _main.menu_tabs.visible and not sheet.visible and not paused and not _main.pause_menu.visible)
	await _press(&"bracer")
	await _press(&"skill_4")
	_expect("E goes to the next tab", _main.open_tab() == MenuTabs.Tab.STATS and paused)
	await _press(&"skill_3")
	_expect("Q goes back", _main.open_tab() == MenuTabs.Tab.GEAR and paused)
	await _click(_main.menu_tabs.button(MenuTabs.Tab.STATS))
	_expect("a click opens a tab", _main.open_tab() == MenuTabs.Tab.STATS and paused)
	_expect("under an open tab the game's own words and map are not seen", _main.hud.modulate.a == 0.0 and _main.minimap.self_modulate.a == 0.0)
	await _click(_main.menu_tabs.button(MenuTabs.Tab.STATS))
	_expect("a click on the open tab keeps it", _main.open_tab() == MenuTabs.Tab.STATS and paused)
	await _click(_main.menu_tabs.button(MenuTabs.Tab.GEAR))
	var from: Control = _main.bracer_screen._socket_tiles[0]
	await _mouse(from.get_global_rect().get_center(), true)
	await _move_mouse(from.get_global_rect().get_center() + Vector2(60, 60), Vector2(60, 60))
	await _press(&"stats")
	_expect("a dragged item keeps the gear open", root.gui_is_dragging() and _main.open_tab() == MenuTabs.Tab.GEAR)
	await _mouse(Vector2(640, 700), false)
	bag.slots[0] = null
	bag.changed.emit()
	await _press(&"bracer")
	_expect("I closes the gear", not _main.menu_tabs.visible and not paused)
	_expect("and they are back when it closes", _main.hud.modulate.a == 1.0 and _main.minimap.self_modulate.a == 1.0)
	var pressed := func(key: Key) -> Array:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		return [&"bracer", &"stats", &"map"].filter(func(action: StringName) -> bool: return event.is_action_pressed(action))
	_expect("each key does one thing", [pressed.call(KEY_I), pressed.call(KEY_C), pressed.call(KEY_TAB)] == [[&"bracer"], [&"stats"], [&"map"]])

	var minimap := _main.minimap
	await _press(&"map")
	_expect("no map before a hunt", not minimap.large)
	_main.start_map(1, 11)
	for i: int in 30:
		await process_frame
	var corner := minimap.get_rect()
	await _press(&"map")
	for i: int in 15:
		await process_frame
	_expect("Tab puts the map over the whole screen", minimap.get_rect().is_equal_approx(Rect2(Vector2.ZERO, _main.hud.size)) and minimap.modulate.a < 0.8 and not paused)
	var walls: PackedVector2Array = minimap._walls
	var lines := {}
	for i: int in range(0, walls.size(), 2):
		lines[[walls[i], walls[i + 1]]] = true
	_expect("it has wall lines, each once: %d" % lines.size(), lines.size() > 10 and lines.size() * 2 == walls.size())
	_expect("it was in the corner: %s" % corner, corner.is_equal_approx(Rect2(_main.hud.size.x - 276.0, 32, 260, 160)))
	await _press(&"map")
	for i: int in 15:
		await process_frame
	_expect("and back", minimap.get_rect().is_equal_approx(corner) and is_equal_approx(minimap.modulate.a, 1.0))
	_main.go_home(1)

	await _open_way()
	await _press(&"stats")
	_expect("C does nothing over the hunt's map", not sheet.visible)
	await _press(&"ui_cancel")

	var show := func() -> Dictionary:
		bag.changed.emit()
		sheet.open()
		var values := {}
		for row: StatsView.Row in sheet._rows:
			values[row.label] = [row.value + row.detail, row.card]
		return values
	var plain: Dictionary = show.call()
	var missed: Array[StringName] = []
	bag.bracer.mods = [StatMod.make(&"explode", StatMod.Kind.FLAT, 0.2), StatMod.make(&"damage", StatMod.Kind.INCREASED, 0.5)]
	var loaded: Dictionary = show.call()
	for label: String in ["Slain enemies explode", "Mjölnir's Call"]:
		if loaded[label][0] == plain[label][0] or not loaded[label][1].contains(bag.bracer.title):
			missed.append(label)
	_expect("every bonus shows, with the item it comes from: %s" % [missed], missed.is_empty())

	bag.bracer.mods = []
	bag.bracer.socket_count = Bracer.MAX_SOCKETS
	bag.bracer.sockets.fill(null)
	show.call()
	_expect("no skills, no trouble", sheet.visible)
	# As many skills as the bracer has sockets: there are more skills than that.
	var all := RuneLibrary.all().filter(func(rune: Rune) -> bool: return rune.is_skill()).slice(0, Bracer.MAX_SOCKETS)
	for i: int in all.size():
		bag.bracer.sockets[i] = all[i]
	show.call()
	var last: StatsView.Row = sheet._rows.back()
	_expect("every skill at once fits: %d" % (last.position.y + last.size.y), last.position.y + last.size.y < sheet.size.y - 20.0)
	await _hover(sheet._rows[0])
	_expect("pointing at a line explains it", sheet._card.visible and sheet._card._text.text.contains("Without gear: 100"))
	var card := Rect2(sheet._card.position, sheet._card.size)
	_expect("the card stays on the screen", Rect2(Vector2.ZERO, sheet.size).encloses(card))
	await _hover(last)
	_expect("and only one line is lit", sheet._rows.filter(func(row: StatsView.Row) -> bool: return row.lit).size() == 1)
	await _press(&"stats")
	await _close()
	# A fresh hunt, so nothing from above is on the page.
	await _open()
	var full_bag: Inventory = _main.player.inventory
	var full_sheet: StatsView = _main.stats_view
	for full_gift: int in [0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9]:
		full_bag.take_blessing(full_gift)
	for full_row: Array in Artifacts.ALL:
		full_bag.take_artifact(full_row[0])
	full_bag.changed.emit()
	full_sheet.open()
	await process_frame
	var full_lowest := 0.0
	var full_overlap := 0
	for full_at: int in full_sheet._rows.size():
		var full_one: StatsView.Row = full_sheet._rows[full_at]
		full_lowest = maxf(full_lowest, full_one.position.y + full_one.size.y)
		for full_other: int in range(full_at + 1, full_sheet._rows.size()):
			full_overlap += int(Rect2(full_one.position, full_one.size).grow(-1.0).intersects(Rect2(full_sheet._rows[full_other].position, full_sheet._rows[full_other].size).grow(-1.0)))
	var full_named: Array = full_sheet._rows.filter(func(row: StatsView.Row) -> bool: return row.color == Artifacts.COLOR)
	var full_rest: int = full_named[-1].value.to_int() if full_named[-1].value.begins_with("+") else 0
	_expect("with ten kinds of gift and every artifact held the whole page still fits, no line lies over another, and every artifact is named or counted in the last place: lowest %d, %d over, %d counted" % [full_lowest, full_overlap, full_rest],
		full_lowest <= 712.0 and full_overlap == 0 and full_named.size() - int(full_rest > 0) + full_rest == Artifacts.ALL.size() and full_rest * 5 <= Artifacts.ALL.size() * 2)
	full_sheet.close()
	await _close()


## Gold is saved soon after it is found.
func _check_gold() -> void:
	await _open()
	var bag := _main.player.inventory
	var path := "user://playtest_gold_%d.json" % OS.get_process_id()
	await _close()
	await _open(path)
	bag = _main.player.inventory
	_main._save()
	var saved := func() -> int:
		var read := Inventory.new()
		SaveFile.read(path, read)
		return read.gold
	bag.add_gold(5)
	await process_frame
	_expect("a coin is not saved at once", saved.call() == 0)
	for i: int in ceili(Main.GOLD_SAVE_TIME * 60.0) + 5:
		await process_frame
	_expect("but soon after", saved.call() == bag.gold and bag.gold == 5)
	bag.add_gold(5)
	_main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_expect("and when the window closes", saved.call() == 10)
	_main.save_path = ""
	DirAccess.remove_absolute(path)
	await _close()


## Gear he does not want stays down or breaks. Locks and sorting work from the gear screen.
func _check_filter() -> void:
	await _open()
	_main.start_map(1, 11)
	for i: int in 40:
		await process_frame
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	var rng := RandomNumberGenerator.new()
	var drop := func(loot: Loot) -> Drop:
		var one := Drop.create(level, loot, player.ground, player.ground)
		level.add_effect(one)
		for i: int in 50:
			await process_frame
		return one if is_instance_valid(one) and not one.is_queued_for_deletion() else null
	var screen := _main.bracer_screen
	# No bag and no filter: gear goes on when it betters what he wears, and else stays where it lies.
	var worse := Bracer.new()
	worse.socket_count = 1
	var left: Drop = await drop.call(Loot.of_bracer(worse))
	_expect("gear that is no better stays on the ground, whatever its rarity", left != null and bag.bracer != worse and _spare().is_empty())
	if left != null:
		left.queue_free()
	var found := Loot.of_bracer(BracerForge.roll(Gear.Rarity.MAGIC, 1, rng))
	var better := bag.why_left(found) == ""
	var lying: Drop = await drop.call(found)
	_expect("better gear goes on at once, and gear that is no better stays on the ground: %s" % ("worn" if better else bag.why_left(found)),
		(lying == null) == better and (bag.bracer == found.bracer) == better and _spare().is_empty())
	if lying != null:
		lying.queue_free()
	var loose_skill := Loot.of_rune(RuneLibrary.find(&"leap"))
	var room := bag.why_left(loose_skill) == ""
	var rune_lying: Drop = await drop.call(loose_skill)
	_expect("a rune comes along when it has a socket, and never into a bag", (rune_lying == null) == room and (bag.find_rune(&"leap") != null) == room and not bag.slots.has(loose_skill.rune))
	if rune_lying != null:
		rune_lying.queue_free()
	var changes := [0]
	bag.changed.connect(func() -> void: changes[0] += 1)
	_expect("gold comes along and is counted", await drop.call(Loot.of_gold(12)) == null and bag.gold == 12)
	_expect("without a save for every coin", changes[0] == 0)

	_expect("nothing is stored: a rune he does not have and a bracer are refused, and the bag holds orbs only",
		bag.stow(Loot.of_rune(RuneLibrary.find(&"reach"))) == "" and bag.stow(Loot.of_bracer(BracerForge.roll(Gear.Rarity.RARE, 1, rng))) == ""
		and bag.slots.all(func(item: RefCounted) -> bool: return item == null or item is Orb))
	_main.toggle_bracer()
	_expect("the Gear screen has no Sort and no pickup filter", screen.find_children("*", "Button", true, false).all(func(one: Button) -> bool:
		return one.text != "Sort" and not one.text.begins_with("Pick up gear") and not one.text.begins_with("The rest")))
	_main.toggle_bracer()
	await _close()


## What the bonuses he can hold do in a fight, one at a time. Worn as a bonus of the bracer.
func _check_armor_effects() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var wear := func(stat: StringName, value: float, kind := StatMod.Kind.INCREASED) -> void:
		player.inventory.bracer.mods = [StatMod.make(stat, kind, value)]
		player.inventory.bless()
		player.inventory.changed.emit()
	var hit := func() -> float:
		player.health = 100.0
		player._grace_left = 0.0
		player.take_damage(20.0)
		return 100.0 - player.health
	for i: int in 40:
		await process_frame
	_expect("a hit without armor", is_equal_approx(hit.call(), 20.0))
	wear.call(&"damage_taken", -0.25)
	_expect("a chest softens hits", is_equal_approx(hit.call(), 15.0))
	wear.call(&"damage_taken", -3.0)
	_expect("but never stops them", is_equal_approx(hit.call(), 8.0))
	wear.call(&"regen", 6.0, StatMod.Kind.FLAT)
	player.health = 50.0
	for i: int in 60:
		await process_frame
	_expect("wounds close by themselves: %.1f" % player.health, absf(player.health - 56.0) < 0.3)
	var pulled := func() -> bool:
		var far := player.ground + Vector2(180, 0)
		var drop := Drop.create(level, Loot.of(Loot.Kind.THREAD), far, far)
		level.actors.add_child(drop)
		for i: int in 60:
			await process_frame
		var moved := not is_instance_valid(drop) or drop.ground.distance_to(far) > 5.0
		if is_instance_valid(drop):
			drop.free()
		return moved
	var near_only: bool = await pulled.call()
	wear.call(&"pickup", 1.0)
	_expect("loot comes from further away", not near_only and await pulled.call())
	var minimap: Minimap = _main.find_children("*", "Minimap", true, false)[0]
	var seen := func() -> int:
		var cells := 0
		for x: int in DungeonMap.SIZE:
			for y: int in DungeonMap.SIZE:
				cells += int(minimap._image.get_pixel(x, y).a > 0.0)
		return cells
	var seen_before: int = seen.call()
	wear.call(&"sight", 1.0)
	await process_frame
	await process_frame
	_expect("the map opens up at once: %d to %d" % [seen_before, seen.call()], seen.call() > seen_before)
	wear.call(&"blood", 1.0)
	player.health = 10.0
	level.actors.add_child(Drop.create(level, Loot.of(Loot.Kind.BLOOD), player.ground, player.ground))
	for i: int in 60:
		await process_frame
	_expect("blood heals twice as much: %d" % player.health, is_equal_approx(player.health, 10.0 + 2.0 * Loot.HEAL))

	var dodge := func() -> float:
		var from := player.ground
		player._run_time = 0.0
		player.dodges = player.max_dodges()
		player.aim = player.ground + Vector2(-300, 0) if level.map.has_line(player.ground, player.ground + Vector2(-420, 0)) else player.ground + Vector2(300, 0)
		await _tap(&"dodge")
		while player.is_dodging():
			await process_frame
		return from.distance_to(player.ground)
	player.inventory.bracer.mods = []
	player.inventory.changed.emit()
	var usual: float = await dodge.call()
	wear.call(&"dodge_length", 0.4)
	var longer: float = await dodge.call()
	_expect("boots lengthen the dodge: %d to %d" % [usual, longer], longer > usual * 1.25)
	wear.call(&"dodge_recharge", 1.0)
	player.dodges = 0.0
	for i: int in 125:
		await process_frame
	_expect("and bring it back sooner", player.dodges == player.max_dodges())
	wear.call(&"fire_trail", 0.5, StatMod.Kind.FLAT)
	var start := player.ground
	level.raise_draugr(start)
	var burning: Draugr = level.awake.back()
	burning.max_health = 1000.0
	burning.health = 1000.0
	burning.set_process(false)
	await dodge.call()
	await _screenshot("armor_fire")
	for i: int in 125:
		await process_frame
	var share := (1000.0 - burning.health) / player.skills[0].hit_damage()
	_expect("fire on the ground burns for what it says: %.2f of 0.50" % share, absf(share - 0.5) < 0.02)
	_expect("and goes out", not level.actors.get_children().any(func(node: Node) -> bool: return node is FireTrail))

	await dodge.call()
	_main.start_map(1, 12)
	for i: int in 30:
		await process_frame
	_expect("a new map puts the fire out", not level.actors.get_children().any(func(node: Node) -> bool: return node is FireTrail))

	var views: Array[bool] = []
	for facing: Vector2 in [Vector2.UP, Vector2(1, -1), Vector2(1, -0.25), Vector2.RIGHT, Vector2(1, -0.25), Vector2.DOWN]:
		player._body.animate(0.02, Vector2.ZERO, facing)
		views.append(player._body._pieces[&"head_back"].visible and not player._body._pieces[&"head"].visible)
	var body := player._body
	var arms := func() -> Vector2i: return body.attack_pose()
	for attack: Array in [[Rune.Shape.PROJECTILE, Vector2.DOWN, Vector2i(0, 0)], [Rune.Shape.SLAM, Vector2.UP, Vector2i(3, 1)], [Rune.Shape.NOVA, Vector2.DOWN, Vector2i(0, 2)]]:
		body.animate(0.02, Vector2.ZERO, attack[1])
		body.swing(attack[0], attack[1])
		var poses: Array[Vector2i] = []
		for i: int in 16:
			body.animate(1.0 / 60.0, Vector2.ZERO, attack[1])
			if not poses.has(arms.call()):
				poses.append(arms.call())
		var first: Vector2i = attack[2]
		_expect("his arms go through attack %d and rest" % attack[0], poses == [first, first + Vector2i(1, 0), first + Vector2i(2, 0), Vector2i(-1, -1)])
	body.swing(Rune.Shape.SLAM, Vector2.UP)
	body.animate(0.02, Vector2.ZERO, Vector2.UP)
	body.fall()
	_expect("nothing is left of an attack when he falls", arms.call() == Vector2i(-1, -1))
	body.reset()
	_expect("he turns his back when he looks up, and doesn't flicker at the edge", views == [true, true, true, false, false, false])
	await _close()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await process_frame
	Input.action_release(action)


## The same map with one danger or prize at a time.
func _check_offers() -> void:
	await _open()
	var level := _main.level
	var measure := func(offer: MapOffer) -> Dictionary:
		seed(5)
		_main.start_map(1, 11, offer)
		var draugr := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy != level.boss and enemy.elite_name == "")
		return {"draugr": draugr.size(), "ambushes": level.ambushes.size(), "health": draugr[0].max_health,
			"speed": draugr.reduce(func(most: float, enemy: Draugr) -> float: return maxf(most, enemy._speed), 0.0), "boss": level.boss.max_health,
			"souls": offer.souls(), "renown": offer.renown()}
	var plain: Dictionary = measure.call(MapOffer.new())
	for case: Array in [[MapOffer.Danger.SWARM, "draugr", 1.3], [MapOffer.Danger.GRAVES, "ambushes", 1.7], [MapOffer.Danger.TOUGH, "health", 1.39],
			[MapOffer.Danger.HASTE, "speed", 1.15], [MapOffer.Danger.WRATH, "boss", 1.59]]:
		var offer := MapOffer.new()
		offer.dangers.append(case[0])
		var got: Dictionary = measure.call(offer)
		_expect("%s: %s from %s to %s" % [MapOffer.DANGERS[case[0]], case[1], plain[case[1]], got[case[1]]], got[case[1]] >= plain[case[1]] * case[2])
	for case: Array in [[MapOffer.Prize.SOULS, "souls", 2], [MapOffer.Prize.RENOWN, "renown", 2]]:
		var offer := MapOffer.new()
		offer.prizes.append(case[0])
		var got: Dictionary = measure.call(offer)
		_expect("%s: %s from %s to %s" % [MapOffer.PRIZES[case[0]], case[1], plain[case[1]], got[case[1]]], got[case[1]] == plain[case[1]] + case[2])
	var rares := func(offer: MapOffer) -> int:
		measure.call(offer)
		for i: int in 300:
			level.drop_loot(Loot.Source.CHEST, _main.player.ground)
		return level.actors.get_children().filter(func(node: Node) -> bool:
			return node is Drop and (node as Drop).loot.kind == Loot.Kind.ARTIFACT).size()
	var lucky := MapOffer.new()
	lucky.prizes.append(MapOffer.Prize.FORTUNE)
	var usual: int = rares.call(MapOffer.new())
	var better: int = rares.call(lucky)
	_expect("%s: %d to %d" % [MapOffer.PRIZES[MapOffer.Prize.FORTUNE], usual, better], better > usual * 1.25)
	var stone_light := _main._darkness.color
	_expect("a barrow is lit warmer than plain darkness", level.biome.kind == Biome.Kind.BARROW and stone_light.r > Settings.darkness().r and stone_light.b < Settings.darkness().b)
	var cold := MapOffer.new()
	cold.biome = Biome.Kind.ICE
	_main.start_map(1, 11, cold)
	for i: int in 5:
		await process_frame
	var ambience: Ambience = level.get_node("Ambience")
	_expect("an ice cave is built of ice, in colder light, with snow in the air", level.biome.kind == Biome.Kind.ICE and _main._darkness.color.b > stone_light.b
			and ambience._biome == level.biome and level.map.is_floor(DungeonMap.to_cell(_main.player.ground)))
	var fits := func(prop: Prop) -> bool:
		var cell := DungeonMap.to_cell(Iso.to_ground(prop.position))
		return level.biome.props.has(prop.kind) and prop.get_parent() == level.actors and not level.map.in_arena(cell) and level.map.is_floor(cell)
	_expect("%d things of the ice cave stand by its walls, none in the arena" % level.props.size(), level.props.size() > 15 and level.props.all(fits))
	var stood: Array = level.props.map(func(prop: Prop) -> Vector2: return prop.position)
	_main.start_map(1, 11, cold)
	await process_frame
	_expect("the same map has them in the same places", stood == level.props.map(func(prop: Prop) -> Vector2: return prop.position))
	var hot := MapOffer.new()
	hot.biome = Biome.Kind.FORGE
	_main.start_map(1, 11, hot)
	for i: int in 3:
		await process_frame
	var alight := 0
	for node: Node in level.get_children():
		if node is FloorTiles and (node as FloorTiles)._shine != null and not (node as FloorTiles)._shine._points.is_empty():
			alight += 1
	var vented := 0
	for node: Node in level.actors.get_children():
		if node is Wall and (node as Wall)._shine != null and not (node as Wall)._shine._points.is_empty():
			vented += 1
	_expect("fire shows through vents in %d of its walls, none of them behind a torch" % vented, vented > 3 and level.torches.all(func(torch: Torch) -> bool: return not torch.get_parent() is Wall or (torch.get_parent() as Wall)._shine == null))
	_expect("an ember forge has fire in %d pieces of its floor, and its own things by the walls" % alight, level.biome.kind == Biome.Kind.FORGE and alight > 5 and level.props.size() > 15 and level.props.all(fits))
	_main.go_home(2)
	await process_frame
	_expect("nothing of a stage is left standing once it is gone", level.props.is_empty() and not level.actors.get_children().any(func(node: Node) -> bool: return node is Prop))
	await _close()


## Walks into the open portal and waits until he is through.
func _enter_portal() -> void:
	var level := _main.level
	var from := level.map
	_main.player.place(level.map.constrain(level.portal.ground + Vector2(0, 110), Player.RADIUS))
	for i: int in 300:
		if level.map != from:
			break
		_walk(_main.player.ground.direction_to(level.portal.ground))
		await process_frame
	_walk(Vector2.ZERO)


func _button(text: String) -> Button:
	return root.find_children("*", "Button", true, false).filter(func(button: Node) -> bool:
		return (button as Button).is_visible_in_tree() and (button as Button).text.begins_with(text) and not button.get_parent().is_queued_for_deletion())[0]


## Everything a save must keep, as text.
func _fingerprint() -> String:
	var bag := _main.player.inventory
	return str(([bag.bracer] + bag.slots).map(SaveFile._pack_item))


func _check_screen() -> void:
	await _open()
	var screen := _main.bracer_screen
	_main.toggle_bracer()
	await _screenshot("bracer_start")
	var before := _main.player.ground
	Input.action_press(&"move_right")
	for i: int in 10:
		await process_frame
	Input.action_release(&"move_right")
	_expect("game is paused", _main.player.ground == before)
	var bag := _main.player.inventory
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var tiles := screen._bag_tiles
	var shown := screen._power._shown
	# A rune comes to the bracer from a chest or a boss, and the open screen shows it arrive.
	bag.bracer.sockets[1] = RuneLibrary.find(&"splinter")
	bag.changed.emit()
	await process_frame
	_expect("a rune that arrives drops in with a flash", screen._socket_tiles[1].scale.x > 1.0 and not screen._effects.is_idle())
	_expect("attack power counts up", screen._power._power == _power() and screen._power._shown > shown and screen._power._shown < _power())
	await _screenshot("screen_flash")
	for i: int in 60:
		await process_frame
	_expect("then all is still", screen._socket_tiles[1].scale == Vector2.ONE and screen._effects.is_idle() and screen._power._shown == _power())
	await _hover(screen._socket_tiles[0])
	_expect("hover opens a card clear of the arm", screen._card.visible and screen._card.position.x > screen._socket_tiles[0].get_rect().end.x + 300.0)
	# Real mouse events, so clicks and drags go through the tiles themselves.
	bag.add_orbs(Orb.Kind.EMBER, 1)
	bag.changed.emit()
	await process_frame
	await _hover(tiles[Orb.Kind.EMBER])
	_expect("hover on an orb opens its card right of the counters, clear of them and of the arm's words", screen._card.visible and screen._card.position.x > tiles[Orb.Kind.EMBER].get_rect().end.x and screen._card.get_rect().end.x <= screen.size.x)
	await _drag(tiles[Orb.Kind.EMBER], tiles[Orb.Kind.AWL])
	_expect("an orb's counter is not dragged anywhere", not root.gui_is_dragging() and tiles[Orb.Kind.EMBER].item == bag.find_orb(Orb.Kind.EMBER) and tiles[Orb.Kind.AWL].item != bag.find_orb(Orb.Kind.EMBER))
	await _click(screen._socket_tiles[1])
	_expect("a click takes no rune up either: two clicks do not change two runes", screen._lifted == null)
	_expect("a click takes no rune out, for there is no bag, and says what can be done: %s" % screen._note.text, bag.bracer.sockets[1] != null and screen._note.text == BracerScreen.NO_BAG_RUNE)
	await _drag(screen._socket_tiles[1], tiles[Orb.Kind.THREAD])
	_expect("nor does a drag onto a counter", bag.bracer.sockets[1] != null and bag.slots.all(func(item: RefCounted) -> bool: return item == null or item is Orb))
	bag.replace_with(Loot.of_bracer(BracerForge.roll(Bracer.Rarity.MYTHIC, 3, rng)))
	await process_frame
	_expect("a bracer from a chest is worn, with the skill he casts", bag.bracer.rarity == Bracer.Rarity.MYTHIC and bag.bracer.main_rune() != null)
	_expect("another bracer shines", float(screen._shine.get_shader_parameter(&"place")) > -0.2)
	await _drag(screen._worn_tile, tiles[Orb.Kind.THREAD])
	_expect("the worn bracer never leaves its slot", bag.bracer != null and bag.slots.all(func(item: RefCounted) -> bool: return item == null or item is Orb))
	await _screenshot("screen_mythic")
	bag.replace_with(Loot.of_bracer(BracerForge.roll(Bracer.Rarity.RARE, 3, rng)))
	await process_frame
	await _check_orbs(screen)
	_expect("menu sounds play", [&"open", &"socket", &"reroll"].all(func(id: StringName) -> bool: return Sound.play_counts.has(id)))
	await _screenshot("screen_rare")
	bag.replace_with(Loot.of_bracer(BracerForge.roll(Bracer.Rarity.MAGIC, 3, rng)))
	await process_frame
	_main.toggle_bracer()
	_expect("closing the screen ends its effects", screen._effects.is_idle() and screen._power._shown == _power()
		and screen._socket_tiles.all(func(tile: ItemTile) -> bool: return tile.scale == Vector2.ONE)
		and float(screen._shine.get_shader_parameter(&"place")) == -1.0 and not screen._shining.is_valid())
	_kill(_main.player)
	await process_frame
	_expect("player dies", _main.player.is_dead())
	_main._begin_anew()
	_expect("a fall ends the hunt: he rises with nothing he found", not _main.player.is_dead() and _main.level.is_home and _main.level.depth == 1 and bag.owned_runes().size() == 1 and bag.records["runs"] == 1)
	await _close()


## Right click picks an orb up, left click uses it, Shift keeps it.
func _check_orbs(screen: BracerScreen) -> void:
	var bag := _main.player.inventory
	var tiles := screen._bag_tiles
	bag.add_orbs(Orb.Kind.EMBER, 3)
	bag.changed.emit()
	for i: int in 60:
		await process_frame
	var ember: ItemTile = tiles[Orb.Kind.EMBER]
	await _click(ember, MOUSE_BUTTON_RIGHT)
	_expect("right click takes an orb", screen._held != null and _orbs(Orb.Kind.EMBER) == 4)
	await _screenshot("screen_orb")
	await _click(tiles[Orb.Kind.THREAD])
	_expect("a wrong target spends nothing and keeps the orb", screen._held != null and _orbs(Orb.Kind.EMBER) == 4 and bag.bracer.rarity == Bracer.Rarity.RARE)
	await _press(&"ui_cancel")
	_expect("Esc puts the orb back and stays", screen._held == null and screen.visible)
	await _click(ember, MOUSE_BUTTON_RIGHT)
	await _click(ember, MOUSE_BUTTON_RIGHT)
	_expect("so does another right click", screen._held == null)
	await _click(ember, MOUSE_BUTTON_RIGHT)
	var mods := bag.bracer.mods.duplicate()
	await _click(screen._worn_tile)
	_expect("an ember rerolls the worn bonuses once", bag.bracer.mods != mods and _orbs(Orb.Kind.EMBER) == 3 and screen._held == null)
	_expect("rerolled bonuses light up", not screen._effects._glows.is_empty())
	await _click(ember, MOUSE_BUTTON_RIGHT)
	await _click(screen._worn_tile, MOUSE_BUTTON_LEFT, true)
	await _click(screen._worn_tile, MOUSE_BUTTON_LEFT, true)
	_expect("Shift keeps the orb", screen._held != null and _orbs(Orb.Kind.EMBER) == 1)
	var up := InputEventKey.new()
	up.keycode = KEY_SHIFT
	root.push_input(up, true)
	await process_frame
	_expect("letting go of Shift puts it back", screen._held == null)
	# The keys alone: the mark walks the arm and the orbs, Enter takes up and sets down.
	root.gui_release_focus()
	await process_frame
	await _press(&"ui_down")
	_expect("with no mark, an arrow puts it on the first socket", root.gui_get_focus_owner() == screen._socket_tiles[0] and screen._card.visible)
	var top_rune: Rune = bag.bracer.sockets[0]
	var next_rune: Rune = bag.bracer.sockets[1]
	await _press(&"ui_accept")
	var taken_up: bool = screen._lifted == screen._socket_tiles[0] and screen._socket_tiles[0].lifted
	await _press(&"ui_cancel")
	var set_back: bool = screen._lifted == null and screen.visible and bag.bracer.sockets[0] == top_rune
	await _press(&"ui_accept")
	await _press(&"ui_down")
	await _press(&"ui_accept")
	_expect("Enter takes a rune up, Esc sets it back, and Enter on another socket sets it there: %d sockets" % bag.bracer.socket_count,
		top_rune != null and taken_up and set_back and screen._lifted == null and bag.bracer.sockets[1] == top_rune and bag.bracer.sockets[0] == next_rune)
	bag.add_orbs(Orb.Kind.EMBER, 1)
	bag.changed.emit()
	await process_frame
	var embers := _orbs(Orb.Kind.EMBER)
	for i: int in 4:
		if root.gui_get_focus_owner() != tiles[Orb.Kind.EMBER]:
			await _press(&"ui_right")
	var on_orb: bool = root.gui_get_focus_owner() == tiles[Orb.Kind.EMBER] and screen._card.visible
	await _press(&"ui_accept")
	var orb_held: bool = screen._held != null and screen._held.kind == Orb.Kind.EMBER
	for i: int in 4:
		if not root.gui_get_focus_owner() in screen._socket_tiles:
			await _press(&"ui_left")
	var back_on_arm: bool = root.gui_get_focus_owner() == screen._socket_tiles[0]
	await _press(&"ui_accept")
	_expect("right from the arm is the orbs; Enter takes an ember, left is the arm again, and Enter there spends it%s" % ("" if Orb.create(Orb.Kind.EMBER, 1).problem(bag.bracer) == "" else ": the bracer takes no ember"),
		on_orb and orb_held and back_on_arm and screen._held == null and _orbs(Orb.Kind.EMBER) == embers - 1)
	var closed_stop := screen._socket_tiles.any(func(tile: ItemTile) -> bool: return tile.closed and tile.focus_mode != Control.FOCUS_NONE)
	_expect("a socket the bracer has not is no stop for the mark", not closed_stop)
	var link := screen._link_views.any(func(view: LinkView) -> bool: return view.visible and view.is_live())
	_expect("a link that helps shows it", link == not bag.bracer.flows().is_empty())


func _expect(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s: %s" % ["ok" if ok else "FAIL", label])


func _mouse(at: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT, shift := false) -> void:
	var event := InputEventMouseButton.new()
	event.shift_pressed = shift
	event.button_index = button
	event.pressed = pressed
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event, true)
	await process_frame


func _move_mouse(at: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)
	await process_frame


func _hover(tile: Control) -> void:
	var event := InputEventMouseMotion.new()
	event.position = tile.get_global_rect().get_center()
	event.global_position = event.position
	root.push_input(event, true)
	await process_frame
	await process_frame


func _click(tile: Control, button: MouseButton = MOUSE_BUTTON_LEFT, shift := false) -> void:
	var at := tile.get_global_rect().get_center()
	await _mouse(at, true, button, shift)
	await _mouse(at, false, button, shift)


func _drag(from: ItemTile, to: ItemTile) -> void:
	var a := from.get_global_rect().get_center()
	var b := to.get_global_rect().get_center()
	await _mouse(a, true)
	await _move_mouse(a.lerp(b, 0.5), (b - a) * 0.5)
	await _move_mouse(b, (b - a) * 0.5)
	await _mouse(b, false)


func _screenshot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(label + ".png"))


## Does something once in the middle of a frame, where kills happen in the game.
class InFrame extends Node2D:
	var act: Callable

	func _process(_delta: float) -> void:
		act.call()
		queue_free()


## Past his last stand, so it really kills him.
func _kill(player: Player) -> void:
	player.has_last_stand = false
	# Wounded first: no single blow fells a hale man.
	player.health = 1.0
	player.take_damage(1e9)


## Once on each map, a killing blow leaves him alive.
func _check_last_stand() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(1, 11)
	await process_frame
	var draugr := level.spawn(Level.DRAUGR, player.ground + Vector2(60, 0))
	player.health = player.max_health() * 0.4
	player.take_damage(1e9)
	_expect("a killing blow leaves him at 1 health", player.health == 1.0 and not player.has_last_stand)
	player.take_damage(1e9)
	_expect("nothing hurts him for a moment", player.health == 1.0)
	for i: int in 30:
		await process_frame
	_expect("enemies are thrown back", draugr.ground.distance_to(player.ground) > 100.0)
	draugr.queue_free()
	level.enemies.erase(draugr)
	level.awake.erase(draugr)
	while player._stand_left > 0.0:
		await process_frame
	_expect("he gets a third back: %d" % player.health, absf(player.health - 1.0 - player.max_health() * Player.STAND_HEALTH) < 1.0)
	player.take_damage(1e9)
	_expect("the next one kills him", player.is_dead())
	_main.start_map(1, 12)
	_expect("each map has one", player.has_last_stand and player.health == player.max_health())
	await _close()


## A bloated draugr bursts a moment after he dies, unless he is chilled.
func _check_bloated() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	for depth: int in [2, 3, 6, 9]:
		_main.start_map(depth, 11)
		var pack: Array = level.enemies.filter(func(enemy: Draugr) -> bool: return not enemy.pack.is_empty())[0].pack
		var count := pack.filter(func(enemy: Draugr) -> bool: return enemy is Bloated).size()
		_expect("bloated in a pack on map %d: %d" % [depth, count], count == {2: 0, 3: 1, 6: 2, 9: 2}[depth])
	var blasts := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return (node is Blast or node is Telegraph) and not node.is_queued_for_deletion())
	var place := func(way: Vector2) -> Bloated:
		for enemy: Draugr in level.enemies.duplicate():
			level.enemies.erase(enemy)
			level.awake.erase(enemy)
			enemy.queue_free()
		level.ambushes.clear()
		player.health = player.max_health()
		var bloated := level.spawn(Level.BLOATED, player.ground + way) as Bloated
		level.wake(bloated)
		return bloated
	var wait := func(frames: int) -> void:
		for i: int in frames:
			await process_frame

	var big: Bloated = place.call(Vector2(600, 0))
	var plain_burst := big.damage
	var plain_health := big.max_health
	big.make_elite(1)
	_expect("an elite of his kind is far tougher but bursts no harder: %s, health x%.1f, burst x%.1f" % [big.elite_name, big.max_health / plain_health, big.damage / plain_burst],
		big.elite_name.begins_with("Hulking") and big.max_health > plain_health * 5.0 and is_equal_approx(big.damage, plain_burst))
	var bloated: Bloated = place.call(Vector2(260, 0))
	var friend := level.spawn(Level.DRAUGR, bloated.ground + Vector2(60, 0))
	var far := level.spawn(Level.DRAUGR, bloated.ground + Vector2(0, 200))
	var kills := level.kills
	bloated.take_hit({&"physical": 1e6}, Vector2(200, 0))
	await wait.call(10)
	_expect("he bursts after a warning", blasts.call().size() == 2 and is_instance_valid(friend) and level.kills == kills + 1)
	await wait.call(50)
	_expect("and harms no other enemy, near or far", is_instance_valid(friend) and friend.health == friend.max_health and far.health == far.max_health and level.kills == kills + 1)
	friend.take_hit({&"physical": 1e6}, Vector2.ZERO)
	_expect("the player was not near", player.health == player.max_health())

	bloated = place.call(Vector2(260, 0))
	bloated.take_hit({&"ice": 1e6}, Vector2(200, 0))
	await wait.call(60)
	_expect("a chilled one only shatters", blasts.call().is_empty())

	bloated = place.call(Vector2(80, 0))
	kills = level.kills
	await wait.call(30)
	_expect("he swells near the player", bloated._state == Draugr.State.WINDUP and blasts.call().size() == 2)
	await wait.call(60)
	_expect("then bursts and dies, once", not is_instance_valid(bloated) and player.health < player.max_health() and level.kills == kills + 1 and blasts.call().is_empty())

	bloated = place.call(Vector2(80, 0))
	await wait.call(30)
	var home := player.ground
	player.place(level.map.constrain(home + Vector2(-140, 0), 14.0))
	await wait.call(60)
	_expect("walking away avoids it", player.health == player.max_health())
	player.place(home)

	bloated = place.call(Vector2(80, 0))
	await wait.call(30)
	bloated.take_hit({&"physical": 1e6}, Vector2.ZERO)
	await process_frame
	_expect("killed while swelling, he bursts only once", blasts.call().size() == 2)
	await wait.call(60)
	_expect("and nothing is left", blasts.call().is_empty())
	await _close()


## The Jarl's axe flies out and back, and a step aside avoids it both ways.
func _check_axe() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(1, 11)
	await process_frame
	var boss := level.boss as Jarl
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	var flying := func(kind: Variant) -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind) and not node.is_queued_for_deletion())
	var home := level.map.boss_at()
	for step_aside: bool in [false, true]:
		boss.ground = home
		player.place(home + Vector2(0, 220))
		player.health = player.max_health()
		level.wake(boss)
		boss._summons_left = 0
		boss._begin_attack(Jarl.Attack.THROW)
		var hits := 0
		var last := player.health
		var empty_handed := 0
		var warned_back := false
		for i: int in 240:
			# He stands still for a while after the lane shows, like someone who has to notice it.
			player.ground = home + Vector2(110.0 if step_aside and i > 20 else 0.0, 220)
			await process_frame
			hits += int(player.health < last)
			player.health = player.max_health()
			last = player.health
			empty_handed += int(boss._pose() == Draugr.Pose.CLAW)
			warned_back = warned_back or (not flying.call(ThrownAxe).is_empty() and not flying.call(Lane).is_empty())
			if i > 60 and flying.call(ThrownAxe).is_empty() and boss._state == Draugr.State.CHASE:
				break
		if step_aside:
			_expect("a step aside avoids the axe both ways", hits == 0)
		else:
			_expect("the axe hits once each way: %d" % hits, hits == 2)
		_expect("it shows the way back", warned_back)
		_expect("his hands are empty meanwhile: %d frames" % empty_handed, empty_handed > 60)
		_expect("and he gets it back", flying.call(ThrownAxe).is_empty() and boss._pose() != Draugr.Pose.CLAW)
	boss._begin_attack(Jarl.Attack.THROW)
	while flying.call(ThrownAxe).is_empty() or flying.call(Lane).is_empty():
		await process_frame
	boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	_expect("the axe and its warning die with him", flying.call(ThrownAxe).is_empty() and flying.call(Lane).is_empty())
	await _close()


## Enemies only draw again when something about them changed, so check that it is noticed.
func _check_marks() -> void:
	await _open()
	var level := _main.level
	level.player.health = 1e9
	var drawn := [0]
	var draugr := level.spawn(Level.DRAUGR, level.player.ground + Vector2(30, 0))
	draugr.max_health = 1e6
	draugr.health = 1e6
	draugr.draw.connect(func() -> void: drawn[0] += 1)
	level.wake(draugr)
	var changes := 0
	var before := [draugr._state == Draugr.State.WINDUP, 0, false]
	for i: int in 240:
		if i == 60:
			draugr.take_hit({&"fire": 50.0, &"lightning": 50.0}, Vector2.ZERO)
		await process_frame
		var now := [draugr._state == Draugr.State.WINDUP, draugr.ailments.burn_stacks(), draugr.ailments.shock > 0.0]
		changes += int(now != before)
		before = now
	_expect("an attack, a burn and a shock are drawn: %d changes" % changes, changes >= 5 and drawn[0] >= changes)
	_expect("and not every frame: %d of 240" % drawn[0], drawn[0] < 40)
	await _close()


## Sparring sets one kind of enemy up again and again, and saves nothing.
func _check_sparring() -> void:
	await _open()
	var level := _main.level
	var path := "user://spar_%d.json" % OS.get_process_id()
	_main.save_path = path
	_main._save()
	var saved := FileAccess.get_file_as_string(path)
	_expect("a game was saved before sparring", saved != "")
	_main.start_sparring("hex")
	var spar := _main.sparring
	await process_frame
	_expect("sparring starts at the kind asked for: %s on map %d" % [spar.title(), level.depth], spar.title() == "Hexers" and level.depth == 7 and not level.is_home
		and level.boss == null and level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is Hexer).size() == 2 and level.enemies.size() == 8)
	for enemy: Draugr in level.enemies.duplicate():
		enemy.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	_main.player.inventory.gold += 5
	_main.player.inventory.changed.emit()
	var rounds := spar.rounds
	for i: int in int(Sparring.AGAIN * 60.0) + 10:
		await process_frame
	_expect("they come back after the last one falls", spar.rounds == rounds + 1 and level.enemies.size() == 8)
	var seen := {}
	for i: int in Sparring.KINDS.size():
		spar.step(1)
		await process_frame
		seen[spar.title()] = true
		var fits := level.enemies.size() == 1 and level.enemies[0] == level.boss if spar.is_boss() else level.boss == null and level.enemies.size() >= 6
		if not fits or (level.enemies.any(func(enemy: Draugr) -> bool: return enemy.elite_name != "") != spar.title().ends_with("elite")):
			_expect("%s is set up" % spar.title(), false)
	_expect("every kind can be stepped to, and round again", seen.size() == Sparring.KINDS.size() and spar.title() == "Hexers")
	spar.step(-1)
	_expect("and back", spar.title() == "Shield-bearers" and level.depth == 6 and _main.hud.banner.contains("Shield-bearers"))
	_main.restart()
	_expect("after a fall he spars again", not level.is_home and spar.title() == "Shield-bearers")
	_expect("nothing was saved meanwhile", FileAccess.get_file_as_string(path) == saved)
	_expect("an unknown kind starts at the first", Sparring.find("nothing") == 0 and Sparring.find("") == 0 and Sparring.find("GARM") == Sparring.KINDS.size() - 1)
	_main.save_path = ""
	DirAccess.remove_absolute(path)
	await _close()
	await _open_title("")
	await _choose("Sparring")
	_expect("sparring asks who to fight, every kind and a way back", Sparring.KINDS.all(func(kind: Array) -> bool: return _has_button(kind[0])) and _has_button("Back"))
	await _choose("Back")
	_expect("back leads to the menu", _has_button("New hunt") and not _has_button("Hexers"))
	await _choose("Sparring")
	await _choose("Hexers")
	for i: int in 150:
		await process_frame
	var mains := root.find_children("*", "Main", true, false)
	_expect("the title menu leads to sparring", mains.size() == 1 and (mains[0] as Main).sparring != null and (mains[0] as Main).sparring.title() == "Hexers" and SparMenu.last == Sparring.find("hexers"))
	for main: Node in mains:
		main.queue_free()
	await process_frame


## A hexer lays curses under the player from a distance.
func _check_hexer() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(6, 11)
	_expect("no hexers before the seventh map", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is Hexer))
	_main.start_map(7, 11)
	await process_frame
	var hexers := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is Hexer)
	_expect("then some packs have them: %d" % hexers.size(), hexers.size() >= Level.HEXERS_EACH
		and hexers.all(func(enemy: Draugr) -> bool: return not enemy.pack.any(func(other: Draugr) -> bool: return other is Wolf)))
	for enemy: Draugr in level.enemies.duplicate():
		level.enemies.erase(enemy)
		enemy.queue_free()
	level.ambushes.clear()
	level.boss = null
	var curses := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return node is Curse and not node.is_queued_for_deletion())
	var home := level.map.boss_at()
	player.place(home + Vector2(0, 120))
	player._grace_left = 0.0
	player.has_last_stand = false
	player.health = player.max_health()
	var hexer := level.spawn(Level.HEXER, home + Vector2(0, -20)) as Hexer
	level.wake(hexer)
	var waited := 0
	while curses.call().is_empty() and waited < 300:
		await process_frame
		waited += 1
	_expect("he backs away and lays a curse under the player: %.0f" % hexer.ground.distance_to(player.ground),
		curses.call().size() == 1 and hexer.ground.distance_to(player.ground) > 150.0 and player.health == player.max_health())
	for i: int in int(Curse.FUSE * 60.0) + 5:
		await process_frame
	_expect("it hurts who stands still", player.health < player.max_health() and curses.call().is_empty())
	player.health = player.max_health()
	waited = 0
	while curses.call().is_empty() and waited < 300:
		await process_frame
		waited += 1
	var from := player.ground
	for i: int in int(Curse.FUSE * 60.0) + 5:
		player.ground = from + Vector2(minf(Curse.RADIUS + 30.0, Player.SPEED * STEP * i), 0)
		await process_frame
	_expect("and misses who steps out", player.health == player.max_health())
	waited = 0
	while curses.call().is_empty() and waited < 300:
		await process_frame
		waited += 1
	hexer.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	for i: int in int(Curse.FUSE * 60.0) + 5:
		await process_frame
	_expect("his curse ends with him", player.health == player.max_health() and curses.call().is_empty())
	await _close()


## Two kinds of elite do something when they die.
func _check_elite_deaths() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(2, 11)
	await process_frame
	var kind := func(trait_name: StringName) -> int:
		for i: int in Draugr.ELITES.size():
			if Draugr.ELITES[i][6] == trait_name:
				return i
		return -1
	var blasts := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return node is Blast and not node.is_queued_for_deletion())
	var place := func(trait_name: StringName, way: Vector2, scene: PackedScene) -> Draugr:
		for enemy: Draugr in level.enemies.duplicate():
			level.enemies.erase(enemy)
			level.awake.erase(enemy)
			enemy.queue_free()
		level.ambushes.clear()
		level.boss = null
		player._grace_left = 0.0
		player.has_last_stand = false
		player.health = player.max_health()
		var elite := level.spawn(scene, player.ground + way)
		elite.make_elite(kind.call(trait_name))
		elite._speed = 0.0
		return elite
	var wait := func(frames: int) -> void:
		for i: int in frames:
			await process_frame

	var volatile: Draugr = place.call(&"bursts", Vector2(Draugr.VOLATILE_RADIUS - 20.0, 0), Level.DRAUGR)
	var friend := level.spawn(Level.DRAUGR, volatile.ground + Vector2(60, 0))
	friend._speed = 0.0
	volatile.take_hit({&"physical": 1e6}, Vector2(200, 0))
	await wait.call(10)
	_expect("a Volatile elite warns before he bursts", blasts.call().size() == 1 and player.health == player.max_health() and is_instance_valid(friend))
	await wait.call(60)
	_expect("the blast hurts the player and no draugr beside it", player.health < player.max_health() and is_instance_valid(friend) and friend.health == friend.max_health and blasts.call().is_empty())
	friend.take_hit({&"physical": 1e6}, Vector2.ZERO)

	volatile = place.call(&"bursts", Vector2(Draugr.VOLATILE_RADIUS + 40.0, 0), Level.DRAUGR)
	volatile.take_hit({&"physical": 1e6}, Vector2(200, 0))
	await wait.call(70)
	_expect("a step back is enough", player.health == player.max_health())

	volatile = place.call(&"bursts", Vector2(80, 0), Level.DRAUGR)
	volatile.take_hit({&"ice": 1e6}, Vector2(200, 0))
	await wait.call(70)
	_expect("killed chilled, he does not burst", blasts.call().is_empty() and player.health == player.max_health())

	for scene: PackedScene in [Level.DRAUGR, Level.WOLF]:
		var twin_souled: Draugr = place.call(&"splits", Vector2(200, 0), scene)
		var kills := level.kills
		twin_souled.take_hit({&"physical": 1e6}, Vector2(200, 0))
		await wait.call(5)
		var risen := level.enemies.filter(func(enemy: Draugr) -> bool: return is_instance_valid(enemy) and enemy.health > 0.0)
		_expect("two of his kind rise from a Twin-souled elite: %d" % risen.size(), risen.size() == Draugr.TWINS and level.kills == kills + 1
			and risen.all(func(enemy: Draugr) -> bool: return enemy.elite_name == "" and enemy.scene_file_path == scene.resource_path and level.awake.has(enemy)))
		for enemy: Draugr in risen:
			enemy.take_hit({&"physical": 1e6}, Vector2(200, 0))
		await wait.call(5)
		_expect("and they do not rise again", level.enemies.is_empty())
	await _close()


## Each kind with a trick is explained once, the first time it wakes.
func _check_tips() -> void:
	await _open()
	var level := _main.level
	var hud := _main.hud
	_main.player._grace_left = 100.0
	_main.start_map(7, 11)
	await process_frame
	var plain := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy.tip == "" and not enemy is Boss)
	level.wake(plain[0])
	_expect("a plain draugr needs no tip", hud._tips.is_empty())
	var kinds := {}
	for enemy: Draugr in level.enemies:
		if enemy.tip != "":
			kinds[enemy.tip_title] = enemy
	_expect("every kind with a trick has a tip: %s" % [kinds.keys()], ["Archers", "Bloated draugr", "Wolves", "Chanters", "Shield-bearers", "Hexers"].all(func(title: String) -> bool: return kinds.has(title)))
	for enemy: Draugr in kinds.values():
		level.wake(enemy)
	_expect("each is told once, however many wake", hud._tips.size() == kinds.size() and _main.player.inventory.met.size() == kinds.size())
	for i: int in 3:
		await process_frame
	var first: String = hud._tips[0][0]
	for i: int in int(Hud.TIP_TIME * 60.0) + 5:
		await process_frame
	_expect("they take turns on screen", hud._tips.size() == kinds.size() - 1 and hud._tips[0][0] != first)
	_main.start_map(6, 12)
	await process_frame
	for enemy: Draugr in level.enemies:
		level.wake(enemy)
	var known := kinds.keys()
	_expect("and are not told again on the next map", hud._tips.all(func(tip: Array) -> bool: return tip[0] != first) and hud._tips.filter(func(tip: Array) -> bool: return known.has(tip[0])).size() == kinds.size() - 1)
	await _close()


## A shield-bearer blocks from the front until he swings, and turns slowly.
func _check_shield_bearer() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(5, 11)
	_expect("no shield-bearers before the sixth map", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is ShieldBearer))
	_main.start_map(6, 11)
	await process_frame
	var bearers := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is ShieldBearer)
	_expect("then some packs have them: %d" % bearers.size(), bearers.size() >= Level.SHIELDS_EACH
		and bearers.all(func(enemy: Draugr) -> bool: return not enemy.pack.any(func(other: Draugr) -> bool: return other is Wolf or other is Chanter)))
	for enemy: Draugr in level.enemies.duplicate():
		level.enemies.erase(enemy)
		enemy.queue_free()
	level.ambushes.clear()
	level.boss = null
	var home := level.map.boss_at()
	player.place(home + Vector2(0, 300))
	player._grace_left = 100.0
	var bearer := level.spawn(Level.SHIELD_BEARER, home) as ShieldBearer
	bearer.max_health = 1000.0
	bearer.health = 1000.0
	bearer._speed = 0.0
	var lost := func(way: Vector2) -> float:
		var before := bearer.health
		bearer.take_hit({&"physical": 100.0}, Vector2.ZERO, way)
		return before - bearer.health
	_expect("asleep, his guard is down", is_equal_approx(lost.call(Vector2.UP), 100.0))
	level.wake(bearer)
	for i: int in 30:
		await process_frame
	_expect("a blow from the front glances off", is_equal_approx(lost.call(Vector2.UP), 100.0 * ShieldBearer.LET_THROUGH))
	_expect("one from behind lands", is_equal_approx(lost.call(Vector2.DOWN), 100.0))
	_expect("fire on the ground gets under the shield", is_equal_approx(lost.call(Vector2.ZERO), 100.0))
	player.place(home + Vector2(0, -300))
	for i: int in 6:
		await process_frame
	_expect("he turns slowly, so getting past him opens his back", is_equal_approx(lost.call(Vector2.DOWN), 100.0))
	for i: int in 110:
		await process_frame
	_expect("but he does turn", is_equal_approx(lost.call(Vector2.DOWN), 100.0 * ShieldBearer.LET_THROUGH))
	bearer._state = Draugr.State.WINDUP
	bearer._timer = 10.0
	_expect("his own swing opens him", is_equal_approx(lost.call(Vector2.DOWN), 100.0))
	await _close()


## The third boss: his charges and his snap can be walked out of, and he calls wolves.
func _check_garm() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(3, 11)
	await process_frame
	_expect("Garm rules the third map", level.boss is Garm)
	var garm := level.boss as Garm
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != garm:
			level.enemies.erase(enemy)
			enemy.queue_free()
	var home := level.map.boss_at()
	var shown := func(kind: Variant) -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind) and not node.is_queued_for_deletion())
	level.wake(garm)
	for attack: Garm.Attack in [Garm.Attack.CHARGE, Garm.Attack.SNAP]:
		var what: String = Garm.Attack.keys()[attack].to_lower()
		for step_aside: bool in [false, true]:
			var from := home + (Vector2(120, 0) if attack == Garm.Attack.SNAP else Vector2(0, 250))
			garm.ground = home
			player.place(from)
			player.health = player.max_health()
			garm._charges_left = 2
			garm._begin_attack(attack)
			var charges := 1
			var was_charging := false
			for i: int in 200:
				if step_aside:
					player.ground = from + Vector2(minf(110.0, Player.SPEED * STEP * i), 0)
				await process_frame
				if garm._state == Draugr.State.WINDUP and not garm._charging and was_charging:
					charges += 1
					from = player.ground
				was_charging = garm._charging
				if garm._state != Draugr.State.WINDUP:
					break
			_expect("his %s %s" % [what, "misses who steps aside" if step_aside else "hurts who stands still"], (player.health >= player.max_health()) == step_aside)
			if attack == Garm.Attack.CHARGE and not step_aside:
				_expect("he charges again, then is winded: %d" % charges, charges == 2 and garm._state == Draugr.State.RECOVER and garm._timer > 1.0)
	_expect("no warning is left", shown.call(Lane).is_empty() and shown.call(Telegraph).is_empty())
	# One of these ways leads through the gate, and the strip is long enough to leave by it.
	var stayed := true
	for turn: int in 16:
		garm.ground = home
		player.place(home + Vector2.from_angle(TAU * turn / 16.0) * 200.0)
		garm._begin_attack(Garm.Attack.CHARGE)
		stayed = stayed and level.map.in_arena(DungeonMap.to_cell(garm._to))
		garm._state = Draugr.State.CHASE
	_expect("no charge carries him out of his arena", stayed)
	garm.ground = home
	player.place(home + Vector2(0, 250))
	garm.health = garm.max_health * 0.6
	garm._state = Draugr.State.CHASE
	for i: int in 5:
		await process_frame
	var wolves := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is Wolf).size()
	_expect("he calls wolves, not draugr: %d" % wolves, wolves >= 2 and level.enemies.size() == wolves + 1)
	garm._begin_attack(Garm.Attack.CHARGE)
	await process_frame
	garm.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	_expect("his charge dies with him", shown.call(Lane).size() <= Wolf.MOST_POUNCING and level.boss == null)
	await _close()


## A chanter wards the draugr near him, and only until he is dead.
func _check_chanter() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(4, 11)
	_expect("no chanters on the first maps", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is Chanter))
	_main.start_map(5, 11)
	await process_frame
	var chanters := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is Chanter)
	_expect("later some packs have one: %d" % chanters.size(), chanters.size() >= Level.PACKS / 3 and chanters.size() <= Level.PACKS
		and chanters.all(func(enemy: Draugr) -> bool: return enemy.pack.filter(func(other: Draugr) -> bool: return other is Chanter).size() == 1 and not enemy.pack[0] is Wolf))
	for enemy: Draugr in level.enemies.duplicate():
		level.enemies.erase(enemy)
		enemy.queue_free()
	level.ambushes.clear()
	level.boss = null
	var home := level.map.boss_at()
	player.place(home + Vector2(0, 300))
	player._grace_left = 100.0
	var chanter := level.spawn(Level.CHANTER, home) as Chanter
	var near := level.spawn(Level.DRAUGR, home + Vector2(100, 0))
	var far := level.spawn(Level.DRAUGR, home + Vector2(Chanter.REACH_OF_CHANT + 200.0, 0))
	for enemy: Draugr in [chanter, near, far]:
		enemy.max_health = 1000.0
		enemy.health = 1000.0
		enemy._speed = 0.0
		level.wake(enemy)
	for i: int in 20:
		await process_frame
	near.take_hit({&"physical": 100.0}, Vector2.ZERO)
	far.take_hit({&"physical": 100.0}, Vector2.ZERO)
	chanter.take_hit({&"physical": 100.0}, Vector2.ZERO)
	_expect("he wards those near him: %.0f" % (1000.0 - near.health), is_equal_approx(near.health, 1000.0 - 100.0 * Chanter.WARD))
	_expect("but not those out of reach, or himself", far.health == 900.0 and chanter.health == 900.0)
	_expect("he never attacks", chanter._state == Draugr.State.CHASE and player.health == player.max_health())
	chanter.take_hit({&"physical": 1e9}, Vector2.ZERO)
	for i: int in 40:
		await process_frame
	near.take_hit({&"physical": 100.0}, Vector2.ZERO)
	_expect("the ward ends with him", is_equal_approx(near.health, 1000.0 - 100.0 * Chanter.WARD - 100.0))
	await _close()


## Wolves show where they will leap, a step aside avoids it, and few leap at once.
func _check_wolves() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(3, 11)
	_expect("no wolves on the first maps", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is Wolf))
	_main.start_map(4, 11)
	await process_frame
	var packs := {}
	for enemy: Draugr in level.enemies:
		if enemy != level.boss:
			packs[enemy.pack] = true
	var mixed := packs.keys().filter(func(pack: Array) -> bool:
		return pack.any(func(enemy: Draugr) -> bool: return enemy is Wolf) and not pack.all(func(enemy: Draugr) -> bool: return enemy is Wolf))
	var wolf_packs := packs.keys().filter(func(pack: Array) -> bool: return pack[0] is Wolf)
	_expect("later some packs are wolves only: %d of %d" % [wolf_packs.size(), packs.size()], mixed.is_empty() and wolf_packs.size() >= packs.size() / 5 and wolf_packs.size() <= packs.size() / 3)
	var elite := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is Wolf and enemy.elite_name != "")
	_expect("their leader is a wolf too", elite.is_empty() or (elite[0] as Draugr).elite_name.ends_with(Lore.WOLF))
	for enemy: Draugr in level.enemies.duplicate():
		level.enemies.erase(enemy)
		enemy.queue_free()
	level.ambushes.clear()
	level.boss = null
	var home := level.map.boss_at()
	var lanes := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return node is Lane and not node.is_queued_for_deletion())
	for step_aside: bool in [false, true]:
		player.place(home)
		player.health = player.max_health()
		var wolf := level.spawn(Level.WOLF, home + Vector2(190, 0)) as Wolf
		level.wake(wolf)
		wolf._timer = 0.0
		var crouched := 0.0
		var seen_lane := false
		var farthest := 0.0
		for i: int in 150:
			await process_frame
			if wolf._state == Draugr.State.WINDUP and not wolf._in_air():
				crouched += STEP
				seen_lane = seen_lane or not lanes.call().is_empty()
				if step_aside:
					player.ground = home + Vector2(0, minf(70.0, Player.SPEED * crouched))
			if wolf._state == Draugr.State.RECOVER:
				farthest = wolf.ground.distance_to(home + Vector2(190, 0))
				break
		if not step_aside:
			_expect("a wolf crouches first, and shows where it will leap: %.2f s" % crouched, seen_lane and crouched > 0.45 and crouched < 0.7)
			_expect("it leaps past where he stood", farthest > 230.0 and lanes.call().is_empty())
		_expect("its leap %s" % ("misses who steps aside" if step_aside else "bites who stands still"), (player.health >= player.max_health()) == step_aside)
		wolf.take_hit({&"physical": 1e9}, Vector2.RIGHT)
		await process_frame
	# He runs on in a straight line, and the wolf is ready for it.
	player.place(home + Vector2(-300, 0))
	player.health = player.max_health()
	var hunter := level.spawn(Level.WOLF, home + Vector2(-300, 200)) as Wolf
	level.wake(hunter)
	# It waits a while of its own choosing before it leaps. Held here, or now and then it has leapt before it is put in place.
	hunter._timer = 10.0
	Input.action_press(&"move_right")
	for i: int in 60:
		await process_frame
	hunter.ground = player.ground + Vector2(0, 200)
	hunter._timer = 0.0
	hunter._side = 1.0
	for i: int in 120:
		await process_frame
		if hunter._state == Draugr.State.RECOVER:
			break
	Input.action_release(&"move_right")
	_expect("it bites who runs on without turning", player.health < player.max_health())
	hunter.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	player.place(home)
	await process_frame
	for i: int in 12:
		level.wake(level.spawn(Level.WOLF, home + Vector2.from_angle(TAU * i / 12.0) * 200.0))
	var most := 0
	var gaps := 0.0
	var counted := 0
	for i: int in 360:
		await process_frame
		player.health = player.max_health()
		player.has_last_stand = true
		most = maxi(most, level.wolves_pouncing())
		for enemy: Draugr in level.enemies:
			if (enemy as Wolf)._state == Draugr.State.CHASE:
				gaps += enemy.ground.distance_to(player.ground)
				counted += 1
	_expect("few wolves leap at once: %d" % most, most > 0 and most <= Wolf.MOST_POUNCING)
	_expect("the rest run around him at a distance: %.0f" % (gaps / counted), gaps / counted > 140.0 and gaps / counted < 230.0)
	var killed: Wolf = level.enemies[0]
	killed._crouch()
	killed.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	var corpses := level.actors.get_children().filter(func(node: Node) -> bool: return node is Corpse)
	_expect("a dead wolf leaves a body and no warning", corpses.size() >= 4 and lanes.call().size() <= Wolf.MOST_POUNCING)
	await _close()


## The second boss: her attacks can be walked out of, and she does not run away forever.
func _check_seer() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(1, 11)
	_expect("the Jarl rules the first map", level.boss is Jarl)
	_main.start_map(2, 11)
	await process_frame
	_expect("the Seer rules the second", level.boss is Seer)
	var seer := level.boss as Seer
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != seer:
			level.enemies.erase(enemy)
			enemy.queue_free()
	var home := level.map.boss_at()
	var shown := func(kind: Variant) -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind) and not node.is_queued_for_deletion())
	seer.ground = home
	player.place(home + Vector2(0, 260))
	level.wake(seer)
	for attack: Seer.Attack in [Seer.Attack.SPEARS, Seer.Attack.CURSES]:
		var what: String = Seer.Attack.keys()[attack].to_lower()
		for step_aside: bool in [false, true]:
			seer.ground = home
			player.place(home + Vector2(0, 260))
			player.health = player.max_health()
			seer._begin_attack(attack)
			for i: int in 230:
				seer._timer = minf(seer._timer, 5.0) if seer._state == Draugr.State.WINDUP else 5.0
				if step_aside:
					# Spears leave gaps between them. Curses land where he was, so he keeps walking.
					if attack == Seer.Attack.CURSES:
						var turn := TAU * i / 230.0
						player.ground = home + Vector2(0, 260).rotated(turn)
					elif i < 40:
						player.ground = home + Vector2(0, 260).rotated(Seer.SPREAD / 2.0)
				else:
					player.ground = home + Vector2(0, 260)
				await process_frame
			_expect("%s %s" % [what, "miss who moves out of the way" if step_aside else "hurt who stands still"], (player.health >= player.max_health()) == step_aside)
	_expect("nothing is left on the ground", shown.call(Curse).is_empty() and shown.call(Arrow).is_empty() and shown.call(Lane).is_empty())
	seer._state = Draugr.State.CHASE
	seer._blink_wait = 0.0
	seer.ground = home
	player.place(home + Vector2(0, 70))
	await process_frame
	await process_frame
	_expect("she blinks away from him", seer.ground.distance_to(player.ground) > 250.0 and seer._state == Draugr.State.RECOVER)
	player.place(seer.ground + (home - seer.ground).normalized() * 70.0)
	seer._timer = 0.0
	await process_frame
	await process_frame
	await process_frame
	_expect("but not again at once", seer.ground.distance_to(player.ground) < 120.0)
	seer._begin_attack(Seer.Attack.SPEARS)
	seer._lay_curse()
	await process_frame
	seer.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	_expect("her curses die with her", shown.call(Curse).is_empty() and shown.call(Lane).is_empty())
	await _close()


## Archers are fair: a clear aim, an arrow that can be sidestepped, and few at once.
func _check_archers() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	var clear := func() -> void:
		for enemy: Draugr in level.enemies:
			enemy.queue_free()
		level.enemies.clear()
		level.awake.clear()
		level.ambushes.clear()
		for node: Node in level.actors.get_children():
			if node is Arrow:
				node.free()
		player.health = player.max_health()
	var arrows := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return node is Arrow)
	var place := func(way: Vector2) -> Archer:
		var archer := level.spawn(Level.ARCHER, player.ground + way) as Archer
		archer._reload_left = 0.0
		level.wake(archer)
		return archer
	_main.start_map(1, 11)
	await process_frame
	_expect("no archers on the first map", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is Archer))
	_main.start_map(2, 11)
	await process_frame
	var pack := level.enemies.filter(func(enemy: Draugr) -> bool: return not enemy.pack.is_empty())[0].pack as Array[Draugr]
	_expect("two in a pack on the second", pack.filter(func(enemy: Draugr) -> bool: return enemy is Archer).size() == 2)

	# He stands still.
	clear.call()
	var way := Vector2.RIGHT
	for turn: int in 16:
		way = Vector2.from_angle(TAU * turn / 16.0)
		if level.map.has_line(player.ground, player.ground + way * 420.0):
			break
	var archer: Archer = place.call(way * 280.0)
	var aimed := 0.0
	while arrows.call().is_empty() and aimed < 3.0:
		aimed += STEP
		await process_frame
	_expect("it aims first: %.2f s" % aimed, aimed >= Archer.AIM_TIME and aimed < 1.5)
	for i: int in 90:
		await process_frame
	_expect("an arrow hits him when he stands still", player.health < player.max_health() and player.last_hit_by == "a Draugr Archer")

	# He takes a step aside once the arrow is in the air.
	clear.call()
	archer = place.call(way * 280.0)
	while arrows.call().is_empty():
		await process_frame
	archer._reload_left = 99.0
	var from := player.ground
	for i: int in 60:
		player.ground = from + way.orthogonal() * minf(45.0, Player.SPEED * STEP * i)
		await process_frame
	_expect("a step aside is enough", player.health == player.max_health())
	player.ground = from

	# Walls, and a crowd of them.
	clear.call()
	var wall := player.ground
	while not level.map.is_blocked(wall):
		wall += Vector2(-20, 0)
	level.add_effect(Arrow.create(level, wall + Vector2(120, 0), Vector2.LEFT, 5.0, ""))
	for i: int in 40:
		await process_frame
	_expect("walls stop arrows", (arrows.call()[0] as Arrow)._lodged >= 0.0)
	clear.call()
	for i: int in 8:
		place.call(way.rotated((i - 3.5) * 0.12) * 260.0)
	var most := 0
	for i: int in 300:
		await process_frame
		player.health = player.max_health()
		most = maxi(most, level.archers_aiming())
	_expect("few take aim at once: %d" % most, most > 0 and most <= Archer.MOST_AIMING)
	await _close()


## Kills fill a bar, a full bar is a level, and a level stops the fight for a choice of three small rises.
func _check_levels() -> void:
	_main.start_map(3, 5)
	await process_frame
	var level := _main.level
	var player := _main.player
	var growth := player.inventory.growth
	var fall_dice := RandomNumberGenerator.new()
	fall_dice.seed = 3
	var fall_rings := func(at: Vector2) -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Burst and (node as Burst).position.distance_to(Iso.to_screen(at)) < 2.0).size()
	var fall_spots: Array[Vector2] = [player.ground + Vector2(400, 0), player.ground + Vector2(0, 400)]
	var fall_drops: Array[Drop] = []
	var fall_heard := func() -> Array: return [int(Sound.play_counts.get(&"drop_mythic", 0)), int(Sound.play_counts.get(&"drop_rare", 0))]
	var fall_before: Array = fall_heard.call()
	for fall_rarity: Bracer.Rarity in [Bracer.Rarity.MYTHIC, Bracer.Rarity.RARE]:
		fall_drops.append(Drop.create(level, Loot.of_bracer(BracerForge.roll(fall_rarity, 3, fall_dice)), player.ground, fall_spots[fall_drops.size()]))
		level.add_effect(fall_drops.back())
	for frame: int in 30:
		await process_frame
	_expect("a mythic lands in two rings of light and a rare one in none: %d and %d" % [fall_rings.call(fall_spots[0]), fall_rings.call(fall_spots[1])],
		fall_rings.call(fall_spots[0]) == 2 and fall_rings.call(fall_spots[1]) == 0 and fall_drops[0].is_mythic() and not fall_drops[1].is_mythic())
	_expect("a mythic lands with a sound of its own, once, and the rare one with its own: %s from %s" % [fall_heard.call(), fall_before],
		fall_heard.call() == [fall_before[0] + 1, fall_before[1] + 1])
	for fall_drop: Drop in fall_drops:
		fall_drop.queue_free()
	for frame: int in 30:
		await process_frame
	level.levels = true
	level.shard_luck = 100.0
	_main.ceremonies = true
	for foe: Draugr in level.enemies.duplicate():
		foe.process_mode = Node.PROCESS_MODE_DISABLED
	var kill := func() -> void:
		var foe := level.spawn(Level.DRAUGR, player.ground + Vector2(260, 0))
		foe.take_hit({&"physical": 100000.0}, Vector2.ZERO, Vector2.RIGHT)
		# What it leaves lies far off. This check is about the bar, so it is handed over.
		for node: Node in level.actors.get_children():
			if node is ExpShard and not node.is_queued_for_deletion():
				(node as ExpShard).take()
	for kills: int in Growth.FIRST - 1:
		kill.call()
	await process_frame
	_expect("kills fill the bar: %d of %d, still level 1" % [growth.xp, Growth.need(1)], growth.level() == 1 and growth.xp == Growth.FIRST - 1 and not _main.level_view.visible and not paused)
	var gold_at_once: float = _main.hud.level_shown()
	for frame: int in 240:
		await process_frame
	_expect("the bar's blue runs after what the kills gave, and catches up", gold_at_once < growth.share() - 0.3 and is_equal_approx(_main.hud.level_shown(), growth.share()))
	var damage_before := player.inventory.stat(&"damage", 100.0)
	var health_before := player.max_health()
	kill.call()
	await process_frame
	await process_frame
	var view := _main.level_view
	await _frames(30)
	var bar := _main.exp_bar
	_expect("while he chooses the bar stays, taller and a rainbow, clear of the heading", bar.is_visible_in_tree() and bar.is_wild() and is_equal_approx(bar.size.y, ExpBar.TALL_WILD) and ExpBar.TALL_WILD < ScreenFrame.TOP)
	_expect("a full bar is level 2: the fight stands still and three different rises are offered", growth.level() == 2 and growth.waiting == 1 and growth.xp == 0 and view.visible and paused
		and view.offers().size() == 3 and view.offers()[0] != view.offers()[1] and view.offers()[1] != view.offers()[2] and view.offers()[0] != view.offers()[2])
	var press := func(action: StringName) -> void:
		for down: bool in [true, false]:
			var key := InputEventAction.new()
			key.action = action
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame
			await process_frame
	await press.call(&"ui_accept")
	_expect("it hears nothing at first: he was hammering keys in a fight", not view.is_listening() and view.visible and growth.waiting == 1)
	view.deaf = 0.0
	var face_down := not view.is_settled()
	await press.call(&"ui_accept")
	_expect("the cards are dealt face down, and accept turns them all over at once and takes none", face_down and view.is_settled() and view.visible and growth.waiting == 1)
	await press.call(&"skill_1")
	_expect("no key but his choice closes it", view.visible and paused and growth.waiting == 1)
	_expect("the HUD and the map are away while he chooses, and the mark starts on the middle card", not _main.hud.visible and not _main.minimap.visible and view.cursor == 1)
	# The rises stand side by side as cards with the two buttons under them: left and right walk the cards, round the
	# ends, and up and down take the row and each button in turn.
	await press.call(&"ui_left")
	var rise_first := view.cursor
	await press.call(&"ui_left")
	var rise_last := view.cursor
	await press.call(&"ui_down")
	await press.call(&"ui_down")
	var on_skip := view.cursor
	await press.call(&"ui_right")
	var stays := view.cursor
	await press.call(&"ui_down")
	var rise_back := view.cursor
	await press.call(&"ui_right")
	_expect("the rises are cards side by side that left and right walk, with the two buttons under them: %s" % [[rise_first, rise_last, on_skip, stays, rise_back, view.cursor]], on_skip == LevelView.SKIP and view.card_rect(0).position.y == view.card_rect(1).position.y and view.card_rect(1).position.x > view.card_rect(0).end.x
		and view.card_rect(2).position.x > view.card_rect(1).end.x and view.card_rect(LevelView.REROLL).position.y > view.card_rect(0).end.y and view.card_rect(LevelView.SKIP).end.y < view.size.y - ScreenFrame.BOTTOM
		and view.card_rect(0).size.y > view.card_rect(0).size.x and rise_first == 0 and rise_last == 2 and stays == LevelView.SKIP and rise_back == 2 and view.cursor == 0)
	# Esc does not skip the choice: it pauses over it, without the row that would lose it, and comes back to it.
	await press.call(&"ui_cancel")
	var paused_over := _main.pause_menu.visible and view.visible and paused
	await press.call(&"ui_cancel")
	_expect("Esc pauses over the choice and comes back to it, the fight still stopped, the mark where it was", paused_over and not _main.pause_menu.visible and view.visible and paused and view.cursor == 0 and growth.waiting == 1)
	view.deaf = 0.0
	await process_frame
	var chosen: int = view.offers()[0]
	await press.call(&"ui_accept")
	_expect("choosing one closes it, the fight goes on, and the rise is his: %s" % Growth.title(chosen), not view.visible and not paused and growth.taken == [chosen] and growth.waiting == 0
		and (player.inventory.stat(&"damage", 100.0) > damage_before or player.max_health() > health_before or player.inventory.stat(Growth.RISES[Growth.kind(chosen)][2], 1.0) != 1.0))
	_expect("light bursts from him and the bar lights up", _main.hud.is_level_lit()
		and _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Burst and (node as Burst).position.distance_to(Iso.to_screen(player.ground)) < 40.0).size() == 2)
	for frame: int in 60:
		await process_frame
	_expect("the bar is blue again, as wide as the screen, and all else stands under it", bar.is_visible_in_tree() and not bar.is_wild() and is_equal_approx(bar.size.y, ExpBar.TALL) and bar.get_global_rect().position == Vector2.ZERO and is_equal_approx(bar.size.x, _main.hud.size.x) and _main.minimap.position.y > ExpBar.TALL)
	_expect("and both are gone in a second", not _main.hud.is_level_lit() and not _main.level.actors.get_children().any(func(node: Node) -> bool: return node is Burst))
	var boss_worth := Growth.need(2) + Growth.need(3)
	growth.earn(boss_worth - 1)
	_expect("two levels at once wait for two choices", growth.waiting == 1 and growth.level() == 3)
	growth.waiting = 0
	growth.taken.append(0)
	_main.ceremonies = false
	level.levels = true
	level.shard_luck = 100.0
	growth.xp = Growth.need(growth.level()) - 1
	var rises_before := growth.taken.size()
	kill.call()
	await process_frame
	_expect("without the ceremony a rise is handed over and nothing stops", growth.taken.size() == rises_before + 1 and growth.waiting == 0 and not view.visible and not paused)
	growth.taken.append(1)
	player.inventory.changed.emit()
	_main.toggle_stats()
	await process_frame
	var rise_card: String = _main.stats_view._rows[0].card
	_expect("the stats say what of his health the levels gave: %s" % rise_card.get_slice("\n", rise_card.get_slice_count("\n") - 1),
		rise_card.contains("Levels gained") and rise_card.contains("+%d max health" % int(float(Growth.RISES[1][4]) * growth.worth(1))))
	_main.toggle_stats()
	await process_frame
	_main.fall_screen.view.show(level, "a draugr")
	var fall_levels: Array = _main.fall_screen.view._rows.filter(func(row: Array) -> bool: return row[0] == "Level reached")
	player.inventory.new_run()
	_expect("a new hunt starts at level 1 with nothing", player.inventory.growth.level() == 1 and player.inventory.growth.taken.is_empty() and player.inventory.artifacts.held.is_empty()
		# The artifact he held when the damage was measured may have been one that lowers it: the bare 100 is the floor.
		and player.inventory.stat(&"damage", 100.0) <= maxf(damage_before, 100.0))
	level.levels = false
	_main.fall_screen.view.show(level, "a draugr")
	_expect("his fall tells the level he reached, and says nothing of level 1: %s" % [fall_levels],
		fall_levels.size() == 1 and fall_levels[0][1] > 1 and not _main.fall_screen.view._rows.any(func(row: Array) -> bool: return row[0] == "Level reached"))
	await _close()


## Each place is a realm with dead of its own, and he is told so once a hunt.
func _check_realms() -> void:
	await _open()
	var told := func(realm: Biome.Kind) -> int:
		return _main.hud._messages.filter(func(message: Array) -> bool: return (message[0] as String).begins_with(Lore.LINES[realm][0])).size()
	var names := {}
	for realm: Biome.Kind in [Biome.Kind.FORGE, Biome.Kind.ICE, Biome.Kind.BARROW]:
		var offer := MapOffer.new()
		offer.biome = realm
		_main.hud._messages.clear()
		_main.start_map(7, 11, offer)
		await process_frame
		var here := {}
		for enemy: Draugr in _main.level.enemies:
			here[enemy.spoken_name()] = true
		names[realm] = [here.has(Lore.a(Lore.FOLK[realm])), here.has(Lore.a("%s Archer" % Lore.FOLK[realm])), here.has(Lore.a("Bloated %s" % Lore.FOLK[realm])), here.has("a Fenris Whelp"), told.call(realm)]
	_expect("the forge, the ice and the barrow each have dead of their own name, and say whose they are: %s" % [names.values()],
		names.values().all(func(seen: Array) -> bool: return seen == [true, true, true, true, 1]))
	var again := MapOffer.new()
	again.biome = Biome.Kind.ICE
	_main.hud._messages.clear()
	_main.start_map(8, 12, again)
	await process_frame
	var told_twice: int = told.call(Biome.Kind.ICE)
	_main.hud._messages.clear()
	_main.start_map(1, 13, again)
	await process_frame
	_expect("a place is named once a hunt, and again on the next: %d then %d" % [told_twice, told.call(Biome.Kind.ICE)], told_twice == 0 and told.call(Biome.Kind.ICE) == 1)
	await _close()


## With auto attack on in the settings, his skills go off by themselves at the nearest enemy.
func _check_auto_fire() -> void:
	await _open()
	_main.start_map(2, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	player._grace_left = 100.0
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	var mark := level.spawn(Level.DRAUGR, player.ground + Vector2(Player.AUTO_RANGE - 120.0, 0))
	mark._speed = 0.0
	mark.max_health = 1e6
	mark.health = 1e6
	for frame: int in 40:
		await process_frame
	var idle: bool = mark.health == mark.max_health and player.cooldowns[0] == 0.0
	Settings.auto_fire = true
	for frame: int in 60:
		await process_frame
	var struck: bool = mark.health < mark.max_health
	mark.ground = player.ground + Vector2(Player.AUTO_RANGE + 200.0, 0)
	mark.position = Iso.to_screen(mark.ground)
	for frame: int in 120:
		await process_frame
	var left: float = mark.health
	for frame: int in 60:
		await process_frame
	Settings.auto_fire = false
	# The map's own boss went with the rest above: one stands in for him.
	var lord := level.spawn(Level.BOSSES[0], player.ground + Vector2(0, 150)) as Boss
	lord._speed = 0.0
	level.boss = lord
	level.awake.append(lord)
	player._auto_casts = 0
	var first_mark := player.auto_mark(mark, 2000.0)
	player._auto_casts = 1
	var second_mark := player.auto_mark(mark, 2000.0)
	var out_of_reach := player.auto_mark(mark, 60.0)
	level.awake.erase(lord)
	var asleep_mark := player.auto_mark(mark, 2000.0)
	level.boss = null
	level.enemies.erase(lord)
	lord.queue_free()
	player._auto_casts = 0
	_expect("with the boss in the fight, in reach and in sight, every second blow of his own hand is at the boss; asleep or out of reach, none is",
		[first_mark, second_mark, out_of_reach, asleep_mark] == [mark, lord, null, mark])
	var slam := SkillSpec.new()
	slam.rune = RuneLibrary.find(&"jotunn")
	slam.radius = 100.0
	_expect("with auto attack off he waits for a key, with it on he strikes the nearest enemy by himself, and none too far off: %s %s %s" % [idle, struck, mark.health == left],
		idle and struck and mark.health == left)
	_expect("a slam waits until it would land: %d" % roundi(Player.auto_reach(slam)), Player.auto_reach(slam) == Player.AUTO_SLAM + 80.0 and Player.auto_reach(player.skills[0]) == Player.AUTO_RANGE)
	await _close()



## Pointing at a slider's name picks that slider, as pointing at the slider itself does.
func _check_settings_rows() -> void:
	var kept := Settings.path
	Settings.path = ""
	var menu := SettingsMenu.new()
	root.add_child(menu)
	for frame: int in 20:
		await process_frame
	var picked: Array[bool] = []
	for label: Label in menu.find_children("*", "Label", true, false):
		if label.text != "Sound" and label.text != "Dungeon light":
			continue
		var slider: HSlider = label.get_parent().find_children("*", "HSlider", true, false)[0]
		# A headless run has no mouse over its window, so the row is told what the mouse would tell it.
		# The name itself must let the mouse through to the row.
		var row: Control = label.get_parent()
		if label.mouse_filter == Control.MOUSE_FILTER_IGNORE and row.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			row.mouse_entered.emit()
		picked.append(slider.has_focus())
	_expect("the mouse over a slider's name picks that slider: %s" % [picked], picked == [true, true])
	menu.queue_free()
	Settings.path = kept
	await process_frame


## The pointer is the aiming ring while he fights and the arrowhead wherever he chooses.
func _check_pointer() -> void:
	await _open()
	await process_frame
	var before: int = Pointer.kind
	_main.start_map(2, 11)
	for frame: int in 3:
		await process_frame
	var hunt: int = Pointer.kind
	paused = true
	for frame: int in 3:
		await process_frame
	var held: int = Pointer.kind
	paused = false
	_expect("the arrowhead before a hunt, the aiming ring in a hunt, the arrowhead again while the hunt is paused: %s" % [[before, hunt, held]],
		[before, hunt, held] == [Pointer.Kind.ARROW, Pointer.Kind.AIM, Pointer.Kind.ARROW])
	await _close()


## Shift + right click on what he wears answers instead of staying silent, also with an orb still
## on the mouse.
func _check_break_down_click() -> void:
	await _open()
	var bag := _main.player.inventory
	var screen := _main.bracer_screen
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for slot: int in bag.slots.size():
		bag.slots[slot] = null
	bag.add_orbs(Orb.Kind.EMBER, 2)
	bag.changed.emit()
	_main.toggle_bracer()
	await process_frame
	await _click(screen._bag_tiles[Orb.Kind.EMBER], MOUSE_BUTTON_RIGHT)
	var holding: bool = screen._held != null
	await _click(screen._worn_tile, MOUSE_BUTTON_RIGHT, true)
	_expect("Shift and right click on worn gear says why it stays, with an orb still on the mouse, and the orb is let go: %s %s %s" % [holding, screen._note.text, screen._held],
		holding and bag.bracer != null and screen._note.text.contains("only replaced") and screen._held == null)
	var bare := InputEventMouseButton.new()
	_expect("Shift is read from the click", not ItemTile.shift_down(bare))
	bare.shift_pressed = true
	_expect("and found when the click carries it", ItemTile.shift_down(bare))
	_main.toggle_bracer()
	await _close()


## The Controls screen gives an action a new key, and the settings file keeps it.
func _check_rebind() -> void:
	var kept := Settings.path
	Settings.path = "user://playtest_keys_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(Settings.path)
	var menu := ControlsMenu.new()
	root.add_child(menu)
	for frame: int in 5:
		await process_frame
	var rows: Array[Node] = menu.find_children("*", "Button", true, false)
	var dodge: Button = rows.filter(func(row: Button) -> bool: return row.text.begins_with("Dodge"))[0]
	_expect("every action has a row with its key, and the screen offers a way back to the shipped keys: %d %s" % [rows.size(), dodge.text],
		rows.size() == Keys.ACTIONS.size() + 2 and dodge.text == "Dodge:  Space" and rows.any(func(row: Button) -> bool: return row.text == "Reset to defaults"))
	dodge.pressed.emit()
	_expect("a chosen row waits and says how to leave it: %s" % menu._note.text, menu.is_waiting() and dodge.text == "Dodge:  ..." and menu._note.text.contains("Esc"))
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	menu._input(esc)
	_expect("Esc keeps the old key", not menu.is_waiting() and dodge.text == "Dodge:  Space" and Keys.is_default())
	dodge.pressed.emit()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	menu._input(key)
	_expect("the next key is the new one, and the row that had it takes the old: %s" % menu._note.text,
		not menu.is_waiting() and dodge.text == "Dodge:  Q" and Keys.name_of(&"skill_3") == "Space" and menu._note.text.contains("In a menu: tab to the left took Space"))
	_expect("the keys follow, and he has one attack key and no key for a second rune",
		InputMap.event_is_action(key, &"dodge") and not InputMap.event_is_action(key, &"skill_3") and BuildText.key(0) == "Left click" and BuildText.key(1) == "No key"
		and Player.SKILL_ACTIONS.size() == 1 and not rows.any(func(row: Button) -> bool: return row.text.contains("rune")))
	Keys.reset()
	Settings._loaded = false
	Settings.load_once()
	_expect("the settings file kept it", Keys.name_of(&"dodge") == "Q" and Keys.chosen().size() == 2)
	rows.filter(func(row: Button) -> bool: return row.text == "Reset to defaults")[0].pressed.emit()
	Settings._loaded = false
	Settings.load_once()
	_expect("reset brings the shipped keys back, in the file too", Keys.is_default() and dodge.text == "Dodge:  Space")
	menu.queue_free()
	DirAccess.remove_absolute(Settings.path)
	Settings.path = kept
	await process_frame


## The menus keep to what players expect of menus: lists wrap, a slider tells its number,
## settings can go back to how the game came, and giving up is asked twice with the safe answer first.
func _check_menu_standards() -> void:
	var kept := Settings.path
	Settings.path = ""
	var menu := SettingsMenu.new()
	root.add_child(menu)
	menu.focus_first()
	for frame: int in 5:
		await process_frame
	var stops := menu.stops()
	_expect("up from the first row is the last, down from the last the first", stops[0].get_node(stops[0].focus_neighbor_top) == stops[-1] and stops[-1].get_node(stops[-1].focus_neighbor_bottom) == stops[0])
	var sound: HSlider = menu._shown[&"sound_volume"]
	var amount: Label = sound.get_parent().get_child(3)
	sound.value = 0.35
	_expect("a slider tells its number: %s" % amount.text, amount.text == "35%" and is_equal_approx(Settings.sound_volume, 0.35))
	(menu._shown[&"auto_fire"] as Button).button_pressed = true
	(menu._shown[&"brightness"] as HSlider).value = 0.9
	var changed: bool = Settings.auto_fire and is_equal_approx(Settings.brightness, 0.9)
	stops.filter(func(stop: Control) -> bool: return stop is Button and (stop as Button).text == "Reset to defaults")[0].pressed.emit()
	_expect("Reset to defaults puts the page back as the game came: %s %s" % [amount.text, (menu._shown[&"auto_fire"] as Button).text],
		changed and not Settings.auto_fire and is_equal_approx(Settings.brightness, 0.5) and is_equal_approx(Settings.sound_volume, 0.8) and amount.text == "80%" and (menu._shown[&"auto_fire"] as Button).text.ends_with("off"))
	menu.queue_free()
	Settings.path = kept
	await _open()
	_main.start_map(2, 11)
	await process_frame
	paused = true
	_main.pause_menu.open()
	await process_frame
	var gave := [0]
	_main.pause_menu.gave_up.connect(func() -> void: gave[0] += 1)
	_main.pause_menu._page.stops().filter(func(stop: Control) -> bool: return (stop as Button).text == "Give up the hunt")[0].pressed.emit()
	await process_frame
	var asked := _main.pause_menu._page.stops()
	_expect("giving up is asked once more, and the safe answer has the keys: %s" % [asked.map(func(stop: Control) -> String: return (stop as Button).text)],
		gave[0] == 0 and asked.size() == 2 and (asked[0] as Button).text == "Keep hunting" and asked[0].has_focus())
	_main.pause_menu.back()
	await process_frame
	_expect("back from the question is the pause list, the hunt not given up", gave[0] == 0 and (_main.pause_menu._page.stops()[0] as Button).text == "Continue")
	_main.pause_menu.back()
	paused = false
	await _close()


## In a bare run a boss's blow shows for less long: 30% less for one of his body, half for one that reaches far.
func _check_windups() -> void:
	await _open("", &"mjolnir")
	var level := _main.level
	var player := _main.player
	player.skills.clear()
	Bare.deathless = true
	var shown: Array[float] = []
	for scene: PackedScene in [Level.BOSSES[0], Level.BOSSES[1], Level.BOSSES[2]]:
		var boss: Boss = level.spawn(scene, player.ground + Vector2(100, 0))
		for attack: int in {0: [0, 1, 2, 3], 1: [0, 1, 2, 3], 2: [0, 1]}[Level.BOSSES.find(scene)]:
			boss.call(&"_begin_attack", attack)
			shown.append(snappedf(boss._timer, 0.001))
		if boss is Seer:
			(boss as Seer)._lay_curse()
			shown.append(snappedf((boss._warnings.back() as Curse)._fuse, 0.001))
		for warning: Node2D in boss._warnings:
			if is_instance_valid(warning):
				warning.queue_free()
		boss.queue_free()
		level.enemies.erase(boss)
		level.awake.erase(boss)
	_expect("each attack of a boss shows for its share of the time: %s" % [shown], str(shown) == str([0.595, 0.7, 0.475, 0.55, 0.475, 0.225, 0.25, 0.49, 0.45, 0.56, 0.49]))
	Bare.deathless = false
	await _frames(3)


## The spearman thrusts down a strip he shows first: it hurts who stays in it, not who steps aside or dodges.
func _check_spearman() -> void:
	await _open("", &"mjolnir")
	var level := _main.level
	var player := _main.player
	var of_nine := range(9).map(func(index: int) -> PackedScene: return level._kind(index))
	var of_five := range(5).map(func(index: int) -> PackedScene: return level._kind(index))
	_expect("a group of the first stage has claws, spears and leapers, a small one too", [of_nine.count(Level.DRAUGR), of_nine.count(Level.SPEARMAN), of_nine.count(Level.LEAPER)] == [4, 3, 2]
		and [of_five.count(Level.DRAUGR), of_five.count(Level.SPEARMAN), of_five.count(Level.LEAPER)] == [3, 1, 1])
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	player.skills.clear()
	var results: Array = []
	for how: String in ["stays", "steps", "dodges"]:
		player._grace_left = 0.0
		player._dodge_left = 0.0
		player.health = player.max_health()
		var stood := player.ground
		var man: Spearman = level.spawn(Level.SPEARMAN, stood + Vector2(125, 0))
		man._rest = 0.0
		level.wake(man)
		for frame: int in 60:
			await process_frame
			if man.is_thrusting():
				break
		var warned: bool = man.is_thrusting() and is_instance_valid(man._lane)
		if how == "steps":
			player.place(stood + Vector2(0, 45))
		var hurt_early := false
		for frame: int in 60:
			if how == "dodges":
				player._dodge_left = 0.05
				player.ground = stood
			await process_frame
			if not man.is_thrusting():
				break
			hurt_early = hurt_early or player.health < player.max_health()
		results.append([warned, hurt_early, player.health < player.max_health(), man.ground.distance_to(stood) > man.touch_range(), is_equal_approx(man.max_health, 12.0)])
		player._dodge_left = 0.0
		man.queue_free()
		level.enemies.erase(man)
		level.awake.erase(man)
		player.place(stood)
		await process_frame
	_expect("he shows a strip, hurts who stays in it and nobody else, and stops short of him: %s" % [results],
		results == [[true, false, true, true, true], [true, false, false, true, true], [true, false, false, true, true]])
	# Struck down as he aims, he takes his strip with him.
	var last: Spearman = level.spawn(Level.SPEARMAN, player.ground + Vector2(125, 0))
	last._rest = 0.0
	level.wake(last)
	for frame: int in 60:
		await process_frame
		if last.is_thrusting():
			break
	var lane := last._lane
	last.take_hit({&"physical": 500.0}, Vector2(200, 0))
	await _frames(3)
	var bars := func() -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return node is HealthBar)
	var bar_left: Array = bars.call()
	_expect("his bar stays a moment and drains", bar_left.size() == 1 and bar_left[0].visible and bar_left[0]._share == 0.0 and bar_left[0]._lost > 0.9)
	_expect("one who falls takes his strip with him, and leaves his spear by his body", not is_instance_valid(lane) and not is_instance_valid(last))
	await _frames(40)
	_expect("and then the bar is gone", bars.call().is_empty())
	# Struck but standing, each cries in its own voice: not at every quick blow, and not when it falls.
	var cries: Array = []
	for scene: PackedScene in [Level.DRAUGR, Level.WOLF, Level.BOSSES[0]]:
		var one: Draugr = level.spawn(scene, player.ground + Vector2(150, 0))
		one.max_health = 1000.0
		one.health = 1000.0
		level.wake(one)
		var heard := func() -> int: return int(Sound.play_counts.get(one.cry, 0))
		var first: int = heard.call()
		one.take_hit({&"physical": 10.0}, Vector2.ZERO)
		one.take_hit({&"physical": 10.0}, Vector2.ZERO)
		var twice: int = heard.call()
		await _frames(60)
		one.take_hit({&"physical": 10.0}, Vector2.ZERO)
		var later: int = heard.call()
		await _frames(60)
		if not one is Boss:
			one.take_hit({&"physical": 5000.0}, Vector2.ZERO)
		cries.append([one.cry, twice - first, later - twice, heard.call() - later])
		if one is Boss:
			level.enemies.erase(one)
			level.awake.erase(one)
			one.queue_free()
		await process_frame
	_expect("struck but standing they cry, each kind in its own voice: %s" % [cries],
		cries == [[&"draugr_hurt", 1, 1, 0], [&"wolf_hurt", 1, 1, 0], [&"brute_hurt", 1, 1, 0]])


## The son of Muspel sweeps through a slice he shows first, sets it on fire, and is at home in lava.
func _check_muspel() -> void:
	await _open("", &"mjolnir")
	var level := _main.level
	var player := _main.player
	var of_nine := func() -> Array: return range(9).map(func(index: int) -> PackedScene: return level._kind(index))
	var in_barrow: int = of_nine.call().count(Level.MUSPEL)
	_main._start_bare_stage(3)
	var in_ice: int = of_nine.call().count(Level.MUSPEL)
	_main._start_bare_stage(2)
	await process_frame
	_expect("sons of Muspel walk the forges and nowhere else", [in_barrow, in_ice] == [0, 0] and of_nine.call().count(Level.MUSPEL) >= 1 and level.enemies.any(func(one: Draugr) -> bool: return one.kind == &"muspel"))
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	level.ambushes.clear()
	for old: Mire in level.mires:
		old.queue_free()
	level.mires.clear()
	player.skills.clear()
	var stood := player.ground
	var fires := func() -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return node is FireTrail and not node.is_queued_for_deletion())
	var results: Array = []
	for how: String in ["stays", "backs", "behind", "dodges"]:
		player._grace_left = 0.0
		player._dodge_left = 0.0
		player.health = player.max_health()
		player.place(stood)
		var man: Muspel = level.spawn(Level.MUSPEL, stood + Vector2(80, 0))
		man._rest = 0.0
		level.wake(man)
		for frame: int in 60:
			await process_frame
			if man.is_sweeping():
				break
		var warned := man.is_sweeping() and is_instance_valid(man._slice)
		if how == "backs":
			player.place(man.ground + Vector2(-Muspel.SWEEP_REACH - 12.0, 0))
		elif how == "behind":
			player.place(man.ground + Vector2(70, 0))
		var hurt_early := false
		for frame: int in 60:
			if how == "dodges":
				player._dodge_left = 0.05
				player.ground = stood
			await process_frame
			if not man.is_sweeping():
				break
			hurt_early = hurt_early or player.health < player.max_health()
		results.append([warned, hurt_early, player.max_health() - player.health, fires.call().size()])
		player._dodge_left = 0.0
		man.queue_free()
		level.enemies.erase(man)
		level.awake.erase(man)
		for fire: Node in fires.call():
			fire.queue_free()
		await process_frame
	_expect("he shows a slice, hurts who stays in it and nobody else, and leaves fire: %s" % [results],
		results == [[true, false, 10.0, 1], [true, false, 0.0, 1], [true, false, 0.0, 1], [true, false, 0.0, 1]])
	# The fire burns who walks into it, does not spare him from a claw, and goes out.
	var one: Muspel = level.spawn(Level.MUSPEL, stood + Vector2(80, 0))
	one._from = one.ground
	one._way = Vector2.LEFT
	one._set_fire()
	one.set_process(false)
	one.ground = stood + Vector2(500, 0)
	player.place(stood)
	player.health = player.max_health()
	player._grace_left = 0.0
	await _frames(12)
	var at_once := player.max_health() - player.health
	await _frames(20)
	var burnt := player.max_health() - player.health
	player.take_damage(5.0)
	_expect("the ground burns him, but not at once, and a claw hurts him there too: %.1f, %.1f" % [at_once, burnt], at_once == 0.0 and burnt == 2.0 and player.max_health() - player.health == 7.0)
	await _frames(120)
	_expect("and it goes out", fires.call().is_empty())
	# Lava is home to him, and fire does half.
	var lava := Mire.create(one.ground, 1, Mire.REACH, Mire.Kind.LAVA)
	level.mires.append(lava)
	level.actors.add_child(lava)
	one._scald()
	var unhurt := one.health == one.max_health and one._footing() == 1.0 and level.slow_at(one.ground) < 1.0
	one.max_health = 1000.0
	one.health = 1000.0
	one.take_hit({&"fire": 100.0, &"physical": 10.0}, Vector2.ZERO)
	_expect("lava neither slows nor burns him, and fire does half", unhurt and one.health == 940.0)
	# Struck down as he aims, he takes his slice with him.
	one.set_process(true)
	one.ground = player.ground + Vector2(80, 0)
	one._rest = 0.0
	for frame: int in 60:
		await process_frame
		if one.is_sweeping():
			break
	var slice := one._slice
	one.take_hit({&"physical": 5000.0}, Vector2(200, 0))
	await _frames(3)
	_expect("one who falls takes his slice with him", not is_instance_valid(slice) and not is_instance_valid(one))
	await _close()


## The leaper jumps from afar onto where the hunter stood when it crouched: a step aside saves him.
func _check_leaper() -> void:
	await _open()
	_main.start_map(2, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	var kinds: Array[bool] = []
	for depth: int in [1, 2, 6]:
		level.depth = depth
		var leapers := 0
		for index: int in 8:
			leapers += int(level._kind(index) == Level.LEAPER)
		kinds.append(leapers == level.leapers_in_pack())
	level.depth = 2
	_expect("no leaper on the first map, one a pack from the second, two from the sixth: %s" % [kinds], kinds == [true, true, true] and level.leapers_in_pack() == 1)
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	var results: Array = []
	for stay: bool in [true, false]:
		player._grace_left = 0.0
		player.health = player.max_health()
		var leaper: Leaper = level.spawn(Level.LEAPER, player.ground + Vector2(240, 0))
		leaper._rest = 0.0
		level.wake(leaper)
		for frame: int in 120:
			await process_frame
			if leaper.is_leaping():
				break
		var warned: bool = leaper.is_leaping() and is_instance_valid(leaper._ring)
		var stood := player.ground
		if not stay:
			player.ground += Vector2(0, 140)
			player.position = Iso.to_screen(player.ground)
		for frame: int in 120:
			await process_frame
			if not leaper.is_leaping():
				break
		results.append([warned, leaper.ground.distance_to(stood) < 12.0, player.health < player.max_health()])
		leaper.queue_free()
		level.enemies.erase(leaper)
		level.awake.erase(leaper)
		await process_frame
	_expect("it shows a ring, lands where he stood and hurts him there; a step aside and it hits nothing: %s" % [results],
		results == [[true, true, true], [true, true, false]])
	var near: Leaper = level.spawn(Level.LEAPER, player.ground + Vector2(60, 0))
	near._rest = 0.0
	near._speed = 0.0
	level.wake(near)
	for frame: int in 30:
		await process_frame
	_expect("up close it does not jump", not near.is_leaping() and near.kind_name.ends_with("Leaper"))
	near.queue_free()
	level.enemies.erase(near)
	level.awake.erase(near)
	await _close()


## Archers shoot ahead of a running hunter and loose twice on late maps; a warlock mends the others and casts at him.
func _check_ranged_threat() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	_expect("a warlock with every third pack from the third map, none before", level.has_warlock(2) and not level.has_warlock(1) and Level.WARLOCKS_FROM == 3)
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	player._grace_left = 1000.0
	var archer: Archer = level.spawn(Level.ARCHER, player.ground + Vector2(300, 0))
	archer._speed = 0.0
	player._velocity = Vector2(0, 200)
	var ahead := archer.aim_point()
	player._velocity = Vector2.ZERO
	_expect("an archer aims ahead of a running hunter and straight at a standing one: %s" % [ahead - player.ground],
		ahead.y > player.ground.y + 60.0 and is_equal_approx(ahead.x, player.ground.x) and archer.aim_point().is_equal_approx(player.ground))
	var arrows := func() -> int: return level.get_children().filter(func(node: Node) -> bool: return node is Arrow).size() + level.find_children("*", "Arrow", true, false).size()
	var shots: Array[int] = []
	for depth: int in [3, Archer.VOLLEY_FROM]:
		level.depth = depth
		for old: Node in level.find_children("*", "Arrow", true, false):
			old.free()
		archer._reload_left = 0.0
		archer._second = false
		archer._state = Draugr.State.CHASE
		level.wake(archer)
		var seen := {}
		for frame: int in 110:
			await process_frame
			for arrow: Node in level.find_children("*", "Arrow", true, false):
				seen[arrow.get_instance_id()] = true
		shots.append(seen.size())
	level.depth = 3
	_expect("one arrow a draw on early maps, two from the sixth: %s" % [shots], shots == [1, 2])
	archer.queue_free()
	level.enemies.erase(archer)
	level.awake.erase(archer)
	var warlock: Warlock = level.spawn(Level.WARLOCK, player.ground + Vector2(260, 0))
	warlock._speed = 0.0
	var hurt := level.spawn(Level.DRAUGR, player.ground + Vector2(200, 80))
	hurt._speed = 0.0
	hurt.damage = 0.0
	var far := level.spawn(Level.DRAUGR, player.ground + Vector2(260 + Warlock.MEND_REACH + 80.0, 0))
	far._speed = 0.0
	far.damage = 0.0
	for enemy: Draugr in [warlock, hurt, far]:
		level.wake(enemy)
	hurt.health = hurt.max_health * 0.4
	far.health = far.max_health * 0.4
	warlock.health = warlock.max_health * 0.5
	warlock._mend_left = 0.0
	warlock._bolt_left = 100.0
	for frame: int in 5:
		await process_frame
	_expect("a warlock mends the wounded near her, not those far off, not herself: %.2f %.2f %.2f" % [hurt.health / hurt.max_health, far.health / far.max_health, warlock.health / warlock.max_health],
		is_equal_approx(hurt.health, hurt.max_health * (0.4 + Warlock.MEND_SHARE)) and is_equal_approx(far.health, far.max_health * 0.4) and is_equal_approx(warlock.health, warlock.max_health * 0.5))
	hurt.health = hurt.max_health
	far.health = far.max_health
	warlock._mend_left = 0.0
	for frame: int in 5:
		await process_frame
	_expect("with no one wounded she saves it", warlock._mend_left <= 0.0)
	player._grace_left = 0.0
	player.health = player.max_health()
	warlock._bolt_left = 0.0
	for frame: int in 180:
		await process_frame
		if player.health < player.max_health():
			break
	_expect("and her bolt hurts a hunter who stands in its line", player.health < player.max_health() and warlock.kind_name == "Seidkona")
	for enemy: Draugr in [warlock, hurt, far]:
		enemy.queue_free()
		level.enemies.erase(enemy)
		level.awake.erase(enemy)
	await _close()


## A kill hands nothing over: it leaves a shard to walk to, and no loot. Loot is a boss's and a chest's.
func _check_exp_shards() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	var growth := player.inventory.growth
	level.levels = true
	level.shard_luck = 100.0
	_main.ceremonies = false
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	player._grace_left = 1000.0
	var of_kind := func(kind: Variant) -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind) and not node.is_queued_for_deletion())
	var xp_before := growth.xp
	var level_before := growth.level()
	var far := level.spawn(Level.DRAUGR, player.ground + Vector2(260, 0))
	far.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	var elite := level.spawn(Level.DRAUGR, player.ground + Vector2(260, 40))
	elite.make_elite(0)
	elite.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	for frame: int in 30:
		await process_frame
	var shards: Array = of_kind.call(ExpShard)
	_expect("a kill far off gives nothing yet and leaves a shard, an elite's worth more: %s" % [shards.map(func(shard: ExpShard) -> int: return shard.worth)],
		growth.xp == xp_before and growth.level() == level_before and shards.map(func(shard: ExpShard) -> int: return shard.worth) == [Growth.KILL, Growth.ELITE])
	_expect("and no loot, not even from an elite: %d drops" % of_kind.call(Drop).size(), of_kind.call(Drop).is_empty())
	var lay: Vector2 = (shards[0] as ExpShard).ground
	for frame: int in 60:
		await process_frame
	_expect("a shard lies where it fell until he comes", (shards[0] as ExpShard).ground == lay)
	player.place(lay + Vector2(-ExpShard.PULL + 15.0, 0))
	for frame: int in 60:
		await process_frame
	var gained := (growth.level() - level_before) * 1000 + growth.xp - xp_before
	_expect("near him they fly to him and count: %d left" % of_kind.call(ExpShard).size(), of_kind.call(ExpShard).is_empty() and (gained > 0 or growth.level() > level_before))
	var taken_before := growth.taken.size() * 1000 + growth.xp + growth.level() * 100000
	player.place(level.map.start_at())
	level.boss.ground = level.map.boss_at()
	level.boss.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	await process_frame
	var boss_shards: Array = of_kind.call(ExpShard)
	_expect("a boss still drops loot, and his shard is worth the most", not of_kind.call(Drop).is_empty() and boss_shards.size() == 1 and (boss_shards[0] as ExpShard).worth == Growth.BOSS)
	var gap_before: float = (boss_shards[0] as ExpShard).ground.distance_to(player.ground)
	# Time runs slow for a moment when a boss falls.
	for frame: int in 100:
		await process_frame
	_expect("it comes to him from across the map: %d then" % gap_before, gap_before > 300.0
		and (of_kind.call(ExpShard).is_empty() or (boss_shards[0] as ExpShard).ground.distance_to(player.ground) < gap_before - 200.0))
	for frame: int in 240:
		await process_frame
	_expect("and is his", of_kind.call(ExpShard).is_empty() and growth.taken.size() * 1000 + growth.xp + growth.level() * 100000 != taken_before)
	# Left to its own luck, most of the many leave nothing, and the rarer kinds leave more, in a color of their own.
	level.shard_luck = 1.0
	var many := 300
	for kill: int in many:
		level.spawn(Level.DRAUGR, player.ground + Vector2(400, 0)).take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	var left: int = of_kind.call(ExpShard).size()
	var named := level.spawn(Level.DRAUGR, player.ground + Vector2(400, 40))
	named.make_elite(0)
	named.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	level.shard_luck = 100.0
	level.spawn(Level.CHANTER, player.ground + Vector2(400, 80)).take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	var worths := {}
	for shard: ExpShard in of_kind.call(ExpShard):
		worths[shard.worth] = shard.color()
	_expect("one kill in five leaves a shard, a named one always, and each worth has its color: %d of %d, %s" % [left, many, worths.keys()],
		left > many * Growth.odds(Growth.KILL) * 0.6 and left < many * Growth.odds(Growth.KILL) * 1.4 and of_kind.call(ExpShard).size() == left + 2
		and worths.keys() == [Growth.KILL, Growth.ELITE, Growth.RARE] and worths.values().all(func(color: Color) -> bool: return worths.values().count(color) == 1))
	await _close()


## A warlock's mending is a chain, and Menace turns every enemy up from one place.
func _check_menace() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	player._grace_left = 1000.0
	var warlock: Warlock = level.spawn(Level.WARLOCK, player.ground + Vector2(200, 0))
	var stand := func(way: Vector2, share: float) -> Draugr:
		var foe := level.spawn(Level.DRAUGR, warlock.ground + way)
		foe._speed = 0.0
		foe.damage = 0.0
		level.wake(foe)
		foe.health = foe.max_health * share
		return foe
	warlock._speed = 0.0
	level.wake(warlock)
	# Two clusters in her reach, each with a worst one and four beside it, and one more wounded far from both.
	var worst_a: Draugr = stand.call(Vector2(300, 0), 0.1)
	var worst_b: Draugr = stand.call(Vector2(-300, 0), 0.2)
	var beside: Array[Draugr] = []
	for i: int in 4:
		beside.append(stand.call(Vector2(300, 0) + Vector2(0, 30.0 + 30.0 * i), 0.5))
	var alone: Draugr = stand.call(Vector2(0, 300), 0.6)
	var whole: Draugr = stand.call(Vector2(-300, 40), 1.0)
	var links := warlock.chain()
	var reached := links.map(func(link: Array) -> Draugr: return link[1])
	_expect("her mending goes to the two worst wounded, and from each to the three wounded closest to it: %d links" % links.size(),
		links.size() == 5 and reached.slice(0, 2) == [worst_a, worst_b] and reached.slice(2) == beside.slice(0, 3) and not reached.has(alone) and not reached.has(whole)
		and links.slice(2).all(func(link: Array) -> bool: return link[0] == worst_a))
	warlock._mend_left = 0.0
	warlock._bolt_left = 100.0
	for frame: int in 5:
		await process_frame
	_expect("each of them is mended once, the rest not: %.2f %.2f %.2f %.2f" % [worst_a.health / worst_a.max_health, beside[0].health / beside[0].max_health, beside[3].health / beside[3].max_health, alone.health / alone.max_health],
		is_equal_approx(worst_a.health, worst_a.max_health * (0.1 + Warlock.MEND_SHARE)) and is_equal_approx(beside[0].health, beside[0].max_health * (0.5 + Warlock.MEND_SHARE))
		and is_equal_approx(beside[3].health, beside[3].max_health * 0.5) and is_equal_approx(alone.health, alone.max_health * 0.6))
	_expect("green lines show who", level.actors.get_children().any(func(node: Node) -> bool: return node is MendChain and (node as MendChain)._links.size() == 10))
	var calm := level.spawn(Level.DRAUGR, player.ground + Vector2(400, 300))
	var calm_boss_health := level.boss.max_health
	var calm_packs := [level.leapers_in_pack(), level.has_warlock(1), level.has_warlock(2)]
	Menace.wild()
	var wild := level.spawn(Level.DRAUGR, player.ground + Vector2(400, 330))
	var wild_packs := [level.leapers_in_pack(), level.has_warlock(1), level.has_warlock(2)]
	var tougher := wild.max_health / calm.max_health
	var harder := wild.damage / calm.damage
	_main.start_map(3, 11)
	await process_frame
	var wild_boss_health := _main.level.boss.max_health
	var wild_count := _main.level.enemies.size()
	Menace.calm()
	_main.start_map(3, 11)
	await process_frame
	_expect("Menace turns enemies up from one place: health x%.2f, damage x%.2f, the boss x%.2f" % [tougher, harder, wild_boss_health / calm_boss_health],
		is_equal_approx(tougher, Menace.eased(1.6, 3)) and is_equal_approx(harder, Menace.eased(1.8, 3)) and is_equal_approx(wild_boss_health / calm_boss_health, Menace.eased(1.5, 3)))
	_expect("and fills the packs: %d enemies against %d, kinds %s against %s" % [wild_count, _main.level.enemies.size(), wild_packs, calm_packs],
		wild_count > _main.level.enemies.size() * 1.08 and wild_packs == [2, true, false] and calm_packs == [1, false, true])
	await _close()


## While the boss lives the dead keep coming from past the edge of the screen. They stop when he falls.
func _check_swarm_stage() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	player._grace_left = 100000.0
	for frame: int in 600:
		await process_frame
	_expect("with its knob at nothing no swarm comes", level.swarm.groups == 0 and level.swarm.time == 0.0 and not level.swarm.is_coming())
	Menace.swarm = 1.0
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	await process_frame
	await process_frame
	var first_size := level.swarm.size()
	var group := level.swarm.send()
	_expect("a group rises past the edge of the screen, on ground he can be reached from, and comes for him: %d" % group.size(),
		group.size() == first_size and first_size >= Swarm.SIZE
		and group.all(func(enemy: Draugr) -> bool: return level.awake.has(enemy) and not level.map.is_blocked(enemy.ground) and Swarm.is_off_screen(enemy.ground, player.ground) or enemy.ground.distance_to(player.ground) > Swarm.EDGE.x - Swarm.SPREAD))
	var outrun: Draugr = group[0]
	var kept_up: Draugr = group[1]
	var kept_at := kept_up.ground
	outrun.ground = player.ground + Vector2(Swarm.EDGE.x * Swarm.LOST + 300.0, 0.0)
	outrun.health = outrun.max_health * 0.5
	var came_back := level.swarm.regroup()
	_expect("one of the swarm he has outrun rises anew past the edge of the screen, whole, and one that kept up stays where it is: %d px off" % roundi(outrun.ground.distance_to(player.ground)),
		came_back == ([outrun] as Array[Draugr]) and not Swarm.is_lost(outrun.ground, player.ground) and Swarm.is_off_screen(outrun.ground, player.ground)
		and not level.map.is_blocked(outrun.ground) and is_equal_approx(outrun.health, outrun.max_health) and level.awake.has(outrun) and kept_up.ground == kept_at)
	var first_gap := level.swarm.gap()
	level.swarm.time = 150.0
	_expect("the longer he takes, the larger and the closer together: %d then %d, %.1f s then %.1f s" % [first_size, level.swarm.size(), first_gap, level.swarm.gap()],
		level.swarm.size() == first_size + 5 and level.swarm.gap() < first_gap - 3.0 and level.swarm.gap() >= Swarm.LEAST_GAP)
	level.swarm.time = 0.0
	var groups_before := level.swarm.groups
	for frame: int in 520:
		await process_frame
	_expect("they come by themselves: %d groups in under nine seconds" % (level.swarm.groups - groups_before), level.swarm.groups > groups_before)
	# The floor: with the crowd's knob on, the screen is filled back up, with the weak.
	Menace.crowd = 1.0
	Menace.fodder_health = 0.45
	Menace.fodder_damage = 0.6
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	# A stage starts thin: a quarter of its floor at first, all of it once the clock has run its ramp.
	level.swarm.time = 0.0
	var floor_first := level.swarm.floor_now()
	level.swarm.time = Swarm.FLOOR_RAMP / 2.0
	var floor_midway := level.swarm.floor_now()
	level.swarm.time = Swarm.FLOOR_RAMP
	var floor_here := level.swarm.floor_now()
	for frame: int in 480:
		await process_frame
	_expect("the swarm fills the screen back up to its floor: %d awake, floor %d" % [level.awake.size(), floor_here],
		floor_here == Swarm.FLOOR + Swarm.FLOOR_GROWS * 2 and level.awake.size() >= floor_here and level.awake.size() <= Swarm.MOST
		and floor_first == int(floor_here * Swarm.FLOOR_START) and floor_midway > floor_first and floor_midway < floor_here)
	var plain := level.spawn(Level.DRAUGR, player.ground + Vector2(260, 0))
	var weak: Array[Draugr] = level.awake.filter(func(enemy: Draugr) -> bool: return enemy.is_fodder and enemy.elite_name == "")
	_expect("the many are weak: %.0f health against %.0f" % [weak[0].max_health if not weak.is_empty() else -1.0, plain.max_health],
		weak.size() > level.awake.size() / 2 and is_equal_approx(weak[0].max_health, plain.max_health * 0.45) and is_equal_approx(weak[0].damage, plain.damage * 0.6))
	var ring := level.swarm.rush()
	_expect("a rush is a ring of the weak past the screen's edge: %d of %d" % [ring.size(), level.swarm.rush_size()],
		ring.size() >= level.swarm.rush_size() - 2 and ring.size() <= level.swarm.rush_size()
		and ring.all(func(enemy: Draugr) -> bool: return enemy.is_fodder and level.awake.has(enemy) and not level.map.is_blocked(enemy.ground)))
	level.swarm.rushes = 0
	level.swarm.time = Swarm.RUSH_EACH - 0.05
	for frame: int in 12:
		await process_frame
	_expect("one comes each minute by itself", level.swarm.rushes == 1)
	# The hunt: a pack that sleeps is called to him, and the boss's own stay with the boss.
	var guard := level.spawn(Level.DRAUGR, level.boss.ground + Vector2(80, 0))
	var sleeper := level.spawn(Level.DRAUGR, player.ground + Vector2(240, 0))
	var called := level.call_sleeper()
	_expect("the nearest sleeping pack is called, not the boss nor who stands with him",
		called == sleeper and level.awake.has(sleeper) and not level.awake.has(guard) and not level.awake.has(level.boss) and level.call_sleeper() == null)
	Menace.crowd = 0.0
	Menace.fodder_health = 1.0
	Menace.fodder_damage = 1.0
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	await process_frame
	level.swarm.groups = Swarm.ELITE_EACH * Swarm.WARLOCK_EACH - 1
	var special := level.swarm.send()
	_expect("now and then an elite leads them and a warlock comes along", special[0].elite_name != "" and special.any(func(enemy: Draugr) -> bool: return enemy is Warlock))
	level.swarm.groups = 0
	level.awake.append(level.boss)
	var fight_size := level.swarm.size()
	var fight := level.swarm.send()
	level.awake.erase(level.boss)
	_expect("with the boss in the fight a group is two that come to blows and half of the rest, who stand back with bow or spell: %d where %d would come" % [fight.size(), fight_size],
		level.swarm.groups == 1 and fight.size() == Swarm.BOSS_MELEE + ceili((fight_size - Swarm.BOSS_MELEE) / 2.0) and fight.size() < fight_size
		and fight.slice(Swarm.BOSS_MELEE).all(func(enemy: Draugr) -> bool: return enemy is Archer or enemy is Warlock or enemy is Chanter or enemy is Hexer))
	level.boss.ground = level.map.boss_at() + Vector2(150, 60)
	var fell_at := level.boss.ground
	level.boss.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	await process_frame
	var groups_at_fall := level.swarm.groups
	for frame: int in 700:
		await process_frame
	_expect("when the boss falls the swarm ends and the way on opens where he fell", level.swarm.groups == groups_at_fall and not level.swarm.is_coming()
		and level.portal != null and level.portal.ground.distance_to(fell_at) < 60.0 and level.portal.ground.distance_to(level.map.boss_at()) > 80.0)
	# With the knob for it the dead keep coming after the boss, in waves that harden, and the clock runs on.
	var quiet_clock := level.is_timed()
	Menace.endless = true
	var weak_of := func(group: Array[Draugr]) -> Array[Draugr]: return group.filter(func(enemy: Draugr) -> bool: return enemy.is_fodder and enemy.elite_name == "")
	level.swarm.tick(0.1)
	level.swarm.groups = 0
	var clock_before := level.time_left
	level._run_clock(1.0)
	var wave_one: Array[Draugr] = weak_of.call(level.swarm.send())
	var first_wave := level.swarm.wave()
	var first_elites := level.swarm.elite_each()
	level.swarm.after = Swarm.WAVE_EACH * 3.0 + 1.0
	level.swarm.tick(0.1)
	level.swarm.groups = 0
	var late := level.swarm.send()
	var wave_four: Array[Draugr] = weak_of.call(late)
	_expect("with the boss fallen the dead keep coming and the clock runs on; each wave has more health and a harder blow, and elites lead more often: wave %d then %d, health %.0f then %.0f" % [first_wave, level.swarm.wave(), wave_one[0].max_health if not wave_one.is_empty() else 0.0, wave_four[0].max_health if not wave_four.is_empty() else 0.0],
		not quiet_clock and level.is_endless() and level.is_timed() and level.swarm.is_coming() and is_equal_approx(level.time_left, clock_before - 1.0)
		and first_wave == 1 and level.swarm.wave() == 4 and first_elites == Swarm.ELITE_EACH and level.swarm.elite_each() == 1 and late[0].elite_name != ""
		and not wave_one.is_empty() and not wave_four.is_empty()
		and is_equal_approx(wave_four[0].max_health / wave_one[0].max_health, (1.0 + Swarm.WAVE_HEALTH * 4.0) / (1.0 + Swarm.WAVE_HEALTH))
		and is_equal_approx(wave_four[0].damage / wave_one[0].damage, (1.0 + Swarm.WAVE_DAMAGE * 4.0) / (1.0 + Swarm.WAVE_DAMAGE)))
	Menace.endless = false
	_expect("without that knob the map is quiet after the boss and the clock stands", not level.is_endless() and not level.is_timed() and not level.swarm.is_coming())
	Menace.swarm = 0.0
	await _close()


## Who walks in to the boss does not walk out while the boss lives.
func _check_seal() -> void:
	await _open()
	_main.level.locks = true
	_main.start_map(2, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	player._grace_left = 100000.0
	var gates := level.map.gates()
	_expect("the arena has a gate, and nothing is shut before he is in: %d cells" % gates.size(), not gates.is_empty() and not level.sealed and level.seals.is_empty())
	var gate := DungeonMap.to_ground(Vector2(gates[0]))
	player.ground = gate
	for frame: int in 5:
		await process_frame
	_expect("on the threshold nothing shuts", not level.sealed and not level.awake.has(level.boss))
	player.ground = level.map.boss_at() + Vector2(120, 0)
	for frame: int in 5:
		await process_frame
	_expect("inside, the gates shut behind him and the boss wakes", level.sealed and level.seals.size() == gates.size() and level.awake.has(level.boss))
	player.ground = gate + gate.direction_to(level.map.boss_at()) * 120.0
	for i: int in 40:
		player._step(player.ground.direction_to(gate) * 14.0)
	_expect("he cannot walk out: %.0f from the gate" % player.ground.distance_to(gate), level.map.in_arena(DungeonMap.to_cell(player.ground)) and player.ground.distance_to(gate) < 130.0)
	var bars := level.seals.duplicate()
	level.boss.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	await process_frame
	for i: int in 40:
		player._step(player.ground.direction_to(gate) * 14.0)
	_expect("when the boss falls the gates open", not level.sealed and level.seals.is_empty() and player.ground.distance_to(gate) < 20.0)
	# The prize of the boss may hold the game still: gone, or on their way out.
	_expect("and the bars fade", bars.all(func(bar: Seal) -> bool: return not is_instance_valid(bar) or bar._opening >= 0.0))
	# The boss's fall slows the world for a moment: let it pass, or the next check starts inside it.
	for frame: int in 240:
		await process_frame
	await _close()


## A map has a clock. It is shown, it turns red and is heard at the end, and when it is out he falls.
## Arrows at the screen's edge point at the awake boss and elites he cannot see.
func _check_pointers() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	var hud := _main.hud
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	player._grace_left = 1000.0
	player.place(level.map.start_at())
	for frame: int in 20:
		await process_frame
	_expect("no arrows while nothing hunts him", hud.pointers().is_empty())
	# Held still where they are put, so the walls do not bring them back in.
	var stand := func(offset: Vector2) -> Draugr:
		var elite := level.spawn(Level.DRAUGR, player.ground)
		elite.make_elite(0)
		elite.process_mode = Node.PROCESS_MODE_DISABLED
		elite.ground = player.ground + offset
		elite.position = Iso.to_screen(elite.ground)
		level.awake.append(elite)
		return elite
	var far: Draugr = stand.call(Vector2(3000, 0))
	await process_frame
	var seen := hud.pointers()
	var frame := hud.pointer_frame()
	var at_edge := seen.size() == 1 and frame.grow(1.0).has_point(seen[0]["at"]) and not frame.grow(-1.0).has_point(seen[0]["at"])
	_expect("an elite out of sight has an arrow at the screen's edge, in his colour: %s" % [seen],
		at_edge and seen[0]["color"] == far.elite_color and not seen[0]["boss"])
	var plain := level.spawn(Level.DRAUGR, player.ground)
	plain.process_mode = Node.PROCESS_MODE_DISABLED
	plain.ground = player.ground + Vector2(0, 3000)
	plain.position = Iso.to_screen(plain.ground)
	level.awake.append(plain)
	await process_frame
	_expect("the common dead have none", hud.pointers().size() == 1)
	far.ground = player.ground + Vector2(60, 0)
	far.position = Iso.to_screen(far.ground)
	await process_frame
	_expect("nor one he can see", hud.pointers().is_empty())
	for i: int in Hud.POINTER_MOST + 2:
		stand.call(Vector2(2000 + 300 * i, 0).rotated(i))
	level.boss.process_mode = Node.PROCESS_MODE_DISABLED
	level.boss.ground = player.ground + Vector2(-9000, 0)
	level.boss.position = Iso.to_screen(level.boss.ground)
	level.awake.append(level.boss)
	await process_frame
	seen = hud.pointers()
	_expect("never more than a few, and the boss first though he is farthest: %d" % seen.size(),
		seen.size() == Hud.POINTER_MOST and seen[0]["boss"] and seen[0]["color"] == Draugr.BOSS_RIM and not seen[1]["boss"])
	_expect("with the boss's bar up, the arrows keep under it: %s" % [seen.map(func(pointer: Dictionary) -> float: return pointer["at"].y)],
		seen.all(func(pointer: Dictionary) -> bool: return pointer["at"].y >= Hud.POINTER_TOP_BOSS - 0.5 and pointer["at"].y <= hud.size.y - Hud.POINTER_BOTTOM + 0.5))


func _check_clock() -> void:
	await _open()
	_expect("no clock before a hunt", not _main.level.is_timed())
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	for frame: int in 60:
		await process_frame
	_expect("a map starts with five minutes and they run: %s" % _main.hud.clock_words(), level.is_timed() and Level.STAGE_TIME == 300.0 and _main.hud.clock_words() == "4:59" and not _main.hud.is_clock_red())
	level.time_left = 60.4
	var beats_before: int = int(Sound.play_counts.get(&"heartbeat", 0))
	for frame: int in 60:
		await process_frame
	_expect("a minute from the end he is told", _main.hud._messages.any(func(message: Array) -> bool: return message[0] == "One minute left") and int(Sound.play_counts.get(&"heartbeat", 0)) == beats_before)
	level.time_left = 10.4
	for frame: int in 150:
		await process_frame
	_expect("in the last seconds the clock is red and each second is heard: %s, %d beats" % [_main.hud.clock_words(), int(Sound.play_counts.get(&"heartbeat", 0)) - beats_before],
		_main.hud.is_clock_red() and _main.hud.clock_words() == "0:08" and int(Sound.play_counts.get(&"heartbeat", 0)) - beats_before in [2, 3])
	# Nothing saves him: not the moment after a hit, not a dodge.
	player._grace_left = 1000.0
	level.time_left = 0.2
	for frame: int in 30:
		await process_frame
	_expect("when it is out he falls at once, whatever guards him, and the fall names the hour", player.is_dead() and player.last_hit_by == Level.HOUR and not level.is_timed())
	await _close()
	await _open()
	_main.start_map(3, 11)
	await process_frame
	level = _main.level
	level.time_left = 5.0
	level.boss.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	for frame: int in 420:
		await process_frame
	_expect("with the boss down the clock stops and he lives", not level.is_timed() and not _main.player.is_dead() and level.time_left > 4.0)
	await _close()


## Every chest offers three and he takes one, or none. Gear he takes goes on at once and what he wore is gone.
func _check_chest_pick() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	var view := _main.hoard_view
	_main.ceremonies = true
	player._grace_left = 100000.0
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != level.boss:
			level.enemies.erase(enemy)
			enemy.queue_free()
	level.awake.clear()
	var drops := func() -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Drop and not node.is_queued_for_deletion())
	var common: Chest = level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest and not (node as Chest).hoard)[0]
	player.place(common.ground + Vector2(400, 0))
	common._burst_open()
	await process_frame
	_expect("a common chest offers three to take one of, none of them gold, and spills its gold beside them: %s" % [view._prizes.map(func(prize: Loot) -> String: return prize.title())],
		view.visible and view.plain and paused and view._prizes.size() == 3 and not view._prizes.any(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.GOLD or prize.kind == Loot.Kind.BLOOD)
		and drops.call().size() == 1 and (drops.call()[0] as Drop).loot.kind == Loot.Kind.GOLD)
	view._age = view.shown_after()
	# Up from the first prize is "Leave them all", as every list goes round.
	view._cursor = 0
	await _press(&"ui_up")
	_expect("up from the first prize goes round to the way out under them", view._cursor == view._prizes.size())
	view.leave()
	await process_frame
	_expect("he may leave them all: nothing is taken and the fight goes on", not view.visible and not paused and drops.call().size() == 1)
	var worn_runes := bag.bracer.sockets.filter(func(rune: Rune) -> bool: return rune != null)
	var old_bracer := bag.bracer
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var new_bracer := BracerForge.roll(Gear.Rarity.RARE, 3, rng)
	var with_bracer: Array[Loot] = [Loot.of(Loot.Kind.THREAD), Loot.of(Loot.Kind.EMBER), Loot.of_bracer(new_bracer)]
	_main._open_hoard(with_bracer, 0, common.ground, false)
	view._age = view.shown_after()
	await process_frame
	var bracer_words := view.compare_words(view._prizes[2])
	view.take(2)
	await process_frame
	var kept: int = worn_runes.filter(func(rune: Rune) -> bool: return bag.bracer.sockets.has(rune) or bag.slots.has(rune)).size()
	_expect("a bracer is compared by attack power and replaces the worn one, his runes move over: %d of %d" % [kept, worn_runes.size()],
		bracer_words.contains("Attack power") and bracer_words.contains("You wear: %s" % old_bracer.title) and bag.bracer == new_bracer and not bag.slots.has(old_bracer) and kept == worn_runes.size())
	var embers_before := 0 if bag.find_orb(Orb.Kind.EMBER) == null else bag.find_orb(Orb.Kind.EMBER).count
	_main._open_hoard(with_bracer, 0, player.ground, false)
	view._age = view.shown_after()
	await process_frame
	view.take(view._prizes.find(with_bracer[1]))
	for frame: int in 120:
		await process_frame
	_expect("an orb or a rune is picked up as before", (0 if bag.find_orb(Orb.Kind.EMBER) == null else bag.find_orb(Orb.Kind.EMBER).count) == embers_before + 1)
	_main.ceremonies = false
	await _close()


## A fallen boss scatters no gear. What he leaves is what the room promised: a choice of three under his own
## name in a room of runes or artifacts, and by luck a support rune beside any room's prize.
func _check_boss_pick() -> void:
	await _open()
	var rune_room := MapOffer.new()
	rune_room.reward = MapOffer.Reward.RUNES
	_main.start_map(2, 11, rune_room)
	await process_frame
	var level := _main.level
	var player := _main.player
	var view := _main.hoard_view
	_main.ceremonies = true
	player._grace_left = 100000.0
	# As a hunt begins: asleep, with a name and the bonuses that wait in it.
	var woken := player.inventory.bracer
	woken.socket_count = Bracer.ASLEEP_SOCKETS
	woken.pack_links()
	BracerForge.name_it(woken, 0, player.inventory.rng)
	player.inventory.changed.emit()
	_expect("a hunt's bracer begins asleep: one socket and none of its bonuses: %s" % woken.graded_title(), woken.is_asleep() and woken.mods.is_empty() and woken.graded_title().ends_with("asleep"))
	var fallen := level.boss.short_name
	player.place(level.map.start_at())
	level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	var gear_drops := func() -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Drop and (node as Drop).loot.gear() != null).size()
	_expect("his death has its moment first: the fight is not stopped at once", not view.visible and not paused and level.portal != null)
	var frames := 0
	while not view.visible and frames < 900:
		await process_frame
		frames += 1
	# A hunt's bracer sleeps until the first boss falls: it wakes before the spoils are shown.
	_expect("first his bracer wakes: a second socket, grade D and its bonuses, and three supports for his skill to take one of: %s after %d frames, %d sockets, %s" % [view.words, frames, woken.socket_count, woken.graded_title()],
		view.visible and paused and view.wakes and view.is_boss() and view.words.begins_with("Your bracer wakes") and not woken.is_asleep() and woken.socket_count == 2
		and woken.grade_letter() == "D" and not woken.mods.is_empty() and view._prizes.size() == Loot.RUNE_CHOICES
		and view._prizes.all(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.RUNE and not prize.rune.is_skill() and prize.rune.supports(woken.main_rune())))
	_expect("the waking was shown on him, the room's own choice waits for his, and the way on waits for both", level._boss_pick_in <= 0.0 and _main._waking and level.open_pick == Level.Pick.WAKE and level.picks_wait())
	view._age = view.shown_after()
	var fed := view._prizes[0].rune
	view.take(0)
	await process_frame
	_expect("the one he takes goes into the new socket and feeds his skill: %s" % fed.title, not view.visible and not paused and woken.sockets[1] == fed and woken.supports() == ([fed] as Array[Rune]))
	frames = 0
	while not view.visible and frames < 900:
		await process_frame
		frames += 1
	var bag_now := player.inventory
	_expect("then the room of runes keeps its word under the boss's name: three supports he lacks that feed his skill, each of which would open a socket: %s after %d frames" % [view.words, frames],
		view.visible and paused and not view.wakes and not _main._waking and view.words == "%s's spoils" % fallen and view._prizes.size() == 3 and gear_drops.call() == 0
		and view._prizes.all(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.RUNE and not prize.rune.is_skill() and prize.rune != fed and prize.rune.supports(woken.main_rune()) and bag_now.opens_socket(prize.rune) and bag_now.rune_fate(prize.rune).begins_with("Opens a new socket")))
	var his_bracer := HoardView.bracer_lines(view.inventory.bracer)
	var his_stats := HoardView.stat_lines(view.player)
	_expect("a boss's prize has its own look, with no chest, and beside the three stand his bracer, main rune first, and his numbers: %s; %s" % [his_bracer.map(func(line: Array) -> String: return line[1]), his_stats.map(func(line: Array) -> String: return "%s %s" % line)],
		view.is_boss() and view.player == _main.player and his_bracer.size() == view.inventory.bracer.socket_count and his_bracer[0][0] == view.inventory.bracer.main_rune()
		and String(his_bracer[0][1]).begins_with("Main rune")
		and his_stats.size() == 7 and his_stats[0] == ["Health", "%d / %d" % [ceili(_main.player.health), roundi(_main.player.max_health())]]
		and his_stats[1] == ["Attack power", "%d" % roundi(view.inventory.bracer.power())])
	view._age = view.shown_after()
	var third := view._prizes[1].rune
	var grade_before := woken.grade()
	view.take(1)
	await process_frame
	_expect("the support he takes opens its own socket on his arm, in light, and the bracer's grade rises with it: %d sockets, %s" % [woken.socket_count, woken.graded_title()],
		not view.visible and not paused and woken.socket_count == 3 and woken.sockets[2] == third and woken.links.size() == 2 and woken.grade() > grade_before
		and level.actors.get_children().any(func(node: Node) -> bool: return node is Awakening) and _main.hud._card.is_shown())
	_expect("taken, the hunt goes on and the way on is open, with no choice left to come", level.portal != null and level.open_pick < 0 and level._boss_pick_in <= 0.0 and not level.picks_wait())
	_main.start_map(3, 11)
	await process_frame
	_expect("a new map forgets a hoard that was still to come", _main.level._boss_pick_in <= 0.0)
	# A room that gives its prize outright, whose boss offers a support beside it: one of the two.
	for taken: int in 2:
		var gold_room := MapOffer.new()
		gold_room.reward = MapOffer.Reward.GOLD
		gold_room.prizes = [MapOffer.Prize.RUNES] as Array[MapOffer.Prize]
		_main.start_map(3, 11, gold_room)
		await process_frame
		level = _main.level
		player.place(level.map.start_at())
		var room_gold := func() -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Drop and (node as Drop).loot.kind == Loot.Kind.GOLD and (node as Drop).loot.amount == MapOffer.reward_gold(3)).size()
		var sockets_were := woken.socket_count
		var gold_were := player.inventory.gold
		level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
		frames = 0
		while not view.visible and frames < 900:
			await process_frame
			frames += 1
		_expect("a room of gold whose boss offers a support holds its gold back and lays out the two: %s" % [view._prizes.map(func(prize: Loot) -> String: return prize.title())],
			view.visible and view._prizes.size() == 2 and view._prizes[0].kind == Loot.Kind.ROOM and view._prizes[0].title() == "%d gold" % MapOffer.reward_gold(3)
			and view._prizes[1].kind == Loot.Kind.RUNE and not view._prizes[1].rune.is_skill() and level.reward_held and room_gold.call() == 0)
		view._age = view.shown_after()
		view.take(taken)
		for frame: int in 30:
			await process_frame
		if taken == 0:
			_expect("the room's card taken, its gold is his at once and no socket opens", room_gold.call() == 0 and player.inventory.gold >= gold_were + MapOffer.reward_gold(3) and woken.socket_count == sockets_were and not level.reward_held)
		else:
			_expect("the support taken, the gold is forgone and a socket opens: %d" % woken.socket_count, room_gold.call() == 0 and player.inventory.gold < gold_were + MapOffer.reward_gold(3) and woken.socket_count == sockets_were + 1 and not level.reward_held)
	_main.start_map(3, 11)
	await process_frame
	level = _main.level
	var lucky := 0
	var sure_luck := 0
	for map_seed: int in 200:
		level.map_seed_used = map_seed
		level.offer.reward = MapOffer.Reward.GOLD
		level.offer.prizes.clear()
		lucky += int(level.offers_support())
		level.offer.prizes = [MapOffer.Prize.RUNES] as Array[MapOffer.Prize]
		sure_luck += int(level.offers_support())
	level.offer.prizes.clear()
	level.offer.reward = MapOffer.Reward.NONE
	level.map_seed_used = 11
	_expect("any room's boss offers a support about one time in five, and every time where the door says so: %d and %d of 200" % [lucky, sure_luck], lucky > 20 and lucky < 65 and sure_luck == 200)
	_expect("a room with no prize lays out nothing", level.room_prizes().is_empty())
	var armory := MapOffer.new()
	armory.reward = MapOffer.Reward.ARTIFACTS
	_main.start_map(3, 11, armory)
	await process_frame
	var room_three := _main.level.room_prizes()
	var promised := room_three.filter(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.ARTIFACT)
	var lucky_rune := room_three.filter(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.RUNE and not prize.rune.is_skill())
	_expect("a room of artifacts keeps its word: three to take one of, artifacts that are not the same, one of them a support rune only when luck has it: %s" % [room_three.map(func(prize: Loot) -> String: return prize.title())],
		room_three.size() == 3 and promised.size() + lucky_rune.size() == 3 and lucky_rune.size() == int(_main.level.offers_support()) and promised[0].artifact != promised[1].artifact
		and MapOffer.REWARDS[MapOffer.Reward.ARTIFACTS] == "One of 3 artifacts")
	# Taken from a pick it is his at once, replaces nothing, and is not offered again.
	var bag := _main.player.inventory
	var bracer_before := bag.bracer
	var relic_prizes: Array[Loot] = [promised[0], Loot.of(Loot.Kind.EMBER), Loot.of(Loot.Kind.THREAD)]
	_main._open_hoard(relic_prizes, 0, _main.player.ground, false)
	await process_frame
	_main.hoard_view._age = _main.hoard_view.shown_after()
	var said: String = _main.hoard_view.compare_words(promised[0])
	_main.hoard_view.chosen.emit(promised[0])
	_main.hoard_view.hide()
	await process_frame
	var again := _main.level.room_prizes()
	_main.toggle_stats()
	for frame: int in 12:
		await process_frame
	var in_stats: bool = _main.stats_view._rows.any(func(row: Variant) -> bool: return row.card_title == promised[0].title() and row.card.contains(Artifacts.says(promised[0].artifact)))
	_main.toggle_stats()
	await process_frame
	_main.toggle_bracer()
	for frame: int in 6:
		await process_frame
	var gear_screen := _main.bracer_screen
	_main.toggle_bracer()
	await process_frame
	_expect("the Gear screen has no armor column, and lists his artifacts in two columns of seven under the orbs", not gear_screen.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == "Armor")
		and BracerScreen.artifact_at(1).y > BracerScreen.artifact_at(0).y and BracerScreen.artifact_at(7).x > BracerScreen.artifact_at(0).x and BracerScreen.artifact_at(7).y == BracerScreen.artifact_at(0).y
		and BracerScreen.artifact_at(13).y < 680.0)
	var every := Artifacts.ALL.size()
	var widest := 0.0
	for named: Array in Artifacts.ALL:
		widest = maxf(widest, TitleCard.width_of(named[1], 14))
	var listed := mini(every, BracerScreen.ARTIFACT_ROOM)
	var spots: Array = range(listed).map(func(i: int) -> Vector2: return BracerScreen.artifact_at(i, listed))
	_expect("and with every one of them held the list still ends above the screen's last line, no two stand in one place, and the widest name ends on the screen", BracerScreen.artifact_rows(every) * 3 >= BracerScreen.artifacts_shown(every)
		and spots.all(func(at: Vector2) -> bool: return at.y + 28.0 <= 684.0 and at.x + 34.0 + widest <= 1272.0 and spots.count(at) == 1)
		and widest + 34.0 <= 208.0
		and BracerScreen.artifact_at(17, 18).x < 1000.0)
	var before_glass := level.stage_time()
	bag.artifacts.held.append(&"hourglass")
	var with_glass := level.stage_time()
	bag.artifacts.held.erase(&"hourglass")
	_expect("Skuld's Hourglass makes a stage's clock run 45 seconds longer", [before_glass, with_glass] == [Level.STAGE_TIME, Level.STAGE_TIME + 45.0])
	_expect("what he holds is listed in the Stats screen with what it does, and named on the fall screen", in_stats
		and FallView.artifacts_text("Artifacts lost", bag.artifacts.held) == "Artifacts lost: %s" % promised[0].title() and FallView.artifacts_text("Artifacts lost", []) == "")
	_expect("on the game screen the picture under the pointer is found, and says its name and what it gives; beside the pictures nothing is said",
		Hud.artifact_index(Hud.artifact_rect(1).get_center(), 2) == 1 and Hud.artifact_index(Hud.artifact_rect(1).get_center(), 1) == -1
		and Hud.artifact_index(Hud.artifact_rect(0).position - Vector2(4, 4), 3) == -1 and Hud.artifact_index(Hud.artifact_rect(14).get_center(), 15) == 14
		and Hud.artifact_words(&"gungnir") == ([Artifacts.title(&"gungnir"), Artifacts.says(&"gungnir")] as Array[String]) and Artifacts.says(&"gungnir") != "")
	_expect("an artifact taken from a pick is his at once, replaces nothing, and no later pick offers it: %s" % [bag.artifacts.held],
		bag.artifacts.held == ([promised[0].artifact] as Array[StringName]) and bag.bracer == bracer_before and said.contains("replaces nothing")
		and bag.bracer.boons.size() > 0 and again.all(func(prize: Loot) -> bool: return prize.kind != Loot.Kind.ARTIFACT or prize.artifact != promised[0].artifact))
	_main.ceremonies = false
	await _close()


## Orbs change gear between two stages, and nowhere else.
func _check_crafting_stop() -> void:
	await _open()
	var bag := _main.player.inventory
	var screen := _main.bracer_screen
	bag.add_orbs(Orb.Kind.EMBER, 2)
	bag.changed.emit()
	_main.start_map(2, 11)
	await process_frame
	_main.toggle_bracer()
	for frame: int in 20:
		await process_frame
	var ember: ItemTile = screen._bag_tiles[Orb.Kind.EMBER]
	await _click(ember, MOUSE_BUTTON_RIGHT)
	_expect("on a stage an orb stays in the bag, and he is told where crafting is done: %s" % screen._note.text,
		not _main.level.is_home and not screen.can_craft() and screen._held == null and screen._note.text == BracerScreen.NO_CRAFTING and _orbs(Orb.Kind.EMBER) == 2
		and BuildText.orb_waiting(bag.find_orb(Orb.Kind.EMBER)).contains("between stages"))
	_main.toggle_bracer()
	_main.go_home(3)
	await process_frame
	_main.toggle_bracer()
	for frame: int in 20:
		await process_frame
	ember = screen._bag_tiles[Orb.Kind.EMBER]
	await _click(ember, MOUSE_BUTTON_RIGHT)
	_expect("between two stages he takes it up as before", _main.level.is_home and screen.can_craft() and screen._held != null)
	screen.put_back()
	_main.toggle_bracer()
	await _close()


## A side weapon fires by itself at what is near, and a level offers one.
func _check_side_weapons() -> void:
	await _open()
	_main.start_map(1, 11)
	await process_frame
	var player := _main.player
	var level := _main.level
	var growth := player.inventory.growth
	player._grace_left = 100000.0
	for enemy: Draugr in level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	# With no skill of his own in hand at all: whatever is hurt, the side weapon hurt.
	player.inventory.bracer.sockets[0] = null
	growth.taken.append(Growth.SIDE_BASE + 3)
	player.inventory.changed.emit()
	await process_frame
	var stood := level.spawn(Level.DRAUGR, player.ground + Vector2(90, 0))
	stood.set_process(false)
	stood.max_health = 1000.0
	stood.health = 1000.0
	var side_had := player.side_skills.size() == 1 and player.skills.is_empty() and player.side_skills[0].rune.id == &"storm"
	for i: int in 90:
		await process_frame
	_expect("a side weapon fires on its own at what is near, and stands on the HUD beside his skill: %d dealt" % roundi(stood.max_health - stood.health),
		side_had and stood.health < stood.max_health and Hud.side_rect(0, Vector2(1280, 720)).position.x > 640.0)
	growth.taken.clear()
	player.inventory.bracer.sockets[0] = RuneLibrary.find(&"mjolnir")
	player.inventory.changed.emit()
	# His first level: the last card is a side weapon that is not his main rune, and taking it arms him.
	_main.ceremonies = true
	growth.waiting = 1
	_main._level_up()
	await process_frame
	var view := _main.level_view
	var last: int = view.offers()[2]
	view.deaf = 0.0
	view.take(2)
	await process_frame
	_expect("his first level offers a side weapon as its last card, never his main rune, and taking it arms him: %s" % Growth.title(last),
		Growth.is_side(last) and Growth.side_rune(last).id != &"mjolnir" and not view.visible and growth.sides() == ([last] as Array[int])
		and player.side_skills.size() == 1 and player.side_skills[0].rune.id == Growth.side_rune(last).id and player.skills.size() == 1)
	# The two buttons under the cards: one deals them anew, a few times a hunt; one lets the level pass.
	growth.waiting = 1
	_main._level_up()
	await process_frame
	var first_deal := view.offers().duplicate()
	var level_was := growth.level()
	var deals := 0
	for i: int in Growth.REROLLS + 2:
		var before := view.offers().duplicate()
		view.press(LevelView.REROLL)
		await process_frame
		if view.offers() != before:
			deals += 1
	var rises_held := growth.taken.size()
	var xp_was := growth.xp
	var under := view.card_rect(LevelView.REROLL).position.y > view.card_rect(2).end.y and view.card_rect(LevelView.SKIP).position.y > view.card_rect(LevelView.REROLL).end.y
	UiSound.heard.clear()
	view.press(LevelView.REROLL)
	var refused := view.visible and UiSound.heard == ([&"deny"] as Array[StringName])
	view.press(LevelView.SKIP)
	await process_frame
	_expect("the cards are dealt anew %d times and then no more, and it says so; Skip lets the level pass: no rise, a little exp, the fight goes on" % deals,
		deals == Growth.REROLLS and view.offers() != first_deal and growth.rerolls_left() == 0 and view.visible == false and not paused and growth.waiting == 0
		and growth.taken.size() == rises_held + 1 and growth.taken[-1] == Growth.SKIP and growth.level() == level_was and growth.xp > xp_was
		and under and refused)
	# A side weapon at its highest level, whose rise he holds, evolves when a chest opens.
	growth.taken.clear()
	growth.evolved.clear()
	for i: int in Growth.SIDE_MOST:
		growth.taken.append(Growth.SIDE_BASE + 3)
	growth.taken.append(Growth.evolves_with(Growth.SIDE_BASE + 3))
	player.inventory.changed.emit()
	await process_frame
	var wait_before := player.side_skills[0].cooldown
	_main.ceremonies = false
	_main._open_hoard([Loot.of_gold(5)] as Array[Loot], 0, player.ground)
	await process_frame
	_expect("a chest opened evolves his ripe side weapon: %s, ready sooner" % growth.side_title(Growth.SIDE_BASE + 3),
		growth.is_evolved(Growth.SIDE_BASE + 3) and player.side_skills.size() == 1 and player.side_skills[0].cooldown < wait_before and _main.hud._messages.any(func(line: Variant) -> bool: return str(line).contains("evolves")))
	await _close()
	await _check_rest_site()


## What the keys-only audit found out of reach: the oaths over the hunt's map, W A S D in the menus, lists that stopped.
func _check_keys_alone() -> void:
	await _open()
	_main.roads = true
	_main._map = null
	await _open_way()
	await process_frame
	var chart: MapTableView = _main.map_view
	var open_nodes := chart._open_nodes()
	var sworn_before := _main.player.inventory.oaths.size()
	var started: bool = chart.visible and not open_nodes.is_empty() and not chart._oaths.is_empty() and root.gui_get_focus_owner() == open_nodes[0]
	await _press(&"ui_up")
	var over_it: bool = root.gui_get_focus_owner() == chart._oaths[0]
	await _press(&"ui_down")
	_expect("up from a stage are the oaths, and down from them the stage", over_it and root.gui_get_focus_owner() == open_nodes[0])
	await _press(&"ui_left")
	var on_oath: bool = root.gui_get_focus_owner() == chart._oaths[-1]
	await _press(&"ui_accept")
	var swore: bool = _main.player.inventory.oaths.size() == sworn_before + 1
	await _press(&"ui_accept")
	await _press(&"ui_right")
	_expect("left of the first stage on the hunt's map is the last oath, Enter swears it, and right of it is the stage again",
		started and on_oath and swore and _main.player.inventory.oaths.size() == sworn_before and root.gui_get_focus_owner() == open_nodes[0])
	# W A S D walk the mark as the arrows do: here A is left.
	var a_key := InputEventKey.new()
	a_key.physical_keycode = KEY_A
	a_key.pressed = true
	root.push_input(a_key)
	await process_frame
	_expect("the keys he walks with walk a menu too: A is left", root.gui_get_focus_owner() == chart._oaths[-1])
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	var menu: PauseMenu = _main.pause_menu
	var top_row: Control = root.gui_get_focus_owner()
	await _press(&"ui_left")
	await _press(&"ui_right")
	_expect("in the pause menu left and right stay on the row: no stop of a screen behind it is found", menu.visible and top_row != null and menu.is_ancestor_of(top_row) and root.gui_get_focus_owner() == top_row
		and top_row.focus_neighbor_left == NodePath(".") and top_row.focus_neighbor_right == NodePath("."))
	await _press(&"ui_cancel")
	await _close()


## A rest site on the hunt's map: no fight. He rests or works, and the way goes on from the stage after.
func _check_rest_site() -> void:
	await _open()
	_main.roads = true
	_main.site_odds = 1.0
	_main.ceremonies = true
	var player := _main.player
	player.inventory.hunt_seed = 77
	_main._map = null
	_main.start_map(2, 5)
	await process_frame
	var map := _main.hunt_map()
	var at := -1
	for column: int in map.rows[2].size():
		if (map.rows[2][column] as MapOffer).site:
			at = column
	# He stands on a stage of the second row that a road leads from to the site.
	var from := -1
	for column: int in map.links[1].size():
		if (map.links[1][column] as Array).has(at):
			from = column
	player.inventory.hunt_path.assign([0, from])
	player.health = player.max_health() * 0.4
	var sockets_before := player.inventory.bracer.socket_count
	var gifts_before := player.inventory.blessings.taken.size()
	_main._choose_next(3)
	await process_frame
	var site: MapOffer = map.rows[2][at]
	_main._choose(site)
	await process_frame
	var view := _main.site_view
	var shown := view.visible and paused and not _main.blessing_view.visible
	view._opened_at -= 1000
	var said: String = view.choice(SiteView.REST)["says"]
	var cards := view._choices.size()
	var on_rest := view.cursor == SiteView.REST
	view.take(SiteView.REST)
	await process_frame
	var table: MapTableView = _main.map_view
	_expect("a rest site has no fight and no gift: hurt, the cursor stands on rest, he rests, %s, and the way on opens for the stage after it" % said,
		at >= 0 and shown and on_rest and cards >= 2 and not view.visible and absf(player.health - player.max_health() * (0.4 + MapOffer.SITE_HEAL)) < 1.5 and player.inventory.blessings.taken.size() == gifts_before
		and _main._next_stage == 4 and table.visible and player.inventory.hunt_path == ([0, from, at] as Array[int]) and _main._next_depth() == 4)
	# The other choice, on a second hunt's site: work, and one rune or side weapon gains a level.
	var bag_at_site := player.inventory
	if bag_at_site.bracer.first_empty() >= 0:
		bag_at_site.bracer.sockets[bag_at_site.bracer.first_empty()] = RuneLibrary.find(&"reach")
	bag_at_site.growth.main = bag_at_site.bracer.main_rune().id
	var side_rise: int = bag_at_site.growth.side_offers()[0]
	bag_at_site.growth.waiting = 1
	bag_at_site.take_rise(side_rise)
	player.health = player.max_health()
	table.close()
	player.inventory.hunt_path.assign([0, from])
	_main._site_after = 0
	_main._choose_next(3)
	await process_frame
	_main._choose(site)
	await process_frame
	view._opened_at -= 1000
	var kinds: Array = view._choices.map(func(card: Dictionary) -> int: return card["kind"])
	var in_sockets := bag_at_site.bracer.sockets.slice(0, bag_at_site.bracer.socket_count).filter(func(rune: Rune) -> bool: return rune != null)
	# A rune that does nothing where it sits gets no card: a level for it would be a level for nothing.
	var runes_held := in_sockets.filter(func(rune: Rune) -> bool: return not bag_at_site.misfit(rune) and not bag_at_site.bracer.is_idle(bag_at_site.bracer.sockets.find(rune)))
	var skill_card := kinds.find(SiteView.Kind.RUNE)
	var skill_rune: Rune = view.choice(skill_card)["rune"]
	var skill_level := skill_rune.level
	var health_was := player.health
	_expect("whole, the cursor stands on work: a card for rest, one for each rune in his bracer that works (%d of %d) and one for each side weapon below its highest: %s" % [runes_held.size(), in_sockets.size(), view._choices.map(func(card: Dictionary) -> String: return card["title"])],
		view.cursor == 1 and kinds[0] == SiteView.Kind.REST and kinds.count(SiteView.Kind.RUNE) == runes_held.size() and runes_held.size() >= 1 and kinds.count(SiteView.Kind.SIDE) == 1
		and view.choice(kinds.find(SiteView.Kind.SIDE))["rise"] == side_rise and view.content.get_global_rect().encloses(view.card_rect(kinds.size() - 1)))
	await _screenshot("rest_site")
	view.take(skill_card)
	await process_frame
	_expect("he works on a rune: it gains a level, no socket opens and he is not healed: %s level %d" % [skill_rune.title, skill_rune.level],
		not view.visible and skill_rune.level == skill_level + 1 and bag_at_site.bracer.socket_count == sockets_before and player.health == health_was and _main._next_stage == 4 and table.visible)
	table.close()
	player.inventory.hunt_path.assign([0, from])
	_main._site_after = 0
	_main._choose_next(3)
	await process_frame
	_main._choose(site)
	await process_frame
	view._opened_at -= 1000
	var side_card: int = view._choices.map(func(card: Dictionary) -> int: return card["kind"]).find(SiteView.Kind.SIDE)
	var said_side: String = view.choice(side_card)["says"]
	view.take(side_card)
	await process_frame
	_expect("or on a side weapon: it gains a level and fires harder: %s" % said_side, bag_at_site.growth.held(side_rise) == 2 and said_side.contains("level 1 to 2") and said_side.contains("%d%%" % roundi(Growth.side_power(2) * 100.0)))
	while bag_at_site.raise_side(side_rise):
		pass
	_expect("one at its highest level is no card any more", bag_at_site.growth.held(side_rise) == Growth.SIDE_MOST and not SiteView.choices(player).any(func(card: Dictionary) -> bool: return card["kind"] == SiteView.Kind.SIDE))
	table.close()
	# A treasure room: a chest and no fight. He takes one of three and the way goes on.
	_main.site_odds = 0.0
	_main.trove_odds = 1.0
	_main._map = null
	player.inventory.hunt_seed = 78
	map = _main.hunt_map()
	at = -1
	for column: int in map.rows[2].size():
		if (map.rows[2][column] as MapOffer).trove:
			at = column
	from = -1
	for column: int in map.links[1].size():
		if (map.links[1][column] as Array).has(at):
			from = column
	player.inventory.hunt_path.assign([0, from])
	_main._site_after = 0
	_main._choose_next(3)
	await process_frame
	var trove: MapOffer = map.rows[2][maxi(at, 0)]
	_main._choose(trove)
	await process_frame
	var chest_shown: bool = _main.hoard_view.visible and paused and not _main.site_view.visible
	var chest_prizes: int = _main.hoard_view._prizes.size()
	_main.hoard_view.chosen.emit(null)
	_main.hoard_view.hide()
	await process_frame
	await process_frame
	_expect("a treasure room opens a chest of %d with no fight, and when he has chosen the way on opens for the stage after it" % chest_prizes,
		at >= 0 and trove.title() == "Treasure room" and chest_shown and chest_prizes == 3 and _main._next_stage == 4 and table.visible and not _main._trove_open
		and player.inventory.hunt_path == ([0, from, at] as Array[int]))
	table.close()
	# A merchant: no fight. Gold buys a ware once; what he cannot pay for stays; then the way goes on.
	_main.trove_odds = 0.0
	_main.shop_odds = 1.0
	_main._map = null
	player.inventory.hunt_seed = 79
	map = _main.hunt_map()
	at = -1
	for column: int in map.rows[2].size():
		if (map.rows[2][column] as MapOffer).shop:
			at = column
	from = -1
	for column: int in map.links[1].size():
		if (map.links[1][column] as Array).has(at):
			from = column
	player.inventory.hunt_path.assign([0, from])
	_main._site_after = 0
	_main._choose_next(3)
	await process_frame
	var shop: MapOffer = map.rows[2][maxi(at, 0)]
	player.inventory.gold = MapOffer.SHOP_MEAD_PRICE + 5
	player.health = player.max_health() * 0.5
	_main._choose(shop)
	await process_frame
	var stall: MerchantView = _main.merchant_view
	# It does not listen at first, as every choice on the road: a press now buys nothing.
	stall.press(stall.wares.size() - 2)
	var stall_waited: bool = not stall.is_listening() and not stall.wares[-2].sold
	stall.deaf = 0.0
	var stall_shown: bool = stall.visible and paused and not _main.hoard_view.visible and stall_waited
	var mead := stall.wares.size() - 2
	var relics_before := player.inventory.artifacts.held.size()
	var too_dear := stall.buy(0)
	var drank := stall.buy(mead)
	var health_after := player.health
	var drank_twice := stall.buy(mead)
	var gold_left := player.inventory.gold
	# He sells: a support out of his bracer and a side weapon, each for gold.
	var seller := player.inventory
	var loose_supports := func() -> Array: return seller.bracer.sockets.slice(0, seller.bracer.socket_count).filter(func(rune: Rune) -> bool: return rune != null and not rune.is_skill())
	var sold_support: Rune = loose_supports.call()[0] if not loose_supports.call().is_empty() else null
	var sold_side: int = seller.growth.sides()[0] if not seller.growth.sides().is_empty() else -1
	var sell_rows := stall.sales.size()
	var support_gold := seller.support_worth(sold_support) if sold_support != null else 0
	var side_gold := seller.side_worth(sold_side) if sold_side >= 0 else 0
	var sockets_at_stall := seller.bracer.socket_count
	var level_at_stall := seller.growth.level()
	var no_sale_yet := stall.sell(0)
	stall.press(stall.sell_row())
	await process_frame
	var on_sales: bool = stall.selling and stall.rows() == sell_rows + 1 and stall.content.get_global_rect().encloses(stall.row_rect(stall.go_row()))
	await _screenshot("merchant_sells")
	var support_row := stall.sales.map(func(sale: Dictionary) -> Rune: return sale.rune).find(sold_support)
	var sold_one := stall.sell(support_row)
	var sold_twice := stall.sell(support_row)
	var side_row := stall.sales.size() - 1
	var sold_other := stall.sell(side_row)
	stall.press(stall.go_row())
	await process_frame
	_expect("the merchant buys too: on a page of its own lie his supports and side weapons (%d), each sold once for gold; the support's socket stays open, the side weapon's place is free and his level is as it was" % sell_rows,
		sold_support != null and sold_side >= 0 and sell_rows == loose_supports.call().size() + 1 + seller.growth.sides().size() + 1 and not no_sale_yet and on_sales
		and sold_one and not sold_twice and sold_other and not stall.selling and stall.visible and seller.gold == gold_left + support_gold + side_gold and support_gold >= Inventory.SELL_SUPPORT and side_gold >= Inventory.SELL_SIDE
		and seller.find_rune(sold_support.id) == null and seller.bracer.socket_count == sockets_at_stall and seller.bracer.first_empty() >= 0
		and seller.growth.held(sold_side) == 0 and seller.growth.level() == level_at_stall and seller.growth.side_offers().has(sold_side))
	seller.gold = gold_left
	# Esc takes the way out that stands on the screen: from his wares that is "Go on".
	await _press(&"ui_cancel")
	await process_frame
	_expect("Esc at the merchant's wares goes on, with no pause menu", not stall.visible and not _main.pause_menu.visible)
	_expect("a merchant lays out %d wares with no fight: gold buys one once, what he cannot pay for stays, and when he goes on the way opens for the stage after it" % stall.wares.size(),
		at >= 0 and shop.title() == "Merchant" and stall_shown and stall.wares.size() == MapOffer.SHOP_ARTIFACTS + 2 and not too_dear
		and player.inventory.artifacts.held.size() == relics_before and drank and not drank_twice and gold_left == 5
		and is_equal_approx(health_after, player.max_health() * (0.5 + MapOffer.SHOP_MEAD_HEAL)) and not stall.visible
		and _main._next_stage == 4 and table.visible and player.inventory.hunt_path == ([0, from, at] as Array[int]))
	table.close()
	# An omen: no fight. Each card is a trade; one he cannot pay for cannot be taken; then the way goes on.
	_main.shop_odds = 0.0
	_main.omen_odds = 1.0
	_main._map = null
	player.inventory.hunt_seed = 80
	map = _main.hunt_map()
	at = -1
	for column: int in map.rows[2].size():
		if (map.rows[2][column] as MapOffer).omen:
			at = column
	from = -1
	for column: int in map.links[1].size():
		if (map.links[1][column] as Array).has(at):
			from = column
	player.inventory.hunt_path.assign([0, from])
	_main._site_after = 0
	_main._choose_next(3)
	await process_frame
	var omen_door: MapOffer = map.rows[2][maxi(at, 0)]
	_main._choose(omen_door)
	await process_frame
	var omens: OmenView = _main.omen_view
	var omen_shown: bool = omens.visible and paused and omens.cards.size() == 3 and omens.cards[2].title == "Walk on"
	# The altar, whatever the dice chose: blood for an artifact, and gold he lacks buys nothing.
	# Dice of a seed of their own: an unseeded one is another artifact every run, and some change his health.
	var altar_dice := RandomNumberGenerator.new()
	altar_dice.seed = 7
	_main._omen = _main.omen(0, altar_dice)
	omens.open_for(_main._omen)
	player.inventory.gold = 0
	player.health = player.max_health()
	var whole_before := player.max_health()
	var relics_held := player.inventory.artifacts.held.size()
	var no_gold := omens.take(1)
	var bled := omens.take(0)
	await process_frame
	await process_frame
	_expect("an omen offers three cards with no fight: one he cannot pay for cannot be taken, blood buys an artifact, and the way on opens for the stage after it",
		at >= 0 and omen_door.title() == "Omen" and omen_shown and not no_gold and bled and not omens.visible
		and is_equal_approx(player.health, whole_before * (1.0 - Main.ALTAR_BLOOD)) and player.inventory.artifacts.held.size() == relics_held + 1
		and _main._next_stage == 4 and table.visible and player.inventory.hunt_path == ([0, from, at] as Array[int]))
	table.close()
	paused = false
	await _close()
	await _check_run_log()
	await _check_touch()
	await _check_mud()
	await _check_bare_floor()
	await _check_arc()
	await _check_spikes()
	await _check_elite_hunt()


## A rune taken from a pick goes into the bracer when it would work there at once, and the pick says what it will do.
func _check_rune_pick() -> void:
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var player := _main.player
	var bag := player.inventory
	var view := _main.hoard_view
	_main.ceremonies = true
	player._grace_left = 100000.0
	bag.bracer.socket_count = 3
	for socket: int in Bracer.MAX_SOCKETS:
		bag.bracer.sockets[socket] = null
	bag.bracer.sockets[0] = RuneLibrary.find(&"mjolnir")
	for slot: int in bag.slots.size():
		if bag.slots[slot] is Rune:
			bag.slots[slot] = null
	bag.changed.emit()
	var support := RuneLibrary.find(&"splinter")
	var skill := RuneLibrary.find(&"nifl")
	var three: Array[Loot] = [Loot.of(Loot.Kind.EMBER), Loot.of_rune(skill), Loot.of_rune(support)]
	_main._open_hoard(three, 0, player.ground, false)
	view._age = view.shown_after()
	await process_frame
	var support_words := view.compare_words(view._prizes[view._prizes.find(three[2])])
	var skill_words := view.compare_words(view._prizes[view._prizes.find(three[1])])
	_expect("the pick says what each rune would do: %s / %s" % [bag.rune_fate(support), bag.rune_fate(skill)],
		support_words.contains("Support rune") and support_words.contains(three[2].rune.description) and support_words.contains("Goes into an empty socket and feeds %s" % bag.bracer.main_rune().title)
		and skill_words.contains("Skill rune") and skill_words.contains("Taking it destroys"))
	view.take(view._prizes.find(three[2]))
	await process_frame
	_expect("a support he can use goes straight into the bracer and feeds his skill", bag.bracer.sockets.has(support) and not bag.slots.has(support) and player.skills.size() == 1 and player.skills[0].supports.has(support) and not paused)
	var second: Array[Loot] = [Loot.of(Loot.Kind.EMBER), Loot.of_rune(skill), Loot.of_rune(support)]
	_main._open_hoard(second, 0, player.ground, false)
	view._age = view.shown_after()
	await process_frame
	var level_before := support.level
	var cast_before := bag.bracer.main_rune()
	var again_words := view.compare_words(view._prizes[view._prizes.find(second[2])])
	var idle_words := bag.rune_fate(skill)
	var idle_right := idle_words.contains("%s will not feed it" % support.title) == (not support.supports(skill))
	view.take(view._prizes.find(second[1]))
	await process_frame
	_expect("a skill rune taken takes the place of the one he cast, which is destroyed, the pick names supports that will not feed it, and a rune he has would grow: %s / %s" % [idle_words, bag.rune_fate(support)],
		idle_right and not support.supports(skill) and bag.bracer.main_rune() == skill and not bag.slots.has(skill) and bag.find_rune(cast_before.id) == null and player.skills.size() == 1 and player.skills[0].rune == skill
		and again_words.contains("it becomes level %d" % (level_before + second[2].rune.level)))
	# Every socket is open and filled: a support he does not have must take the place of one he has.
	var reach := RuneLibrary.find(&"reach")
	var haste := RuneLibrary.find(&"haste")
	while bag.grant_socket():
		pass
	for filler: Rune in [reach, RuneLibrary.find(&"ember"), RuneLibrary.find(&"weight")]:
		if bag.bracer.first_empty() >= 0:
			bag.bracer.sockets[bag.bracer.first_empty()] = filler
	bag.changed.emit()
	var third: Array[Loot] = [Loot.of(Loot.Kind.EMBER), Loot.of(Loot.Kind.THREAD), Loot.of_rune(haste)]
	_main._open_hoard(third, 0, player.ground, false)
	view._age = view.shown_after()
	await process_frame
	var fate := bag.rune_fate(haste)
	view.take(view._prizes.find(third[2]))
	await process_frame
	var asked := view.visible and view.is_swapping() and paused and bag.find_rune(&"haste") == null and view.swap_choices() == bag.bracer.supports() and view.swap_choices().size() == Bracer.MOST_SUPPORTS
	var sockets_then := bag.bracer.sockets.duplicate()
	var plain := HoardView.stat_lines(player)
	var swapped := HoardView.stat_lines_with(player, third[2], view.swap_choices()[0])
	_expect("while he chooses which support to give up, his numbers show the swap under the cursor, and trying it leaves his bracer as it was: attack power %s to %s" % [plain[1][1], swapped[1][1]],
		view.previewed() == third[2] and view.given_up() == view.swap_choices()[view._cursor] and swapped != plain
		and HoardView.stat_lines_with(player, third[2]) == plain and bag.bracer.sockets == sockets_then)
	view.keep()
	await process_frame
	var back := view.visible and not view.is_swapping() and view.is_choosing() and bag.bracer.sockets.has(reach)
	view.take(view._prizes.find(third[2]))
	await process_frame
	var socket := bag.bracer.sockets.find(reach)
	view.replace(view.swap_choices().find(reach))
	await process_frame
	_expect("a support with no socket asks which of his supports it replaces, he may think again, and the one he names is destroyed: %s" % fate,
		fate.contains("you choose which") and asked and back and not view.visible and not paused and bag.bracer.sockets[socket] == haste and bag.find_rune(&"reach") == null
		and bag.bracer.sockets.has(support) and not bag.slots.has(haste) and player.skills[0].supports.has(haste))
	_main.ceremonies = false
	await _close()


## The paper-cutout look: on as the game comes, every body one piece of cut paper, and a switch that turns it off.
func _check_paper_look() -> void:
	var was := Paper.on
	Paper.on = false
	Settings.reset()
	var reset_brings_it := Paper.on
	await _open()
	_main.start_map(3, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	var wrapped := func(body: Node) -> bool: return body.find_child("Paper", true, false) is CanvasGroup or body.find_child("Edge", true, false) is PaperEdge
	var kinds := {}
	for enemy: Draugr in level.enemies:
		kinds[enemy.scene_file_path] = wrapped.call(enemy)
	_expect("as the game comes he and every enemy are cut paper, and the page's grain lies over the world: %d kinds" % kinds.size(),
		reset_brings_it and wrapped.call(player) and player.has_node(^"Grain") and kinds.size() >= 3 and not kinds.values().has(false))
	var cast_before: int = Sound.play_counts.get(&"cast", 0)
	player.aim = player.ground + Vector2(200, 0)
	player._cast(0)
	for frame: int in 30:
		await process_frame
	_expect("wrapped in paper he still casts and walks: nothing of him was lost", player.skills.size() == 1 and is_instance_valid(player.camera) and not player.is_dead())
	# The many are not wrapped: a wrapped body costs a copy of the screen, and a swarm is seventy of them.
	var foe: Draugr = level.enemies[0]
	var edge := foe.find_child("Edge", true, false) as PaperEdge
	var legs: Sprite2D = foe.get_node(^"Body/Legs")
	legs.frame = (legs.frame + 1) % (legs.hframes * legs.vframes)
	legs.position.x += 3.0
	# He sleeps, so nothing of him runs: the edge is asked as a frame of his would ask it.
	if edge != null:
		edge._process(0.0)
	var copy: Sprite2D = edge.get_child(0) if edge != null else null
	var frame := legs.texture.get_size() / Vector2(legs.hframes, legs.vframes)
	_expect("an enemy's edge is drawn behind his sprites, with no layer of his own, and follows them: %s" % (copy.region_rect if copy != null else Rect2()),
		edge != null and edge.get_index() == 0 and foe.find_child("Paper", true, false) == null and edge.get_child_count() >= 1
		and copy.position.is_equal_approx(legs.position) and copy.region_rect.get_center().is_equal_approx((Vector2(legs.frame_coords) + Vector2(0.5, 0.5)) * frame)
		and copy.region_rect.size.x > frame.x)
	# Things that are drawn, not sprites: flat copies behind them are their edge.
	var props := 0
	var edged_props := 0
	var chests := 0
	var edged_chests := 0
	var torches := 0
	var edged_torches := 0
	for thing: Node in level.actors.get_children():
		var copies := thing.get_children().filter(func(child: Node) -> bool: return child is Node2D and (child as Node2D).material == Paper.flat() and (child as Node2D).show_behind_parent).size()
		if thing is Prop:
			props += 1
			edged_props += int(copies == 4)
		elif thing is Chest:
			chests += 1
			edged_chests += int(copies == 4)
		for torch: Node in thing.get_children():
			if torch is Torch:
				torches += 1
				edged_torches += int(torch.get_children().filter(func(child: Node) -> bool: return child is Node2D and (child as Node2D).material == Paper.flat()).size() == 4)
	_expect("props, chests and the walls' torches have a paper edge too: %d of %d props, %d of %d chests, %d of %d torches" % [edged_props, props, edged_chests, chests, edged_torches, torches],
		props > 0 and edged_props == props and chests > 0 and edged_chests == chests and torches > 0 and edged_torches == torches)
	Paper.on = false
	_main.start_map(4, 11)
	await process_frame
	_expect("switched off, enemies of the next stage are as they were drawn before", _main.level.enemies.all(func(enemy: Draugr) -> bool: return not wrapped.call(enemy)))
	Paper.on = was
	await _close()


## No bag to look into: orbs stand as counters, and a slot shows only when it holds something or he drags.
func _check_orb_counters() -> void:
	await _open()
	_main.start_map(2, 11)
	await process_frame
	var bag := _main.player.inventory
	var screen := _main.bracer_screen
	for slot: int in bag.slots.size():
		bag.slots[slot] = null
	bag.add_orbs(Orb.Kind.EMBER, 2)
	bag.changed.emit()
	_main.toggle_bracer()
	for frame: int in 20:
		await process_frame
	var counters := screen._bag_tiles
	var plain: bool = screen._bag_label.text == "Orbs"
	var seen := counters.filter(func(tile: ItemTile) -> bool: return tile.visible).size()
	var counts := counters.map(func(tile: ItemTile) -> int: return (tile.item as Orb).count)
	var dimmed := counters.map(func(tile: ItemTile) -> bool: return tile.idle)
	var none_said: bool = screen._held == null
	var free := bag.bracer.first_empty()
	bag.bracer.sockets[free] = RuneLibrary.find(&"reach")
	bag.changed.emit()
	await process_frame
	var cast_at := bag.bracer.sockets.find(bag.bracer.main_rune())
	await _click(screen._socket_tiles[cast_at], MOUSE_BUTTON_RIGHT, true)
	var cast_stays := bag.bracer.main_rune() != null and screen._note.text.contains("only replaced")
	await _click(screen._socket_tiles[free], MOUSE_BUTTON_RIGHT, true)
	_expect("a support is destroyed from its socket, and the skill he casts is not: %s" % screen._note.text,
		cast_stays and bag.bracer.sockets[free] == null and bag.find_rune(&"reach") == null and screen._note.text.contains("destroyed"))
	_expect("orbs stand as one counter, none for links or for sockets: %s %s" % [counts, dimmed],
		seen == 1 and not counters[Orb.Kind.THREAD].visible and not counters[Orb.Kind.AWL].visible and plain and counts == [0, 2, 0] and dimmed == [true, false, true] and none_said)
	_main.toggle_bracer()
	await _close()



## The log of his hunts: a line when a stage ends, however it ends, and one for the hunt.
func _check_run_log() -> void:
	await _open()
	var path := "user://playtest_runs_%d.jsonl" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	_main.run_log_path = path
	var player: Player = _main.player
	var level: Level = _main.level
	_main.start_map(1, 5)
	for i: int in 30:
		await process_frame
	player.take_damage(5.0, false, "Draugr")
	player._grace_left = 0.0
	level.leaving.emit()
	level.leaving.emit()
	_main.start_map(2, 6)
	for i: int in 30:
		await process_frame
	player.take_damage(3.0, false, "Draugr")
	player._grace_left = 0.0
	player.fall_now("The long dark")
	await process_frame
	var rows := RunLog.read(path)
	DirAccess.remove_absolute(path)
	var first: Dictionary = rows[0] if rows.size() == 3 else {}
	var second: Dictionary = rows[1] if rows.size() == 3 else {}
	var last: Dictionary = rows[2] if rows.size() == 3 else {}
	_expect("each stage is written to the log of his hunts once, however it ends, and the hunt's end after it: %d lines" % rows.size(),
		rows.size() == 3 and first.get("kind") == "stage" and first.get("outcome") == "cleared" and int(first.get("stage", 0)) == 1 and int(first.get("hits", 0)) == 1
		and float(first.get("seconds", 0.0)) > 0.3 and float(first.get("lowest", 1.0)) < 1.0 and (first.get("harm", {}) as Dictionary).has("Draugr")
		and second.get("outcome") == "died" and int(second.get("stage", 0)) == 2 and second.get("killer") == "The long dark" and float(second.get("lowest", 1.0)) == 0.0
		and not (second.get("runes", []) as Array).is_empty()
		and last.get("kind") == "hunt" and last.get("outcome") == "died" and last.get("killer") == "The long dark")
	await _close()


## An enemy's body on his hurts, once a second for each enemy; one that sleeps or stands apart does not.
func _check_mud() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	# As shipped a stage has mud, away from his start and out of the boss's arena; the same map is the same without it.
	Menace.mire = 1.0
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	var laid := level.mires.size()
	var far := level.mires.all(func(mire: Mire) -> bool: return Vector2(DungeonMap.to_cell(mire.ground) - level.map.start).length() >= Level.MIRE_FREE and not level.map.in_arena(DungeonMap.to_cell(mire.ground)))
	var first_pack: Vector2 = level.enemies[0].ground
	var others := level.enemies.size()
	Menace.mire = 0.0
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	_expect("a stage has mud, never at his start nor in the boss's arena, and none when it is turned off; the dead stand where they stood: %d patches" % laid,
		laid >= 3 and laid <= Level.MIRES and far and level.mires.is_empty() and level.enemies[0].ground == first_pack and level.enemies.size() == others)
	# Its tiles are the floor's own, never a wall or the arena.
	Menace.mire = 1.0
	_main.start_map(1, 5)
	await process_frame
	_expect("mud covers whole tiles of open floor", level.mires.all(func(one: Mire) -> bool:
		var middle := DungeonMap.to_cell(one.ground)
		return one.tiles.size() >= 5 and one.tiles.all(func(tile: Vector2i) -> bool: return level.map.is_floor(middle + tile) and not level.map.in_arena(middle + tile) and one.holds(DungeonMap.to_ground(Vector2(middle + tile))))))
	Menace.mire = 0.0
	_main.start_map(1, 5)
	await process_frame
	# In it he and the dead walk at a little over half their speed; out of it as ever.
	var mire := Mire.create(player.ground + Vector2(2000, 0), 1)
	level.mires.append(mire)
	level.actors.add_child(mire)
	var foe := level.spawn(Level.DRAUGR, player.ground + Vector2(400, 0))
	var dry_from := foe.ground
	foe._walk_along(Vector2.RIGHT, 0.1)
	var dry := foe.ground.distance_to(dry_from)
	foe.ground = mire.ground
	foe._walk_along(Vector2.RIGHT, 0.1)
	var wet := foe.ground.distance_to(mire.ground)
	_expect("mud slows the dead and him alike, and only inside it: %.1f dry, %.1f in mud" % [dry, wet],
		absf(wet - dry * Mire.SLOW) < 0.05 and level.slow_at(mire.ground) == Mire.SLOW and level.slow_at(mire.ground + Vector2(DungeonMap.HALF * 3.0 + 5.0, 0)) == 1.0 and level.slow_at(player.ground) == 1.0)
	# Water lies in the ice caves and mud elsewhere; water is wider and holds less.
	var pool := Mire.create(player.ground + Vector2(-2000, 0), 1, Mire.REACH, Mire.Kind.WATER)
	level.mires.append(pool)
	level.actors.add_child(pool)
	_expect("water lies in the ice and mud elsewhere; water is wider and holds less",
		Mire.kind_in(Biome.of(Biome.Kind.ICE)) == Mire.Kind.WATER and Mire.kind_in(Biome.of(Biome.Kind.BARROW)) == Mire.Kind.MUD and Mire.kind_in(Biome.of(Biome.Kind.FORGE)) == Mire.Kind.MUD
		and level.slow_at(pool.ground) == Mire.WADE and Mire.WADE > Mire.SLOW and pool.reach > mire.reach and level.slow_at(pool.ground + Vector2(Mire.REACH + 20.0, 0)) == Mire.WADE)


## The floor of a bare run: mud sticks to his boots, ice carries him on, and water is neither.
func _check_bare_floor() -> void:
	await _open("", &"jotunn")
	var player := _main.player
	var level := _main.level
	Bare.deathless = true
	Menace.mire = 1.0
	var found := {}
	for stage: int in [1, 2, 3]:
		_main._start_bare_stage(stage)
		await process_frame
		found[stage] = level.mires.map(func(one: Mire) -> Mire.Kind: return one.kind)
		if stage == 1:
			_expect("as many lie there as it says: %d patches, %d plates" % [level.mires.size(), level.plates.size()], level.mires.size() == Bare.patches and level.plates.size() == Bare.plates)
	_expect("mud and water in the barrow, lava and mud in the forge, ice and water in the ice", found[1].has(Mire.Kind.MUD) and found[1].has(Mire.Kind.WATER) and not found[1].has(Mire.Kind.ICE)
		and found[2].has(Mire.Kind.LAVA) and found[2].all(func(kind: Mire.Kind) -> bool: return kind in [Mire.Kind.MUD, Mire.Kind.LAVA]) and found[3].has(Mire.Kind.ICE) and found[3].has(Mire.Kind.WATER) and not found[3].has(Mire.Kind.MUD))
	Menace.mire = 0.0
	_main._start_bare_stage(1)
	await process_frame
	for foe: Draugr in level.enemies.duplicate():
		if foe != level.boss:
			level.enemies.erase(foe)
			foe.queue_free()
	var home := player.ground
	# A field from half a tile to two and a half before him. Tiles lie across the ways he runs.
	var tile := DungeonMap.HALF * 2.0
	var field := func(within: Rect2) -> Array:
		var its: Array[Vector2i] = []
		for x: int in range(-40, 41):
			for y: int in range(-40, 41):
				if within.has_point(DungeonMap.to_ground(Vector2(x, y)) / tile):
					its.append(Vector2i(x, y))
		return its
	var lay := func(kind: Mire.Kind) -> Mire:
		for old: Mire in level.mires:
			old.queue_free()
		level.mires.clear()
		var mire := Mire.create(DungeonMap.to_ground(Vector2(DungeonMap.to_cell(home))), 1, Mire.REACH, kind)
		mire.tiles.assign(field.call(Rect2(0.9, -1.6, 1.2, 3.2)))
		level.mires.append(mire)
		level.actors.add_child(mire)
		player.place(home)
		return mire
	var dash := func() -> float:
		var from := player.ground
		player.dodges = 1.0
		player._start_dodge(Vector2.RIGHT)
		while player.is_dodging():
			await process_frame
		return player.ground.distance_to(from)
	player.place(home)
	var far: float = await dash.call()
	var mud: Mire = lay.call(Mire.Kind.MUD)
	player.ground = mud.ground + Vector2(tile, 0)
	await process_frame
	await process_frame
	_expect("mud is on his boots, and seen there", player.is_muddy() and player._body._mud > 0.9)
	var short: float = await dash.call()
	_expect("a dodge in mud goes half as far: %.0f of %.0f" % [short, far], absf(short / far - 0.5) < 0.04)
	player.place(home)
	player._mud_left = Bare.mud_time
	Input.action_press(&"move_left")
	await process_frame
	await process_frame
	var slow := player._velocity.length()
	await _frames(50)
	var still := player.is_muddy()
	await _frames(14)
	_expect("it slows him for a second after he has left it, and then it is off", absf(slow - player.run_speed() * 0.55) < 1.0 and still and not player.is_muddy() and player._velocity.length() > player.run_speed() * 0.99 and player._body._mud == 0.0)
	Input.action_release(&"move_left")
	# On the ice he goes on as he came, whatever he presses, dodging too.
	var ice: Mire = lay.call(Mire.Kind.ICE)
	Input.action_press(&"move_right")
	while not player.is_sliding() and player.ground.x < home.x + tile * 4.0:
		await process_frame
	Input.action_release(&"move_right")
	Input.action_press(&"move_down")
	await _frames(6)
	var on_ice := player.is_sliding() and ice.holds(player.ground)
	player._start_dodge(Vector2.DOWN)
	_expect("on ice nothing turns him, not even a dodge", on_ice and absf(player.ground.y - home.y) < 0.5 and player._dodge_way.is_equal_approx(Vector2.RIGHT))
	while player.is_sliding():
		await process_frame
	await _frames(20)
	_expect("off it he turns again", not ice.holds(player.ground) and player.ground.y > home.y + 10.0 and not player.is_muddy())
	Input.action_release(&"move_down")
	# Let go of the keys, he still slides to the end.
	ice = lay.call(Mire.Kind.ICE)
	player.ground = ice.ground + Vector2(tile, 0)
	player._velocity = Vector2(20, 0)
	await _frames(60)
	_expect("he is never left standing on it halfway: %s %s %s" % [(player.ground - ice.ground) / tile, player._slide, player._velocity], player.ground.x > ice.ground.x + tile * 2.0 and not ice.holds(player.ground) and not player.is_sliding() and player._velocity == Vector2.ZERO)
	# A wall stops him, and then he may push off another way.
	player.place(home)
	level.mires[0].tiles.assign(field.call(Rect2(-30.0, -1.6, 60.0, 3.2)))
	player._velocity = Vector2(-200, 0)
	for i: int in 900:
		await process_frame
		if i > 5 and not player.is_sliding():
			break
	_expect("a wall ends it: %s %s %s" % [(player.ground - home) / tile, player._slide, player._velocity], not player.is_sliding() and player._velocity == Vector2.ZERO)
	Input.action_press(&"move_right")
	await _frames(4)
	_expect("and he pushes off another way", player.is_sliding() and player._slide.x > 0.0)
	Input.action_release(&"move_right")
	var pool: Mire = lay.call(Mire.Kind.WATER)
	player.ground = pool.ground + Vector2(tile, 0)
	await process_frame
	await process_frame
	_expect("water neither carries him on nor sticks", not player.is_sliding() and not player.is_muddy() and level.slow_at(player.ground) == Mire.WADE)
	# Water soaks him and the dead: lightning does more, fire less, and it dries off.
	Bare.deathless = false
	var blow := func(element: StringName) -> float:
		player.health = player.max_health()
		player._grace_left = 0.0
		player.take_damage(10.0, false, "", element)
		return player.max_health() - player.health
	_expect("he is soaked: lightning does more to him, fire less, a claw as ever", player.is_soaked() and [blow.call(&"lightning"), blow.call(&"fire"), blow.call(&"")] == [15.0, 5.0, 10.0])
	player.ground = home
	await _frames(30)
	_expect("he is soaked after he has left it too: %.1f s" % player.soaked_left, player.soaked_left > 9.0 and player.soaked_left < 9.8)
	player.soaked_left = 0.01
	await process_frame
	await process_frame
	_expect("and then dry", not player.is_soaked() and blow.call(&"lightning") == 10.0)
	var foe := level.spawn(Level.DRAUGR, pool.ground + Vector2(tile, 0))
	foe.max_health = 1000.0
	var struck := func(element: StringName) -> float:
		foe.health = 1000.0
		foe.take_hit({element: 100.0}, Vector2.ZERO)
		return 1000.0 - foe.health
	level.wake(foe)
	foe._soaked_left = 0.0
	foe.ground = pool.ground + Vector2(tile, 0)
	await process_frame
	foe.set_process(false)
	foe.ground = home + Vector2(-tile, 0)
	_expect("so is one of the dead who was in it: %.1f s" % foe._soaked_left, foe._soaked_left > 9.0 and [struck.call(&"lightning"), struck.call(&"fire"), struck.call(&"ice"), struck.call(&"physical")] == [150.0, 50.0, 100.0, 100.0])
	foe._soaked_left = 0.0
	_expect("and no longer when he has dried", [struck.call(&"lightning"), struck.call(&"fire")] == [100.0, 100.0])
	# Lava slows him and burns him over and over, and spares him from nothing else.
	foe.ground = home + Vector2(-900.0, 0)
	var lava: Mire = lay.call(Mire.Kind.LAVA)
	player.soaked_left = 0.0
	player._lava_left = 0.0
	player.health = player.max_health()
	player._grace_left = 0.0
	player.ground = lava.ground + Vector2(tile, 0)
	await _frames(3)
	_expect("lava burns him as he steps in, and slows him: %.1f" % player.health, player.max_health() - player.health == Bare.lava_damage and level.slow_at(player.ground) == Bare.lava_speed / 100.0)
	player.take_damage(5.0)
	_expect("a claw still hurts him in it", player.max_health() - player.health == Bare.lava_damage + 5.0)
	await _frames(60)
	_expect("it burns on, right after a claw too: %.1f" % player.health, player.max_health() - player.health == Bare.lava_damage * 3.0 + 5.0)
	player.ground = home
	var out := player.health
	await _frames(60)
	_expect("out of it no more", player.health == out)
	player.health = player.max_health()
	player.place(home)
	await dash.call()
	_expect("a dash crosses it unhurt: %.1f" % player.health, player.ground.x > lava.ground.x + tile and player.health == player.max_health())
	player.ground = lava.ground + Vector2(tile, 0)
	player.soaked_left = 5.0
	player._lava_left = 0.0
	player.health = player.max_health()
	await _frames(3)
	_expect("less while he is soaked", is_equal_approx(player.max_health() - player.health, Bare.lava_damage * 0.5))
	# The dead burn too, but not in their sleep, and one can die of it.
	foe.set_process(true)
	foe.health = 1000.0
	foe._soaked_left = 0.0
	foe._lava_left = 0.0
	player.ground = home
	for i: int in 60:
		foe.ground = lava.ground + Vector2(tile, 0)
		await process_frame
	_expect("lava burns one of the dead: %.1f" % foe.health, foe.health < 1000.0 and foe.health >= 1000.0 - Bare.lava_foes * 3.0)
	var sleeper := level.spawn(Level.DRAUGR, lava.ground + Vector2(tile, 0))
	# At once, before he notices the hunter beside him.
	var asleep := sleeper._asleep
	sleeper._process(0.1)
	var slept_well := asleep and sleeper.health == sleeper.max_health
	level.wake(sleeper)
	sleeper._process(0.1)
	_expect("not one who sleeps, until he wakes", slept_well and sleeper.health == sleeper.max_health - Bare.lava_foes)
	level.enemies.erase(sleeper)
	level.awake.erase(sleeper)
	sleeper.queue_free()
	foe.health = 0.5
	foe._lava_left = 0.0
	foe.ground = lava.ground + Vector2(tile, 0)
	await _frames(3)
	_expect("and he can die of it", not is_instance_valid(foe))
	player.soaked_left = 0.0
	player.ground = lava.ground + Vector2(tile, 0)
	player.health = 1.0
	player._lava_left = 0.0
	await _frames(3)
	_expect("it can kill him", player.is_dead() and player.last_hit_by == "Lava")
	await _close()


func _check_arc() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	var pool := Mire.create(player.ground + Vector2(600, 0), 1, Mire.REACH, Mire.Kind.WATER)
	var bog := Mire.create(player.ground + Vector2(-600, 0), 1)
	for mire: Mire in [pool, bog]:
		level.mires.append(mire)
		level.actors.add_child(mire)
	var foes: Array[Draugr] = []
	# Two in the pool, one beside it, two in the mud.
	for at: Vector2 in [pool.ground, pool.ground + Vector2(40, 0), pool.ground + Vector2(pool.reach + 60.0, 0), bog.ground, bog.ground + Vector2(40, 0)]:
		var foe := level.spawn(Level.DRAUGR, at)
		foe.set_process(false)
		# Where the check wants him, whatever floor a spawn would look for.
		foe.ground = at
		foe.max_health = 1000.0
		foe.health = 1000.0
		foes.append(foe)
	foes[0].take_hit({&"physical": 50.0}, Vector2.ZERO)
	var after_steel := foes[1].health
	foes[0].take_hit({&"lightning": 50.0}, Vector2.ZERO)
	var after_bolt := foes[1].health
	foes[0].take_hit({&"lightning": 50.0}, Vector2.ZERO)
	var after_second := foes[1].health
	foes[3].take_hit({&"lightning": 50.0}, Vector2.ZERO)
	_expect("lightning that strikes one of the dead in water runs to the others in the pool, 60%% of it, once a while; steel does not, nor does mud carry it: %d, %d, %d" % [roundi(after_steel), roundi(after_bolt), roundi(after_second)],
		after_steel == 1000.0 and absf(after_bolt - (1000.0 - 50.0 * Mire.ARC_SHARE)) < 0.5 and after_second == after_bolt and foes[2].health == 1000.0 and foes[4].health == 1000.0 and foes[1].ailments.shock > 0.0)
	# He takes a little of it if he wades there, never more than a cap of his health; nothing on dry ground.
	pool._arc_left = 0.0
	player._grace_left = 0.0
	var whole := player.health
	foes[0].take_hit({&"lightning": 50.0}, Vector2.ZERO)
	var dry_loss := whole - player.health
	pool._arc_left = 0.0
	player.place(pool.ground + Vector2(0, 40))
	player._grace_left = 0.0
	foes[0].take_hit({&"lightning": 5000.0}, Vector2.ZERO)
	var wet_loss := whole - player.health
	_expect("it reaches him too if he stands in the pool, capped: %.1f lost of %d" % [wet_loss, roundi(player.max_health())],
		dry_loss == 0.0 and wet_loss > 0.0 and wet_loss <= player.max_health() * Mire.ARC_CAP * player.damage_taken() * level.offer.harm() + 0.01)


func _check_spikes() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	Menace.mire = 1.0
	var barrow := MapOffer.new()
	barrow.biome = Biome.Kind.BARROW
	_main.start_map(1, 5, barrow)
	for i: int in 10:
		await process_frame
	var laid := level.plates.size()
	var clear := level.plates.all(func(one: SpikePlate) -> bool: return level.mire_at(one.ground) == null and Vector2(DungeonMap.to_cell(one.ground) - level.map.start).length() >= Level.MIRE_FREE)
	var ice := MapOffer.new()
	ice.biome = Biome.Kind.ICE
	_main.start_map(1, 5, ice)
	for i: int in 10:
		await process_frame
	var in_ice := level.plates.size()
	Menace.mire = 0.0
	_main.start_map(1, 5, barrow)
	for i: int in 10:
		await process_frame
	_expect("a barrow has spike plates in its floor, clear of the mud and of his start; an ice cave has none: %d" % laid,
		laid >= 3 and laid <= Level.PLATES and clear and in_ice == 0 and level.plates.is_empty())
	# One of the dead steps on it: it glows, then the spikes take a third of his health and none from one beside it.
	var plate := SpikePlate.create(player.ground + Vector2(500, 0), level)
	level.plates.append(plate)
	level.actors.add_child(plate)
	var on := level.spawn(Level.DRAUGR, plate.ground)
	var beside := level.spawn(Level.DRAUGR, plate.ground + Vector2(SpikePlate.REACH + 40.0, 0))
	for foe: Draugr in [on, beside]:
		foe.set_process(false)
		foe.max_health = 1000.0
		foe.health = 1000.0
		level.wake(foe)
	on.ground = plate.ground
	beside.ground = plate.ground + Vector2(SpikePlate.REACH + 40.0, 0)
	plate.tick(0.01)
	var armed := plate.state == SpikePlate.State.ARMED and on.health == 1000.0
	plate.tick(SpikePlate.WAIT)
	_expect("a step sets a plate off, and after a moment its spikes take a third of the health of the dead on it and none beside it: %d and %d" % [roundi(on.health), roundi(beside.health)],
		armed and plate.state == SpikePlate.State.UP and absf(on.health - 1000.0 * (1.0 - SpikePlate.SHARE)) < 0.5 and beside.health == 1000.0)
	# It rests, then works again; him it takes little from, and nothing while he dodges.
	plate.tick(SpikePlate.STAND)
	var resting := plate.state == SpikePlate.State.REST
	plate.tick(0.01)
	var still := plate.state == SpikePlate.State.REST
	plate.tick(SpikePlate.REST)
	on.ground = Vector2(-9000, -9000)
	player.place(plate.ground)
	player._grace_left = 0.0
	var whole := player.health
	plate.tick(0.01)
	plate.tick(SpikePlate.WAIT)
	var lost := whole - player.health
	_expect("it rests and works again; of him the spikes take a little: %.1f of %d" % [lost, roundi(player.max_health())],
		resting and still and lost > 0.0 and lost <= player.max_health() * SpikePlate.HIM * player.damage_taken() * level.offer.harm() + 0.01)


func _check_touch() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	var foe := level.spawn(Level.DRAUGR, player.ground + Vector2(400, 0))
	level.wake(foe)
	foe._rising = 0.0
	# He stands spent after a blow, so nothing but his body can hurt.
	foe._state = Draugr.State.RECOVER
	foe._timer = 99.0
	foe.ground = player.ground + Vector2(10, 0)
	player._grace_left = 0.0
	var whole := player.health
	await process_frame
	await process_frame
	var touched := whole - player.health
	var due := foe.damage * Draugr.TOUCH_SHARE * player.damage_taken() * level.offer.harm()
	player._grace_left = 0.0
	foe.ground = player.ground + Vector2(10, 0)
	for i: int in 10:
		await process_frame
	var again := whole - player.health
	foe._touch_wait = 0.0
	foe._asleep = true
	player._grace_left = 0.0
	for i: int in 5:
		await process_frame
	var asleep := whole - player.health
	foe._asleep = false
	foe.ground = player.ground + Vector2(foe.radius + Player.RADIUS + 4.0, 0)
	foe._timer = 99.0
	for i: int in 3:
		await process_frame
	var apart := whole - player.health
	_expect("an enemy's body on his hurts for half its blow, not again within a second, and not while it sleeps or stands apart: %.1f of %.1f" % [touched, due],
		is_equal_approx(touched, due) and due > 0.0 and is_equal_approx(again, touched) and is_equal_approx(asleep, touched) and is_equal_approx(apart, touched)
		and player.harm.has(foe.spoken_name()))
	await _close()


## An elite hunt: more named dead than the same map holds without it, and three artifacts in the boss's three.
func _check_elite_hunt() -> void:
	await _open()
	var level: Level = _main.level
	_main.start_map(3, 41)
	await process_frame
	var plain_named := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy.elite_name != "").size()
	var plain_all := level.enemies.size()
	var door := MapOffer.new()
	door.elite = true
	_main.start_map(3, 41, door)
	await process_frame
	var named := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy.elite_name != "").size()
	var prizes := level.elite_prizes()
	var relics := prizes.filter(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.ARTIFACT).size()
	_expect("an elite hunt holds more named dead than the same map without it (%d against %d), and its boss gives a choice of three artifacts of his own: %d, others %d against %d" % [named, plain_named, relics, level.enemies.size() - named, plain_all - plain_named],
		named >= plain_named + 4 and level.enemies.size() - named == plain_all - plain_named and relics == 3)
	await _close()


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
