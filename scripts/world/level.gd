class_name Level
extends Node2D
## One generated map: floor, walls, enemies, chests, drops and the way out. Or the empty floor under the hunt's map, before a hunt begins.

## A portal has taken the player. `finished` follows when he is through.
signal leaving
signal finished
## One of the bosses of a bare run is down: his place in Bare.BOSSES.
signal boss_felled(kind: int)
## The boss is down.
signal cleared
## The boss is down and nothing else is left either. Once per map.
signal swept
signal message(text: String, color: Color)
## The map's hoard was opened: what it offers, how rich it is (Chest.Tier), and where it stands.
## He reached a level, or several: whoever hears it lets him choose his rises (Inventory.take_rise).
signal leveled
## Whether kills count towards levels. Off where a check needs his stats to stay what they are.
var levels := true
## Whoever hears it answers with take_prize for the one prize he takes.
## `title` names whose it is when it is not a chest's: "Hrodvar's spoils".
signal hoard_opened(prizes: Array[Loot], tier: int, at: Vector2, golden: bool, title: String)
## The boss fell while his bracer slept. What else he leaves waits for pick_done.
signal bracer_wakes
## A room's prize was held back for a choice that could not be offered after all: it is to be paid now.
signal room_owed
## Big words across the screen, about something at `at` on the screen plane.
## A few words about a kind of enemy the player meets for the first time.
signal tip(title: String, text: String)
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
## They take turns, map by map.
## The true boss, below the last map.
const HEL := preload("res://scenes/hel.tscn")
const BOSSES: Array[PackedScene] = [preload("res://scenes/jarl.tscn"), preload("res://scenes/seer.tscn"), preload("res://scenes/garm.tscn")]
const WAKE_RANGE := 520.0
## Seconds he has on a map to bring its boss down. When they are gone, he falls.
const STAGE_TIME := 300.0
## From here on the clock is red and each second is heard.
const LAST_SECONDS := 30.0
const HOUR := "the hour: your time ran out"
const WAKE_CHECK := 0.2
## In cells. Further away, a pack loses his trail.
const FIELD_LIMIT := 40
## With Menace.hunted the far packs come too: the way to him is known further out.
const HUNT_LIMIT := 72
## A pack this near the boss is his, and waits with him.
const BOSS_HOLD := 620.0
const EXPLODE_RANGE := 120.0
## Seconds between two drops from the same pile.
const LOOT_GAP := 0.07
## Kills in one frame that count as a big moment.
const MASS_KILL := 4
const TALL_WALL := 74.0
## Cells between two torches, at least.
const TORCH_GAP := 7.0
const PACKS := 6 * DungeonMap.AREA
## Draugr in a pack and in an ambush on the first map. Each map adds GROWTH more, up to a limit.
const PACK_SIZE := 8
const PACK_SPREAD := 200.0
## The first map teaches claws alone. From here on, some of each pack are archers.
const ARCHERS_FROM := 2
const ARCHERS := 2
const MOST_ARCHERS := 4
## One in each pack from here on, and two from twice as deep.
const BLOATED_FROM := 3
## Leapers in a pack: one from this map on, two from the later one.
const LEAPERS_FROM := 2
const TWO_LEAPERS_FROM := 6
## From here on, every WOLF_PACK_EACH-th pack is wolves only. It is smaller, because they are faster.
const WOLVES_FROM := 4
const WOLF_PACK_EACH := 4
const WOLF_PACK_SHARE := 0.6
## From here on, every other pack of draugr has a chanter in its middle.
const CHANTERS_FROM := 5
## From here on, the other packs of draugr march behind shield-bearers.
const SHIELDS_FROM := 6
const SHIELDS_EACH := 3
## From here on, every third pack of draugr has hexers behind it.
const HEXERS_FROM := 7
## A warlock stands with every third pack from this map on.
const WARLOCKS_FROM := 3
const HEXERS_EACH := 2
## On the first map, the packs nearest the start are smaller and have no elite. He meets them
## with one rune and no loot, and often two or three packs at once.
const FIRST_PACKS := 3
const FIRST_PACK_SHARE := 0.5
## Places where draugr climb out of the ground around the player.
const AMBUSHES := 4 * DungeonMap.AREA
const AMBUSH_SIZE := 5
## Seconds a map must stay empty before it counts as swept.
const SWEEP_WAIT := 0.6
## With so few left in a room that is shut, the next wave climbs out.
const WAVE_AT := 3
## So far in from every door, in cells, he is in a room and not on its threshold.
const ROOM_DEEP := 2.5
## Of a finale: the share of a boss's health at which the next one joins, how long his circle shows first, and how far
## from the hunter it lies.
const JOIN_AT := 0.5
const JOIN_TIME := 1.3
const JOIN_FAR := 260.0
const GROWTH := 2
const MOST_GROWTH := 10
const AMBUSH_RANGE := 230.0
## Cells between an ambush and a pack.
const AMBUSH_GAP := 6.0
## As many as on a small map: a wide one rewards the walk, not the size.
const CHESTS := 3
## Cells between two packs.
const PACK_GAP := 10.0
## No pack within this many cells from the start, so none is awake or in plain view there.
const SAFE_CELLS := 16.0
## Share of the cells in front of a wall where something stands, and how far from the start the first may be.
const PROPPED := 0.16
const PROP_FREE := 3.0
## Patches of mud on a stage, the cells from his start that stay dry, and the cells between two patches.
const MIRES := 7 * DungeonMap.AREA
const MIRE_FREE := 7.0
const MIRE_APART := 12.0
## In a bare run as many lie there as it says: the longer no place is found, the nearer to each other they may lie.
const BARE_APART: Array[float] = [12.0, 9.0, 7.0, 5.0]
const MIRE_TRIES := 400 * DungeonMap.AREA
## Spike plates on a barrow's floor.
const PLATES := 6 * DungeonMap.AREA
## Rooms have less floor than one wide space: this share of the mud and the plates lies in them.
const ROOMS_LITTER := 0.35
## How much room a landmark keeps to itself, in cells.
const LANDMARK_ROOM := 2.2

@export var player: Player

