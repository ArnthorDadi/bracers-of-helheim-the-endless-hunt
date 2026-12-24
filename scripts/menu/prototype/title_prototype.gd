extends Control
## PROTOTYPE, throwaway. Two different first screens, to pick from or steal bits of.
## Run: godot scenes/title_prototype.tscn            (add `-- variant B` to start on another)
## Tab and Shift+Tab switch, or the arrows in the bar. Nothing here starts the game or touches the save:
## the bar says what a choice would have done.

const VARIANTS := [
	["A", "The gate", "res://scripts/menu/prototype/variant_gate.gd", "← →  choose      Enter  select"],
	["B", "The title is the hall", "res://scripts/menu/prototype/variant_hall.gd", "↑ ↓  choose      Enter on Continue hands you the game"],
]

var _at := 0
var _stage: Control
var _bar_layer := CanvasLayer.new()
var _label := Label.new()
var _said := Label.new()


func _ready() -> void:
	Settings.load_once()
	Sound.apply_settings()
	Sound.play_music(&"title")
	var bar := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.92, 0.3)
	box.set_corner_radius_all(14)
	box.content_margin_left = 10
	box.content_margin_right = 10
	bar.add_theme_stylebox_override("panel", box)
	bar.z_index = 20
	var row := HBoxContainer.new()
	bar.add_child(row)
	for part: Control in [_arrow("◀", -1), _label, _arrow("▶", 1), _said]:
		row.add_child(part)
	for label: Label in [_label, _said]:
		label.add_theme_color_override("font_color", Color.BLACK)
		label.add_theme_font_size_override("font_size", 14)
	# On a layer of its own: the hall variant brings the game's camera, which would move it.
	_bar_layer.layer = 50
	add_child(_bar_layer)
	_bar_layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -6
	bar.offset_top = -6
	var args := OS.get_cmdline_user_args()
	var asked := args.find("variant")
	if asked >= 0 and asked + 1 < args.size():
		_at = maxi(0, "AB".find(args[asked + 1].to_upper()))
	_show()


func _arrow(text: String, way: int) -> Button:
	var button := Button.new()
	button.text = text
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_color_override("font_color", Color.BLACK)
	button.pressed.connect(func() -> void: _turn(way))
	return button


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_TAB:
		_turn(-1 if key.shift_pressed else 1)
		get_viewport().set_input_as_handled()


func _turn(way: int) -> void:
	_at = wrapi(_at + way, 0, VARIANTS.size())
	_show()


func _options() -> Array:
	var saved := SaveFile.peek("user://save.json")
	# With no save, a made up one: the Continue row is the hard one to design for.
	if saved.is_empty():
		saved = {"depth": 7, "gold": 1240, "bracer": "Howling Bracer of the Wolf", "runes": 3}
	var bracer: String = saved["bracer"]
	return [
		{"name": "Continue", "note": "Depth %d   ·   %s gold" % [saved["depth"], Title.grouped(saved["gold"])], "more": bracer, "depth": saved["depth"]},
		{"name": "New game", "note": "Start again at depth 1"},
		{"name": "Sparring", "note": "Fight one kind of enemy"},
		{"name": "Settings", "note": "Sound and screen"},
		{"name": "Quit", "note": "They will wait"},
	]


func _show() -> void:
	if _stage != null:
		_stage.queue_free()
	var variant: Array = VARIANTS[_at]
	_stage = (load(variant[2]) as GDScript).new()
	_stage.set(&"options", _options())
	_stage.connect(&"chose", func(what: String) -> void: _said.text = "   would open: %s" % what)
	add_child(_stage)
	move_child(_stage, 0)
	_label.text = "%s · %s      %s      Tab  next" % [variant[0], variant[1], variant[3]]
	_said.text = ""
