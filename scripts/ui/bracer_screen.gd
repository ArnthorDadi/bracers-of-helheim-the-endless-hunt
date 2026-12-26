class_name BracerScreen
extends Control
## Build screen: the worn bracer and its runes on the left, orbs and artifacts on the right.
## Orbs work like in other loot games: right click picks one up, left click uses it.

const ARM: Texture2D = preload("res://assets/ui/bracer_arm.png")
const ARM_SHINE: Shader = preload("res://shaders/arm_shine.gdshader")
## How large one pixel of the arm is drawn.
const ARM_PIXEL := 5.0
## Comes up from the bottom of the screen and ends under the tabs.
const ARM_AT := Vector2(24, 120)
## The first socket and the slot for the bracer, in pixels of the arm.
const SOCKET_AT := Vector2(17, 24)
const SOCKET_STEP := 16.0
const WORN_AT := Vector2(17, 106)
const SOCKET_SIZE := Vector2(60, 60)
const CAPTION_X := 244.0
const BAG_AT := Vector2(640, 230)
const BAG_STEP := Vector2(98, 112)

@export var player: Player

var _socket_tiles: Array[ItemTile] = []
var _worn_tile: ItemTile
var _bag_tiles: Array[ItemTile] = []
var _title := Label.new()
## He has chosen his door and makes ready for this stage: orbs work here, and Continue opens the door. 0 when not.
signal ready_done
var ready_stage := 0
var _hint := Label.new()
var _ready_line := Label.new()
var _ready_sub := Label.new()
var _ready_names := Label.new()
var _ready_values := Label.new()
var _continue := CarvedButton.new("Continue")
var _bonuses := Label.new()
var _note := Label.new()
var _noting: Tween
var _link_views: Array[LinkView] = []
var _captions := Control.new()
var _card := HoverCard.new()
## What the mouse is on.
var _hovered: Control
## The orb on the mouse, or null.
var _held: Orb
## It has been used with Shift down, so letting go of Shift puts it back.
var _held_by_shift := false
## The socket whose rune he has taken up, by a click or the mark, to set down in another.
var _lifted: ItemTile
var _cursor := Control.new()
var _power := PowerView.new()
var _effects := ForgeEffects.new()
var _shine := ShaderMaterial.new()
var _shining: Tween
## What the screen showed last, to tell what changed.
var _shown_bracer: Bracer
var _shown_links: Array[Vector2i] = []
var _gold := Label.new()
var _bag_label := Label.new()
## While something is dragged every slot shows, so it can be put down.
## What stands in a counter of an orb he has none of.
var _no_orbs: Array[Orb] = []


func _ready() -> void:
	ScreenFrame.centre(self)
	_build()
	player.inventory.changed.connect(_refresh)
	player.inventory.gold_changed.connect(_show_gold)
	visibility_changed.connect(_stop_effects)
	_refresh()


func _draw() -> void:
	draw_rect(ScreenFrame.ground_of(self), Palette.dim())


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"use"):
		get_viewport().set_input_as_handled()
		return
	if is_visible_in_tree() and _keys(event):
		get_viewport().set_input_as_handled()
		return
	if _held == null:
		return
	if event is InputEventMouseMotion:
		_cursor.position = get_local_mouse_position()
	elif event is InputEventKey and (event as InputEventKey).keycode == KEY_SHIFT and not event.is_pressed() and _held_by_shift:
		put_back()


## A click beside every item.
func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		put_back()


## Lets go of the orb on the mouse. False when there is none.
func put_back() -> bool:
	if _lifted != null:
		_lift(null)
		return true
	if _held == null:
		return false
	_hold(null)
	return true


