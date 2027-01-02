class_name Main
extends Node
## A run: one stage after another until he falls or is out. Between runs is the start menu.

## How far the light of a level taken reaches from him.
const RISE_LIGHT := 150.0
## And how far the light of a hoard's prize reaches from its chest.
const PRIZE_LIGHT := 130.0
## The colour of the line that names a realm.
const REALM_COLOR := Color(0.78, 0.82, 0.95)
## What a boss pays each time but the first.
## How long the fight holds its breath as a socket opens, and how slow it is then.
const SOCKET_FREEZE := 0.06
const SOCKET_SLOW := 0.5

## Set before the scene enters the tree. Empty turns saving off, as scripted playtests need.
var save_path := "user://save.json"
## The skill the run begins with (Bare). Set before the scene enters the tree.
var bare: StringName = &"mjolnir"
## The fighting of the run so far, in seconds.
var _bare_seconds := 0.0
## Turns the numbers of the run.
var dev_menu := DevMenu.new()
## What outlasts the run: his souls, what they bought, and what he has slain and found. The run itself is
## never saved.
var keep := Saga.new()
## Whether each stage begins with its own scene. The scripted runs switch it off.
var shows_intro := true
var run_intro := RunIntro.new()
## The places he has been told of on this run.
var _realms_told: Array[Biome.Kind] = []
## Whether a hoard is opened with its ceremony, which stops the fight. Tests that only fight turn it off.
var ceremonies := true
## How long the stage lasts for him, before he takes what he is offered.
var _clock_before := 0.0
## Whether the game teaches itself to him: cards for whom he meets, and the lessons of a first hunt. The start menu
## turns it on. Scripted runs leave it off.
var teaches := false
## Seconds he sees one he has not met before its card stops the fight.
const MEET_WAIT := 0.45
var meet_view := MeetView.new()
## Those whose card is still to come, each [his likeness, title, words], and in how long. One who falls in that moment
## is shown all the same.
var _to_meet: Array[Array] = []
var _meet_in := 0.0
## The lessons of a first hunt, in the order they are given, and the name each is kept under once he has done it.
const LESSONS: Array[StringName] = [&"move", &"hammer", &"dodge", &"horde"]
const LESSON := "lesson: "
## Blows he may take without dodging before he is told the key once more.
const UNDODGED := 3
const END_LESSON := "Your souls and your cards outlast every hunt."
var _undodged := 0

@onready var level: Level = $Level
@onready var player: Player = $Level/Actors/Player
@onready var hud: Hud = $Interface/Hud
@onready var pause_menu: PauseMenu = $Interface/PauseMenu
var touch_pad := TouchPad.new()
@onready var _travel_view: TravelView = $Interface/TravelView
@onready var minimap: Minimap = $Interface/Minimap
@onready var _darkness: CanvasModulate = $Level/Darkness
## The first station on the new frame, which stops the game itself.
var fall_screen := FallScreen.new()
## Whether he hunts with the card Odin lent him.
var _lent := false
var hoard_view := HoardView.new()
var level_view := LevelView.new()
var exp_bar: ExpBar


