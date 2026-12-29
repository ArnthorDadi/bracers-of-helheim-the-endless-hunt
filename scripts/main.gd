class_name Main
extends Node
## A hunt: choose a stage on its map, clear it, go one deeper, until he falls or is out. Between hunts is the start menu.

const GOLD_SAVE_TIME := 3.0
const HEL_COLOR := Color(0.6, 0.88, 1.0)
## Seconds before a key closes the ending.
const ENDING_WAIT := 1.0
## How far the light of a level taken reaches from him.
const RISE_LIGHT := 150.0
## And how far the light of a hoard's prize reaches from its chest.
const PRIZE_LIGHT := 130.0
## The colour of the line that names a realm.
const REALM_COLOR := Color(0.78, 0.82, 0.95)
## Gold for leaving nothing alive on a map.
const SWEEP_GOLD := 20
const SWEEP_GOLD_PER_DEPTH := 8

## Set before the scene enters the tree. Empty turns saving off, as scripted playtests need.
var save_path := "user://save.json"
## Where the log of his hunts is kept (RunLog): beside the save unless set. "" keeps none.
var run_log_path := "auto"
## The stage he fights on, for that log: what he came with. Empty between stages.
var _stage := {}
var _stage_seconds := 0.0
var _hunt_seconds := 0.0
## Set before the scene enters the tree to play a bare run (Bare) with this skill instead of a hunt.
var bare: StringName = &""
## What a boss of a bare run pays each time but the first.
const BOSS_RENOWN := 1
## The fighting of the bare run so far, in seconds.
var _bare_seconds := 0.0
## Turns the numbers of a bare run. Null in a hunt.
var dev_menu: DevMenu
## In a bare run: what outlasts it. His souls and renown, what they bought, and what he has slain and found. The run
## itself is never saved.
var keep := Inventory.new()
var _kept_depth := 1

@onready var level: Level = $Level
@onready var player: Player = $Level/Actors/Player
@onready var hud: Hud = $Interface/Hud
@onready var bracer_screen: BracerScreen = $Interface/BracerScreen
@onready var pause_menu: PauseMenu = $Interface/PauseMenu
@onready var _travel_view: TravelView = $Interface/TravelView
@onready var map_view := MapTableView.new()
## The first station on the new frame, which stops the game itself.
@onready var fall_screen := FallScreen.new()
@onready var stats_view := StatsView.new()
@onready var blessing_view := BlessingView.new()
@onready var hoard_view := HoardView.new()
@onready var level_view := LevelView.new()
var exp_bar: ExpBar
@onready var site_view := SiteView.new()
@onready var merchant_view := MerchantView.new()
@onready var omen_view := OmenView.new()
@onready var minimap: Minimap = $Interface/Minimap
@onready var menu_tabs := MenuTabs.new()
@onready var _darkness: CanvasModulate = $Level/Darkness

## The doors he chooses from on the hunt's map.
var _offers: Array[MapOffer] = []
## The stage he is choosing a room for, between two maps of a hunt. 0 when he is not.
var _next_stage := 0
var _map: HuntMap
## Whether the roads of the hunt's map bind him. The scripted hunts switch it off: three fresh doors before every stage, as before the map.
var roads := true
## True while the hunt's map lies open before a hunt goes on: closing it without a choice leads back to the start menu.
var _at_map := false
## Whether the hunt's map is opened by itself when a hunt begins or goes on. The scripted hunts switch it off.
var shows_way := true
## Whether each stage of a bare run begins with its own scene. The scripted runs switch it off.
var shows_intro := true
var run_intro: RunIntro
## Seconds since he took gold that is not saved yet, or -1. Coins come too fast to save each.
var _gold_age := -1.0
## He has fallen, and the next hunt has not begun. What he carries is already lost.
var _run_over := false
## The door he picked on the way, and the stage behind it, while he chooses a blessing.
var _door: MapOffer
## Gifts still to be offered before the door he picked opens.
var _gifts_left := 0
## The odds that the Norns smile on a gift offering, and their dice. Tests set the odds.
var luck_odds := Blessings.LUCK_ODDS
var _luck := RandomNumberGenerator.new()
## The places he has been told of on this hunt.
var _realms_told: Array[Biome.Kind] = []
## How often a smith waits on one of the roads on the way: 0 never, 1 always.
var smith_odds := MapOffer.SMITH_ODDS
var site_odds := MapOffer.SITE_ODDS
var trove_odds := MapOffer.TROVE_ODDS
var shop_odds := MapOffer.SHOP_ODDS
var omen_odds := MapOffer.OMEN_ODDS
var elite_odds := MapOffer.ELITE_ODDS
## What the omen he stands before offers: what each card does when taken.
var _omen := {}
## A treasure room's chest stands open: when he has taken from it, the way goes on.
var _trove_open := false
## The hoard shown is what his waking bracer offers. The boss's spoils follow it.
var _waking := false
## Real seconds until that offer is shown: the waking has its moment first. Negative when none waits.
var _wake_in := -1.0
## Whether he stops to make ready before each stage of a hunt. The scripted hunts switch it off.
var ready_stop := true
## True while the Gear page is open for making ready: the door is chosen, the stage not yet begun.
var _readying := false
## How often a shrine of Hel stands on one of the roads on the way: 0 never, 1 always.
var shrine_odds := MapOffer.SHRINE_ODDS
## How often a fallen hunter's cairn stands on one of the roads on the way: 0 never, 1 always.
var cairn_odds := MapOffer.CAIRN_ODDS
## Whether his own cairn stands where he last fell. Tests that count doors and gifts turn it off.
var own_cairns := true
## Whether a hoard is opened with its ceremony, which stops the fight. Tests that only fight turn it off.
var ceremonies := true
## Where the hoard stands whose prize he is choosing.
var _hoard_at := Vector2.ZERO
## What the shrine drank when its door was picked, told once he stands on the map.
var _drunk := 0.0
## What the quiet road gave back when its door was picked, told once he stands on the map.
var _rested := 0.0
## The smith's own dice, so the doors stay what they would have been without him.
var _fate := RandomNumberGenerator.new()
var _door_stage := 0
## The stage after the rest site he last passed, until a level is built again. Zero for none.
var _site_after := 0