## What the keys alone do here beyond walking the mark, which the engine does. True when the key was his.
func _keys(event: InputEvent) -> bool:
	# Another screen over this one has the keys.
	if ScreenFrame.any_open():
		return false
	var marked := get_viewport().gui_get_focus_owner()
	if marked == null:
		# No mark yet: the first arrow puts it on the first socket. The mouse needs none.
		for way: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
			if event.is_action_pressed(way):
				_socket_tiles[0].grab_focus()
				return true
		return false
	var key := event as InputEventKey
	var tile := marked as ItemTile
	# Shift + Delete on a support is Shift + right click on it: never by one key alone, for it cannot be undone.
	if key != null and key.pressed and not key.echo and key.shift_pressed and key.keycode in [KEY_DELETE, KEY_BACKSPACE] and tile != null and is_ancestor_of(tile):
		_click(tile, MOUSE_BUTTON_RIGHT, true)
		return true
	return false


## Takes up the rune in `tile`, or sets down the one taken up when `tile` is null.
func _lift(tile: ItemTile) -> void:
	if _lifted != null:
		_lifted.lifted = false
	_lifted = tile
	if tile != null:
		tile.lifted = true
		Sound.play(&"socket")


func _build() -> void:
	var arm := TextureRect.new()
	arm.texture = ARM
	arm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arm.position = ARM_AT
	arm.size = ARM.get_size() * ARM_PIXEL
	arm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.shader = ARM_SHINE
	_shine.set_shader_parameter(&"size", arm.size)
	# A tween can only move a value that has been set.
	_shine.set_shader_parameter(&"place", -1.0)
	arm.material = _shine
	add_child(arm)

	for i: int in Bracer.MAX_SOCKETS:
		_socket_tiles.append(_add_tile(ItemTile.Place.SOCKET, i, ARM_AT + (SOCKET_AT + Vector2(0, SOCKET_STEP * i)) * ARM_PIXEL, SOCKET_SIZE))
	_worn_tile = _add_tile(ItemTile.Place.WORN, 0, ARM_AT + WORN_AT * ARM_PIXEL, SOCKET_SIZE)
	# One counter for each kind of orb, always in the same place.
	for kind: int in Orb.Kind.size():
		_no_orbs.append(Orb.create(kind as Orb.Kind, 0))
		_bag_tiles.append(_add_tile(ItemTile.Place.BAG, kind, BAG_AT + Vector2(BAG_STEP.x * maxi(0, kind - 1), 0), ItemTile.BAG_SIZE))
		# There is no orb for links or for sockets any more: their counters are kept for the order, and never shown.
		_bag_tiles[-1].visible = Orb.USED.has(kind as Orb.Kind)

	for i: int in Bracer.MAX_SOCKETS - 1:
		var link := Vector2i(i, i + 1)
		var from := _link_start(link)
		var view := LinkView.create(link, Rect2(from - Vector2(SOCKET_SIZE.x / 2.0, 0), Vector2(SOCKET_SIZE.x, _link_end(link).y - from.y)))
		# Clicks go on to the screen, which puts back an orb.
		view.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(view)
		_watch(view)
		_link_views.append(view)

	_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_captions.draw.connect(_draw_captions)
	add_child(_captions)

	_add_label(_title, Vector2(BAG_AT.x, 54), TypeScale.HEADING)
	_add_label(_bonuses, Vector2(BAG_AT.x, 96), TypeScale.BODY)
	_bag_label.text = "Orbs"
	_add_label(_bag_label, Vector2(BAG_AT.x, 198), TypeScale.LIST)
	_add_label(_note, Vector2(BAG_AT.x + 60, 200), TypeScale.BODY)
	# The keys, bottom right, where every screen has them.
	_hint.text = KEYS_HINT
	_hint.add_theme_color_override("font_color", Palette.QUIET)
	_add_label(_hint, Vector2(ScreenFrame.BOX.x - ScreenFrame.SIDE - TitleCard.width_of(KEYS_HINT, TypeScale.SMALL), 668), TypeScale.SMALL)
	_ready_line.add_theme_color_override("font_color", Palette.GOLD)
	# Over the bracer, where the page is bare: what this stop is, and why the orbs are for now.
	_add_label(_ready_line, Vector2(60, 56), TypeScale.BUTTON)
	_ready_sub.text = READY_HINT
	_ready_sub.modulate.a = 0.75
	_add_label(_ready_sub, Vector2(60, 94), TypeScale.SMALL)
	# Under his attack power, the numbers an orb is weighed by. The Stats page holds the rest.
	_ready_names.modulate.a = 0.75
	_add_label(_ready_names, Vector2(1010, 140), TypeScale.SMALL)
	_ready_values.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ready_values.custom_minimum_size.x = 90
	_add_label(_ready_values, Vector2(1130, 140), TypeScale.SMALL)
	for label: Label in [_ready_line, _ready_sub, _ready_names, _ready_values]:
		label.visible = false
	_continue.position = Vector2(940, 652)
	_continue.custom_minimum_size.x = 260
	_continue.visible = false
	_continue.chosen.connect(func() -> void: ready_done.emit())
	add_child(_continue)
	# Beside the heading, over the counters: an orb's card opens to their right and would hide it there.
	var coin := TextureRect.new()
	coin.texture = RuneArt.picture(&"coin", RuneArt.RESOURCE_COLORS[&"coin"])
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.position = Vector2(BAG_AT.x + 96, 201)
	coin.size = Vector2(21, 21)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coin)
	_add_label(_gold, Vector2(BAG_AT.x + 96 + RuneArt.count_room(TypeScale.LIST), 198), TypeScale.LIST)
	_gold.modulate = Palette.GOLD

	_power.position = Vector2(1020, 58)
	_power.size = Vector2(200, 80)
	add_child(_power)
	# Last, so they are drawn over everything else.
	add_child(_effects)
	add_child(_card)
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.z_index = 6
	_cursor.draw.connect(func() -> void:
		if _held != null:
			ItemArt.draw_orb(_cursor, Rect2(-26, -26, 52, 52), _held))
	add_child(_cursor)


