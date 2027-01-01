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
## A chest or a boss offers these, at this place. Whoever hears it answers with take_prize for the one he takes.
## `title` names whose it is when it is not a chest's: "Hrodvar's spoils".
signal hoard_opened(prizes: Array[Loot], at: Vector2, golden: bool, title: String)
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
## Share of the cells in front of a wall where something stands, and how far from the start the first may be.
const PROPPED := 0.16
const PROP_FREE := 3.0
## How much room a landmark keeps to itself, in cells.
const LANDMARK_ROOM := 2.2
## Cells between the middles of two patches of mud that cannot touch.
const MIRES_APART := 5
## No one of the dead waits nearer than this to any place where he can step into a room, and when a room shuts on him they are this
## long in coming to life: he has a place to stand and a breath to look before anything can hurt him.
const ENTRY_FREE := 330.0
const ENTRY_BREATH := 0.7
## What a drawing can name to stand on its floor (RoomTemplate.THINGS): a small thing, or a great one.
const THINGS: Dictionary[StringName, int] = {
	&"urn": Prop.Kind.URN, &"pillar": Prop.Kind.PILLAR, &"rune_stone": Prop.Kind.RUNE_STONE, &"ice_spikes": Prop.Kind.ICE_SPIKES,
	&"boulder": Prop.Kind.BOULDER, &"anvil": Prop.Kind.ANVIL, &"brazier": Prop.Kind.BRAZIER,
}
const GREAT_THINGS: Dictionary[StringName, int] = {
	&"skull": Landmark.Kind.SKULL, &"prow": Landmark.Kind.PROW, &"sword": Landmark.Kind.SWORD, &"tree": Landmark.Kind.TREE,
	&"statue": Landmark.Kind.STATUE, &"ribs": Landmark.Kind.RIBS, &"furnace": Landmark.Kind.FURNACE, &"stones": Landmark.Kind.STONES,
}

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

var _floor: Array[FloorTiles] = []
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


## In squares, so the renderer can skip those out of sight.
func _lay_floor() -> void:
	for tiles: FloorTiles in _floor:
		tiles.queue_free()
	_floor.clear()
	var noise := FastNoiseLite.new()
	noise.seed = rng.seed
	noise.frequency = 0.16
	for x: int in range(0, DungeonMap.SIZE, FloorTiles.CELLS):
		for y: int in range(0, DungeonMap.SIZE, FloorTiles.CELLS):
			# Most of the grid is solid rock, and a square of it has nothing to draw.
			if not _has_floor(Rect2i(x, y, FloorTiles.CELLS, FloorTiles.CELLS)):
				continue
			var tiles := FloorTiles.create(map, Vector2i(x, y), noise, biome, _veil.shows)
			_floor.append(tiles)
			add_child(tiles)


func floor_pieces() -> Array[FloorTiles]:
	return _floor


## Builds a new stage in this realm and puts the player at its start.
func build(p_depth: int, map_seed: int, realm := Biome.Kind.BARROW) -> void:
	biome = Biome.of(realm)
	_clear(p_depth, map_seed)
	_populate()
	for enemy: Draugr in enemies:
		enemy.unseen = _waits_in_room(enemy)
	_signs.clear()
	lesson = &""
	_to_give = lessons.filter(func(which: StringName) -> bool: return which != &"move")
	if lessons.has(&"move"):
		_lay_sign(&"move", map.start_at() + Vector2(0, 120))
		lesson_began.emit(&"move")
	_veil.hide_things()
	_come_into(map.plan.of_kind(RoomPlan.Kind.START)[0])


## Takes away the old map and lays the floor and walls of the next.
func _clear(p_depth: int, map_seed: int) -> void:
	depth = p_depth
	hit_stop.cancel()
	_boss_pick_in = 0.0
	_win_in = 0.0
	_picks.clear()
	open_pick = -1
	player.camera.stop_look()
	rng.seed = map_seed
	map_seed_used = map_seed
	_shard_dice.seed = map_seed * 43 + 389
	time_left = stage_time()
	# He still has the health he left the last stage with: a spring is a little likelier for one who is nearly done.
	has_spring = Bare.finds_spring(depth, player.health / player.max_health(), map_seed)
	has_shrine = Bare.finds_shrine(map_seed)
	if depth <= 1:
		seen_rooms.clear()
	map = DungeonMap.new(map_seed, Bare.chests + int(has_spring) + int(has_shrine), Bare.fights_on(depth), biome.kind, Bare.round_of(depth), seen_rooms.duplicate(), not lessons.is_empty())
	for drawing: String in map.plan.drawings():
		if not seen_rooms.has(drawing):
			seen_rooms.append(drawing)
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
	player.place(map.start_at())
	if _veil == null:
		_veil = Veil.create(self)
		add_child(_veil)
	_veil.cover(map)
	_build_walls()
	_lay_floor()
	_dress_rooms()
	_stand_things()
	_stand_props()
	_lay_mires()
	_lay_plates()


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
	hoard_opened.emit(relic_prizes(at, false), at, golden, "")