func _ready() -> void:
	BalanceFile.load_once()
	_read_keep()
	Settings.load_once()
	Sound.apply_settings()
	# The arrowhead where he chooses, the aiming ring while he fights.
	var pointer := Pointer.new()
	pointer.aiming = func() -> bool: return level != null and not player.is_dead()
	add_child(pointer)
	pause_menu.settings_changed.connect(_apply_settings)
	# A choice he must make stays open under the pause menu, and the fight stays stopped.
	pause_menu.resumed.connect(func() -> void:
		get_tree().paused = ScreenFrame.any_open()
		if ScreenFrame.any_open():
			ScreenFrame.top().resumed())
	pause_menu.left.connect(leave)
	pause_menu.dev_wanted.connect(open_dev)
	pause_menu.hints_wanted.connect(forget_lessons)
	pause_menu.hunt = func() -> Level: return level
	# Under every menu, over the game's own words.
	fall_screen.player = player
	fall_screen.keep = keep
	fall_screen.clock = func() -> float: return level.hit_stop.real_delta
	fall_screen.home.connect(leave)
	fall_screen.again.connect(hunt_again)
	fall_screen.cards.connect(leave.bind(true))
	$Interface.add_child(fall_screen)
	$Interface.move_child(fall_screen, hud.get_index() + 1)
	# Under every menu too: thumbs play the hunt, a tap plays the menus.
	touch_pad.player = player
	$Interface.add_child(touch_pad)
	$Interface.move_child(touch_pad, hud.get_index() + 1)
	hud.fall = fall_screen
	add_child(Deep.create(level))
	hoard_view.visibility_changed.connect(_show_game_screen)
	$Interface.add_child(hoard_view)
	$Interface.add_child(level_view)
	$Interface.add_child(meet_view)
	level.cards = teaches
	level.lesson_began.connect(_begin_lesson)
	level.lesson_done.connect(_end_lesson)
	player.hurt.connect(_count_blow)
	player.spared.connect(func() -> void: hud.show_message("Your second chance. There is no third.", Palette.SOUL))
	level.met.connect(func(enemy: Draugr, title: String, words: Array[String]) -> void:
		if _to_meet.is_empty():
			_meet_in = MEET_WAIT
		_to_meet.append([ShowStage.likeness(enemy), title, words]))
	# Over it, for it stays while he chooses.
	exp_bar = ExpBar.create(hud, level_view)
	$Interface.add_child(exp_bar)
	dev_menu.main = self
	$Interface.add_child(dev_menu)
	run_intro.finished.connect(_end_intro)
	$Interface.add_child(run_intro)
	level_view.rise_chosen.connect(func(rise: int) -> void:
		_rise(rise)
		if player.inventory.growth.waiting > 0:
			level_view.open_for(player.inventory.growth))
	level.offered.connect(_offer)
	level.leveled.connect(_level_up)
	level.message.connect(hud.show_message)
	level.announced.connect(hud.announce)
	level.tip.connect(hud.show_tip)
	level.cleared.connect(hud.show_clear)
	level.cleared.connect(_keep_souls)
	level.souls_left.connect(_take_souls)
	level.boss_felled.connect(_keep_trophy)
	level.swept.connect(_sweep)
	# Deferred, because the portal that asks for the next stage is part of the old one.
	level.finished.connect(_travel, CONNECT_DEFERRED)
	player.died.connect(func() -> void:
		# The first fall is a lesson too: what he earned is not lost, and it buys something. A first hunt that
		# ended before its boss earned nothing, so Hel makes it up to the price of the cheapest upgrade.
		var first := _first_end()
		if first and keep.souls < keep.boons.cheapest():
			var gift := keep.boons.cheapest() - keep.souls
			keep.earn_souls(gift)
			player.tally.souls += gift
		fall_screen.raised = Cards.new(keep).raised()
		_odin_comes(first)
		fall_screen.lesson = END_LESSON if first else ""
		fall_screen.fell(level, player.last_hit_by)
		# At once, so leaving the game on the way down does not undo it.
		keep.end_run(level.depth, false)
		Sound.play(&"death")
		_show_game_screen())
	_start_bare()


## Whether this is the first hunt of his that ends, fallen or won. From then on the collection owes him its lesson.
func _first_end() -> bool:
	if not teaches or not keep.meet(LESSON + "fall"):
		return false
	keep.owe_cards_lesson()
	return true


## What outlasts the run, read from his save and kept in it from here on.
func _read_keep() -> void:
	keep.unwritten.connect(func() -> void: hud.show_message("Could not save the game!", Palette.DANGER))
	if keep.open(save_path) == SaveFile.Result.BROKEN:
		hud.show_message("Your save could not be read. It was set aside, and you start with nothing.", Palette.DANGER)
	# With no save, as in a scripted run, a run turns up every rune.
	if save_path == "":
		RuneLibrary.know([])
	player.inventory.saga = keep


## A boss fell: counted among his trophies.
func _keep_trophy(kind: int) -> void:
	keep.take_trophy(kind)


## Souls he earned on the hunt are his at once, and counted for its end.
func _take_souls(souls: int) -> void:
	keep.earn_souls(souls)
	player.tally.souls += souls
	hud.show_message("+ %d %s" % [souls, "soul" if souls == 1 else "souls"], Palette.SOUL)


