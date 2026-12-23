class_name BracerScreen
extends Control
## Build screen: socket runes, wear and salvage bracers, and reforge the worn one.

const ARM: Texture2D = preload("res://assets/ui/bracer_arm.png")
const ARM_SHINE: Shader = preload("res://shaders/arm_shine.gdshader")
const ARM_REGION := Rect2(180, 320, 1130, 300)
const ARM_AT := Vector2(75, 95)
## Socket centres, measured from ARM_AT.
const SOCKET_CENTERS: Array[Vector2] = [Vector2(205, 142), Vector2(345, 144), Vector2(490, 148), Vector2(622, 150)]
## Where the sockets and the satchel end, and where the stash begins.
const RUNES_LEFT := 75.0
const RUNES_RIGHT := 750.0
const STASH_LEFT := 790.0
const SOCKET_SIZE := 84.0

@export var player: Player

var _socket_tiles: Array[RuneTile] = []
var _satchel_tiles: Array[RuneTile] = []
var _stash_tiles: Array[BracerTile] = []
var _title := Label.new()
var _bonuses := Label.new()
var _thread_button := Button.new()
var _ember_button := Button.new()
var _link_views: Array[LinkView] = []
var _captions := Control.new()
var _card := HoverCard.new()
## What the mouse is on.
var _hovered: Control
var _power := PowerView.new()
var _effects := ForgeEffects.new()
var _shine := ShaderMaterial.new()
var _shining: Tween
## What the screen showed last, to tell what changed.
var _shown_bracer: Bracer
var _shown_links: Array[Vector2i] = []


func _ready() -> void:
	_build()
	player.inventory.changed.connect(_refresh)
	visibility_changed.connect(_stop_effects)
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
	# Kept back, so the runes on it stand out.
	arm.modulate = Color(0.5, 0.5, 0.55)
	_shine.shader = ARM_SHINE
	_shine.set_shader_parameter(&"size", ARM_REGION.size)
	# A tween can only move a value that has been set.
	_shine.set_shader_parameter(&"place", -1.0)
	arm.material = _shine
	add_child(arm)

	for i: int in Bracer.MAX_SOCKETS:
		var tile := _add_tile(i, true, SOCKET_SIZE)
		tile.position = ARM_AT + SOCKET_CENTERS[i] - tile.size / 2.0
		_socket_tiles.append(tile)

	for i: int in Bracer.MAX_SOCKETS - 1:
		var link := Vector2i(i, i + 1)
		var from := _link_start(link)
		var view := LinkView.create(link, Rect2(from - Vector2(0, 24), Vector2(_link_end(link).x - from.x, 48)))
		add_child(view)
		_watch(view)
		_link_views.append(view)

	_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_captions.draw.connect(_draw_captions)
	add_child(_captions)

	var satchel_label := Label.new()
	satchel_label.text = "Your runes: click or drag into a socket"
	_add_label(satchel_label, Vector2(75, 402), 16)
	for i: int in Inventory.SATCHEL_SLOTS:
		var tile := _add_tile(i, false, 72.0)
		tile.position = Vector2(120 + (i % 4) * 168, 434 + (i / 4) * 122)
		_satchel_tiles.append(tile)

	var stash_label := Label.new()
	stash_label.text = "Your bracers, and attack power if worn"
	_add_label(stash_label, Vector2(790, 402), 16)
	for i: int in Inventory.STASH_SLOTS:
		var tile := BracerTile.new()
		tile.slot = i
		tile.size = Vector2(64, 52)
		tile.position = Vector2(790 + (i % 6) * 69, 432 + (i / 6) * 60)
		tile.equip_requested.connect(_wear)
		tile.salvage_requested.connect(_salvage)
		add_child(tile)
		_watch(tile)
		_stash_tiles.append(tile)
	_add_button(_thread_button, Vector2(790, 566), func() -> void:
		player.inventory.reforge_links()
		_light_links(player.inventory.bracer.links)
		Sound.play(&"reroll"))
	_add_button(_ember_button, Vector2(790, 608), func() -> void:
		player.inventory.reforge_mods(player.level.depth)
		_glow(_bonuses)
		Sound.play(&"reroll"))

	var hint := Label.new()
	hint.text = "Tab: back to the fight"
	_add_label(hint, Vector2(75, 685), 16)

	_power.position = Vector2(560, 26)
	_power.size = Vector2(200, 80)
	add_child(_power)
	# Last, so they are drawn over everything else.
	add_child(_effects)
	add_child(_card)