## What a fallen boss leaves is laid out for him to choose from, once his death has had its moment.
const BOSS_PICK_WAIT := 0.9
enum Pick { RUNES, ARTIFACTS }
var _boss_pick_in := 0.0
## Real seconds until the valkyrie comes, once the last of the run is down.
const WIN_WAIT := 1.6
var _win_in := 0.0
var _boss_pick_at := Vector2.ZERO
var _boss_name := ""
## The choices still to come, in the order they are shown.
var _picks: Array[Pick] = []
## The one on the screen, or -1: whoever shows it says when it is done (pick_done).
var open_pick := -1


## The support runes a boss lays out: ones he lacks that feed his skill.
func rune_prizes() -> Array[Loot]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, Vector2i(_boss_pick_at), depth])
	return Loot.keep(Loot.rune_choices(player.inventory.bracer.main_rune(), player.inventory.owned_runes(), dice).slice(0, Bare.boss_runes), dice, player.inventory.stat(&"find", 1.0))


## Three artifacts for him to take one of, by the dice of the place. `great` are only those with a larger boon and a price.
func relic_prizes(at: Vector2, great: bool) -> Array[Loot]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, Vector2i(at), depth, "relics"])
	var carried: Array[StringName] = []
	for spec: SkillSpec in player.inventory.bracer.resolve():
		carried.append(spec.rune.id)
	var held := player.inventory.artifacts
	var open := held.open().filter(func(id: StringName) -> bool: return Artifacts.fits(id, carried))
	if great:
		var large := open.filter(func(id: StringName) -> bool: return Artifacts.row(id).size() > 6)
		open = large if large.size() >= 3 else open
	var prizes: Array[Loot] = []
	while prizes.size() < 3 and not open.is_empty():
		prizes.append(Loot.of_artifact(open.pop_at(dice.randi() % open.size())))
	return Loot.keep(prizes, dice, player.inventory.stat(&"find", 1.0))


## A boss leaves a choice of support runes, champions one of great artifacts. The last of the run leaves
## nothing: there is no fight left to use it in.
func _leave_spoils(fallen: Draugr) -> void:
	if Bare.is_last(depth) or fallen is Boss and Bare.boss_runes < 1:
		return
	_boss_pick_at = fallen.ground
	_boss_name = (fallen as Boss).short_name if fallen is Boss else ""
	_picks.assign([Pick.RUNES if fallen is Boss else Pick.ARTIFACTS])
	open_pick = -1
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
	while not _picks.is_empty():
		var pick: Pick = _picks.pop_front()
		var prizes := rune_prizes() if pick == Pick.RUNES else relic_prizes(_boss_pick_at, true)
		if prizes.is_empty():
			continue
		var named := "Spoils" if _boss_name == "" else "%s's spoils" % _boss_name
		open_pick = pick
		hoard_opened.emit(prizes, _boss_pick_at, true, "The champions' hoard" if pick == Pick.ARTIFACTS else named)
		return


## The boss still has a choice to lay out, or one is on the screen: the way on waits for it.
func picks_wait() -> bool:
	return _boss_pick_in > 0.0 or open_pick >= 0 or not _picks.is_empty()


## The choice on the screen is made, or was left: the next one follows, if one waits.
func pick_done() -> void:
	if open_pick < 0:
		return
	open_pick = -1
	if not _picks.is_empty():
		_boss_pick_in = BOSS_PICK_WAIT


## The one prize he took from the hoard jumps out of it.
func take_prize(prize: Loot, at: Vector2) -> void:
	add_effect(Drop.create(self, prize, at, at))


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


