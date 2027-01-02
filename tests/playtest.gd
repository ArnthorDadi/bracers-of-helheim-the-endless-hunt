extends SceneTree
## Scripted checks. Parts are independent, so they can run at the same time.
## godot --headless --fixed-fps 60 --script tests/playtest.gd -- <part> [output folder]
## <part> is a build name below, "bare" plus a seed (whole runs, played by a bot), a part of `_run`, or the name of one check, such as "_check_wolves". Without --headless it saves screenshots.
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
## The place of an upgrade in Boons.ALL.
const VIGOR := 0
## The place of a rise in Growth.RISES.
const HIDE := 1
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
var _seen := {}
## Corpses on the map when its boss was dead.
var _bodies := 0


## Artifacts that give whatever a check needs.
class Given extends Artifacts:
	var given: Array[StatMod] = []

	func mods() -> Array[StatMod]:
		return given


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_part = args[0]
	if args.size() > 1:
		_out = args[1]
	seed(1)
	Settings.path = ""
	BalanceFile.path = ""
	BalanceFile.old_path = ""
	_run.call_deferred()


func _run() -> void:
	if BUILDS.has(_part):
		await _one_map(BUILDS[_part])
	elif _part.begins_with("_check"):
		# One check by its name.
		await call(_part)
	if _part == "bare":
		await _check_intro()
		await _check_bare()
		await _check_shut_rooms()
	elif _part.begins_with("bare"):
		await _bare_run(int(_part.trim_prefix("bare")))
	if _part == "screen":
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
		await _check_fall()
		await _check_skill_bar()
		await _check_packs()
		await _check_seal()
		await _check_archers()
		await _check_marks()
		await _check_axe()
		await _check_bloated()
		await _check_seer()
		await _check_wolves()
		await _check_chanter()
		await _check_garm()
		await _check_shield_bearer()
		await _check_tips()
		await _check_elite_deaths()
		await _check_hexer()
		await _check_dodge()
		await _check_torches()
		await _check_end_bosses()
		await _check_hel()
		await _check_new_supports()
		await _check_bolt()
		await _check_crit_feel()
		await _check_hardest_blow()
		await _check_rot_and_trail()
		await _check_hoard()
		await _check_levels()
		await _check_realms()
		await _check_auto_fire()
		await _check_settings_rows()
		await _check_pointer()
		await _check_rebind()
		await _check_menu_standards()
		await _check_leaper()
		await _check_ranged_threat()
		await _check_exp_shards()
		await _check_clock()
		await _check_pointers()
		await _check_chest_pick()
		await _check_boss_pick()
		await _check_rune_pick()
		await _check_paper_look()
		# Late, so the dice it rolls shift few checks: a check earlier in the list changed how a wolf leapt.
		await _check_side_weapons()
	if _part == "dodge":
		await _check_dodge()
	if _part == "bosses":
		await _check_axe()
		await _check_boss_turns()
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
		await _check_levels()
	if _part == "hud":
		await _check_minimap()
		await _check_clock()
	if _part == "near":
		await _check_near()
	if _part == "finds":
		await _check_plain_start()
		await _check_scarce_health()
		await _check_finds()
	if _part == "rounds":
		await _check_rounds()
	if _part == "learn":
		await _check_first_hunt()
		await _check_card_lesson()
		await _check_meet_card()
		await _check_safe_first_meeting()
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
		await _check_touch()
		await _check_spikes()
	if _part == "armor":
		await _check_armor_effects()
	if _part == "map":
		await _check_minimap()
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
	# The bot's runs may be turned from outside (BARE); a check puts back what it turned, or the next one is played on it.
	if not _part.begins_with("bare"):
		_expect("the checks left every number as they found it: %s" % Balance.told(Build.skill), not Balance.is_tuned() and not Build.deathless)
	quit(1 if _failed else 0)


## Saving is off by default, so tests never touch the real save.
func _open(save_path: String = "", bare: StringName = &"mjolnir") -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = save_path
	_main.bare = bare
	_main.shows_intro = false
	root.add_child(_main)
	await process_frame
	_main.player.use_mouse = false
	# The boss's arena is the open floor many checks stand on: its gates shut only in their own check and for the bots.
	_main.level.locks = false
	# The dice of what he is offered are thrown anew each game. Left so, a check failed now and then.
	_main.player.inventory.rng.seed = 7
	# The hoard's ceremony stops the fight for seconds: only its own check lets it.
	_main.ceremonies = false
	# And levels, whose rises would change what a blow does: only runs and their own check have them.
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


func _one_map(runes: Array) -> void:
	await _open()
	_main.level.locks = true
	var inventory := _main.player.inventory
	inventory.bracer.socket_count = runes.size()
	for i: int in runes.size():
		inventory.bracer.sockets[i] = null if runes[i] == &"" else RuneLibrary.find(runes[i])
	inventory.changed.emit()
	_main.start_map(1, 11)
	# These ask whether a skill can clear a stage, not whether the bot can stay alive on it.
	Build.set_deathless(_part != "still" and _part != "start")
	var time := await _play_map(_part == "still")
	Build.set_deathless(false)
	if _part == "still":
		_expect("standing still gets you killed", _main.player.is_dead())
	elif _part != "start":
		# The first skill alone may fail.
		_expect("map finished", _main.level.depth == 2)
	_check_bodies()
	_check_fight_sounds()
	print("%s: %.0fs, %d health, %d kills, boss %s" % [_part, time, int(_main.player.health), _main.level.kills,
		"%d%%" % roundi(100.0 * _main.level.boss.health / _main.level.boss.max_health) if _main.level.boss != null else "dead"])
	await _close()


## Kills leave bodies until the next map.
func _check_bodies() -> void:
	if _main.level.depth == 1:
		return
	_expect("bodies on the cleared map: %d" % _bodies, _bodies > 0)
	_expect("bodies are gone on the next stage", not _main.level.actors.get_children().any(func(node: Node) -> bool: return node is Corpse))


## A finished map must have made these sounds.
func _check_fight_sounds() -> void:
	var expected: Array[StringName] = [&"hit", &"draugr_die", &"draugr_wake", &"step"]
	if _part == "still":
		expected = [&"throw", &"hit", &"swipe", &"hurt", &"death"]
	elif _part != "start":
		expected.append_array([&"boss_roar", &"boss_slam", &"boss_fall", &"portal", &"portal_enter", &"land", &"chest"])
		expected.append({&"mjolnir": &"throw", &"jotunn": &"slam", &"nifl": &"frost"}[BUILDS[_part][0]])
	var silent := expected.filter(func(id: StringName) -> bool: return not Sound.play_counts.has(id))
	_expect("sounds were heard, missing: %s" % [silent], silent.is_empty())
	# With the starting runes, time can run out in the middle of the boss fight.
	var level := _main.level
	var fighting := level.boss != null and level.awake.has(level.boss) and not _main.player.is_dead()
	# One who fell to the boss hears neither: how strong the bot's hunt was is not what is checked here.
	_expect("boss music plays for the boss only", _main.player.is_dead() or Sound.music_playing == (&"boss" if fighting else &"dungeon"))


## "bare" and a number: the bot plays the run, as hard as it ships, with each skill in turn. For weighing, not a check.
func _bare_run(map_seed: int) -> void:
	# BARE=1.2,0.8 tries the dead with 1.2 times their health and 0.8 times their damage; BARE_SKILLS=mjolnir,storm only those skills.
	var knobs := OS.get_environment("BARE").split_floats(",", false)
	if knobs.size() == 2:
		for foe: Foe in Foes.all:
			for column: int in 2:
				FoeNumbers.set_kind(foe.id, column, FoeNumbers.kind_shipped(foe.id)[column] * knobs[column])
	var only := OS.get_environment("BARE_SKILLS").split(",", false)
	for skill: Array in Bare.SKILLS:
		if not only.is_empty() and not only.has(String(skill[0])):
			continue
		seed(map_seed)
		await _open("", skill[0])
		_main.level.locks = true
		_main.level.levels = Build.level_ups
		# How much of his health each stage took, in how many hits, and how much of it once its boss was up.
		var took: Array = [0, 0.0, 0.0]
		_main.player.hurt.connect(func(share: float) -> void:
			took[0] += 1
			took[1] += share
			if _main.level.sealed:
				took[2] += share)
		for stage: int in range(1, StageNumbers.length + 1):
			took.assign([0, 0.0, 0.0])
			var time := await _play_map(false)
			var won := _main.fall_screen.is_ending()
			print("bare %s stage %d: %s after %.0fs, killer %s, boss %s, %d kills" % [skill[0], stage,
				"won" if won else "cleared" if _main.level.depth > stage else "died" if _main.player.is_dead() else "out of time", time,
				_main.player.last_hit_by if _main.player.is_dead() else "-",
				"%d%%" % roundi(100.0 * _main.level.boss.health / _main.level.boss.max_health) if _main.level.boss != null else "down", _main.level.kills])
			print("    level %d, %d of the dead left standing" % [_main.player.inventory.growth.level(), _main.level.left()])
			print("    %d hits took %.0f%%, %.0f%% of it with the boss up" % [took[0], took[1] * 100.0, took[2] * 100.0])
			# BARE_ON=1 goes on after a fall, with the levels he had, to see how the later stages stand.
			if not won and _main.level.depth == stage and OS.get_environment("BARE_ON") != "" and stage < StageNumbers.length:
				_main._start_bare_stage(stage + 1)
				await process_frame
				continue
			if won or _main.level.depth == stage:
				break
		await _close()


## What a run hands out: artifacts from a chest room and from champions, support runes from bosses, and all of it stays
## his until the run ends, whatever he turns in the dev menu.
func _check_finds() -> void:
	await _open()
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
	view.hide()
	view.choice.take(view._prizes[0])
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
	_expect("and all can be switched on again", Build.switched_off.is_empty() and level.relic_prizes(Vector2.ZERO, false).size() == 3)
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
		view.hide()
		view.choice.take(view._prizes[0])
		await _frames(3)
		_expect("stage %d: %s feeds his skill" % [stage, rune], bag.bracer.supports().size() == stage and bag.find_rune(rune) != null and not level.picks_wait())
	_expect("every support that fits can turn up: %d" % RuneLibrary.pool().filter(func(one: Rune) -> bool: return not one.is_skill() and one.supports(bag.bracer.main_rune())).size(), RuneLibrary.known.is_empty())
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
	view.hide()
	view.choice.take(view._prizes[0])
	await process_frame
	_main._start_bare()
	await process_frame
	_expect("a new run begins with none of it", bag.artifacts.held.is_empty() and bag.bracer.supports().is_empty() and level.depth == 1)
	_main.ceremonies = false
	Balance.reset()
	await _close()


func _until_shown(view: Control) -> void:
	for i: int in 900:
		await process_frame
		if view.visible:
			return


## Open floor and no one on it but him, for a check of the fight itself: nothing to clear away, and no wall within reach.
func _arena(depth := 1) -> void:
	_main.level.build_open(depth, 11)


## Floor all around him, for what needs more room than the one he stands in.
func _open_floor(blocks := 7) -> void:
	var middle := DungeonMap.to_cell(_main.player.ground) / DungeonMap.BLOCK
	for x: int in range(-blocks, blocks + 1):
		for y: int in range(-blocks, blocks + 1):
			_main.level.map._set_block(middle + Vector2i(x, y), 1)


func _wait_real(seconds: float) -> void:
	await _frames(roundi(seconds * 60.0))


## Into a room he has not been in, a few steps from its middle.
func _step_into(room: RoomPlan.Room) -> void:
	_main.player.ground = DungeonMap.to_ground(Vector2(room.middle())) + Vector2(0, 230)
	await _frames(8)


func _fell_room(room: RoomPlan.Room) -> void:
	for foe: Draugr in _main.level.foes_in(room):
		foe.take_hit({&"physical": 1e9}, Vector2.ZERO)
	await _frames(100)


## One more group of this role, in the first room where the dead wait: whatever the drawings of this floor hold.
func _mustered(role: StringName) -> Array[Draugr]:
	var room: RoomPlan.Room = _main.level.map.plan.of_kind(RoomPlan.Kind.FIGHT)[0]
	StageBuilder.new(_main.level).muster(room, room.groups[0][0], role, false)
	return _main.level.enemies.back().pack


func _next_fight() -> RoomPlan.Room:
	var level := _main.level
	return level.map.plan.rooms.filter(func(one: RoomPlan.Room) -> bool: return one.kind == RoomPlan.Kind.FIGHT and not level.been.has(one))[0]


## A first hunt teaches itself: keys on the floor, three rooms that each hold one lesson, a card for whoever he has not
## met, and none of it twice.
func _check_first_hunt() -> void:
	seed(11)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = ""
	_main.shows_intro = false
	_main.teaches = true
	root.add_child(_main)
	await process_frame
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var hud := _main.hud
	var met := _main.keep.met
	player.use_mouse = false
	level.levels = false
	Build.set_deathless(true)
	Settings.auto_fire = false
	await _frames(30)
	_expect("a first hunt has four lessons to give: %s" % [level.lessons], level.lessons == Main.LESSONS)
	var move: FloorSign = level._signs.get(&"move")
	_expect("the keys he moves with lie on the floor where he starts", move != null and move.keys().size() == 4 and level.map.room_at(DungeonMap.to_cell(Iso.to_ground(move.position))).kind == RoomPlan.Kind.START
		and level.sees(move))
	_expect("nothing is said, and nothing stops", hud.lesson_words() == "" and not paused and not _main.meet_view.visible)
	var first := _next_fight()
	await _step_into(first)
	_expect("he has moved: that lesson is done, and its keys go", met.has("lesson: move") and not level.lessons.has(&"move") and move._fading)
	_expect("the first room of the dead holds one of them: %d" % level.foes_in(first).size(), level.lesson == &"hammer" and level.foes_in(first).size() == 1 and level.foes_in(first)[0].kind == &"draugr" and level._ambushes_in(first).is_empty())
	_expect("and a line says how he strikes: %s" % hud.lesson_words(), hud.lesson_words().contains("Strike") and level.shut_room == first)
	# He stirs a breath after the room shuts (Level.ENTRY_BREATH), and the card comes a moment after that.
	await _frames(95)
	var first_card := _main.meet_view
	_expect("the first of the dead has a card too: %s" % first_card.heading, first_card.visible and paused and first_card.heading == "Draugr" and first_card._said.text.contains("claw")
		and first_card.rows() == 1 and first_card._stage.shown is Draugr)
	first_card.go_on()
	await _frames(3)
	_expect("Enter, and the fight goes on", not first_card.visible and not paused and met.has("Draugr"))
	await _fell_room(first)
	_expect("it falls, the room opens, and the line is gone", level.shut_room == null and met.has("lesson: hammer") and hud.lesson_words() == "")
	var second := _next_fight()
	await _step_into(second)
	var spearman := level.foes_in(second)[0] if level.foes_in(second).size() == 1 else null
	_expect("the second holds one spearman who stands more than one blow", level.lesson == &"dodge" and spearman is Spearman and spearman.health == Level.LESSON_HEALTH)
	var dodge: FloorSign = level._signs.get(&"dodge")
	_expect("the key he dodges with lies on its floor, and a line names it", dodge != null and dodge.keys().size() == 1 and level.map.room_at(DungeonMap.to_cell(Iso.to_ground(dodge.position))) == second
		and hud.lesson_words().contains("Dodge"))
	# He stirs a breath after the room shuts (Level.ENTRY_BREATH), and the card comes a moment after that.
	await _frames(95)
	var card := _main.meet_view
	_expect("a moment later the fight stands still, and a card says who he is: %s" % card.heading, card.visible and paused and card.heading == "Spearmen" and card._said.text.contains("thrust") and card.line.contains("New"))
	var shown := card._stage.shown
	_expect("on the card stands one like him, alone: the hunter he goes at is not seen, and no key moves him", shown is Spearman and shown != spearman and card._stage.level.player.puppet and not card._stage.level.player.visible and card._stage.level.is_show)
	var stood := spearman.ground
	var thrusts := 0
	Input.action_press(&"move_right")
	var stand_in := card._stage.level.player.ground
	for frame: int in 300:
		await process_frame
		thrusts += int((shown as Spearman).is_striking())
	Input.action_release(&"move_right")
	_expect("there he does what he does, again and again: %d frames of it" % thrusts, thrusts > 30)
	_expect("while the real one waits, and nothing is taken from the hunter on the card", spearman.ground == stood and card._stage.level.player.ground == stand_in and player.health == player.max_health())
	card.go_on()
	await _frames(3)
	_expect("Enter, and the fight goes on", not card.visible and not paused and card._stage.level == null)
	_expect("he is not shown again", met.has("Spearmen"))
	Input.action_press(&"dodge")
	await _frames(3)
	Input.action_release(&"dodge")
	await _frames(40)
	_expect("he dodges: that lesson is done, its line and its key go", met.has("lesson: dodge") and hud.lesson_words() == "" and (not is_instance_valid(dodge) or dodge._fading))
	await _fell_room(second)
	var third := _next_fight()
	await _step_into(third)
	_expect("the third holds a small horde, and no words: %d" % level.foes_in(third).size(), level.lesson == &"horde" and level.foes_in(third).size() == Level.LESSON_HORDE and hud.lesson_words() == "")
	await _fell_room(third)
	_expect("with that he has learned it all: %s" % [met], level.lessons.is_empty() and Main.LESSONS.all(func(which: StringName) -> bool: return met.has(Main.LESSON + which)) and _main.lessons_left().is_empty())
	var fourth := _next_fight()
	await _step_into(fourth)
	_expect("the next room is as the dice made it: %d" % level.foes_in(fourth).size(), level.lesson == &"" and level.foes_in(fourth).size() >= 4)
	card.close()
	paused = false
	# The boss has a card too, once.
	_main.start_map(1, 11)
	await _frames(20)
	_expect("the next hunt has no lessons, and no keys on the floor", level.lessons.is_empty() and level._signs.is_empty() and level.foes_in(_next_fight()).size() >= 4)
	player.ground = level.map.boss_at() + Vector2(0, 150)
	await _frames(60)
	_expect("before a boss the fight stands still too: %s" % card.heading, card.visible and paused and card.heading == Foes.bosses()[0].title and card.line.contains("boss") and card._said.text == Foes.bosses()[0].advice and card._stage.shown is Jarl)
	# Left to himself he would only slam and leap: the rest he does when he is hurt. The card takes him through it.
	var jarl := card._stage.shown as Jarl
	var stood_before := level.enemies.size()
	var did := {}
	var called := 0
	var axes := 0
	for frame: int in 1100:
		await process_frame
		if not is_instance_valid(jarl) or card._stage.shown != jarl:
			break
		if jarl._state == Draugr.State.WINDUP:
			did[jarl._attack] = true
		called = maxi(called, card._stage.level.enemies.size() - 1)
		axes += int(is_instance_valid(jarl._axe))
	_expect("on his card he slams, leaps, calls the dead and throws his axe: %s, %d called, %d frames of the axe" % [did.keys(), called, axes],
		did.has(Jarl.Attack.SLAM) and did.has(Jarl.Attack.LEAP) and did.has(Jarl.Attack.THROW) and called >= 4 and axes > 10)
	_expect("and none of that is in the real fight", level.enemies.size() == stood_before and level.boss.health == level.boss.max_health and paused)
	for frame: int in 900:
		await process_frame
		if card._stage.shown != jarl:
			break
	_expect("when he has done it all, it starts over", card._stage.shown != jarl and card._stage.shown is Jarl and card._stage.level.enemies.size() == 1)
	card.go_on()
	await _frames(3)
	_main.start_map(1, 11)
	await _frames(20)
	player.ground = level.map.boss_at() + Vector2(0, 150)
	await _frames(60)
	_expect("but not the second time", not card.visible and not paused and level.awake.has(level.boss))
	_main.start_map(4, 11)
	await _frames(20)
	player.ground = level.map.boss_at() + Vector2(0, 150)
	await _frames(60)
	_expect("in the next phase he has learned something, and the card says only that: %s" % card._said.text, card.visible and card._said.text == Foes.bosses()[0].learned)
	card.go_on()
	await _frames(3)
	# Asked for in the settings, all of it comes again.
	_main.forget_lessons()
	_expect("Show hints again: everything is told anew", met.is_empty() and _main.lessons_left() == Main.LESSONS)
	# The first fall says what is not lost.
	Build.set_deathless(false)
	player.fall_now("a test")
	await _frames(5)
	_expect("the first fall says that souls stay", _main.fall_screen.lesson.contains("souls") and met.has("lesson: fall") and _main.keep.owes_cards_lesson())
	_expect("and offers him his cards before another hunt", _main.fall_screen.buttons().map(func(way: CarvedButton) -> String: return way.text) == ["See your cards", "Hunt again", "Back to the menu"])
	var price := _main.keep.boons.cheapest()
	_expect("and leaves him enough of them for one upgrade: %d of %d" % [_main.keep.souls, price], price > 0 and _main.keep.souls == price and player.tally.souls == price)
	# And Odin lends him his main rune as a mint legendary, last of what the hunt raised.
	var keep := _main.keep
	var lent: Array = _main.fall_screen.raised.back() if not _main.fall_screen.raised.is_empty() else []
	_expect("Odin lends him his main rune, a mint legendary, and it is not noted as held: %s" % [lent],
		keep.lent == Saga.Lent.OUT and keep.lent_rune == _main.bare and RaisedView.is_odins(lent) and lent[2] == Keeping.MINT and lent[4] == Keeping.LEGENDARY and lent[5] == RaisedView.LENDS
			and not keep.best.has(Saga.BEST_RUNE + _main.bare))
	_main.hunt_again()
	await _frames(20)
	_expect("and a hunt after it gives the lessons he has not done", level.lessons == Main.LESSONS)
	var grade: float = player.inventory.bracer.main_rune().grade
	_expect("on that hunt his main rune is the mint legendary: %.3f of a level more" % grade, is_equal_approx(grade, Keeping.card_times(Keeping.MINT, Keeping.LEGENDARY) - 1.0) and keep.lent == Saga.Lent.OUT)
	player.fall_now("a test")
	await _frames(5)
	_expect("the second fall does not, and gives nothing", _main.fall_screen.lesson == "" and _main.fall_screen.buttons().size() == 2 and _main.keep.souls == price)
	var back: Array = _main.fall_screen.raised.back() if not _main.fall_screen.raised.is_empty() else []
	_expect("Odin takes it back, and he is not lent one again; nothing of it is his: %s" % [back],
		keep.lent == Saga.Lent.BACK and RaisedView.is_odins(back) and back[5] == RaisedView.TAKES and not keep.best.has(Saga.BEST_RUNE + _main.bare) and not keep.lend(_main.bare))
	_expect("but the collection still owes him its lesson", _main.keep.owes_cards_lesson())
	Build.set_deathless(false)
	await _close()


## From the end of a first hunt to his first card: by keys, then by mouse, then by one who leaves and by one with no souls.
func _check_card_lesson() -> void:
	var path := "user://playtest_lesson_%d.json" % OS.get_process_id()
	Settings.path = "user://playtest_settings_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = path
	_main.shows_intro = false
	_main.teaches = true
	root.add_child(_main)
	await process_frame
	_main.start_map(1, 11)
	_main.keep.meet("Spearmen")
	_main.player.fall_now("a test")
	for i: int in 900:
		if _main.fall_screen.is_armed() and root.gui_get_focus_owner() != null:
			break
		await process_frame
		if i == 30:
			await _press(&"use")
	var on := root.gui_get_focus_owner() as Button
	_expect("the mark is on his cards after a first fall", on != null and on.text == "See your cards")
	await _press(&"ui_accept")
	await _frames(5)
	_main = null
	var book := ScreenFrame.top() as CollectionView
	_expect("Enter takes him to the menu, with the collection open at the enemies", _at_menu() and book != null and book._tab == Cards.Kind.ENEMIES and book.lesson.step == CardLesson.Step.FOUND)
	await _frames(100)
	_expect("a strip over the book says what becomes a card, and the ribbon of the upgrades is lit: %s" % [book.lesson._said],
		book.lesson.visible and book.lesson._said[0].contains("becomes a card") and book.lesson._light.position == book._marks[0].position)
	_expect("and the dark he came through has lifted", (root.find_children("*", "Title", false, false).back() as Title)._curtain.modulate.a == 0.0)
	await _screenshot("lesson_found")
	await _press(&"skill_4")
	await _frames(90)
	await _press(&"skill_4")
	await _frames(90)
	_expect("E takes him round to the upgrades, where Vigor is lit and has the mark: %s" % [book.lesson._said],
		book._tab == Cards.Kind.UPGRADES and book.lesson.step == CardLesson.Step.BUY and book.lesson._said[0] == "Souls buy cards. You have 2." and book.lesson._light.has_area() and root.gui_get_focus_owner() == book.card(CardLesson.VIGOR))
	await _screenshot("lesson_buy")
	await _press(&"ui_accept")
	await _frames(40)
	_expect("Enter lifts it, and the strip names the button", book._picked == 0 and book.lesson._said[1].contains("button") and root.gui_get_focus_owner() == book._raised.buy)
	await _screenshot("lesson_lifted")
	await _press(&"ui_accept")
	await _frames(90)
	_expect("Enter buys it, and he is told it is his for good", book.deck.saga.boons.ranks[CardLesson.VIGOR] == 1 and book.deck.saga.souls == 0 and book.lesson._said[0] == "Yours for good." and not _read(path).owes_cards_lesson())
	await _screenshot("lesson_bought")
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	await _frames(5)
	_expect("Esc leaves as ever", not ScreenFrame.any_open())
	await _choose("Collection")
	await _frames(100)
	book = ScreenFrame.top() as CollectionView
	_expect("and the next time the collection opens as it always has", book._tab == Cards.Kind.UPGRADES and not book.lesson.is_on() and not book.lesson.visible and root.gui_get_focus_owner() == book._done)
	await _close_menu()

	# By mouse, on a save that is owed it, with a card of another tab bought on the way.
	var bag := _read(path)
	bag.souls = 6
	bag.met.append(Saga.CARDS_OWED)
	SaveFile.write(path, bag)
	await _open_title(path)
	await _choose("Collection")
	await _frames(100)
	book = ScreenFrame.top() as CollectionView
	book._marks[Cards.Kind.SUPPORTS].chosen.emit()
	await _frames(120)
	_expect("he may open another ribbon: nothing is locked, and the lit one stays lit", book._tab == Cards.Kind.SUPPORTS and book.lesson.step == CardLesson.Step.FOUND and book.lesson._light.has_area())
	book._marks[Cards.Kind.UPGRADES].chosen.emit()
	await _frames(120)
	await _click(book.card(CardLesson.VIGOR))
	await _frames(40)
	_expect("a click lifts the lit card", book._picked == 0)
	await _click(book._raised.buy)
	await _frames(30)
	_expect("and a click buys it", book.deck.saga.boons.ranks[CardLesson.VIGOR] == 2 and book.lesson.step == CardLesson.Step.BOUGHT)
	await _close_menu()

	# One with nothing to spend is told where souls come from, and one who leaves is not led again.
	bag = _read(path)
	bag.souls = 0
	bag.met.append(Saga.CARDS_OWED)
	SaveFile.write(path, bag)
	await _open_title(path)
	await _choose("Collection")
	await _frames(100)
	book = ScreenFrame.top() as CollectionView
	book._marks[Cards.Kind.UPGRADES].chosen.emit()
	await _frames(120)
	_expect("with no souls he is led to no card, and told who pays them: %s" % [book.lesson._said], book.lesson._said[0].contains("Bosses pay") and not book.lesson._light.has_area())
	await _screenshot("lesson_broke")
	await _press(&"ui_cancel")
	await _frames(5)
	_expect("he can leave, and is not led again", not ScreenFrame.any_open() and not _read(path).owes_cards_lesson())
	await _close_menu()
	RuneLibrary.know([])
	paused = false
	DirAccess.remove_absolute(path)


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
	_expect("in the second round he has as much more health and damage as the round gives: %.0f, %.1f" % [jarl.max_health, jarl.damage], jarl.has_learned() and is_equal_approx(jarl.max_health, roundf(1120.0 * (1.0 + DeadNumbers.round_health / 100.0))) and is_equal_approx(jarl.damage, snappedf(44.0 * (1.0 + DeadNumbers.round_damage / 100.0), 0.1)))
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
	_expect("with their own health: %.0f" % level.guards[0].max_health, level.guards.all(func(one: Draugr) -> bool: return is_equal_approx(one.max_health, roundf(DeadNumbers.champion_health * (1.0 + 2.0 * DeadNumbers.round_health / 100.0)))))
	_expect("they wait", level.is_timed() == (level.timed and StageNumbers.minutes > 0.0) and level.is_guarded() and level.guards.all(func(one: Draugr) -> bool: return not level.awake.has(one)))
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
					came.append([Foes.boss_at(lord.title), roundi(lord.max_health), lord.has_learned()])
					lord._timer = 100.0
			most = maxi(most, level.lords().size())
			if level.lords().size() == StageNumbers.lords_most or level.coming.is_empty() and level._entering < 0.0:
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
			wanted.append([one.x, roundi([1120.0, 1140.0, 1000.0][one.x] * (1.0 + (one.y - 1) * DeadNumbers.round_health / 100.0)), one.y > 1])
		_expect("stage %d: %d bosses, each as in its own phase, three at once at most: %s" % [stage, wanted.size(), came], came == wanted and most == 3)
		_expect("stage %d: then the way on opens" % stage, (level.portal != null or Bare.is_last(stage)) and not level.sealed)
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
	_main.player.casting.skills.clear()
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
	player.casting.skills.clear()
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


