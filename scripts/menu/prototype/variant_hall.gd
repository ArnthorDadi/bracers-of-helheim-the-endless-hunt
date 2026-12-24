extends Control
## PROTOTYPE variant B. There is no title scene: the game is already running in the hall, with your own gear on him,
## and the name and the rows lie over it. He walks to whatever the chosen row means, things watch from the dark
## outside, and Continue takes the words away and gives you the game where he stands, without a cut.
## It plays on a copy of the save, so nothing here touches the real one.

signal chose(what: String)

const COPY := "user://title_prototype_copy.json"
## Per row: the cell he walks to, the cell he then looks at, how close the camera stands, and how many eyes open.
const ROWS := [
	[Vector2(48.0, 45.4), Vector2(49, 44), 1.0, 0.7],
	[Vector2(45.0, 46.5), Vector2(45, 45), 1.0, 0.55],
	[Vector2(44.2, 48.3), Vector2(47, 48.3), 1.12, 0.35],
	[Vector2(46.6, 43.2), Vector2(46.5, 41.6), 1.0, 0.2],
	[Vector2(50.3, 49.3), Vector2(54, 53), 0.9, 1.0],
]
const HALL_MIDDLE := Vector2(46, 45.5)
## Where on the screen the middle of the hall lies, from the middle of the screen. The left is for the words.
const LIES_AT := Vector2(300.0, 36.0)
const WALK := 0.8
const EYES := 14
const EYE := Color(0.4, 1.0, 0.95)
const WOLF: Texture2D = preload("res://assets/sprites/wolf_frames.png")
const DRAUGR: Texture2D = preload("res://assets/sprites/draugr_frames.png")

var options: Array = []
var _main: Main
var _layer := CanvasLayer.new()
var _words := Control.new()
var _menu: MenuList
## The rows of the first page, by option.
var _row_buttons: Array[Button] = []
## True on the first page, where the rows move him about.
var _on_rows := false
var _picked := 0
var _started := false
var _age := 0.0
var _zoom := 1.4
var _handed := 0.0
var _stroke_left := 0.0
var _step_left := 0.0
var _threat := 0.0
var _eyes := Node2D.new()
## The hunt itself, out in the dark: wolves that pace and the dead that stand.
var _dark := Node2D.new()
var _prowlers: Array[Node2D] = []
## Where each eye shines this frame, and how brightly.
var _glints: Array[Vector3] = []
var _light := Color.WHITE
var _follow := 1.0
## Seconds the chosen row has stayed chosen. The eyes come closer the longer he waits.
var _waited := 0.0
var _growled := false
## What is left of the jolt when the game is handed over, 1 to 0.
var _jolt := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var has_save := FileAccess.file_exists("user://save.json")
	if has_save:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://save.json"), ProjectSettings.globalize_path(COPY))
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.save_path = COPY if has_save else ""
	add_child(_main)
	# The game is there, but not his yet.
	(_main.get_node("Interface") as CanvasLayer).visible = false
	_main.set_process_input(false)
	_main.player.set_process(false)
	_main.player.camera.set_process(false)
	_show_labels(false)
	_light = _main._darkness.color
	_main._darkness.color = Color(0.015, 0.02, 0.04)
	_dark.z_index = 40
	_main.level.add_child(_dark)
	for i: int in EYES:
		var prowler := Node2D.new()
		if i % 3 == 2:
			for part: int in 3:
				var sprite := Sprite2D.new()
				sprite.texture = DRAUGR
				sprite.hframes = 10
				sprite.vframes = 3
				sprite.frame_coords = Vector2i(0, part)
				sprite.position = Vector2(0, -16)
				prowler.add_child(sprite)
		else:
			var sprite := Sprite2D.new()
			sprite.texture = WOLF
			sprite.hframes = 7
			sprite.position = Vector2(0, -18)
			prowler.add_child(sprite)
		prowler.modulate.a = 0.0
		_dark.add_child(prowler)
		_prowlers.append(prowler)
	_eyes.material = Iso.glow()
	_eyes.z_index = 50
	_eyes.draw.connect(_draw_eyes)
	_main.level.add_child(_eyes)

	_layer.layer = 20
	add_child(_layer)
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_words)
	# Dark behind the words only, so the hall keeps its light.
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.set_color(0, Color(0.0, 0.01, 0.03, 0.96))
	fall.gradient.set_color(1, Color(0.0, 0.01, 0.03, 0.0))
	fall.gradient.add_point(0.55, Color(0.0, 0.01, 0.03, 0.8))
	fall.fill_to = Vector2(0.66, 0.0)
	var veil := TextureRect.new()
	veil.texture = fall
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.add_child(veil)
	# One thing at a time: the fire, then the name, then the rows.
	get_tree().create_timer(1.1).timeout.connect(_show_name)
	get_tree().create_timer(2.5).timeout.connect(_show_rows)


