extends SceneTree
## Saves one picture of every menu, for docs/ui/inventory.md and for before and after in a UI change.
## godot --fixed-fps 60 --script tools/ui_shots.gd -- [output folder] [title, pause, run, ends or lesson: only that part]
## It needs a window: a headless run draws nothing. Saves nothing of the game: no save file, no settings.

var _out := "res://docs/ui/shots"
## The one part to take pictures of. Empty for all.
var _only := ""
var _main: Main
var _missed: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_only = args[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	seed(1)
	Settings.path = ""
	_run.call_deferred()


func _run() -> void:
	var parts: Dictionary[String, Callable] = {"title": _title_flow, "pause": _pause, "run": _run_screens, "ends": _ends, "lesson": _lesson}
	for part: String in parts:
		if _only == "" or _only == part:
			await parts[part].call()
	print("saved to %s" % _out)
	if not _missed.is_empty():
		print("missed: %s" % ", ".join(_missed))
	quit(0 if _missed.is_empty() else 1)


func _title_flow() -> void:
	var save := "user://ui_shots_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save)
	var title: Title = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	title.save_path = save
	root.add_child(title)
	await _frames(240)
	await _shot("01_title")
	title.show_settings()
	await _frames(150)
	await _shot("02_title_settings")
	title.show_controls()
	await _frames(150)
	await _shot("03_title_controls")
	title.ask_wipe()
	await _frames(60)
	await _shot("06_title_delete")
	title.show_menu()
	# A hunter with some runs behind him.
	var bag := Saga.new()
	bag.souls = 60
	bag.trophies.assign([2, 1, 0])
	bag.records = {"runs": 9, "wins": 3, "deepest": 9}
	for id: StringName in [&"gungnir", &"whetstone", &"gleipnir", &"coal", &"tear", &"pelt", &"claw", &"ring", &"horn"]:
		bag.seen.append(id)
	SaveFile.write(save, bag)
	title.show_menu()
	await _frames(60)
	await _shot("07_title_after_hunts")
	title.show_collection()
	# The book is laid down and opened first.
	await _frames(180)
	await _shot("12_collection")
	var book := ScreenFrame.top() as CollectionView
	book.riffle_to(1, true)
	await _frames(120)
	book.pick(0)
	await _frames(90)
	await _shot("13_collection_card")
	ScreenFrame.close_all()
	title.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(save)


func _pause() -> void:
	await _open()
	_main.start_map(3, 11)
	_main.pause_menu.open()
	paused = true
	await _frames(40)
	await _shot("40_pause_hunt")
	_main.pause_menu._show_settings()
	await _frames(150)
	await _shot("16_pause_settings")
	_main.pause_menu._show_controls()
	await _frames(150)
	await _shot("17_pause_controls")
	await _close()


func _run_screens() -> void:
	await _open()
	_main.run_intro.open(1, StageNumbers.length)
	paused = true
	# It closes by itself, and counts frames: no longer than this.
	for i: int in 130:
		await process_frame
	await _shot("29_intro")
	_main.run_intro.hide()
	paused = false
	_main.start_map(3, 11)
	var bag := _main.player.inventory
	await _frames(90)
	await _shot("30_hud")
	_main.minimap.large = true
	await _frames(40)
	await _shot("31_minimap_large")
	_main.minimap.large = false

	bag.growth.waiting = 1
	_main._level_up()
	# Its cards come up by the clock on the wall, not by frames.
	await _seconds(2.0)
	await _shot("32_level_up")
	# Esc over a choice he must make: the pause menu, without the way out that would lose the choice.
	_main.pause_menu.open(false)
	await _frames(40)
	await _shot("42_pause_over_choice")
	_main.pause_menu.back()
	await _frames(4)
	_main.level_view.close()
	bag.growth.waiting = 0
	paused = false

	var prizes: Array[Loot] = [Loot.of_artifact(&"gungnir"), Loot.of_artifact(&"whetstone"), Loot.of_artifact(&"coal")]
	_main._offer(Choice.new(_main.player.inventory, prizes, _main.player.ground))
	await _frames(45)
	await _shot("33_hoard_spinning")
	await _frames(260)
	await _shot("34_hoard_landed")
	_main.hoard_view.hide()

	# The first of the dead there that has a card.
	for enemy: Draugr in _main.level.enemies:
		if enemy.tip != "":
			_main.meet_view.meet(_main.level, ShowStage.likeness(enemy), enemy.tip_title, [enemy.tip] as Array[String])
			break
	await _seconds(2.0)
	await _shot("35_meet")
	_main.meet_view.close()
	await _close()


func _ends() -> void:
	await _open()
	_main.start_map(3, 11)
	await _frames(60)
	_main.hud.show_clear()
	await _frames(400)
	await _shot("50_map_clear")
	await _close()

	await _open()
	_main.start_map(3, 11)
	await _frames(60)
	# A hunt with something to show for it: who he met, what he slew and what that raised.
	_main.keep.meet("Draugr")
	for slain: Array in [["Draugr", Keeping.PLAIN, 0], ["Spearmen", Keeping.PLAIN, 1], ["Archers", Keeping.MINT, 2]]:
		_main.keep.note_kill(slain[0], slain[1], slain[2])
	_main.player.tally.kills = 86
	_main.player.tally.souls = 14
	# One blow takes only a part of his health, and the next counts only a moment after.
	while not _main.player.is_dead():
		_main.player.take_damage(99999.0, true, "Draugr")
		await process_frame
	await _frames(600)
	# Past what the hunt raised, card by card, to the page they are laid on.
	for turn: int in 40:
		if not _main.fall_screen.is_raising():
			break
		_main.fall_screen.hurry_raise()
		await _frames(20)
	await _frames(120)
	await _shot("51_fall")
	# What a hunt raised, shown over that page.
	var bag := Saga.new()
	bag.begin_hunt()
	bag.note_best(Saga.BEST_ARTIFACT + "whetstone", Keeping.PLAIN, 2)
	_main.fall_screen.raise.open(bag, [[Saga.BEST_ARTIFACT + "whetstone", Keeping.WORN, Keeping.PLAIN, 0, 2]] as Array[Array])
	# It leaves by itself, and counts frames.
	for i: int in 100:
		await process_frame
	await _shot("53_raised")
	await _close()

	await _open()
	_main.start_map(StageNumbers.length, 11)
	await _frames(30)
	_main.keep.meet(Foes.bosses()[Level.boss_of(StageNumbers.length)].title)
	_main.fall_screen.show_ending(_main.level)
	_main._show_game_screen()
	await _frames(600)
	await _shot("52_win")
	await _close()


## From the end of a first hunt to the first card he buys.
func _lesson() -> void:
	var save := "user://ui_shots_%d.json" % OS.get_process_id()
	for won: bool in [true, false]:
		DirAccess.remove_absolute(save)
		await _open()
		_main.teaches = true
		_main.start_map(StageNumbers.length if won else 1, 11)
		await _frames(30)
		if won:
			_main.player.won = true
			_main._travel()
		else:
			_main.keep.meet("Spearmen")
			_main.player.fall_now("Draugr")
		await _frames(600)
		await _shot("55_first_win" if won else "54_first_fall")
		if not won:
			SaveFile.write(save, _main.keep)
		await _close()
	var title: Title = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	title.save_path = save
	title.opens_collection = true
	root.add_child(title)
	await _frames(180)
	await _shot("56_lesson_found")
	var book := ScreenFrame.top() as CollectionView
	book.riffle_to(Cards.Kind.UPGRADES, true)
	await _frames(120)
	await _shot("57_lesson_buy")
	book.pick(0)
	await _frames(60)
	await _shot("58_lesson_lifted")
	book.press(0)
	await _frames(150)
	await _shot("59_lesson_bought")
	ScreenFrame.close_all()
	title.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(save)


func _open() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = ""
	_main.shows_intro = false
	root.add_child(_main)
	await process_frame
	_main.player.use_mouse = false
	_main.player.inventory.rng.seed = 7


func _close() -> void:
	paused = false
	_main.queue_free()
	await _frames(2)


## Waits this many frames, and as long by the clock on the wall: some menus come up by one, some by the other,
## and a quick machine runs the frames faster than the clock.
func _frames(count: int) -> void:
	var until := Time.get_ticks_msec() + count * 1000 / 60
	for i: int in count:
		await process_frame
	while Time.get_ticks_msec() < until:
		await process_frame


func _seconds(count: float) -> void:
	var until := Time.get_ticks_msec() + int(count * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		_missed.append(label)
		return
	# Drawn by hand: a window behind others is not drawn by itself, and the wait for it would never end.
	RenderingServer.force_draw()
	# As JPEG: a tenth of the size, and every UI change saves them all again.
	root.get_texture().get_image().save_jpg(_out.path_join(label + ".jpg"), 0.9)
	print("shot ", label)