## A run: a skill and the fight. Nine stages in a row, nothing to pick up or choose, and a fall or a win starts it over.
func _check_bare() -> void:
	await _open("", &"jotunn")
	var level := _main.level
	var player := _main.player
	var chests := func() -> int: return level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest).size()
	_expect("a run begins in the fight, with the skill he chose", level.depth == 1 and player.casting.skills.size() == 1 and player.casting.skills[0].rune.id == &"jotunn")
	_expect("he strikes as his rune says: every %.2fs for %d" % [player.casting.skills[0].cooldown, roundi(player.casting.skills[0].hit_damage())],
		is_equal_approx(player.casting.skills[0].cooldown, 1.3) and is_equal_approx(player.casting.skills[0].hit_damage(), 59.0) and is_equal_approx(RuneLibrary.find(&"jotunn").damage, 59.0))
	# A number of an enemy is the number: what it says is what he has, and what his blow takes.
	var off: Array = level.enemies.filter(func(one: Draugr) -> bool:
		var has := FoeNumbers.numbers_of(Foes.elites()[one.elite_at].id if one.elite_at >= 0 else one.kind)
		return one.max_health != has.x or one.damage != has.y or absf(one._speed / has.z - 1.0) > 0.16)
	_expect("each has the plain numbers of its kind: %s" % [off], off.is_empty())
	var before_blow := player.health
	player._grace_left = 0.0
	player.take_damage(FoeNumbers.numbers_of(&"draugr").y)
	_expect("a blow takes its number from him", is_equal_approx(before_blow - player.health, 6.0))
	player.health = player.max_health()
	player._grace_left = 0.0
	_expect("it says how long it is", Run.title(1) == "Stage 1 of 9")
	_expect("no bonus and no side weapon", player.inventory.bracer.boons.is_empty() and player.casting.side_skills.is_empty())
	_expect("one chest stands on the map, and the bosses and the dead do", chests.call() == 1 + int(level.has_shrine) and level.boss != null and level.enemies.size() > 10)
	await _check_bare_rooms()
	var foe: Draugr = level.enemies[0]
	foe.max_health = 1000.0
	foe.health = 1000.0
	foe.take_hit({&"ice": 5.0, &"fire": 5.0, &"lightning": 5.0}, Vector2.ZERO)
	_expect("no hit burns, chills or shocks", foe.ailments.burn_stacks() == 0 and not foe.ailments.is_chilled() and foe.ailments.shock == 0.0)
	var places: Array = [level.biome.kind]
	var bosses: Array = [level.boss_kind]
	for stage: int in range(1, StageNumbers.length + 1):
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
		if stage == StageNumbers.length:
			break
		_expect("stage %d: its boss leaves the way on and no choice" % stage, level.portal != null and not _main.hoard_view.visible and not level.picks_wait())
		_expect("stage %d: with levels off he takes no rise" % stage, player.inventory.growth.taken.is_empty())
		player.ground = level.portal.ground + Vector2(200.0, 0.0)
		await process_frame
		await process_frame
		player.ground = level.portal.ground
		for i: int in 200:
			await process_frame
			if level.depth > stage or _main.fall_screen.is_ending():
				break
		# An artifact he found may leave him less than that at most.
		_expect("the next stage follows at once, and he brings his wounds: %.1f health, stage %d" % [player.health, level.depth], level.depth == stage + 1 and player.health == minf(20.0, player.max_health()) and player.health < HunterNumbers.health and not paused)
		places.append(level.biome.kind)
		bosses.append(level.boss_kind)
	places.sort()
	bosses.sort()
	_expect("each place three times, a boss each on the first two stages of two phases, and Hrodvar first where all wait: %s %s" % [places, bosses], places == [0, 0, 0, 1, 1, 1, 2, 2, 2] and bosses == [-1, -1, 0, 0, 0, 0, 0, 1, 1])
	_expect("the last boss wins the run", _main.fall_screen.is_ending())
	await _check_valkyrie()
	await _press(&"use")
	await process_frame
	_expect("a key fights it again from the first stage", level.depth == 1 and not _main.fall_screen.is_ending() and _main._bare_seconds < 1.0)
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
	_expect("and he fights again at once", level.depth == 1 and not player.is_dead() and player.casting.skills[0].rune.id == &"jotunn")
	await _close()


## He begins with a hammer that stops at the first it hits, and a bracer that gives nothing.
func _check_plain_start() -> void:
	await _open()
	var player := _main.player
	var bracer := player.inventory.bracer
	var plain := func() -> bool:
		return bracer.boons.is_empty() and bracer.supports().is_empty()
	_expect("his bracer gives nothing", plain.call() and player.max_health() == HunterNumbers.health and player.crit_chance() == 0.0 and player.casting.skills[0].hit_damage() == Bare.RUNES[&"mjolnir"][0])
	# Three in a row before him, two of them shoulder to shoulder.
	for enemy: Draugr in _main.level.enemies.duplicate():
		enemy.ground = Vector2(-9999, -9999)
	var row: Array[Draugr] = []
	for x: float in [90.0, 100.0, 150.0]:
		var foe := _main.level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(x, 0.0))
		foe.max_health = 5000.0
		foe.health = 5000.0
		foe.set_process(false)
		row.append(foe)
	player.aim = player.ground + Vector2(300, 0)
	player.casting.cast(0)
	await _frames(50)
	_expect("the hammer hits one and stops: %s" % [row.map(func(foe: Draugr) -> float: return 5000.0 - foe.health)], row.filter(func(foe: Draugr) -> bool: return foe.health < 5000.0).size() == 1)
	_main.level.levels = false
	player.inventory.grant_socket()
	_expect("nor when a socket opens", bracer.socket_count == 2 and plain.call())
	await _close()


## In a bare run what he sends from afar flies at one enemy, and nothing shoots through.
func _check_lock_on() -> void:
	var auto := Settings.auto_fire
	for skill: StringName in [&"mjolnir", &"storm", &"jotunn", &"nifl", &"surtr", &"hrim"]:
		await _open("", skill)
		var level := _main.level
		var player := _main.player
		Settings.auto_fire = false
		Build.set_deathless(true)
		level.levels = false
		for enemy: Draugr in level.enemies.duplicate():
			enemy.ground = Vector2(-9999, -9999)
		var home := player.ground
		var foes: Array[Draugr] = []
		var places: Dictionary[Draugr, Vector2] = {}
		for off: Vector2 in [Vector2(80, 0), Vector2(160, 0), Vector2(0, 170)]:
			var foe := level.spawn(Foes.of(&"draugr").scene(), home + off)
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
			_expect("%s lands where he points, and marks no one" % skill, player.casting.locked() == null and player.casting.lock_target(player.casting.skills[0]) == null)
		elif skill == &"hrim":
			player.spear.thrust(0)
			_expect("a thrust goes where he points", is_equal_approx(player.aim.x, past.x))
			lost.call()
			await _frames(40)
			var mark := player.casting.locked()
			player.spear.throw(0)
			await _frames(30)
			_expect("the thrown spear flies at the marked one", mark == foes[1] and lost.call()[1])
		else:
			var mark := player.casting.locked()
			player.casting.cast(0)
			await _frames(40)
			var hit: Array = lost.call()
			var only: Array = [false, true, false] if skill == &"mjolnir" else [true, true, true]
			_expect("%s flies at the one nearest his pointer, past the one before it: %s" % [skill, hit], mark == foes[1] and hit == only)
			_expect("the mark is under it", (player.get_node(^"LockMark") as LockMark).visible)
		if skill == &"mjolnir":
			# The one it flies at runs aside: it follows.
			player.aim = past
			player.casting.cast(0)
			places[foes[1]] = home + Vector2(150, 110)
			await _frames(40)
			_expect("the hammer follows one that moves", lost.call() == [false, true, false])
			# It falls while the hammer is on its way: the next one near is struck.
			player.aim = past
			player.casting.cast(0)
			await _frames(4)
			places[foes[1]] = Vector2(-9999, -9999)
			level.enemies.erase(foes[1])
			await _frames(50)
			_expect("and finds another when its own is gone", lost.call().has(true))
			level.enemies.append(foes[1])
			places[foes[1]] = home + Vector2(160, 0)
			# Three at once: one for each.
			player.casting.skills[0].projectiles = 3
			player.aim = past
			await _frames(2)
			player.casting.cast(0)
			await _frames(60)
			_expect("three hammers strike three enemies", lost.call() == [true, true, true])
			player.casting.skills[0].projectiles = 1
			# And a leap still goes on.
			player.casting.skills[0].chains = 1
			player.aim = past
			player.casting.cast(0)
			await _frames(60)
			_expect("a leap goes on to one more", lost.call().count(true) == 2)
			# Side weapons fly at theirs too, however many stand before it.
			player._refresh()
			player.inventory.growth.taken.assign([Growth.SIDE_BASE + Growth.SIDE.find(&"hrim")])
			player.inventory.changed.emit()
			player.casting.side_cooldowns[0] = 99.0
			await _frames(2)
			player.casting.cast_side(0, foes[2])
			await _frames(40)
			_expect("so does a side weapon", lost.call() == [false, false, true])
			# Nobody there: it flies where he points.
			for foe: Draugr in foes:
				places[foe] = Vector2(-9999, -9999)
			await _frames(2)
			player.aim = past
			player.casting.cast(0)
			_expect("with no one there it flies where he points", player.casting.locked() == null and is_equal_approx(player.aim.x, past.x))
			var shoots := func(mods: Array[StatMod]) -> bool: return mods.any(func(mod: StatMod) -> bool: return mod.stat == &"pierces")
			_expect("nothing that shoots through is found", not RuneLibrary.pool().any(func(rune: Rune) -> bool: return shoots.call(rune.mods) or rune.id == &"lance")
				and not Artifacts.here().any(func(one: Array) -> bool: return shoots.call(Artifacts.gives(one[0]))) and not Bare.SKILLS.any(func(row: Array) -> bool: return row[0] == &"lance")
				and not Growth.new().side_offers().has(Growth.SIDE_BASE + Growth.SIDE.find(&"lance")))
			_expect("what leaps is", RuneLibrary.pool().any(func(rune: Rune) -> bool: return rune.id == &"leap") and Artifacts.can_be_found(&"claw") and Artifacts.can_be_found(&"gleipnir"))
		process_frame.disconnect(pin)
		Build.set_deathless(false)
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
		var foe := _main.level.spawn(Foes.of(&"draugr").scene(), player.ground)
		var mark := func(at: float) -> bool:
			foe.ground = player.ground + Vector2(at + foe.radius, 0)
			return foe.ground.distance_to(player.ground) - foe.radius <= RangeRing.reach_of(player)
		var struck := player.casting.auto_mark(foe, RangeRing.reach_of(player))
		_expect("%s: a ring at %d, only with auto attack on" % [skill[0], roundi(ring.reach)], hidden and ring.visible and struck == foe and is_equal_approx(ring.reach, RangeRing.reach_of(player))
			and mark.call(ring.reach - 2.0) and not mark.call(ring.reach + 2.0))
		if skill[0] == SpearRune.ID:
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
	Build.set_deathless(true)
	var stand := func(offset: Vector2) -> Draugr:
		var foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + offset.rotated(turn))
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
	var spec := player.casting.skills[0]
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
	Build.set_deathless(false)
	await _close()
	# For the others nothing is changed.
	await _open()
	_expect("no spear for one with a hammer", not _main.player.spear.visible)
	_main.player.inventory.growth.taken.assign([Growth.SIDE_BASE + Growth.SIDE.find(&"hrim")])
	_main.player.inventory.changed.emit()
	var thrown: SkillSpec = _main.player.casting.side_skills[0]
	_expect("as a side weapon it is thrown, as before: %.2f each %.2f s" % [thrown.hit_damage(), thrown.cooldown], is_equal_approx(thrown.hit_damage(), 50.0 * Growth.side_power(1)) and is_equal_approx(thrown.cooldown, 1.05))
	await _close()


## Health is hard to come by: wounds go with him from stage to stage, and little closes them.
func _check_scarce_health() -> void:
	await _open()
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
	var chance := StageNumbers.spring_chance
	var shrines := StageNumbers.shrine_chance
	Balance.set_number(&"shrine_chance", 0.0)
	Balance.set_number(&"spring_chance", 100.0)
	_main._start_bare_stage(4)
	var sure := [level.springs.size(), level.map.plan.of_kind(RoomPlan.Kind.SIDE).size()]
	Balance.set_number(&"spring_chance", 0.0)
	_main._start_bare_stage(4)
	_expect("a stage has a room for the spring only when there is one", sure == [1, 2] and level.springs.is_empty() and level.map.plan.of_kind(RoomPlan.Kind.SIDE).size() == 1)
	Balance.set_number(&"spring_chance", chance)
	Balance.set_number(&"shrine_chance", shrines)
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
	_expect("nor a level's gift", not offered.has(Growth.BLOOD) and offered.has(HIDE) and offered.size() >= Growth.RISES.size() - 1)
	player.health = 10.0
	bag.growth.waiting = 1
	_main._rise(HIDE)
	_expect("more max health does not fill itself: %s" % Growth.says(HIDE), player.max_health() == 33.0 and player.health == 10.0 and Growth.says(HIDE) == "+3 max health")
	# The herbs make a spring worth half as much again.
	var plain := Wellspring.gives(player)
	bag.take_artifact(&"herbs")
	_expect("a spring gives three tenths, and with the herbs half as much again: %.2f, %.2f" % [plain, Wellspring.gives(player)], is_equal_approx(plain, 33.0 * 0.3) and is_equal_approx(Wellspring.gives(player), 33.0 * 0.45))
	# Fifty kills, one health, for good.
	bag.take_artifact(&"kettle")
	var kill := func(count: int) -> void:
		for i: int in count:
			var foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(600, 0))
			level.on_enemy_died(foe)
			foe.queue_free()
	level.levels = false
	kill.call(49)
	var before := [player.max_health(), player.health]
	kill.call(1)
	_expect("the fiftieth kill gives 1 max health and heals 1", before == [33.0, 10.0] and player.max_health() == 34.0 and player.health == 11.0)
	# One of the dead that rose mint leaves a soul where he falls. A worn one leaves none.
	var souls_then: int = _main.keep.souls
	var tally_then: int = player.tally.souls
	var worn_foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(600, 0))
	worn_foe.tip_title = "Archers"
	worn_foe.kept = Keeping.MINT
	level.on_enemy_died(worn_foe)
	worn_foe.queue_free()
	var none_for_worn: bool = _main.keep.souls == souls_then
	var mint_foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(600, 0))
	mint_foe.tip_title = "Archers"
	mint_foe.kept = Keeping.MINT
	mint_foe.rare = Keeping.LEGENDARY
	level.on_enemy_died(mint_foe)
	mint_foe.queue_free()
	_expect("a legendary one of the dead leaves a soul, kept at once and counted for the hunt's end; a mint common one leaves none",
		none_for_worn and _main.keep.souls == souls_then + Saga.LEGENDARY_KILL_SOULS and player.tally.souls == tally_then + Saga.LEGENDARY_KILL_SOULS)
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
	_expect("%d rooms: a monument in %d of them, no two the same" % [plan.rooms.size(), kinds.size()], kinds.size() == StageNumbers.monuments and kinds.size() < plan.of_kind(RoomPlan.Kind.FIGHT).size() and not twice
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
	# By what the walls are drawn as, whatever Deep makes of them.
	var touched := 0
	for pair: Array in deep.pairs:
		var shape := Deep.PATCHED if pair[3] else Deep.PAIR
		var box := Rect2(Iso.to_screen(pair[0]) + shape.position * float(pair[1]), shape.size * float(pair[1])).grow(12.0)
		var corners: PackedVector2Array = [box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)]
		for node: Node in level.actors.get_children():
			if node is Wall and (node as Wall).position.distance_to(box.get_center()) < 400.0:
				var foot := (node as Wall).position
				var tall := Vector2(0, -(node as Wall)._height)
				var drawn: PackedVector2Array = [foot + Vector2(-44, 0), foot + Vector2(0, 22), foot + Vector2(44, 0), foot + Vector2(44, 0) + tall, foot + Vector2(0, -22) + tall, foot + Vector2(-44, 0) + tall]
				touched += int(not Geometry2D.intersect_polygons(corners, drawn).is_empty())
	_expect("there is dark all around each of them: %d touch a wall" % touched, touched == 0)
	var patched := deep.pairs.filter(func(pair: Array) -> bool: return pair[3]).size()
	_expect("Odin is among them, and never more than one in ten: %d of %d" % [patched, deep.pairs.size()], patched > 0 and patched <= deep.pairs.size() * 0.1)
	_main.player.ground += Vector2(30, 0)
	await process_frame
	await process_frame
	_expect("all of them watch him, wherever the mouse is", (deep._look.get_shader_parameter(&"hunter") as Vector2).distance_to(_main.player.position) < Deep.CHEST + 5.0)
	_expect("his patch does not blink", Deep.there(3.0) == 1.0 and Deep.there(12.0) == 0.0)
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
	var chance := StageNumbers.shrine_chance
	Balance.set_number(&"shrine_chance", 100.0)
	await _open()
	_main.ceremonies = true
	var level := _main.level
	var player := _main.player
	Settings.auto_fire = false
	level.levels = false
	_expect("no clock runs on a floor of rooms", not level.is_timed() and StageNumbers.minutes == 0.0)
	Balance.set_number(&"minutes", 5.0)
	_expect("but one can be set", level.is_timed() and level.stage_time() == 300.0)
	Balance.set_number(&"minutes", 0.0)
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
	Balance.set_number(&"shrine_chance", chance)
	await _open()
	level = _main.level
	player = _main.player
	Build.set_deathless(true)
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
	Build.set_deathless(false)
	await _close()


## Each stage of a run opens with a scene that names its phase and stage while the game stands still. A key skips it.
func _check_intro() -> void:
	await _open()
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
	await _open()
	var level := _main.level
	var player := _main.player
	Build.set_deathless(true)
	Settings.auto_fire = false
	level.locks = true
	level.levels = Build.level_ups
	var stood := level.enemies.size()
	await _frames(400)
	_expect("nobody comes while he stands at the start: %d" % level.enemies.size(), level.enemies.size() == stood and level.awake.is_empty() and level.shut_room == null)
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
		var other := DungeonMap.new(300 + stage_map)
		for one: RoomPlan.Room in other.plan.rooms:
			if one.kind != RoomPlan.Kind.BOSS:
				other.props.append(DungeonMap.to_ground(one.far_corner() if one.kind != RoomPlan.Kind.SIDE and one.has_corner() else Vector2(one.holds())))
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
	var nearest := INF
	for one: RoomPlan.Room in level.map.plan.of_kind(RoomPlan.Kind.FIGHT):
		for foe: Draugr in level.foes_in(one):
			for entry: Vector2i in level.map.entries_of(one):
				nearest = minf(nearest, foe.ground.distance_to(DungeonMap.to_ground(Vector2(entry))))
	_expect("none of the dead waits near any place where he can step in: %.0f" % nearest, nearest >= Level.ENTRY_FREE)
	player.ground = DungeonMap.to_ground(Vector2(doors[2]))
	await _frames(40)
	_expect("on its threshold it is open, and they sleep", level.shut_room == null and level.awake.is_empty())
	var waiting := level.foes_in(room)
	_expect("from there he sees a blank sheet, and none of the dead", not level._veil.is_open(room) and level._veil.shows(room.heart()) and waiting.all(func(foe: Draugr) -> bool: return not level.sees(foe)))
	var far_off: Array = level.map.plan.rooms.filter(func(one: RoomPlan.Room) -> bool: return not level.known.has(one))
	_expect("and nothing at all of the rooms further off: %d" % far_off.size(), not far_off.is_empty() and far_off.all(func(one: RoomPlan.Room) -> bool: return not level._veil.shows(one.heart())))
	player.aim = waiting[0].ground
	_expect("nothing of his looks for them", level.nearest_enemy(player.ground, 3000.0) == null and level.enemies_within(waiting[0].ground, 500.0).is_empty() and player.casting.locked() == null)
	var whole := waiting[0].health
	waiting[0].take_hit({&"physical": 1e6}, Vector2.ZERO)
	_expect("and nothing strikes them", waiting[0].health == whole and level.awake.is_empty())
	# He knows them all: one he had not met would fight him alone first (_check_safe_first_meeting).
	for foe: Draugr in level.enemies:
		if foe.tip != "":
			player.inventory.saga.meet(foe.tip_title)
	# One step further.
	var step_in := Vector2.ZERO
	for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		if level.map.is_floor(doors[2] + side) and room.has_block((doors[2] + side) / DungeonMap.BLOCK):
			step_in = Vector2(side)
	player.ground = DungeonMap.to_ground(Vector2(doors[2]) + step_in * 0.6)
	await _frames(2)
	_expect("with one step in it shuts, and they can be struck", level.shut_room == room and level._veil.is_open(room) and waiting.all(func(foe: Draugr) -> bool: return not level.is_out_of_reach(foe)))
	_expect("and they give him a breath before they stir", level.awake.is_empty())
	await _frames(70)
	_expect("all of it stands before him, at its full height", waiting.all(func(foe: Draugr) -> bool: return level.sees(foe)) and level._veil._coming.is_empty() and level._veil._going.is_empty()
		and level.actors.get_children().all(func(node: Node) -> bool: return not node is Wall or (node as Wall).scale == Vector2.ONE))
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
	level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(100, 0))
	await _frames(10)
	_expect("it does not shut again", level.shut_room == null)
	_main._start_bare_stage(2)
	_expect("the next stage begins open", level.shut_room == null and level.cleared_rooms.is_empty())
	Settings.auto_fire = true
	Build.set_deathless(false)
	await _close()