func _exit_tree() -> void:
	get_tree().paused = false


func _show_name() -> void:
	var title := RuneTitle.new()
	title.position = Vector2(84, 74)
	_words.add_child(title)


func _show_rows() -> void:
	if _started:
		return
	var menu := MenuList.new()
	menu.carved = true
	_row_buttons.clear()
	for i: int in options.size():
		var option: Dictionary = options[i]
		var row := menu.add_item(option["name"], _choose.bind(i))
		_row_buttons.append(row)
		row.focus_entered.connect(func() -> void:
			_picked = i
			_waited = 0.0)
		if i == 0:
			menu.add_child(_saved_game())
		elif i == options.size() - 1:
			menu.tint(row, Title.DANGER.darkened(0.25), Title.DANGER)
	_open(menu)
	_on_rows = true
	# Back from a page, on the row it was opened from.
	_row_buttons[_picked].grab_focus()


func _open(page: MenuList) -> void:
	if _menu != null:
		_menu.queue_free()
	_menu = page
	_on_rows = false
	_words.add_child(page)
	page.position = Vector2(78, minf(372.0, size.y - page.get_combined_minimum_size().y - 56.0))
	page.focus_first()


func _unhandled_input(event: InputEvent) -> void:
	if _started or _menu == null:
		return
	if event.is_action_pressed(&"ui_cancel") and not _on_rows:
		Sound.play(&"ui_press")
		_show_rows()
	elif _on_rows and event is InputEventMouseMotion:
		_point_at(false)
	elif _on_rows and event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_point_at(true)


## The mouse on a thing in the hall chooses its row, and a click there presses it.
func _point_at(press: bool) -> void:
	var mouse := _main.level.get_local_mouse_position()
	var things := {0: Level.STATIONS[Station.Kind.MAPS], 1: Level.HEARTH, 3: Level.STATIONS[Station.Kind.RUNES]}
	for row: int in things:
		if mouse.distance_to(Iso.to_screen(DungeonMap.to_ground(things[row])) + Vector2(0, -24)) < 58.0:
			_row_buttons[row].grab_focus()
			if press:
				_row_buttons[row].pressed.emit()
			return


## What Continue goes back to: the bracer on his arm, drawn as the game draws it, and how deep he has come.
func _saved_game() -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(360, 62)
	var bracer := _main.player.inventory.bracer
	card.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		ItemArt.draw_bracer(card, Rect2(30, 4, 50, 50), bracer)
		RuneTitle.carve(card, "DEPTH %s" % _roman(options[0]["depth"]), Vector2(96, 6), 19.0, 3.0, RuneTitle.AMBER)
		card.draw_string(font, Vector2(96, 50), "%s      %s" % [bracer.title, (options[0]["note"] as String).get_slice("·", 1).strip_edges()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, bracer.color().lerp(MenuList.NOTE, 0.3)))
	return card


## The cut letters have no figures, and these suit them better anyway.
static func _roman(number: int) -> String:
	var out := ""
	for step: Array in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while number >= (step[0] as int):
			out += step[1]
			number -= step[0]
	return out


func _show_labels(shown: bool) -> void:
	for station: Station in _main.level.stations:
		(station.get_child(station.get_child_count() - 1) as Node2D).visible = shown