func _add_button(button: Button, place: Rect2, action: Callable) -> void:
	button.position = place.position
	button.size = place.size
	button.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = StationView.PANEL.lightened(0.08 if state == "hover" else 0.0)
		box.border_color = Palette.LIT if state == "hover" else StationView.BORDER
		box.set_border_width_all(2)
		button.add_theme_stylebox_override(state, box)
	# So Space and Enter never press it by surprise.
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	add_child(button)


func _show_gold() -> void:
	_gold.text = "%d gold" % player.inventory.gold


func _add_label(label: Label, at: Vector2, font_size: int) -> void:
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	if not label.has_theme_color_override("font_color"):
		label.add_theme_color_override("font_color", Palette.TEXT)
	label.add_theme_color_override("font_outline_color", Palette.outline())
	label.add_theme_constant_override("outline_size", TypeScale.outline_of(font_size))
	add_child(label)


func _add_tile(place: ItemTile.Place, index: int, at: Vector2, tile_size: Vector2) -> ItemTile:
	var tile := ItemTile.create(place, index, tile_size)
	tile.position = at
	tile.clicked.connect(_click)
	tile.item_dropped.connect(_move)
	tile.take_focus()
	add_child(tile)
	_watch(tile)
	return tile


## Said when he reaches for an orb on a stage.
## There is no bag to take things out into.
const NO_BAG_RUNE := "Drag it to another socket, or Enter and choose one. Shift + right click, or Shift + Delete, destroys a support."
## The keys that work here, bottom right.
const KEYS_HINT := "Arrows  move    Enter  take or use    Esc  back"
const NO_CRAFTING := "Crafting waits for the hall, between stages."


## Orbs change gear only in the hall, where he stands between two stages. On a stage he fights with what he has.
func can_craft() -> bool:
	return ready_stage > 0 or player.level == null or player.level.is_home


## Opens or ends making ready for `stage`. 0 ends it.
func set_ready(stage: int) -> void:
	ready_stage = stage
	_continue.visible = stage > 0
	for label: Label in [_ready_line, _ready_sub, _ready_names, _ready_values]:
		label.visible = stage > 0
	_hint.visible = stage <= 0
	if stage > 0:
		_continue.grab_focus.call_deferred()
	_refresh()