func _keep_souls() -> void:
	_take_souls(Saga.souls_for(level.depth))
	if Bare.is_last(level.depth):
		keep.end_run(level.depth, true)


## He took one of what he was offered, or left it all.
func _take_prize(choice: Choice) -> void:
	get_tree().paused = false
	var prize := choice.prize
	if prize == null:
		hud.show_message("Left for the dead", HoardView.QUIET)
		return
	# The chest gives it up in light: gold, and wider in the prize's own colour.
	level.add_effect(Burst.create(choice.at, PRIZE_LIGHT * 0.6, Palette.GOLD))
	level.add_effect(Burst.create(choice.at, PRIZE_LIGHT, prize.color()))
	hud.show_message(choice.said, prize.color())
	if prize.kind == Loot.Kind.ARTIFACT:
		if teaches and keep.meet("Artifacts"):
			hud.show_tip("Artifacts", "Yours until this hunt ends. Its card stays in your Collection.")
		# One that lengthens the clock does so for the stage he stands in too.
		if level.is_timed():
			level.time_left += level.stage_time() - _clock_before
		Sound.play(&"equip")
	else:
		if teaches and keep.meet("Runes"):
			hud.show_tip("Runes", "They change how your skill strikes, until this hunt ends.")
		Sound.play(&"socket")
		if choice.opened_socket:
			_socket_opens()
	_tell_kept(prize.kept)


## A run from its first stage: his skill, and nothing else.
func _start_bare(with_intro := shows_intro) -> void:
	fall_screen.close_ending()
	_bare_seconds = 0.0
	player.tally = RunTally.new()
	player.inventory.new_run(bare)
	keep.begin_hunt()
	player.inventory.dress(bare)
	# Odin's card: this hunt his main rune is a mint legendary, whichever he begins with.
	_lent = keep.lent == Saga.Lent.OUT
	if _lent:
		keep.lent_rune = bare
		player.inventory.bracer.main_rune().grade = Keeping.card_times(Keeping.MINT, Keeping.LEGENDARY) - 1.0
	level.levels = Build.level_ups
	_start_bare_stage(1, false, with_intro)
	if not with_intro:
		_tell_throw()
	if _lent:
		hud.show_message("Odin's %s: mint legendary, this hunt only" % player.inventory.bracer.main_rune().title, Palette.GOLD)


## A hunt is over. After the first that ends in a fall Odin lends him his main rune as a mint legendary; after the
## hunt he had it for, Odin takes it back. Either is shown last of what the hunt raised.
func _odin_comes(first_fall: bool) -> void:
	if _lent and keep.take_back():
		_lent = false
		fall_screen.raised.append(RaisedView.odins(keep, keep.lent_rune, false))
	elif first_fall and keep.lend(bare):
		fall_screen.raised.append(RaisedView.odins(keep, bare, true))


## The first card he takes that is not a plain one: what worn and mint are. Once, like every line.
func _tell_kept(kept: int) -> void:
	if teaches and kept != Keeping.PLAIN and keep.meet("Worn and mint"):
		hud.show_tip("Worn and mint", "A worn card gives less, a mint one more.")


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
	if bare == SpearRune.ID:
		hud.show_message("%s: thrust    Hold it: spin    %s: throw, and call it back" % [Keys.name_of(&"skill_1"), Keys.name_of(SpearRune.THROW_KEY)], Palette.ICE)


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
		run_intro.open(stage, StageNumbers.length)
	start_map(stage, randi(), Bare.realm_of(stage))
	if as_he_is:
		player.health = clampf(left, 1.0, player.max_health())
	_show_game_screen()
	if not with_intro:
		_announce_bare_stage()


func _announce_bare_stage() -> void:
	var stage := level.depth
	hud.announce(Run.title(stage), player.inventory.bracer.main_rune().title if stage == 1 else Bare.omen(stage) if Bare.omen(stage) != "" else "%d of %d health" % [ceili(player.health), roundi(player.max_health())], Palette.GOLD, player.position + Vector2.DOWN)