## The spots he is likely to reach first, on the first stage only. He may take any door: behind each of them it is as easy.
func first_packs(packs: Array[Vector2i]) -> Array[Vector2i]:
	if depth > 1:
		return []
	return packs.filter(func(spot: Vector2i) -> bool: return map.room_at(spot).far == 1)


## Of the draugr at this place in a group of this role: those it is named for first, then nobodies.
func _kind(index: int, role: StringName) -> PackedScene:
	var named := 0
	match role:
		&"ranged":
			named = archers_in_pack()
			if index < named:
				return ARCHER
		&"bloated":
			named = bloated_in_pack()
			if index < named:
				return BLOATED
		&"horde":
			named = leapers_in_pack()
			if index < named:
				return LEAPER
	return _common(index - named)


## Of those who are nobody special, by their place among them. They are not all alike: every third has a
## spear, and every sixth leaps. In the forges every sixth is a son of Muspel.
func _common(index: int) -> PackedScene:
	if index % 3 == 1 and depth >= _from(&"spearman"):
		return SPEARMAN
	if index % 6 == 2 and biome.kind == Biome.Kind.FORGE and depth >= _from(&"muspel"):
		return MUSPEL
	if index % 6 == 5 and depth >= _from(&"leaper"):
		return LEAPER
	return DRAUGR


## One more after BLOATED_MORE stages, up to two.
func bloated_in_pack() -> int:
	var first := _from(&"bloated")
	return 0 if depth < first else mini(1 + (depth - first) / BLOATED_MORE, 2)


## The stage a kind first comes on (Bare.KINDS). The dev menu can turn it.
static func _from(kind: StringName) -> int:
	return Bare.kind_row(kind)[3]


func leapers_in_pack() -> int:
	return 0 if depth < _from(&"leaper") else 1 if depth < MORE_KINDS_FROM else 2


func leapers_leaping() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Leaper and (enemy as Leaper).is_leaping()).size()


## About to sweep, on the whole map.
func muspels_sweeping() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Muspel and (enemy as Muspel).is_sweeping()).size()


## About to thrust, on the whole map.
func spearmen_thrusting() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Spearman and (enemy as Spearman).is_thrusting()).size()


