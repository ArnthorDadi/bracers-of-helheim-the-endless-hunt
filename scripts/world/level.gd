class_name Level
extends Node2D
## One stage: a floor of rooms, its walls, enemies, chests and the way out.

## A portal has taken the player. `finished` follows when he is through.
signal leaving
signal finished
## A boss is down: his place in Bare.BOSSES.
signal boss_felled(kind: int)
## The boss is down.
signal cleared
## One of the dead that rose legendary fell, and left souls.
signal souls_left(count: int)
## The boss is down and nothing else is left either. Once per map.
signal swept
signal message(text: String, color: Color)
## He reached a level, or several: whoever hears it lets him choose his rises (Inventory.take_rise).
signal leveled
## Whether kills count towards levels. Off where a check needs his stats to stay what they are.
var levels := true
## A chest, a boss or the champions offer him something. Whoever hears it sees that it is answered.
signal offered(choice: Choice)
## Big words across the screen, about something at `at` on the screen plane.
## A few words about a kind of enemy the player meets for the first time.
signal tip(title: String, text: String)
## He sees one of these for the first time: who, under what name, and in a line or two what to do about it.
signal met(enemy: Draugr, title: String, words: Array[String])
signal announced(title: String, line: String, color: Color, at: Vector2)

const DRAUGR: PackedScene = preload("res://scenes/draugr.tscn")
const ARCHER: PackedScene = preload("res://scenes/archer.tscn")
const BLOATED: PackedScene = preload("res://scenes/bloated.tscn")
const SHIELD_BEARER: PackedScene = preload("res://scenes/shield_bearer.tscn")
const HEXER: PackedScene = preload("res://scenes/hexer.tscn")
const CHANTER: PackedScene = preload("res://scenes/chanter.tscn")
const WARLOCK: PackedScene = preload("res://scenes/warlock.tscn")
const WOLF: PackedScene = preload("res://scenes/wolf.tscn")
const LEAPER: PackedScene = preload("res://scenes/leaper.tscn")
const SPEARMAN: PackedScene = preload("res://scenes/spearman.tscn")
const MUSPEL: PackedScene = preload("res://scenes/muspel.tscn")
## The queen of the dead. No stage holds her yet.
const HEL := preload("res://scenes/hel.tscn")
## They take turns, stage by stage.
const BOSSES: Array[PackedScene] = [preload("res://scenes/jarl.tscn"), preload("res://scenes/seer.tscn"), preload("res://scenes/garm.tscn")]
const WAKE_RANGE := 520.0
## From here on the clock is red and each second is heard.
const LAST_SECONDS := 30.0
const HOUR := "the hour: your time ran out"
const WAKE_CHECK := 0.2
## In cells. Further away, the dead lose his trail.
const FIELD_LIMIT := 72
const EXPLODE_RANGE := 120.0
## Kills in one frame that count as a big moment.
const MASS_KILL := 4
## The fewest that climb out in one wave.
const AMBUSH_SIZE := 5
## How far from its mark in a room's drawing a grave opens.
const GRAVE_SPREAD := 85.0
## Seconds a stage must stay empty before it counts as swept.
const SWEEP_WAIT := 0.6
## With so few left in a room that is shut, the next wave climbs out.
const WAVE_AT := 3
## Of a finale: the share of a boss's health at which the next one joins, how long his circle shows first, and how far
## from the hunter it lies.
const JOIN_AT := 0.5
const JOIN_TIME := 1.3
const JOIN_FAR := 260.0
## No one of the dead waits nearer than this to any place where he can step into a room, and when a room shuts on him they are this
## long in coming to life: he has a place to stand and a breath to look before anything can hurt him.
const ENTRY_FREE := 330.0
const ENTRY_BREATH := 0.7

@export var player: Player

var depth := 1
## Whether one he meets for the first time is shown on a card of its own (`met`). Without it, in a line (`tip`).
var cards := false
## The lessons of a first hunt that this stage still gives, in the order he gets them (Main sets them before it is built):
## &"move" in the room he starts in, and the rest one each in the rooms of the dead as he comes into them, whichever way
## he goes. Such a room holds only what its lesson needs.
var lessons: Array[StringName] = []
## The lesson of the room that is shut, or &"".
var lesson := &""
## Those the rooms of this stage have yet to give. A room gives the next, whether or not he did what the last asked.
var _to_give: Array[StringName] = []
## A lesson has been put before him, and he has done what it asks.
signal lesson_began(which: StringName)
signal lesson_done(which: StringName)
## What is drawn on the floor for a lesson, by the lesson.
var _signs: Dictionary[StringName, FloorSign] = {}
## The one spearman of the dodge lesson stands this much: the hammer would fell him before he ever thrust.
const LESSON_HEALTH := 110.0
const LESSON_HORDE := 6
## A stage that only shows something off (ShowStage): no rooms, no sound, and nothing in it counts.
var is_show := false