const READY_HINT := "Use your orbs now. Crafting is closed while a stage is fought."


## What this stop is.
static func ready_words(stage: int) -> String:
	return "Make ready for stage %d" % stage


## The numbers he weighs his orbs by, each a name and its value.
static func ready_rows(health: float, most: float, taken: float, crit: float, speed: float, dodges: int, regen: float) -> Array[PackedStringArray]:
	return [
		PackedStringArray(["Health", "%d / %d" % [roundi(health), roundi(most)]]),
		PackedStringArray(["Damage you take", "%d%%" % roundi(taken * 100.0)]),
		PackedStringArray(["Critical hits", "%d%%" % roundi(crit * 100.0)]),
		PackedStringArray(["Run speed", "%d" % roundi(speed)]),
		PackedStringArray(["Dodges", "%d" % dodges]),
		PackedStringArray(["Health a second", "%.1f" % regen]),
	]



func _click(tile: ItemTile, button: MouseButton, shift: bool) -> void:
	if _lifted != null:
		var from := _lifted
		_lift(null)
		if button == MOUSE_BUTTON_LEFT and tile.place == ItemTile.Place.SOCKET:
			# Set down where he points: in another socket it changes places, in its own it stays.
			if tile != from and tile.accepts(from):
				_move(from, tile)
			return
	if button == MOUSE_BUTTON_RIGHT:
		# Shift + right click on what he wears always gets its answer, whatever is on the mouse:
		# an orb still held from the last use must not swallow the click.
		var breaking := shift and tile.place == ItemTile.Place.WORN
		var destroying := shift and tile.place == ItemTile.Place.SOCKET and tile.item is Rune
		if put_back() and not breaking and not destroying:
			return
		if destroying:
			_destroy(tile)
		elif breaking:
			_say("What you wear is only replaced, by what a chest or a boss gives.", ItemTile.WORSE)
		elif tile.item is Orb and (tile.item as Orb).count == 0:
			_say("You have no %s." % (tile.item as Orb).title(), ItemTile.WORSE)
		elif tile.item is Orb and not can_craft():
			_say(NO_CRAFTING, ItemTile.WORSE)
		elif tile.item is Orb:
			_hold(tile.item as Orb)
	elif _held != null:
		_use_held(tile, shift)
	elif tile.place == ItemTile.Place.SOCKET and tile.item != null:
		# By the keys it is taken up, and the next socket he chooses gets it. The mouse drags, and a
		# click only says so: two clicks to look at two runes must not make them change places.
		if tile.keyed:
			_lift(tile)
		_say(NO_BAG_RUNE, ItemTile.QUIET)
	elif tile.item is Orb:
		# A plain click or the mark takes an orb up too, as a right click does.
		_click(tile, MOUSE_BUTTON_RIGHT, false)


func _move(from: ItemTile, to: ItemTile) -> void:
	# Dragged while another was taken up: that one is set down where it was.
	_lift(null)
	var inventory := player.inventory
	match [from.place, to.place]:
		[ItemTile.Place.SOCKET, ItemTile.Place.SOCKET]:
			inventory.swap_sockets(from.index, to.index)
			Sound.play(&"socket")
		[ItemTile.Place.SOCKET, ItemTile.Place.BAG]:
			# Nothing is taken out into a bag.
			_say(NO_BAG_RUNE, ItemTile.QUIET)


## Shift + right click on a rune in a socket: a support is destroyed, the skill he casts is not.
func _destroy(tile: ItemTile) -> void:
	var rune := tile.item as Rune
	if rune.is_skill():
		_say("The skill you cast is only replaced, by a skill rune from a chest or a boss.", ItemTile.WORSE)
		return
	if player.inventory.destroy_support(tile.index):
		_effects.flash(tile.position + tile.size / 2.0, tile.size.x, rune.color)
		Sound.play(&"salvage")
		_say("%s is destroyed." % rune.title, ItemTile.WORSE)