func _process(delta: float) -> void:
	if not get_tree().paused and not player.is_dead() and not fall_screen.is_ending():
		_bare_seconds += delta
		player.tally.seconds = _bare_seconds
	keep.tick(delta)
	_tick_meetings()
	if player.is_dodging():
		_undodged = 0


## The run starts anew as a first hunt, with nothing told: every lesson, card and hint comes again.
func teach_again() -> void:
	forget_lessons()
	teaches = true
	level.cards = true
	_start_bare(false)


## Everything he has been told of is told again: the cards, the lines, and from the next hunt the lessons.
func forget_lessons() -> void:
	keep.forget_met()


## The lessons he has not done yet. They are given on the first stage of a hunt, until each is done.
func lessons_left() -> Array[StringName]:
	var left: Array[StringName] = []
	if teaches:
		left.assign(LESSONS.filter(func(which: StringName) -> bool: return not keep.met.has(LESSON + which)))
	return left


func _begin_lesson(which: StringName) -> void:
	var skill := player.inventory.bracer.main_rune()
	match which:
		&"hammer":
			# The spear is swung by hand, and says so itself.
			if skill != null and not SpearRune.wields(skill):
				if Settings.auto_fire:
					hud.teach(skill.title, "strikes by itself. Stay near them.")
				else:
					hud.teach(Keys.name_of(&"skill_1"), "Strike with %s. Aim with the pointer." % skill.title)
		&"dodge":
			hud.teach(Keys.name_of(&"dodge"), "Dodge. Nothing hurts you while you roll.")


func _end_lesson(which: StringName) -> void:
	keep.meet(LESSON + which)
	if which != &"move":
		hud.teach("", "")


## One who is hit again and again and never rolls is told the key once more, while he is still learning.
func _count_blow(_share: float) -> void:
	if not teaches or keep.met.has(LESSON + "horde") or player.is_dead():
		return
	_undodged += 1
	if _undodged == UNDODGED:
		hud.show_tip(Keys.name_of(&"dodge"), "Dodge. Nothing hurts you while you roll.")


## The cards of those he has just seen for the first time, a moment after he saw them, and not over another screen.
func _tick_meetings() -> void:
	if _to_meet.is_empty() or get_tree().paused:
		return
	_meet_in -= level.hit_stop.real_delta
	if _meet_in > 0.0:
		return
	if not player.is_dead():
		for one: Array in _to_meet:
			meet_view.meet(level, one[0], one[1], one[2])
	_to_meet.clear()


## The fight stands still while the hoard's reels spin and he takes one prize. Without the ceremony he is
## handed the best of them.
func _offer(choice: Choice) -> void:
	if player.is_dead():
		return
	_evolve()
	if choice.prizes.is_empty():
		# All that could be in it is his already, or switched off in the dev menu.
		hud.show_message("The chest is empty", Palette.QUIET)
		return
	_clock_before = level.stage_time()
	choice.made.connect(_take_prize)
	if not ceremonies:
		choice.take_best()
		return
	get_tree().paused = true
	hoard_view.open(choice, player.health)


## A support he lacked is his: its socket opens on his arm.
func _socket_opens() -> void:
	var bracer := player.inventory.bracer
	player.inventory.bless()
	level.hit_stop.strike(SOCKET_FREEZE, SOCKET_SLOW)
	level.add_effect(Awakening.create(level))
	Sound.play(&"anvil")
	Sound.play(&"power_up")
	hud.announce("A socket opens", "%d of %d" % [bracer.socket_count, Bracer.MAX_SOCKETS], Awakening.COLOR, player.position + Vector2.DOWN)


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
	player.inventory.take_rise(rise)
	var sort := Keeping.named(Growth.kept(rise), String(Growth.TIERS[Growth.tier(rise)][0]) if Growth.tier(rise) > 0 else "")
	hud.show_message("%s%s: %s" % ["%s " % sort if sort != "" else "", Growth.title(rise), "secondary weapon, level %d" % player.inventory.growth.held(rise) if Growth.is_side(rise) else player.inventory.growth.words(rise)], Growth.color(rise))
	_tell_kept(Growth.kept(rise))
	# The fight comes back with light bursting from him: gold for the level, and wider in the colour of what he chose.
	level.add_effect(Burst.create(player.ground, RISE_LIGHT * 0.6, Palette.GOLD))
	level.add_effect(Burst.create(player.ground, RISE_LIGHT, Growth.color(rise)))
	hud.flash_level()