## What this map is made of.
var biome := Biome.of(Biome.Kind.BARROW)
var map: DungeonMap
## The drawings this hunt's floors have been laid from so far: the next floor takes others first.
var seen_rooms: Array[String] = []
## The seed the map was built from. With the same stage, realm, lessons, `seen_rooms` and health (a spring is likelier
## for one who is nearly done) it is the same map again.
var map_seed_used := 0
## Everything alive, including sleepers.
var enemies: Array[Draugr] = []
var awake: Array[Draugr] = []
## Times how often a kill leaves its shard. Checks that count shards set it high, so every kill leaves one.
var shard_luck := 1.0
## Their own dice, so a map is the same whatever was killed on it.
var _shard_dice := RandomNumberGenerator.new()
var ambushes: Array[Vector2] = []
## Graves that have not let their draugr out yet.
var graves := 0
var is_swept := false
## The boss of this map has fallen. False on a map that never had one.
var boss_fell := false
## Seconds the map has been empty. A split elite's twins come a moment after it dies.
var _empty_for := 0.0
## Seconds the shut room has been empty.
var _room_empty_for := 0.0
var boss: Boss
## Who else must fall before the way on opens: the bosses who joined the first, or the champions of a stage without one.
var guards: Array[Draugr] = []
## The bosses still to join: each its place in BOSSES and the round it is from (Bare.lords_of).
var coming: Array[Vector2i] = []
## Those who have come, whose health says when the next does.
var _lords: Array[Boss] = []
## Seconds until the next stands where his circle lies. Below zero none is on his way.
var _entering := -1.0
var _enters_at := Vector2.ZERO
## He is in the boss's arena and its gates are shut behind him, until the boss falls.
var sealed := false
## Off for a check that needs the arena's open floor without its fight.
var locks := true
var seals: Array[Seal] = []
## The room that is shut around him until none of the dead stands in it.
var shut_room: RoomPlan.Room
## Rooms that will not shut on him again.
var cleared_rooms: Array[RoomPlan.Room] = []
## Which of BOSSES came first here. Below zero where another waits.
var boss_kind := -1
var portal: Portal
var kills := 0
## The chests that stand on this map, the hoard among them, and how many of them he has opened.
var chests_here := 0
var chests_opened := 0
var torches: Array[Torch] = []
## Only to look at.
var props: Array[Prop] = []
## The great ones of those a drawing has standing on its floor: a statue, a prow. He walks around them.
var great_things: Array[Landmark] = []
## The mud that lies on this stage.
var mires: Array[Mire] = []
## The spike plates in this stage's floor.
var plates: Array[SpikePlate] = []
## What a floor has besides: a thing to know each room by, what the side rooms hold, and the lights in the ways.
var landmarks: Array[Landmark] = []
var springs: Array[Wellspring] = []
## The chest that wants blood.
var shrine: Chest
## Whether one of the side rooms of this stage holds a spring. There are only as many side rooms as there is something to hold.
var has_spring := false
var doorlights: Array[Doorlight] = []
## The floor itself, in squares.
var floor_pieces: Array[FloorTiles] = []
## Whether another holds a shrine of Hel, and the rooms he knows of: those he has been in, and those one way from them.
var has_shrine := false
var been: Array[RoomPlan.Room] = []
var known: Array[RoomPlan.Room] = []
## Steps to the player from the cells around him. Enemies follow it around corners.
var player_field: PackedInt32Array = []
var rng := RandomNumberGenerator.new()
## What is left of a stage's clock, where it has one (Bare.minutes).
var time_left := 0.0
## Off for a check that needs a stage without its clock.
var timed := true

var _veil: Veil
var _player_cell := Vector2i(-1, -1)
var _wake_left := 0.0
var _kill_frame := -1
var _kills_this_frame := 0

@onready var actors: Node2D = $Actors
@onready var hit_stop: HitStop = $HitStop


func _process(delta: float) -> void:
	if map == null or is_show:
		return
	# Draugr awake: the music's fight layer is heard.
	Sound.set_fight(not awake.is_empty())
	var cell := DungeonMap.to_cell(player.ground)
	if cell != _player_cell:
		_player_cell = cell
		player_field = map.distance_field(cell, FIELD_LIMIT)
		_come_into(map.room_at(cell))
	if locks and not sealed and is_guarded() and map.in_arena(cell):
		seal_arena()
	_tick_room(delta)
	_tick_lessons()
	_tick_finale(delta)
	if not is_swept and not is_guarded() and portal != null and left() == 0 and hidden() == 0:
		_empty_for += delta
		if _empty_for >= SWEEP_WAIT:
			is_swept = true
			swept.emit()
	else:
		_empty_for = 0.0
	_tick_win()
	_tick_boss_pick(delta)
	if is_timed():
		_run_clock(delta)
	_wake_left -= delta
	if _wake_left <= 0.0:
		_wake_left = WAKE_CHECK
		_wake_nearby()


## The clock of a stage that has one runs while its boss and the hunter both live.
func is_timed() -> bool:
	return timed and stage_time() > 0.0 and is_guarded() and not player.is_dead()


## How long a stage's clock runs, longer with what he holds for it. 0 for a stage without one.
func stage_time() -> float:
	if Bare.minutes <= 0.0:
		return 0.0
	return Bare.minutes * 60.0 + (player.inventory.stat(&"stage_time", 0.0) if player != null else 0.0)


func _run_clock(delta: float) -> void:
	var before := time_left
	time_left = maxf(0.0, time_left - delta)
	if before > 60.0 and time_left <= 60.0:
		message.emit("One minute left", Color(1.0, 0.6, 0.45))
	if time_left <= LAST_SECONDS and ceilf(before) != ceilf(time_left):
		Sound.play(&"heartbeat")
	if time_left <= 0.0:
		player.fall_now(HOUR)