func _wear(slot: int) -> void:
	player.inventory.equip(slot)
	Sound.play(&"equip")


func _salvage(slot: int) -> void:
	var tile := _stash_tiles[slot]
	_effects.flash(tile.position + tile.size / 2.0, tile.size.x, tile.bracer.color())
	player.inventory.salvage(slot)
	Sound.play(&"salvage")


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
	_watch(tile)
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
		_put(tile, null if tile.closed else bracer.sockets[tile.index])
		tile.idle = tile.rune != null and not tile.rune.is_skill() and BuildText.problem(tile.index, bracer) != ""
	for tile: RuneTile in _satchel_tiles:
		_put(tile, inventory.satchel[tile.index])
	var power := bracer.power()
	for tile: BracerTile in _stash_tiles:
		tile.bracer = inventory.stash[tile.slot]
		if tile.bracer != null:
			tile.change = 0 if power <= 0.0 else roundi(100.0 * (inventory.preview(tile.slot).power() / power - 1.0))
	_thread_button.text = "Reroll links (Norn's Threads: %d)" % inventory.threads
	_thread_button.disabled = inventory.threads <= 0
	_ember_button.text = "Reroll bonuses (Dwarven Embers: %d)" % inventory.embers
	_ember_button.disabled = not inventory.can_reforge_mods()
	for view: LinkView in _link_views:
		view.visible = bracer.links.has(view.link)
		view.bracer = bracer
	_captions.queue_redraw()
	_power.show_power(roundi(power))
	_update_card()
	_show_new_bracer(bracer)
	_show_new_links(bracer)


## A rune that is new in this place drops in.
func _put(tile: RuneTile, rune: Rune) -> void:
	var is_new := rune != null and rune != tile.rune
	tile.rune = rune
	if not is_new or not is_visible_in_tree():
		return
	tile.settle()
	if tile.in_bracer:
		_effects.flash(tile.position + tile.size / 2.0, tile.size.x, rune.color)


func _show_new_bracer(bracer: Bracer) -> void:
	if bracer == _shown_bracer:
		return
	_shown_bracer = bracer
	if not is_visible_in_tree():
		return
	_glow(_title)
	_glow(_bonuses)
	if _shining != null:
		_shining.kill()
	_shine.set_shader_parameter(&"shine", bracer.color())
	_shining = create_tween()
	_shining.tween_property(_shine, "shader_parameter/place", 1.2, 0.55).from(-0.2)


## Light runs along links that just began to help.
func _show_new_links(bracer: Bracer) -> void:
	var live: Array[Vector2i] = []
	for view: LinkView in _link_views:
		if view.visible and view.is_live():
			live.append(view.link)
	if is_visible_in_tree():
		_light_links(live.filter(func(link: Vector2i) -> bool: return not _shown_links.has(link)))
	_shown_links = live


func _light_links(links: Array[Vector2i]) -> void:
	for link: Vector2i in links:
		_effects.flow(_link_start(link), _link_end(link), 0.1)


func _glow(label: Label) -> void:
	if label.text != "":
		_effects.glow(Rect2(label.position, label.get_minimum_size()).grow(6.0))


## When the screen opens or closes, nothing old plays on.
func _stop_effects() -> void:
	_effects.clear()
	_hovered = null
	_card.visible = false
	_power.settle()
	if _shining != null:
		_shining.kill()
	_shine.set_shader_parameter(&"place", -1.0)
	for tile: RuneTile in _socket_tiles + _satchel_tiles:
		tile.rest()