## The dev menu: what is turned there holds at once, is kept, and goes back.
func _check_dev() -> void:
	BalanceFile.path = "user://playtest_dev_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(BalanceFile.path)
	await _open()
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
	_expect("nothing is changed at first", not Balance.is_tuned())
	# Everything on the pages is explained, and asking changes nothing.
	var silent: Array = Balance.NUMBERS.filter(func(row: Array) -> bool: return DevWords.number(row).length() < 40 or DevWords.number_now(_main, row[0]) == "")
	silent.append_array(Foes.all.filter(func(foe: Foe) -> bool: return foe.told == "" or DevWords.enemy(_main, foe.id) == "" or DevWords.enemy_short(_main, foe.id) == "").map(func(foe: Foe) -> StringName: return foe.id))
	_expect("every number and every enemy is explained: %s" % [silent], silent.is_empty())
	var asked_before := [player.casting.skills[0].hit_damage(), player.max_health(), player.inventory.artifacts.held.size(), level.depth, level.enemies.size()]
	for one: Array in Artifacts.ALL:
		DevWords.artifact(_main, one[0], false)
		DevWords.with_artifact(_main, one[0])
	for rune: Rune in RuneLibrary.all():
		if not rune.is_skill() and rune.supports(player.inventory.bracer.main_rune()):
			DevWords.rune(_main, rune.id, 1)
	player.inventory.changed.emit()
	_expect("asking changes nothing", asked_before == [player.casting.skills[0].hit_damage(), player.max_health(), player.inventory.artifacts.held.size(), level.depth, level.enemies.size()])
	var common: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.kind == &"draugr" and one.elite_name == "")[0]
	_expect("what it says of an enemy is what that enemy has, and of the boss", DevWords.enemy_short(_main, &"draugr").begins_with("%d health, %d damage" % [common.max_health, common.damage])
		and DevWords.enemy_short(_main, &"jarl").begins_with("%d health, %d damage" % [level.boss.max_health, level.boss.damage]))
	var quick := DevWords.skill_with(_main, &"haste", 1)
	_expect("a rune that makes him faster does so at this pace too", is_equal_approx(quick.cooldown, player.casting.skills[0].cooldown / 1.25) and quick.hit_damage() < player.casting.skills[0].hit_damage())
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
	_expect("pointing at a rune tells about it before it is chosen: %s" % named, menu._place == 1 and menu._list.get_child(0).get_child_count() > 15 and menu._title.text == named and menu._now.text.contains("Without") and Build.supports[0] == &"")
	await _screenshot("dev_runes")
	await _click(tile)
	await process_frame
	await process_frame
	_expect("pressing it takes it", RuneLibrary.find(Build.supports[0]).title == named and player.inventory.bracer.supports().size() == 1 and (places.call()[1].get_node(^"Line/Words").get_child(0) as Label).text == named)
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
	_expect("a number being typed holds when he leaves", is_equal_approx(HunterNumbers.health, 140.0) and menu._tab == DevMenu.Page.ENEMIES)
	menu.turn(&"health", 30.0)
	await _check_dev_parts(menu)
	# Every number of the table can be turned and is what it was turned to.
	var stuck: Array = Balance.NUMBERS.filter(func(row: Array) -> bool:
		var goal: float = row[3] + row[5] * 2.0
		Balance.set_number(row[0], goal)
		var took := is_equal_approx(float(Balance.number(row[0])), goal)
		Balance.set_number(row[0], float(Balance.shipped(row[0])))
		return not took)
	_expect("each number turns: %s" % [stuck], stuck.is_empty() and Balance.changed().is_empty())
	var foe: Draugr = level.enemies.filter(func(one: Draugr) -> bool: return one.kind == &"draugr" and one.elite_name == "")[0]
	var was := [foe.max_health, foe.damage, level.boss.max_health, level.boss.damage, player.casting.skills[0].hit_damage(), player.casting.skills[0].cooldown]
	player.health = player.max_health() * 0.5
	foe.health = foe.max_health * 0.5
	menu.turn_kind(foe.kind, 0, 26.0)
	menu.turn_kind(foe.kind, 1, 11.0)
	menu.turn_kind(level.boss.kind, 0, 2000.0)
	menu.turn(&"health", 300.0)
	_expect("the dead who stand there follow, as hurt as they were, and the boss", foe.max_health == 26.0 and is_equal_approx(foe.health, 13.0) and foe.damage == 11.0 and level.boss.max_health == 2000.0 and level.boss.damage == was[3])
	_expect("so does he: %d of %d" % [player.health, player.max_health()], is_equal_approx(player.max_health(), 300.0) and is_equal_approx(player.health, 150.0) and is_equal_approx(player.casting.skills[0].hit_damage(), was[4]))
	# A new one is as strong as those who were turned.
	seed(4)
	var late := level.spawn(Foes.of(&"draugr").scene(), foe.ground)
	_expect("whoever comes later is as strong", late.max_health == 26.0 and late.damage == 11.0)
	Build.set_support(0, &"splinter")
	Build.set_level(0, 5)
	Build.set_level(1, 3)
	menu._dress()
	_expect("a support rune and levels change his skill", player.casting.skills[0].projectiles == 3 and player.inventory.bracer.supports().size() == 1 and player.inventory.bracer.supports()[0].level == 3 and player.inventory.bracer.main_rune().level == 5)
	for page: int in [DevMenu.Page.PLAYER, DevMenu.Page.STAGES, DevMenu.Page.TOOLS]:
		menu.show_tab(page)
		await _frames(3)
		await _screenshot("dev_%s" % DevMenu.TITLES[page].to_lower())
	Build.set_deathless(true)
	player.take_damage(1000.0)
	_expect("he can be kept from harm", is_equal_approx(player.health, 150.0))
	Build.set_deathless(false)
	var told := Balance.told(_main.bare)
	_expect("it says what was changed", told.contains("support = splinter, level 3") and told.contains("health = 300.0 (was 30.0)") and not told.contains("run_speed"))
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	_expect("P goes back to the fight", not menu.visible and not paused)
	var text := FileAccess.get_file_as_string(BalanceFile.path)
	_expect("the file has every number, rune and enemy, a line each, those not turned as remarks", text.contains("\nhealth=300.0\n") and text.contains("\n;run_speed=235.0\n") and text.contains("supports=[\"splinter\", ") and text.contains("\n;archer={\"health\": 9.0, \"damage\": 9.0, \"speed\": 190.0, \"first_stage\": 2}\n"))
	# As if the game was started again.
	Balance.reset()
	_expect("a reset is the shipped game", not Balance.is_tuned())
	BalanceFile._loaded = false
	BalanceFile.load_once()
	_expect("all of it is kept", is_equal_approx(HunterNumbers.health, 300.0) and FoeNumbers.numbers_of(&"draugr") == Vector3(26.0, 11.0, 185.0) and Build.supports[0] == &"splinter" and Build.levels[0] == 5)
	menu.go_to_stage(3)
	await process_frame
	_expect("it goes to a stage, with the build", level.depth == 3 and not paused and player.casting.skills[0].projectiles == 3)
	player.inventory.saga.meet("Draugr")
	player.inventory.saga.meet(Main.LESSON + "move")
	_main.teaches = false
	_main.teach_again()
	await process_frame
	_expect("the tutorial can be played again: nothing is met, every lesson is left, and he is on stage 1", player.inventory.saga.met.is_empty() and _main.lessons_left() == Main.LESSONS and level.cards and level.depth == 1 and not paused)
	_main.teaches = false
	level.cards = false
	_main.bare = &"jotunn"
	_main._start_bare()
	await process_frame
	_expect("a support that does not fit the skill is left out", player.casting.skills[0].rune.id == &"jotunn" and player.inventory.bracer.supports().is_empty())
	menu.open()
	menu.reset()
	menu.close()
	_expect("reset, he and the dead are as shipped", not Balance.is_tuned() and is_equal_approx(player.max_health(), 30.0) and player.casting.skills[0].rune.id == &"jotunn")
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
	menu.turn_kind(Foes.elites()[elite.elite_at].id, 0, 200.0)
	menu.turn_kind(level.boss.kind, 0, 500.0)
	_expect("one kind is turned and no other: archers, elites, this boss", archer.max_health == 30.0 and archer.damage == 0.0 and is_equal_approx(archer._speed, one_was[2] * 0.5)
		and plain.max_health == one_was[3] and elite.max_health == 200.0 and level.boss.max_health == 500.0 and level.boss._speed == one_was[6])
	menu.turn_kind(&"archer", 1, 9.0)
	_expect("a blow turned to nothing comes back", is_equal_approx(archer.damage, one_was[1]))
	var fresh := level.spawn(Foes.of(&"archer").scene(), archer.ground)
	var fresh_boss := level.spawn(Foes.bosses()[level.boss_kind].scene(), archer.ground)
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
	_expect("one enemy goes back to what it ships as, and no other", archer.max_health == 9.0 and not menu._back.visible and not FoeNumbers.is_turned(&"archer") and level.boss.max_health == 500.0 and (menu._own.find_children("*", "SpinBox", true, false)[0] as SpinBox).value == 9.0)
	menu._own.find_children("*", "SpinBox", true, false)[0].value = 30.0
	_expect("a slider turns it", archer.max_health == 30.0 and menu._back.visible)
	# Every kind has its usual first stage, and one can be let in early or kept out.
	_expect("each kind has its usual first stage, and leapers and spearmen come at once", FoeNumbers.first_stage(&"leaper") == 1 and FoeNumbers.first_stage(&"spearman") == 1
		and [&"archer", &"bloated", &"warlock", &"wolf", &"chanter", &"shield_bearer", &"hexer"].all(func(kind: StringName) -> bool: return FoeNumbers.first_stage(kind) > 1))
	menu.turn_kind(&"hexer", 3, 1.0)
	menu.turn_kind(&"archer", 3, FoeNumbers.NEVER)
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
	var was_held := Build.artifacts.duplicate()
	var middle := its_switch.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = middle
		click.global_position = middle
		root.push_input(click, true)
	await _frames(2)
	_expect("a click on its switch takes it out of the run, and does not hold it", Build.switched_off == ([fourth_id] as Array[StringName]) and its_switch.text == "Off" and Build.artifacts == was_held and menu._does.text.contains("Switched off"))
	await _screenshot("dev_artifacts")
	_expect("a long list scrolls", menu._list.get_v_scroll_bar().max_value > menu._list.size.y * 2.0)
	_expect("all of it is told", Balance.told(_main.bare).contains("artifacts = mask, gungnir") and Balance.told(_main.bare).contains("hexer: first_stage = 1 (was 7)"))
	menu.close()
	Balance.reset()
	BalanceFile._loaded = false
	BalanceFile.load_once()
	_main._start_bare()
	_expect("so is what was switched off", Build.switched_off == ([fourth_id] as Array[StringName]) and Balance.is_tuned())
	_expect("and kept for the next run", player.inventory.artifacts.held.size() == 2 and FoeNumbers.kind_row(&"hexer")[3] == 1 and FoeNumbers.kind_row(&"archer")[0] == 30.0)
	menu.hold(&"gungnir", false)
	_expect("one can be put away", player.inventory.artifacts.held == ([&"mask"] as Array[StringName]))
	menu.open()
	menu.show_tab(0)
	menu.reset()
	menu.close()
	_expect("a reset takes them all", Build.switched_off.is_empty() and not Balance.is_tuned() and player.inventory.artifacts.held.is_empty() and is_equal_approx(player.max_health(), 30.0))
	# Rises, as in a hunt: a level gained offers a choice, and what he takes is his.
	_expect("levels are on as it ships", Build.level_ups and level.levels)
	_main._start_bare()
	_main.ceremonies = true
	level.shard_luck = 100.0
	var growth := player.inventory.growth
	for kills: int in Growth.need(1):
		var foe_near := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(260, 0))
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
	Balance.reset()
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
	var now := FileAccess.get_file_as_string(BalanceFile.path)
	_expect("what nobody turned is only a remark there, so it follows the game", now.contains("\n;health=30.0\n") and now.contains("\n;draugr={\"health\": 13.0") and now.contains("\n;mjolnir={") and not now.contains("\nhealth="))
	_expect("a change is in the file at once, and the skill", now.contains("\nrun_speed=300.0\n") and now.contains("skill=\"storm\""))
	menu.close()
	_expect("and back when it closes", _main.hud.visible)
	_write(BalanceFile.path, now.replace("run_speed=300.0", "run_speed=320").replace(";wolf={\"health\": 9.0", "wolf={\"health\": 22"))
	menu.open()
	menu.close()
	_expect("looking alone does not write over it", FileAccess.get_file_as_string(BalanceFile.path).contains("run_speed=320"))
	BalanceFile.load_now()
	_expect("a file changed elsewhere holds", is_equal_approx(HunterNumbers.run_speed, 320.0) and FoeNumbers.kind_row(&"wolf")[0] == 22.0 and Build.skill == &"storm")
	# A merge left unfinished is not written over.
	var torn := "<<<<<<< HEAD\n[numbers]\nhealth=200.0\n=======\nhealth=300.0\n>>>>>>> other\n"
	_write(BalanceFile.path, torn)
	BalanceFile.load_now()
	Balance.set_number(&"health", 500.0)
	_expect("a file that cannot be read is left alone", BalanceFile.unreadable and not BalanceFile.save() and FileAccess.get_file_as_string(BalanceFile.path) == torn)
	# What was turned before the file was in the repo comes along, once.
	DirAccess.remove_absolute(BalanceFile.path)
	BalanceFile.old_path = BalanceFile.path + ".before"
	_write(BalanceFile.old_path, "[numbers]\n\nhealth=250.0\n\n[build]\n\nsupports=Array[StringName]([&\"splinter\", &\"\", &\"\", &\"\"])\nlevels=Array[int]([3, 1, 1, 1, 1])\nlevel_ups=false\nartifacts=Array[StringName]([&\"pelt\"])\nkinds=Dictionary[StringName, Array]({\n&\"archer\": [3.0, 1.0, 1.0, 2]\n})\n")
	BalanceFile.load_now()
	_expect("the old file is taken over, its times made plain numbers", is_equal_approx(HunterNumbers.health, 250.0) and Build.supports[0] == &"splinter" and Build.levels[0] == 3 and Build.artifacts == ([&"pelt"] as Array[StringName]) and FoeNumbers.kind_row(&"archer")[0] == 27.0 and Tuning.count() == 0
		and FileAccess.get_file_as_string(BalanceFile.path).contains("health=250.0") and not FileAccess.file_exists(BalanceFile.old_path))
	DirAccess.remove_absolute(BalanceFile.old_path + ".old")
	BalanceFile.old_path = ""
	# So is one from when the repo had them as times something: harder, slower and with one enemy and one rune turned.
	_write(BalanceFile.path, "[numbers]\nharm=1.0\nfoe_health=1.3\nboss_health=0.5\nwait=1.05\nthrough=1\ncrowd=1.5\n\n[enemies]\nwolf=[2.0, 0.5, 1.0, 1]\nelite=[0.5, 1.0, 1.0, 0]\n\n[runes]\nmjolnir={\"damage\": 44.0, \"cooldown\": 0.45}\n")
	BalanceFile.load_now()
	_expect("an older file of the repo is made plain", FoeNumbers.numbers_of(&"draugr") == Vector3(26.0, 12.0, 185.0) and FoeNumbers.numbers_of(&"wolf") == Vector3(36.0, 10.0, 315.0) and FoeNumbers.kind_row(&"wolf")[3] == 1 and FoeNumbers.numbers_of(&"swift").x == 61.0
		and StageNumbers.patches == 6 and FoeNumbers.numbers_of(&"jarl") == Vector3(1120.0, 88.0, 125.0) and GroundNumbers.spikes == 8.0 and is_equal_approx(RuneLibrary.find(&"mjolnir").cooldown, 1.5) and absf(RuneLibrary.find(&"mjolnir").damage - 146.67) < 0.01 and RuneLibrary.find(&"mjolnir").pierces == 0)
	_write(BalanceFile.path, "[numbers]\nmud=0.5\nspring_heal=0.3\nspring_might=2.0\nspring_time=20.0\n")
	BalanceFile.load_now()
	_expect("so are the mud and the spring", StageNumbers.patches == 3 and StageNumbers.plates == 2 and StageNumbers.spring_share == 30.0)
	# One number of an enemy and of a rune turned: the others of the two are not held on to.
	Balance.reset()
	FoeNumbers.set_kind(&"wolf", 0, 22.0)
	Tuning.turn(Tuning.Of.RUNE, &"mjolnir", Tuning.rows(Tuning.Of.RUNE, &"mjolnir")[0], 60.0)
	BalanceFile.save()
	var few := FileAccess.get_file_as_string(BalanceFile.path)
	BalanceFile.load_now()
	_expect("only what was turned is kept, and it is read back", few.contains("\nwolf={\"health\": 22.0}\n") and few.contains("\nmjolnir={\"damage\": 60.0}\n") and FoeNumbers.numbers_of(&"wolf") == Vector3(22.0, 10.0, 315.0) and is_equal_approx(RuneLibrary.find(&"mjolnir").damage, 60.0) and Balance.changed().is_empty())
	# A game without the file plays as it ships.
	DirAccess.remove_absolute(BalanceFile.path)
	BalanceFile.load_now()
	_expect("without a file the game is as it ships", not BalanceFile.unreadable and not Balance.is_tuned())
	Balance.reset()
	Build.set_skill(&"mjolnir")
	await _close()
	DirAccess.remove_absolute(BalanceFile.path)
	BalanceFile.path = ""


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
	var was: SkillSpec = player.casting.skills[0]
	var plain := [was.hit_damage(), was.projectiles, was.chains, was.radius]
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"damage", 98.0)
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"projectiles", 3.0)
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"chains", 2.0)
	turn.call(Tuning.Of.RUNE, &"mjolnir", &"radius", 32.0)
	var now: SkillSpec = player.casting.skills[0]
	_expect("his main rune follows at once", is_equal_approx(now.hit_damage(), plain[0] * 2.0) and now.projectiles == plain[1] + 2 and now.chains == plain[2] + 2 and is_equal_approx(now.radius, plain[3] * 2.0))
	menu.choose_rune(1, &"splinter")
	turn.call(Tuning.Of.RUNE, &"splinter", &"projectiles", 5.0)
	turn.call(Tuning.Of.RUNE, &"splinter", &"damage", -0.25)
	_expect("so does a support, and its words: %s" % RuneLibrary.find(&"splinter").description, player.casting.skills[0].projectiles == 8 and is_equal_approx(player.casting.skills[0].hit_damage(), plain[0] * 2.0 * 0.75) and RuneLibrary.find(&"splinter").description == "Throws 5 more. 25% less damage.")
	menu.hold(&"mask", true)
	turn.call(Tuning.Of.ARTIFACT, &"mask", &"max_health", 70.0)
	_expect("so does an artifact: %s" % Artifacts.says(&"mask"), is_equal_approx(player.max_health(), HunterNumbers.health + 70.0) and Artifacts.says(&"mask").contains("+70 max health"))
	bag.growth.taken.assign([1, 1 + Growth.TIER_STEP * 3])
	turn.call(Tuning.Of.UPGRADE, &"hide", &"max_health", 10.0)
	turn.call(Tuning.Of.UPGRADE, &"rarity", &"times_3", 5.0)
	_expect("so does what he took at a level, and how much a legendary one is", is_equal_approx(player.max_health(), HunterNumbers.health + 70.0 + 10.0 + 50.0) and bag.growth.words(1 + Growth.TIER_STEP * 3) == "+50 max health")
	turn.call(Tuning.Of.UPGRADE, &"levels", &"first", 5.0)
	turn.call(Tuning.Of.UPGRADE, &"levels", &"step", 1.0)
	turn.call(Tuning.Of.UPGRADE, &"side", &"share", 1.0)
	turn.call(Tuning.Of.UPGRADE, &"shards", &"pays", 4.0)
	bag.growth.taken.assign([Growth.SIDE_BASE + 1])
	menu._dress()
	_expect("and levels, experience and side weapons", Growth.need(3) == 7 and Growth.pays(Growth.KILL) == 4 and Growth.pays(Growth.BOSS) == 10 and is_equal_approx(bag.side_specs()[0].hit_damage(), 59.0))
	turn.call(Tuning.Of.RUNE, &"claim", &"cull", 0.5)
	var held_back: float = player.casting.skills[0].hit_damage()
	turn.call(Tuning.Of.RUNE, &"splinter", &"damage", 8.0)
	var stopped: float = player.casting.skills[0].hit_damage()
	menu.turn(&"support_gain", 20.0)
	_expect("the most that supports add can be lifted", stopped > held_back and is_equal_approx(player.casting.skills[0].hit_damage(), plain[0] * 2.0 * 9.0) and is_equal_approx(stopped, plain[0] * 2.0 * 1.6))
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
	var told := Balance.told(_main.bare)
	_expect("it is told as the menu shows it", told.contains("rune splinter: projectiles = 5 (was 2)") and told.contains("artifact mask: max_health = 70 (was -15)") and told.contains("upgrade side: share = 100% (was 25%)"))
	_expect("it is written", BalanceFile.save())
	var turned := Tuning.changes()
	Balance.reset()
	_expect("a reset takes all of it back", Tuning.count() == 0 and is_equal_approx(RuneLibrary.find(&"claim").mods[0].value, 0.08))
	BalanceFile.load_now()
	_expect("and read again it is the same", Tuning.changes() == turned and turned.size() == 10)
	# A file from before it had these.
	var file := FileAccess.get_file_as_string(BalanceFile.path)
	_write(BalanceFile.path, file.left(file.find("[runes]")))
	BalanceFile.load_now()
	_expect("an older file still holds", Tuning.count() == 0 and is_equal_approx(HunterNumbers.support_gain, 20.0))
	Balance.reset()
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
	while level.depth == depth and not _main.player.is_dead() and not _main.fall_screen.is_ending() and time < MAP_SECONDS:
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
		await _capture_moments(time)
	if time >= MAP_SECONDS:
		print("stuck at %s, goal %s, enemy in sight: %s" % [DungeonMap.to_grid(_main.player.ground), _field_goal,
			level.nearest_enemy(_main.player.ground, 420.0)])
		# What he was walking to and how far it still was, so a stuck run can be told from a slow one.
		var stuck_goal := "the boss's place"
		var stuck_gap := level.map.boss_at().distance_to(_main.player.ground)
		for stuck_node: Node in level.actors.get_children():
			var stuck_at := Vector2.INF
			var stuck_name := ""
			if stuck_node is Chest and not (stuck_node as Chest).opened and level.boss != null:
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
			stalled_foe._state, stalled_foe.ward_left, stalled_foe.elite_trait, _main.player.casting.skills[0].rune.id if not _main.player.casting.skills.is_empty() else &"none"])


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
		if node is ExpShard:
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
	# The portal only takes players who walk into it: he steps off it first, whichever way is open.
	if level.portal != null and best == INF and not level.portal._armed and player.ground.distance_to(goal) < Portal.REACH:
		for turn: int in 8:
			var off := Vector2.from_angle(TAU * turn / 8.0)
			var there := goal + off * (Portal.REACH + 12.0)
			if level.map.has_line(player.ground, there) and level.map.constrain(there, 16.0).distance_to(there) < 1.0:
				move = player.ground.direction_to(there)
				break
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
			var melee := not player.casting.skills.is_empty() and player.casting.skills[0].rune.shape in [Rune.Shape.SLAM, Rune.Shape.NOVA]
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
	for spec: SkillSpec in _main.player.casting.skills:
		sum += spec.power()
	return roundi(sum)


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
	_main.start_map(2, 11)
	var level := _main.level
	var player := _main.player
	var near := player.ground + Vector2(60, 0)
	var frozen := func() -> bool: return Engine.time_scale < 1.0
	player.take_damage(player.max_health() * 0.3)
	_expect("a plain hit never freezes time", not frozen.call())
	level.spawn(Foes.of(&"draugr").scene(), near).take_hit({&"physical": 1e6}, Vector2.RIGHT)
	_expect("one plain kill never freezes time", not frozen.call())
	player.place(player.ground)
	player._grace_left = 0.0
	player.take_damage(1.0, true)
	_expect("a heavy hit freezes time", frozen.call())
	level.hit_stop.cancel()
	var elite := level.spawn(Foes.of(&"draugr").scene(), near)
	elite.make_elite(0)
	elite.take_hit({&"physical": 1e6}, Vector2.RIGHT)
	_expect("an elite kill freezes time", frozen.call())
	level.hit_stop.cancel()
	await process_frame
	for i: int in Level.MASS_KILL:
		level.spawn(Foes.of(&"draugr").scene(), near).take_hit({&"physical": 1e6}, Vector2.RIGHT)
	_expect("many kills at once freeze time", frozen.call())
	level.hit_stop.cancel()
	_expect("a boss is never slain outright, however weak", not level.boss.cull(1.0, Vector2.RIGHT) and level.boss.health > 0.0)
	level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	_expect("the boss dies in slow motion", frozen.call() and level.hit_stop._slow_left > 0.5)
	var tally := _main.hud._clear
	_expect("and the map is counted up: %s" % [tally.rows()], tally.is_shown() and tally.rows()[0] == ["Kills", level.kills] and tally.rows()[-1][0] == "Time")
	var stragglers := level.left()
	_expect("with the boss down, %d are still on the map and it is not swept" % stragglers, stragglers == level.enemies.size() and not level.is_swept and not tally.is_swept())
	for straggler: Draugr in level.enemies.duplicate():
		level.enemies.erase(straggler)
		level.awake.erase(straggler)
		straggler.queue_free()
	level.ambushes.clear()
	# By hand, because waiting here would let the portal take him home.
	level._process(0.01)
	_expect("an empty map is not swept at once, for twins may still rise", not level.is_swept)
	level._process(Level.SWEEP_WAIT)
	_expect("once nothing is left the map is swept", level.is_swept and tally.is_swept())
	level._process(1.0)
	_expect("and it is swept only once", level.is_swept)
	_main.start_map(2, 11)
	_expect("a new map runs at full speed", not frozen.call())
	player._grace_left = 0.0
	_kill(player)
	_expect("the player dies in slow motion", player.is_dead() and frozen.call())
	_main.hunt_again()
	_expect("a restart runs at full speed", not frozen.call())
	await _close()


## A hit must rock the body away from the blow, and it must recover fully.
func _check_hit_reactions() -> void:
	await _open()
	_arena(5)
	var level := _main.level
	for elite: int in [-1, 1]:
		# On the left it faces right, on the right it faces left.
		var side := 1.0 if elite < 0 else -1.0
		var enemy := level.spawn(Foes.of(&"draugr").scene(), _main.player.ground + Vector2(200 * side, 0))
		var asleep := enemy._body.scale.y
		if elite >= 0:
			enemy.make_elite(elite)
			asleep *= float(Foes.elites()[elite].size)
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
		_main.player.casting.cast(0)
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
	_arena()
	var level := _main.level
	var player := _main.player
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
	_expect("oath heals for each hit", is_equal_approx(player.health, 13.0))
	await _hits_on_row([&"mjolnir", &"fang", &"recall", &"oath"], way, 130.0)
	_expect("but only so much for each use", is_equal_approx(player.health, 10.0 + SkillUse.MAX_HEALING))
	var slam := await _hits_on_row([&"jotunn"], way, 60.0)
	var echo := await _hits_on_row([&"jotunn", &"echo"], way, 60.0)
	_expect("echo hits the ground again", slam[0] > 0.0 and is_equal_approx(echo[0], slam[0] * 0.9 * 1.25))
	# Another skill must not refill what one use can heal.
	await _hits_on_row([&"jotunn", &"echo", &"oath"], way, 1.0, true)
	_expect("each use has its own limit", is_equal_approx(player.health, 10.0 + SkillUse.MAX_HEALING))
	# Leaving the map before the second hit. The same floor again, so it would land on the target.
	player.casting.cast(0)
	_arena()
	var target := level.spawn(Foes.of(&"draugr").scene(), player.ground)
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
		and not SkillUse.of(SkillSpec.new()).finish(level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(40, 0)), Vector2.RIGHT))
	await _close()


## Uses the first rune once on three still targets, and with `twice` a plain skill after it. Returns the health each lost.
func _hits_on_row(runes: Array[StringName], way: Vector2, gap: float, twice := false) -> Array[float]:
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	bag.bracer.socket_count = 4
	bag.bracer.sockets.fill(null)
	for i: int in runes.size():
		bag.bracer.sockets[i] = RuneLibrary.find(runes[i])
	bag.changed.emit()
	var row: Array[Draugr] = []
	for i: int in 3:
		var target := level.spawn(Foes.of(&"draugr").scene(), player.ground + way * gap * (i + 1))
		target.max_health = 100000.0
		target.health = target.max_health
		# They stand still and do no harm.
		target._speed = 0.0
		target.knockback_taken = 0.0
		target.damage = 0.0
		row.append(target)
	player.health = 10.0
	player.aim = player.ground + way * gap
	player.casting.cast(0)
	if twice:
		# A plain skill used before the second hit lands.
		await process_frame
		player.casting.skills.append(SkillSpec.build(RuneLibrary.find(&"nifl"), [], []))
		player.casting.cooldowns.append(0.0)
		player.casting.cast(player.casting.skills.size() - 1)
	for i: int in 150:
		await process_frame
	var hits: Array[float] = []
	for target: Draugr in row:
		hits.append(target.max_health - target.health)
		level.enemies.erase(target)
		level.awake.erase(target)
		target.queue_free()
	return hits