## Builds a new stage in this realm and puts the player at its start.
func build(p_depth: int, map_seed: int, realm := Biome.Kind.BARROW) -> void:
	_clear(p_depth, map_seed, realm)
	# He still has the health he left the last stage with: a spring is a little likelier for one who is nearly done.
	has_spring = Bare.finds_spring(depth, player.health / player.max_health(), map_seed)
	has_shrine = Bare.finds_shrine(map_seed)
	if depth <= 1:
		seen_rooms.clear()
	_enter_map(DungeonMap.new(map_seed, Bare.chests + int(has_spring) + int(has_shrine), Bare.fights_on(depth), biome.kind, Bare.round_of(depth), seen_rooms.duplicate(), not lessons.is_empty()))
	for drawing: String in map.plan.drawings():
		if not seen_rooms.has(drawing):
			seen_rooms.append(drawing)
	StageBuilder.new(self, _veil.shows).build()
	if boss != null and Bare.is_finale(depth):
		_lords.append(boss)
	for enemy: Draugr in enemies:
		enemy.unseen = _waits_in_room(enemy)
	_to_give = lessons.filter(func(which: StringName) -> bool: return which != &"move")
	if lessons.has(&"move"):
		_lay_sign(&"move", map.start_at() + Vector2(0, 120))
		lesson_began.emit(&"move")
	_veil.hide_things()
	_come_into(map.plan.of_kind(RoomPlan.Kind.START)[0])


## An open floor in this realm, for a fight and nothing else: no walls near, no rooms, and no one on it but the player.
func build_open(p_depth := 1, map_seed := 1, realm := Biome.Kind.BARROW) -> void:
	_clear(p_depth, map_seed, realm)
	has_spring = false
	has_shrine = false
	_to_give.clear()
	_enter_map(DungeonMap.open())


## Takes away all of the old stage.
func _clear(p_depth: int, map_seed: int, realm: Biome.Kind) -> void:
	depth = p_depth
	biome = Biome.of(realm)
	hit_stop.cancel()
	_boss_pick_in = 0.0
	_win_in = 0.0
	_spoils = null
	player.camera.stop_look()
	rng.seed = map_seed
	map_seed_used = map_seed
	_shard_dice.seed = map_seed * 43 + 389
	time_left = stage_time()
	been.clear()
	known.clear()
	for child: Node in actors.get_children():
		if child != player:
			actors.remove_child(child)
			child.queue_free()
	enemies.clear()
	awake.clear()
	ambushes.clear()
	graves = 0
	_signs.clear()
	lesson = &""
	is_swept = false
	_empty_for = 0.0
	torches.clear()
	boss = null
	guards.clear()
	coming.clear()
	_lords.clear()
	_entering = -1.0
	boss_fell = false
	sealed = false
	seals.clear()
	shut_room = null
	cleared_rooms.clear()
	portal = null
	kills = 0
	chests_here = 0
	chests_opened = 0
	_player_cell = Vector2i(-1, -1)
	landmarks.clear()
	great_things.clear()
	props.clear()
	springs.clear()
	shrine = null
	doorlights.clear()
	mires.clear()
	plates.clear()
	boss_kind = -1
	for tiles: FloorTiles in floor_pieces:
		tiles.queue_free()
	floor_pieces.clear()


## Puts the player at the start of a map that has nothing on it yet.
func _enter_map(p_map: DungeonMap) -> void:
	map = p_map
	player.place(map.start_at())
	if _veil == null:
		_veil = Veil.create(self)
		add_child(_veil)
	_veil.cover(map)


func spawn(scene: PackedScene, at: Vector2) -> Draugr:
	var enemy: Draugr = scene.instantiate()
	enemy.setup(self, map.constrain(at, Draugr.RADIUS))
	enemy.kind = scene.resource_path.get_file().get_basename()
	enemy.rolled = Keeping.roll_dead()
	enemy.rolled_rare = Keeping.roll_dead_rare()
	enemy.take_numbers()
	enemies.append(enemy)
	actors.add_child(enemy)
	return enemy


## A draugr that attacks at once.
func raise_draugr(at: Vector2) -> void:
	wake(spawn(DRAUGR, at))


## Enemies standing on the map, the boss not counted.
func left() -> int:
	return enemies.size() - int(boss != null and enemies.has(boss)) - guards.size()


## Ambushes nobody has walked into yet, and one more while graves are still opening.
## How many draugr an ambush holds is not known before it springs.
func hidden() -> int:
	return ambushes.size() + int(graves > 0)


## A draugr that climbs out of the ground and then attacks.
func dig_up(at: Vector2) -> void:
	graves = maxi(0, graves - 1)
	var enemy := spawn(DRAUGR, at)
	enemy.rise()
	wake(enemy)


## The first of a pack to wake calls the rest.
func wake(enemy: Draugr) -> void:
	if not awake.has(enemy):
		awake.append(enemy)
		if enemy.unseen:
			enemy.unseen = false
			_veil.show_thing(enemy)
		enemy.wake()
		_call_pack(enemy)
		if enemy is Boss and is_guard(enemy):
			_meet_boss(enemy as Boss)
			Sound.play_music(&"boss")
			player.camera.shake(8.0)
			# Not in the middle of a fight with another.
			if enemy == boss:
				player.camera.look(enemy.position, 0.12, 1.0)
			announced.emit((enemy as Boss).title, (enemy as Boss).subtitle if enemy == boss else "joins the fight", Color(1.0, 0.72, 0.55), enemy.position)
		else:
			sound(&"draugr_wake", enemy.ground)
		if enemy.tip != "" and player.inventory.saga.meet(enemy.tip_title):
			if cards:
				met.emit(enemy, enemy.tip_title, [enemy.tip] as Array[String])
			else:
				tip.emit(enemy.tip_title, enemy.tip)