func _input(event: InputEvent) -> void:
	if run_intro.visible:
		run_intro.handle(event)
		get_viewport().set_input_as_handled()
		return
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
				pause_menu.open(false)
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
	# What the hunt raised is shown before any way on: every key only hurries it.
	if fall_screen.is_raising() and not hoard_view.visible:
		if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
			fall_screen.hurry_raise()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		_step_back()
		get_viewport().set_input_as_handled()
	elif pause_menu.visible:
		return
	elif event.is_action_pressed(&"map"):
		if not player.is_dead() and not fall_screen.is_ending():
			minimap.large = not minimap.large
			UiSound.move()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and (player.is_dead() or fall_screen.page != null):
		leave()
	elif event.is_action_pressed(&"use") and (player.is_dead() or fall_screen.page != null):
		hunt_again()


## The game's own words, bars and map do not show through a hoard's pick, and the end of a run has the screen to itself.
## They are only made clear, not stopped, so what they count goes on and is there again when the screen closes.
func _show_game_screen() -> void:
	if not is_node_ready():
		return
	fall_screen.covered = hoard_view.visible
	var shown := 0.0 if hoard_view.visible or player.is_dead() or fall_screen.page != null else 1.0
	hud.modulate.a = shown
	# The map fades itself as it grows, through `modulate`: this is its other handle.
	minimap.self_modulate.a = shown


## Once a run, the first time he sets foot in a place, a line says whose dead walk there.
func _tell_realm(depth: int) -> void:
	# Under the opening scene no one would read it: it is told when that is over.
	if run_intro.visible:
		return
	if depth <= 1:
		_realms_told.clear()
	var realm := level.biome.kind
	if _realms_told.has(realm):
		return
	_realms_told.append(realm)
	var line: Array = Lore.LINES[realm]
	hud.show_message("%s. %s" % [line[0], line[1]], REALM_COLOR)


func start_map(depth: int, map_seed := randi(), realm := Biome.Kind.BARROW) -> void:
	level.lessons = lessons_left() if depth == 1 else ([] as Array[StringName])
	# Whoever he met a moment ago is gone with the old stage.
	_to_meet.clear()
	hud.teach("", "")
	level.build(depth, map_seed, realm)
	_apply_settings()
	_arrive()
	Sound.play_music(&"dungeon")
	# The stage stands in the corner already: the log tells only of the realm.
	_tell_realm(depth)


func _arrive() -> void:
	hud.clear_for_new_map()
	player.arrive()
	_travel_view.open()


## Nothing is left on the map: the count of the map says so.
func _sweep() -> void:
	hud.show_swept()
	hud.show_message("Map swept", Color(1.0, 0.8, 0.45))


## Through a portal, to the next stage or out of Hel.
func _travel() -> void:
	# The player may have left for the title in the same frame.
	if is_queued_for_deletion():
		return
	if player.won:
		fall_screen.raised = Cards.new(keep).raised()
		_odin_comes(false)
		fall_screen.lesson = END_LESSON if _first_end() else ""
		fall_screen.show_ending(level)
		_show_game_screen()
	else:
		_start_bare_stage(level.depth + 1, true)


## However he leaves the game, what the fight reported last is kept.
func _exit_tree() -> void:
	keep.close()


## Back to the start menu, which reads his save anew: all of it is written by then. `to_cards` opens
## the collection there at once.
func leave(to_cards := false) -> void:
	keep.close()
	get_tree().paused = false
	var title: Title = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	title.save_path = save_path
	title.opens_collection = to_cards
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	queue_free()


## From the end of a run straight into the next: no way round by the menu.
func hunt_again() -> void:
	_start_bare()


## Esc closes the pause menu. With nothing open, it pauses.
func _step_back() -> void:
	if pause_menu.visible:
		pause_menu.back()
	else:
		get_tree().paused = true
		pause_menu.open()


func _apply_settings() -> void:
	_darkness.color = Settings.darkness() * level.biome.light