## Before a hunt, the depth of the map it goes on with.
var depth := 1
## True while no stage is built: he stands on an empty floor under the hunt's map, and nothing can happen to him.
var is_home := false
## The choice this map came from.
var offer := MapOffer.new()
## The oaths that lie on this map (Oaths.ALL). None before a hunt or in the practice yard.
var oaths: Array[int] = []
## Kills count towards these. None in a bare run.
var deeds: Deeds
## What this map is made of.
var biome := Biome.of(Biome.Kind.BARROW)
var map: DungeonMap
## The seed the map was built from, so a playtest can name a map to look at again.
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
## The room that is shut around him until none of the dead stands in it. Only on a map of rooms.
var shut_room: RoomPlan.Room
## Rooms that will not shut on him again.
var cleared_rooms: Array[RoomPlan.Room] = []
## Which of BOSSES he is. Below zero where another waits.
var boss_kind := -1
var portal: Portal
var kills := 0
## The chests that stand on this map, the hoard among them, and how many of them he has opened.
var chests_here := 0
var chests_opened := 0
var streak := KillStreak.new()
## Longest on this map.
var best_streak := 0
var torches: Array[Torch] = []
## Only to look at.
var props: Array[Prop] = []
## The mud that lies on this stage.
var mires: Array[Mire] = []
## The spike plates in this stage's floor.
var plates: Array[SpikePlate] = []
## What a map of rooms has besides: a thing to know each room by, what the side rooms hold, and the lights in the ways.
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
## Steps to the player from nearby cells. Enemies follow it around corners.
var player_field: PackedInt32Array = []
var rng := RandomNumberGenerator.new()
## Sends the dead at him while the map's boss lives.
var swarm: Swarm
var time_left := STAGE_TIME
## Off for a map without a clock.
var timed := true

var _floor: Array[FloorTiles] = []
var _player_cell := Vector2i(-1, -1)
var _wake_left := 0.0
var _kill_frame := -1
var _kills_this_frame := 0

@onready var actors: Node2D = $Actors
@onready var hit_stop: HitStop = $HitStop


func _process(delta: float) -> void:
	if map == null:
		return
	# Draugr awake: the music's fight layer is heard.
	Sound.set_fight(not awake.is_empty())
	var cell := DungeonMap.to_cell(player.ground)
	if cell != _player_cell:
		_player_cell = cell
		player_field = map.distance_field(cell, HUNT_LIMIT if Menace.hunted else FIELD_LIMIT)
		_come_into(map.room_at(cell))
	if locks and not sealed and is_guarded() and not is_home and map.deep_in_arena(player.ground):
		seal_arena()
	_tick_room(delta)
	_tick_finale(delta)
	if streak.run_down(delta):
		_end_streak()
	if not is_home and not is_swept and not is_guarded() and portal != null and left() == 0 and hidden() == 0:
		_empty_for += delta
		if _empty_for >= SWEEP_WAIT:
			is_swept = true
			swept.emit()
	else:
		_empty_for = 0.0
	if swarm != null:
		swarm.tick(delta)
	_tick_win()
	_tick_boss_pick(delta)
	if is_timed():
		_run_clock(delta)
	_wake_left -= delta
	if _wake_left <= 0.0:
		_wake_left = WAKE_CHECK
		_wake_nearby()


## The clock runs on a hunt's map while its boss and the hunter both live, and with Menace.endless on
## after the boss's fall too: who stays to reap the waves stays on the clock.
func is_timed() -> bool:
	return timed and stage_time() > 0.0 and not is_home and (is_guarded() or is_endless()) and not player.is_dead()


## The boss of this map has fallen and the dead keep coming.
func is_endless() -> bool:
	return boss_fell and not Bare.on and Menace.endless and Menace.swarm > 0.0 and not is_home


## How long a stage's clock runs: longer with what he holds for it.
func stage_time() -> float:
	if Bare.on:
		return Bare.minutes * 60.0 + (player.inventory.stat(&"stage_time", 0.0) if player != null else 0.0) if Bare.minutes > 0.0 else 0.0
	return STAGE_TIME + (player.inventory.stat(&"stage_time", 0.0) if player != null else 0.0)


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
			var tiles := FloorTiles.create(map, Vector2i(x, y), noise, biome)
			_floor.append(tiles)
			add_child(tiles)


## Builds a new map and puts the player at its start.
func build(p_depth: int, map_seed: int, p_offer := MapOffer.new()) -> void:
	offer = p_offer
	_clear(p_depth, map_seed)
	_populate()


## The empty floor he waits on while he looks at the hunt's map. `p_depth` is the depth of the next stage.
func build_home(p_depth: int) -> void:
	offer = MapOffer.new()
	oaths = []
	_clear(p_depth, DungeonMap.NOWHERE)


## Takes away the old map and lays the floor and walls of the next.
func _clear(p_depth: int, map_seed: int) -> void:
	depth = p_depth
	is_home = map_seed == DungeonMap.NOWHERE
	biome = Biome.of(offer.biome)
	hit_stop.cancel()
	_boss_pick_in = 0.0
	_win_in = 0.0
	_picks.clear()
	open_pick = -1
	reward_held = false
	_end_streak()
	player.camera.stop_look()
	rng.seed = map_seed
	map_seed_used = map_seed
	swarm = Swarm.new(self, map_seed)
	_shard_dice.seed = map_seed * 43 + 389
	time_left = stage_time()
	# He still has the health he left the last stage with: a spring is a little likelier for one who is nearly done.
	has_spring = Bare.on and not is_home and Bare.finds_spring(depth, player.health / player.max_health(), map_seed)
	has_shrine = Bare.on and not is_home and Bare.finds_shrine(map_seed)
	map = DungeonMap.new(map_seed, Bare.on, Bare.chests + int(has_spring) + int(has_shrine), Bare.fights_on(depth))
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
	best_streak = 0
	_player_cell = Vector2i(-1, -1)
	player.place(map.start_at())
	_build_walls()
	_lay_floor()
	_dress_rooms()
	_stand_props()
	_lay_mires()
	_lay_plates()


func spawn(scene: PackedScene, at: Vector2) -> Draugr:
	var enemy: Draugr = scene.instantiate()
	enemy.setup(self, map.constrain(at, Draugr.RADIUS))
	enemy.kind = scene.resource_path.get_file().get_basename()
	if Bare.on:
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
		enemy.wake()
		_call_pack(enemy)
		if enemy is Boss and is_guard(enemy):
			Sound.play_music(&"boss")
			player.camera.shake(8.0)
			# Not in the middle of a fight with another.
			if enemy == boss:
				player.camera.look(enemy.position, 0.12, 1.0)
			announced.emit((enemy as Boss).title, (enemy as Boss).subtitle if enemy == boss else "joins the fight", Color(1.0, 0.72, 0.55), enemy.position)
		else:
			sound(&"draugr_wake", enemy.ground)
		if enemy.tip != "" and player.inventory.meet(enemy.tip_title):
			tip.emit(enemy.tip_title, enemy.tip)


