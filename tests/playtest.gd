extends SceneTree
## Scripted checks. Parts are independent, so they can run at the same time.
## godot --headless --fixed-fps 60 --script tests/playtest.gd -- <part> [output folder]
## <part> is a build name below, or "screen". Without --headless it saves screenshots.

const BUILDS: Array[Dictionary] = [
	{"name": "start", "layout": 0, "runes": [&"mjolnir", &"", &"jotunn", &""]},
	{"name": "hammer_storm", "layout": 2, "runes": [&"mjolnir", &"splinter", &"leap", &"ember"]},
	{"name": "wide_slam", "layout": 2, "runes": [&"jotunn", &"reach", &"haste", &"ember"]},
	{"name": "frost_nova", "layout": 2, "runes": [&"nifl", &"reach", &"haste", &"ember"]},
	{"name": "unarmed_still", "layout": 0, "runes": [&"", &"", &"", &""], "still": true},
	{"name": "start_still", "layout": 0, "runes": [&"mjolnir", &"", &"jotunn", &""], "still": true},
]
const FIGHT_SECONDS := 40.0
const STEP := 1.0 / 60.0

var _part := "screen"
var _out := "user://"
var _main: Main
var _failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_part = args[0]
	if args.size() > 1:
		_out = args[1]
	seed(1)
	_run.call_deferred()


func _run() -> void:
	for build: Dictionary in BUILDS:
		if build["name"] == _part:
			await _fight(build)
	if _part == "screen":
		await _check_screen()
	quit(1 if _failed else 0)


func _open() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.player.use_mouse = false


func _close() -> void:
	paused = false
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"skill_1"]:
		Input.action_release(action)
	_main.queue_free()
	await process_frame


func _fight(build: Dictionary) -> void:
	await _open()
	var player := _main.player
	player.bracer.layout = build["layout"]
	for i: int in Bracer.SOCKETS:
		var id: StringName = build["runes"][i]
		player.bracer.set_socket(i, null if id == &"" else RuneLibrary.find(id))
	var melee := not player.skills.is_empty() and player.skills[0].rune.shape != Rune.Shape.PROJECTILE
	var time := 0.0
	var shot := 0
	while time < FIGHT_SECONDS and not player.is_dead():
		_steer(player, melee, build.get("still", false))
		await process_frame
		time += STEP
		if shot < 2 and time > 7.0 + shot * 12.0:
			await _screenshot("%s_%d" % [build["name"], shot])
			shot += 1
	print("%s: %.0fs, wave %d, %d kills, %d health" % [
		build["name"], time, _main.arena.wave, _main.arena.kills, int(player.health)])
	if player.is_dead():
		await _screenshot("%s_dead" % build["name"])
	await _close()


## Keeps away from the nearest draugr and circles, attacking all the time.
func _steer(player: Player, melee: bool, still: bool) -> void:
	var enemy := _main.arena.nearest_enemy(player.ground, 5000.0)
	var move := Vector2.ZERO
	if enemy != null:
		player.aim = enemy.ground
		var away := enemy.ground.direction_to(player.ground)
		var wanted := 85.0 if melee else 240.0
		var gap := enemy.ground.distance_to(player.ground)
		move = away * clampf((wanted - gap) / 40.0, -1.0, 1.0) + away.orthogonal() * 0.8
		move -= player.ground / Arena.RADIUS * 1.2
	if still:
		move = Vector2.ZERO
	_axis(&"move_left", &"move_right", move.x)
	_axis(&"move_up", &"move_down", move.y)
	Input.action_press(&"skill_1")


func _axis(negative: StringName, positive: StringName, value: float) -> void:
	Input.action_press(negative, clampf(-value, 0.0, 1.0))
	Input.action_press(positive, clampf(value, 0.0, 1.0))


func _check_screen() -> void:
	await _open()
	var screen := _main.bracer_screen
	_main.toggle_bracer()
	await _screenshot("bracer_start")
	var before := _main.player.ground
	Input.action_press(&"move_right")
	for i: int in 10:
		await process_frame
	Input.action_release(&"move_right")
	_expect("game is paused", _main.player.ground == before)
	# Real mouse events, so clicks and drags go through the tiles themselves.
	await _click(screen._satchel_tiles[1])
	_expect("click fills the first empty socket", _main.player.bracer.sockets[1] != null)
	await _drag(screen._satchel_tiles[2], screen._socket_tiles[3])
	_expect("drag fills a socket", _main.player.bracer.sockets[3] != null)
	await _drag(screen._socket_tiles[3], screen._socket_tiles[1])
	await _click(screen._socket_tiles[1])
	_expect("click empties a socket", _main.player.bracer.sockets[1] == null)
	var held := screen._satchel.filter(func(r: Rune) -> bool: return r != null).size()
	var socketed := _main.player.bracer.sockets.filter(func(r: Rune) -> bool: return r != null).size()
	_expect("no rune lost or copied", held + socketed == RuneLibrary.all().size())
	for i: int in 2:
		_main.player.bracer.next_layout()
	await _click(screen._satchel_tiles[3])
	await _screenshot("bracer_linked")
	_main.toggle_bracer()
	_main.player.take_damage(1000.0)
	await process_frame
	_expect("player dies", _main.player.is_dead())
	_main.restart()
	_expect("restart revives", not _main.player.is_dead() and _main.arena.wave == 0)
	await _close()


func _expect(label: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("%s: %s" % ["ok" if ok else "FAIL", label])


func _mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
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


func _click(tile: RuneTile) -> void:
	var at := tile.get_global_rect().get_center()
	await _mouse(at, true)
	await _mouse(at, false)


func _drag(from: RuneTile, to: RuneTile) -> void:
	var a := from.get_global_rect().get_center()
	var b := to.get_global_rect().get_center()
	await _mouse(a, true)
	await _move_mouse(a.lerp(b, 0.5), (b - a) * 0.5)
	await _move_mouse(b, (b - a) * 0.5)
	await _mouse(b, false)


func _screenshot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(label + ".png"))