## What is said of a boss under this name is not said again: his way of fighting, and what he has learned since.
const LEARNED := "learned: "


## The first time he stands before a boss, and the first time before one who has learned something, a card says how he fights.
func _meet_boss(lord: Boss) -> void:
	if not cards or is_show:
		return
	var words: Array[String] = []
	if player.inventory.saga.meet(lord.title):
		words.append(way_of(lord.title))
	if lord.has_learned() and BOSS_TITLES.has(lord.title) and player.inventory.saga.meet(LEARNED + lord.title):
		words.append(LEARNED_WAYS[BOSS_TITLES.find(lord.title)])
	if not words.is_empty():
		met.emit(lord, lord.title, words)


## Whether this is on the screen, and not in a room he has not come into.
func sees(thing: Node) -> bool:
	return not _veil.hides(thing)


## In a room that has not shut behind him yet: nothing he does reaches in there, and nothing he throws looks for them.
func is_out_of_reach(enemy: Draugr) -> bool:
	return locks and enemy.unseen


## Enemies a circle touches, unless a wall is in between.
func enemies_within(at: Vector2, radius: float) -> Array[Draugr]:
	var found: Array[Draugr] = []
	for enemy: Draugr in enemies:
		if enemy.ground.distance_to(at) <= radius + enemy.radius and not is_out_of_reach(enemy) and map.has_line(at, enemy.ground):
			found.append(enemy)
	return found


func nearest_enemy(at: Vector2, radius: float, skip: Array[Draugr] = []) -> Draugr:
	var best: Draugr = null
	var best_distance := radius
	for enemy: Draugr in enemies:
		var distance := enemy.ground.distance_to(at) - enemy.radius
		if distance <= best_distance and not is_out_of_reach(enemy) and not skip.has(enemy) and map.has_line(at, enemy.ground):
			best = enemy
			best_distance = distance
	return best


func sound(id: StringName, at: Vector2, pitch: float = 1.0) -> void:
	if is_show:
		return
	Sound.play_at(id, at, player.ground, pitch)


func add_effect(effect: Node2D) -> void:
	actors.add_child(effect)


## A chest offers three artifacts and he takes ONE of them.
func open_hoard(at: Vector2, golden := true) -> void:
	offered.emit(Choice.new(player.inventory, relic_prizes(at, false), at, "", golden))


## What a fallen boss leaves is laid out for him to choose from, once his death has had its moment.
const BOSS_PICK_WAIT := 0.9
var _boss_pick_in := 0.0
## Real seconds until the valkyrie comes, once the last of the run is down.
const WIN_WAIT := 1.6
var _win_in := 0.0
var _boss_pick_at := Vector2.ZERO
## Whose spoils they are. "" when champions fell, who leave artifacts and no runes.
var _boss_name := ""
## What he is offered of them, from when it is laid out until the next stage.
var _spoils: Choice


## The support runes a boss lays out, by the dice of the place where he fell.
func rune_prizes() -> Array[Loot]:
	return Choice.roll_runes(player.inventory, _dice([map_seed_used, Vector2i(_boss_pick_at), depth]), Bare.boss_runes)


## Three artifacts for him to take one of, by the dice of the place.
func relic_prizes(at: Vector2, great: bool) -> Array[Loot]:
	return Choice.roll_artifacts(player.inventory, _dice([map_seed_used, Vector2i(at), depth, "relics"]), great)


static func _dice(of: Array) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(of)
	return dice


## A boss leaves a choice of support runes, champions one of great artifacts. The last of the run leaves
## nothing: there is no fight left to use it in.
func _leave_spoils(fallen: Draugr) -> void:
	if Bare.is_last(depth) or fallen is Boss and Bare.boss_runes < 1:
		return
	_boss_pick_at = fallen.ground
	_boss_name = (fallen as Boss).short_name if fallen is Boss else ""
	_spoils = null
	_boss_pick_in = BOSS_PICK_WAIT


## The run is won. From now on nothing can take that from him, and in a moment he is fetched: there is no way on.
func win() -> void:
	player.won = true
	_win_in = WIN_WAIT


func _tick_win() -> void:
	if _win_in <= 0.0:
		return
	_win_in -= hit_stop.real_delta
	if _win_in <= 0.0:
		leaving.emit()
		player.ascend()
		finished.emit()


func _tick_boss_pick(delta: float) -> void:
	if _boss_pick_in <= 0.0:
		return
	_boss_pick_in -= delta
	if _boss_pick_in > 0.0 or player.is_dead():
		return
	var prizes := rune_prizes() if _boss_name != "" else relic_prizes(_boss_pick_at, true)
	if prizes.is_empty():
		return
	_spoils = Choice.new(player.inventory, prizes, _boss_pick_at, "%s's spoils" % _boss_name if _boss_name != "" else "The champions' hoard")
	offered.emit(_spoils)


## The boss still has a choice to lay out, or it is not answered yet: the way on waits for it.
func picks_wait() -> bool:
	return _boss_pick_in > 0.0 or _spoils != null and not _spoils.is_made