## Enemies a circle touches, unless a wall is in between.
func enemies_within(at: Vector2, radius: float) -> Array[Draugr]:
	var found: Array[Draugr] = []
	for enemy: Draugr in enemies:
		if enemy.ground.distance_to(at) <= radius + enemy.radius and map.has_line(at, enemy.ground):
			found.append(enemy)
	return found


func nearest_enemy(at: Vector2, radius: float, skip: Array[Draugr] = []) -> Draugr:
	var best: Draugr = null
	var best_distance := radius
	for enemy: Draugr in enemies:
		var distance := enemy.ground.distance_to(at) - enemy.radius
		if distance <= best_distance and not skip.has(enemy) and map.has_line(at, enemy.ground):
			best = enemy
			best_distance = distance
	return best


func sound(id: StringName, at: Vector2, pitch: float = 1.0) -> void:
	Sound.play_at(id, at, player.ground, pitch)


func add_effect(effect: Node2D) -> void:
	actors.add_child(effect)


## `wait` is the time until the first drop comes out.
func drop_loot(source: Loot.Source, at: Vector2, wait: float = 0.0) -> Array[Loot]:
	tell_loot()
	var find := player.inventory.stat(&"find", 1.0) - 1.0
	if offer.prizes.has(MapOffer.Prize.FORTUNE):
		find = (1.0 + find) * 2.0 - 1.0
	var drops := Loot.roll(source, depth, find, _known_runes(), rng, player.inventory.stat(&"drop_chance", 1.0))
	_scatter(drops, at, wait, rng)
	return drops


## The map's hoard offers two prizes, a rich one three, a king's three that are all rare or better, and he
## takes ONE of them. Its own dice say how rich it is and what it offers. `forced` picks the tier, for tests and pictures.
func open_hoard(at: Vector2, forced := -1, golden := true) -> void:
	if Bare.on:
		hoard_opened.emit(relic_prizes(at, false), Chest.Tier.RICH, at, golden, "")
		return
	# The map's dice still roll a chest here, so the rest of the map is what it was when chests
	# scattered their loot. Of that roll only the gold is kept: it spills beside the three.
	for rolled: Loot in Loot.roll(Loot.Source.CHEST, depth, 0.0, _known_runes(), rng):
		if rolled.kind == Loot.Kind.GOLD:
			_scatter([rolled], at, 0.0, rng)
		else:
			rng.randf()
			rng.randf()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, Vector2i(at)])
	var tier := Chest.tier_of(dice.randf()) if forced < 0 else forced
	var find := player.inventory.stat(&"find", 1.0) - 1.0
	tell_loot()
	var prizes: Array[Loot] = []
	for i: int in Chest.PRIZES[tier]:
		prizes.append(Loot.treasure(depth, dice) if tier == Chest.Tier.KINGLY else Loot.choice(depth, find, dice))
	if tier != Chest.Tier.KINGLY:
		Loot.one_orb(prizes, dice)
	player.inventory.fresh_artifacts(prizes, dice)
	hoard_opened.emit(prizes, tier, at, golden, "")


## Says to the loot rolls which runes he holds: a chest turns up only those.
func tell_loot() -> void:
	Loot.held = player.inventory.owned_runes() if player != null else ([] as Array[StringName])


## What a fallen boss leaves. His gold and blood burst out of him, and what the room promised when that is
## gold or embers. The rest is laid out for him to choose from, once his death has had its moment, one
## choice after the other: his bracer's waking, the room's own choice, an elite hunt's artifacts.
const BOSS_PICK_WAIT := 0.9
enum Pick { WAKE, ROOM, ELITE }
var _boss_pick_in := 0.0
## Real seconds until the valkyrie comes, once the last of a bare run is down.
const WIN_WAIT := 1.6
var _win_in := 0.0
var _boss_pick_at := Vector2.ZERO
var _boss_name := ""
## The choices still to come, in the order they are shown.
var _picks: Array[Pick] = []
## The one on the screen, or -1: whoever shows it says when it is done (pick_done).
var open_pick := -1
## The room's prize is given outright, and by luck its boss offers a support rune too: he takes one of the
## two. So the prize is not given at the kill: Main pays it when he takes its card (pay_room).
var reward_held := false


func _boss_loot(fallen: Draugr) -> void:
	if Bare.on:
		return
	var at := fallen.ground
	var find := player.inventory.stat(&"find", 1.0) - 1.0
	if offer.prizes.has(MapOffer.Prize.FORTUNE):
		find = (1.0 + find) * 2.0 - 1.0
	var spilled: Array[Loot] = []
	for rolled: Loot in Loot.roll(Loot.Source.BOSS, depth, find, _known_runes(), rng, player.inventory.stat(&"drop_chance", 1.0)):
		if rolled.kind == Loot.Kind.GOLD or rolled.kind == Loot.Kind.BLOOD:
			spilled.append(rolled)
	_boss_pick_at = at
	_boss_name = (fallen as Boss).short_name if fallen is Boss else ""
	_picks.clear()
	open_pick = -1
	if player.inventory.bracer.is_asleep():
		_picks.append(Pick.WAKE)
	reward_held = offer.reward != MapOffer.Reward.NONE and not offer.is_choice() and offers_support()
	if offer.is_choice() or reward_held:
		_picks.append(Pick.ROOM)
	if offer.elite:
		_picks.append(Pick.ELITE)
	if not reward_held:
		spilled.append_array(offer.reward_loot(depth))
	_scatter(spilled, at, LastLight.GATHER, rng)
	_boss_pick_in = BOSS_PICK_WAIT if not _picks.is_empty() else 0.0


## Whether this room's boss offers a support rune he lacks beside its prize. By dice of the map's own, so
## it is the same however often it is asked. Never where no support is left for him to find: one of his
## own runes to grow is no match for a room's prize.
func offers_support() -> bool:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, depth, "support"])
	if dice.randf() >= offer.support_odds():
		return false
	return not Loot.fresh(player.inventory.bracer.main_rune(), player.inventory.owned_runes()).is_empty()