## One more every second stage.
func archers_in_pack() -> int:
	var first := _from(&"archer")
	return 0 if depth < first else mini(ARCHERS + (depth - first) / 2, MOST_ARCHERS)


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
			if not _in_room(shut_room, at):
				at = mark
		if at.distance_to(player.ground) <= 110.0:
			at = map.constrain(player.ground + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(130.0, 290.0), Draugr.RADIUS)
			if at.distance_to(player.ground) <= 110.0 or not map.has_line(player.ground, at) or shut_room != null and not _in_room(shut_room, at):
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
	if shut_room == null or _in_room(shut_room, to) or not _in_room(shut_room, from):
		return to
	var step := DungeonMap.to_grid(to) - DungeonMap.to_grid(from)
	for along: Vector2 in [Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var beside := from + DungeonMap.to_ground(along)
		if _in_room(shut_room, beside) and map.is_floor(DungeonMap.to_cell(beside)):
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
	if room.kind == RoomPlan.Kind.SIDE and not (shrine != null and _in_room(room, shrine.ground)) and chests_here > 0 and cards and player.inventory.saga.meet("Chests"):
		tip.emit("Chests", "Walk into it, and take one of what it holds.")
	if shrine != null and _in_room(room, shrine.ground):
		tip.emit("Shrine of Hel", "Her chest costs %d%% of your health. Touch it to pay." % roundi(Bare.shrine_price))


## This room is a lesson: whoever waited in it is gone, and it holds what the lesson needs. Before the room comes to
## light, so he never sees the others.
func _teach(room: RoomPlan.Room) -> void:
	lesson = _to_give.pop_front()
	for enemy: Draugr in enemies.duplicate():
		if _in_room(room, enemy.ground) and not is_guard(enemy):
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
			spawn(DRAUGR, _places_around(room, middle, 1)[0])
		&"dodge":
			var one := spawn(SPEARMAN, _places_around(room, middle, 1)[0])
			one.max_health = LESSON_HEALTH
			one.health = LESSON_HEALTH
			_lay_sign(&"dodge", middle.lerp(player.ground, 0.55))
		&"horde":
			var horde: Array[Draugr] = []
			for place: Vector2 in _places_around(room, middle, LESSON_HORDE):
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


func _in_room(room: RoomPlan.Room, at: Vector2) -> bool:
	return map.room_at(DungeonMap.to_cell(at)) == room


func foes_in(room: RoomPlan.Room) -> Array[Draugr]:
	return enemies.filter(func(enemy: Draugr) -> bool: return enemy.health > 0.0 and _in_room(room, enemy.ground))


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
	return ambushes.filter(func(spot: Vector2) -> bool: return _in_room(room, spot))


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


## Which of BOSSES waits on this stage, where one stands alone: they take turns.
static func boss_of(stage: int) -> int:
	return posmod(stage - 1, BOSSES.size())


## Named ones around the middle of the arena, no two alike.
func _place_champions() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = map_seed_used * 53 + 211
	var names: Array = range(Draugr.ELITES.size())
	for i: int in Bare.champions:
		var champion := spawn(DRAUGR, map.boss_at() + Vector2.from_angle(TAU * i / Bare.champions) * 130.0)
		champion.is_champion = true
		champion.make_elite(names.pop_at(dice.randi() % names.size()))
		guards.append(champion)


func _populate() -> void:
	boss_kind = -1
	if Bare.has_champions(depth):
		_place_champions()
	elif Bare.is_finale(depth):
		coming.assign(Bare.lords_of(depth))
		var first_lord: Vector2i = coming.pop_front()
		boss_kind = first_lord.x
		boss = spawn(BOSSES[boss_kind], map.boss_at()) as Boss
		boss.stand_together(first_lord.y)
		_lords.append(boss)
	else:
		boss_kind = boss_of(depth)
		boss = spawn(BOSSES[boss_kind], map.boss_at()) as Boss
	var first := first_packs(map.room_spots())
	for room: RoomPlan.Room in map.plan.of_kind(RoomPlan.Kind.FIGHT):
		for group: Array in room.groups:
			_muster(room, group[0], group[1], first.has(group[0]))
	_plan_waves()


## A group of the dead at its mark in a room. Its drawing says who they are, the numbers say how many, and they stand
## as a host does: shields toward the middle of the room, and those who shoot and cast behind.
func _muster(room: RoomPlan.Room, spot: Vector2i, wanted: StringName, is_first: bool) -> void:
	var role := wanted if _comes(wanted) else &"horde"
	var pack_at := DungeonMap.to_ground(Vector2(spot) + Vector2(0.5, 0.5))
	var size := float(Bare.pack + Bare.round_pack * (Bare.round_of(depth) - 1) + rng.randi_range(0, 4))
	# Who, and how far back each stands: 0 in front, 2 behind.
	var host: Array[Array] = []
	for i: int in roundi(size * (WOLF_PACK_SHARE if role == &"wolves" else FIRST_PACK_SHARE if is_first else 1.0)):
		var scene := WOLF if role == &"wolves" else _kind(i, role)
		host.append([scene, 2 if scene == ARCHER else 1])
	# In the last round each group has a named one, before that most of them.
	var is_led := rng.randf() < 0.6 or Bare.round_of(depth) >= 3
	var leads := -1
	if is_led and not is_first:
		leads = host.size()
		host.append([WOLF if role == &"wolves" else DRAUGR, 1])
	if not is_first:
		if role == &"shields":
			for i: int in SHIELDS_EACH:
				host.append([SHIELD_BEARER, 0])
		# Never with the shield-bearers: her shields on theirs would be too much.
		if role == &"horde" and depth >= _from(&"chanter"):
			host.append([CHANTER, 2])
		if role == &"ranged":
			if depth >= _from(&"warlock"):
				host.append([WARLOCK, 2])
			for i: int in HEXERS_EACH if depth >= _from(&"hexer") else 0:
				host.append([HEXER, 2])
	var places := _places_around(room, pack_at, host.size())
	# The nearest to the middle of the room first.
	var heart := DungeonMap.to_ground(Vector2(room.heart()) + Vector2(0.5, 0.5))
	places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(heart) < b.distance_squared_to(heart))
	var order: Array = range(host.size())
	order.sort_custom(func(a: int, b: int) -> bool: return host[a][1] < host[b][1] or host[a][1] == host[b][1] and a < b)
	var pack: Array[Draugr] = []
	for i: int in order.size():
		var enemy := spawn(host[order[i]][0], places[i])
		if order[i] == leads:
			enemy.make_elite(rng.randi() % Draugr.ELITES.size())
		pack.append(enemy)
	for enemy: Draugr in pack:
		enemy.pack = pack