func _ready() -> void:
	Bare.on = bare != &""
	if Bare.on:
		Bare.load_once()
		_read_keep()
	Settings.load_once()
	# From here on, a hunt only turns up the runes this player knows. With no save, as in a scripted run, a bare run has them all.
	RuneLibrary.known = player.inventory.known if not Bare.on else keep.known if save_path != "" else ([] as Array[StringName])
	RuneLibrary.main = player.inventory.main_rune
	Sound.apply_settings()
	_apply_settings()
	# The arrowhead where he chooses, the aiming ring while he fights.
	var pointer := Pointer.new()
	pointer.aiming = func() -> bool: return level != null and not level.is_home and not player.is_dead()
	add_child(pointer)
	pause_menu.settings_changed.connect(_apply_settings)
	# A choice he must make stays open under the pause menu, and the fight stays stopped.
	pause_menu.resumed.connect(func() -> void:
		get_tree().paused = ScreenFrame.any_open()
		if ScreenFrame.any_open():
			ScreenFrame.top().resumed())
	pause_menu.left.connect(leave)
	pause_menu.dev_wanted.connect(open_dev)
	# Under the pause menu the hunt's map hears no keys, wheel or drag of its own.
	pause_menu.visibility_changed.connect(func() -> void: map_view.set_process_input(not pause_menu.visible))
	pause_menu.gave_up.connect(_give_up)
	# Under every menu, over the game's own words.
	fall_screen.player = player
	fall_screen.clock = func() -> float: return level.hit_stop.real_delta
	fall_screen.home.connect(restart)
	fall_screen.again.connect(hunt_again)
	$Interface.add_child(fall_screen)
	$Interface.move_child(fall_screen, hud.get_index() + 1)
	hud.fall = fall_screen
	player.died.connect(func() -> void: fall_screen.fell(level, player.last_hit_by))
	stats_view.player = player
	blessing_view.inventory = player.inventory
	$Interface.add_child(blessing_view)
	for view: StatsView in [stats_view]:
		view.inventory = player.inventory
		view.closed.connect(func() -> void: get_tree().paused = false)
		$Interface.add_child(view)
	map_view.inventory = player.inventory
	$Interface.add_child(map_view)
	add_child(Deep.create(level))
	# Over both screens it belongs to.
	$Interface.add_child(menu_tabs)
	for screen: Control in [bracer_screen, stats_view]:
		screen.visibility_changed.connect(func() -> void:
			menu_tabs.show_tab(open_tab())
			_show_game_screen())
	hoard_view.visibility_changed.connect(_show_game_screen)
	menu_tabs.chosen.connect(go_to_tab)
	menu_tabs.stepped.connect(_step_tab)
	map_view.chosen.connect(_choose)
	bracer_screen.ready_done.connect(_ready_done)
	# However the Stats page is left while he makes ready, the way back is the Gear page: only Continue goes on.
	stats_view.closed.connect(_back_to_ready.call_deferred)
	blessing_view.gift_chosen.connect(_bless)
	$Interface.add_child(hoard_view)
	# After the prize is his (the handler below this one runs first): a treasure room's chest was the whole room.
	hoard_view.chosen.connect.call_deferred(func(prize: Loot) -> void:
		if _trove_open:
			_trove_open = false
			_log_room("Treasure room", "nothing" if prize == null else prize.title())
			_after_room()
		# One of a fallen boss's choices is made: the next follows, if one waits. A chest's hoard is none of them.
		if hoard_view.is_boss():
			_waking = false
			level.pick_done())
	hoard_view.chosen.connect(func(prize: Loot) -> void:
		get_tree().paused = false
		if _settle_room(prize):
			return
		if prize == null:
			hud.show_message("Left for the dead", HoardView.QUIET)
			return
		# The chest gives it up in light: gold, and wider in the prize's own colour.
		level.add_effect(Burst.create(_hoard_at, PRIZE_LIGHT * 0.6, Palette.GOLD))
		level.add_effect(Burst.create(_hoard_at, PRIZE_LIGHT, prize.color()))
		if prize.gear() != null:
			# Gear goes on at once and what he wore is gone.
			hud.show_message(player.inventory.replace_with(prize), prize.color())
			Sound.play(&"equip")
		elif prize.kind == Loot.Kind.ARTIFACT:
			# One that lengthens the clock does so for the stage he stands in too.
			var clock := level.stage_time()
			hud.show_message(player.inventory.take_artifact(prize.artifact), prize.color())
			if level.is_timed():
				level.time_left += level.stage_time() - clock
			Sound.play(&"equip")
		elif prize.kind == Loot.Kind.RUNE:
			# A rune he can use at once goes into the bracer; one he has grows; a support with no socket
			# replaces the one he chose. With no room in the bag
			# it lies by the chest.
			var opens := player.inventory.opens_socket(prize.rune)
			var said := player.inventory.take_rune(prize, hoard_view.replaced)
			if said == "":
				level.take_prize(prize, _hoard_at)
			else:
				hud.show_message(said, prize.color())
				Sound.play(&"socket")
				if opens:
					_socket_opens()
		else:
			level.take_prize(prize, _hoard_at))
	level.hoard_opened.connect(_open_hoard)
	level.bracer_wakes.connect(_wake_bracer)
	level.room_owed.connect(_pay_room)
	$Interface.add_child(level_view)
	# Over it, for it stays while he chooses.
	exp_bar = ExpBar.create(hud, level_view)
	$Interface.add_child(exp_bar)
	$Interface.add_child(site_view)
	site_view.chosen.connect(_rest_at_site)
	$Interface.add_child(merchant_view)
	merchant_view.left.connect(func() -> void:
		var bought := merchant_view.wares.filter(func(ware: Dictionary) -> bool: return ware.sold).map(func(ware: Dictionary) -> String: return ware.title)
		bought.append_array(merchant_view.sales.filter(func(sale: Dictionary) -> bool: return sale.sold).map(func(sale: Dictionary) -> String: return "sold %s" % sale.title))
		_log_room("Merchant", ", ".join(PackedStringArray(bought)) if not bought.is_empty() else "nothing"))
	merchant_view.left.connect(_after_room)
	$Interface.add_child(omen_view)
	omen_view.chosen.connect(_heed)
	level_view.rise_chosen.connect(func(rise: int) -> void:
		_rise(rise)
		if player.inventory.growth.waiting > 0:
			level_view.open_for(player.inventory.growth))
	level.leveled.connect(_level_up)
	level.message.connect(hud.show_message)
	level.deeds = player.inventory.deeds
	level.cleared.connect(func() -> void:
		if not Bare.on:
			_pay_for_boss()
		hud.show_clear())
	level.swept.connect(_sweep)
	level.cleared.connect(_give_reward)
	map_view.closed.connect(_keep_choosing.call_deferred)
	player.inventory.deeds.done.connect(_reward)
	level.announced.connect(hud.announce)
	level.tip.connect(hud.show_tip)
	level.leaving.connect(_log_stage.bind("cleared"))
	level.leaving.connect(_save)
	level.cleared.connect(func() -> void:
		if not _stage.is_empty():
			_stage["boss_at"] = _stage_seconds)
	player.hurt.connect(func(_share: float) -> void:
		if not _stage.is_empty():
			_stage["hits"] = int(_stage["hits"]) + 1)
	# Deferred, because the portal that asks for the next map is part of the old one.
	level.finished.connect(_travel, CONNECT_DEFERRED)
	player.died.connect(func() -> void:
		# At once, so leaving the game on the way down does not save him.
		_run_over = true
		_log_stage("died")
		_log_hunt("died")
		player.inventory.raise_cairn(level.depth, player.last_hit_by)
		player.inventory.end_run(level.depth, false)
		_save()
		Sound.play(&"death")
		if Bare.on:
			_show_game_screen()
		else:
			Sound.play_music(&"dungeon"))
	# A joined gift held for the first time on any hunt is one more for the tally, and said so.
	player.inventory.gift_found.connect(func(gift: int) -> void:
		hud.show_message(Blessings.found_words(gift, player.inventory.found.size()), Color(1.0, 0.84, 0.42))
		Sound.play(&"norns"))
	if Bare.on:
		run_log_path = ""
		dev_menu = DevMenu.new()
		dev_menu.main = self
		$Interface.add_child(dev_menu)
		run_intro = RunIntro.new()
		run_intro.finished.connect(_end_intro)
		$Interface.add_child(run_intro)
		level.boss_felled.connect(_keep_trophy)
		level.cleared.connect(_keep_souls)
		player.died.connect(func() -> void: keep.end_run(level.depth, false))
		player.inventory.changed.connect(_keep_finds)
		_start_bare()
		return
	if run_log_path == "auto":
		run_log_path = RunLog.beside(save_path)
	var loaded := {"result": SaveFile.Result.MISSING, "depth": 1}
	if save_path != "":
		loaded = SaveFile.read(save_path, player.inventory)
		player.inventory.changed.connect(_save)
		player.inventory.gold_changed.connect(func() -> void: _gold_age = maxf(_gold_age, 0.0))
	if loaded["result"] != SaveFile.Result.LOADED:
		player.inventory.name_bracer()
	go_home(loaded["depth"])
	if loaded["result"] == SaveFile.Result.BROKEN:
		hud.show_message("Save could not be read. It was set aside and a new game started.", Palette.DANGER)
	# Once the title is gone: it opens over a game that stands still.
	_open_way.call_deferred()


## What he owns between hunts, read from his save. From here on every change of it is written at once.
func _read_keep() -> void:
	if save_path != "":
		var loaded := SaveFile.read(save_path, keep)
		_kept_depth = loaded["depth"]
		keep.changed.connect(func() -> void:
			if not SaveFile.write(save_path, keep, _kept_depth):
				hud.show_message("Could not save the game!", Palette.DANGER))
	player.inventory.boons = keep.boons


## A boss of a bare run pays renown: a handful the first time he falls, and a little every time after.
func _keep_trophy(kind: int) -> void:
	var before := keep.renown
	if not keep.take_trophy(kind):
		keep.earn_renown(BOSS_RENOWN)
	player.tally.renown += keep.renown - before
	hud.show_message("+ %d renown" % (keep.renown - before), Palette.RENOWN)


func _keep_souls() -> void:
	var souls := Inventory.souls_for(level.depth) + (Inventory.WIN_SOULS if Bare.is_last(level.depth) else 0)
	keep.earn_souls(souls)
	player.tally.souls += souls
	hud.show_message("+ %d %s" % [souls, "soul" if souls == 1 else "souls"], Palette.SOUL)
	if Bare.is_last(level.depth):
		keep.end_run(level.depth, true)


## An artifact held for the first time is in his collection from then on.
func _keep_finds() -> void:
	var fresh := player.inventory.artifacts.held.filter(func(id: StringName) -> bool: return not keep.seen.has(id))
	if not fresh.is_empty():
		keep.seen.append_array(fresh)
		keep.changed.emit()


## A bare run from its first stage: his skill, and nothing else.
func _start_bare(with_intro := shows_intro) -> void:
	fall_screen.close_ending()
	_run_over = false
	_stage = {}
	_bare_seconds = 0.0
	player.harm.clear()
	player.tally = RunTally.new()
	player.inventory.main_rune = bare
	player.inventory.new_run()
	Bare.dress(player.inventory, bare)
	level.levels = Bare.level_ups
	level.deeds = null
	_start_bare_stage(1, false, with_intro)
	if not with_intro:
		_tell_throw()