## What the room's boss lays out. A room of runes: three supports he lacks. A room of artifacts: three
## artifacts, one of them a support rune when luck has it. Any other room, when luck has it: its own
## prize or a support rune. Empty when the room gives no choice.
func room_prizes() -> Array[Loot]:
	if Bare.on:
		return bare_runes()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, Vector2i(_boss_pick_at), depth])
	tell_loot()
	var skill := player.inventory.bracer.main_rune()
	var owned := player.inventory.owned_runes()
	var prizes: Array[Loot] = []
	match offer.reward:
		MapOffer.Reward.RUNES:
			return Loot.rune_choices(skill, owned, dice)
		MapOffer.Reward.ARTIFACTS:
			for i: int in MapOffer.REWARD_ARTIFACTS:
				prizes.append(Loot.treasure(depth, dice))
			player.inventory.fresh_artifacts(prizes, dice)
			if offers_support():
				prizes[0] = Loot.fresh_support(skill, owned, dice)
		MapOffer.Reward.NONE:
			pass
		_:
			# Decided at the kill (reward_held): the offer stands, unless his bracer's waking took the last
			# support there was to find. Then the room pays as it promised (Main, on an empty choice).
			if reward_held and not Loot.fresh(skill, owned).is_empty():
				prizes = [Loot.of_room(offer.reward, depth), Loot.fresh_support(skill, owned, dice)]
	return prizes


func bare_runes() -> Array[Loot]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, Vector2i(_boss_pick_at), depth])
	return Loot.rune_choices(player.inventory.bracer.main_rune(), player.inventory.owned_runes(), dice).slice(0, Bare.boss_runes)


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
	return prizes


## A boss of a bare run leaves a choice of support runes, champions one of great artifacts. The last of the run leaves
## nothing: there is no fight left to use it in.
func _bare_spoils(fallen: Draugr) -> void:
	if Bare.is_last(depth) or fallen is Boss and Bare.boss_runes < 1:
		return
	_boss_pick_at = fallen.ground
	_boss_name = (fallen as Boss).short_name if fallen is Boss else ""
	_picks.assign([Pick.ROOM if fallen is Boss else Pick.ELITE])
	open_pick = -1
	_boss_pick_in = BOSS_PICK_WAIT


## An elite hunt's own: a choice of artifacts, each another.
func elite_prizes() -> Array[Loot]:
	if Bare.on:
		return relic_prizes(_boss_pick_at, true)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([map_seed_used, Vector2i(_boss_pick_at), depth, "elite"])
	var prizes: Array[Loot] = []
	for i: int in MapOffer.ELITE_ARTIFACTS:
		prizes.append(Loot.treasure(depth, dice))
	player.inventory.fresh_artifacts(prizes, dice)
	return prizes


## A bare run is won. From now on nothing can take that from him, and in a moment he is fetched: there is no way on.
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
		if pick == Pick.WAKE:
			open_pick = pick
			bracer_wakes.emit()
			return
		var prizes := room_prizes() if pick == Pick.ROOM else elite_prizes()
		if prizes.is_empty():
			if pick == Pick.ROOM and reward_held:
				room_owed.emit()
			continue
		var named := "Spoils" if _boss_name == "" else "%s's spoils" % _boss_name
		open_pick = pick
		hoard_opened.emit(prizes, Chest.Tier.RICH, _boss_pick_at, true, ("The champions' hoard" if Bare.on else "The elite's hoard") if pick == Pick.ELITE else named)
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


## A room's prize that was held back for a choice: he took its card, so it is paid now. Gold and embers
## go straight to him, for the way on may stand open where he is; rest is Main's to give.
func pay_room() -> void:
	if not reward_held:
		return
	reward_held = false
	for loot: Loot in offer.reward_loot(depth):
		if loot.kind == Loot.Kind.GOLD:
			player.inventory.add_gold(loot.amount)
		else:
			player.inventory.stow(loot)


## The one prize he took from the hoard jumps out of it.
func take_prize(prize: Loot, at: Vector2) -> void:
	add_effect(Drop.create(self, prize, at, at))


func _scatter(drops: Array[Loot], at: Vector2, wait: float, dice: RandomNumberGenerator) -> void:
	for loot: Loot in drops:
		var landing := map.constrain(at + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(30.0, 110.0), 20.0)
		if not map.has_line(at, landing):
			landing = at
		add_effect(Drop.create(self, loot, at, landing, wait))
		wait += LOOT_GAP


func on_enemy_died(enemy: Draugr) -> void:
	enemies.erase(enemy)
	awake.erase(enemy)
	kills += 1
	player.tally.kills += 1
	if deeds != null:
		deeds.killed()
	if not Bare.on and streak.add():
		# Higher with every tier.
		Sound.play(&"streak", 0.0, pow(2.0, KillStreak.tier_of(streak.count) * 3.0 / 12.0))
		player.queue_redraw()
	best_streak = maxi(best_streak, streak.count)
	_mark_big_kills(enemy)
	sound(&"draugr_die", enemy.ground)
	player.heal(player.inventory.stat(&"life_on_kill", 0.0))
	if Bare.on and not player.is_dead() and player.inventory.artifacts.feast():
		player.heal(1.0)
		message.emit("%s: +1 max health" % Artifacts.title(&"kettle"), Artifacts.COLOR)
	if levels and not is_home and (deeds != null or Bare.on):
		# Nothing is handed over at the kill, and most of the many leave nothing at all. What is left lies
		# where the enemy fell, a little to one side so two do not hide each other, and a boss's comes to him.
		var worth := Growth.BOSS if enemy is Boss else enemy.shard_worth
		if _shard_dice.randf() < Growth.odds(worth) * shard_luck:
			add_effect(ExpShard.create(self, map.constrain(enemy.ground + Vector2.from_angle(kills * 2.4) * 10.0, 10.0), worth, is_guard(enemy)))
	# Loot is a boss's and a chest's. A kill leaves none: no gear, no rune, no orb, no gold, no blood.
	if enemy.loot_source == Loot.Source.BOSS:
		_boss_loot(enemy)
	var explode := player.inventory.stat(&"explode", 0.0)
	if explode > 0.0:
		_explode(enemy.ground, enemy.max_health * explode)
	if not is_guard(enemy):
		return
	guards.erase(enemy)
	if Bare.on and enemy is Boss:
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
	if Bare.on and Bare.is_last(depth):
		win()
		Sound.play(&"victory")
		Sound.play_music(&"dungeon")
		cleared.emit()
		return
	# The way on opens where he fell. With Menace.endless the swarm comes on in waves and the clock runs.
	portal = Portal.create(self, map.constrain(enemy.ground, Portal.REACH))
	add_effect(portal)
	Sound.play(&"portal")
	Sound.play(&"victory")
	Sound.play_music(&"dungeon")
	message.emit("The way on is open", Color(0.5, 0.9, 1.0))
	if Bare.on:
		_call_shards()
		_bare_spoils(enemy)
	if is_endless():
		message.emit("The dead keep coming, stronger each wave. Leave, or stay and reap.", Color(1.0, 0.6, 0.45))
	cleared.emit()