func on_enemy_died(enemy: Draugr) -> void:
	enemies.erase(enemy)
	awake.erase(enemy)
	kills += 1
	player.tally.kills += 1
	player.inventory.saga.note_kill(enemy.card_title(), enemy.kept, enemy.rare)
	if enemy.rare == Keeping.LEGENDARY and enemy.card_title() != "":
		souls_left.emit(Saga.LEGENDARY_KILL_SOULS)
	_mark_big_kills(enemy)
	sound(&"draugr_die", enemy.ground)
	player.heal(player.inventory.stat(&"life_on_kill", 0.0))
	if not player.is_dead() and player.inventory.artifacts.feast():
		player.heal(1.0)
		message.emit("%s: +1 max health" % Artifacts.title(&"kettle"), Artifacts.COLOR)
	if levels:
		# Nothing is handed over at the kill. What is left lies
		# where the enemy fell, a little to one side so two do not hide each other, and a boss's comes to him.
		var worth := Growth.BOSS if enemy is Boss else enemy.shard_worth
		if _shard_dice.randf() < Growth.odds(worth) * shard_luck:
			add_effect(ExpShard.create(self, map.constrain(enemy.ground + Vector2.from_angle(kills * 2.4) * 10.0, 10.0), worth, is_guard(enemy), Keeping.DEAD_PAYS[enemy.kept] * Keeping.DEAD_RARE_PAYS[enemy.rare]))
	var explode := player.inventory.stat(&"explode", 0.0)
	if explode > 0.0:
		_explode(enemy.ground, enemy.max_health * explode)
	if not is_guard(enemy):
		return
	guards.erase(enemy)
	if enemy is Boss:
		boss_felled.emit(Bare.BOSSES.find(enemy.kind))
	if enemy == boss:
		boss = null
		# Whoever of them still stands is the one his name and health are shown for.
		for other: Draugr in guards:
			if other is Boss:
				boss = other
				guards.erase(other)
				break
	if is_guarded():
		if enemy is Boss:
			Sound.play(&"boss_fall")
			player.camera.shake(9.0)
			hit_stop.strike(0.12, 0.5)
			message.emit("%s has fallen" % (enemy as Boss).short_name, Color(1.0, 0.85, 0.45))
		return
	var fallen := (enemy as Boss).short_name if enemy is Boss else "The last champion"
	boss_fell = true
	sealed = false
	for seal: Seal in seals:
		seal.open()
	seals.clear()
	player.camera.shake(12.0)
	hit_stop.strike(0.15, 1.1)
	player.camera.look(enemy.position, 0.18, 0.7)
	add_effect(LastLight.create(self, enemy.ground))
	announced.emit("%s has fallen" % fallen, "%s cleared" % Run.title(depth), Color(1.0, 0.85, 0.45), enemy.position)
	if Bare.is_last(depth):
		win()
		Sound.play(&"victory")
		Sound.play_music(&"dungeon")
		cleared.emit()
		return
	# The way on opens where he fell.
	portal = Portal.create(self, map.constrain(enemy.ground, Portal.REACH))
	add_effect(portal)
	Sound.play(&"portal")
	Sound.play(&"victory")
	Sound.play_music(&"dungeon")
	message.emit("The way on is open", Color(0.5, 0.9, 1.0))
	_call_shards()
	_leave_spoils(enemy)
	cleared.emit()


## Freezes time for an elite, or for many kills at once.
func _mark_big_kills(enemy: Draugr) -> void:
	if _kill_frame != Engine.get_process_frames():
		_kill_frame = Engine.get_process_frames()
		_kills_this_frame = 0
	_kills_this_frame += 1
	if enemy.elite_at >= 0:
		hit_stop.strike(0.09)
	elif _kills_this_frame == MASS_KILL:
		hit_stop.strike(0.07)


func _explode(at: Vector2, damage: float) -> void:
	# The delay turns chain reactions into a ripple.
	var exploded_on := map
	await get_tree().create_timer(0.12, false).timeout
	if map != exploded_on:
		return
	add_effect(Burst.create(at, EXPLODE_RANGE, Color(0.5, 1.0, 0.6)))
	sound(&"explode", at)
	for enemy: Draugr in enemies_within(at, EXPLODE_RANGE):
		enemy.take_hit({&"physical": damage}, Vector2.ZERO, at.direction_to(enemy.ground))


func _call_pack(caller: Draugr) -> void:
	if caller.pack.size() > 1:
		sound(&"howl", caller.ground)
		add_effect(Howl.create(caller.ground, caller.bar_height))
		for other: Draugr in caller.pack:
			if other != caller and is_instance_valid(other):
				other.call_over(other.ground.distance_to(caller.ground))
	caller.pack.clear()


func leapers_leaping() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Leaper and (enemy as Leaper).is_leaping()).size()


## About to sweep, on the whole map.
func muspels_sweeping() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Muspel and (enemy as Muspel).is_sweeping()).size()


## About to thrust, on the whole map.
func spearmen_thrusting() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Spearman and (enemy as Spearman).is_thrusting()).size()


func wolves_pouncing() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Wolf and (enemy as Wolf).is_pouncing()).size()


func archers_aiming() -> int:
	return awake.reduce(func(count: int, enemy: Draugr) -> int: return count + int(enemy is Archer and (enemy as Archer).is_aiming()), 0)