func _process(delta: float) -> void:
	_age += delta
	var player := _main.player
	var camera := player.camera
	var middle := Iso.to_screen(DungeonMap.to_ground(HALL_MIDDLE))
	_main._darkness.color = _main._darkness.color.lerp(_light, 1.0 - exp(-1.1 * delta))
	if _started:
		_handed += delta
		_threat = move_toward(_threat, 0.0, delta * 0.75)
		_prowl(delta)
		_eyes.queue_redraw()
		if _handed > 1.2:
			if is_processing() and _threat <= 0.0:
				_eyes.queue_free()
				_dark.queue_free()
				set_process(false)
			return
		# From the picture of the hall to the camera that follows him.
		_follow = move_toward(_follow, 0.0, delta / 0.9)
		_zoom = lerpf(_zoom, 1.0, 1.0 - exp(-5.0 * delta))
		camera.zoom = Vector2.ONE * _zoom
		_jolt *= exp(-7.0 * delta)
		camera.offset = (_framed(middle, player.position) - camera.global_position) * smoothstep(0.0, 1.0, _follow) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * _jolt * Settings.screen_effects
		if _follow <= 0.0:
			camera.set_process(true)
		return
	var row: Array = ROWS[_picked]
	_zoom = lerpf(_zoom, row[2], 1.0 - exp(-1.4 * delta))
	camera.zoom = Vector2.ONE * _zoom
	# Never quite still.
	camera.offset = _framed(middle, player.position) - camera.global_position + Vector2(sin(_age * 0.31) * 7.0, sin(_age * 0.23) * 4.0)
	_waited += delta
	if _threat > 0.45 and not _growled:
		_growled = true
		Sound.play(&"wolf_growl", 6.0, 0.8)
	_threat = move_toward(_threat, (row[3] as float) if _age > 2.5 else 0.0, delta * 0.5)
	_prowl(delta)
	_eyes.queue_redraw()
	_walk(delta, DungeonMap.to_ground(row[0]), DungeonMap.to_ground(row[1]))


## The point the camera looks at: mostly the hall, a little him.
func _framed(middle: Vector2, him: Vector2) -> Vector2:
	return middle + (him - middle) * 0.22 - LIES_AT / _zoom


## He goes to `to` on his own feet, round the fire, and then looks at `at`.
func _walk(delta: float, to: Vector2, at: Vector2) -> void:
	var player := _main.player
	var body := player.get_node("Body") as VikingBody
	var cell := DungeonMap.to_ground(Vector2(1, 0)).distance_to(DungeonMap.to_ground(Vector2.ZERO))
	var left := to - player.ground
	if left.length() < 4.0 or _age < 2.5:
		var looks := Iso.to_screen(at - player.ground)
		if _picked == 2 and _age > 2.5:
			_stroke_left -= delta
			if _stroke_left <= 0.0:
				body.swing(Rune.Shape.SLAM if _stroke_left > -9.0 else Rune.Shape.PROJECTILE, looks)
				Sound.play(&"swipe", 8.0)
				_stroke_left = 1.3
		body.animate(delta, Vector2.ZERO, looks if _age > 2.5 else Vector2(-1, 0.4))
		return
	var way := left.normalized()
	var fire := DungeonMap.to_ground(Level.HEARTH) - player.ground
	if fire.length() < cell * 1.7 and way.dot(fire.normalized()) > 0.0:
		# Slides round the hearth on the side he is already leaning to.
		var side := fire.normalized().orthogonal()
		way = (side * (1.0 if side.dot(way) >= 0.0 else -1.0) + way * 0.35).normalized()
	player.ground += way * minf(left.length(), Player.SPEED * WALK * delta)
	# Never into the fire, whatever the way round did.
	var hearth := DungeonMap.to_ground(Level.HEARTH)
	if player.ground.distance_to(hearth) < cell * 1.25:
		player.ground = hearth + (player.ground - hearth).normalized() * cell * 1.25
	player.position = Iso.to_screen(player.ground)
	body.animate(delta, way * WALK, Iso.to_screen(way))
	_step_left -= delta
	if _step_left <= 0.0:
		Sound.play(&"step", 10.0, randf_range(0.9, 1.1))
		_step_left = 0.3


