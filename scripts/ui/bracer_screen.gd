class_name BracerScreen
extends Control
## Build screen: click or drag runes between the satchel and the bracer.

const ARM: Texture2D = preload("res://assets/ui/bracer_arm.png")
const ARM_REGION := Rect2(180, 320, 1130, 300)
const ARM_AT := Vector2(75, 95)
## Socket centres, measured from ARM_AT.
const SOCKET_CENTERS: Array[Vector2] = [Vector2(205, 142), Vector2(345, 144), Vector2(490, 148), Vector2(622, 150)]
const SOCKET_SIZE := 84.0
const SATCHEL_SLOTS := 8
const KEYS: Array[String] = ["Left click", "Right click", "Q", "E"]

@export var player: Player

var _satchel: Array[Rune] = []
var _socket_tiles: Array[RuneTile] = []
var _satchel_tiles: Array[RuneTile] = []
var _title := Label.new()
var _summary := RichTextLabel.new()
var _links := Control.new()


func _ready() -> void:
	_satchel.resize(SATCHEL_SLOTS)
	var spare := RuneLibrary.all().filter(func(rune: Rune) -> bool: return not _is_socketed(rune))
	for i: int in spare.size():
		_satchel[i] = spare[i]
	_build()
	player.bracer.changed.connect(_refresh)
	_refresh()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.93))


## Moves or swaps runes between any two places.
func move_rune(from: RuneTile, to: RuneTile) -> void:
	if from == to or from.rune == null:
		return
	var bracer := player.bracer
	if from.in_bracer and to.in_bracer:
		bracer.swap(from.index, to.index)
	elif to.in_bracer:
		var moved := _satchel[from.index]
		_satchel[from.index] = bracer.sockets[to.index]
		bracer.set_socket(to.index, moved)
	elif from.in_bracer:
		var moved := bracer.sockets[from.index]
		var swapped_in := _satchel[to.index]
		_satchel[to.index] = moved
		bracer.set_socket(from.index, swapped_in)
	else:
		var moved := _satchel[from.index]
		_satchel[from.index] = _satchel[to.index]
		_satchel[to.index] = moved
		_refresh()


func quick_move(tile: RuneTile) -> void:
	if tile.rune == null:
		return
	var free := _satchel.find(null) if tile.in_bracer else player.bracer.first_empty()
	if free >= 0:
		move_rune(tile, _satchel_tiles[free] if tile.in_bracer else _socket_tiles[free])


func _is_socketed(rune: Rune) -> bool:
	return player.bracer.sockets.any(func(other: Rune) -> bool: return other != null and other.id == rune.id)


func _build() -> void:
	_add_label(_title, Vector2(75, 40), 30)

	var swap_button := Button.new()
	swap_button.text = "Try another bracer"
	swap_button.position = Vector2(1010, 40)
	swap_button.focus_mode = Control.FOCUS_NONE
	swap_button.pressed.connect(player.bracer.next_layout)
	add_child(swap_button)

	var arm := TextureRect.new()
	var region := AtlasTexture.new()
	region.atlas = ARM
	region.region = ARM_REGION
	arm.texture = region
	arm.position = ARM_AT
	add_child(arm)

	for i: int in Bracer.SOCKETS:
		var tile := _add_tile(i, true, SOCKET_SIZE)
		tile.position = ARM_AT + SOCKET_CENTERS[i] - tile.size / 2.0
		_socket_tiles.append(tile)

	_links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_links.draw.connect(_draw_links)
	add_child(_links)

	var satchel_label := Label.new()
	satchel_label.text = "Satchel: click or drag. Square frames are skills, round ones are supports."
	_add_label(satchel_label, Vector2(75, 402), 16)
	for i: int in SATCHEL_SLOTS:
		var tile := _add_tile(i, false, 72.0)
		tile.position = Vector2(75 + i * 82, 432)
		_satchel_tiles.append(tile)

	_summary.bbcode_enabled = true
	_summary.position = Vector2(75, 525)
	_summary.size = Vector2(1130, 150)
	_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_summary)

	var hint := Label.new()
	hint.text = "Tab: back to the fight"
	_add_label(hint, Vector2(75, 685), 16)


func _add_label(label: Label, at: Vector2, font_size: int) -> void:
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)


func _add_tile(index: int, in_bracer: bool, side: float) -> RuneTile:
	var tile := RuneTile.create(index, in_bracer, side)
	tile.clicked.connect(quick_move)
	tile.rune_dropped.connect(move_rune)
	add_child(tile)
	return tile


func _refresh() -> void:
	var bracer := player.bracer
	_title.text = bracer.title()
	for tile: RuneTile in _socket_tiles:
		tile.rune = bracer.sockets[tile.index]
	for tile: RuneTile in _satchel_tiles:
		tile.rune = _satchel[tile.index]
	_links.queue_redraw()
	_summary.text = _describe(bracer.resolve(player.gear_mods))


func _describe(specs: Array[SkillSpec]) -> String:
	if specs.is_empty():
		return "[color=#ff8866]No skill rune in the bracer. You can't attack.[/color]"
	var lines: PackedStringArray = []
	for i: int in specs.size():
		var spec := specs[i]
		var line := "[b]%s[/b]  [color=#%s]%s[/color]:  %d damage every %.2fs" % [
			KEYS[i], spec.rune.color.to_html(false), spec.rune.title, roundi(spec.hit_damage()), spec.cooldown]
		if spec.projectiles > 1:
			line += ", %d projectiles" % spec.projectiles
		if spec.chains > 0:
			line += ", %d jumps" % spec.chains
		if spec.rune.shape != Rune.Shape.PROJECTILE:
			line += ", radius %d" % roundi(spec.radius)
		for rune: Rune in spec.supports:
			line += "  [color=#88cc99]+ %s[/color]" % rune.title
		for rune: Rune in spec.ignored:
			line += "  [color=#cc7766]%s needs %s[/color]" % [rune.title, rune.needs_tag]
		lines.append(line)
	return "\n".join(lines)


func _draw_links() -> void:
	for link: Vector2i in player.bracer.links():
		var a := ARM_AT + SOCKET_CENTERS[link.x] + Vector2(SOCKET_SIZE / 2.0 - 6.0, 0)
		var b := ARM_AT + SOCKET_CENTERS[link.y] - Vector2(SOCKET_SIZE / 2.0 - 6.0, 0)
		var live := player.bracer.sockets[link.x] != null and player.bracer.sockets[link.y] != null
		_links.draw_line(a, b, Color(0.05, 0.04, 0.02), 18.0)
		_links.draw_line(a, b, Color(1.0, 0.78, 0.3) if live else Color(0.6, 0.45, 0.2), 10.0)
