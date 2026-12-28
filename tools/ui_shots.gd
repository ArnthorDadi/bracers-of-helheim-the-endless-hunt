extends SceneTree
## Saves one picture of every menu, for docs/ui/inventory.md and for before and after in a UI change.
## godot --fixed-fps 60 --script tools/ui_shots.gd -- [output folder]
## It needs a window: a headless run draws nothing. Saves nothing of the game: no save file, no settings, no run log.

var _out := "res://docs/ui/shots"
var _main: Main
var _missed: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	seed(1)
	Settings.path = ""
	Inventory.plain_start = true
	_run.call_deferred()


func _run() -> void:
	await _title_flow()
	await _home()
	await _tabs()
	await _hunt()
	await _ends()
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
	title.show_sparring()
	await _frames(150)
	await _shot("04_title_sparring")
	title.ask_new_hunt({"depth": 4, "gold": 1250})
	await _frames(60)
	await _shot("05_title_new_hunt")
	title.ask_wipe()
	await _frames(60)
	await _shot("06_title_delete")
	title.show_menu()
	# A hunter with some hunts behind him.
	var bag := Inventory.new()
	bag.name_bracer()
	bag.souls = 60
	bag.renown = 40
	bag.trophies.assign([2, 1, 0])
	bag.cursed_trophies.assign([1, 0, 0])
	bag.records = {"kills": 412, "streak": 57, "time": 143, "runs": 9, "wins": 3, "deepest": 10}
	for id: StringName in [&"gungnir", &"whetstone", &"gleipnir", &"coal", &"tear", &"pelt", &"claw", &"ring", &"horn"]:
		bag.seen.append(id)
	bag.found.assign([14, 16])
	SaveFile.write(save, bag, 1)
	title.show_menu()
	await _frames(60)
	await _shot("07_title_after_hunts")
	title.show_upgrades()
	await _frames(60)
	await _shot("10_upgrades")
	ScreenFrame.close_all()
	title.show_runes()
	await _frames(60)
	await _shot("11_runes")
	ScreenFrame.close_all()
	title.show_collection()
	await _frames(60)
	await _shot("12_collection")
	ScreenFrame.close_all()
	title.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(save)


func _home() -> void:
	await _open()
	_main.roads = true
	_main.shows_way = true
	_main.go_home(1)
	_main._open_way()
	await _frames(60)
	await _shot("15_hunt_map")
	_main._at_map = false
	_main.map_view.close()
	# Further on: a place opened by its keeper's fall, and the way out. Always the same hunt.
	var walker := _main.player.inventory
	walker.hunt_seed = 77
	_main._map = null
	for at: Array in [[4, "18_hunt_map_second_place"], [Run.LENGTH, "19_hunt_map_way_out"]]:
		walker.hunt_path.clear()
		while walker.hunt_path.size() < int(at[0]) - 1:
			walker.hunt_path.append(_main.hunt_map().reachable(walker.hunt_path)[-1])
		_main._choose_next(at[0])
		await _frames(120)
		await _shot(at[1])
		_main._next_stage = 0
		_main.map_view.close()
	walker.hunt_seed = 0
	walker.hunt_path.clear()
	_main._map = null
	_main.pause_menu.open(false)
	paused = true
	_main.pause_menu._show_settings()
	await _frames(150)
	await _shot("16_pause_settings")
	_main.pause_menu._show_controls()
	await _frames(150)
	await _shot("17_pause_controls")
	_main.pause_menu.visible = false
	paused = false
	await _close()


func _tabs() -> void:
	await _open()
	_main.start_map(3, 11)
	await _frames(30)
	_main.toggle_bracer()
	await _frames(40)
	await _shot("20_tab_bracer")
	_main.toggle_bracer()
	_main.toggle_stats()
	await _frames(40)
	await _shot("21_tab_stats")
	_main.toggle_stats()
	await _close()


func _hunt() -> void:
	await _open()
	_main.start_map(3, 11)
	var player := _main.player
	var bag := player.inventory
	bag.gold = 300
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
	_main.pause_menu.open(true, false)
	await _frames(40)
	await _shot("42_pause_over_choice")
	_main.pause_menu.back()
	await _frames(4)
	_main.level_view.close()
	bag.growth.waiting = 0
	paused = false

	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	bag.hunt_seed = 5
	_main._open_trove(3)
	await _frames(45)
	await _shot("33_hoard_spinning")
	await _frames(260)
	await _shot("34_hoard_landed")
	_main.hoard_view.hide()
	paused = false

	_main.blessing_view.set_offers(bag.blessings.offer(dice))
	_main.blessing_view.open()
	await _frames(50)
	await _shot("35_blessing")
	_main.blessing_view.close()
	paused = false

	_main.site_view.open_for(player)
	await _frames(50)
	await _shot("36_rest_site")
	_main.site_view.close()

	_main.merchant_view.open_for(bag, _main.shop_wares(3), _main.shop_sales())
	await _frames(50)
	await _shot("37_merchant")
	_main.merchant_view.close()

	for kind: int in MapOffer.OMENS:
		_main.omen_view.open_for(_main.omen(kind, dice))
		await _frames(50)
		await _shot("38_omen_%d" % kind)
	_main.omen_view.close()

	_main.pause_menu.open(true)
	await _frames(40)
	await _shot("40_pause_hunt")
	_main.pause_menu._ask_give_up()
	await _frames(40)
	await _shot("41_pause_give_up")
	_main.pause_menu.visible = false
	paused = false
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
	# Last Stand takes the first blow that would kill.
	while not _main.player.is_dead():
		_main.player.take_damage(99999.0, true, "Draugr")
		await _frames(90)
	await _frames(600)
	await _shot("51_fall")
	await _close()

	await _open()
	# A won hunt is shown once no stage stands: nothing can fell him under it.
	_main.go_home(1)
	await _frames(30)
	_main.fall_screen.show_ending(false, true)
	await _frames(600)
	await _shot("52_win")
	await _close()

	await _open()
	_main.start_sparring("draugr")
	# Soon: the foe is on him at once, and a fall would cover the line this is about.
	await _frames(30)
	await _shot("53_sparring")
	await _close()


func _open() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = ""
	_main.run_log_path = ""
	_main.shows_way = false
	root.add_child(_main)
	await process_frame
	_main.player.use_mouse = false
	_main.player.inventory.rng.seed = 7
	_main.ready_stop = false
	_main.roads = false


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