## The orb he holds goes with the mark when the keys moved it; under the mouse it stays on the mouse.
func _carry(marked: Control) -> void:
	if _held != null and marked is ItemTile and is_ancestor_of(marked) and not marked.get_global_rect().has_point(get_global_mouse_position()):
		_cursor.position = marked.position + marked.size / 2.0


func _hold(orb: Orb) -> void:
	_held = orb
	_held_by_shift = false
	_cursor.position = get_local_mouse_position()
	_carry(get_viewport().gui_get_focus_owner())
	_cursor.queue_redraw()
	for tile: ItemTile in _socket_tiles + _bag_tiles + [_worn_tile]:
		tile.orb = orb
	if orb != null:
		Sound.play(&"socket")
	_update_card()


## The sockets are part of the worn bracer, so an orb works there too.
func _use_held(tile: ItemTile, shift: bool) -> void:
	var worn := tile.place == ItemTile.Place.SOCKET or tile.place == ItemTile.Place.WORN
	var target := player.inventory.bracer as Gear if worn else tile.item as Gear
	if target == null:
		_say("%s only works on a bracer." % _held.title(), ItemTile.WORSE)
		return
	var problem := _held.problem(target)
	if problem != "":
		_say(problem, ItemTile.WORSE)
		return
	var kind := _held.kind
	var color := _held.color()
	if not player.inventory.use_orb(kind, target, player.level.depth):
		return
	Sound.play(&"reroll")
	var shown := _worn_tile if worn else tile
	_effects.flash(shown.position + shown.size / 2.0, shown.size.x, color)
	if worn and kind != Orb.Kind.EMBER:
		_light_links((target as Bracer).links)
	elif worn:
		_glow(_bonuses)
	if not shift or player.inventory.find_orb(kind) == null:
		put_back()
	else:
		_held_by_shift = true


## A line beside the bag that fades.
func _say(text: String, color: Color) -> void:
	_note.text = text
	_note.modulate = color
	if _noting != null:
		_noting.kill()
	_noting = create_tween()
	_noting.tween_property(_note, "modulate:a", 0.0, 0.6).set_delay(3.0)


func _refresh() -> void:
	var inventory := player.inventory
	var bracer := inventory.bracer
	if ready_stage > 0:
		# Anew with every orb used: the numbers are what he weighs them by.
		_ready_line.text = ready_words(ready_stage)
		var names: PackedStringArray = []
		var values: PackedStringArray = []
		for row: PackedStringArray in ready_rows(player.health, player.max_health(), player.damage_taken(), player.crit_chance(), player.run_speed(), int(player.max_dodges()), inventory.stat(&"regen", 0.0)):
			names.append(row[0])
			values.append(row[1])
		_ready_names.text = "\n".join(names)
		_ready_values.text = "\n".join(values)
	_title.text = bracer.graded_title()
	_title.modulate = bracer.color()
	var bonuses: PackedStringArray = []
	for mod: StatMod in bracer.mods:
		bonuses.append(mod.describe())
	_bonuses.text = "Asleep: its bonuses wake with its second socket" if bracer.is_asleep() and not bracer.full.is_empty() else "No bonuses" if bonuses.is_empty() else "\n".join(bonuses)
	for tile: ItemTile in _socket_tiles:
		tile.closed = tile.index >= bracer.socket_count
		_put(tile, null if tile.closed else bracer.sockets[tile.index])
		# Dimmed: a skill rune that is not the one cast, or a support that helps nothing.
		tile.idle = tile.item != null and (bracer.is_idle(tile.index) if (tile.item as Rune).is_skill() else BuildText.problem(tile.index, bracer) != "")
	_put(_worn_tile, bracer)
	_link_marks(bracer)
	_show_gold()
	var power := bracer.power()
	# No bag to look into: his orbs stand as counters, dimmed when he has none of a kind.
	for tile: ItemTile in _bag_tiles:
		var orb := inventory.find_orb(tile.index as Orb.Kind)
		_put(tile, orb if orb != null else _no_orbs[tile.index])
		tile.idle = orb == null
	for view: LinkView in _link_views:
		view.visible = bracer.links.has(view.link)
		view.bracer = bracer
	_captions.queue_redraw()
	_cursor.queue_redraw()
	_power.show_power(roundi(power))
	_update_card()
	_show_new_bracer(bracer)
	_show_new_links(bracer)