## Places for so many of the dead around `at`, in a spiral as seeds lie in a sunflower. All on the floor of the room,
## and none within ENTRY_FREE of where he can step in.
func _places_around(room: RoomPlan.Room, at: Vector2, count: int) -> Array[Vector2]:
	var entries := map.entries_of(room).map(func(cell: Vector2i) -> Vector2: return DungeonMap.to_ground(Vector2(cell)))
	var is_free := func(place: Vector2) -> bool:
		return _in_room(room, place) and entries.all(func(entry: Vector2) -> bool: return entry.distance_to(place) >= ENTRY_FREE) \
			and not Array(map.props).any(func(prop: Vector2) -> bool: return prop.distance_to(place) < DungeonMap.PROP_RADIUS + Draugr.RADIUS)
	var turn := rng.randf() * TAU
	var places: Array[Vector2] = []
	for i: int in count * SPIRAL_TRIES:
		if places.size() == count:
			return places
		var place := at + Vector2.from_angle(turn + i * GOLDEN_TURN) * RANK_GAP * sqrt(i + 0.5)
		if map.is_blocked(place):
			continue
		# Off the walls first, as `spawn` would push him.
		place = map.constrain(place, Draugr.RADIUS)
		if is_free.call(place):
			places.append(place)
	# No room for them all there: the rest stand on the nearest floor that will do, and make room for each other as they
	# wake.
	var free: Array[Vector2] = []
	for cell: Vector2i in map.clear_of_doors(room, ENTRY_FREE):
		if is_free.call(DungeonMap.to_ground(Vector2(cell))):
			free.append(DungeonMap.to_ground(Vector2(cell)))
	free.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	for i: int in count - places.size():
		places.append(at if free.is_empty() else free[i % free.size()])
	return places


## Whether any of those a group is named for comes yet on this stage. A group whose kind does not is a horde.
func _comes(role: StringName) -> bool:
	match role:
		&"ranged":
			return depth >= mini(_from(&"archer"), mini(_from(&"warlock"), _from(&"hexer")))
		&"shields":
			return depth >= _from(&"shield_bearer")
		&"wolves":
			return depth >= _from(&"wolf")
		&"bloated":
			return depth >= _from(&"bloated")
	return true


## The rooms next to the start are one fight each. In those further in more rise when the first are nearly slain, and in the
## great room twice.
func _plan_waves() -> void:
	for room: RoomPlan.Room in map.plan.of_kind(RoomPlan.Kind.FIGHT):
		for wave: int in 0 if room.far < 2 else 2 if room.great or room.is_long() else 1:
			ambushes.append(DungeonMap.to_ground(Vector2(room.heart())))


func _build_walls() -> void:
	var tall := {}
	for x: int in range(-1, DungeonMap.SIZE + 1):
		for y: int in range(-1, DungeonMap.SIZE + 1):
			var cell := Vector2i(x, y)
			if map.is_floor(cell) or not _touches_floor(cell):
				continue
			# Walls that would hide floor behind them are cut low.
			var hides := false
			for behind: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-2, -1), Vector2i(-1, -2), Vector2i(-2, -2)]:
				hides = hides or map.is_floor(cell + behind)
			var wall := Wall.create(cell, 14.0 if hides else TALL_WALL, biome)
			actors.add_child(wall)
			if not hides:
				tall[cell] = wall
	_hang_torches(tall)