## The scene before a stage is over: the stage opens from the same dark, and he drops onto it.
func _end_intro() -> void:
	get_tree().paused = false
	_arrive()
	_tell_realm(level.depth)
	if level.depth == 1:
		_tell_throw()
	elif run_intro.skipped and Bare.omen(level.depth) != "":
		_announce_bare_stage()


func _tell_throw() -> void:
	if bare == Spear.RUNE:
		hud.show_message("%s: thrust    Hold it: spin    %s: throw, and call it back" % [Keys.name_of(&"skill_1"), Keys.name_of(Spear.THROW_KEY)], Palette.ICE)


## Over the stopped fight. What he changes there holds at once.
func open_dev() -> void:
	pause_menu.visible = false
	get_tree().paused = true
	dev_menu.open()


## A run begins at full health. From stage to stage he brings what he has left: with `as_he_is` nothing heals him.
func _start_bare_stage(stage: int, as_he_is := false, with_intro := shows_intro) -> void:
	var left := player.health
	if with_intro:
		get_tree().paused = true
		run_intro.open(stage, Bare.length)
	start_map(stage, randi(), Bare.offer(stage))
	if as_he_is:
		player.health = clampf(left, 1.0, player.max_health())
		player.lowest = player.health / player.max_health()
		if not _stage.is_empty():
			_stage["health_start"] = roundi(player.health)
	_show_game_screen()
	if not with_intro:
		_announce_bare_stage()


func _announce_bare_stage() -> void:
	var stage := level.depth
	hud.announce(Run.title(stage), player.inventory.bracer.main_rune().title if stage == 1 else Bare.omen(stage) if Bare.omen(stage) != "" else "%d of %d health" % [ceili(player.health), roundi(player.max_health())], Palette.GOLD, player.position + Vector2.DOWN)


func _process(delta: float) -> void:
	if Bare.on and not get_tree().paused and not player.is_dead() and not fall_screen.is_ending():
		_bare_seconds += delta
		player.tally.seconds = _bare_seconds
	if not _stage.is_empty() and not get_tree().paused:
		_stage_seconds += delta
	if _wake_in >= 0.0 and not get_tree().paused:
		_wake_in -= level.hit_stop.real_delta
		if _wake_in < 0.0:
			_offer_waking()
	if _gold_age >= 0.0:
		_gold_age += delta
		if _gold_age > GOLD_SAVE_TIME:
			_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_log_stage("quit")
		_save()


## The fight stands still while the hoard's reels spin and he takes one prize. Without the ceremony he is
## handed the best of them.
func _open_hoard(prizes: Array[Loot], tier: int, at: Vector2, golden := true, title := "") -> void:
	_hoard_at = at
	_evolve()
	if prizes.is_empty():
		# All that could be in it is his already, or switched off in the dev menu.
		hud.show_message("The chest is empty", Palette.QUIET)
		return
	if not ceremonies or player.is_dead():
		var best := HoardView.best(prizes)
		# One handed a rune he has no socket for takes the room's own prize instead: nothing is forgone for nothing.
		if best.kind == Loot.Kind.RUNE and prizes[0].kind == Loot.Kind.ROOM and player.inventory.why_left(best) != "":
			best = prizes[0]
		if not _settle_room(best):
			# A rune is his at once where it can be: the next choice is rolled by what he holds.
			if best.kind != Loot.Kind.RUNE or player.inventory.take_rune(best) == "":
				level.take_prize(best, at)
		if title != "":
			_waking = false
			level.pick_done()
		return
	get_tree().paused = true
	hoard_view.inventory = player.inventory
	hoard_view.player = player
	hoard_view.plain = not golden
	hoard_view.words = title
	hoard_view.wakes = _waking
	hoard_view.open(prizes, tier)


## A room's prize that waited on a choice (Level.reward_held): he took the room's card, or left both, so
## the room pays as it promised; or he took the support rune beside it, and the prize is forgone.
## True when the prize was the room's card or nothing, and so is dealt with here.
func _settle_room(prize: Loot) -> bool:
	if level.open_pick != Level.Pick.ROOM or not level.reward_held:
		return false
	if prize != null and prize.kind != Loot.Kind.ROOM:
		level.reward_held = false
		return false
	_pay_room()
	return true


func _pay_room() -> void:
	var reward := level.offer.reward
	level.pay_room()
	if reward == MapOffer.Reward.REST:
		var wounded := player.health
		player.heal(player.max_health() * MapOffer.REWARD_REST)
		hud.show_message("You rest, and your wounds close: +%d health" % roundi(player.health - wounded), MapOffer.REWARD_COLORS[reward])
		Sound.play(&"rest")
	else:
		hud.show_message(MapOffer.reward_words(reward, level.depth), MapOffer.REWARD_COLORS[reward])
		Sound.play(&"equip")


## A support he lacked is his: its socket opens on his arm. The waking's own light, smaller and quicker.
func _socket_opens() -> void:
	var bracer := player.inventory.bracer
	player.inventory.bless()
	level.hit_stop.strike(SOCKET_FREEZE, SOCKET_SLOW)
	level.add_effect(Awakening.create(level, true))
	Sound.play(&"anvil")
	Sound.play(&"power_up")
	hud.announce("A socket opens", "%d of %d    %s" % [bracer.socket_count, Bracer.MAX_SOCKETS, bracer.graded_title()], WAKE_COLOR, player.position + Vector2.DOWN)


const SOCKET_FREEZE := 0.06
const SOCKET_SLOW := 0.5


## The first boss has fallen and his bracer slept until now: it wakes. A second socket, its own bonuses at
## grade D, and a choice of three supports to put in the socket. Then what else the boss leaves.
const WAKE_COLOR := Awakening.COLOR
## Real seconds from the first crack to the offer.
const WAKE_WAIT := 1.5
const WAKE_FREEZE := 0.1
const WAKE_SLOW := 1.2


func _wake_bracer() -> void:
	if not player.inventory.bracer.is_asleep() or not player.inventory.grant_socket():
		level.pick_done()
		return
	var bracer := player.inventory.bracer
	player.inventory.bless()
	level.hit_stop.strike(WAKE_FREEZE, WAKE_SLOW)
	level.add_effect(Awakening.create(level))
	Sound.play(&"anvil")
	Sound.play(&"power_up", 0.0, 0.8)
	Sound.play(&"norns")
	hud.announce("Your bracer wakes", "A second socket opens", WAKE_COLOR, player.position + Vector2.DOWN)
	var bonuses: PackedStringArray = []
	for mod: StatMod in bracer.mods:
		bonuses.append(mod.describe())
	if not bonuses.is_empty():
		hud.show_message("%s: %s" % [bracer.graded_title(), ",  ".join(bonuses)], bracer.color())
	_wake_in = WAKE_WAIT if ceremonies else 0.0


## What the woken bracer offers for its new socket. Without the ceremony he is handed one of them.
func _offer_waking() -> void:
	_wake_in = -1.0
	if is_queued_for_deletion() or player.is_dead() or level.is_home:
		level.pick_done()
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([player.inventory.hunt_seed, level.map_seed_used, "wake"])
	var prizes := Loot.rune_choices(player.inventory.bracer.main_rune(), player.inventory.owned_runes(), dice)
	if prizes.is_empty():
		level.pick_done()
		return
	_waking = true
	_open_hoard(prizes, Chest.Tier.RICH, player.ground, true, "Your bracer wakes: choose what feeds %s" % player.inventory.bracer.main_rune().title)


## A chest or a boss's spoils opened: a side weapon that is ripe for it evolves.
func _evolve() -> void:
	var growth := player.inventory.growth
	var worn := player.inventory.bracer.main_rune()
	growth.main = worn.id if worn != null else &""
	var rise := growth.evolve()
	if rise < 0:
		return
	player.inventory.bless()
	player.inventory.changed.emit()
	Sound.play(&"power_up")
	hud.show_message("%s evolves: %s" % [Growth.side_rune(rise).title, growth.side_title(rise)], Palette.GOLD)
	hud.show_message(Growth.evolved_words(rise), Palette.GOLD)
	level.add_effect(Burst.create(player.ground, RISE_LIGHT, Growth.color(rise)))


## A level reached: the fight stands still while he chooses a rise. Without the ceremony he is handed the
## first of the three.
func _level_up() -> void:
	var growth := player.inventory.growth
	# Nor once the run is won: there is no fight left to use it in.
	if growth.waiting == 0 or player.is_dead() or player.won:
		return
	var worn := player.inventory.bracer.main_rune()
	growth.main = worn.id if worn != null else &""
	growth.luck = player.inventory.stat(&"find", 1.0)
	Sound.play(&"power_up")
	hud.show_message("Level %d" % growth.level(), Palette.GOLD)
	if not ceremonies:
		while growth.waiting > 0:
			_rise(growth.offer()[0])
		return
	# The screen stops the fight itself, and lets it go on when it closes.
	level_view.open_for(growth)


