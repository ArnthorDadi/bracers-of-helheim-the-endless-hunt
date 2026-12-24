extends Control
## PROTOTYPE variant B. There is no title scene: the game is already running in the hall, with your own gear on him,
## and the name and the rows lie over it. Continue takes the words away and gives you the game, without a cut.
## It plays on a copy of the save, so nothing here touches the real one.

signal chose(what: String)

const COPY := "user://title_prototype_copy.json"
## Per row: how close the camera stands, and what it looks at (a station, or null for him).
const LOOKS := [[1.25, Station.Kind.MAPS], [1.25, null], [1.45, null], [1.25, Station.Kind.RUNES], [0.95, null]]
## Where on the screen the thing looked at should lie, from the middle. The left is for the words.
const LIES_AT := Vector2(340.0, 30.0)

var options: Array = []
var _main: Main
var _layer := CanvasLayer.new()
var _words := Control.new()
var _menu := MenuList.new()
var _picked := 0
var _started := false
var _zoom := 1.7
var _look := Vector2.ZERO
var _handed := 0.0
var _stroke_left := 0.0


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
	_layer.layer = 20
	add_child(_layer)
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_words)
	# Dark behind the words only, so the hall keeps its light.
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.set_color(0, Color(0.0, 0.01, 0.03, 0.96))
	fall.gradient.set_color(1, Color(0.0, 0.01, 0.03, 0.0))
	fall.gradient.add_point(0.6, Color(0.0, 0.01, 0.03, 0.82))
	fall.fill_to = Vector2(0.72, 0.0)
	var veil := TextureRect.new()
	veil.texture = fall
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.add_child(veil)
	shade.queue_free()
	var title := RuneTitle.new()
	title.position = Vector2(84, 74)
	_words.add_child(title)
	_menu.carved = true
	for i: int in options.size():
		var option: Dictionary = options[i]
		var row := _menu.add_item(option["name"], _choose.bind(i))
		row.focus_entered.connect(func() -> void: _picked = i)
		if i == 0:
			_menu.add_note(option["note"])
			if option.has("more"):
				_menu.add_note(option["more"])
			_menu.add_note("").custom_minimum_size.y = 6
	_words.add_child(_menu)
	_menu.position = Vector2(78, 372)
	_menu.focus_first()
	_look = _wanted_look()


func _exit_tree() -> void:
	get_tree().paused = false


## Where the camera should stand, from him, for the chosen row.
func _wanted_look() -> Vector2:
	var look: Array = LOOKS[_picked]
	var at := Vector2.ZERO
	if look[1] != null:
		for station: Station in _main.level.stations:
			if station.kind == look[1]:
				# Between him and it, so both stay in the picture.
				at = (station.position - _main.player.position) * 0.6
	return at - LIES_AT / (look[0] as float)


func _process(delta: float) -> void:
	var camera := _main.player.camera
	if _started:
		_handed += delta
		if _handed > 1.0:
			return
		_zoom = lerpf(_zoom, 1.0, 1.0 - exp(-5.0 * delta))
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * delta))
		camera.zoom = Vector2.ONE * _zoom
		camera.offset = _look
		if _handed > 0.95:
			camera.set_process(true)
		return
	_zoom = lerpf(_zoom, LOOKS[_picked][0], 1.0 - exp(-1.8 * delta))
	_look = _look.lerp(_wanted_look(), 1.0 - exp(-1.8 * delta))
	camera.zoom = Vector2.ONE * _zoom
	camera.offset = _look
	var body := _main.player.get_node("Body") as VikingBody
	var facing := Vector2(1, 0.3)
	if _picked == 2:
		_stroke_left -= delta
		if _stroke_left <= 0.0:
			body.swing(Rune.Shape.SLAM, Vector2.RIGHT)
			_stroke_left = 1.4
	elif _picked == options.size() - 1:
		facing = Vector2(-1, -1)
	body.animate(delta, Vector2.ZERO, facing)


func _choose(row: int) -> void:
	chose.emit(options[row]["name"])
	if row != 0 or _started:
		return
	# The same room, the same moment: the words leave and his hands are yours.
	_started = true
	_menu.release_focus()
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