## Where the mark goes from each place: down the arm's sockets to the bracer under them, and across to the orbs.
func _link_marks(bracer: Bracer) -> void:
	var arm: Array[ItemTile] = []
	for tile: ItemTile in _socket_tiles:
		tile.focus_mode = Control.FOCUS_NONE if tile.closed else Control.FOCUS_ALL
		if not tile.closed:
			arm.append(tile)
	if _lifted != null and (_lifted.closed or _lifted.item == null):
		_lift(null)
	arm.append(_worn_tile)
	var orbs: Array[ItemTile] = []
	for tile: ItemTile in _bag_tiles:
		tile.focus_mode = Control.FOCUS_ALL if tile.visible else Control.FOCUS_NONE
		if tile.visible:
			orbs.append(tile)
	for i: int in arm.size():
		var tile := arm[i]
		tile.focus_neighbor_top = tile.get_path_to(arm[posmod(i - 1, arm.size())])
		tile.focus_neighbor_bottom = tile.get_path_to(arm[posmod(i + 1, arm.size())])
		tile.focus_neighbor_left = tile.get_path_to(tile)
		tile.focus_neighbor_right = tile.get_path_to(orbs[0] if not orbs.is_empty() else tile)
	for i: int in orbs.size():
		var tile := orbs[i]
		tile.focus_neighbor_left = tile.get_path_to(orbs[i - 1] if i > 0 else arm[0])
		tile.focus_neighbor_right = tile.get_path_to(orbs[mini(i + 1, orbs.size() - 1)])
		tile.focus_neighbor_top = tile.get_path_to(tile)
		tile.focus_neighbor_bottom = tile.get_path_to(_continue if _continue.visible else tile)
	if not orbs.is_empty():
		_continue.focus_neighbor_top = _continue.get_path_to(orbs[0])
		_continue.focus_neighbor_left = _continue.get_path_to(arm[-1])
	_continue.focus_neighbor_bottom = _continue.get_path_to(_continue)
	_continue.focus_neighbor_right = _continue.get_path_to(_continue)


## Something new in a place on the arm drops in.
func _put(tile: ItemTile, item: RefCounted) -> void:
	var is_new := item != null and item != tile.item
	# Also when it is the same item, since its level or count may have changed.
	tile.item = item
	if not is_new or tile.place == ItemTile.Place.BAG or not is_visible_in_tree():
		return
	tile.settle()
	_effects.flash(tile.position + tile.size / 2.0, tile.size.x, (item as Rune).color if item is Rune else (item as Gear).color())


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
	put_back()
	_effects.clear()
	_hovered = null
	_card.visible = false
	_note.text = ""
	_power.settle()
	if _shining != null:
		_shining.kill()
	_shine.set_shader_parameter(&"place", -1.0)
	for tile: ItemTile in _socket_tiles + _bag_tiles + [_worn_tile]:
		tile.rest()


## What is in each socket, readable without hovering.
## Where the artifact he took as number `index` stands in the list under the orbs, when he holds `count`:
## two columns of seven, of nine with closer lines when he holds more than fourteen, and three columns of
## nine, names only, past eighteen; of ten, closer still, past twenty-seven.
static func artifact_at(index: int, count := 1) -> Vector2:
	var rows := artifact_rows(count)
	return Vector2(BAG_AT.x + (index / rows) * (312.0 if count <= 18 else 208.0), 392.0 + (index % rows) * (40.0 if rows == 7 else 32.0 if rows == 9 else 29.0))