## Graves open where the room's drawing has them, and all around him where it has none, but never right under him.
func _spring_ambush() -> void:
	player.camera.shake(3.0)
	var marks: Array[Vector2i] = []
	if shut_room != null:
		marks = shut_room.cells_of(RoomTemplate.GRAVE)
	for i: int in AMBUSH_SIZE + rng.randi_range(0, 3):
		var at := player.ground
		if not marks.is_empty():
			var mark := DungeonMap.to_ground(Vector2(marks[i % marks.size()]) + Vector2(0.5, 0.5))
			at = map.constrain(mark + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, GRAVE_SPREAD), Draugr.RADIUS)
			# Inside the bars, though the mark is beside them.
			if not is_in_room(shut_room, at):
				at = mark
		if at.distance_to(player.ground) <= 110.0:
			at = map.constrain(player.ground + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(130.0, 290.0), Draugr.RADIUS)
			if at.distance_to(player.ground) <= 110.0 or not map.has_line(player.ground, at) or shut_room != null and not is_in_room(shut_room, at):
				continue
		add_effect(Grave.create(self, at, rng.randf() * 0.9))
		graves += 1


## Whether anyone still keeps the way on shut: the boss, those who fight beside him, or one who has yet to come.
func is_guarded() -> bool:
	return boss != null or not guards.is_empty() or not coming.is_empty()


func is_guard(enemy: Draugr) -> bool:
	return enemy != null and (enemy == boss or guards.has(enemy))


## Every boss in the fight, the first to come first.
func lords() -> Array[Boss]:
	var found: Array[Boss] = []
	for enemy: Draugr in enemies:
		if enemy is Boss and is_guard(enemy) and awake.has(enemy):
			found.append(enemy)
	return found


## Where whoever waits in the arena stands, while they still sleep. INF once they are awake or gone.
func waiting_at() -> Vector2:
	for enemy: Draugr in ([boss] if boss != null else []) + guards:
		if not awake.has(enemy):
			return enemy.ground
	return Vector2.INF


## Where all of them wait the bosses join each other: the second when the first is down to half his health, and each
## one after when the last to come is down to half of his, or when fewer than two still stand. Never more at once than
## Bare.lords_most.
func _tick_finale(delta: float) -> void:
	if coming.is_empty() or player.is_dead() or player.won:
		return
	if _entering >= 0.0:
		_entering -= delta
		if _entering < 0.0:
			_enter()
		return
	var standing := 0
	for lord: Variant in _lords:
		standing += int(is_instance_valid(lord) and lord.health > 0.0)
	var newest: Variant = _lords.back()
	var is_worn: bool = not is_instance_valid(newest) or newest.health <= newest.max_health * JOIN_AT
	if standing < Bare.lords_most and (is_worn or standing < mini(_lords.size(), 2)):
		_entering = JOIN_TIME
		# Across the arena's middle from the hunter, or as far that way as there is room.
		var middle := map.boss_at()
		var way := player.ground.direction_to(middle) if player.ground.distance_to(middle) > 20.0 else Vector2.RIGHT
		_enters_at = map.constrain(middle + way * maxf(0.0, JOIN_FAR - player.ground.distance_to(middle)), 34.0)
		add_effect(Telegraph.create(_enters_at, 90.0, JOIN_TIME))
		sound(&"boss_roar", _enters_at)


func _enter() -> void:
	var who: Vector2i = coming.pop_front()
	var lord := spawn(BOSSES[who.x], _enters_at) as Boss
	lord.stand_together(who.y)
	_lords.append(lord)
	if boss == null:
		boss = lord
	else:
		guards.append(lord)
	add_effect(Burst.create(_enters_at, 110.0, Seal.COLOR))
	GroundCrack.smash(self, _enters_at, 110.0, Seal.COLOR)
	sound(&"boss_slam", _enters_at)
	wake(lord)


## The gates of the boss's arena shut behind him, and the boss knows he is there. Who walks in to the boss
## does not walk out again while the boss lives. Only he is held: the dead still come through the gates.
func seal_arena() -> void:
	sealed = true
	for cell: Vector2i in map.gates():
		var seal := Seal.create(DungeonMap.to_ground(Vector2(cell)))
		seals.append(seal)
		add_effect(seal)
	message.emit("The way out is sealed.", Color(1.0, 0.6, 0.45))
	if boss != null:
		wake(boss)
	elif not guards.is_empty():
		Sound.play_music(&"boss")
		player.camera.shake(6.0)
		announced.emit("The champions", "Slay all %d to open the way" % guards.size(), Color(1.0, 0.72, 0.55), Iso.to_screen(map.boss_at()))
	for guard: Draugr in guards.duplicate():
		wake(guard)


## Where a step ends for him: inside the arena while it is sealed, and inside a room while it is shut.
func held(from: Vector2, to: Vector2) -> Vector2:
	if sealed and not map.in_arena(DungeonMap.to_cell(to)):
		return from
	return kept_in(from, to)


