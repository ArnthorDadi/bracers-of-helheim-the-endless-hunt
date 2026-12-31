extends SceneTree
## Saves a picture of every room where the dead wait on one floor of each realm, to look at what the drawings in
## data/rooms make. Each picture is named for the realm and the drawing.
## godot --fixed-fps 60 --script tools/room_shots.gd -- [output folder] [seed] [round]
## It needs a window: a headless run draws nothing. Saves nothing of the game.

## How much of the world a picture shows: a room is wider than a screen.
const ZOOM := 0.56

var _out := "user://room_shots"
var _seed := 3
var _round := 1
var _main: Main


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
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
	Bare.deathless = true
	for stage: int in [1, 2, 3]:
		var depth := stage + (_round - 1) * Bare.ROUND
		_main.start_map(depth, _seed + stage, Bare.realm_of(depth))
		await _frames(30)
		await _rooms(Bare.realm_of(depth))
	print("saved to %s" % ProjectSettings.globalize_path(_out))
	quit()


func _rooms(realm: Biome.Kind) -> void:
	var level := _main.level
	var camera := _main.player.camera
	var plan := level.map.plan
	var shown := plan.of_kind(RoomPlan.Kind.FIGHT) + plan.of_kind(RoomPlan.Kind.SIDE) + plan.of_kind(RoomPlan.Kind.START)
	for room: RoomPlan.Room in shown:
		level._veil.open(room, DungeonMap.to_ground(Vector2(room.heart())), true)
	for room: RoomPlan.Room in shown:
		# Another room is the one that is shut, so the dead of this one sleep on while he stands among them.
		level.shut_room = plan.of_kind(RoomPlan.Kind.BOSS)[0]
		level._room_empty_for = -5.0
		_main.player.ground = DungeonMap.to_ground(Vector2(room.heart()) + Vector2(0.5, 0.5))
		await _frames(6)
		camera.set_process(false)
		camera.top_level = true
		camera.global_position = Iso.to_screen(DungeonMap.to_ground(Vector2(room.middle()) + Vector2(0.5, 0.5)))
		camera.zoom = Vector2.ONE * ZOOM
		_main.hud.visible = false
		await _frames(3)
		RenderingServer.force_draw()
		var label := "%s_%s" % [RoomTemplate.BIOMES.find_key(realm), room.template.name]
		root.get_texture().get_image().save_jpg(_out.path_join(label + ".jpg"), 0.9)
		print("shot ", label)
		camera.top_level = false
		camera.position = Vector2.ZERO
		camera.set_process(true)
		_main.hud.visible = true


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
