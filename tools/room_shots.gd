extends SceneTree
## Saves a picture of every room on one floor of each realm, to look at what the drawings in
## data/rooms make. Each picture is named for the realm and the drawing.
## godot --fixed-fps 60 --script tools/room_shots.gd -- [output folder] [seed] [round]
## With the name of a drawing in place of the seed it saves that one drawing in each way it can lie, as floors have it:
## godot --fixed-fps 60 --script tools/room_shots.gd -- [output folder] barrow_pillared_hall
## It needs a window: a headless run draws nothing. Saves nothing of the game.

## How much of the world a picture shows: a room is wider than a screen.
const ZOOM := 0.56
const ZOOM_LONG := 0.34
## Floors tried to find one drawing lying in every way: a long room is not on every floor.
const FLOORS_TRIED := 200

var _out := "user://room_shots"
var _seed := 3
var _round := 1
## The one drawing to take pictures of.
var _only := ""
var _main: Main


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1 and not args[1].is_valid_int():
		_only = args[1]
	elif args.size() > 1:
		_seed = int(args[1])
	if args.size() > 2:
		_round = int(args[2])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	Settings.path = ""
	_run.call_deferred()


func _run() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = ""
	_main.shows_intro = false
	root.add_child(_main)
	await process_frame
	_main.player.use_mouse = false
	_main.ceremonies = false
	# The dark around the rooms is drawn for one screen: a picture from further off would show where it ends.
	for deep: Node in _main.get_children().filter(func(node: Node) -> bool: return node is Deep):
		(deep as Deep).visible = false
	Build.set_deathless(true)
	if _only != "":
		await _one()
		print("saved to %s" % ProjectSettings.globalize_path(_out))
		quit()
		return
	for stage: int in [1, 2, 3]:
		var depth := stage + (_round - 1) * Bare.ROUND
		_main.start_map(depth, _seed + stage, Bare.realm_of(depth))
		await _frames(30)
		await _rooms(Bare.realm_of(depth))
	print("saved to %s" % ProjectSettings.globalize_path(_out))
	quit()


## One drawing, on floors of its first realm and round, until it has lain in every way it can.
func _one() -> void:
	var drawing := RoomTemplate.named(_only)
	if drawing == null or not drawing.problems().is_empty():
		print("no drawing that can be played is called %s: %s" % [_only, [] if drawing == null else drawing.problems()])
		return
	RoomPlan.only = drawing
	var stage: int = [1, 2, 3].filter(func(one: int) -> bool: return drawing.biomes.has(Bare.realm_of(one)))[0]
	var depth := stage + (maxi(drawing.rounds.x, 1) - 1) * Bare.ROUND
	var lain := {}
	for attempt: int in FLOORS_TRIED:
		RoomPlan.only_turn = range(RoomTemplate.TURNS).filter(func(turn: int) -> bool: return not lain.has(turn))[attempt % (RoomTemplate.TURNS - lain.size())]
		_main.start_map(depth, _seed + attempt, Bare.realm_of(depth))
		if not _main.level.map.plan.rooms.any(func(room: RoomPlan.Room) -> bool: return room.template == drawing and not lain.has(room.turn)):
			await process_frame
			continue
		await _frames(20)
		var rooms := _main.level.map.plan.rooms.filter(func(room: RoomPlan.Room) -> bool: return room.template == drawing and not lain.has(room.turn))
		for room: RoomPlan.Room in rooms:
			lain[room.turn] = true
		await _shoot(rooms, func(room: RoomPlan.Room) -> String: return "%s_turn%d" % [_only, room.turn])
		if lain.size() == RoomTemplate.TURNS:
			break
	RoomPlan.only = null
	RoomPlan.only_turn = -1
	if lain.size() < RoomTemplate.TURNS:
		print("lay in %d of %d ways on %d floors: not in %s" % [lain.size(), RoomTemplate.TURNS, FLOORS_TRIED, range(RoomTemplate.TURNS).filter(func(turn: int) -> bool: return not lain.has(turn))])


func _rooms(realm: Biome.Kind) -> void:
	var plan := _main.level.map.plan
	await _shoot(plan.of_kind(RoomPlan.Kind.FIGHT) + plan.of_kind(RoomPlan.Kind.SIDE) + plan.of_kind(RoomPlan.Kind.START) + plan.of_kind(RoomPlan.Kind.BOSS),
		func(room: RoomPlan.Room) -> String: return "%s_%s" % [RoomTemplate.BIOMES.find_key(realm), room.template.name])


func _shoot(shown: Array, label_of: Callable) -> void:
	var level := _main.level
	var camera := _main.player.camera
	var plan := level.map.plan
	for room: RoomPlan.Room in shown:
		level._veil.open(room, DungeonMap.to_ground(Vector2(room.heart())), true)
	for room: RoomPlan.Room in shown:
		# Another room is the one that is shut, so the dead of this one sleep on while he stands among them.
		level.shut_room = plan.of_kind(RoomPlan.Kind.BOSS)[0] if room.kind != RoomPlan.Kind.BOSS else plan.rooms[0]
		level._room_empty_for = -5.0
		_main.player.ground = DungeonMap.to_ground(Vector2(room.heart()) + Vector2(0.5, 0.5))
		await _frames(6)
		camera.set_process(false)
		camera.top_level = true
		camera.global_position = Iso.to_screen(DungeonMap.to_ground(Vector2(room.middle()) + Vector2(0.5, 0.5)))
		camera.zoom = Vector2.ONE * (ZOOM_LONG if room.is_long() else ZOOM)
		_main.hud.visible = false
		await _frames(3)
		RenderingServer.force_draw()
		var label: String = label_of.call(room)
		root.get_texture().get_image().save_jpg(_out.path_join(label + ".jpg"), 0.9)
		print("shot ", label)
		camera.top_level = false
		camera.position = Vector2.ZERO
		camera.set_process(true)
		_main.hud.visible = true


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