## The health an artifact gives.
func _health_of(id: StringName) -> float:
	var one := Artifacts.new()
	one.held.append(id)
	return StatMod.total(0.0, &"max_health", one.mods(), [])


## A chest rattles first, then gives one prize. No ceremony here, so he is handed the best of its three.
func _check_loot_reveal() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var held := player.inventory.artifacts.held
	level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest).map(func(node: Node) -> void: node.free())
	var offered: Array[Choice] = []
	level.offered.connect(func(choice: Choice) -> void: offered.append(choice))
	var chest := Chest.create(level, player.ground)
	level.add_effect(chest)
	for i: int in 5:
		await process_frame
	_expect("a touched chest rattles first", chest.opened and offered.is_empty())
	for i: int in 24:
		await process_frame
	_expect("then it offers three, and one of them is his: %s" % [held], offered.size() == 1 and offered[0].prizes.size() == 3 and offered[0].is_made and held == ([offered[0].prize.artifact] as Array[StringName]))
	await _close()


## Hits and low health redden the edges, the heart beats, and both end with the danger.
func _check_danger() -> void:
	await _open()
	_arena()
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
	storm_arm.socket_count = 2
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
	thunderer.casting._strike_bolt(SkillUse.of(thunderer.casting.skills[0]))
	var bolt_wounds: Array = wounds.call()
	_expect("a bolt strikes four enemies, each softer than the last: %s" % [bolt_wounds], bolt_wounds.size() == 4 and bolt_wounds[3] > bolt_wounds[2] and bolt_wounds[2] > bolt_wounds[1] and bolt_wounds[1] > bolt_wounds[0])
	_expect("and is seen", _main.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is Bolt))
	for foe: Draugr in _main.level.enemies:
		foe.health = 9000.0
	storm_arm.sockets[1] = RuneLibrary.find(&"leap")
	thunderer._refresh()
	thunderer.casting._strike_bolt(SkillUse.of(thunderer.casting.skills[0]))
	_expect("leap sends it to two more", (wounds.call() as Array).size() == 6)
	# Wherever none of them stands near the end of the bolt's reach.
	for i: int in 16:
		thunderer.aim = thunderer.ground + Vector2.from_angle(TAU * i / 16.0) * Casting.BOLT_RANGE
		if _main.level.nearest_enemy(thunderer.aim, Casting.BOLT_AIM) == null:
			break
	var unhurt: Array = wounds.call()
	thunderer.casting._strike_bolt(SkillUse.of(thunderer.casting.skills[0]))
	_expect("aimed at nothing, it strikes nobody", wounds.call() == unhurt)
	await _close()


## A chest is opened with a ceremony that stops the fight and shows what it held.
func _check_hoard() -> void:
	await _open()
	_main.ceremonies = true
	_main.start_map(3, 5)
	await process_frame
	var hoard_level := _main.level
	var hoard_chest: Chest = hoard_level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest and not (node as Chest).wants_blood)[0]
	for hoard_foe: Draugr in hoard_level.enemies.duplicate():
		hoard_foe.set_process(false)
	_main.player.ground = hoard_chest.ground + Vector2(20.0, 10.0)
	var hoard_frames := 0
	while not _main.hoard_view.visible and hoard_frames < 120:
		await process_frame
		hoard_frames += 1
	var hoard_view := _main.hoard_view
	_expect("touched, it rattles, then the fight stands still and its ceremony opens: after %d frames" % hoard_frames, hoard_view.visible and paused and hoard_frames > 20)
	_expect("a chest's pick keeps the chest and shows his bracer and his numbers too", not hoard_view.is_boss() and hoard_view.choice.bag == _main.player.inventory
		and not HoardView.bracer_lines(hoard_view.choice.bag.bracer).is_empty() and HoardView.stat_lines(_main.player.inventory, _main.player.health).size() == 7)
	var numbers_now := HoardView.stat_lines(_main.player.inventory, _main.player.health)
	var with_hide := HoardView.stat_lines(_main.player.inventory.tried(Loot.of_artifact(&"hide")), _main.player.health)
	var with_haste := HoardView.stat_lines(_main.player.inventory.tried(Loot.of_rune(RuneLibrary.find(&"haste"))), _main.player.health)
	_expect("his numbers show what the prize under the cursor would make of them, and trying it on leaves him as he was: health %s to %s, attack power %s to %s with a support" % [numbers_now[0][1], with_hide[0][1], numbers_now[1][1], with_haste[1][1]],
		with_hide[0][1] == "%d / %d" % [ceili(_main.player.health), roundi(_main.player.max_health()) + roundi(_health_of(&"hide"))] and with_hide[6][1] == "%d" % (_main.player.inventory.artifacts.held.size() + 1)
		and with_haste[1][1] != numbers_now[1][1] and HoardView.stat_lines(_main.player.inventory, _main.player.health) == numbers_now
		and not _main.player.inventory.artifacts.has(&"hide") and _main.player.inventory.find_rune(&"haste") == null)
	_expect("and each changed number is marked up or down: by the most health he can have, by the figure before a percent sign",
		HoardView.way(numbers_now[0][1], with_hide[0][1]) == 1 and HoardView.way("100 / 180", "100 / 160") == -1 and HoardView.way("5%", "20%") == 1
		and HoardView.way("212", "212") == 0 and HoardView.way("3", "2") == -1)
	_expect("a chest offers three prizes, all artifacts, and gives nothing yet: %d prizes" % hoard_view._prizes.size(),
		not hoard_view.choice.is_made and _main.player.inventory.artifacts.held.is_empty() and hoard_view._prizes.size() == 3
			and hoard_view._prizes.all(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.ARTIFACT))
	var hoard_worths: Array = hoard_view._prizes.map(func(prize: Loot) -> int: return Choice.worth(prize))
	var hoard_sorted := hoard_worths.duplicate()
	hoard_sorted.sort()
	_expect("the cards are set the least first, the best last", hoard_worths == hoard_sorted)
	for hoard_wait: int in 90:
		await process_frame
	var hoard_faces: Array = hoard_view._cards.map(func(card: DealtCard) -> bool: return card.is_shown())
	_expect("the cards lie face down and are turned over one at a time, the third not before it has caught light: %d of %d after a second and a half, face up %s" % [hoard_view.landed(), hoard_view._prizes.size(), hoard_faces],
		hoard_view.landed() == 1 and not hoard_view._lit and not hoard_view.is_choosing() and hoard_faces == [true, false, false] and Sound.play_counts.get(&"card_flip", 0) >= 1)
	var hoard_press := func(action: StringName) -> void:
		for hoard_down: bool in [true, false]:
			var hoard_key := InputEventAction.new()
			hoard_key.action = action
			hoard_key.pressed = hoard_down
			Input.parse_input_event(hoard_key)
			await process_frame
			await process_frame
	await hoard_press.call(&"skill_1")
	_expect("a key turns them all over at once, and he is to take one: the best is marked", hoard_view.is_choosing() and hoard_view.landed() == 3 and hoard_view._lit and hoard_view._cursor == 2
		and hoard_view._cards.all(func(card: DealtCard) -> bool: return card.is_settled()))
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
	_expect("a rune's card is from a game of spells and an artifact's is an old woodcut card", range(3).all(func(i: int) -> bool:
		return hoard_view._cards[i].suit == (DealtCard.Suit.RUNE if hoard_view._prizes[i].kind == Loot.Kind.RUNE else DealtCard.Suit.ARTIFACT)))
	var hoard_taken: Loot = hoard_view._prizes[0]
	# The ring of the chest's opening stands still while the choice holds the fight, so count from there.
	var hoard_rings := func() -> int: return _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Burst and (node as Burst).position.distance_to(Iso.to_screen(hoard_view.choice.at)) < 2.0).size()
	var hoard_rings_before: int = hoard_rings.call()
	await hoard_press.call(&"ui_accept")
	_expect("taking one closes it, the fight goes on, and that prize alone is his: %s" % hoard_taken.title(),
		not hoard_view.visible and not paused and _main.player.inventory.artifacts.held == ([hoard_taken.artifact] as Array[StringName]))
	_expect("and the chest gives it up in two rings of light", hoard_rings.call() == hoard_rings_before + 2)
	_main.ceremonies = false
	_main.start_map(3, 5)
	await process_frame
	var plain_prizes: Array[Loot] = []
	_main.level.offered.connect(func(choice: Choice) -> void: plain_prizes.assign(choice.prizes), CONNECT_ONE_SHOT)
	_main.level.open_hoard(_main.level.map.boss_at())
	await process_frame
	_expect("without the ceremony he is handed one of the three, and nothing stops",
		not _main.hoard_view.visible and not paused and plain_prizes.size() == 3 and plain_prizes.any(func(one: Loot) -> bool: return _main.player.inventory.artifacts.has(one.artifact)))
	var all_chests: Array = _main.level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest)
	var counted_before := [_main.level.chests_here, _main.level.chests_opened]
	var small_chest: Chest = all_chests.filter(func(chest: Chest) -> bool: return not chest.wants_blood)[0]
	_main.player._grace_left = 100000.0
	_main.player.ground = small_chest.ground
	for frame: int in 4:
		await process_frame
	_expect("the top left says how many chests stand on the map and how many he has opened: %d, then %d of them; '%s'" % [counted_before[0], _main.level.chests_opened, Hud.top_line("Stage 3", 7, _main.level.chests_opened, _main.level.chests_here)],
		counted_before == [all_chests.size(), 0] and all_chests.size() >= 1 and small_chest.opened and _main.level.chests_opened == 1
		and Hud.top_line("Stage 3", 7, 1, 5) == "Stage 3    Kills 7    Chests 1 / 5" and Hud.top_line("Stage 3", 7, 0, 0) == "Stage 3    Kills 7")
	_main.ceremonies = false
	await _close()


## Two bonuses that change how a fight goes: the slain burst, and the dodge leaves fire.
func _check_rot_and_trail() -> void:
	await _open()
	_main.start_map(2, 7)
	await process_frame
	var rot_level := _main.level
	var rot_player := _main.player
	var worn := Given.new()
	worn.given = [StatMod.make(&"explode", StatMod.Kind.FLAT, 0.12), StatMod.make(&"fire_trail", StatMod.Kind.FLAT, 0.5)]
	rot_player.inventory.artifacts = worn
	rot_player.inventory.changed.emit()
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
	_expect("one slain beside another bursts on him for 12%% of its health: %.1f of %.1f" % [1000.0 - rot_near.health, rot_worth], absf(1000.0 - rot_near.health - rot_worth) < 0.01)
	_expect("his dodge would burn for half of his hardest hit: %.1f" % rot_player.fire_damage(), is_equal_approx(rot_player.fire_damage(), rot_player.casting.skills[0].hit_damage() * 0.5) and rot_player.fire_damage() > 0.0)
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
	await _close()


## However hard a blow, it leaves a hale man standing, and the next can still kill him.
func _check_hardest_blow() -> void:
	await _open()
	_arena(2)
	var struck := _main.player
	struck.health = struck.max_health()
	struck._grace_left = 0.0
	struck.take_damage(100000.0, true, "a test")
	_expect("one blow takes at most half his health: %d of %d left" % [roundi(struck.health), roundi(struck.max_health())], is_equal_approx(struck.health, struck.max_health() * (1.0 - Player.HARDEST_BLOW)))
	struck._grace_left = 0.0
	struck.take_damage(1.0, false, "a test")
	_expect("a small blow is not changed", is_equal_approx(struck.health, struck.max_health() * 0.5 - struck.damage_taken()))
	struck.health = struck.max_health()
	await _close()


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
	rune_arm.socket_count = 2
	rune_arm.sockets[0] = RuneLibrary.find(&"jotunn")
	rune_arm.sockets[1] = RuneLibrary.find(&"maw")
	caster._refresh()
	var pulled: Draugr = _main.level.enemies.filter(func(enemy: Draugr) -> bool: return not enemy is Boss and enemy.knockback_taken >= 1.0)[0]
	# Only the pull moves it, not its own feet.
	pulled._speed = 0.0
	pulled.max_health = 9000.0
	pulled.health = 9000.0
	var sink_middle := _main.level.map.constrain(pulled.ground + Vector2(70, 0), 14.0)
	var sink_before := pulled.ground.distance_to(sink_middle)
	caster.casting._hit_area(SkillUse.of(caster.casting.skills[0]), sink_middle, 150.0)
	for i: int in 12:
		await process_frame
	_expect("a pulling slam drags an enemy to its middle: %d to %d" % [sink_before, pulled.ground.distance_to(sink_middle)], sink_before > 30.0 and pulled.ground.distance_to(sink_middle) < sink_before * 0.6)
	rune_arm.sockets[1] = RuneLibrary.find(&"pyre")
	caster._refresh()
	var unburnt := pulled.health
	caster.casting._burn_ground(caster.casting.skills[0], pulled.ground)
	for i: int in 50:
		await process_frame
	_expect("a burning slam leaves fire that hurts whoever stays: %d" % roundi(unburnt - pulled.health), pulled.health < unburnt)
	rune_arm.sockets[1] = RuneLibrary.find(&"eye")
	caster._refresh()
	_expect("the eye adds its chance to the skill, and a sure hit is critical", is_equal_approx(caster.casting.skills[0].crit_chance, 0.1) and caster.casting.rolls_crit(1.0) and not caster.casting.rolls_crit(0.0))
	await _close()


## Hel herself. No stage has her yet, so she is stood in the first boss's place.
func _check_hel() -> void:
	await _open()
	_arena()
	var level := _main.level
	var player := _main.player
	var at := level.map.boss_at()
	var queen := level.spawn(Level.HEL, at) as Hel
	level.boss = queen
	_expect("she calls the dead three times", queen != null and queen._summons_left == 3 and queen.is_end and queen.title == Hel.TITLE)
	player._grace_left = 0.0
	player.place(level.map.constrain(queen.ground + Vector2(-380, 0), 14.0))
	level.wake(queen)
	queen._begin_attack(Seer.Attack.SPEARS)
	await process_frame
	var lanes := level.actors.get_children().filter(func(node: Node) -> bool: return node is Lane).size()
	_expect("her spears come in a full ring", lanes == Hel.RING and queen._spear_ends.size() == Hel.RING)
	queen._state = Draugr.State.CHASE
	queen._timer = 99.0
	player.place(level.map.constrain(queen.ground + Vector2(-90, 0), 14.0))
	player.health = player.max_health()
	player._grace_left = 0.0
	queen._think(0.016)
	_expect("coming close makes her gather a blast", queen._blast_left > 0.0 and level.actors.get_children().any(func(node: Node) -> bool: return node is Telegraph))
	queen._think(Hel.BLAST_TIME)
	_expect("which hurts whoever stayed", player.health < player.max_health() and queen._blast_wait > 0.0 and queen._state == Draugr.State.RECOVER)
	player.health = player.max_health()
	queen.health = queen.max_health * 0.3
	for i: int in 4:
		await process_frame
	_expect("nearly down, she rages", queen.is_raging)
	await _close()


## A boss of a later round has learned one more attack, is stronger, and calls the dead as he always did.
func _check_end_bosses() -> void:
	await _open()
	_main.start_map(1, 5)
	var young := _main.level.boss
	_expect("the boss of the first round has not learned yet", not young.has_learned() and young._summons_left == 2)
	_main.start_map(Bare.ROUND + 1, 5, Bare.realm_of(Bare.ROUND + 1))
	var learned := _main.level.boss
	_expect("in the second he has learned, is stronger, and still calls twice",
		learned.has_learned() and learned.max_health > FoeNumbers.numbers_of(Foes.bosses()[_main.level.boss_kind].id).x and learned._summons_left == 2)
	_main.player.place(_main.level.map.constrain(learned.ground + Vector2(-400, 0), 14.0))
	_main.player._grace_left = 99.0
	_main.level.wake(learned)
	for i: int in 5:
		await process_frame
	var crowd_before := _main.level.enemies.size()
	learned.health = learned.max_health * 0.6
	for i: int in 5:
		await process_frame
	_expect("a third of the way down he has called the dead once", learned._summons_left == 1 and _main.level.enemies.size() > crowd_before)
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
	await wait.call(150)
	_expect("then his spoils come", card.is_shown() or Sound.play_counts.has(&"boss_fall"))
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
	_expect("the start is safe, nearest enemy at %d" % nearest, nearest > Level.WAKE_RANGE + 150.0)
	_expect("every map has a crowd: %d or more" % fewest, fewest > 40)
	_expect("every map has ambushes: %d or more" % hidden, hidden >= 1)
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
	player.casting.cast(0)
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
	for i: int in player.casting.skills.size():
		if player.casting.skills[i].cooldown >= SkillBar.SLOW:
			skill = i
	_expect("there is a slow skill to test", skill >= 0)
	if skill < 0:
		await _close()
		return
	var id := player.casting.skills[skill].rune.id
	await process_frame
	player.casting.cast(skill)
	await process_frame
	await process_frame
	var marks := _main.level.actors.get_children().filter(func(child: Node) -> bool: return child is RuneMark)
	_expect("his rune burns on the floor, under enemy warnings", marks.size() == 1 and marks[0].z_index < -1)
	_expect("the skill kicks", bar._kicks[id] > 0.0 and bar._flashes[id] == 0.0)
	var flashed := 0.0
	for i: int in ceili(player.casting.skills[skill].cooldown * 60.0) + 3:
		await process_frame
		if player.casting.cooldowns[skill] > 0.0:
			flashed = maxf(flashed, bar._flashes[id])
	_expect("it flashes when ready, not before", flashed == 0.0 and bar._flashes[id] > 0.0)
	_expect("the rune on the floor is gone", not is_instance_valid(marks[0]))
	player.casting.cast(skill)
	await process_frame
	var rune := player.inventory.bracer.sockets[1]
	player.inventory.bracer.sockets[1] = null
	player.inventory.changed.emit()
	await process_frame
	player.inventory.bracer.sockets[1] = rune
	player.inventory.changed.emit()
	await process_frame
	_expect("a rune put back doesn't flash", bar._flashes[id] == 0.0)
	player.casting.cast(skill)
	await process_frame
	_main.hunt_again()
	for i: int in 5:
		await process_frame
	_expect("a new map doesn't flash", bar._flashes.values().max() == 0.0)
	await _close()


## The run is won, and 240 frames of it have gone by: she has come, and he is on his way or gone.
## What the hunt raised in his collection is shown over the page of the run: hurried through, card by card, waited
## out, card by card, so the page under it can be checked.
func _skip_raised() -> void:
	var screen := _main.fall_screen
	for i: int in 9000:
		if not screen.is_raising():
			return
		await process_frame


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
	await _skip_raised()
	# The key hurries her on. Once she is done it would choose from the page instead: to fight again.
	if not player.last_scene.is_done():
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
	_expect("at the blow he is not on his knees yet, and the floor is shut", hands._knelt() < 1.0 and hands._open() == 0.0 and hands._told == 0)
	while hands._age < HelsHands.KNEEL + HelsHands.KNEEL_TIME + 0.5:
		await process_frame
	_expect("then he kneels a while, and nothing has come for him yet", hands._knelt() == 1.0 and hands._open() == 0.0 and hands._told == 0 and hands._tilt() != 0.0 and player._body.visible)
	while hands._age < HelsHands.FIRST_GRIP + 0.05:
		await process_frame
	_expect("the floor is open, and he is still seen", hands._open() == 1.0 and player._body.visible and hands._told == 2)
	await _press(&"move_left")
	_expect("nor does a key he runs with", screen.page.page_age() < 0.0)
	await _press(&"use")
	_expect("another takes him to the page, and no further", player.is_dead() and screen.page != null and screen.page.page_age() >= 0.0 and hands.is_done() and not player._body.visible and not screen.is_armed())
	for i: int in 60:
		await process_frame
	_expect("where the mark is on fighting again, and the music is back", screen.is_armed() and root.gui_get_focus_owner() == screen.buttons()[0] and screen.buttons()[0].text == "Hunt again" and not Sound.hushed)