## What makes a floor easy to read: a few of the rooms have a thing of their own to know them by (Bare.monuments;
## in every room they would be nothing to look at), every side room holds something, and a light in the way there says what. The boss's gates burn red from the start.
func _dress_rooms() -> void:
	landmarks.clear()
	springs.clear()
	shrine = null
	doorlights.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = rng.seed * 41 + 577
	var known := _rooms_apart(Bare.monuments, dice)
	var kinds := Landmark.pick(known.size(), biome.kind, dice)
	for i: int in known.size():
		var mark := Landmark.create(kinds[i], DungeonMap.to_ground(known[i].far_corner()), biome)
		landmarks.append(mark)
		map.props.append(mark.ground)
		actors.add_child(mark)
	var sides := map.plan.of_kind(RoomPlan.Kind.SIDE)
	# The first of them, as good as any: which places have a side room is by the map's dice.
	for i: int in mini(Bare.chests, sides.size()):
		var side: RoomPlan.Room = sides.pop_front()
		var chest := Chest.create(self, DungeonMap.to_ground(Vector2(side.holds())), true)
		actors.add_child(chest)
		_light_way(map.plan.door_of(side), Vector2(side.middle()), Artifacts.COLOR, &"chest", func() -> bool: return is_instance_valid(chest) and not chest.opened)
	if has_shrine and not sides.is_empty():
		var side: RoomPlan.Room = sides.pop_front()
		var altar := Chest.create(self, DungeonMap.to_ground(Vector2(side.holds())))
		altar.wants_blood = true
		shrine = altar
		actors.add_child(altar)
		_light_way(map.plan.door_of(side), Vector2(side.middle()), Chest.BLOOD, &"blood", func() -> bool: return is_instance_valid(altar) and not altar.opened)
	for side: RoomPlan.Room in sides:
		var spring := Wellspring.create(self, DungeonMap.to_ground(Vector2(side.holds())))
		springs.append(spring)
		map.props.append(spring.ground)
		actors.add_child(spring)
		_light_way(map.plan.door_of(side), Vector2(side.middle()), Wellspring.COLOR, &"spring", func() -> bool: return is_instance_valid(spring) and not spring.spent)
	# Just outside the arena, where its bars will stand.
	var lair: RoomPlan.Room = map.plan.of_kind(RoomPlan.Kind.BOSS)[0]
	_light_way(map.plan.gate_of(lair), Vector2(map.arena), Seal.COLOR, &"boss", func() -> bool: return is_guarded() and not sealed)


## Up to `count` rooms of the way that have a corner for it, no two of them next to each other while there are others.
func _rooms_apart(count: int, dice: RandomNumberGenerator) -> Array[RoomPlan.Room]:
	var left := map.plan.of_kind(RoomPlan.Kind.FIGHT).filter(func(room: RoomPlan.Room) -> bool: return room.has_corner() and room.things.is_empty())
	var chosen: Array[RoomPlan.Room] = []
	while chosen.size() < count and not left.is_empty():
		var apart := left.filter(func(room: RoomPlan.Room) -> bool: return not map.plan.ways.any(func(way: Vector2i) -> bool:
			var ends := [map.plan.rooms[way.x], map.plan.rooms[way.y]]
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
	doorlights.append(light)
	actors.add_child(light)


## What the drawings of the rooms have standing on their floors: an anvil, a brazier, a great skull. He walks around
## each, and so do the dead.
func _stand_things() -> void:
	great_things.clear()
	for room: RoomPlan.Room in map.plan.rooms:
		for thing: Array in room.things:
			var ground := DungeonMap.to_ground(Vector2(thing[0]) + Vector2(0.5, 0.5))
			if GREAT_THINGS.has(thing[1]):
				var mark := Landmark.create(GREAT_THINGS[thing[1]], ground, biome)
				great_things.append(mark)
				actors.add_child(mark)
			else:
				var prop := Prop.create(THINGS[thing[1]], ground, biome, hash(thing[0]) + rng.seed)
				actors.add_child(prop)
			map.props.append(ground)


## Things to look at, against the walls at the back of the floor so nothing in front hides them: in a room where its
## drawing has them, and wherever its turn has left a wall behind one; in the ways, here and there.
## Their own dice: looks never change how a map plays.
func _stand_props() -> void:
	props.clear()
	if biome.props.is_empty():
		return
	var drawn := {}
	for room: RoomPlan.Room in map.plan.rooms:
		for cell: Vector2i in room.cells_of(RoomTemplate.PROP):
			drawn[cell] = true
	var niches := {}
	for block: Vector2i in map.plan.way_props:
		niches[block] = true
	var kept: Array[Vector2] = []
	for mark: Landmark in landmarks + great_things:
		kept.append(DungeonMap.to_grid(mark.ground))
	var dice := RandomNumberGenerator.new()
	for x: int in DungeonMap.SIZE:
		for y: int in DungeonMap.SIZE:
			var cell := Vector2i(x, y)
			if not map.is_floor(cell) or Vector2(cell - map.start).length() < PROP_FREE:
				continue
			var room := map.room_at(cell)
			if room != null and not drawn.has(cell):
				continue
			var back := Vector2.ZERO
			for side: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1)]:
				if not map.is_floor(cell + side):
					back += Vector2(side)
			dice.seed = hash(cell) + rng.seed
			# In the niche of a way one stands in its back corner, and nowhere else in it.
			var in_niche: bool = niches.get(cell / DungeonMap.BLOCK, false)
			if back == Vector2.ZERO or room == null and not in_niche and dice.randf() > PROPPED:
				continue
			niches[cell / DungeonMap.BLOCK] = false
			if kept.any(func(place: Vector2) -> bool: return place.distance_to(Vector2(cell)) < LANDMARK_ROOM):
				continue
			var kind := biome.props[dice.randi() % biome.props.size()]
			var prop := Prop.create(kind, DungeonMap.to_ground(Vector2(cell) + back * 0.22), biome, dice.randi())
			props.append(prop)
			actors.add_child(prop)