func _end_streak() -> void:
	if KillStreak.tier_of(streak.count) >= 0:
		message.emit("%s: %d kills in a row" % [KillStreak.name_of(streak.count), streak.count], KillStreak.color_of(streak.count))
	streak.clear()
	player.queue_redraw()


## Freezes time for an elite, or for many kills at once.
func _mark_big_kills(enemy: Draugr) -> void:
	if _kill_frame != Engine.get_process_frames():
		_kill_frame = Engine.get_process_frames()
		_kills_this_frame = 0
	_kills_this_frame += 1
	if enemy.loot_source == Loot.Source.ELITE:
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


## The spots he is likely to reach first, on the first map only.
func first_packs(packs: Array[Vector2i]) -> Array[Vector2i]:
	if depth > 1:
		return []
	# On a floor of rooms he may take any door first: behind each of them it is as easy.
	if map.plan != null:
		return packs.filter(func(spot: Vector2i) -> bool: return map.room_at(spot).far == 1)
	var nearest := packs.duplicate()
	nearest.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - map.start).length_squared() < (b - map.start).length_squared())
	return nearest.slice(0, FIRST_PACKS)


## Of the draugr at this place in a pack.
func _kind(index: int) -> PackedScene:
	if index < archers_in_pack():
		return ARCHER
	var special := index - archers_in_pack()
	if special < leapers_in_pack():
		return LEAPER
	special -= leapers_in_pack()
	if special < bloated_in_pack():
		return BLOATED
	return _common(special - bloated_in_pack())


## Of those who are nobody special, by their place among them. In a bare run they are not all alike: every third has a
## spear, and every sixth leaps. In the forges every sixth is a son of Muspel.
func _common(index: int) -> PackedScene:
	if Bare.on and index % 3 == 1 and depth >= _from(&"spearman", 1):
		return SPEARMAN
	if Bare.on and index % 6 == 2 and biome.kind == Biome.Kind.FORGE and depth >= _from(&"muspel", 2):
		return MUSPEL
	if Bare.on and index % 6 == 5 and depth >= _from(&"leaper", LEAPERS_FROM):
		return LEAPER
	return DRAUGR


## One more every BLOATED_FROM stages, up to two.
func bloated_in_pack() -> int:
	var first := _from(&"bloated", BLOATED_FROM)
	return 0 if depth < first else mini(1 + (depth - first) / BLOATED_FROM, 2)


## The stage a kind first comes on: the dev menu can turn it in a bare run.
static func _from(kind: StringName, usual: int) -> int:
	return Bare.kind_row(kind)[3] if Bare.on else usual


## Who comes with the swarm, for a roll from 0 to 1: mostly claws, and the kinds a map's packs hold from
## the same maps on. Below 0 it is the warlock who comes with some groups, or nothing before her maps.
func swarm_kind(roll: float) -> PackedScene:
	if roll < 0.0:
		return WARLOCK if depth >= _from(&"warlock", WARLOCKS_FROM) else null
	if roll < 0.14 and depth >= _from(&"archer", ARCHERS_FROM):
		return ARCHER
	if roll < 0.26 and depth >= _from(&"leaper", LEAPERS_FROM):
		return LEAPER
	if roll < 0.34 and depth >= _from(&"bloated", BLOATED_FROM):
		return BLOATED
	if roll < 0.46 and depth >= _from(&"wolf", WOLVES_FROM):
		return WOLF
	return DRAUGR


## Who stands back in a boss fight's group, for a roll from 0 to 1: mostly bows, and the spell kinds from
## their own maps on. Nobody before the first of them.
static func boss_fight_kind(at_depth: int, roll: float) -> PackedScene:
	var kinds: Array = [[ARCHER, _from(&"archer", ARCHERS_FROM), 0.6], [WARLOCK, _from(&"warlock", WARLOCKS_FROM), 0.15], [CHANTER, _from(&"chanter", CHANTERS_FROM), 0.15], [HEXER, _from(&"hexer", HEXERS_FROM), 0.1]]
	var open: Array = kinds.filter(func(kind: Array) -> bool: return at_depth >= kind[1])
	var whole := 0.0
	for kind: Array in open:
		whole += kind[2]
	var left := roll * whole
	for kind: Array in open:
		left -= kind[2]
		if left < 0.0:
			return kind[0]
	return null if open.is_empty() else open[-1][0]


func leapers_in_pack() -> int:
	return 0 if depth < _from(&"leaper", LEAPERS_FROM) else 1 if depth < TWO_LEAPERS_FROM and not Menace.kinds(depth) else 2


func leapers_leaping() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Leaper and (enemy as Leaper).is_leaping()).size()


## About to sweep, on the whole map.
func muspels_sweeping() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Muspel and (enemy as Muspel).is_sweeping()).size()


## About to thrust, on the whole map.
func spearmen_thrusting() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Spearman and (enemy as Spearman).is_thrusting()).size()


## One more every second map.
func archers_in_pack() -> int:
	return 0 if depth < _from(&"archer", ARCHERS_FROM) else mini(ARCHERS + (depth - _from(&"archer", ARCHERS_FROM)) / 2, MOST_ARCHERS)


func wolves_pouncing() -> int:
	return awake.filter(func(enemy: Draugr) -> bool: return enemy is Wolf and (enemy as Wolf).is_pouncing()).size()


func has_hexers(pack: int) -> bool:
	return depth >= _from(&"hexer", HEXERS_FROM) and pack % 3 == 1


func has_warlock(pack: int) -> bool:
	return depth >= _from(&"warlock", WARLOCKS_FROM) and (pack % 2 == 1 if Menace.kinds(depth) else pack % 3 == 2)


func has_shields(pack: int) -> bool:
	return depth >= _from(&"shield_bearer", SHIELDS_FROM) and pack % 2 == 1


func has_chanter(pack: int) -> bool:
	return depth >= _from(&"chanter", CHANTERS_FROM) and pack % 2 == 0


func has_wolves(pack: int) -> bool:
	return depth >= _from(&"wolf", WOLVES_FROM) and pack % WOLF_PACK_EACH == 1


func archers_aiming() -> int:
	return awake.reduce(func(count: int, enemy: Draugr) -> int: return count + int(enemy is Archer and (enemy as Archer).is_aiming()), 0)


func _growth() -> int:
	if Bare.on:
		return 0
	return mini((depth - 1) * GROWTH, MOST_GROWTH)