## Falling shows who did it and what was achieved, but never keeps the player from going again.
func _check_fall() -> void:
	await _open()
	_main.start_map(3, 11)
	var level := _main.level
	var player := _main.player
	var screen := _main.fall_screen
	level.raise_draugr(player.ground + Vector2(40, 0))
	var elite: Draugr = level.awake.back()
	elite.make_elite(2)
	elite.damage = 1e9
	player.health = 1.0
	# Something for the hunt to have raised in his collection.
	_main.keep.note_kill("Spearmen", Keeping.PLAIN, 1)
	for i: int in 200:
		await process_frame
		if player.is_dead():
			break
	var page := screen.page
	_expect("the killer is named: %s" % page._killer, page.words == RunPage.FALL_WORDS and page._killer.begins_with("Slain by an Ancient"))
	_expect("the end is summed up: %s" % [page._numbers], page._numbers[0][2] == "3 of %d" % StageNumbers.length and page._numbers.size() == 5)
	await _skip_raised()
	for i: int in 900:
		if screen.is_armed() and root.gui_get_focus_owner() != null:
			break
		await process_frame
	var ways := screen.buttons()
	_expect("then the ways on stand under it as buttons, the mark on the first, side by side and on the screen",
		screen.is_armed() and ways.size() == 2 and root.gui_get_focus_owner() == ways[0]
		and screen.get_global_rect().encloses(ways[0].get_global_rect()) and screen.get_global_rect().encloses(ways[1].get_global_rect()) and ways[0].get_global_rect().end.x <= ways[1].get_global_rect().position.x)
	# The page is the saga's book, and his cards lie on it.
	await _frames(40)
	var book := page.book_rect(screen.size)
	var left_page := Rect2(book.position, Vector2(book.size.x / 2.0, book.size.y))
	var right_page := Rect2(book.position + Vector2(book.size.x / 2.0, 0.0), left_page.size)
	_expect("the book lies open over the ways on, and the fight is seen behind it: %s" % book, Rect2(Vector2.ZERO, screen.size).encloses(book) and book.end.y <= ways[0].get_global_rect().position.y and RunPage.DIM < 0.7)
	_expect("the one who slew him lies on its left page as his card: %s" % (screen.slain.title if screen.slain != null else "none"),
		screen.slain != null and page.has_card and screen.slain.modulate.a == 1.0 and not screen.slain.face_down and Cards.enemies().has(screen.slain.title)
		and left_page.encloses(Rect2(screen.slain.position, DealtCard.FACE * screen.slain.scale).grow(-12.0)))
	_expect("what the hunt raised lies on its right page, each a card: %d of %d" % [screen.found.size(), page.raised.size()],
		screen.found.size() == mini(page.raised.size(), RunPage.MOST_FOUND) and page.raised.size() >= 1 and page.raised_at >= 0.0
		and screen.found.all(func(card: DealtCard) -> bool: return card.modulate.a == 1.0 and right_page.encloses(Rect2(card.position, DealtCard.FACE * card.scale).grow(-6.0))))
	var to_menu := 0 if ways[0].text == "Back to the menu" else 1
	await _press(&"ui_right")
	var on_second: bool = root.gui_get_focus_owner() == ways[1]
	await _press(&"ui_left")
	ways[to_menu].grab_focus()
	await _press(&"ui_accept")
	await process_frame
	await process_frame
	_expect("the arrows walk them, and Enter on one takes him to the start menu", on_second and _at_menu() and not paused)
	await _close_menu()
	await _open()
	player = _main.player
	screen = _main.fall_screen
	player._grace_left = 0.0
	_kill(player)
	for i: int in 60:
		await process_frame
	await _press(&"use")
	_expect("a key hurries him on to the page", player.is_dead() and screen.page.page_age() >= 0.0)
	for i: int in 60:
		await process_frame
	await _press(&"use")
	await process_frame
	_expect("the next takes him out again, and the new run has no end on the screen", not player.is_dead() and screen.page == null and _main.level.depth == 1)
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
	player.take_damage(1.0)
	player._grace_left = 0.0
	for i: int in 200:
		await process_frame
		if portal.is_taking():
			break
	_kill(player)
	_expect("he is safe from the moment the portal has him", portal.taken_share() == 0.0 and not player.is_dead())
	for i: int in 200:
		await process_frame
		if portal.taken_share() > 0.8:
			break
	_expect("the portal pulls him in and the view closes", player.ground.distance_to(portal.ground) < 1.0 and player._body.scale.y < 1.3 and view.visible and view._hole() < 0.3)
	_expect("no trace of the last hit", player._body.modulate.b > 2.0)
	await _press(&"ui_cancel")
	for i: int in 60:
		await process_frame
	_expect("the journey waits while the game is paused", paused and level.depth == 1)
	await _press(&"ui_cancel")
	for i: int in 60:
		if level.depth == 2:
			break
		await process_frame
	_expect("the portal leaves him on the next stage, and he stands free", level.depth == 2 and level.portal == null and not player._taken)
	for i: int in 60:
		await process_frame
	_expect("whole again", not view.visible and is_equal_approx(player.self_modulate.a, 1.0) and player._body.modulate == Color.WHITE and absf(player._body.rotation) < 0.2)
	_main.hunt_again()
	_expect("a new run starts at the first stage", level.depth == 1)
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
		boss._roar_left = 0.0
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
	_expect("he sets off at full speed", player.ground.x - start.x > HunterNumbers.run_speed / 60.0 * 2.0 * 0.95)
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
	for shape: Rune.Shape in Casting.SOUNDS:
		body.swing(shape, Vector2.RIGHT)
		var most := 0.0
		for i: int in 60:
			await process_frame
			most = maxf(most, absf(body._stretch))
		_expect("attack %d moves the whole body and settles: %.2f" % [shape, most], most > 0.03 and most < 0.3 and body._lunge.length() < 0.1 and absf(body._stretch) < 0.005)
	body.swing(Rune.Shape.SLAM, Vector2.RIGHT)
	await wait.call(4)
	_kill(player)
	_expect("Hel's hands take him", player.is_dead() and is_instance_valid(player.last_scene))
	_main.hunt_again()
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
	for spot: Vector2i in level.map.plan.rooms.map(func(room: RoomPlan.Room) -> Vector2i: return room.middle()).slice(0, 10):
		_main.player.place(DungeonMap.to_ground(Vector2(spot)))
		_main.player._grace_left = 100.0
		# A long room is longer in coming to light.
		for i: int in 70:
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
	# The settings are a form on an old leaf, which lies on the screen whole.
	var title: Title = root.find_children("*", "Title", true, false)[0]
	var form: MenuList = title._page
	var leaf_at := Rect2(form.global_position + form.sheet_rect().position, form.sheet_rect().size)
	_expect("the settings are written in ink on an old leaf, all of it on the screen, in groups: %s" % leaf_at,
		form is SettingsMenu and form.sheet and form.inked and not form.carved and Rect2(Vector2.ZERO, title.size).encloses(leaf_at)
		and form.get_children().filter(func(row: Node) -> bool: return row is Label and ["Sound", "Screen", "Play"].has((row as Label).text)).size() == 3)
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
	var rows := root.find_children("*", "Button", true, false).filter(func(button: Node) -> bool: return (button as Button).is_visible_in_tree())
	_expect("the menu is four choices", _main_menu_page() == null and rows.map(func(button: Node) -> String: return (button as Button).text) == ["New hunt", "Collection", "Settings", "Quit"])
	_expect("one under another at the left edge", range(1, rows.size()).all(func(i: int) -> bool: return rows[i].global_position.x == rows[0].global_position.x and rows[i].global_position.y >= rows[i - 1].get_global_rect().end.y)
		and rows[0].global_position.x < 100.0 and rows.all(func(button: Button) -> bool: return button.get_global_rect().end.x < root.get_visible_rect().size.x / 2.0 and button.get_global_rect().end.y < root.get_visible_rect().size.y))
	await _check_menu_rows()
	# The lists are the pages opened from it.
	await _choose("Settings")
	await process_frame
	var page := _main_menu_page()
	var buttons := page.find_children("*", "Button", false, false)
	var first := buttons[0] as Button
	first.grab_focus()
	var margin := func(button: Button) -> float: return button.get_theme_stylebox(&"normal").content_margin_left
	for i: int in 60:
		await process_frame
	_expect("only the chosen button steps out", margin.call(first) > MenuList.MARGIN + 13.0 and is_equal_approx(margin.call(buttons.back()), MenuList.MARGIN)
		and (buttons.back() as Control).modulate.a == 1.0)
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
	_expect("back from a page, the rows are there again, on the choice it was left at", (root.gui_get_focus_owner() as Button).text == "Settings")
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
	_expect("New hunt goes straight to the first stage, with his main rune and no map to choose from", _main != null and _main.bare == &"mjolnir" and _main.level.depth == 1
		and _main.run_intro.visible)
	for i: int in 900:
		if not paused:
			break
		await process_frame
	_expect("the opening scene ends and the fight begins", not paused)
	_main.player.health = 1e6
	var number := DamageNumber.create(Vector2.ZERO, 5.0, Color.WHITE)
	_expect("dungeon music takes over", Sound.music_playing == &"dungeon")
	_expect("hidden damage numbers stay hidden", not number.visible)
	number.free()
	await _press(&"ui_cancel")
	_expect("Esc pauses", paused and _main.pause_menu.visible)
	await _screenshot("pause")
	# The pause is one page torn out of the saga, and the fight is seen on both sides of it.
	var pause := _main.pause_menu
	var leaf := pause.page_rect()
	var ways_on: Array[Control] = pause._page.stops()
	_expect("a loose page lies over the fight at this hunt, and no wider than half of it: %s, stage %s" % [leaf, pause._sum._numbers[0][2]],
		pause.on_page() and Rect2(Vector2.ZERO, pause.size).encloses(leaf) and leaf.size.x < pause.size.x / 2.0 and RunPage.LEAF_DIM < 0.5
		and pause._sum._numbers[0][1] == _main.level.depth and pause._sum.page_age() > 10.0)
	_expect("the ways on are written on it, the mark on the first: %d" % ways_on.size(),
		ways_on.size() == 4 and pause._page.inked and root.gui_get_focus_owner() == ways_on[0]
		and ways_on.all(func(row: Control) -> bool: return leaf.encloses(Rect2(row.global_position, Vector2(RuneTitle.width_of(row.text.to_upper(), 21.0) + 40.0, row.size.y)))))
	await _choose("Settings")
	_expect("its settings are a form on a leaf of their own, all of it on the screen", not pause.on_page() and pause._page.sheet and pause._page.inked
		and Rect2(Vector2.ZERO, pause.size).encloses(Rect2(pause._page.global_position + pause._page.sheet_rect().position, pause._page.sheet_rect().size)))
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
	_expect("Esc leaves settings first, for the page", paused and _has_button("Continue") and pause.on_page())
	await _press(&"ui_cancel")
	_expect("Esc resumes", not paused and not _main.pause_menu.visible)
	# What a boss pays is his at once, whatever becomes of the run.
	_main.level.boss_felled.emit(0)
	_main.level.boss_felled.emit(0)
	_main._keep_souls()
	_main.player.inventory.take_artifact(&"whetstone")
	var earned := _read(path)
	_expect("a stage pays souls, a boss is counted, and an artifact is remembered: all of it saved at once",
		earned.souls == Saga.souls_for(1) and earned.trophies[0] == 2 and earned.seen == ([&"whetstone"] as Array[StringName])
		and _main.player.tally.souls == earned.souls)
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_expect("and the run itself is not", not written.has("artifacts") and not written.has("bracer"))
	_main.keep.note_kill("Wolves", Keeping.WORN)
	_main.keep.note_kill("Wolves", Keeping.WORN)
	await _press(&"ui_cancel")
	await _choose("Back to the menu")
	await process_frame
	_expect("title music returns", Sound.music_playing == &"title")
	_expect("what he slew last is saved as he leaves", _read(path).kills_of("Wolves") == 2)
	_expect("leaving shows the menu, unpaused, with what he earned", not paused and _at_menu() and not _has_button("Continue"))
	var scene := (root.find_children("*", "Title", true, false).back() as Title)._art
	var chosen := func(text: String) -> void:
		for button: Node in root.find_children("*", "Button", true, false):
			if (button as Button).text == text and (button as Button).is_visible_in_tree():
				(button as Button).grab_focus()
		for i: int in 40:
			await process_frame
	var sheets := scene._picture._sheets
	var in_order := true
	for i: int in range(1, sheets.size()):
		in_order = in_order and sheets[i].turn >= sheets[i - 1].turn
	_expect("the gate is a stack of paper, laid from the farthest to the nearest, and every sheet is cut", in_order and sheets.size() > 15
		and sheets.all(func(sheet: GatePicture.Sheet) -> bool: return not sheet._corners.is_empty() or sheet.get_child_count() > 0))
	_expect("he stands on the causeway's sheet, under the nearest ones", scene._picture.get_index() < scene._holder.get_index() and scene._holder.get_index() < scene._picture.front.get_index()
		and scene._picture.spot(Vector2(0.0, 0.5), 1.0).distance_to(scene.size / 2.0) >= scene._picture.spot(Vector2(0.0, 0.5), 0.1).distance_to(scene.size / 2.0))
	await chosen.call("Collection")
	_expect("no row has a line of words under the list", scene._note.text == "")
	await chosen.call("Quit")
	_expect("about to quit, the doors slam and he turns to you", scene.mood() == TitleGate.Mood.LEAVE and scene._open < 0.1 and scene._slammed and not scene._viking._from_behind)
	await chosen.call("New hunt")
	for i: int in 30:
		await process_frame
	_expect("a row that starts the hunt opens the doors", scene.mood() == TitleGate.Mood.READY and scene._open > 0.4)
	for i: int in 260:
		await process_frame
	_expect("and wait there, and what is inside comes to look", scene._shade > 0.5 and scene._roared)
	await chosen.call("Collection")
	for i: int in 60:
		await process_frame
	_expect("another row lights the marks round the doorway", scene._marks == 1.0)
	await _choose("Settings")
	_expect("another page calms the picture", scene.mood() == TitleGate.Mood.CALM)
	await _choose("Delete my progress")
	_expect("deleting asks first, on the safe row", (root.gui_get_focus_owner() as Button).text == "Keep it" and FileAccess.file_exists(path))
	await _choose("Keep it")
	_expect("which leads back", _has_button("Delete my progress") and FileAccess.file_exists(path))
	await _choose("Delete my progress")
	await _choose("Delete it")
	_expect("the old progress is set aside, not destroyed", not FileAccess.file_exists(path) and FileAccess.file_exists(path + Title.OLD) and _has_button("New hunt"))
	await _choose("Settings")
	_expect("and with nothing to delete the row is gone", not _has_button("Delete my progress"))
	await _close_menu()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + Title.OLD)
	DirAccess.remove_absolute(Settings.path)


func _read(path: String) -> Saga:
	var bag := Saga.new()
	SaveFile.read(path, bag)
	return bag


## The menu by keys alone: up and down, round at the ends. Left and right do nothing.
func _check_menu_rows() -> void:
	(root.find_children("*", "Button", true, false).filter(func(button: Node) -> bool: return (button as Button).text == "New hunt")[0] as Button).grab_focus()
	var on := func() -> String: return (root.gui_get_focus_owner() as Button).text
	var walked: Array[String] = [on.call()]
	for step: StringName in [&"ui_down", &"ui_right", &"ui_left", &"ui_down", &"ui_down", &"ui_down", &"ui_up"]:
		await _press(step)
		walked.append(on.call())
	_expect("the keys walk the rows: %s" % [walked], walked == (["New hunt", "Collection", "Collection", "Collection", "Settings", "Quit", "New hunt", "Quit"] as Array[String]))


## The collection: what he has found is lit, and what he buys and chooses there is saved.
func _check_menu_pages() -> void:
	var path := "user://playtest_pages_%d.json" % OS.get_process_id()
	var first := Saga.new()
	first.take_trophy(1)
	first.souls = first.boons.cost(VIGOR) + 1
	first.seen.append(&"whetstone")
	first.met.assign(["Spearmen", "lesson: move", Saga.SIDE + "nifl"])
	SaveFile.write(path, first)
	await _open_title(path)
	await _choose("Collection")
	await process_frame
	var shelf := root.find_children("*", "CollectionView", true, false)[0] as CollectionView
	var bag := shelf.deck.saga
	var tabs := Cards.Kind
	_expect("it opens on the first of seven tabs with the mark on Done, so a held Enter buys nothing: %s" % [shelf.tabs.titles],
		shelf._tab == tabs.UPGRADES and shelf.tabs.titles == (["Upgrades", "Main runes", "Support runes", "Artifacts", "Secondary weapons", "Enemies", "Level-up cards"] as Array[String])
		and root.gui_get_focus_owner() == shelf._done and not _has_button("New hunt"))
	var skills := Cards.runes().filter(func(rune: Rune) -> bool: return rune.is_skill()).size()
	var holds: Array[int] = [Boons.offered().size(), skills, Cards.runes().size() - skills, Cards.artifacts().size(), Growth.SIDE.size(), Cards.enemies().size(), Growth.RISES.size() - 1]
	var suits: Array[int] = [DealtCard.Suit.RISE, DealtCard.Suit.RUNE, DealtCard.Suit.RUNE, DealtCard.Suit.ARTIFACT, DealtCard.Suit.WEAPON, DealtCard.Suit.RUNE, DealtCard.Suit.RISE]
	var his := 0
	var laid := true
	var scrolled := 0
	for tab: int in holds.size():
		shelf.show_tab(tab)
		await process_frame
		his += shelf.deck.count(tab)
		scrolled += int(shelf.pages() > 1)
		var cards := shelf._cards
		var window := shelf._shelf.get_global_rect()
		laid = laid and cards.size() == holds[tab] and shelf.tabs.current == tab and root.gui_get_focus_owner() == cards[0]
		for at: int in cards.size():
			var here := cards[at].get_global_rect()
			laid = laid and cards[at].suit == suits[tab] and cards[at].scale.x >= CollectionView.LEAST - 0.001
			laid = laid and window.encloses(here)
			laid = laid and cards[at].face_down == (tab > tabs.ARTIFACTS and not shelf.deck.has(tab, shelf._keys[at]))
			laid = laid and not range(at).any(func(other: int) -> bool: return other / CollectionView.SPREAD == at / CollectionView.SPREAD and cards[other].get_global_rect().intersects(here))
	_expect("every tab holds all of its kind as cards of its game, side by side and none over another, and those with more than a page holds have more pages: %s" % [holds],
		laid and scrolled == holds.filter(func(many: int) -> bool: return many > CollectionView.SPREAD).size())
	_expect("only what he has bought, carved, found, held or met is his; the rest of what a hunt turns up lies face down: %d" % his, his == 0 + bag.known.size() + 1 + 1 + 2)
	# Once the book lies open: while it is opening a tab is only shown.
	for frame: int in 900:
		await process_frame
		if shelf._enter >= CollectionView.ENTER + CollectionView.SHOWS:
			break
	await _press(&"skill_4")
	for frame: int in 6:
		await process_frame
	var stepped := shelf._tab == tabs.UPGRADES
	# From the last tab to the first is all of the book: as many leaves go over as a turn has at most.
	var riffled: bool = shelf._leaf.leaves == TurningLeaf.RIFFLE_MOST and shelf._leaf.turn < 1.0
	for frame: int in 900:
		await process_frame
		if shelf._leaf.turn >= 1.0 and shelf._tab_next < 0:
			break
	await _press(&"skill_3")
	for frame: int in 900:
		await process_frame
		if shelf._leaf.turn >= 1.0 and shelf._tab_next < 0 and shelf._leaf.printing == 0:
			break
	_expect("Q and E go between the tabs, round at the ends, and the leaves between go over", stepped and riffled and shelf._tab == tabs.RISES and shelf._leaf.turn >= 1.0)
	shelf.show_tab(tabs.UPGRADES)
	shelf._marks[tabs.MAINS].chosen.emit()
	for frame: int in 6:
		await process_frame
	var near: bool = shelf._tab == tabs.MAINS and shelf._leaf.leaves == 1 and shelf.page() == 0 and root.gui_get_focus_owner() == null
	shelf.show_tab(tabs.ENEMIES)
	shelf._marks[tabs.SUPPORTS].chosen.emit()
	for frame: int in 6:
		await process_frame
	_expect("a ribbon opens its tab at the first page with the mark on no card, by one leaf for the tab beside it and more for one further off: %d" % shelf._leaf.leaves,
		near and shelf._tab == tabs.SUPPORTS and shelf.page() == 0 and shelf._leaf.leaves > 2)
	shelf.show_tab(tabs.ENEMIES)
	# What is his was all looked at as the book opened. What he comes by after is new until the mark is on it.
	for key: Variant in shelf._keys:
		shelf._look(tabs.ENEMIES, key)
	await process_frame
	var none_new := not shelf._keys.any(func(key: Variant) -> bool: return shelf.deck.is_new(tabs.ENEMIES, key)) and not shelf._marks[tabs.ENEMIES].fresh
	var stranger: String = shelf._keys.filter(func(key: Variant) -> bool: return not shelf.deck.has(tabs.ENEMIES, key))[0]
	bag.met.append(stranger)
	shelf.show_tab(tabs.ENEMIES, false)
	var was_new: bool = shelf.deck.is_new(tabs.ENEMIES, stranger) and shelf._marks[tabs.ENEMIES].fresh
	(shelf.card(stranger) as Control).grab_focus()
	await process_frame
	await process_frame
	_expect("what he comes by is marked new in the book and on its ribbon until the mark has been on it", none_new and was_new and not shelf.deck.is_new(tabs.ENEMIES, stranger) and not shelf._marks[tabs.ENEMIES].fresh)
	bag.met.erase(stranger)
	bag.looked.erase(Cards.name_of(tabs.ENEMIES, stranger))
	# One a hunt has turned up better kept has a star on its card until the mark has been on it.
	var best_before: Dictionary = bag.best.duplicate()
	shelf.show_tab(tabs.ARTIFACTS, false)
	shelf._look(tabs.ARTIFACTS, &"whetstone")
	var no_star: bool = not shelf.deck.is_raised(tabs.ARTIFACTS, &"whetstone")
	bag.note_best(Saga.BEST_ARTIFACT + "whetstone", Keeping.MINT)
	shelf._refresh()
	var starred: bool = shelf.deck.is_raised(tabs.ARTIFACTS, &"whetstone") and shelf._signed[shelf._keys.find(&"whetstone")][3] and not shelf.deck.is_new(tabs.ARTIFACTS, &"whetstone")
	(shelf.card(&"whetstone") as Control).grab_focus()
	await process_frame
	await process_frame
	_expect("a card that is better kept than when he last looked has a star, until the mark has been on it",
		no_star and starred and not shelf.deck.is_raised(tabs.ARTIFACTS, &"whetstone") and not shelf._signed[shelf._keys.find(&"whetstone")][3])
	bag.best.clear()
	bag.best.merge(best_before)
	shelf.only_buyable = true
	shelf.show_tab(tabs.UPGRADES, false)
	var only: bool = shelf._keys.all(func(key: Variant) -> bool: return shelf.deck.can_buy(tabs.UPGRADES, key)) and shelf._keys.size() < Boons.offered().size()
	shelf.only_buyable = false
	shelf.show_tab(tabs.ENEMIES)
	var whole: Array[int] = shelf.deck.in_all()
	shelf.show_tab(tabs.UPGRADES)
	var no_way_back: bool = not shelf._prev.visible and shelf._next.visible
	shelf.show_tab(tabs.ARTIFACTS)
	(shelf._cards[CollectionView.SPREAD / 2 + CollectionView.ACROSS - 1] as Control).grab_focus()
	await _press(&"ui_right")
	var turned: bool = shelf.page() == 1 and root.gui_get_focus_owner() == shelf._cards[CollectionView.SPREAD] and shelf._prev.visible
	await _press(&"ui_left")
	var back_again: bool = shelf.page() == 0 and root.gui_get_focus_owner() == shelf._cards[CollectionView.SPREAD / 2 + CollectionView.ACROSS - 1]
	shelf._next.chosen.emit()
	var unmarked: bool = root.gui_get_focus_owner() == null
	await _press(&"ui_down")
	_expect("a leaf turned by the arrow beside the book leaves the mark on no card, and a key then puts it on the leaf's first", unmarked and shelf.page() == 1 and root.gui_get_focus_owner() == shelf._cards[CollectionView.SPREAD])
	_expect("right on a page's last card and left on its first turn the page with the mark, and the arrows beside the book turn it too",
		no_way_back and turned and back_again and shelf.page() == 1 and shelf.heading == "" and shelf.hint == "")
	shelf.show_tab(tabs.ENEMIES)
	# Past a tab's last page lies the first page of the next, and before its first the last of the one before.
	shelf.show_tab(tabs.MAINS)
	shelf._page_by(-1)
	for frame: int in 8:
		await process_frame
	var went_back: bool = shelf._tab == tabs.UPGRADES and shelf.page() == shelf.pages() - 1
	shelf._page_by(1)
	for frame: int in 8:
		await process_frame
	# A ribbon comes out alone: the others stay in the book.
	for mark: Variant in shelf._marks:
		mark.held = 0.0
	for frame: int in 20:
		await process_frame
	shelf._marks[2].held = 1.0
	for frame: int in 30:
		await process_frame
	_expect("a ribbon comes out of the book alone", shelf._marks[2].out > 0.9 and shelf._marks[0].out < 0.1 and shelf._marks[4].out < 0.1)
	_expect("a page turns on through the whole book, from one tab into the next and back", went_back and shelf._tab == tabs.MAINS and shelf.page() == 0)
	shelf.show_tab(tabs.ENEMIES)
	_expect("the Can buy ribbon leaves only what he can pay for, the ribbons count what is his, and the foot counts the whole book: %s" % [whole],
		only and shelf._keys.size() == Cards.enemies().size() and shelf._marks[tabs.ENEMIES].count == "%d/%d" % [shelf.deck.count(tabs.ENEMIES), shelf._keys.size()] and whole[0] == his and whole[1] == holds.reduce(func(sum: int, many: int) -> int: return sum + many, 0))
	(shelf.card("Spearmen") as Control).grab_focus()
	await process_frame
	_expect("an enemy he has met is shown large and says what to do about it", shelf._raised.shown.title == "Spearmen" and shelf._raised.shown.body.contains("thrust") and not shelf._raised.shown.face_down and shelf._raised.shown.draw_window.is_valid())
	(shelf.card("Archers") as Control).grab_focus()
	await process_frame
	_expect("one he has not lies face down with no name", shelf.card("Archers").face_down and shelf._raised.shown.face_down and shelf._raised.shown.title == "" and shelf._raised.says.text.begins_with("Not yet met"))
	shelf._done.mark_quietly()
	var reached := {}
	# A line with nothing to stop on is none: the button under the shown card is not there for the dead.
	var stops: int = shelf._lines.filter(func(row: Array) -> bool: return row.any(func(stop: Control) -> bool: return stop.visible)).size()
	for line: int in stops:
		await _press(&"ui_down")
		var on := root.gui_get_focus_owner()
		reached[on] = true
		# One alone on its line has no one beside it to step to: at a leaf's edge the key walks off to the next leaf.
		if shelf._lines.any(func(row: Array) -> bool: return row.has(on) and row.size() > 1):
			await _press(&"ui_right")
			await _press(&"ui_left")
		reached[root.gui_get_focus_owner()] = true
	_expect("the keys reach every line of a tab and come round to Done: %d of %d" % [reached.size(), stops], reached.size() == stops and root.gui_get_focus_owner() == shelf._done)
	shelf.show_tab(tabs.SIDES)
	(shelf.card(&"nifl") as Control).grab_focus()
	await process_frame
	_expect("a secondary weapon he has held says what it becomes", not shelf.card(&"nifl").face_down and shelf.card(&"storm").face_down and shelf._raised.shown.body.contains("Fimbulwinter") and shelf._raised.says.text.contains("Fimbulwinter"))
	shelf.show_tab(tabs.SUPPORTS)
	(shelf._cards[-1] as Control).grab_focus()
	for frame: int in 80:
		await process_frame
	_expect("the mark on a card further down brings its line into the window", shelf.page() > 0 and shelf._shelf.get_global_rect().encloses(shelf._cards[-1].get_global_rect()))
	await _screenshot("title_collection")
	shelf.show_tab(tabs.ARTIFACTS)
	var unseen := shelf._cards.filter(func(card: DealtCard) -> bool: return card.aside)
	var wanted: StringName = shelf._keys[shelf._cards.find(unseen[2])]
	(unseen[2] as Control).grab_focus()
	await process_frame
	var artifact_price := Saga.artifact_price(wanted)
	bag.souls += artifact_price
	var had := bag.souls
	await _press(&"ui_accept")
	var offered: bool = shelf._raised.buy.visible and shelf._raised.buy.text == "Buy it" and shelf._raised.shown.price == str(artifact_price) and shelf._raised.shown.title != "" and shelf._raised.shown.kept == DealtCard.Kept.BADLY
	await _press(&"ui_accept")
	var hidden: bool = not unseen[2].is_shown() and not shelf._raised.shown.is_shown()
	for frame: int in 70:
		await process_frame
	_expect("a card that has just become his lies on its back and then turns over", hidden and unseen[2].is_shown() and shelf._raised.shown.is_shown() and unseen[2].is_settled())
	_expect("an artifact he has never held is shown dimmed, and souls buy its worn card: %s" % wanted,
		offered and bag.seen.has(wanted) and bag.souls == had - artifact_price and bag.best_of(Saga.BEST_ARTIFACT + wanted) == Keeping.WORN and not unseen[2].aside and not shelf._raised.buy.visible)
	_expect("one he has is not for sale", not shelf.card(&"whetstone").aside and shelf.deck.offer(tabs.ARTIFACTS, &"whetstone").is_empty())

	bag.meet("Wolves")
	bag.meet("Archers")
	bag.note_kill("Wolves", Keeping.WORN)
	bag.note_kill("Wolves", Keeping.PLAIN)
	shelf.show_tab(tabs.ENEMIES)
	var wolves := shelf.card("Wolves")
	wolves.grab_focus()
	await process_frame
	var wolves_said: String = shelf._raised.says.text
	shelf.card("Archers").grab_focus()
	await process_frame
	_expect("an enemy's card says how many of its kind he has slain and is kept as the best of them, and the line under it says a hunt can raise a harder one",
		wolves.held == "2 slain" and wolves.kept == DealtCard.Kept.PLAINLY and wolves.note == "Enemy" and wolves_said.begins_with("Best slain: plain. Next hunt a mint one can come")
		and shelf.card("Archers").held == "Not yet slain" and shelf.card("Archers").kept == DealtCard.Kept.BADLY and shelf._raised.says.text.begins_with("Slay one"))
	shelf.show_tab(tabs.UPGRADES)
	var vigor := shelf.card(VIGOR)
	vigor.grab_focus()
	await _press(&"ui_accept")
	for frame: int in 20:
		await process_frame
	var lifted: bool = shelf._picked == shelf._keys.find(VIGOR) and shelf._raised.shown.visible and shelf._raised.shown.title == vigor.title and shelf._raised.shown.scale.x > vigor.scale.x * 1.5 and vigor.modulate.a == 0.0
	await _press(&"ui_cancel")
	for frame: int in 20:
		await process_frame
	_expect("a click lifts a card off the page, large, over the middle of the book, and Esc lets it down again with the book still open",
		lifted and shelf._picked == -1 and shelf.visible and not shelf._raised.shown.visible and vigor.modulate.a == 1.0 and vigor.has_focus())
	vigor.grab_focus()
	await _press(&"ui_accept")
	_expect("accept on a card buys nothing: it takes the mark to the button under the shown card, the one way to pay",
		bag.boons.ranks[VIGOR] == 0 and bag.souls == 3 and root.gui_get_focus_owner() == shelf._raised.buy and shelf._on == shelf._keys.find(VIGOR))
	await _press(&"ui_accept")
	_expect("accept on that button buys a rank, and it says what the next one lacks at once", bag.boons.ranks[VIGOR] == 1 and bag.souls == 1 and vigor.rank == 1 and vigor.held.begins_with("1 of 5")
		and shelf._raised.says.text == "" and shelf._raised.buy.visible and shelf._raised.buy.locked == "Need 3 more souls")
	UiSound.heard.clear()
	await _press(&"ui_accept")
	_expect("one he cannot pay for refuses, with a sound", bag.boons.ranks[VIGOR] == 1 and bag.souls == 1 and UiSound.heard.has(&"deny"))

	shelf.show_tab(tabs.MAINS)
	var frost := shelf.card(&"nifl")
	bag.souls += Saga.SKILL_PRICE
	frost.grab_focus()
	await process_frame
	await _press(&"ui_accept")
	var frost_price: bool = shelf._raised.buy.text == "Buy it" and shelf._raised.buy.trailing == "" and shelf._raised.buy.locked == "" and frost.aside and frost.price == "12"
	await _press(&"ui_accept")
	var old_face: bool = frost.aside and bag.known.has(&"nifl")
	# Its new face is put on once its back is up.
	for frame: int in 20:
		await process_frame
	_expect("a card he has just bought keeps its old face until it has turned away", old_face and not frost.aside)
	var frost_known: bool = bag.known.has(&"nifl") and bag.souls == 1 and bag.main_rune == &"mjolnir" and shelf._raised.buy.text == "Make it your main rune" and not frost.aside and root.gui_get_focus_owner() == shelf._raised.buy
	await _press(&"ui_accept")
	_expect("the button under a card carves a rune for souls, then makes a skill his main rune, and goes when there is no more to do",
		frost_price and frost_known and bag.main_rune == &"nifl" and frost.held == "Your main rune" and not shelf._raised.buy.visible and root.gui_get_focus_owner() == frost)
	bag.note_best(Saga.BEST_RUNE + "nifl", Keeping.WORN)
	bag.note_best(Saga.BEST_RUNE + "nifl", Keeping.MINT)
	bag.note_best(Saga.BEST_RUNE + "nifl", Keeping.PLAIN)
	bag.note_best(Saga.BEST_ARTIFACT + "whetstone", Keeping.WORN)
	shelf._refresh()
	shelf.show_tab(tabs.ARTIFACTS)
	_expect("a card is shown as the best of it he has held: a mint rune stays mint after a plain one, a worn artifact is worn",
		bag.best_of(Saga.BEST_RUNE + "nifl") == Keeping.MINT and shelf.card(&"whetstone").kept == DealtCard.Kept.BADLY and shelf.card(&"whetstone").note.begins_with("Worn") and shelf.card(&"mjolnir") == null)
	shelf.show_tab(tabs.MAINS)
	_expect("a card he bought is a worn one until a hunt turns up a better", shelf.card(&"mjolnir").kept == DealtCard.Kept.BADLY and bag.best["rune: nifl"] == Keeping.MINT and shelf.card(&"nifl").kept == DealtCard.Kept.CASED)
	# A card he has held mint is lifted with its worn and its plain beside it, and souls keep those out of his hunts.
	shelf.show_tab(tabs.MAINS)
	shelf.card(&"nifl").grab_focus()
	await process_frame
	await _press(&"ui_accept")
	var frost_key := Saga.BEST_RUNE + "nifl"
	var souls_before := bag.souls
	bag.souls += 100
	shelf._refresh()
	var all_three: bool = shelf.deck.keepings(tabs.MAINS, &"nifl") == ([Keeping.WORN, Keeping.PLAIN, Keeping.MINT] as Array[int]) and shelf._raised.extras.size() == 2 and shelf._raised.bars.size() == 2 and shelf._raised.bars[0].text == "Remove" and shelf._raised.shown.scale.x < LiftedCard.SHARES[0]
	var had_souls := bag.souls
	var worn_first: bool = not bag.bar(frost_key, Keeping.PLAIN) and shelf._raised.bars[1].locked == "Worn first" and bag.souls == had_souls
	shelf._raised.bars[0].chosen.emit()
	Keeping.limit(bag.best, bag.known, bag.barred)
	var no_worn: bool = bag.is_barred(frost_key, Keeping.WORN) and bag.souls == had_souls - Saga.bar_price(frost_key, Keeping.WORN) and Saga.bar_price(frost_key, Keeping.WORN) == Saga.card_price(frost_key) and Keeping.within(frost_key, Keeping.WORN) == Keeping.PLAIN and Keeping.within(frost_key, Keeping.PLAIN) == Keeping.PLAIN and shelf._raised.bars[0].text == "Put back" and shelf._raised.extras[0].aside
	shelf._raised.bars[1].chosen.emit()
	Keeping.limit(bag.best, bag.known, bag.barred)
	var refined: bool = Keeping.is_refined(frost_key) and is_equal_approx(Keeping.legendary_chance(frost_key, 0.04), 0.1) and is_equal_approx(Keeping.legendary_chance(Saga.BEST_RUNE + "mjolnir", 0.04), 0.04) and shelf.deck.is_refined(tabs.MAINS, &"nifl") and shelf._raised.says.text.begins_with("Worn and plain are removed")
	var only_mint: bool = bag.souls == had_souls - Saga.bar_price(frost_key, Keeping.WORN) - Saga.bar_price(frost_key, Keeping.PLAIN) and Keeping.within(frost_key, Keeping.WORN) == Keeping.MINT and Keeping.within(frost_key, Keeping.PLAIN) == Keeping.MINT and Saga.bar_price(frost_key, Keeping.PLAIN) > Saga.bar_price(frost_key, Keeping.WORN)
	had_souls = bag.souls
	# They come back the other way: the worn waits for the plain.
	var plain_back_first: bool = not bag.unbar(frost_key, Keeping.WORN) and shelf._raised.bars[0].locked == "Plain first"
	shelf._raised.bars[1].chosen.emit()
	var plain_back: bool = not bag.is_barred(frost_key, Keeping.PLAIN) and bag.is_barred(frost_key, Keeping.WORN)
	shelf._raised.bars[0].chosen.emit()
	Keeping.limit(bag.best, bag.known, bag.barred)
	_expect("souls keep a worse keeping of a card out of his hunts, the worn first and the plain after it for more, and with both out it comes legendary one time in ten, and they come back in the other way for nothing; the best he has held cannot be kept out",
		all_three and worn_first and no_worn and only_mint and refined and plain_back_first and plain_back and not bag.is_barred(frost_key, Keeping.WORN) and bag.souls == had_souls and Keeping.within(frost_key, Keeping.WORN) == Keeping.WORN
		and not bag.can_bar(frost_key, Keeping.MINT) and not bag.bar(Saga.BEST_RUNE + "mjolnir", Keeping.WORN))
	bag.barred.clear()
	bag.earn_souls(souls_before - bag.souls)
	Keeping.lift()
	await _press(&"ui_cancel")
	shelf.show_tab(tabs.MAINS if RuneLibrary.find(&"storm").is_skill() else tabs.SUPPORTS)
	shelf.card(&"storm").grab_focus()
	await process_frame
	await _press(&"ui_accept")
	await _press(&"ui_accept")
	_expect("a rune out of reach says what it does and how far off it is, and a press carves nothing",
		shelf._raised.buy.locked == "Need 11 more souls" and shelf._raised.shown.body != "" and shelf._raised.shown.title != "" and not bag.known.has(&"storm"))
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	await process_frame
	var kept := _read(path)
	_expect("Esc leaves for the menu, on the row it was opened from, and what he bought and chose is saved", not ScreenFrame.any_open() and not paused and (root.gui_get_focus_owner() as Button).text == "Collection"
		and kept.known.has(&"nifl") and kept.souls == 1 and kept.main_rune == &"nifl" and kept.boons.ranks[VIGOR] == 1)
	await _choose("Settings")
	await _choose("Show hints again")
	_expect("Show hints again in the menu is saved too", not kept.met.is_empty() and _read(path).met.is_empty())
	await _press(&"ui_cancel")
	await _choose("New hunt")
	_main = await _wait_for_main()
	_expect("the next hunt begins with it, and has what he bought", _main != null and _main.bare == &"nifl" and _main.player.casting.skills[0].rune.id == &"nifl" and is_equal_approx(_main.player.max_health(), HunterNumbers.health + 3.0)
		and _main.player.health == _main.player.max_health() and RuneLibrary.pool().size() == bag.known.size())
	await _close()
	RuneLibrary.know([])
	paused = false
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