static func artifact_rows(count: int) -> int:
	return 7 if count <= 14 else 9 if count <= 27 else 10


## How many the list has room for: three columns of ten.
const ARTIFACT_ROOM := 30


## How many of his artifacts are named in the list. With more than it holds, the last place says how many
## more there are, and the Stats screen names them.
static func artifacts_shown(count: int) -> int:
	return count if count <= ARTIFACT_ROOM else ARTIFACT_ROOM - 1


## The artifacts he holds, under the orbs: its picture, its name, and what it gives.
func _draw_artifacts() -> void:
	var held := player.inventory.artifacts.held
	if held.is_empty():
		return
	TitleCard.draw_text(_captions, "Artifacts", Vector2(BAG_AT.x, 372.0), TypeScale.LIST, Palette.TEXT, TypeScale.outline_of(TypeScale.LIST))
	var close := artifact_rows(held.size()) > 7
	for i: int in held.size():
		var at := artifact_at(i, mini(held.size(), ARTIFACT_ROOM))
		if i >= artifacts_shown(held.size()):
			TitleCard.draw_text(_captions, StatsView.rest_words(held.size() - i), at + Vector2(34, 19), 14, ItemTile.QUIET, 4)
			break
		ItemArt.draw_artifact(_captions, Rect2(at, Vector2.ONE * (28.0 if close else 34.0)), held[i])
		if held.size() > 18:
			# No room for what each gives: the Stats screen says it.
			TitleCard.draw_text(_captions, Artifacts.title(held[i]), at + Vector2(34, 19), 14, Artifacts.COLOR, 4)
			continue
		TitleCard.draw_text(_captions, Artifacts.title(held[i]), at + Vector2(44, 12 if close else 15), 15 if close else 16, Artifacts.COLOR, 4)
		# The first sentence: the second only explains what fire, ice or lightning do.
		TitleCard.draw_text(_captions, Artifacts.says(held[i]).get_slice(". ", 0).trim_suffix("."), at + Vector2(44, 26 if close else 32), 12 if close else 13, ItemTile.QUIET, 4)


func _draw_captions() -> void:
	_draw_artifacts()
	var bracer := player.inventory.bracer
	# The riveted plates say nothing of themselves: the first one tells what opens them.
	var told_closed := false
	for tile: ItemTile in _socket_tiles:
		var y := tile.position.y
		if tile.closed:
			if not told_closed:
				told_closed = true
				if bracer.is_asleep():
					_caption("Your bracer sleeps", y + 22, 15, Color(Awakening.COLOR, 0.8))
					_caption("The first boss to fall wakes it: a socket, a support, its bonuses", y + 42, 13, Palette.DIMMED)
				else:
					_caption("Not open yet", y + 22, 15, Palette.DIMMED)
					_caption("A support rune you lack opens the next: from a room of runes, or a boss's luck", y + 42, 13, Palette.DIMMED)
			continue
		if tile.item == null:
			_caption("Empty socket", y + 35, 15, Palette.DIMMED)
			continue
		var rune := tile.item as Rune
		var first := rune.short
		var second := ""
		var color := ItemTile.QUIET
		if rune.is_skill():
			var spec := bracer.spec_at(tile.index)
			first = "%d damage" % roundi(spec.hit_damage()) + ("  x%d" % spec.projectiles if spec.projectiles > 1 else "")
			second = "Not cast: not your first skill" if bracer.is_idle(tile.index) else BuildText.key(0)
		elif tile.idle:
			second = {"Too many": "Only four supports help", "No skill": "No skill to help", "Wrong skill": "Doesn't fit your skill"}[BuildText.problem(tile.index, bracer)]
			color = ItemTile.WORSE
		else:
			var helped := bracer.resolve().filter(func(spec: SkillSpec) -> bool: return spec.supports.has(rune))
			second = "Helps " + (helped[0] as SkillSpec).rune.title if helped.size() == 1 else "Helps %d skills" % helped.size()
		_caption(rune.title, y + 12, 15, Palette.TEXT)
		_caption(first, y + 35, 20, rune.color)
		_caption(second, y + 56, 15, color)
	_caption("Your bracer", _worn_tile.position.y + 24, 15, ItemTile.QUIET)
	_caption(bracer.title, _worn_tile.position.y + 48, 18, bracer.color())
	if bracer.resolve().is_empty():
		_caption("No skill rune. You can't attack!", 200, 18, ItemTile.WORSE)