## Graves open all around the player, but never right under him.
func _spring_ambush() -> void:
	player.camera.shake(3.0)
	for i: int in AMBUSH_SIZE + rng.randi_range(0, 3) + _growth():
		var at := map.constrain(player.ground + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(130.0, 290.0), Draugr.RADIUS)
		if at.distance_to(player.ground) > 110.0 and map.has_line(player.ground, at):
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
	for near: RoomPlan.Room in [room] + map.plan.beside(room):
		if not known.has(near):
			known.append(near)
	if shrine != null and _in_room(room, shrine.ground):
		tip.emit("Shrine of Hel", "Her chest costs %d%% of your health. Touch it to pay." % roundi(Bare.shrine_price))


## Whether he knows of the room this lies in. Always on a map without rooms.
func knows(at: Vector2) -> bool:
	return map.plan == null or known.has(map.room_at(DungeonMap.to_cell(at)))


func _in_room(room: RoomPlan.Room, at: Vector2) -> bool:
	return map.room_at(DungeonMap.to_cell(at)) == room


func foes_in(room: RoomPlan.Room) -> Array[Draugr]:
	return enemies.filter(func(enemy: Draugr) -> bool: return enemy.health > 0.0 and _in_room(room, enemy.ground))


## Each room is a fight of its own: it shuts behind him, everyone in it wakes, and it opens when they are slain.
## Whoever was drawn out of it before he came in does not keep it shut.
func _tick_room(delta: float) -> void:
	if map.plan == null or not locks or player.is_dead():
		return
	if shut_room == null:
		var here := map.room_at(_player_cell)
		if here == null or here.kind == RoomPlan.Kind.START or here.kind == RoomPlan.Kind.BOSS or cleared_rooms.has(here):
			return
		if map.doors_of(here).any(func(door: Vector2i) -> bool: return Vector2(door).distance_to(DungeonMap.to_grid(player.ground)) < ROOM_DEEP):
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
	for enemy: Draugr in inside:
		# The first of a pack calls the rest, a moment after each other.
		if not awake.has(enemy) and not enemy.is_called():
			wake(enemy)


func _open_room() -> void:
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


## Asleep in a room he has not come into: seen through the door, but not woken by it.
func _waits_in_room(enemy: Draugr) -> bool:
	if map.plan == null or not locks:
		return false
	if guards.has(enemy):
		return not sealed
	var room := map.room_at(DungeonMap.to_cell(enemy.ground))
	return room != null and room.kind != RoomPlan.Kind.BOSS and room != shut_room and not cleared_rooms.has(room)


## The nearest pack that still sleeps comes for him. Not the boss, nor those who stand with him. Returns who woke.
func call_sleeper() -> Draugr:
	var best: Draugr = null
	for enemy: Draugr in enemies:
		if enemy == boss or awake.has(enemy) or enemy.pack.has(boss):
			continue
		if boss != null and enemy.ground.distance_to(boss.ground) < BOSS_HOLD:
			continue
		if best == null or enemy.ground.distance_squared_to(player.ground) < best.ground.distance_squared_to(player.ground):
			best = enemy
	if best != null:
		wake(best)
	return best


func _wake_nearby() -> void:
	if player.is_dead():
		return
	# In a room they are a wave of its fight, and wait for that.
	for spot: Vector2 in ambushes if map.plan == null else []:
		if spot.distance_to(player.ground) < AMBUSH_RANGE and map.has_line(spot, player.ground):
			ambushes.erase(spot)
			_spring_ambush()
			break
	for enemy: Draugr in enemies:
		if not awake.has(enemy) and enemy.ground.distance_to(player.ground) < WAKE_RANGE and not _waits_in_room(enemy) \
				and map.has_line(enemy.ground, player.ground):
			wake(enemy)


## Their names on the way and as the one who ends a hunt, in the order of BOSSES. The bosses name themselves the same.
const BOSS_TITLES: Array[String] = ["Hrodvar, the Barrow Jarl", "Gullveig, the Bone Seer", "Garm, Hound of Hel"]
const END_TITLES: Array[String] = ["Hrodvar, King Under the Barrow", "Gullveig, Thrice Burned", "Garm, Unchained"]


## How each of BOSSES fights, in a line: what to watch for and when to strike.
const BOSS_WAYS: Array[String] = [
	"Slams around him, leaps at you and throws his axe. Strike while his hands are empty.",
	"Keeps away, throws spears in a fan and curses where you stand. Strike when she rests.",
	"Charges along a strip he shows first. Strike when he is out of breath.",
]
## And what each has learned by the second round of a bare run.
const LEARNED_WAYS: Array[String] = [
	"New: he splits the ground in eight lines. Stand between them.",
	"New: she lays a ring of curses. Stay inside, then step out.",
	"New: his charge leaves fire behind. Do not cross it.",
]
const CROWNED_WAY := "Crowned, he rages when nearly down."
const HEL_WAY := "Spears in a full ring, curses beside you as well as on you, and a blast if you come close."


## How the boss of that name fights, or nothing for a name that is not a boss's.
## `brief` leaves out what the crown adds: the line under his health bar has to end before the map.
static func way_of(title: String, brief := false) -> String:
	if BOSS_TITLES.has(title):
		return BOSS_WAYS[BOSS_TITLES.find(title)]
	if END_TITLES.has(title):
		var kind := END_TITLES.find(title)
		if brief:
			return BOSS_WAYS[kind]
		# Gullveig is the only woman among them.
		return "%s %s" % [BOSS_WAYS[kind], CROWNED_WAY.replace(", he ", ", she ") if kind == 1 else CROWNED_WAY]
	return HEL_WAY if title == Hel.TITLE else ""


## Who waits at the end of a map behind this door, or nothing where that is not known.
static func waits(stage: int, door: MapOffer) -> String:
	if Run.is_depths(stage):
		return ""
	if not Run.is_last(stage):
		return BOSS_TITLES[boss_of(stage, 0)]
	return END_TITLES[door.ender] if door.ender >= 0 else ""