## What outlasts a run is on the disk at once, the run itself is not, and a damaged save is set aside.
func _check_save() -> void:
	# Its own file, since several runs may be going at once.
	var path := "user://playtest_save_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	await _open(path)
	var keep := _main.keep
	_expect("a new game starts at the first stage with nothing", _main.level.depth == 1 and _main.player.inventory.owned_runes().size() == 1 and keep.souls == 0)
	keep.earn_souls(7)
	_main._start_bare_stage(4)
	_main.player.inventory.take_artifact(&"whetstone")
	await _close()

	await _open(path)
	_expect("opened again, his souls and what he has seen are there, and the run begins anew", _main.keep.souls == 7 and _main.keep.seen == ([&"whetstone"] as Array[StringName])
		and _main.level.depth == 1 and _main.player.inventory.artifacts.held.is_empty() and _main.player.health == _main.player.max_health())
	await _close()

	var whole := FileAccess.get_file_as_string(path)
	for text: String in [whole.replace("\"souls\": 7", "\"souls\": -7"), whole.replace("\"boons\"", "\"bones\""), "{ half a fi", "[]", "{\"version\": 1}"]:
		_write(path, text)
		await _open(path)
		var kept := ""
		for name: String in DirAccess.get_files_at("user://"):
			if name.begins_with(path.get_file() + ".broken-"):
				kept = FileAccess.get_file_as_string("user://" + name)
				DirAccess.remove_absolute("user://" + name)
		_expect("a damaged save is kept aside, and he starts with nothing", kept == text and _main.keep.souls == 0)
		await _close()
	await _open(path)
	_main.keep.earn_souls(3)
	await _close()
	_expect("a game after a damaged save can be saved", _read(path).souls == 3)
	DirAccess.remove_absolute(path)


## The map in the corner, and over the whole screen.
func _check_minimap() -> void:
	await _open()
	var minimap := _main.minimap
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
	await _close()


## What the bonuses he can hold do in a fight, one at a time.
func _check_armor_effects() -> void:
	await _open()
	_main.start_map(1, 11)
	var level := _main.level
	var player := _main.player
	var worn := Given.new()
	player.inventory.artifacts = worn
	var wear := func(stat: StringName, value: float, kind := StatMod.Kind.INCREASED) -> void:
		worn.given = [StatMod.make(stat, kind, value)]
		player.inventory.bless()
		player.inventory.changed.emit()
	var hit := func() -> float:
		player.health = player.max_health()
		player._grace_left = 0.0
		player.take_damage(10.0)
		return player.max_health() - player.health
	for i: int in 40:
		await process_frame
	_expect("a hit without armor", is_equal_approx(hit.call(), 10.0))
	wear.call(&"damage_taken", -0.25)
	_expect("a chest softens hits", is_equal_approx(hit.call(), 7.5))
	wear.call(&"damage_taken", -3.0)
	_expect("but never stops them", is_equal_approx(hit.call(), 4.0))
	wear.call(&"regen", 6.0, StatMod.Kind.FLAT)
	player.health = 10.0
	for i: int in 60:
		await process_frame
	_expect("wounds close by themselves: %.1f" % player.health, absf(player.health - 16.0) < 0.3)
	var pulled := func() -> bool:
		var far := player.ground + Vector2(180, 0)
		var drop := ExpShard.create(level, far, 1)
		level.actors.add_child(drop)
		for i: int in 60:
			await process_frame
		var moved := not is_instance_valid(drop) or drop.ground.distance_to(far) > 5.0
		if is_instance_valid(drop):
			drop.free()
		return moved
	var near_only: bool = await pulled.call()
	wear.call(&"pickup", 1.0)
	_expect("what the dead leave comes from further away", not near_only and await pulled.call())
	var dodge := func() -> float:
		var from := player.ground
		player._run_time = 0.0
		player.dodges = player.max_dodges()
		player.aim = player.ground + Vector2(-300, 0) if level.map.has_line(player.ground, player.ground + Vector2(-420, 0)) else player.ground + Vector2(300, 0)
		await _tap(&"dodge")
		while player.is_dodging():
			await process_frame
		return from.distance_to(player.ground)
	worn.given = []
	player.inventory.bless()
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
	var share := (1000.0 - burning.health) / player.casting.skills[0].hit_damage()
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
	body.reset()
	_expect("he turns his back when he looks up, and doesn't flicker at the edge", views == [true, true, true, false, false, false])
	await _close()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await process_frame
	Input.action_release(action)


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


func _kill(player: Player) -> void:
	# Wounded first: no single blow fells a hale man.
	player.health = minf(player.health, 1.0)
	player.take_damage(1e9)


## A bloated draugr bursts a moment after he dies, unless he is chilled.
func _check_bloated() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	for depth: int in [2, 3, 6, 9]:
		_main.start_map(depth, 11)
		var pack: Array = _mustered(&"bloated")
		var count := pack.filter(func(enemy: Draugr) -> bool: return enemy is Bloated).size()
		_expect("bloated in a group of theirs on map %d: %d" % [depth, count], count == {2: 0, 3: 1, 6: 2, 9: 2}[depth])
	_arena(2)
	Ailments.on = true
	var blasts := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return (node is Blast or node is Telegraph) and not node.is_queued_for_deletion())
	var place := func(way: Vector2) -> Bloated:
		for enemy: Draugr in level.enemies.duplicate():
			level.enemies.erase(enemy)
			level.awake.erase(enemy)
			enemy.queue_free()
		level.ambushes.clear()
		player.health = player.max_health()
		var bloated := level.spawn(Foes.of(&"bloated").scene(), player.ground + way) as Bloated
		level.wake(bloated)
		return bloated
	var wait := func(frames: int) -> void:
		for i: int in frames:
			await process_frame

	var big: Bloated = place.call(Vector2(600, 0))
	var plain_health := big.max_health
	big.make_elite(1)
	_expect("an elite of his kind is far tougher: %s, health x%.1f" % [big.elite_name, big.max_health / plain_health],
		big.elite_name.begins_with("Hulking") and big.max_health > plain_health * 4.0)
	var bloated: Bloated = place.call(Vector2(260, 0))
	var friend := level.spawn(Foes.of(&"draugr").scene(), bloated.ground + Vector2(60, 0))
	var far := level.spawn(Foes.of(&"draugr").scene(), bloated.ground + Vector2(0, 200))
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
	Ailments.on = false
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
		# Once he has raised the first, and not yet the second: after that he does not wait for it.
		boss._summons_left = 1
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


## What the fights of the lords gained: things that stand in the arena, stop lines and break; a turn at half health;
## and two blows on the floor at once, once he has called the dead.
func _check_boss_turns() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	var usual := HunterNumbers.health
	Balance.set_number(&"health", 300.0)
	var shown := func(kind: Variant) -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind) and not node.is_queued_for_deletion())
	var alone := func(lord: Boss) -> void:
		for enemy: Draugr in level.enemies.duplicate():
			if enemy != lord:
				level.enemies.erase(enemy)
				level.awake.erase(enemy)
				enemy.queue_free()
	var bare_floor := func() -> void:
		for cover: Cover in level.covers:
			var at := Array(level.map.props).find(cover.ground)
			if at >= 0:
				level.map.props.remove_at(at)
			cover.queue_free()
		level.covers.clear()
	var stand := func(kind: Cover.Kind, at: Vector2) -> Cover:
		var cover := Cover.create(kind, at, level.biome, 5)
		level.actors.add_child(cover)
		level.covers.append(cover)
		level.map.props.append(at)
		return cover
	var kinds_on := func(stage: int) -> Array:
		_main.start_map(stage, 11)
		await process_frame
		var kinds := {}
		for cover: Cover in level.covers:
			kinds[cover.kind] = true
		return kinds.keys()
	# What stands where.
	var seers: Array = await kinds_on.call(2)
	var gathered: Array = await kinds_on.call(3)
	var jarls: Array = await kinds_on.call(1)
	_expect("pillars stand in Hrodvar's hall, rune stones in Gullveig's, and all three kinds where they gather: %s %s %s" % [jarls, seers, gathered],
		jarls == [Cover.Kind.PILLAR] and seers == [Cover.Kind.STONE] and gathered.size() == 3)
	var home := level.map.boss_at()
	var gates := level.map.gates().map(func(gate: Vector2i) -> Vector2: return DungeonMap.to_ground(Vector2(gate)))
	var well_stood := func(cover: Cover) -> bool:
		return level.map.in_arena(DungeonMap.to_cell(cover.ground)) and Array(level.map.props).has(cover.ground) and cover.ground.distance_to(home) > 150.0 \
			and not gates.any(func(gate: Vector2) -> bool: return gate.distance_to(cover.ground) < StageBuilder.COVER_FROM_GATE)
	_expect("%d of them, each on the arena's floor and walked around, none at his feet and none by a gate" % level.covers.size(), level.covers.size() >= 3 and level.covers.all(well_stood))
	# A pillar stops a line, takes two blows, and is then no longer in anyone's way.
	var jarl := level.boss as Jarl
	alone.call(jarl)
	bare_floor.call()
	var pillar: Cover = stand.call(Cover.Kind.PILLAR, home + Vector2(0, 200))
	var stopped := level.line_to(home, home + Vector2(0, 400))
	var past := level.line_to(home, home + Vector2(120, 400))
	level.strike_covers(pillar.ground, 10.0)
	var cracked := pillar.is_standing() and pillar.blows_left == 1
	await _frames(30)
	level.strike_covers(pillar.ground, 10.0)
	_expect("a pillar stops a line that runs at it and no other, and falls at the second blow: %.0f" % stopped.distance_to(home),
		stopped.distance_to(home) < 200.0 and stopped.distance_to(home) > 120.0 and past == home + Vector2(120, 400) and cracked and not pillar.is_standing()
			and not Array(level.map.props).has(pillar.ground) and level.line_to(home, home + Vector2(0, 400)) == home + Vector2(0, 400))
	# Hrodvar: the turn, the burning splits, and the leap while his axe is in the air.
	level.wake(jarl)
	jarl.ground = home
	player.place(home + Vector2(0, 260))
	_expect("above half his health he has not turned, and in the first round he does not split the ground", not jarl.has_turned and not jarl.has_learned())
	jarl.health = jarl.max_health * 0.49
	await _frames(2)
	jarl._begin_attack(Jarl.Attack.QUAKE)
	var burning := 0
	for i: int in 260:
		player.health = player.max_health()
		# Out of the splits, so only their fire is counted.
		player.ground = home + Vector2(0, 260).rotated(TAU / 16.0)
		await process_frame
		alone.call(level.boss)
		if jarl._state == Draugr.State.CHASE:
			jarl._timer = 9.0
		burning += int(not shown.call(FireTrail).is_empty())
	_expect("under half he has turned, splits the ground in the first round too, and the splits burn for seconds: %d frames" % burning, jarl.has_turned and burning > 180)
	jarl.ground = home
	jarl._summons_left = 0
	jarl._state = Draugr.State.CHASE
	jarl._begin_attack(Jarl.Attack.THROW)
	var both := 0
	var unarmed := 0
	for i: int in 240:
		player.health = player.max_health()
		player.ground = home + Vector2(0, 260)
		await process_frame
		alone.call(level.boss)
		var leaps: bool = jarl._attack == Jarl.Attack.LEAP and jarl._state == Draugr.State.WINDUP
		both += int(leaps and not shown.call(ThrownAxe).is_empty() and not shown.call(Telegraph).is_empty())
		unarmed += int(leaps and jarl._pose() == Draugr.Pose.CLAW)
		if jarl._state == Draugr.State.CHASE:
			jarl._timer = 9.0
	_expect("once he has raised the second he leaps while his axe is in the air, empty-handed, and both are shown: %d frames" % both, both > 10 and unarmed > 10 and shown.call(ThrownAxe).is_empty())
	# Garm: his last charge ends in his jaws, his fire lasts once he has turned, and a brazier goes over.
	jarl.free()
	level.enemies = level.enemies.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy))
	level.awake = level.awake.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy))
	level.boss = level.spawn(Foes.bosses()[2].scene(), home) as Boss
	var garm := level.boss as Garm
	level.wake(garm)
	bare_floor.call()
	for waits: bool in [true, false]:
		garm.ground = home
		garm._state = Draugr.State.CHASE
		garm._summons_left = 1
		garm._charges_left = 1
		player.place(home + Vector2(0, 300))
		garm._begin_attack(Garm.Attack.CHARGE)
		var warned: bool = shown.call(Lane).size() == 1 and shown.call(Telegraph).size() == 1
		var hits := 0
		player.health = player.max_health()
		var last := player.health
		for i: int in 200:
			# Off the strip, and either where it ends or well away from there.
			player.ground = garm._bite_at + Vector2(70, 0) if waits else home + Vector2(220, 80)
			await process_frame
			alone.call(level.boss)
			hits += int(player.health < last)
			player.health = player.max_health()
			last = player.health
			# Until he has his breath back: after that he walks up to him, and his touch is another matter.
			if i > 30 and garm._state == Draugr.State.CHASE:
				break
		if waits:
			_expect("once he has called, his last charge shows a ring where it ends with its strip, and he bites whoever waits there: %d" % hits, warned and hits == 1)
		else:
			_expect("and nobody who keeps away from both: %d" % hits, hits == 0)
	var brazier: Cover = stand.call(Cover.Kind.BRAZIER, home + Vector2(0, 200))
	garm.health = garm.max_health * 0.49
	garm.ground = home
	garm._state = Draugr.State.CHASE
	garm._charges_left = 1
	player.place(home + Vector2(0, 300))
	await _frames(2)
	_expect("a brazier stops nothing", level.line_to(home, home + Vector2(0, 400)) == home + Vector2(0, 400))
	garm._begin_attack(Garm.Attack.CHARGE)
	var lit := 0
	for i: int in 330:
		player.ground = home + Vector2(260, 0)
		player.health = player.max_health()
		await process_frame
		alone.call(level.boss)
		if garm._state == Draugr.State.CHASE:
			garm._timer = 9.0
		lit += int(not shown.call(FireTrail).is_empty())
	_expect("under half the ground burns where he charged in the first round too, three times as long, and his charge puts a brazier over: %d frames" % lit,
		garm.has_turned and lit > 240 and not brazier.is_standing())
	garm.take_hit({&"physical": 1e9}, Vector2.ZERO)
	await _frames(2)
	_expect("and all of it goes out when he falls, the coals too", shown.call(FireTrail).is_empty())
	# Gullveig: a curse under him with her spears, a stone that stops one, and never where she was.
	if is_instance_valid(garm):
		garm.free()
	level.enemies = level.enemies.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy))
	level.awake = level.awake.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy))
	level.boss = level.spawn(Foes.bosses()[1].scene(), home) as Boss
	var seer := level.boss as Seer
	level.wake(seer)
	bare_floor.call()
	var stone: Cover = stand.call(Cover.Kind.STONE, home + Vector2(0, 200))
	seer.ground = home
	player.place(home + Vector2(0, 330))
	seer._summons_left = 2
	seer._begin_attack(Seer.Attack.SPEARS)
	var plain: bool = shown.call(Curse).is_empty()
	var short: float = seer._spear_ends[1].distance_to(home)
	for i: int in 150:
		player.ground = home + Vector2(0, 330)
		player.health = player.max_health()
		seer.ground = home
		await process_frame
		alone.call(level.boss)
		if seer._state == Draugr.State.CHASE:
			seer._timer = 9.0
	_expect("a spear thrown at him behind a stone ends at the stone, and cracks it: %.0f" % short, plain and short < 200.0 and stone.blows_left == 1 and stone.is_standing())
	seer._summons_left = 1
	seer._state = Draugr.State.CHASE
	seer._begin_attack(Seer.Attack.SPEARS)
	_expect("once she has called, a curse lies under him as she draws back for her spears", shown.call(Curse).size() == 1 and shown.call(Lane).size() >= 3)
	seer.health = seer.max_health * 0.49
	var stood := seer.ground
	var left := false
	for i: int in 200:
		player.ground = home + Vector2(0, 330)
		player.health = player.max_health()
		await process_frame
		alone.call(level.boss)
		left = left or seer.ground.distance_to(stood) > 100.0
		if seer._state == Draugr.State.CHASE:
			seer._timer = 9.0
	_expect("under half she is somewhere else after what she does, and then stands to fight again", seer.has_turned and left and seer._state == Draugr.State.CHASE)
	Balance.set_number(&"health", usual)
	await _close()


## Enemies only draw again when something about them changed, so check that it is noticed.
func _check_marks() -> void:
	await _open()
	var level := _main.level
	level.player.health = 1e9
	var drawn := [0]
	var draugr := level.spawn(Foes.of(&"draugr").scene(), level.player.ground + Vector2(30, 0))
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


## A hexer lays curses under the player from a distance.
func _check_hexer() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(6, 11)
	_expect("no hexers before the seventh map", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is Hexer))
	_main.start_map(7, 11)
	await process_frame
	var hexers := _mustered(&"ranged").filter(func(enemy: Draugr) -> bool: return enemy is Hexer)
	_expect("then those who shoot have them: %d" % hexers.size(), hexers.size() == StageBuilder.HEXERS_EACH
		and hexers.all(func(enemy: Draugr) -> bool: return not enemy.pack.any(func(other: Draugr) -> bool: return other is Wolf)))
	_arena(7)
	var curses := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return node is Curse and not node.is_queued_for_deletion())
	var home := level.map.boss_at()
	player.place(home + Vector2(0, 120))
	player._grace_left = 0.0
	player.health = player.max_health()
	var hexer := level.spawn(Foes.of(&"hexer").scene(), home + Vector2(0, -20)) as Hexer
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
		player.ground = from + Vector2(minf(Curse.RADIUS + 30.0, HunterNumbers.run_speed * STEP * i), 0)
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
	_arena(2)
	Ailments.on = true
	var kind := func(trait_name: StringName) -> int:
		for i: int in Foes.elites().size():
			if Foes.elites()[i].trait_name == trait_name:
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
		player.health = player.max_health()
		var elite := level.spawn(scene, player.ground + way)
		elite.make_elite(kind.call(trait_name))
		elite._speed = 0.0
		return elite
	var wait := func(frames: int) -> void:
		for i: int in frames:
			await process_frame

	var volatile: Draugr = place.call(&"bursts", Vector2(Draugr.VOLATILE_RADIUS - 20.0, 0), Foes.of(&"draugr").scene())
	var friend := level.spawn(Foes.of(&"draugr").scene(), volatile.ground + Vector2(60, 0))
	friend._speed = 0.0
	volatile.take_hit({&"physical": 1e6}, Vector2(200, 0))
	await wait.call(10)
	_expect("a Volatile elite warns before he bursts", blasts.call().size() == 1 and player.health == player.max_health() and is_instance_valid(friend))
	await wait.call(60)
	_expect("the blast hurts the player and no draugr beside it", player.health < player.max_health() and is_instance_valid(friend) and friend.health == friend.max_health and blasts.call().is_empty())
	friend.take_hit({&"physical": 1e6}, Vector2.ZERO)

	volatile = place.call(&"bursts", Vector2(Draugr.VOLATILE_RADIUS + 40.0, 0), Foes.of(&"draugr").scene())
	volatile.take_hit({&"physical": 1e6}, Vector2(200, 0))
	await wait.call(70)
	_expect("a step back is enough", player.health == player.max_health())

	volatile = place.call(&"bursts", Vector2(80, 0), Foes.of(&"draugr").scene())
	volatile.take_hit({&"ice": 1e6}, Vector2(200, 0))
	await wait.call(70)
	_expect("killed chilled, he does not burst", blasts.call().is_empty() and player.health == player.max_health())

	for scene: PackedScene in [Foes.of(&"draugr").scene(), Foes.of(&"wolf").scene()]:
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
	Ailments.on = false
	await _close()


