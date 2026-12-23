class_name BracerScreen
extends Control
## Build screen: socket runes, wear and salvage bracers, and reforge the worn one.

const ARM: Texture2D = preload("res://assets/ui/bracer_arm.png")
const ARM_REGION := Rect2(180, 320, 1130, 300)
const ARM_AT := Vector2(75, 95)
## Socket centres, measured from ARM_AT.
const SOCKET_CENTERS: Array[Vector2] = [Vector2(205, 142), Vector2(345, 144), Vector2(490, 148), Vector2(622, 150)]
const SOCKET_SIZE := 84.0
const KEYS: Array[String] = ["Left click", "Right click", "Q", "E"]

@export var player: Player

var _socket_tiles: Array[RuneTile] = []
var _satchel_tiles: Array[RuneTile] = []
var _stash_tiles: Array[BracerTile] = []
var _title := Label.new()
var _bonuses := Label.new()
var _thread_button := Button.new()
var _ember_button := Button.new()
var _summary := RichTextLabel.new()
var _links := Control.new()


func _ready() -> void:
	_build()
	player.inventory.changed.connect(_refresh)
	_refresh()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.93))


func move_rune(from: RuneTile, to: RuneTile) -> void:
	if from != to and from.rune != null:
		player.inventory.swap_runes(from.in_bracer, from.index, to.in_bracer, to.index)
		Sound.play(&"socket")


func quick_move(tile: RuneTile) -> void:
	var inventory := player.inventory
	var free := inventory.satchel.find(null) if tile.in_bracer else inventory.bracer.first_empty()
	if free >= 0:
		move_rune(tile, _satchel_tiles[free] if tile.in_bracer else _socket_tiles[free])


func _build() -> void:
	_add_label(_title, Vector2(75, 40), 30)

	_add_label(_bonuses, Vector2(800, 28), 16)

	var arm := TextureRect.new()
	var region := AtlasTexture.new()
	region.atlas = ARM
	region.region = ARM_REGION
	arm.texture = region
	arm.position = ARM_AT
	add_child(arm)

	for i: int in Bracer.MAX_SOCKETS:
		var tile := _add_tile(i, true, SOCKET_SIZE)
		tile.position = ARM_AT + SOCKET_CENTERS[i] - tile.size / 2.0
		_socket_tiles.append(tile)

	_links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_links.draw.connect(_draw_links)
	add_child(_links)

	var satchel_label := Label.new()
	satchel_label.text = "Runes: click or drag. Square = skill, round = support."
	_add_label(satchel_label, Vector2(75, 402), 16)
	for i: int in Inventory.SATCHEL_SLOTS:
		var tile := _add_tile(i, false, 72.0)
		tile.position = Vector2(75 + i * 82, 432)
		_satchel_tiles.append(tile)

	var stash_label := Label.new()
	stash_label.text = "Stash: left click wears, right click salvages."
	_add_label(stash_label, Vector2(790, 402), 16)
	for i: int in Inventory.STASH_SLOTS:
		var tile := BracerTile.new()
		tile.slot = i
		tile.size = Vector2(64, 52)
		tile.position = Vector2(790 + (i % 6) * 69, 432 + (i / 6) * 60)
		tile.equip_requested.connect(_then_sound(player.inventory.equip, &"equip"))
		tile.salvage_requested.connect(_then_sound(player.inventory.salvage, &"salvage"))
		add_child(tile)
		_stash_tiles.append(tile)
	_add_button(_thread_button, Vector2(790, 566), func() -> void:
		player.inventory.reforge_links()
		Sound.play(&"reroll"))
	_add_button(_ember_button, Vector2(790, 608), func() -> void:
		player.inventory.reforge_mods(player.level.depth)
		Sound.play(&"reroll"))

	_summary.bbcode_enabled = true
	_summary.position = Vector2(75, 525)
	_summary.size = Vector2(690, 156)
	_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_summary)

	var hint := Label.new()
	hint.text = "Tab: back to the fight"
	_add_label(hint, Vector2(75, 685), 16)


func _then_sound(action: Callable, id: StringName) -> Callable:
	return func(slot: int) -> void:
		action.call(slot)
		Sound.play(id)


func _add_button(button: Button, at: Vector2, action: Callable) -> void:
	button.position = at
	button.size = Vector2(408, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	add_child(button)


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
	var inventory := player.inventory
	var bracer := inventory.bracer
	_title.text = bracer.title
	_title.modulate = bracer.color()
	var bonuses: PackedStringArray = []
	for mod: StatMod in bracer.mods:
		bonuses.append(mod.describe())
	_bonuses.text = "\n".join(bonuses)
	for tile: RuneTile in _socket_tiles:
		tile.closed = tile.index >= bracer.socket_count
		tile.rune = bracer.sockets[tile.index]
	for tile: RuneTile in _satchel_tiles:
		tile.rune = inventory.satchel[tile.index]
	for tile: BracerTile in _stash_tiles:
		tile.bracer = inventory.stash[tile.slot]
	_thread_button.text = "Reroll links (Norn's Threads: %d)" % inventory.threads
	_thread_button.disabled = inventory.threads <= 0
	_ember_button.text = "Reroll bonuses (Dwarven Embers: %d)" % inventory.embers
	_ember_button.disabled = not inventory.can_reforge_mods()
	_links.queue_redraw()
	_summary.text = _describe(bracer.resolve())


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
	for link: Vector2i in player.inventory.bracer.links:
		var a := ARM_AT + SOCKET_CENTERS[link.x] + Vector2(SOCKET_SIZE / 2.0 - 6.0, 0)
		var b := ARM_AT + SOCKET_CENTERS[link.y] - Vector2(SOCKET_SIZE / 2.0 - 6.0, 0)
		var live := player.inventory.bracer.sockets[link.x] != null and player.inventory.bracer.sockets[link.y] != null
		_links.draw_line(a, b, Color(0.05, 0.04, 0.02), 18.0)
		_links.draw_line(a, b, Color(1.0, 0.78, 0.3) if live else Color(0.6, 0.45, 0.2), 10.0)