## Which of BOSSES waits on this map. On the way each place of the hunt has its own order (Realm), and the map decides who ends it.
## A bare run goes through no such places: there they take turns.
static func boss_of(stage: int, map_seed: int) -> int:
	if Run.is_last(stage):
		return posmod(map_seed, BOSSES.size())
	return posmod(stage - 1, BOSSES.size()) if Bare.on else Realm.BOSSES[maxi(stage, 1) - 1]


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
	if Run.is_depths(depth):
		boss = spawn(HEL, map.boss_at()) as Boss
	elif Bare.on and Bare.has_champions(depth):
		_place_champions()
	elif Bare.on and Bare.is_finale(depth):
		coming.assign(Bare.lords_of(depth))
		var first_lord: Vector2i = coming.pop_front()
		boss_kind = first_lord.x
		boss = spawn(BOSSES[boss_kind], map.boss_at()) as Boss
		boss.stand_together(first_lord.y)
		_lords.append(boss)
	else:
		var last_one := Run.is_last(depth) and offer.ender >= 0
		boss_kind = offer.ender if last_one else boss_of(depth, rng.seed)
		boss = spawn(BOSSES[boss_kind], map.boss_at()) as Boss
		if Run.is_last(depth):
			boss.crown()
	var packs := map.spread_spots(PACKS, PACK_GAP, SAFE_CELLS, rng) if map.plan == null else map.room_spots(rng)
	var first := first_packs(packs)
	for spot: Vector2i in packs:
		var pack_at := DungeonMap.to_ground(Vector2(spot))
		var pack: Array[Draugr] = []
		var more_of_them := rng.randi_range(0, 4)
		var size := float(Bare.pack + Bare.round_pack * (Bare.round_of(depth) - 1) + more_of_them) if Bare.on else (PACK_SIZE + more_of_them + _growth()) * offer.times(MapOffer.Danger.SWARM, MapOffer.LARGER) * Menace.eased(Menace.pack, depth)
		var wolves := has_wolves(packs.find(spot))
		for i: int in roundi(size * (WOLF_PACK_SHARE if wolves else FIRST_PACK_SHARE if first.has(spot) else 1.0)):
			pack.append(spawn(WOLF if wolves else _kind(i), pack_at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, PACK_SPREAD)))
		# An elite hunt has one in every such pack, and more of them. Those the map's dice did not send are
		# named without them, so the rest of the map is what it would have been.
		var sent := rng.randf() < 0.6
		# In the last round each group has one.
		if Bare.on and Bare.round_of(depth) >= 3:
			sent = true
		var room := map.room_at(spot)
		if (sent or offer.elite) and not first.has(spot):
			pack.append(spawn(WOLF if wolves else DRAUGR, pack_at))
			var named := (rng.randi() if sent else packs.find(spot)) % Draugr.ELITES.size()
			pack.back().make_elite(named)
			for more: int in range(1, MapOffer.ELITE_EACH if offer.elite else 1):
				pack.append(spawn(WOLF if wolves else DRAUGR, pack_at + Vector2.from_angle(more * 2.1 + packs.find(spot)) * PACK_SPREAD * 0.5))
				pack.back().make_elite((named + more) % Draugr.ELITES.size())
		if has_chanter(packs.find(spot)) and not wolves:
			pack.append(spawn(CHANTER, pack_at))
		if has_warlock(packs.find(spot)) and not wolves and not first.has(spot):
			# Placed without the map's dice, so nothing rolled after her changes.
			pack.append(spawn(WARLOCK, pack_at + Vector2.from_angle(packs.find(spot) * 2.4) * PACK_SPREAD * 0.6))
		if has_hexers(packs.find(spot)) and not wolves and not first.has(spot):
			for i: int in HEXERS_EACH:
				pack.append(spawn(HEXER, pack_at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, PACK_SPREAD)))
		if has_shields(packs.find(spot)) and not wolves and not first.has(spot):
			for i: int in SHIELDS_EACH:
				pack.append(spawn(SHIELD_BEARER, pack_at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, PACK_SPREAD)))
		for enemy: Draugr in pack:
			enemy.pack = pack
			# In a map of rooms a pack stands in its room, all of it.
			if room != null and not _in_room(room, enemy.ground):
				enemy.ground = map.constrain(pack_at.lerp(enemy.ground, 0.4), Draugr.RADIUS)
				enemy.position = Iso.to_screen(enemy.ground)
	if map.plan != null:
		_plan_waves()
		return
	var wanted := roundi(AMBUSHES * offer.times(MapOffer.Danger.GRAVES, 2.0))
	# Closer together when there are twice as many, or they would not fit.
	for spot: Vector2i in map.spread_spots(wanted * 4, AMBUSH_GAP * AMBUSHES / wanted, SAFE_CELLS, rng):
		if ambushes.size() < wanted and not packs.any(func(other: Vector2i) -> bool: return Vector2(spot - other).length() < AMBUSH_GAP):
			ambushes.append(DungeonMap.to_ground(Vector2(spot)))
	# Side places always hold a chest, so they are worth the walk.
	var chests := map.nooks.duplicate()
	chests.append_array(map.spread_spots(CHESTS - chests.size(), PACK_GAP, SAFE_CELLS, rng))
	# The first of them is the map's hoard: in the side place when there is one.
	for spot: Vector2i in chests:
		add_effect(Chest.create(self, DungeonMap.to_ground(Vector2(spot)), spot == chests[0]))


## The rooms next to the start are one fight each. In those further in more rise when the first are nearly slain, and in the
## great room twice.
func _plan_waves() -> void:
	for room: RoomPlan.Room in map.plan.of_kind(RoomPlan.Kind.FIGHT):
		for wave: int in 0 if room.far < 2 else 2 if room.half.x == 5 and room.half.y == 5 else 1:
			ambushes.append(DungeonMap.to_ground(Vector2(room.middle())))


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


## What makes a map of rooms easy to read: a few of the rooms have a thing of their own to know them by (Bare.monuments;
## in every room they would be nothing to look at), every side room holds something, and a light in the way there says what. The boss's gates burn red from the start.
func _dress_rooms() -> void:
	landmarks.clear()
	springs.clear()
	shrine = null
	doorlights.clear()
	if map.plan == null:
		return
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
		var chest := Chest.create(self, DungeonMap.to_ground(Vector2(side.middle())), true)
		actors.add_child(chest)
		_light_way(map.plan.door_of(side), Vector2(side.middle()), Artifacts.COLOR, &"chest", func() -> bool: return is_instance_valid(chest) and not chest.opened)
	if has_shrine and not sides.is_empty():
		var side: RoomPlan.Room = sides.pop_front()
		var altar := Chest.create(self, DungeonMap.to_ground(Vector2(side.middle())))
		altar.wants_blood = true
		shrine = altar
		actors.add_child(altar)
		_light_way(map.plan.door_of(side), Vector2(side.middle()), Chest.BLOOD, &"blood", func() -> bool: return is_instance_valid(altar) and not altar.opened)
	for side: RoomPlan.Room in sides:
		var spring := Wellspring.create(self, DungeonMap.to_ground(Vector2(side.middle())))
		springs.append(spring)
		map.props.append(spring.ground)
		actors.add_child(spring)
		_light_way(map.plan.door_of(side), Vector2(side.middle()), Wellspring.COLOR, &"spring", func() -> bool: return is_instance_valid(spring) and not spring.spent)
	for way: Vector2i in map.plan.ways:
		for ends: Vector2i in [way, Vector2i(way.y, way.x)]:
			if map.plan.rooms[ends.x].kind == RoomPlan.Kind.BOSS:
				# Just outside the ring, where its bars will stand.
				var toward := Vector2(map.plan.rooms[ends.y].at - map.plan.rooms[ends.x].at)
				toward = Vector2(signf(toward.x), 0) if absf(toward.x) > absf(toward.y) else Vector2(0, signf(toward.y))
				var gate := Vector2(map.arena) + Vector2(0.5, 0.5) + toward * (DungeonMap.ARENA + DungeonMap.ARENA_WALL) * DungeonMap.BLOCK
				_light_way(gate, Vector2(map.arena), Seal.COLOR, &"boss", func() -> bool: return is_guarded() and not sealed)