func _rise(rise: int) -> void:
	if rise == Growth.SKIP:
		var gift := player.inventory.growth.skip_xp()
		player.inventory.take_rise(rise)
		hud.show_message("Level skipped   +%d exp" % gift, LevelView.QUIET)
		hud.flash_level()
		return
	var health_before := player.max_health()
	player.inventory.take_rise(rise)
	# More room for health comes filled, but not in a bare run.
	if not Bare.on:
		player.health += maxf(0.0, player.max_health() - health_before)
	hud.show_message("%s%s: %s" % ["%s " % Growth.TIERS[Growth.tier(rise)][0] if Growth.tier(rise) > 0 and not Growth.is_side(rise) else "", Growth.title(rise), "side weapon, level %d" % player.inventory.growth.held(rise) if Growth.is_side(rise) else player.inventory.growth.words(rise)], Growth.color(rise))
	# The fight comes back with light bursting from him: gold for the level, and wider in the colour of what he chose.
	level.add_effect(Burst.create(player.ground, RISE_LIGHT * 0.6, Palette.GOLD))
	level.add_effect(Burst.create(player.ground, RISE_LIGHT, Growth.color(rise)))
	hud.flash_level()


func _input(event: InputEvent) -> void:
	if run_intro != null and run_intro.visible:
		run_intro.handle(event)
		get_viewport().set_input_as_handled()
		return
	if dev_menu != null:
		if dev_menu.visible:
			# Its own fields take every other key.
			if DevMenu.is_key(event) or event.is_action_pressed(&"ui_cancel"):
				dev_menu.close()
				get_viewport().set_input_as_handled()
			elif dev_menu.handle(event):
				get_viewport().set_input_as_handled()
			return
		if DevMenu.is_key(event) and not get_tree().paused and not player.is_dead() and not fall_screen.is_ending():
			open_dev()
			get_viewport().set_input_as_handled()
			return
	if ScreenFrame.any_open() and not pause_menu.visible:
		# Its own controls take the keys. Nothing behind it does. Esc steps back, or pauses over a choice he must make.
		if event.is_action_pressed(&"ui_cancel"):
			if not ScreenFrame.top().back():
				pause_menu.open(not level.is_home, false)
			get_viewport().set_input_as_handled()
		return
	if hoard_view.visible:
		# It takes every key and the mouse, and none reaches the game behind it.
		hoard_view.handle(event)
		get_viewport().set_input_as_handled()
		return
	if fall_screen.hurries(event):
		get_viewport().set_input_as_handled()
		return
	if fall_screen.is_ending() and fall_screen.page == null:
		# Not at once, so the key that was held when the hunt ended does not skip it.
		if event.is_pressed() and not event.is_echo() and fall_screen.ending_age() > ENDING_WAIT:
			# The next hunt is started from the menu, where what he won can be spent.
			fall_screen.close_ending()
			leave()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		_step_back()
		get_viewport().set_input_as_handled()
	elif pause_menu.visible:
		return
	elif open_tab() != MenuTabs.Tab.NONE:
		_menu_input(event)
	elif _open_view() != null:
		return
	elif Bare.on and (event.is_action_pressed(&"bracer") or event.is_action_pressed(&"stats")):
		# He carries nothing to look at.
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"bracer"):
		toggle_bracer()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"stats"):
		toggle_stats()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"map"):
		if not level.is_home and not player.is_dead() and not fall_screen.is_ending():
			minimap.large = not minimap.large
			UiSound.move()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and (player.is_dead() or fall_screen.page != null):
		restart()
	elif event.is_action_pressed(&"use") and (player.is_dead() or fall_screen.page != null):
		hunt_again()


## Keys while the gear or stats are open. The key of the open tab closes it.
func _menu_input(event: InputEvent) -> void:
	var keys: Array[StringName] = [&"bracer", &"stats"]
	for tab: int in keys.size():
		if event.is_action_pressed(keys[tab]):
			if tab == open_tab():
				_close_tab()
			else:
				go_to_tab(tab as MenuTabs.Tab)
			get_viewport().set_input_as_handled()
	# Q and E as shipped: the menus' own keys, to the tab on the left and on the right.
	if event.is_action_pressed(&"skill_3"):
		_step_tab(-1)
	elif event.is_action_pressed(&"skill_4"):
		_step_tab(1)
	elif event.is_action_pressed(&"map"):
		get_viewport().set_input_as_handled()


## The game's own words, bars and map do not show through the Gear and Stats screens. They are only
## made clear, not stopped, so what they count goes on and is there again when the screen closes.
func _show_game_screen() -> void:
	if not is_node_ready():
		return
	# Under a menu, and under a hoard's pick: its words and bars showed through the three prizes.
	var shown := 1.0 if open_tab() == MenuTabs.Tab.NONE and not hoard_view.visible else 0.0
	fall_screen.covered = shown == 0.0
	# The end of a bare run has the screen to itself.
	if Bare.on and (player.is_dead() or fall_screen.page != null):
		shown = 0.0
	hud.modulate.a = shown
	# The map fades itself as it grows, through `modulate`: this is its other handle.
	minimap.self_modulate.a = shown


func open_tab() -> MenuTabs.Tab:
	if bracer_screen.visible:
		return MenuTabs.Tab.GEAR
	return MenuTabs.Tab.STATS if stats_view.visible else MenuTabs.Tab.NONE


## An item that is being dragged keeps its screen open.
func go_to_tab(tab: MenuTabs.Tab) -> void:
	if tab == open_tab() or get_viewport().gui_is_dragging():
		return
	_close_tab()
	if tab == MenuTabs.Tab.GEAR:
		toggle_bracer()
	else:
		toggle_stats()


func _step_tab(way: int) -> void:
	go_to_tab(wrapi(open_tab() + way, 0, MenuTabs.TITLES.size()) as MenuTabs.Tab)


func _close_tab() -> void:
	if bracer_screen.visible:
		if _readying:
			return
		toggle_bracer()
	elif stats_view.visible:
		toggle_stats()


## Once a hunt, the first time he sets foot in a place, a line says whose dead walk there.
func _tell_realm(depth: int) -> void:
	# Under the opening scene no one would read it: it is told when that is over.
	if run_intro != null and run_intro.visible:
		return
	if depth <= 1:
		_realms_told.clear()
	var realm := level.biome.kind
	if _realms_told.has(realm):
		return
	_realms_told.append(realm)
	var line: Array = Lore.LINES[realm]
	hud.show_message("%s. %s" % [line[0], line[1]], REALM_COLOR)


func start_map(depth: int, map_seed: int = randi(), offer := MapOffer.new()) -> void:
	_site_after = 0
	# What he swore lies on every map of the hunt.
	offer.sworn = Oaths.dangers(player.inventory.oaths)
	level.oaths = player.inventory.oaths.duplicate()
	level.build(depth, map_seed, offer)
	player.lowest = 1.0
	_stage = {"health_start": roundi(player.health), "harm": player.harm.duplicate(), "hits": 0, "boss_at": -1.0}
	_stage_seconds = 0.0
	_apply_settings()
	_arrive()
	Sound.play_music(&"dungeon")
	# The stage stands in the corner already: the log tells only of the realm.
	_tell_realm(depth)
	_save()


## No stage: he waits on an empty floor, and the doors into `depth` are drawn. `_open_way` shows them.
func go_home(depth: int) -> void:
	level.build_home(depth)
	_apply_settings()
	_at_map = false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_offers = _way_offers(depth, rng)
	player.inventory.deeds.refill(depth, rng)
	_arrive()
	Sound.play_music(&"title")
	_save()


## The hunt's map before a hunt begins or goes on: here he swears his oaths and takes the first stage.
func _open_way() -> void:
	if not shows_way or is_queued_for_deletion() or not level.is_home:
		return
	map_view.set_map(hunt_map() if roads and level.depth <= Run.LENGTH else null, _path_to(level.depth))
	map_view.set_offers(_offers, level.depth)
	_at_map = true
	Sound.play(&"open")
	map_view.open()


func _arrive() -> void:
	hud.clear_for_new_map()
	player.arrive()
	_travel_view.open()


func _open_view() -> StatsView:
	for view: StatsView in [stats_view]:
		if view.visible:
			return view
	return null


## Nothing is left on the map: the count of the map says so. Its gold is paid at the boss's fall.
func _sweep() -> void:
	hud.show_swept()
	hud.show_message("Map swept", Color(1.0, 0.8, 0.45))