## Each kind with a trick is explained once, the first time it wakes.
func _check_tips() -> void:
	await _open()
	var level := _main.level
	var hud := _main.hud
	_main.player._grace_left = 100.0
	_main.start_map(7, 11)
	await process_frame
	var plain := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy.tip_title == "Draugr")
	level.wake(plain[0])
	_expect("a plain draugr has a tip as the others have", hud._tips.size() == 1 and hud._tips[0][0] == "Draugr")
	_expect("a boss has none: his card says his own way", level.enemies.all(func(enemy: Draugr) -> bool: return not enemy is Boss or enemy.tip == ""))
	var kinds := {}
	for enemy: Draugr in level.enemies:
		if enemy.tip != "":
			kinds[enemy.tip_title] = enemy
	_expect("every kind with a trick has a tip: %s" % [kinds.keys()], ["Draugr", "Archers", "Bloated draugr", "Wolves", "Chanters", "Shield-bearers", "Hexers"].all(func(title: String) -> bool: return kinds.has(title)))
	for enemy: Draugr in kinds.values():
		level.wake(enemy)
	_expect("each is told once, however many wake", hud._tips.size() == kinds.size() and _main.player.inventory.saga.met.size() == kinds.size())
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


## The card of one he sees for the first time: it shows him though he has fallen since, it names what he does in rows, and
## the row that is marked is what he does on its stage.
## A kind he has never met fights him alone first: one of it stands forward, and the rest of the room sleeps until he
## falls, or a while has passed.
func _check_safe_first_meeting() -> void:
	await _open()
	var level := _main.level
	var met := _main.keep.met
	level.cards = false
	level.levels = false
	Build.set_deathless(true)
	Settings.auto_fire = false
	_main.start_map(4, 11)
	level.locks = true
	await _frames(30)
	var unmet := func(room: RoomPlan.Room) -> Array:
		var titles := []
		for foe: Draugr in level.foes_in(room):
			if foe.tip != "" and not met.has(foe.tip_title) and not titles.has(foe.tip_title):
				titles.append(foe.tip_title)
		return titles
	var awake_of := func(these: Array) -> int:
		return these.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and level.awake.has(foe)).size()
	# By a door, as he would come: dropped among them he would wake whom he bumps.
	var enter := func(room: RoomPlan.Room) -> void:
		_main.player.ground = DungeonMap.to_ground(Vector2(level.map.entries_of(room)[0]))
		await _frames(8)
	var clear := func(room: RoomPlan.Room) -> void:
		for wave: int in 6:
			if level.shut_room == null:
				return
			await _fell_room(room)
	met.clear()
	met.append("Draugr")
	var first := _next_fight()
	var new: Array = unmet.call(first)
	var inside := level.foes_in(first).size()
	await enter.call(first)
	var heralds := level._heralds.duplicate()
	var held := level._held.duplicate()
	_expect("one of each kind he has not met stands forward: %s, %d of %d" % [new, heralds.size(), inside],
		new.size() >= 1 and heralds.size() == new.size() and heralds.all(func(foe: Draugr) -> bool: return new.has(foe.tip_title) and foe.pack.is_empty() and level.is_in_room(first, foe.ground))
		and held.size() == inside - heralds.size() and held.size() >= 3)
	await _frames(int((Level.ENTRY_BREATH + 0.6) * 60.0))
	_expect("they wake, and the rest sleep on: %d and %d" % [awake_of.call(heralds), awake_of.call(held)], awake_of.call(heralds) == heralds.size() and awake_of.call(held) == 0)
	_expect("and he is told of them", new.all(func(title: String) -> bool: return met.has(title)))
	for foe: Variant in heralds:
		if is_instance_valid(foe):
			foe.take_hit({&"physical": 1e9}, Vector2.ZERO)
	await _frames(int((Level.STIR_AFTER + 1.5) * 60.0))
	_expect("when they have fallen the rest get up: %d of %d" % [awake_of.call(held), held.size()], awake_of.call(held) == held.size() and level.shut_room == first)
	await clear.call(first)
	# Left standing, a herald does not keep the others down for ever.
	met.clear()
	met.append("Draugr")
	var second := _next_fight()
	await enter.call(second)
	heralds = level._heralds.duplicate()
	held = level._held.duplicate()
	# Whatever befalls them in the meantime, they stand.
	for foe: Draugr in heralds:
		foe.max_health = 1e6
		foe.health = 1e6
	await _frames(int((Level.ENTRY_BREATH + Level.ALONE_FOR * 0.5) * 60.0))
	_expect("half the while in, they still sleep: %d heralds, %d of %d" % [heralds.size(), awake_of.call(held), held.size()], heralds.size() >= 1 and held.size() >= 3 and awake_of.call(held) == 0)
	await _frames(int((Level.ALONE_FOR * 0.5 + 1.0) * 60.0))
	_expect("after a while the rest get up though he stands: %d of %d" % [awake_of.call(held), held.size()], awake_of.call(held) == held.size() and heralds.any(func(foe: Variant) -> bool: return is_instance_valid(foe) and foe.health > 0.0))
	await clear.call(second)
	# Whom he knows, he meets as before.
	var third := _next_fight()
	for title: String in unmet.call(third):
		met.append(title)
	var known: Array = unmet.call(third)
	var all := level.foes_in(third)
	await enter.call(third)
	await _frames(int((Level.ENTRY_BREATH + 1.6) * 60.0))
	_expect("a room of kinds he knows wakes as one: %s, %d of %d" % [known, awake_of.call(all), all.size()], known.is_empty() and level.shut_room == third and level._heralds.is_empty() and level._held.is_empty() and awake_of.call(all) == all.size())
	Build.set_deathless(false)
	_close()


func _check_meet_card() -> void:
	await _open()
	var level := _main.level
	var card := _main.meet_view
	level.cards = true
	Build.set_deathless(true)
	_main.start_map(3, 11)
	await _frames(30)
	var muspel := level.spawn(Foes.of(&"muspel").scene(), _main.player.ground + Vector2(150, 40))
	level.wake(muspel)
	muspel.take_hit({&"physical": 100000.0}, Vector2.ZERO)
	await _frames(int(Main.MEET_WAIT * 60.0) + 20)
	_expect("one who fell the moment he was seen is shown on his card all the same: %s" % card.heading, not is_instance_valid(muspel) or muspel.health <= 0.0)
	_expect("and he stands on its stage", card.visible and paused and card.heading == "Sons of Muspel" and card._stage.shown is Muspel)
	_expect("a row for each thing he does, none marked, and he does it all by himself: %d" % card.rows(), card.rows() == Foes.titled("Sons of Muspel").does.size() and card.rows() == 3 and card.marked() == -1
		and card._stage._how == ShowStage.BY_HIMSELF and card.hint.contains("Arrows"))
	await _frames(int(MeetView.DEAF * 60.0) + 5)
	var down := InputEventAction.new()
	down.action = &"ui_down"
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(3)
	_expect("down marks the first row", card.marked() == 0)
	await _move_mouse(card._rows[2].get_global_rect().get_center(), Vector2.ZERO)
	_expect("the mouse marks the row it is over: %d" % card.marked(), card.marked() == 2)
	await _move_mouse(card._stage.get_global_rect().get_center(), Vector2.ZERO)
	_expect("and off the rows the mark stays where it was", card.marked() == 2 and card.visible)
	Input.action_press(&"move_up")
	var up := InputEventAction.new()
	up.action = &"move_up"
	up.pressed = true
	root.push_input(up, true)
	await process_frame
	Input.action_release(&"move_up")
	_expect("the keys he moves with step through them as the arrows do", card.marked() == 1)
	await _mouse(card._rows[0].get_global_rect().get_center(), true)
	await _mouse(card._rows[0].get_global_rect().get_center(), false)
	_expect("a tap on a row marks it, and the card stays", card.visible and card.marked() == 0)
	await _mouse(card._stage.get_global_rect().get_center(), true)
	await _mouse(card._stage.get_global_rect().get_center(), false)
	await _frames(3)
	_expect("a click anywhere else goes on", not card.visible and not paused)
	# One whose trick is what his death does.
	var bloated := level.spawn(Foes.of(&"bloated").scene(), _main.player.ground + Vector2(150, 40))
	level.wake(bloated)
	await _frames(int(Main.MEET_WAIT * 60.0) + 20)
	_expect("the bloated have two rows", card.visible and card.heading == "Bloated draugr" and card.rows() == 2)
	card.mark(1)
	var first_shown := card._stage.shown
	_expect("the marked row says how he is shown: he falls", card._stage._how == ShowStage.FALLS and first_shown is Bloated)
	await _frames(int((ShowStage.FALLS_AFTER + 0.5) * 60.0))
	_expect("on the stage he falls", not is_instance_valid(first_shown) or first_shown.health <= 0.0)
	await _frames(int((ShowStage.FALLEN_FOR - 0.2) * 60.0))
	_expect("and then it starts over with another", card._stage.shown is Bloated and card._stage.shown != first_shown and card._stage.shown.health > 0.0)
	_expect("nothing on the stage reached the hunter", _main.player.health == _main.player.max_health())
	card.go_on()
	await _frames(3)
	# A plain one who is an elite, on the card of his plain kind: the card shows the kind.
	var swift := level.spawn(Foes.of(&"draugr").scene(), _main.player.ground + Vector2(150, 40))
	swift.make_elite(0)
	_expect("an elite without a trait keeps the name of his kind", swift.tip_title == "Draugr" and ShowStage.likeness(swift).elite == -1)
	swift.make_elite(3)
	_expect("one with a trait is kept as the elite he is", swift.tip_title == "Volatile elites" and ShowStage.likeness(swift).elite == 3)
	Build.set_deathless(false)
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
	var bearers := _mustered(&"shields").filter(func(enemy: Draugr) -> bool: return enemy is ShieldBearer)
	_expect("then a shield wall has them: %d" % bearers.size(), bearers.size() == StageBuilder.SHIELDS_EACH
		and bearers.all(func(enemy: Draugr) -> bool: return not enemy.pack.any(func(other: Draugr) -> bool: return other is Wolf or other is Chanter)))
	_arena(6)
	var home := level.map.boss_at()
	player.place(home + Vector2(0, 300))
	player._grace_left = 100.0
	var bearer := level.spawn(Foes.of(&"shield_bearer").scene(), home) as ShieldBearer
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


## The third boss, who never waits alone: his charges and his snap can be walked out of, and he calls wolves.
func _check_garm() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	_main.start_map(3, 11)
	await process_frame
	_expect("Garm is the last to join the first three", level.coming.map(func(lord: Vector2i) -> int: return lord.x) == [1, 2] and Foes.bosses()[2].scene() == Foes.bosses()[level.coming[-1].x].scene())
	level.coming.clear()
	level.boss.free()
	level.enemies = level.enemies.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy))
	level.boss = level.spawn(Foes.bosses()[2].scene(), level.map.boss_at()) as Boss
	var garm := level.boss as Garm
	for enemy: Draugr in level.enemies.duplicate():
		if enemy != garm:
			level.enemies.erase(enemy)
			enemy.queue_free()
	var home := level.map.boss_at()
	var shown := func(kind: Variant) -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, kind) and not node.is_queued_for_deletion())
	level.wake(garm)
	# Both charges together take more than he begins with, and a death would stop the world before the second is over.
	var usual := HunterNumbers.health
	Balance.set_number(&"health", 300.0)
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
					player.ground = from + Vector2(minf(110.0, HunterNumbers.run_speed * STEP * i), 0)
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
	Balance.set_number(&"health", usual)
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
	_expect("his charge dies with him", shown.call(Lane).size() <= Foes.of(&"wolf").most_at_once and level.boss == null)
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
	_expect("later some packs have one: %d" % chanters.size(), chanters.size() >= 2 and chanters.all(func(enemy: Draugr) -> bool: return enemy.pack.filter(func(other: Draugr) -> bool: return other is Chanter).size() == 1 and not enemy.pack[0] is Wolf))
	_arena(5)
	var home := level.map.boss_at()
	player.place(home + Vector2(0, 300))
	player._grace_left = 100.0
	var chanter := level.spawn(Foes.of(&"chanter").scene(), home) as Chanter
	var near := level.spawn(Foes.of(&"draugr").scene(), home + Vector2(100, 0))
	var far := level.spawn(Foes.of(&"draugr").scene(), home + Vector2(Chanter.REACH_OF_CHANT + 200.0, 0))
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
	var wolf_pack := _mustered(&"wolves")
	_expect("later a pack of wolves is wolves only, and smaller: %d" % wolf_pack.size(), mixed.is_empty() and wolf_pack.size() >= 4 and wolf_pack.size() < StageNumbers.pack + StageNumbers.round_pack + 5 and wolf_pack.all(func(enemy: Draugr) -> bool: return enemy is Wolf))
	var elite := level.enemies.filter(func(enemy: Draugr) -> bool: return enemy is Wolf and enemy.elite_name != "")
	_expect("their leader is a wolf too", elite.is_empty() or (elite[0] as Draugr).elite_name.ends_with(Foes.of(&"wolf").spoken))
	_arena(4)
	var home := level.map.boss_at()
	var lanes := func() -> Array:
		return level.actors.get_children().filter(func(node: Node) -> bool: return node is Lane and not node.is_queued_for_deletion())
	for step_aside: bool in [false, true]:
		player.place(home)
		player.health = player.max_health()
		var wolf := level.spawn(Foes.of(&"wolf").scene(), home + Vector2(190, 0)) as Wolf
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
					player.ground = home + Vector2(0, minf(70.0, HunterNumbers.run_speed * crouched))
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
	var hunter := level.spawn(Foes.of(&"wolf").scene(), home + Vector2(-300, 200)) as Wolf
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
		level.wake(level.spawn(Foes.of(&"wolf").scene(), home + Vector2.from_angle(TAU * i / 12.0) * 200.0))
	var most := 0
	var gaps := 0.0
	var counted := 0
	for i: int in 360:
		await process_frame
		player.health = player.max_health()
		most = maxi(most, level.striking(&"wolf"))
		for enemy: Draugr in level.enemies:
			if (enemy as Wolf)._state == Draugr.State.CHASE:
				gaps += enemy.ground.distance_to(player.ground)
				counted += 1
	_expect("few wolves leap at once: %d" % most, most > 0 and most <= Foes.of(&"wolf").most_at_once)
	_expect("the rest run around him at a distance: %.0f" % (gaps / counted), gaps / counted > 140.0 and gaps / counted < 230.0)
	var killed: Wolf = level.enemies[0]
	killed._crouch()
	killed.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	var corpses := level.actors.get_children().filter(func(node: Node) -> bool: return node is Corpse)
	_expect("a dead wolf leaves a body and no warning", corpses.size() >= 4 and lanes.call().size() <= Foes.of(&"wolf").most_at_once)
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
			# Standing still may have killed him. He is put back on his feet, so time must run again too.
			level.hit_stop.cancel()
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
	await _frames(60)
	_expect("nothing is left on the ground", shown.call(Curse).is_empty() and shown.call(Arrow).is_empty() and shown.call(Lane).is_empty())
	seer._state = Draugr.State.CHASE
	seer._blink_wait = 0.0
	# Nearer than this she would swing her staff.
	seer._sweep_wait = 99.0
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
		var archer := level.spawn(Foes.of(&"archer").scene(), player.ground + way) as Archer
		archer._reload_left = 0.0
		level.wake(archer)
		return archer
	_main.start_map(1, 11)
	await process_frame
	_expect("no archers on the first map", not level.enemies.any(func(enemy: Draugr) -> bool: return enemy is Archer))
	_main.start_map(2, 11)
	await process_frame
	var pack := _mustered(&"ranged")
	_expect("two in a group of those who shoot on the second", pack.filter(func(enemy: Draugr) -> bool: return enemy is Archer).size() == 2)

	# He stands still.
	_arena(2)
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
		player.ground = from + way.orthogonal() * minf(45.0, HunterNumbers.run_speed * STEP * i)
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
		most = maxi(most, level.striking(&"archer"))
	_expect("few take aim at once: %d" % most, most > 0 and most <= Foes.of(&"archer").most_at_once)
	await _close()


## Kills fill a bar, a full bar is a level, and a level stops the fight for a choice of three small rises.
func _check_levels() -> void:
	await _open()
	_arena(3)
	await process_frame
	var level := _main.level
	var player := _main.player
	var growth := player.inventory.growth
	level.levels = true
	level.shard_luck = 100.0
	_main.ceremonies = true
	var kill := func() -> void:
		var foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(260, 0))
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
	_expect("a rise's card is a sports card and a side weapon's a new glossy one", range(view.offers().size()).all(func(i: int) -> bool:
		return (view.card(i) as DealtCard).suit == (DealtCard.Suit.WEAPON if Growth.is_side(view.offers()[i]) else DealtCard.Suit.RISE)))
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
	player.inventory.new_run()
	_expect("a new hunt starts at level 1 with nothing", player.inventory.growth.level() == 1 and player.inventory.growth.taken.is_empty() and player.inventory.artifacts.held.is_empty()
		# The artifact he held when the damage was measured may have been one that lowers it: the bare 100 is the floor.
		and player.inventory.stat(&"damage", 100.0) <= maxf(damage_before, 100.0))
	level.levels = false
	await _close()


## Each place is a realm with dead of its own, and he is told so once a run.
func _check_realms() -> void:
	await _open()
	var told := func(realm: Biome.Kind) -> int:
		return _main.hud._messages.filter(func(message: Array) -> bool: return (message[0] as String).begins_with(Lore.LINES[realm][0])).size()
	var names := {}
	for realm: Biome.Kind in [Biome.Kind.FORGE, Biome.Kind.ICE, Biome.Kind.BARROW]:
		_main.hud._messages.clear()
		_main.start_map(7, 11, realm)
		await process_frame
		var here := {}
		for role: StringName in [&"ranged", &"bloated", &"wolves"]:
			_mustered(role)
		for enemy: Draugr in _main.level.enemies:
			here[enemy.spoken_name()] = true
		names[realm] = [here.has(Lore.a(Lore.FOLK[realm])), here.has(Lore.a("%s Archer" % Lore.FOLK[realm])), here.has(Lore.a("Bloated %s" % Lore.FOLK[realm])), here.has("a Fenris Whelp"), told.call(realm)]
	_expect("the forge, the ice and the barrow each have dead of their own name, and say whose they are: %s" % [names.values()],
		names.values().map(func(seen: Array) -> Array: return seen.slice(0, 4)) == [[true, true, true, true], [true, true, true, true], [true, true, true, true]]
		# The barrow he was told of when the run began.
		and names.values().map(func(seen: Array) -> int: return seen[4]) == [1, 1, 0])
	_main.hud._messages.clear()
	_main.start_map(8, 12, Biome.Kind.ICE)
	await process_frame
	var told_twice: int = told.call(Biome.Kind.ICE)
	_main.hud._messages.clear()
	_main.start_map(1, 13, Biome.Kind.ICE)
	await process_frame
	_expect("a place is named once a run, and again on the next: %d then %d" % [told_twice, told.call(Biome.Kind.ICE)], told_twice == 0 and told.call(Biome.Kind.ICE) == 1)
	await _close()


## With auto attack on in the settings, his skills go off by themselves at the nearest enemy.
func _check_auto_fire() -> void:
	await _open()
	_arena(2)
	await process_frame
	var level := _main.level
	var player := _main.player
	player._grace_left = 100.0
	var mark := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(Casting.AUTO_RANGE - 120.0, 0))
	mark._speed = 0.0
	mark.max_health = 1e6
	mark.health = 1e6
	for frame: int in 40:
		await process_frame
	var idle: bool = mark.health == mark.max_health and player.casting.cooldowns[0] == 0.0
	Settings.auto_fire = true
	for frame: int in 60:
		await process_frame
	var struck: bool = mark.health < mark.max_health
	mark.ground = player.ground + Vector2(Casting.AUTO_RANGE + 200.0, 0)
	mark.position = Iso.to_screen(mark.ground)
	for frame: int in 120:
		await process_frame
	var left: float = mark.health
	for frame: int in 60:
		await process_frame
	Settings.auto_fire = false
	var lord := level.spawn(Foes.bosses()[0].scene(), player.ground + Vector2(0, 150)) as Boss
	lord._speed = 0.0
	level.boss = lord
	level.awake.append(lord)
	player.casting._auto_casts = 0
	var first_mark := player.casting.auto_mark(mark, 2000.0)
	player.casting._auto_casts = 1
	var second_mark := player.casting.auto_mark(mark, 2000.0)
	var out_of_reach := player.casting.auto_mark(mark, 60.0)
	level.awake.erase(lord)
	var asleep_mark := player.casting.auto_mark(mark, 2000.0)
	level.boss = null
	level.enemies.erase(lord)
	lord.queue_free()
	player.casting._auto_casts = 0
	_expect("with the boss in the fight, in reach and in sight, every second blow of his own hand is at the boss; asleep or out of reach, none is",
		[first_mark, second_mark, out_of_reach, asleep_mark] == [mark, lord, null, mark])
	var slam := SkillSpec.new()
	slam.rune = RuneLibrary.find(&"jotunn")
	slam.radius = 100.0
	_expect("with auto attack off he waits for a key, with it on he strikes the nearest enemy by himself, and none too far off: %s %s %s" % [idle, struck, mark.health == left],
		idle and struck and mark.health == left)
	_expect("a slam waits until it would land: %d" % roundi(Casting.auto_reach(slam)), Casting.auto_reach(slam) == Casting.AUTO_SLAM + 80.0 and Casting.auto_reach(player.casting.skills[0]) == Casting.AUTO_RANGE)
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
	var hunt: int = Pointer.kind
	paused = true
	for frame: int in 3:
		await process_frame
	var held: int = Pointer.kind
	paused = false
	_expect("the aiming ring in a hunt, the arrowhead while it is paused: %s" % [[hunt, held]],
		[hunt, held] == [Pointer.Kind.AIM, Pointer.Kind.ARROW])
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
		and Casting.ACTIONS.size() == 1 and not rows.any(func(row: Button) -> bool: return row.text.contains("rune")))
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


## In a bare run a boss's blow shows for less long: 30% less for one of his body, half for one that reaches far.
func _check_windups() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	player.casting.skills.clear()
	Build.set_deathless(true)
	var shown: Array[float] = []
	for scene: PackedScene in [Foes.bosses()[0].scene(), Foes.bosses()[1].scene(), Foes.bosses()[2].scene()]:
		var boss: Boss = level.spawn(scene, player.ground + Vector2(100, 0))
		for attack: int in {0: [0, 1, 2, 3], 1: [0, 1, 2, 3], 2: [0, 1]}[Foes.bosses().find_custom(func(foe: Foe) -> bool: return foe.scene() == scene)]:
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
	Build.set_deathless(false)
	await _frames(3)