## Up to `count` rooms of the way, no two of them next to each other while there are others.
func _rooms_apart(count: int, dice: RandomNumberGenerator) -> Array[RoomPlan.Room]:
	var left := map.plan.of_kind(RoomPlan.Kind.FIGHT)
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


## Things to look at, against the walls at the back of the floor so nothing in front hides them.
## Their own dice: looks never change how a map plays.
func _stand_props() -> void:
	props.clear()
	if is_home or biome.props.is_empty():
		return
	var kept: Array[Vector2] = []
	for mark: Landmark in landmarks:
		kept.append(DungeonMap.to_grid(mark.ground))
	var dice := RandomNumberGenerator.new()
	for x: int in DungeonMap.SIZE:
		for y: int in DungeonMap.SIZE:
			var cell := Vector2i(x, y)
			if not map.is_floor(cell) or map.in_arena(cell) or Vector2(cell - map.start).length() < PROP_FREE:
				continue
			var back := Vector2.ZERO
			for side: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1)]:
				if not map.is_floor(cell + side):
					back += Vector2(side)
			dice.seed = hash(cell) + rng.seed
			if back == Vector2.ZERO or dice.randf() > PROPPED:
				continue
			if kept.any(func(place: Vector2) -> bool: return place.distance_to(Vector2(cell)) < LANDMARK_ROOM):
				continue
			var kind := biome.props[dice.randi() % biome.props.size()]
			var prop := Prop.create(kind, DungeonMap.to_ground(Vector2(cell) + back * 0.22), biome, dice.randi())
			props.append(prop)
			actors.add_child(prop)


## How many of the most a floor can hold are laid. A bare run says how many it wants itself.
func _litter(most: int, bare: int) -> int:
	if is_home:
		return 0
	return roundi(bare * Menace.mire) if Bare.on else roundi(most * Menace.mire * (ROOMS_LITTER if map.plan != null else 1.0))


## How far one patch or plate must lie from the next, for so many tries.
func _apart(attempt: int) -> float:
	return BARE_APART[attempt / MIRE_TRIES] if Bare.on else MIRE_APART


## Mud, here and there on a stage's floor: never at his start, in the boss's arena, or against a wall.
## Its own dice, so the map is built the same with or without it.
func _lay_mires() -> void:
	for old: Mire in mires:
		old.queue_free()
	mires.clear()
	var wanted := _litter(MIRES, Bare.patches)
	if wanted <= 0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = rng.seed * 31 + 977
	var cells: Array[Vector2i] = []
	for attempt: int in MIRE_TRIES * (BARE_APART.size() if Bare.on else 1):
		if cells.size() >= wanted:
			break
		var cell := Vector2i(dice.randi() % DungeonMap.SIZE, dice.randi() % DungeonMap.SIZE)
		if Vector2(cell - map.start).length() < MIRE_FREE or cells.any(func(other: Vector2i) -> bool: return Vector2(other - cell).length() < _apart(attempt)):
			continue
		var open := true
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var near := cell + Vector2i(x, y)
				if not map.is_floor(near) or map.in_arena(near) or not map.takes_litter(near):
					open = false
		if not open:
			continue
		cells.append(cell)
		var mire := Mire.create(DungeonMap.to_ground(Vector2(cell)), dice.randi(), Mire.REACH, Mire.kind_of(biome, mires.size()), map)
		mires.append(mire)
		actors.add_child(mire)


## Spike plates in a barrow's floor, as far from his start and from each other as the mud is, and never under it.
## Their own dice.
func _lay_plates() -> void:
	for old: SpikePlate in plates:
		old.queue_free()
	plates.clear()
	var wanted := _litter(PLATES, Bare.plates)
	if wanted <= 0 or biome.kind != Biome.Kind.BARROW:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = rng.seed * 37 + 1231
	var cells: Array[Vector2i] = []
	for mire: Mire in mires:
		cells.append(DungeonMap.to_cell(mire.ground))
	var taken := cells.size()
	for attempt: int in MIRE_TRIES * (BARE_APART.size() if Bare.on else 1):
		if cells.size() - taken >= wanted:
			break
		var cell := Vector2i(dice.randi() % DungeonMap.SIZE, dice.randi() % DungeonMap.SIZE)
		if Vector2(cell - map.start).length() < MIRE_FREE or cells.any(func(other: Vector2i) -> bool: return Vector2(other - cell).length() < _apart(attempt)):
			continue
		var open := true
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var near := cell + Vector2i(x, y)
				if not map.is_floor(near) or map.in_arena(near) or not map.takes_litter(near):
					open = false
		if not open:
			continue
		cells.append(cell)
		var plate := SpikePlate.create(DungeonMap.to_ground(Vector2(cell)), self)
		plates.append(plate)
		actors.add_child(plate)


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
		player.take_damage(minf(lightning * Mire.ARC_HIM, Bare.shock if Bare.on else player.max_health() * Mire.ARC_CAP), false, "Lightning in the water", &"lightning")
	sound(&"hit", pool.ground)
	return reached


## Whether one stands in water here that soaks him.
func soaks_at(at: Vector2) -> bool:
	var mire := mire_at(at) if Bare.on else null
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


## Runes he has, and those that lie on the ground for him.
func _known_runes() -> Array[StringName]:
	var known := player.inventory.owned_runes()
	for node: Node in actors.get_children():
		if node is Drop and (node as Drop).loot.kind == Loot.Kind.RUNE:
			known.append((node as Drop).loot.rune.id)
	return known