## The boss has fallen: the gold a swept map paid is paid here. With the dead coming on after him no map
## is ever empty, so the sweep itself pays nothing now.
func _pay_for_boss() -> void:
	var gold := SWEEP_GOLD + SWEEP_GOLD_PER_DEPTH * level.depth
	player.inventory.add_gold(gold)
	hud.show_message("Boss slain   +%d gold" % gold, Color(1.0, 0.8, 0.45))


## A deed is done: it pays at once, wherever he is.
func _reward(deed: Deeds.Deed) -> void:
	player.inventory.earn_renown(deed.renown)
	Sound.play(&"streak")
	hud.show_message("Deed done: %s   +%d renown" % [deed.text(), deed.renown], Palette.RENOWN)


## The hunt's map, drawn the first time it is asked for and again when the hunt is another.
func hunt_map() -> HuntMap:
	var inventory := player.inventory
	if inventory.hunt_seed == 0:
		# Its own dice: the game's shared ones would roll differently for everything after.
		var dice := RandomNumberGenerator.new()
		dice.randomize()
		inventory.hunt_seed = maxi(1, dice.randi())
		inventory.hunt_path.clear()
	if _map == null or _map.seed_used != inventory.hunt_seed:
		_map = HuntMap.build(inventory.hunt_seed, smith_odds, shrine_odds, cairn_odds, site_odds, trove_odds, shop_odds, omen_odds, elite_odds)
		if own_cairns and inventory.grave_gift >= 0:
			_map.raise_cairn(inventory.grave_stage, inventory.grave_gift, inventory.grave_by)
	return _map


## His path, cut or filled to say he stands before `stage`. A stage he came to by no road of the map leaves its row open.
func _path_to(stage: int) -> Array[int]:
	var path := player.inventory.hunt_path
	while path.size() > stage - 1:
		path.pop_back()
	while path.size() < stage - 1:
		path.append(-1)
	return path


## The doors he may take into `stage`: those the roads of the hunt's map lead to from where he stands.
## Past the map's top, as in the depths below, three doors are rolled as before.
func _way_offers(stage: int, rng: RandomNumberGenerator) -> Array[MapOffer]:
	var doors := hunt_map().offers(_path_to(stage)) if roads and stage >= 1 and stage <= Run.LENGTH else ([] as Array[MapOffer])
	return doors if not doors.is_empty() else MapOffer.doors(stage, rng)


## Marks the door he takes into `stage` on his path.
func _walk(stage: int, offer: MapOffer) -> void:
	if not roads or stage < 1 or stage > Run.LENGTH:
		return
	var path := _path_to(stage)
	path.append(hunt_map().column_of(path, offer))


func _choose_next(stage: int) -> void:
	_save()
	_next_stage = stage
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_offers = _way_offers(stage, rng)
	# On the hunt's map the smith, the shrines and the cairns stand where they were set when it was drawn.
	if roads and stage <= Run.LENGTH:
		map_view.set_map(hunt_map(), _path_to(stage))
		map_view.set_offers(_offers, stage, true)
		map_view.open()
		return
	# Off the map the dice below are thrown anew each time the way on is shown.
	for door: MapOffer in _offers:
		door.smith = false
		door.shrine = false
		door.cairn = false
		door.cairn_gift = -1
		door.cairn_by = ""
	# Rarely Brokk waits on one of the three roads. Not before an end boss: that door has enough to say.
	if not Run.is_last(stage) and _fate.randf() < smith_odds:
		_offers[_fate.randi() % _offers.size()].smith = true
	# And rarely a shrine of Hel stands on a road, never the smith's: a card's picture has room for one of them.
	if not Run.is_last(stage) and _fate.randf() < shrine_odds:
		var bare: Array[MapOffer] = _offers.filter(func(door: MapOffer) -> bool: return not door.smith)
		# With one road on, the smith may have taken it.
		if not bare.is_empty():
			bare[_fate.randi() % bare.size()].shrine = true
	# And more rarely still the cairn of one who fell here before, on a road that holds neither.
	# His own cairn is no chance: it stands on the stage where he last fell, until he takes its door.
	var own := player.inventory.grave_stage == stage and player.inventory.grave_gift >= 0 and own_cairns
	if not Run.is_last(stage) and (_fate.randf() < cairn_odds or own):
		var empty: Array[MapOffer] = _offers.filter(func(door: MapOffer) -> bool: return not door.smith and not door.shrine)
		if not empty.is_empty():
			var mound: MapOffer = empty[_fate.randi() % empty.size()]
			mound.cairn = true
			if own:
				mound.cairn_gift = player.inventory.grave_gift
				mound.cairn_by = player.inventory.grave_by
	map_view.set_map(hunt_map() if roads and stage <= Run.LENGTH else null, _path_to(stage))
	map_view.set_offers(_offers, stage, true)
	map_view.open()


## The map was closed. On the way he must choose, so it opens again. Before a hunt goes on it was Esc: back to the start menu.
func _keep_choosing() -> void:
	if is_queued_for_deletion():
		return
	if _next_stage > 0:
		map_view.open()
	elif _at_map:
		leave()


## The room's own reward, when it is not something that lies on the ground.
func _give_reward() -> void:
	if Bare.on:
		return
	# A map won from the edge of death pays a soul of its own: the close call is remembered as a win, not a fright.
	var thread := Player.thread_words(player.lowest)
	if thread != "":
		player.inventory.earn_souls(1)
		# Remembered with the road, so the hunt's end can say how often it hung by one.
		player.inventory.road[level.depth] = int(player.inventory.road.get(level.depth, 0)) | MapOffer.WON_THREAD
		hud.show_message(thread, Player.THREAD_COLOR)
		Sound.play(&"norns")
	# The boss's soul is his whatever happens next. A fall keeps it.
	var souls := Inventory.souls_for(level.depth) + level.offer.souls()
	player.inventory.earn_souls(souls)
	var words := "+ %d %s" % [souls, "soul" if souls == 1 else "souls"]
	if level.offer.renown() > 0:
		player.inventory.earn_renown(level.offer.renown())
		words += "    + %d renown" % level.offer.renown()
	var color := Palette.SOUL
	match level.offer.reward:
		MapOffer.Reward.REST:
			# Held back when its boss offers a support rune beside it: he takes one of the two (_settle_room).
			if not level.reward_held:
				player.heal(player.max_health() * MapOffer.REWARD_REST)
				words = "You rest, and your wounds close    " + words
				color = MapOffer.REWARD_COLORS[MapOffer.Reward.REST]
	Sound.play(&"equip")
	hud.show_message(words, color)


## What he chose at a rest site: to rest, or to work on one rune or side weapon, which gains a level.
## Then the way on, from the stage after it.
func _rest_at_site(choice: int) -> void:
	var said := site_view.choice(choice)
	var kind: int = said.get("kind", SiteView.Kind.REST)
	var worked := false
	if kind == SiteView.Kind.RUNE:
		worked = player.inventory.raise_rune(said["rune"] as Rune)
		if worked:
			hud.show_message("You worked by the fire: %s is now level %d" % [(said["rune"] as Rune).title, (said["rune"] as Rune).level], said["color"])
	elif kind == SiteView.Kind.SIDE:
		worked = player.inventory.raise_side(said["rise"])
		if worked:
			hud.show_message("You worked by the fire: %s is now level %d" % [player.inventory.growth.side_title(said["rise"]), player.inventory.growth.held(said["rise"])], said["color"])
	_log_room("Rest site", "work" if worked else "rest")
	if worked:
		Sound.play(&"power_up")
	else:
		var wounded := player.health
		player.heal(player.max_health() * MapOffer.SITE_HEAL)
		hud.show_message("You rested by the fire: +%d health" % roundi(player.health - wounded), MapOffer.SITE_COLOR)
		Sound.play(&"rest")
	_after_room()