func _caption(text: String, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(_captions, text, Vector2(CAPTION_X, y), font_size, color, 3)


## Opens the card for whatever the mouse is on, or closes it.
func _update_card() -> void:
	var inventory := player.inventory
	if get_viewport().gui_is_dragging():
		return
	var tile := _hovered as ItemTile
	var item := tile.item if tile != null else null
	if _held != null:
		# An orb is about gear only, and the sockets belong to the worn one.
		if tile != null and tile.place == ItemTile.Place.SOCKET:
			item = inventory.bracer
		if not item is Gear:
			_card.visible = false
			return
	if item is Rune:
		var rune := item as Rune
		_card.show_card(_clear_of(tile), rune.title, rune.color, BuildText.rune(rune, tile.index if tile.place == ItemTile.Place.SOCKET else -1, inventory.bracer), RuneArt.texture(rune))
	elif item is Orb:
		var orb := item as Orb
		_card.show_card(_clear_of(tile), orb.title(), orb.color(), BuildText.orb(orb) if can_craft() else BuildText.orb_waiting(orb), orb.texture(), true)
	elif item is Bracer:
		var bracer := item as Bracer
		var text := ""
		if _held != null:
			text = BuildText.orb_use(_held, bracer)
		else:
			text = BuildText.worn_bracer(bracer)
		_card.show_card(_clear_of(tile), bracer.title, bracer.color(), text, RuneArt.picture(&"cuff", bracer.color()))
	elif _hovered is LinkView and _hovered.visible:
		_card.show_card(_clear_of(_hovered), "Link", Palette.IDLE, BuildText.link((_hovered as LinkView).link, inventory.bracer))
	else:
		_card.visible = false


## The whole width of the bag or the arm with its captions, at the height of one thing in
## it. The card stays beside that, so it never covers what the player wants to compare.
## How wide the row of orb counters is.
static func orbs_width() -> float:
	return BAG_STEP.x * (Orb.USED.size() - 1) + ItemTile.BAG_SIZE.x


func _clear_of(control: Control) -> Rect2:
	if control.position.x >= BAG_AT.x:
		# The orbs are one short row now: the card sits in the empty room to its right, not over the
		# bracer's own words on the left. It hangs from the row's top, clear of the bonuses above,
		# which are what an orb changes.
		return Rect2(BAG_AT.x, control.position.y, orbs_width(), control.size.y)
	return Rect2(0, control.position.y, BAG_AT.x - HoverCard.GAP, control.size.y)


func _watch(control: Control) -> void:
	control.mouse_entered.connect(func() -> void:
		_hovered = control
		_update_card())
	control.mouse_exited.connect(func() -> void:
		if _hovered == control:
			_hovered = null
			_update_card())
	# The mark shows what the mouse shows, and carries the orb he holds.
	control.focus_entered.connect(func() -> void:
		_hovered = control
		_carry(control)
		_update_card())
	control.focus_exited.connect(func() -> void:
		if _hovered == control:
			_hovered = null
			_update_card())


## The card would be in the way of a dragged rune.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_hovered = null
		_card.visible = false


static func _link_start(link: Vector2i) -> Vector2:
	return ARM_AT + (SOCKET_AT + Vector2(6, SOCKET_STEP * link.x + 12)) * ARM_PIXEL


static func _link_end(link: Vector2i) -> Vector2:
	return ARM_AT + (SOCKET_AT + Vector2(6, SOCKET_STEP * link.y)) * ARM_PIXEL