## Whoever stands in the room that is shut stays in it, he and the dead. He slides along its bars as along a wall.
func kept_in(from: Vector2, to: Vector2) -> Vector2:
	if shut_room == null or is_in_room(shut_room, to) or not is_in_room(shut_room, from):
		return to
	var step := DungeonMap.to_grid(to) - DungeonMap.to_grid(from)
	for along: Vector2 in [Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var beside := from + DungeonMap.to_ground(along)
		if is_in_room(shut_room, beside) and map.is_floor(DungeonMap.to_cell(beside)):
			return beside
	return from


## He is in this room, or in a way when it is null: from now on he knows it, and what lies one way from it.
func _come_into(room: RoomPlan.Room) -> void:
	if room == null or been.has(room):
		return
	been.append(room)
	if room.kind == RoomPlan.Kind.FIGHT and not _to_give.is_empty():
		_teach(room)
	_veil.open(room, player.ground, room.kind == RoomPlan.Kind.START)
	for near: RoomPlan.Room in [room] + map.plan.beside(room):
		if not known.has(near):
			known.append(near)
	if room.kind == RoomPlan.Kind.SIDE and not (shrine != null and is_in_room(room, shrine.ground)) and chests_here > 0 and cards and player.inventory.saga.meet("Chests"):
		tip.emit("Chests", "Walk into it, and take one of what it holds.")
	if shrine != null and is_in_room(room, shrine.ground):
		tip.emit("Shrine of Hel", "Her chest costs %d%% of your health. Touch it to pay." % roundi(Bare.shrine_price))


## This room is a lesson: whoever waited in it is gone, and it holds what the lesson needs. Before the room comes to
## light, so he never sees the others.
func _teach(room: RoomPlan.Room) -> void:
	lesson = _to_give.pop_front()
	for enemy: Draugr in enemies.duplicate():
		if is_in_room(room, enemy.ground) and not is_guard(enemy):
			_veil.show_thing(enemy)
			enemies.erase(enemy)
			awake.erase(enemy)
			enemy.pack.clear()
			enemy.hide()
			enemy.queue_free()
	for spot: Vector2 in _ambushes_in(room):
		ambushes.erase(spot)
	var middle := DungeonMap.to_ground(Vector2(room.heart()) + Vector2(0.5, 0.5))
	match lesson:
		&"hammer":
			spawn(DRAUGR, StageBuilder.new(self).places_around(room, middle, 1)[0])
		&"dodge":
			var one := spawn(SPEARMAN, StageBuilder.new(self).places_around(room, middle, 1)[0])
			one.max_health = LESSON_HEALTH
			one.health = LESSON_HEALTH
			_lay_sign(&"dodge", middle.lerp(player.ground, 0.55))
		&"horde":
			var horde: Array[Draugr] = []
			for place: Vector2 in StageBuilder.new(self).places_around(room, middle, LESSON_HORDE):
				horde.append(spawn(DRAUGR, place))
			for enemy: Draugr in horde:
				enemy.pack = horde
	lesson_began.emit(lesson)


func _lay_sign(which: StringName, at: Vector2) -> void:
	var laid := FloorSign.create(which, map.constrain(at, 60.0))
	_signs[which] = laid
	actors.add_child(laid)


## He has done what a lesson asks: it is not given again.
func _learn(which: StringName) -> void:
	if not lessons.has(which):
		return
	lessons.erase(which)
	if _signs.has(which) and is_instance_valid(_signs[which]):
		_signs[which].fade()
	lesson_done.emit(which)


func _tick_lessons() -> void:
	if lessons.is_empty():
		return
	if lessons.has(&"move") and map.room_at(_player_cell) != map.plan.of_kind(RoomPlan.Kind.START)[0]:
		_learn(&"move")
	# Wherever he first does it, once it has been put before him.
	if lessons.has(&"dodge") and _signs.has(&"dodge") and player.is_dodging():
		_learn(&"dodge")


## Whether he knows of the room this lies in.
func knows(at: Vector2) -> bool:
	return known.has(map.room_at(DungeonMap.to_cell(at)))


func is_in_room(room: RoomPlan.Room, at: Vector2) -> bool:
	return map.room_at(DungeonMap.to_cell(at)) == room


func foes_in(room: RoomPlan.Room) -> Array[Draugr]:
	return enemies.filter(func(enemy: Draugr) -> bool: return enemy.health > 0.0 and is_in_room(room, enemy.ground))


## Each room is a fight of its own: it shuts behind him with his first step in, for that is when he sees it, everyone in it wakes, and it opens when they are slain.
## Whoever was drawn out of it before he came in does not keep it shut.
func _tick_room(delta: float) -> void:
	if not locks or player.is_dead():
		return
	if shut_room == null:
		var here := map.room_at(_player_cell)
		if here == null or here.kind == RoomPlan.Kind.START or here.kind == RoomPlan.Kind.BOSS or cleared_rooms.has(here):
			return
		if foes_in(here).is_empty() and _ambushes_in(here).is_empty():
			cleared_rooms.append(here)
		else:
			_shut(here)
		return
	var here := foes_in(shut_room).size()
	if graves > 0 or here > 0:
		_room_empty_for = 0.0
		# The next come while the last of these still stand, so the fight does not stop to wait for them.
		if graves == 0 and here <= WAVE_AT:
			_next_wave()
		return
	# A split elite's twins come a moment after it dies.
	_room_empty_for += delta
	if _room_empty_for < SWEEP_WAIT:
		return
	_room_empty_for = 0.0
	if not _next_wave():
		_open_room()


## Those who still lie under this room climb out. False when there are none.
func _next_wave() -> bool:
	var waiting := _ambushes_in(shut_room)
	if waiting.is_empty():
		return false
	ambushes.erase(waiting[0])
	_spring_ambush()
	if graves > 0:
		message.emit("More of them rise", Seal.ROOM.lightened(0.35))
	return graves > 0


func _ambushes_in(room: RoomPlan.Room) -> Array[Vector2]:
	return ambushes.filter(func(spot: Vector2) -> bool: return is_in_room(room, spot))


func _shut(room: RoomPlan.Room) -> void:
	shut_room = room
	_room_empty_for = 0.0
	for cell: Vector2i in map.doors_of(room):
		var seal := Seal.create(DungeonMap.to_ground(Vector2(cell)), Seal.ROOM)
		seals.append(seal)
		add_effect(seal)
	Sound.play(&"shrine")
	message.emit("The way is shut. Clear the room.", Seal.ROOM.lightened(0.35))
	var inside := foes_in(room)
	inside.sort_custom(func(a: Draugr, b: Draugr) -> bool: return a.ground.distance_squared_to(player.ground) < b.ground.distance_squared_to(player.ground))
	for i: int in inside.size():
		var enemy := inside[i]
		# Even one who gets up a moment later.
		enemy.unseen = false
		# He sees them before they stir: the nearest first, a breath after the bars fall, and each calls its pack.
		if not awake.has(enemy) and not enemy.is_called():
			enemy.heed(ENTRY_BREATH + i * 0.02)


func _open_room() -> void:
	# He has dodged or he has not: the room is won either way, and the next lesson is the next room's.
	if lesson != &"" and lesson != &"dodge":
		_learn(lesson)
	lesson = &""
	cleared_rooms.append(shut_room)
	shut_room = null
	for seal: Seal in seals:
		seal.open()
	seals.clear()
	Sound.play(&"rest")
	message.emit("The way is open.", Color(0.5, 0.9, 1.0))
	_call_shards()


## What still lies there comes to him, so that nobody combs a room he has cleared.
func _call_shards() -> void:
	for node: Node in actors.get_children():
		if node is ExpShard:
			(node as ExpShard).come()


## Asleep in a room he has not come into, and not woken from its door.
func _waits_in_room(enemy: Draugr) -> bool:
	if not locks:
		return false
	if guards.has(enemy):
		return not sealed
	var room := map.room_at(DungeonMap.to_cell(enemy.ground))
	return room != null and room.kind != RoomPlan.Kind.BOSS and room != shut_room and not cleared_rooms.has(room)


func _wake_nearby() -> void:
	if player.is_dead():
		return
	for enemy: Draugr in enemies:
		# One who is called already gets up in his own time: the breath he is given on coming in is not cut short.
		if not awake.has(enemy) and not enemy.is_called() and enemy.ground.distance_to(player.ground) < WAKE_RANGE and not _waits_in_room(enemy) \
				and map.has_line(enemy.ground, player.ground):
			wake(enemy)


## Their names, in the order of BOSSES. The bosses name themselves the same.
const BOSS_TITLES: Array[String] = ["Hrodvar, the Barrow Jarl", "Gullveig, the Bone Seer", "Garm, Hound of Hel"]


## How each of BOSSES fights, in a line: what to watch for and when to strike.
const BOSS_WAYS: Array[String] = [
	"Slams around him, leaps at you and throws his axe. Strike while his hands are empty.",
	"Keeps away, throws spears in a fan and curses where you stand. Strike when she rests.",
	"Charges along a strip he shows first. Strike when he is out of breath.",
]
## And what each has learned by the second round.
const LEARNED_WAYS: Array[String] = [
	"New: he splits the ground in eight lines. Stand between them.",
	"New: she lays a ring of curses. Stay inside, then step out.",
	"New: his charge leaves fire behind. Do not cross it.",
]
const HEL_WAY := "Spears in a full ring, curses beside you as well as on you, and a blast if you come close."


## How the boss of that name fights, or nothing for a name that is not a boss's.
static func way_of(title: String) -> String:
	if BOSS_TITLES.has(title):
		return BOSS_WAYS[BOSS_TITLES.find(title)]
	return HEL_WAY if title == Hel.TITLE else ""


## Puts one of BOSSES in the middle of his arena.
func stand_boss(which: int) -> void:
	boss_kind = which
	boss = spawn(BOSSES[which], map.boss_at()) as Boss


## Which of BOSSES waits on this stage, where one stands alone: they take turns.
static func boss_of(stage: int) -> int:
	return posmod(stage - 1, BOSSES.size())


## The share of his speed whoever stands here keeps: less in mud.
func slow_at(at: Vector2) -> float:
	var mire := mire_at(at)
	return mire.slow() if mire != null else 1.0


## Lightning struck `struck`. If he stands in water that can carry it, it runs through the pool: to every other
## one of the dead in it, and a little of it to him if he wades there. Returns how many it reached.
func arc(struck: Draugr, lightning: float) -> int:
	var pool := mire_at(struck.ground)
	if pool == null or not pool.carries() or lightning <= 0.0:
		return 0
	pool.charge()
	var reached := 0
	for enemy: Draugr in enemies.duplicate():
		if enemy != struck and enemy.health > 0.0 and pool.holds(enemy.ground):
			enemy.take_hit({&"lightning": lightning * Mire.ARC_SHARE}, Vector2.ZERO)
			reached += 1
	if pool.holds(player.ground) and not player.is_dead():
		player.take_damage(minf(lightning * Mire.ARC_HIM, Bare.shock), false, "Lightning in the water", &"lightning")
	sound(&"hit", pool.ground)
	return reached


## Whether one stands in water here that soaks him.
func soaks_at(at: Vector2) -> bool:
	var mire := mire_at(at)
	return mire != null and mire.kind == Mire.Kind.WATER


## The mud or water that lies here. Null on dry ground.
func mire_at(at: Vector2) -> Mire:
	for mire: Mire in mires:
		if mire.holds(at):
			return mire
	return null