## A treasure room: a rich chest's three prizes, by dice of the hunt's seed and the stage, and no fight for them.
func _open_trove(stage: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([player.inventory.hunt_seed, stage, "trove"])
	var prizes: Array[Loot] = []
	level.tell_loot()
	for i: int in Chest.PRIZES[Chest.Tier.RICH]:
		prizes.append(Loot.choice(stage, player.inventory.stat(&"find", 1.0) - 1.0, dice))
	Loot.one_orb(prizes, dice)
	player.inventory.fresh_artifacts(prizes, dice)
	_trove_open = true
	_open_hoard(prizes, Chest.Tier.RICH, player.ground)
	# Without the ceremony the best of them was taken at once.
	if not hoard_view.visible:
		_trove_open = false
		_after_room()


const ALTAR_BLOOD := 0.25
const ALTAR_GOLD := 30
const ALTAR_HEAL := 0.2
const HUNTER_GOLD := 70
const HUNTER_EMBERS := 2
const BONES_STAKE := 50
const BONES_WIN := 150
const BONES_BLOOD := 0.2


## An omen: which one, and how its bones fall, by dice of the hunt's seed and the stage.
func _open_omen(stage: int) -> void:
	# Without the ceremony he walks on.
	if not ceremonies:
		_after_room()
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([player.inventory.hunt_seed, stage, "omen"])
	_omen = omen(dice.randi() % MapOffer.OMENS, dice)
	omen_view.open_for(_omen)


func _heed(card: int) -> void:
	var taken: Dictionary = _omen.cards[card]
	var said: String = (taken.take as Callable).call()
	_log_room(_omen.title, "%s: %s" % [taken.title, said])
	_omen = {}
	_after_room()


## One artifact he lacks, or an ember when he holds every one that fits. What was given, in words.
func _omen_artifact(dice: RandomNumberGenerator) -> String:
	var relics: Array[Loot] = [Loot.of_artifact(Artifacts.roll(dice))]
	player.inventory.fresh_artifacts(relics, dice)
	if relics[0].kind != Loot.Kind.ARTIFACT:
		player.inventory.add_orbs(Orb.Kind.EMBER, 1)
		return "+ 1 Dwarven Ember"
	return player.inventory.take_artifact(relics[0].artifact)


## What he bleeds for a card that asks blood: a share of his full health, never his last.
func _bleed(share: float) -> void:
	player.health = maxf(1.0, player.health - player.max_health() * share)
	player.lowest = minf(player.lowest, player.health / player.max_health())


## The omen of that kind: its title, its line, and its cards. A card's `take` does it and says what came of it;
## `can` is false where he cannot pay. The last card always walks on.
func omen(kind: int, dice: RandomNumberGenerator) -> Dictionary:
	var relic_color := MapOffer.REWARD_COLORS[MapOffer.Reward.ARTIFACTS]
	var gold_color := Loot.GOLD_COLOR
	var ember_color := MapOffer.REWARD_COLORS[MapOffer.Reward.ORBS]
	var walk := {title = "Walk on", says = "Leave it be.", color = MapOffer.OMEN_COLOR, picture = &"eye", can = true,
		take = func() -> String: return "nothing"}
	var blood := func(share: float) -> bool: return player.health > player.max_health() * share + 1.0
	var tell := func(words: String, color: Color) -> String:
		hud.show_message(words, color)
		return words
	if kind == 0:
		return {title = "Hel's altar", line = "Old blood has dried on the stone. It wants more.", cards = [
			{title = "Bleed on it", says = "Lose %d%% of your health. Take an artifact." % roundi(ALTAR_BLOOD * 100.0), color = relic_color, picture = &"relic_claw",
				can = blood.call(ALTAR_BLOOD), take = func() -> String:
					_bleed(ALTAR_BLOOD)
					Sound.play(&"equip")
					return tell.call(_omen_artifact(dice), relic_color)},
			{title = "Leave an offering", says = "Pay %d gold. %d%% of your health back." % [ALTAR_GOLD, roundi(ALTAR_HEAL * 100.0)], color = MapOffer.SITE_COLOR, picture = &"rest",
				can = player.inventory.gold >= ALTAR_GOLD, take = func() -> String:
					player.inventory.spend_gold(ALTAR_GOLD)
					var wounded := player.health
					player.heal(player.max_health() * ALTAR_HEAL)
					Sound.play(&"rest")
					return tell.call("The stone is pleased: +%d health" % roundi(player.health - wounded), MapOffer.SITE_COLOR)},
			walk]}
	if kind == 1:
		return {title = "A fallen hunter", line = "He lies where the road bends, his pack unopened. You can carry one thing more.", cards = [
			{title = "Take his purse", says = "+%d gold." % HUNTER_GOLD, color = gold_color, picture = &"coin", can = true, take = func() -> String:
				player.inventory.add_gold(HUNTER_GOLD)
				Sound.play(&"equip")
				return tell.call("+%d gold" % HUNTER_GOLD, gold_color)},
			{title = "Take his embers", says = "+%d Dwarven Embers." % HUNTER_EMBERS, color = ember_color, picture = &"ember", can = true, take = func() -> String:
				player.inventory.add_orbs(Orb.Kind.EMBER, HUNTER_EMBERS)
				Sound.play(&"equip")
				return tell.call("+ %d Dwarven Embers" % HUNTER_EMBERS, ember_color)},
			walk]}
	# How the bones fall is settled before he stakes anything.
	var lucky := dice.randf() < 0.5
	return {title = "The bone thrower", line = "A hooded man rattles knucklebones in a cup. Even odds, he says.", cards = [
		{title = "Stake your gold", says = "Pay %d gold. Half the time, %d back." % [BONES_STAKE, BONES_WIN], color = gold_color, picture = &"relic_knuckle",
			can = player.inventory.gold >= BONES_STAKE, take = func() -> String:
				player.inventory.spend_gold(BONES_STAKE)
				if not lucky:
					return tell.call("The bones fall badly: %d gold lost" % BONES_STAKE, Palette.WORSE)
				player.inventory.add_gold(BONES_WIN)
				Sound.play(&"equip")
				return tell.call("The bones fall well: +%d gold" % BONES_WIN, gold_color)},
		{title = "Stake your blood", says = "Lose %d%% of your health. Half the time, an artifact." % roundi(BONES_BLOOD * 100.0), color = relic_color, picture = &"relic_claw",
			can = blood.call(BONES_BLOOD), take = func() -> String:
				_bleed(BONES_BLOOD)
				if not lucky:
					return tell.call("The bones fall badly: your blood for nothing", Palette.DANGER)
				Sound.play(&"equip")
				return tell.call(_omen_artifact(dice), relic_color)},
		walk]}


## A merchant: artifacts he lacks, mead and an ember, each once and for gold, and gold for what he sells.
## By dice of the hunt's seed and the stage.
func _open_shop(stage: int) -> void:
	# Without the ceremony no one stops to trade.
	if not ceremonies:
		_after_room()
		return
	merchant_view.open_for(player.inventory, shop_wares(stage), shop_sales())


## What the merchant buys of him: each support rune in his bracer and each side weapon, for gold. Sold, it
## is gone: the one way to be rid of a support or a side weapon and have something for it.
func shop_sales() -> Array[Dictionary]:
	var bag := player.inventory
	var sales: Array[Dictionary] = []
	for socket: int in bag.bracer.socket_count:
		var rune := bag.bracer.sockets[socket]
		if rune == null or rune.is_skill():
			continue
		sales.append({title = rune.title, says = "Support rune, level %d" % rune.level, price = bag.support_worth(rune),
			color = rune.color, rune = rune, sold = false,
			sell = func() -> int:
				var paid := bag.sell_support(bag.bracer.sockets.find(rune))
				if paid > 0:
					hud.show_message("Sold %s: + %d gold" % [rune.title, paid], Loot.GOLD_COLOR)
				return paid})
	var cast := bag.bracer.main_rune()
	for rise: int in bag.growth.sides():
		var named := bag.growth.side_title(rise)
		sales.append({title = named, says = "Side weapon, level %d%s" % [bag.growth.held(rise), ", evolved" if bag.growth.is_evolved(rise) else ", silent: it is the skill you cast" if cast != null and cast.id == Growth.SIDE[rise - Growth.SIDE_BASE] else ""], price = bag.side_worth(rise),
			color = Growth.color(rise), rune = Growth.side_rune(rise), sold = false,
			sell = func() -> int:
				var paid := bag.sell_side(rise)
				if paid > 0:
					hud.show_message("Sold %s: + %d gold" % [named, paid], Loot.GOLD_COLOR)
				return paid})
	return sales


func shop_wares(stage: int) -> Array[Dictionary]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([player.inventory.hunt_seed, stage, "shop"])
	var relics: Array[Loot] = []
	for i: int in MapOffer.SHOP_ARTIFACTS:
		relics.append(Loot.of_artifact(Artifacts.roll(dice)))
	player.inventory.fresh_artifacts(relics, dice)
	var wares: Array[Dictionary] = []
	for relic: Loot in relics:
		# One that became an ember (he holds every artifact that fits) is not laid out: the ember row sells those.
		if relic.kind != Loot.Kind.ARTIFACT:
			continue
		var id := relic.artifact
		wares.append({title = Artifacts.title(id), says = Artifacts.says(id), price = MapOffer.SHOP_ARTIFACT_PRICE, color = relic.color(),
			picture = StringName("relic_%s" % id), sold = false,
			buy = func() -> void: hud.show_message(player.inventory.take_artifact(id), relic.color())})
	wares.append({title = "Horn of mead", says = "%d%% of your health back." % roundi(MapOffer.SHOP_MEAD_HEAL * 100.0), price = MapOffer.SHOP_MEAD_PRICE,
		color = MapOffer.SITE_COLOR, picture = &"rest", sold = false,
		buy = func() -> void:
			var wounded := player.health
			player.heal(player.max_health() * MapOffer.SHOP_MEAD_HEAL)
			hud.show_message("You drank: +%d health" % roundi(player.health - wounded), MapOffer.SITE_COLOR)})
	wares.append({title = "Dwarven Ember", says = "New bonuses for a bracer.", price = MapOffer.SHOP_EMBER_PRICE,
		color = MapOffer.REWARD_COLORS[MapOffer.Reward.ORBS], picture = &"ember", sold = false,
		buy = func() -> void:
			player.inventory.add_orbs(Orb.Kind.EMBER, 1)
			hud.show_message("+ 1 Dwarven Ember", MapOffer.REWARD_COLORS[MapOffer.Reward.ORBS])})
	return wares


## The stage he fought on is over: one line of how it went. Once a stage, whatever ends it first.
## `outcome`: cleared (a portal took him), died, abandoned (he gave the hunt up), quit (he left the game).
func _log_stage(outcome: String) -> void:
	if _stage.is_empty():
		return
	var began := _stage
	_stage = {}
	_hunt_seconds += _stage_seconds
	if run_log_path == "" or level.is_home:
		return
	var harm := {}
	for attacker: String in player.harm:
		var share: float = player.harm[attacker] - float((began["harm"] as Dictionary).get(attacker, 0.0))
		if share > 0.0:
			harm[attacker] = snappedf(share, 0.01)
	var row := _log_row("stage", level.depth)
	row.merge({"room": level.offer.title(), "mood": level.offer.dangers.size(), "elite": level.offer.elite, "boss": Level.END_TITLES[level.boss_kind] if level.boss_kind >= 0 else "",
		"outcome": outcome, "boss_fell": level.boss_fell, "seconds": snappedf(_stage_seconds, 0.1), "boss_seconds": snappedf(float(began["boss_at"]), 0.1),
		"clock_left": snappedf(level.time_left, 0.1), "health_start": began["health_start"], "lowest": snappedf(player.lowest, 0.01),
		"hits": began["hits"], "harm": harm, "killer": player.last_hit_by if outcome == "died" else "",
		"kills": level.kills, "streak": level.best_streak, "chests": [level.chests_opened, level.chests_here]})
	RunLog.append(run_log_path, row)


## A room without a fight, and what he chose there.
func _log_room(room: String, choice: String) -> void:
	if run_log_path == "":
		return
	var row := _log_row("room", _site_after - 1)
	row.merge({"room": room, "choice": choice})
	RunLog.append(run_log_path, row)


## The hunt is over: won, died or abandoned. `seconds` counts the fighting of this sitting only.
func _log_hunt(outcome: String) -> void:
	if run_log_path == "":
		return
	var row := _log_row("hunt", level.depth)
	row.merge({"outcome": outcome, "seconds": snappedf(_hunt_seconds, 0.1), "killer": player.last_hit_by if outcome == "died" else "",
		"path": player.inventory.hunt_path.duplicate(), "rises": player.inventory.growth.taken.duplicate()})
	RunLog.append(run_log_path, row)


## What every line says: when, which hunt and stage, and what he is and carries.
func _log_row(kind: String, stage: int) -> Dictionary:
	var runes: Array[String] = []
	for spec: SkillSpec in player.inventory.bracer.resolve():
		runes.append(String(spec.rune.id))
		for support: Rune in spec.supports:
			runes.append("+" + String(support.id))
	var sides: Array[String] = []
	for spec: SkillSpec in player.inventory.side_specs():
		sides.append(String(spec.rune.id))
	return {"kind": kind, "at": int(Time.get_unix_time_from_system()), "hunt": player.inventory.hunt_seed, "stage": stage,
		"health": roundi(player.health), "max_health": roundi(player.max_health()), "level": player.inventory.growth.level(), "gold": player.inventory.gold,
		"runes": runes, "sides": sides, "artifacts": player.inventory.artifacts.held.map(func(id: StringName) -> String: return String(id))}


## A room without a fight is behind him: the way on, from the stage after it.
func _after_room() -> void:
	get_tree().paused = false
	var after := _site_after
	if level.is_home:
		_site_after = 0
		go_home(after)
		_open_way()
	else:
		_choose_next(after)


## The stage he takes on the hunt's map.
func _choose(offer: MapOffer) -> void:
	_at_map = false
	if offer.site and (_next_stage > 0 or level.is_home):
		# A rest site: no fight, no gift of the gods. The stage is behind him once he has chosen there.
		# So too when a hunt is taken up again: one may stand among its doors.
		var stage := _next_stage if _next_stage > 0 else level.depth
		_walk(stage, offer)
		_site_after = stage + 1
		_next_stage = 0
		if offer.trove:
			_open_trove(stage)
			return
		if offer.shop:
			_open_shop(stage)
			return
		if offer.omen:
			_open_omen(stage)
			return
		if not ceremonies:
			_rest_at_site(SiteView.REST)
			return
		site_view.open_for(player)
		return
	if _next_stage > 0:
		# Before the door opens, the gods give him something for the road.
		_door = offer
		_door_stage = _next_stage
		_walk(_next_stage, offer)
		_next_stage = 0
		_gifts_left = offer.gifts()
		# A quiet road lets wounds close a little, before any bargain is struck on it.
		# Through heal, so the Oath of Blood halves it.
		var wounded := player.health
		player.heal(player.max_health() * offer.rest())
		_rested = player.health - wounded
		if _rested >= 1.0:
			Sound.play(&"rest")
		if offer.shrine:
			# After the road's rest, and never his last breath: the shrine drinks, it does not kill.
			var before_shrine := player.health
			player.health = maxf(1.0, player.health - player.max_health() * MapOffer.SHRINE_PRICE)
			_drunk = before_shrine - player.health
			Sound.play(&"shrine")
		if not _offer_gift():
			_make_ready()
		return
	# The first stage of a hunt, or the one it is taken up again at: no gift before it, but time to make ready.
	_walk(level.depth, offer)
	_door = offer
	_door_stage = level.depth
	if level.depth > 1:
		_make_ready()
	else:
		_go_through()


## Shows the next gift that waits behind the door. False when there is none left to give.
func _offer_gift() -> bool:
	if _gifts_left <= 0:
		return false
	var carried: Array[StringName] = []
	for spec: SkillSpec in player.inventory.bracer.resolve():
		carried.append(spec.rune.id)
	var gifts := player.inventory.blessings.offer(player.inventory.rng, carried)
	if gifts.is_empty():
		_gifts_left = 0
		return false
	var second := _gifts_left < _door.gifts()
	_gifts_left -= 1
	# Twice on the way, the last card may be had twice over for a wound: a hunt can turn on it.
	var bargain := -1
	if not second and Blessings.BARGAIN_STAGES.has(_door_stage) and gifts.size() == Blessings.OFFERED and player.inventory.blessings.can_double(gifts[-1]):
		bargain = gifts.size() - 1
	# Rarely the Norns smile instead. Their own dice, so nothing else in the hunt rolls differently.
	var lucky := -1
	if not second and bargain < 0 and gifts.size() == Blessings.OFFERED and _luck.randf() < luck_odds and player.inventory.blessings.can_double(gifts[Blessings.LUCKY_CARD]):
		lucky = Blessings.LUCKY_CARD
	blessing_view.set_offers(gifts, second, bargain, lucky)
	if lucky >= 0:
		Sound.play(&"norns")
	# The screen stops the game itself.
	blessing_view.open()
	return true


func _bless(blessing: int) -> void:
	var health_before := player.max_health()
	var bargained := blessing_view.bargained
	var lucked := blessing_view.lucked
	player.inventory.take_blessing(blessing)
	if bargained or lucked:
		player.inventory.take_blessing(blessing)
	# More room for health comes filled.
	player.health += maxf(0.0, player.max_health() - health_before)
	if bargained:
		# Hel takes her share, but never the last of him.
		player.health = maxf(1.0, player.health - player.max_health() * Blessings.BARGAIN_PRICE)
	if _offer_gift():
		return
	_make_ready()
	if lucked:
		hud.show_message("The Norns smile: %s, twice" % Blessings.title(blessing), Palette.GOLD)
	elif bargained:
		hud.show_message("Hel's bargain: %s, twice" % Blessings.title(blessing), BlessingView.BARGAIN)
	else:
		hud.show_message("%s: %s" % [Blessings.title(blessing), Blessings.text(blessing)], Blessings.color(blessing))


## On to the stage behind the door he picked.
## The door is chosen and the gods have given: before it opens he may use his orbs, and goes on when he says so.
func _make_ready() -> void:
	if _door == null or not ready_stop:
		_go_through()
		return
	_readying = true
	bracer_screen.set_ready(_door_stage)
	if stats_view.visible:
		stats_view.close()
	bracer_screen.visible = true
	get_tree().paused = true


func _back_to_ready() -> void:
	if _readying and not is_queued_for_deletion():
		bracer_screen.visible = true
		get_tree().paused = true


func _ready_done() -> void:
	if not _readying:
		return
	_readying = false
	bracer_screen.set_ready(0)
	bracer_screen.visible = false
	get_tree().paused = false
	_go_through()


func _go_through() -> void:
	if _door != null and level.is_home:
		# No road led here, so he met no one on it.
		var first := _door
		_door = null
		start_map(_door_stage, randi(), first)
		hud.announce(Run.title(level.depth), first.title(), first.color(), player.position + Vector2.DOWN)
		return
	if _door != null:
		var stage := _door_stage
		var offer := _door
		_door = null
		# Wounds go with him through the door. Only a new hunt makes him whole.
		var wounds := player.max_health() - player.health
		start_map(stage, randi(), offer)
		if _rested >= 1.0:
			hud.show_message("The quiet road closed your wounds: +%d health" % roundi(_rested), Color(0.55, 0.9, 0.6))
		_rested = 0.0
		if offer.shrine:
			player.inventory.road[stage] = int(player.inventory.road.get(stage, 0)) | MapOffer.MET_SHRINE
			hud.show_message("Hel's shrine drank %d health: the boss here yields %d more souls" % [roundi(_drunk), MapOffer.SHRINE_SOULS], MapOffer.SHRINE_COLOR)
		_drunk = 0.0
		if offer.cairn:
			# One plain gift he may still hold, by the meetings' own dice. Before his health is set, as with the smith.
			var left: Array[int] = player.inventory.blessings.offer(_fate).filter(func(gift: int) -> bool: return not Blessings.is_joined(gift) and not Blessings.is_runed(gift))
			var is_own := offer.cairn_gift >= 0
			# His own cairn gives back what it kept, if he can still hold more of it; else another, like any cairn.
			if is_own and player.inventory.blessings.is_open(offer.cairn_gift):
				left = [offer.cairn_gift] as Array[int]
			if is_own:
				player.inventory.empty_cairn()
			if not left.is_empty():
				player.inventory.take_blessing(left[0])
				player.inventory.road[stage] = int(player.inventory.road.get(stage, 0)) | MapOffer.MET_CAIRN
				Sound.play(&"cairn")
				hud.show_message(("Your own cairn%s kept this for you: %s" % ["" if offer.cairn_by == "" else ", where %s felled you," % offer.cairn_by, Blessings.title(left[0])]) if is_own
					else "From a fallen hunter's cairn: %s" % Blessings.title(left[0]), MapOffer.CAIRN_COLOR)
		if offer.smith:
			player.inventory.smith_work()
			player.inventory.road[stage] = int(player.inventory.road.get(stage, 0)) | MapOffer.MET_SMITH
			Sound.play(&"anvil")
			hud.show_message("Brokk's work: %d Dwarven Embers" % Inventory.SMITH_EMBERS, MapOffer.SMITH_COLOR)
		player.health = maxf(1.0, player.max_health() - wounds)
		hud.announce(Run.title(stage), offer.title(), offer.color(), player.position + Vector2.DOWN)


## Through a portal: from home to a map, or from a map to home.
func _travel() -> void:
	# The player may have left for the title in the same frame.
	if is_queued_for_deletion():
		return
	if Bare.on:
		if player.won:
			fall_screen.show_bare_ending(level)
			_show_game_screen()
		else:
			_start_bare_stage(level.depth + 1, true)
		return
	# A point below the player puts the words above him.
	if not level.is_home:
		if _next_depth() > level.depth:
			player.inventory.deeds.cleared(level.offer)
			if Run.is_last(level.depth):
				var won_before: bool = player.inventory.records["wins"] >= 1
				if level.depth == Run.LENGTH:
					player.inventory.take_trophy(level.boss_kind, level.offer.dangers.size() >= MapOffer.CURSED)
					player.inventory.keep_oaths()
				player.inventory.end_run(level.depth, true)
				_log_hunt("won")
				if level.depth == Run.LENGTH and won_before:
					_descend()
					return
				Sound.play(&"streak", 0.0, 0.5)
				var below := Run.is_depths(level.depth)
				var gifts := player.inventory.blessings.taken.duplicate()
				var road := player.inventory.road.duplicate()
				var reached := player.inventory.growth.level()
				var relics := player.inventory.artifacts.held.duplicate()
				_begin_anew()
				fall_screen.show_ending(below, not below and not won_before, gifts, road, reached, relics)
				return
			_choose_next(_next_depth())
			return
		go_home(_next_depth())
		_open_way()


func _give_up() -> void:
	pause_menu.visible = false
	# A choice left open goes with the hunt, and the way on is not asked again.
	var choosing := ScreenFrame.any_open()
	_next_stage = 0
	ScreenFrame.close_all()
	get_tree().paused = false
	# Given up over a choice, the stage behind him is counted already: travelling again would count it twice
	# and ask the way on anew.
	if not choosing and _next_depth() > level.depth:
		# The portal already had him: the map counts.
		_travel()
		return
	_log_stage("abandoned")
	_log_hunt("abandoned")
	player.inventory.end_run(level.depth, false)
	_begin_anew()
	leave()


func toggle_bracer() -> void:
	if _readying:
		# Making ready ends with Continue alone. From the Stats page this is the way back to it.
		if stats_view.visible:
			stats_view.close()
		_back_to_ready()
		return
	bracer_screen.visible = not bracer_screen.visible
	Sound.play(&"open")
	get_tree().paused = bracer_screen.visible


func toggle_stats() -> void:
	Sound.play(&"open")
	if stats_view.visible:
		stats_view.close()
		return
	if _readying:
		bracer_screen.visible = false
	get_tree().paused = true
	stats_view.open()


## Back to the title screen. Gear and depth are already saved by then.
func leave() -> void:
	_log_stage("quit")
	_save()
	get_tree().paused = false
	var title: Title = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	title.save_path = save_path
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	queue_free()


## After a fall, back to the start menu: what he earned is spent there, and the next hunt begins there.
func restart() -> void:
	leave()


## The hunt is won, and he has won before: the way down opens. Wounds go with him.
func _descend() -> void:
	var wounds := player.max_health() - player.health
	start_map(Run.DEPTHS, randi())
	player.health = maxf(1.0, player.max_health() - wounds)
	Sound.play(&"streak", 0.0, 0.5)
	hud.announce(Run.title(Run.DEPTHS), "The hunt is won. Its queen is not.", HEL_COLOR, player.position + Vector2.DOWN)


## From a fall straight into the next hunt: no way round by the menu. He takes the quiet door, under the oaths he had sworn.
func hunt_again() -> void:
	if Bare.on:
		_start_bare()
		return
	_begin_anew()
	var sworn := player.inventory.oaths
	# On the hunt's map the doors stand shuffled, so it is looked for.
	var quiet := _offers[0]
	for door: MapOffer in _offers:
		if door.dangers.size() < quiet.dangers.size():
			quiet = door
	_walk(1, quiet)
	start_map(1, randi(), quiet)
	var under := "" if sworn.is_empty() else ", sworn: %s" % Oaths.names(sworn)
	hud.announce("A new hunt", "%s%s" % [quiet.title(), under], quiet.color(), player.position + Vector2.DOWN)


## The hunt is over and counted. He has what a new hunter has, and no stage is built.
func _begin_anew() -> void:
	_run_over = false
	_stage = {}
	_hunt_seconds = 0.0
	player.inventory.new_run()
	player.harm.clear()
	go_home(1)


## Esc closes whatever is open. With nothing open, it pauses.
func _step_back() -> void:
	if bracer_screen.visible:
		if not bracer_screen.put_back():
			toggle_bracer()
	elif _open_view() != null:
		_open_view().close()
	elif pause_menu.visible:
		pause_menu.back()
	else:
		get_tree().paused = true
		pause_menu.open(not level.is_home)


func _apply_settings() -> void:
	_darkness.color = Settings.darkness() * level.biome.light


## The map counts as cleared once the portal has him, even if he leaves the game on the way.
func _next_depth() -> int:
	var cleared := not level.is_home and level.portal != null and level.portal.is_taking()
	# A rest site he has been through counts as a stage behind him, though no level was built for it.
	return maxi(level.depth + int(cleared), _site_after)


## Runs on every inventory change and every new map, so quitting at any time is safe.
func _save() -> void:
	_gold_age = -1.0
	# After a fall the file already holds the next hunt, whatever he still carries on screen.
	if Bare.on:
		return
	var kept := player.inventory.after_run() if _run_over else player.inventory
	if save_path != "" and not SaveFile.write(save_path, kept, 1 if _run_over else _next_depth()):
		hud.show_message("Could not save the game!", Palette.DANGER)