## Moves the hunt in the dark. More of it shows the nearer the chosen row is to the hunt, it comes closer
## the longer he waits, and it runs when the game begins.
func _prowl(delta: float) -> void:
	_glints.clear()
	for i: int in EYES:
		var prowler := _prowlers[i]
		var seen := clampf(_threat * EYES - i, 0.0, 1.0)
		prowler.modulate = Color(0.75, 0.9, 1.0, seen)
		if seen <= 0.0:
			continue
		var wolf := i % 3 != 2
		# Outside the two near walls of the hall, where there is dark to stand in.
		var along_wall := 0.08 + fposmod(i * 0.618, 0.84)
		var out := 1.7 + fposmod(i * 1.93, 2.6) - minf(_waited * 0.09, 1.0) * _threat + _handed * 7.0
		var swing := sin(_age * 0.28 + i * 2.1)
		var pace := swing * (1.4 if wolf else 0.0)
		var moves := wolf and absf(cos(_age * 0.28 + i * 2.1)) > 0.3
		var cell: Vector2
		var wall_way: Vector2
		if i % 2 == 0:
			cell = Vector2(40.0 + 12.0 * along_wall + pace, 51.0 + out)
			wall_way = Vector2(1, 0)
		else:
			cell = Vector2(52.0 + out, 40.0 + 11.0 * along_wall + pace)
			wall_way = Vector2(0, 1)
		var at := Iso.to_screen(DungeonMap.to_ground(cell))
		var middle := Iso.to_screen(DungeonMap.to_ground(HALL_MIDDLE))
		var going := Iso.to_screen(DungeonMap.to_ground(wall_way) - DungeonMap.to_ground(Vector2.ZERO)).x * cos(_age * 0.28 + i * 2.1)
		var faces := signf(going) if moves and not _started else signf(middle.x - at.x)
		if _started:
			faces = -signf(middle.x - at.x)
		var size := 2.4 if wolf else 2.25
		prowler.position = at
		prowler.scale = Vector2(size * faces, size)
		if wolf:
			var sprite := prowler.get_child(0) as Sprite2D
			if _started:
				sprite.frame = 1 + int(_age * 12.0 + i) % 4
			else:
				sprite.frame = [0, 2, 0, 4][int(_age * 3.2 + i) % 4] if moves else 0
			_glints.append(Vector3(at.x + 19.0 * size * faces, at.y - 23.0 * size, seen))
		else:
			# The dead only sway.
			prowler.rotation = sin(_age * 0.9 + i) * 0.04
			for side: float in [-1.0, 1.0]:
				_glints.append(Vector3(at.x + side * 1.6 * size, at.y - 22.5 * size, seen))


func _draw_eyes() -> void:
	for glint: Vector3 in _glints:
		var at := Vector2(glint.x, glint.y)
		var flicker := 0.8 + 0.2 * sin(_age * 3.0 + glint.x)
		for ring: int in 4:
			_eyes.draw_circle(at, 13.0 - ring * 3.0, Color(EYE, 0.03 * glint.z * flicker))
		_eyes.draw_rect(Rect2(at - Vector2(2, 1.5), Vector2(4, 3)), Color(EYE.lerp(Color.WHITE, 0.6), glint.z * flicker))


func _choose(row: int) -> void:
	chose.emit(options[row]["name"])
	if _started:
		return
	match row:
		1:
			var ask := MenuList.new()
			ask.carved = true
			ask.add_heading("Start over?", 26)
			ask.add_note("Depth %s and all your loot and runes would be lost" % _roman(options[0]["depth"]), Color(0.9, 0.92, 0.95))
			ask.add_note("").custom_minimum_size.y = 6
			ask.add_item("Keep my save", _show_rows)
			ask.tint(ask.add_item("Burn it and start over", _show_rows), Title.DANGER.darkened(0.15), Title.DANGER)
			_open(ask)
		2:
			var spar := SparMenu.new()
			spar.carved = true
			spar.closed.connect(_show_rows)
			spar.chosen.connect(func(kind: String) -> void:
				chose.emit("Sparring against %s" % kind)
				_show_rows())
			_open(spar)
		3:
			var settings := SettingsMenu.new()
			settings.carved = true
			settings.closed.connect(_show_rows)
			_open(settings)
	if row != 0:
		return
	# The same room, the same moment: the words leave and his hands are yours.
	_started = true
	_jolt = 1.0
	Sound.play(&"power_up")
	Sound.play(&"howl", 9.0, 0.7)
	_menu.release_focus()
	_on_rows = false
	_show_labels(true)
	var interface := _main.get_node("Interface") as CanvasLayer
	interface.visible = true
	var tween := create_tween().set_parallel()
	tween.tween_property(_words, "modulate:a", 0.0, 0.5)
	for part: Node in interface.get_children():
		if part is Control and (part as Control).visible:
			(part as Control).modulate.a = 0.0
			tween.tween_property(part, "modulate:a", 1.0, 0.7).set_delay(0.25)
	tween.chain().tween_callback(func() -> void:
		_words.visible = false
		_main.set_process_input(true)
		_main.player.set_process(true))