## The spearman thrusts down a strip he shows first: it hurts who stays in it, not who steps aside or dodges.
func _check_spearman() -> void:
	await _open()
	var level := _main.level
	var player := _main.player
	var of_nine := range(9).map(func(index: int) -> PackedScene: return StageBuilder.new(level).kind_at(index, &"horde"))
	var of_five := range(5).map(func(index: int) -> PackedScene: return StageBuilder.new(level).kind_at(index, &"horde"))
	_expect("a group of the first stage has claws, spears and leapers, a small one too", [of_nine.count(Foes.of(&"draugr").scene()), of_nine.count(Foes.of(&"spearman").scene()), of_nine.count(Foes.of(&"leaper").scene())] == [4, 3, 2]
		and [of_five.count(Foes.of(&"draugr").scene()), of_five.count(Foes.of(&"spearman").scene()), of_five.count(Foes.of(&"leaper").scene())] == [3, 1, 1])
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	player.casting.skills.clear()
	var results: Array = []
	for how: String in ["stays", "steps", "dodges"]:
		player._grace_left = 0.0
		player._dodge_left = 0.0
		player.health = player.max_health()
		var stood := player.ground
		var man: Spearman = level.spawn(Foes.of(&"spearman").scene(), stood + Vector2(125, 0))
		man._rest = 0.0
		level.wake(man)
		for frame: int in 60:
			await process_frame
			if man.is_striking():
				break
		var warned: bool = man.is_striking() and is_instance_valid(man._lane)
		if how == "steps":
			player.place(stood + Vector2(0, 45))
		var hurt_early := false
		for frame: int in 60:
			if how == "dodges":
				player._dodge_left = 0.05
				player.ground = stood
			await process_frame
			if not man.is_striking():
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
	var last: Spearman = level.spawn(Foes.of(&"spearman").scene(), player.ground + Vector2(125, 0))
	last._rest = 0.0
	level.wake(last)
	for frame: int in 60:
		await process_frame
		if last.is_striking():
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
	for scene: PackedScene in [Foes.of(&"draugr").scene(), Foes.of(&"wolf").scene(), Foes.bosses()[0].scene()]:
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
	await _open()
	var level := _main.level
	var player := _main.player
	var of_nine := func() -> Array: return range(9).map(func(index: int) -> PackedScene: return StageBuilder.new(level).kind_at(index, &"horde"))
	var in_barrow: int = of_nine.call().count(Foes.of(&"muspel").scene())
	_main._start_bare_stage(3)
	var in_ice: int = of_nine.call().count(Foes.of(&"muspel").scene())
	_main._start_bare_stage(2)
	await process_frame
	_expect("sons of Muspel walk the forges and nowhere else", [in_barrow, in_ice] == [0, 0] and of_nine.call().count(Foes.of(&"muspel").scene()) >= 1 and level.enemies.any(func(one: Draugr) -> bool: return one.kind == &"muspel"))
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	level.ambushes.clear()
	for old: Mire in level.mires:
		old.queue_free()
	level.mires.clear()
	player.casting.skills.clear()
	var stood := player.ground
	var fires := func() -> Array: return level.actors.get_children().filter(func(node: Node) -> bool: return node is FireTrail and not node.is_queued_for_deletion())
	var results: Array = []
	for how: String in ["stays", "backs", "behind", "dodges"]:
		player._grace_left = 0.0
		player._dodge_left = 0.0
		player.health = player.max_health()
		player.place(stood)
		var man: Muspel = level.spawn(Foes.of(&"muspel").scene(), stood + Vector2(80, 0))
		man._rest = 0.0
		level.wake(man)
		for frame: int in 60:
			await process_frame
			if man.is_striking():
				break
		var warned := man.is_striking() and is_instance_valid(man._slice)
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
			if not man.is_striking():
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
	var one: Muspel = level.spawn(Foes.of(&"muspel").scene(), stood + Vector2(80, 0))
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
		if one.is_striking():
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
	for depth: int in [1, 2, 3]:
		level.depth = depth
		var leapers := 0
		for index: int in StageBuilder.new(level).leapers_in_pack() + 4:
			leapers += int(StageBuilder.new(level).kind_at(index, &"horde") == Foes.of(&"leaper").scene() and StageBuilder.new(level).kind_at(index, &"ranged") != Foes.of(&"leaper").scene())
		kinds.append(leapers == StageBuilder.new(level).leapers_in_pack())
	level.depth = 2
	_expect("as many leapers in a pack as the stage has: one at first, two from the third: %s" % [kinds], kinds == [true, true, true] and StageBuilder.new(level).leapers_in_pack() == 1)
	_arena(2)
	var results: Array = []
	for stay: bool in [true, false]:
		player._grace_left = 0.0
		player.health = player.max_health()
		var leaper: Leaper = level.spawn(Foes.of(&"leaper").scene(), player.ground + Vector2(240, 0))
		leaper._rest = 0.0
		level.wake(leaper)
		for frame: int in 120:
			await process_frame
			if leaper.is_striking():
				break
		var warned: bool = leaper.is_striking() and is_instance_valid(leaper._ring)
		var stood := player.ground
		if not stay:
			player.ground += Vector2(0, 140)
			player.position = Iso.to_screen(player.ground)
		for frame: int in 120:
			await process_frame
			if not leaper.is_striking():
				break
		results.append([warned, leaper.ground.distance_to(stood) < 12.0, player.health < player.max_health()])
		leaper.queue_free()
		level.enemies.erase(leaper)
		level.awake.erase(leaper)
		await process_frame
	_expect("it shows a ring, lands where he stood and hurts him there; a step aside and it hits nothing: %s" % [results],
		results == [[true, true, true], [true, true, false]])
	var near: Leaper = level.spawn(Foes.of(&"leaper").scene(), player.ground + Vector2(60, 0))
	near._rest = 0.0
	near._speed = 0.0
	level.wake(near)
	for frame: int in 30:
		await process_frame
	_expect("up close it does not jump", not near.is_striking() and near.kind_name.ends_with("Leaper"))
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
	_expect("a warlock stands with those who shoot, from the third stage", _mustered(&"ranged").any(func(enemy: Draugr) -> bool: return enemy is Warlock))
	for enemy: Draugr in level.enemies.duplicate():
		enemy.queue_free()
	level.enemies.clear()
	level.awake.clear()
	player._grace_left = 1000.0
	_open_floor(12)
	var archer: Archer = level.spawn(Foes.of(&"archer").scene(), player.ground + Vector2(300, 0))
	archer._speed = 0.0
	player._velocity = Vector2(0, 200)
	var ahead := archer.aim_point()
	player._velocity = Vector2.ZERO
	_expect("an archer aims ahead of a running hunter and straight at a standing one: %s" % [ahead - player.ground],
		ahead.y > player.ground.y + 60.0 and is_equal_approx(ahead.x, player.ground.x) and archer.aim_point().is_equal_approx(player.ground))
	var arrows := func() -> int: return level.get_children().filter(func(node: Node) -> bool: return node is Arrow).size() + level.find_children("*", "Arrow", true, false).size()
	var shots: Array[int] = []
	for depth: int in [Archer.VOLLEY_FROM - 1, Archer.VOLLEY_FROM]:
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
	_expect("one arrow a draw on the first stages, two from the third: %s" % [shots], shots == [1, 2])
	archer.queue_free()
	level.enemies.erase(archer)
	level.awake.erase(archer)
	var warlock: Warlock = level.spawn(Foes.of(&"warlock").scene(), player.ground + Vector2(260, 0))
	warlock._speed = 0.0
	var hurt := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(200, 80))
	hurt._speed = 0.0
	hurt.damage = 0.0
	var far := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(260 + Warlock.MEND_REACH + 80.0, 0))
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
	_main.start_map(2, 11)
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
	var far := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(260, 0))
	far.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	var elite := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(260, 40))
	elite.make_elite(0)
	elite.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	for frame: int in 30:
		await process_frame
	var shards: Array = of_kind.call(ExpShard)
	_expect("a kill far off gives nothing yet and leaves a shard, an elite's worth more: %s" % [shards.map(func(shard: ExpShard) -> int: return shard.worth)],
		growth.xp == xp_before and growth.level() == level_before and shards.map(func(shard: ExpShard) -> int: return shard.worth) == [Growth.KILL, Growth.ELITE])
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
	_expect("a boss's shard is worth the most", boss_shards.size() == 1 and (boss_shards[0] as ExpShard).worth == Growth.BOSS)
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
		level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(400, 0)).take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	var left: int = of_kind.call(ExpShard).size()
	var named := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(400, 40))
	named.make_elite(0)
	named.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	level.shard_luck = 100.0
	level.spawn(Foes.of(&"chanter").scene(), player.ground + Vector2(400, 80)).take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	var worths := {}
	for shard: ExpShard in of_kind.call(ExpShard):
		worths[shard.worth] = shard.color()
	_expect("one kill in five leaves a shard, a named one always, and each worth has its color: %d of %d, %s" % [left, many, worths.keys()],
		left > many * Growth.odds(Growth.KILL) * 0.6 and left < many * Growth.odds(Growth.KILL) * 1.4 and of_kind.call(ExpShard).size() == left + 2
		and worths.keys() == [Growth.KILL, Growth.ELITE, Growth.RARE] and worths.values().all(func(color: Color) -> bool: return worths.values().count(color) == 1))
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
	_main.start_map(2, 11)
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
		var elite := level.spawn(Foes.of(&"draugr").scene(), player.ground)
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
	var plain := level.spawn(Foes.of(&"draugr").scene(), player.ground)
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
	_expect("no clock as the game ships", not _main.level.is_timed())
	Balance.set_number(&"minutes", 5.0)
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
	_expect("a map starts with five minutes and they run: %s" % _main.hud.clock_words(), level.is_timed() and _main.hud.clock_words() == "4:59" and not _main.hud.is_clock_red())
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
	_main.start_map(2, 11)
	await process_frame
	level = _main.level
	level.time_left = 5.0
	level.boss.take_hit({&"physical": 1e9}, Vector2.ZERO, Vector2.RIGHT)
	for frame: int in 420:
		await process_frame
	_expect("with the boss down the clock stops and he lives", not level.is_timed() and not _main.player.is_dead() and level.time_left > 4.0)
	Balance.set_number(&"minutes", 0.0)
	await _close()


## Every chest offers three and he takes one, or none.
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
	var chest: Chest = level.actors.get_children().filter(func(node: Node) -> bool: return node is Chest)[0]
	player.place(chest.ground + Vector2(400, 0))
	chest._burst_open()
	await process_frame
	_expect("a chest offers three to take one of: %s" % [view._prizes.map(func(prize: Loot) -> String: return prize.title())], view.visible and paused and view._prizes.size() == 3)
	view._age = view.shown_after()
	# Up from the first prize is "Leave them all", as every list goes round.
	view._cursor = 0
	await _press(&"ui_up")
	_expect("up from the first prize goes round to the way out under them", view._cursor == view._prizes.size())
	view.leave()
	await process_frame
	_expect("he may leave them all: nothing is taken and the fight goes on", not view.visible and not paused and bag.artifacts.held.is_empty())
	_main.ceremonies = false
	await _close()


## What a fallen boss leaves is a choice of three supports under his own name, once his death has had its moment.
func _check_boss_pick() -> void:
	await _open()
	_main.start_map(2, 11)
	await process_frame
	var level := _main.level
	var player := _main.player
	var bag := player.inventory
	var view := _main.hoard_view
	_main.ceremonies = true
	player._grace_left = 100000.0
	var fallen := level.boss.short_name
	player.place(level.map.start_at())
	level.boss.take_hit({&"physical": 1e9}, Vector2.RIGHT)
	await process_frame
	_expect("his death has its moment first: the fight is not stopped at once", not view.visible and not paused and level.picks_wait())
	await _until_shown(view)
	_expect("then he lays out three supports under his name, each of which would open a socket: %s" % view.choice.title,
		view.visible and paused and view.is_boss() and view.choice.title == "%s's spoils" % fallen and view._prizes.size() == Loot.RUNE_CHOICES
		and view._prizes.all(func(prize: Loot) -> bool: return prize.kind == Loot.Kind.RUNE and not prize.rune.is_skill() and prize.rune.supports(bag.bracer.main_rune()) and bag.opens_socket(prize.rune) and bag.rune_fate(prize.rune).begins_with("Opens a new socket")))
	var his_bracer := HoardView.bracer_lines(bag.bracer)
	var his_stats := HoardView.stat_lines(bag, player.health)
	_expect("beside the three stand his bracer, main rune first, and his numbers: %s; %s" % [his_bracer.map(func(line: Array) -> String: return line[1]), his_stats.map(func(line: Array) -> String: return "%s %s" % line)],
		his_bracer.size() == bag.bracer.socket_count and his_bracer[0][0] == bag.bracer.main_rune() and String(his_bracer[0][1]).begins_with("Main rune")
		and his_stats.size() == 7 and his_stats[0] == ["Health", "%d / %d" % [ceili(player.health), roundi(player.max_health())]] and his_stats[1] == ["Attack power", "%d" % roundi(bag.bracer.power())])
	view._age = view.shown_after()
	var fed := view._prizes[1].rune
	view.take(1)
	await process_frame
	_expect("the one he takes opens its own socket on his arm, in light, and feeds his skill: %s" % fed.title,
		not view.visible and not paused and bag.bracer.socket_count == 2 and bag.bracer.supports() == ([fed] as Array[Rune])
		and level.actors.get_children().any(func(node: Node) -> bool: return node is Awakening) and _main.hud._card.is_shown())
	await _frames(2)
	_expect("taken, the hunt goes on and the way on is open, with no choice left to come", level._boss_pick_in <= 0.0 and not level.picks_wait())
	level.boss = null
	_main.start_map(3, 11)
	await process_frame
	_expect("a new map forgets a hoard that was still to come", _main.level._boss_pick_in <= 0.0)
	# An artifact taken from a pick is his at once, replaces nothing, and is not offered again.
	var bracer_before := bag.bracer
	var relics := level.relic_prizes(Vector2.ZERO, false)
	_main._offer(Choice.new(bag, relics, player.ground, "", false))
	await process_frame
	view._age = view.shown_after()
	var said := view.compare_words(relics[0])
	view.hide()
	view.choice.take(relics[0])
	await process_frame
	_expect("an artifact taken from a pick is his at once, replaces nothing, and no later pick offers it: %s" % [bag.artifacts.held],
		bag.artifacts.held == ([relics[0].artifact] as Array[StringName]) and bag.bracer == bracer_before and said.contains("replaces nothing")
		and bag.bracer.boons.size() > 0 and range(20).all(func(i: int) -> bool: return level.relic_prizes(Vector2(i * 40.0, 0.0), false).all(func(prize: Loot) -> bool: return prize.artifact != relics[0].artifact)))
	Balance.set_number(&"minutes", 5.0)
	var before_glass := level.stage_time()
	bag.artifacts.held.append(&"hourglass")
	var with_glass := level.stage_time()
	bag.artifacts.held.erase(&"hourglass")
	Balance.set_number(&"minutes", 0.0)
	_expect("Skuld's Hourglass makes a stage's clock run 45 seconds longer", with_glass == before_glass + 45.0)
	_expect("on the game screen the picture under the pointer is found, and says its name and what it gives; beside the pictures nothing is said",
		Hud.artifact_index(Hud.artifact_rect(1).get_center(), 2) == 1 and Hud.artifact_index(Hud.artifact_rect(1).get_center(), 1) == -1
		and Hud.artifact_index(Hud.artifact_rect(0).position - Vector2(4, 4), 3) == -1 and Hud.artifact_index(Hud.artifact_rect(14).get_center(), 15) == 14
		and Hud.artifact_words(&"gungnir") == ([Artifacts.title(&"gungnir"), Artifacts.says(&"gungnir")] as Array[String]) and Artifacts.says(&"gungnir") != "")
	_main.ceremonies = false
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
	var stood := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(90, 0))
	stood.set_process(false)
	stood.max_health = 1000.0
	stood.health = 1000.0
	var side_had := player.casting.side_skills.size() == 1 and player.casting.skills.is_empty() and player.casting.side_skills[0].rune.id == &"storm"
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
		Growth.is_side(last) and Growth.side_rune(last).id != &"mjolnir" and not view.visible and growth.sides() == ([Growth.kind(last)] as Array[int])
		and player.casting.side_skills.size() == 1 and player.casting.side_skills[0].rune.id == Growth.side_rune(last).id and player.casting.skills.size() == 1)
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
	var wait_before := player.casting.side_skills[0].cooldown
	_main.ceremonies = false
	_main._offer(Choice.new(player.inventory, [Loot.of_artifact(&"whetstone")] as Array[Loot], player.ground))
	await process_frame
	_expect("a chest opened evolves his ripe side weapon: %s, ready sooner" % growth.side_title(Growth.SIDE_BASE + 3),
		growth.is_evolved(Growth.SIDE_BASE + 3) and player.casting.side_skills.size() == 1 and player.casting.side_skills[0].cooldown < wait_before and _main.hud._messages.any(func(line: Variant) -> bool: return str(line).contains("evolves")))
	await _close()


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
	bag.changed.emit()
	var support := RuneLibrary.find(&"splinter")
	var skill := RuneLibrary.find(&"nifl")
	var three: Array[Loot] = [Loot.of_artifact(&"hide"), Loot.of_rune(skill), Loot.of_rune(support)]
	_main._offer(Choice.new(bag, three, player.ground, "", false))
	view._age = view.shown_after()
	await process_frame
	var support_words := view.compare_words(view._prizes[view._prizes.find(three[2])])
	var skill_words := view.compare_words(view._prizes[view._prizes.find(three[1])])
	_expect("the pick says what each rune would do: %s / %s" % [bag.rune_fate(support), bag.rune_fate(skill)],
		support_words.contains("Support rune") and support_words.contains(three[2].rune.description) and support_words.contains("Goes into an empty socket and feeds %s" % bag.bracer.main_rune().title)
		and skill_words.contains("Skill rune") and skill_words.contains("Taking it destroys"))
	view.take(view._prizes.find(three[2]))
	await process_frame
	_expect("a support he can use goes straight into the bracer and feeds his skill", bag.bracer.sockets.has(support) and player.casting.skills.size() == 1 and player.casting.skills[0].supports.has(support) and not paused)
	var second: Array[Loot] = [Loot.of_artifact(&"hide"), Loot.of_rune(skill), Loot.of_rune(support)]
	_main._offer(Choice.new(bag, second, player.ground, "", false))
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
		idle_right and not support.supports(skill) and bag.bracer.main_rune() == skill and bag.find_rune(cast_before.id) == null and player.casting.skills.size() == 1 and player.casting.skills[0].rune == skill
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
	var third: Array[Loot] = [Loot.of_artifact(&"hide"), Loot.of_artifact(&"mask"), Loot.of_rune(haste)]
	_main._offer(Choice.new(bag, third, player.ground, "", false))
	view._age = view.shown_after()
	await process_frame
	var fate := bag.rune_fate(haste)
	view.take(view._prizes.find(third[2]))
	await process_frame
	var asked := view.visible and view.is_swapping() and paused and bag.find_rune(&"haste") == null and view.swap_choices() == bag.bracer.supports() and view.swap_choices().size() == Bracer.MOST_SUPPORTS
	var sockets_then := bag.bracer.sockets.duplicate()
	var plain := HoardView.stat_lines(bag, player.health)
	var swapped := HoardView.stat_lines(bag.tried(third[2], view.swap_choices()[0]), player.health)
	_expect("while he chooses which support to give up, his numbers show the swap under the cursor, and trying it leaves his bracer as it was: attack power %s to %s" % [plain[1][1], swapped[1][1]],
		view.previewed() == third[2] and view.given_up() == view.swap_choices()[view._cursor] and swapped != plain
		and HoardView.stat_lines(bag.tried(third[2]), player.health) == plain and bag.bracer.sockets == sockets_then)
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
		and bag.bracer.sockets.has(support) and player.casting.skills[0].supports.has(haste))
	_main.ceremonies = false
	await _close()


## The paper-cutout look: on as the game comes, every body one piece of cut paper, and a switch that turns it off.
func _check_paper_look() -> void:
	var was := Paper.on
	Paper.set_on(false)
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
	player.casting.cast(0)
	for frame: int in 30:
		await process_frame
	_expect("wrapped in paper he still casts and walks: nothing of him was lost", player.casting.skills.size() == 1 and is_instance_valid(player.camera) and not player.is_dead())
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
	Paper.set_on(false)
	_main.start_map(4, 11)
	await process_frame
	_expect("switched off, enemies of the next stage are as they were drawn before", _main.level.enemies.all(func(enemy: Draugr) -> bool: return not wrapped.call(enemy)))
	Paper.set_on(was)
	await _close()


## An enemy's body on his hurts, once a second for each enemy; one that sleeps or stands apart does not.
func _check_mud() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	# As shipped a stage has mud, away from his start and out of the boss's arena; the same map is the same without it.
	Balance.set_number(&"patches", 6)
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	var laid := level.mires.size()
	var far := level.mires.all(func(mire: Mire) -> bool: return level.map.room_at(DungeonMap.to_cell(mire.ground)).kind == RoomPlan.Kind.FIGHT)
	var first_pack: Vector2 = level.enemies[0].ground
	var others := level.enemies.size()
	Balance.set_number(&"patches", 0)
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	_expect("a stage has mud, never at his start nor in the boss's arena, and none when it is turned off; the dead stand where they stood: %d patches" % laid,
		laid >= 3 and laid <= 6 and far and level.mires.is_empty() and level.enemies[0].ground == first_pack and level.enemies.size() == others)
	# Its tiles are the floor's own, never a wall or the arena.
	Balance.set_number(&"patches", 6)
	_main.start_map(1, 5)
	await process_frame
	_expect("mud covers whole tiles of open floor", level.mires.all(func(one: Mire) -> bool:
		var middle := DungeonMap.to_cell(one.ground)
		return one.tiles.size() >= 5 and one.tiles.all(func(tile: Vector2i) -> bool: return level.map.is_floor(middle + tile) and not level.map.in_arena(middle + tile) and one.holds(DungeonMap.to_ground(Vector2(middle + tile))))))
	# Lava that is drawn over mud would burn him, or not, by which of them was laid first.
	Balance.set_number(&"patches", 12)
	var mixed := 0
	var touching := 0
	for map_seed: int in 12:
		_main.start_map(1, map_seed, Bare.BIOMES[map_seed % 3])
		for one: Mire in level.mires:
			for other: Mire in level.mires:
				var apart := DungeonMap.to_cell(other.ground) - DungeonMap.to_cell(one.ground)
				var touches := one != other and one.tiles.any(func(tile: Vector2i) -> bool: return other.tiles.has(tile - apart))
				touching += int(touches)
				mixed += int(touches and one.kind != other.kind)
	_expect("where patches share a tile they are of one kind: %d that do" % (touching / 2), touching > 0 and mixed == 0)
	Balance.set_number(&"patches", 0)
	_main.start_map(1, 5)
	await process_frame
	# In it he and the dead walk at a little over half their speed; out of it as ever.
	var mire := Mire.create(player.ground + Vector2(2000, 0), 1)
	level.mires.append(mire)
	level.actors.add_child(mire)
	var foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(400, 0))
	var dry_from := foe.ground
	foe._walk_along(Vector2.RIGHT, 0.1)
	var dry := foe.ground.distance_to(dry_from)
	foe.ground = mire.ground
	foe._walk_along(Vector2.RIGHT, 0.1)
	var wet := foe.ground.distance_to(mire.ground)
	_expect("mud slows the dead and him alike, and only inside it: %.1f dry, %.1f in mud" % [dry, wet],
		absf(wet - dry * mire.slow()) < 0.05 and level.slow_at(mire.ground) == mire.slow() and level.slow_at(mire.ground + Vector2(DungeonMap.HALF * 3.0 + 5.0, 0)) == 1.0 and level.slow_at(player.ground) == 1.0)
	# Water is wider and holds less.
	var pool := Mire.create(player.ground + Vector2(-2000, 0), 1, Mire.REACH, Mire.Kind.WATER)
	level.mires.append(pool)
	level.actors.add_child(pool)
	_expect("water is wider than mud and holds less",
		level.slow_at(pool.ground) == Mire.WADE and Mire.WADE > mire.slow() and pool.reach > mire.reach and level.slow_at(pool.ground + Vector2(Mire.REACH + 20.0, 0)) == Mire.WADE)
	Balance.set_number(&"patches", 6)
	await _close()


## The floor of a bare run: mud sticks to his boots, ice carries him on, and water is neither.
func _check_bare_floor() -> void:
	await _open("", &"jotunn")
	var player := _main.player
	var level := _main.level
	Build.set_deathless(true)
	var found := {}
	for stage: int in [1, 2, 3]:
		_main._start_bare_stage(stage)
		await process_frame
		found[stage] = level.mires.map(func(one: Mire) -> Mire.Kind: return one.kind)
		if stage == 1:
			# A room's mud is laid whole or not at all, so a floor may hold a little less than the most it may.
			_expect("no more lie there than it says: %d patches, %d plates" % [level.mires.size(), level.plates.size()], level.mires.size() >= 3 and level.mires.size() <= StageNumbers.patches and level.plates.size() <= StageNumbers.plates)
	_expect("mud and water in the barrow, lava and mud in the forge, ice and water in the ice", found[1].has(Mire.Kind.MUD) and found[1].has(Mire.Kind.WATER) and not found[1].has(Mire.Kind.ICE)
		and found[2].has(Mire.Kind.LAVA) and found[2].all(func(kind: Mire.Kind) -> bool: return kind in [Mire.Kind.MUD, Mire.Kind.LAVA]) and found[3].has(Mire.Kind.ICE) and found[3].has(Mire.Kind.WATER) and not found[3].has(Mire.Kind.MUD))
	Balance.set_number(&"patches", 0.0)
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
	player._mud_left = GroundNumbers.mud_time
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
	Build.set_deathless(false)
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
	var foe := level.spawn(Foes.of(&"draugr").scene(), pool.ground + Vector2(tile, 0))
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
	_expect("lava burns him as he steps in, and slows him: %.1f" % player.health, player.max_health() - player.health == GroundNumbers.lava_damage and level.slow_at(player.ground) == GroundNumbers.lava_speed / 100.0)
	player.take_damage(5.0)
	_expect("a claw still hurts him in it", player.max_health() - player.health == GroundNumbers.lava_damage + 5.0)
	await _frames(60)
	_expect("it burns on, right after a claw too: %.1f" % player.health, player.max_health() - player.health == GroundNumbers.lava_damage * 3.0 + 5.0)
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
	_expect("less while he is soaked", is_equal_approx(player.max_health() - player.health, GroundNumbers.lava_damage * 0.5))
	# The dead burn too, but not in their sleep, and one can die of it.
	foe.set_process(true)
	foe.health = 1000.0
	foe._soaked_left = 0.0
	foe._lava_left = 0.0
	player.ground = home
	for i: int in 60:
		foe.ground = lava.ground + Vector2(tile, 0)
		await process_frame
	_expect("lava burns one of the dead: %.1f" % foe.health, foe.health < 1000.0 and foe.health >= 1000.0 - GroundNumbers.lava_foes * 3.0)
	var sleeper := level.spawn(Foes.of(&"draugr").scene(), lava.ground + Vector2(tile, 0))
	# At once, before he notices the hunter beside him.
	var asleep := sleeper._asleep
	sleeper._process(0.1)
	var slept_well := asleep and sleeper.health == sleeper.max_health
	level.wake(sleeper)
	sleeper._process(0.1)
	_expect("not one who sleeps, until he wakes", slept_well and sleeper.health == sleeper.max_health - GroundNumbers.lava_foes)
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
	Balance.set_number(&"patches", 6)
	await _close()


func _check_arc() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	_arena()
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
		var foe := level.spawn(Foes.of(&"draugr").scene(), at)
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
		after_steel == 1000.0 and absf(after_bolt - (1000.0 - 50.0 * Mire.ARC_SHARE * GroundNumbers.soaked(&"lightning"))) < 0.5 and after_second == after_bolt and foes[2].health == 1000.0 and foes[4].health == 1000.0)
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
		dry_loss == 0.0 and wet_loss > 0.0 and wet_loss <= GroundNumbers.shock * GroundNumbers.soaked(&"lightning") + 0.01)
	await _close()


func _check_spikes() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	Balance.set_number(&"patches", 6)
	Balance.set_number(&"plates", 4)
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	var laid := level.plates.size()
	var clear := level.plates.all(func(one: SpikePlate) -> bool: return level.mire_at(one.ground) == null and level.map.room_at(DungeonMap.to_cell(one.ground)).kind == RoomPlan.Kind.FIGHT)
	_main.start_map(1, 5, Biome.Kind.ICE)
	for i: int in 10:
		await process_frame
	var in_ice := level.plates.size()
	Balance.set_number(&"plates", 0)
	_main.start_map(1, 5)
	for i: int in 10:
		await process_frame
	_expect("a barrow has spike plates in its floor, clear of the mud and of his start; an ice cave has none: %d" % laid,
		laid >= 1 and laid <= 4 and clear and in_ice == 0 and level.plates.is_empty())
	# One of the dead steps on it: it glows, then the spikes take a third of his health and none from one beside it.
	var plate := SpikePlate.create(player.ground + Vector2(500, 0), level)
	level.plates.append(plate)
	level.actors.add_child(plate)
	var on := level.spawn(Foes.of(&"draugr").scene(), plate.ground)
	var beside := level.spawn(Foes.of(&"draugr").scene(), plate.ground + Vector2(SpikePlate.REACH + 40.0, 0))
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
		resting and still and lost > 0.0 and is_equal_approx(lost, GroundNumbers.spikes))
	Balance.set_number(&"plates", 4)
	await _close()


func _check_touch() -> void:
	await _open()
	var player: Player = _main.player
	var level: Level = _main.level
	_arena()
	for i: int in 10:
		await process_frame
	var foe := level.spawn(Foes.of(&"draugr").scene(), player.ground + Vector2(400, 0))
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
	var due := foe.touch_damage()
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
	foe.ground = player.ground + Vector2(foe.touch_range() + 4.0, 0)
	foe._timer = 99.0
	for i: int in 3:
		await process_frame
	var apart := whole - player.health
	_expect("an enemy's body on his hurts for half its blow, not again within a second, and not while it sleeps or stands apart: %.1f of %.1f" % [touched, due],
		is_equal_approx(touched, due) and due > 0.0 and is_equal_approx(again, touched) and is_equal_approx(asleep, touched) and is_equal_approx(apart, touched))
	await _close()


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