## What is under each socket and each rune in the satchel, readable without hovering.
func _draw_captions() -> void:
	var bracer := player.inventory.bracer
	if bracer.resolve().is_empty():
		TitleCard.draw_text(_captions, "No skill rune in the bracer. You can't attack.", Vector2(75, 98), 17, BracerTile.WORSE, 4)
	for tile: RuneTile in _socket_tiles:
		if tile.rune == null:
			continue
		var first := tile.rune.short
		var second := ""
		var color := Color(0.62, 0.69, 0.77)
		if tile.rune.is_skill():
			var spec := bracer.spec_at(tile.index)
			first = "%d damage" % roundi(spec.hit_damage()) + ("  x%d" % spec.projectiles if spec.projectiles > 1 else "")
			second = BuildText.KEYS[bracer.skill_number(tile.index)]
		elif tile.idle:
			second = BuildText.problem(tile.index, bracer)
			color = BracerTile.WORSE
		else:
			second = "Helps"
		var plate := Rect2(tile.position.x + tile.size.x / 2.0 - 66, tile.position.y + tile.size.y + 6, 132, 42)
		_captions.draw_rect(plate, Color(0.03, 0.04, 0.07, 0.92))
		_caption(first, plate.get_center().x, plate.position.y + 18, 16, tile.rune.color)
		_caption(second, plate.get_center().x, plate.position.y + 36, 14, color)
	for tile: RuneTile in _satchel_tiles:
		if tile.rune != null:
			var x := tile.position.x + tile.size.x / 2.0
			_caption(tile.rune.title, x, tile.position.y + tile.size.y + 17, 14, Color.WHITE)
			_caption(tile.rune.short, x, tile.position.y + tile.size.y + 35, 14, tile.rune.color)


func _caption(text: String, x: float, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(_captions, text, Vector2(x - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, 3)


## Opens the card for whatever the mouse is on, or closes it.
func _update_card() -> void:
	var bracer := player.inventory.bracer
	if get_viewport().gui_is_dragging():
		return
	if _hovered is RuneTile and (_hovered as RuneTile).rune != null:
		var tile := _hovered as RuneTile
		_card.show_card(_clear_of(tile, RUNES_LEFT, RUNES_RIGHT), tile.rune.title, tile.rune.color,
			BuildText.rune(tile.rune, tile.index if tile.in_bracer else -1, bracer), RuneArt.texture(tile.rune))
	elif _hovered is BracerTile and (_hovered as BracerTile).bracer != null:
		var tile := _hovered as BracerTile
		_card.show_card(_clear_of(tile, STASH_LEFT, size.x), tile.bracer.title, tile.bracer.color(), BuildText.bracer(player.inventory.preview(tile.slot), bracer, _lost_runes(tile.bracer)))
	elif _hovered is LinkView and _hovered.visible:
		_card.show_card(_clear_of(_hovered, RUNES_LEFT, RUNES_RIGHT), "Link", Color(0.75, 0.8, 0.88), BuildText.link((_hovered as LinkView).link, bracer))
	else:
		_card.visible = false


## The whole width of an area at the height of one thing in it. The card stays beside
## that, so it never covers what the player wants to compare.
static func _clear_of(control: Control, left: float, right: float) -> Rect2:
	return Rect2(left, control.position.y, right - left, control.size.y)


## How many runes have no socket in another bracer.
func _lost_runes(other: Bracer) -> int:
	return player.inventory.bracer.sockets.slice(other.socket_count).filter(func(rune: Rune) -> bool: return rune != null).size()


func _watch(control: Control) -> void:
	control.mouse_entered.connect(func() -> void:
		_hovered = control
		_update_card())
	control.mouse_exited.connect(func() -> void:
		if _hovered == control:
			_hovered = null
			_update_card())


## The card would be in the way of a dragged rune.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_hovered = null
		_card.visible = false


static func _link_start(link: Vector2i) -> Vector2:
	return ARM_AT + SOCKET_CENTERS[link.x] + Vector2(SOCKET_SIZE / 2.0, 0)


static func _link_end(link: Vector2i) -> Vector2:
	return ARM_AT + SOCKET_CENTERS[link.y] - Vector2(SOCKET_SIZE / 2.0, 0)