## Mud where the drawings of the rooms have it. Bare.patches is the most a floor holds: a room's mud is laid whole or not
## at all, room after room in an order of its own dice, so the map is built the same with or without it.
func _lay_mires() -> void:
	for old: Mire in mires:
		old.queue_free()
	mires.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = rng.seed * 31 + 977
	for pool: Array in _pools(_drawn(RoomTemplate.MIRE, Bare.patches, dice)):
		var kind := Mire.kind_of(biome, mires.size())
		for cell: Vector2i in pool:
			# From the middle of a tile, for it is cut from whole tiles.
			var mire := Mire.create(DungeonMap.to_ground(Vector2(cell)), dice.randi(), Mire.REACH, kind, map)
			mires.append(mire)
			actors.add_child(mire)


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


## Spike plates in a barrow's floor, where the drawings have them, and no more than Bare.plates on a floor: whole rooms
## of them, as the mud. Their own dice.
func _lay_plates() -> void:
	for old: SpikePlate in plates:
		old.queue_free()
	plates.clear()
	if biome.kind != Biome.Kind.BARROW:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = rng.seed * 37 + 1231
	for cell: Vector2i in _drawn(RoomTemplate.PLATE, Bare.plates, dice):
		var plate := SpikePlate.create(DungeonMap.to_ground(Vector2(cell) + Vector2(0.5, 0.5)), self)
		plates.append(plate)
		actors.add_child(plate)


## The cells of this mark in the drawings of the rooms where the dead wait, `most` of them at most: all of a room's or none.
func _drawn(mark: String, most: int, dice: RandomNumberGenerator) -> Array[Vector2i]:
	var rooms := map.plan.of_kind(RoomPlan.Kind.FIGHT)
	var found: Array[Vector2i] = []
	while not rooms.is_empty():
		var room: RoomPlan.Room = rooms.pop_at(dice.randi() % rooms.size())
		var cells := room.cells_of(mark)
		if found.size() + cells.size() <= most:
			found.append_array(cells)
	return found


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


## `tall` has a wall for each cell. The boss's arena chooses first, so it always gets its own.
func _hang_torches(tall: Dictionary) -> void:
	var taken: Array[Vector2i] = []
	for cold: bool in [true, false]:
		for cell: Vector2i in tall:
			var side := _open_side(cell)
			if side == 0.0 or taken.any(func(other: Vector2i) -> bool: return Vector2(cell - other).length() < TORCH_GAP):
				continue
			var front := cell + (Vector2i(0, 1) if side < 0.0 else Vector2i(1, 0))
			if map.in_arena(front) != cold:
				continue
			var torch := Torch.create(player, side, Torch.COLD_FIRE if cold else Torch.FIRE)
			(tall[cell] as Wall).add_child(torch)
			(tall[cell] as Wall).bare = true
			torches.append(torch)
			taken.append(cell)


## Which face of a wall looks onto floor: -1 for the left, 1 for the right, 0 for neither.
func _open_side(cell: Vector2i) -> float:
	if map.is_floor(cell + Vector2i(0, 1)):
		return -1.0
	return 1.0 if map.is_floor(cell + Vector2i(1, 0)) else 0.0


func _has_floor(area: Rect2i) -> bool:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if map.is_floor(Vector2i(x, y)):
				return true
	return false


func _touches_floor(cell: Vector2i) -> bool:
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			if map.is_floor(cell + Vector2i(dx, dy)):
				return true
	return false
