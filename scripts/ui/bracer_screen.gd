class_name BracerScreen
extends Control
## Build screen: the worn bracer and its runes on the left, worn armor beside it, everything else in the bag.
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
const BAG_COLUMNS := 6
## The column of worn armor.
const ARMOR_X := 528.0
const BAG_STEP := Vector2(98, 112)

@export var player: Player

var _socket_tiles: Array[ItemTile] = []
var _worn_tile: ItemTile
var _armor_tiles: Array[ItemTile] = []
var _armor_label := Label.new()
var _bag_tiles: Array[ItemTile] = []
var _title := Label.new()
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
var _dragging := false


func _ready() -> void:
	_build()
	player.inventory.changed.connect(_refresh)
	player.inventory.gold_changed.connect(_show_gold)
	visibility_changed.connect(_stop_effects)
	_refresh()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.93))


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"use"):
		var tile := _hovered as ItemTile
		if tile != null and tile.item is Gear:
			player.inventory.toggle_lock(tile.item as Gear)
			Sound.play(&"socket")
		get_viewport().set_input_as_handled()
		return
	if _held == null:
		return
	if event is InputEventMouseMotion:
		_cursor.position = (event as InputEventMouseMotion).position
	elif event is InputEventKey and (event as InputEventKey).keycode == KEY_SHIFT and not event.is_pressed() and _held_by_shift:
		put_back()


## A click beside every item.
func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		put_back()


## Lets go of the orb on the mouse. False when there is none.
func put_back() -> bool:
	if _held == null:
		return false
	_hold(null)
	return true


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
	for i: int in Armor.Slot.size():
		_armor_tiles.append(_add_tile(ItemTile.Place.ARMOR, i, Vector2(ARMOR_X, BAG_AT.y + BAG_STEP.y * i), ItemTile.BAG_SIZE))
	for i: int in Inventory.SLOTS:
		_bag_tiles.append(_add_tile(ItemTile.Place.BAG, i, BAG_AT + BAG_STEP * Vector2(i % BAG_COLUMNS, i / BAG_COLUMNS), ItemTile.BAG_SIZE))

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

	_add_label(_title, Vector2(BAG_AT.x, 54), 28)
	_add_label(_bonuses, Vector2(BAG_AT.x, 94), 16)
	_bag_label.text = "Orbs"
	_add_label(_bag_label, Vector2(BAG_AT.x, 198), 18)
	_armor_label.text = "Armor"
	_add_label(_armor_label, Vector2(ARMOR_X, 198), 18)
	_add_label(_note, Vector2(BAG_AT.x + 60, 200), 16)
	var hint := Label.new()
	hint.text = "Esc: close"
	hint.modulate.a = 0.6
	_add_label(hint, Vector2(BAG_AT.x, 688), 15)
	_add_label(_gold, Vector2(BAG_AT.x + 380, 198), 18)
	_gold.modulate = Loot.GOLD_COLOR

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
		box.border_color = StationView.GOLD if state == "hover" else StationView.BORDER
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
	add_child(label)


func _add_tile(place: ItemTile.Place, index: int, at: Vector2, tile_size: Vector2) -> ItemTile:
	var tile := ItemTile.create(place, index, tile_size)
	tile.position = at
	tile.clicked.connect(_click)
	tile.item_dropped.connect(_move)
	add_child(tile)
	_watch(tile)
	return tile


## Said when he reaches for an orb on a stage.
## There is no bag to take things out into.
const NO_BAG_RUNE := "Drag it to another socket. Shift + right click destroys a support."
const NO_BAG_ARMOR := "Armor is only replaced, by what a chest or a boss gives."
const NO_CRAFTING := "Crafting waits for the hall, between stages."


## Orbs change gear only in the hall, where he stands between two stages. On a stage he fights with what he has.
func can_craft() -> bool:
	return player.level == null or player.level.is_home


func _click(tile: ItemTile, button: MouseButton, shift: bool) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		# Shift + right click on gear always means "break it down", whatever is on the mouse:
		# an orb still held from the last use must not swallow the click.
		var breaking := shift and tile.item is Gear
		var destroying := shift and tile.place == ItemTile.Place.SOCKET and tile.item is Rune
		if put_back() and not breaking and not destroying:
			return
		if destroying:
			_destroy(tile)
		elif breaking and tile.place == ItemTile.Place.BAG:
			_salvage(tile)
		elif breaking:
			_say("What you wear is only replaced, by what a chest or a boss gives.", ItemTile.WORSE)
		elif tile.item is Orb and not can_craft():
			_say(NO_CRAFTING, ItemTile.WORSE)
		elif tile.item is Orb:
			_hold(tile.item as Orb)
	elif _held != null:
		_use_held(tile, shift)
	elif tile.place == ItemTile.Place.SOCKET and tile.item != null:
		_say(NO_BAG_RUNE, ItemTile.QUIET)
	elif tile.place == ItemTile.Place.BAG and tile.item is Rune:
		var free := player.inventory.bracer.first_empty()
		_report(free >= 0 and player.inventory.socket_rune(tile.index, free), &"socket", "No empty socket. Drag it onto a rune to swap.")
	elif tile.place == ItemTile.Place.BAG and tile.item is Bracer:
		_wear(tile.index)
	elif tile.place == ItemTile.Place.BAG and tile.item is Armor:
		_report(player.inventory.wear_armor(tile.index), &"equip", "")
	elif tile.place == ItemTile.Place.ARMOR and tile.item != null:
		_say(NO_BAG_ARMOR, ItemTile.QUIET)
	elif tile.item is Orb:
		_say("Right click it, then left click what to use it on.", ItemTile.QUIET)


func _move(from: ItemTile, to: ItemTile) -> void:
	var inventory := player.inventory
	match [from.place, to.place]:
		[ItemTile.Place.SOCKET, ItemTile.Place.SOCKET]:
			inventory.swap_sockets(from.index, to.index)
			Sound.play(&"socket")
		[ItemTile.Place.SOCKET, ItemTile.Place.BAG]:
			# A loose rune there takes the socket; nothing is taken out into a bag.
			if to.item is Rune and inventory.socket_rune(to.index, from.index):
				Sound.play(&"socket")
			else:
				_say(NO_BAG_RUNE, ItemTile.QUIET)
		[ItemTile.Place.BAG, ItemTile.Place.SOCKET]:
			inventory.socket_rune(from.index, to.index)
			Sound.play(&"socket")
		[ItemTile.Place.BAG, ItemTile.Place.WORN]:
			_wear(from.index)
		[ItemTile.Place.WORN, ItemTile.Place.BAG]:
			_wear(to.index)
		[ItemTile.Place.BAG, ItemTile.Place.ARMOR]:
			_report(inventory.wear_armor(from.index), &"equip", "")
		[ItemTile.Place.ARMOR, ItemTile.Place.BAG]:
			if to.item is Armor and inventory.wear_armor(to.index):
				Sound.play(&"equip")
			else:
				_say(NO_BAG_ARMOR, ItemTile.QUIET)
		[ItemTile.Place.BAG, ItemTile.Place.BAG]:
			inventory.swap_slots(from.index, to.index)
			Sound.play(&"socket")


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


func _wear(slot: int) -> void:
	_report(player.inventory.equip(slot), &"equip", "Runes that don't fit need more room in your bag.")


func _salvage(tile: ItemTile) -> void:
	if (tile.item as Gear).locked:
		_say("It is locked. Press %s on it to unlock." % Keys.name_of(&"use"), ItemTile.WORSE)
		return
	var color := (tile.item as Gear).color()
	var done := player.inventory.salvage(tile.index)
	if done:
		_effects.flash(tile.position + tile.size / 2.0, tile.size.x, color)
	_report(done, &"salvage", "No room for what it breaks into.")


func _hold(orb: Orb) -> void:
	_held = orb
	_held_by_shift = false
	_cursor.position = get_local_mouse_position()
	_cursor.queue_redraw()
	for tile: ItemTile in _socket_tiles + _armor_tiles + _bag_tiles + [_worn_tile]:
		tile.orb = orb
	if orb != null:
		Sound.play(&"socket")
	_update_card()


## The sockets are part of the worn bracer, so an orb works there too.
func _use_held(tile: ItemTile, shift: bool) -> void:
	var worn := tile.place == ItemTile.Place.SOCKET or tile.place == ItemTile.Place.WORN
	var target := player.inventory.bracer as Gear if worn else tile.item as Gear
	if target == null:
		_say("%s only works on a bracer%s." % [_held.title(), " or armor" if _held.kind == Orb.Kind.EMBER else ""], ItemTile.WORSE)
		return
	var problem := _held.problem(target)
	if problem != "":
		_say(problem, ItemTile.WORSE)
		return
	var kind := _held.kind
	var color := _held.color()
	if not player.inventory.use_orb(kind, target, player.level.depth):
		# Only an awl can fail here: the runes it would push out have nowhere to go.
		_say("No room in your bag for the runes that would lose their socket.", ItemTile.WORSE)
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


## Plays the sound of something that worked, or says why it did not.
func _report(worked: bool, sound: StringName, reason: String) -> void:
	if worked:
		Sound.play(sound)
	else:
		_say(reason, ItemTile.WORSE)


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
	_title.text = bracer.title
	_title.modulate = bracer.color()
	var bonuses: PackedStringArray = []
	for mod: StatMod in bracer.mods:
		bonuses.append(mod.describe())
	_bonuses.text = "No bonuses" if bonuses.is_empty() else "\n".join(bonuses)
	for tile: ItemTile in _socket_tiles:
		tile.closed = tile.index >= bracer.socket_count
		_put(tile, null if tile.closed else bracer.sockets[tile.index])
		# Dimmed: a skill rune that is not the one cast, or a support that helps nothing.
		tile.idle = tile.item != null and (bracer.is_idle(tile.index) if (tile.item as Rune).is_skill() else BuildText.problem(tile.index, bracer) != "")
	_put(_worn_tile, bracer)
	# Armor is no longer found: its column shows only for a piece worn since an older hunt.
	var armored := inventory.armor.any(func(piece: Armor) -> bool: return piece != null)
	_armor_label.visible = armored
	for tile: ItemTile in _armor_tiles:
		_put(tile, inventory.armor[tile.index])
		tile.visible = armored
	_show_gold()
	var power := bracer.power()
	# No bag to look into: his orbs stand as counters. Gear or a rune left in the store by an older
	# hunt still shows; empty slots only while he drags.
	var loose := inventory.slots.any(func(item: RefCounted) -> bool: return item is Gear or item is Rune)
	_bag_label.text = "Bag" if loose else "Orbs"
	for tile: ItemTile in _bag_tiles:
		_put(tile, inventory.slots[tile.index])
		tile.visible = tile.item != null or _dragging
		tile.is_new = inventory.fresh.has(tile.item)
		if tile.item is Bracer:
			tile.change = inventory.gain(tile.item as Bracer)
	for view: LinkView in _link_views:
		view.visible = bracer.links.has(view.link)
		view.bracer = bracer
	_captions.queue_redraw()
	_cursor.queue_redraw()
	_power.show_power(roundi(power))
	_update_card()
	_show_new_bracer(bracer)
	_show_new_links(bracer)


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
	if not visible:
		player.inventory.fresh.clear()
	# Some may have been looked at in the stash.
	for tile: ItemTile in _bag_tiles:
		tile.is_new = player.inventory.fresh.has(tile.item)
	_effects.clear()
	_hovered = null
	_card.visible = false
	_note.text = ""
	_power.settle()
	if _shining != null:
		_shining.kill()
	_shine.set_shader_parameter(&"place", -1.0)
	for tile: ItemTile in _socket_tiles + _armor_tiles + _bag_tiles + [_worn_tile]:
		tile.rest()


## What is in each socket, readable without hovering.
## Where the artifact he took as number `index` stands in the list under the orbs: two columns of seven.
static func artifact_at(index: int) -> Vector2:
	return Vector2(BAG_AT.x + (index / 7) * 312.0, 392.0 + (index % 7) * 40.0)


## The artifacts he holds, under the orbs: its picture, its name, and what it gives.
func _draw_artifacts() -> void:
	var held := player.inventory.artifacts.held
	if held.is_empty():
		return
	TitleCard.draw_text(_captions, "Artifacts", Vector2(BAG_AT.x, 372.0), 18, Color.WHITE, 4)
	for i: int in held.size():
		var at := artifact_at(i)
		ItemArt.draw_artifact(_captions, Rect2(at, Vector2(34, 34)), held[i])
		TitleCard.draw_text(_captions, Artifacts.title(held[i]), at + Vector2(44, 15), 16, Artifacts.COLOR, 4)
		# The first sentence: the second only explains what fire, ice or lightning do.
		TitleCard.draw_text(_captions, Artifacts.says(held[i]).get_slice(". ", 0).trim_suffix("."), at + Vector2(44, 32), 13, ItemTile.QUIET, 4)


func _draw_captions() -> void:
	_draw_artifacts()
	var bracer := player.inventory.bracer
	for tile: ItemTile in _socket_tiles:
		var y := tile.position.y
		if tile.closed:
			continue
		if tile.item == null:
			_caption("Empty socket", y + 35, 15, Color(ItemTile.QUIET, 0.6))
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
		_caption(rune.title, y + 12, 15, Color.WHITE)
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
		_card.show_card(_clear_of(tile), orb.title(), orb.color(), BuildText.orb(orb) if can_craft() else BuildText.orb_waiting(orb), orb.texture())
	elif item is Armor:
		var piece := item as Armor
		var worn := inventory.armor[piece.slot]
		var words := BuildText.worn_armor(piece) if piece == worn else BuildText.armor(piece, worn, BuildText.wear_hint(piece))
		_card.show_card(_clear_of(tile), piece.title, piece.color(), BuildText.orb_use(_held, piece) if _held != null else words, RuneArt.picture(Armor.PICTURES[piece.slot], piece.color()))
	elif item is Bracer:
		var bracer := item as Bracer
		var text := ""
		if _held != null:
			text = BuildText.orb_use(_held, bracer)
		elif bracer == inventory.bracer:
			text = BuildText.worn_bracer(bracer)
		else:
			text = BuildText.bracer(inventory.preview(bracer), inventory.bracer, inventory.lost_runes(bracer), BuildText.wear_hint(bracer))
		_card.show_card(_clear_of(tile), bracer.title, bracer.color(), text, RuneArt.picture(&"cuff", bracer.color()))
	elif _hovered is LinkView and _hovered.visible:
		_card.show_card(_clear_of(_hovered), "Link", Color(0.75, 0.8, 0.88), BuildText.link((_hovered as LinkView).link, inventory.bracer))
	else:
		_card.visible = false


## The whole width of the bag or the arm with its captions, at the height of one thing in
## it. The card stays beside that, so it never covers what the player wants to compare.
func _clear_of(control: Control) -> Rect2:
	if control.position.x >= BAG_AT.x:
		return Rect2(BAG_AT.x, control.position.y, size.x - BAG_AT.x, control.size.y)
	return Rect2(0, control.position.y, BAG_AT.x - HoverCard.GAP, control.size.y)


func _watch(control: Control) -> void:
	control.mouse_entered.connect(func() -> void:
		_hovered = control
		if control is ItemTile and (control as ItemTile).is_new:
			player.inventory.fresh.erase((control as ItemTile).item)
			(control as ItemTile).is_new = false
		_update_card())
	control.mouse_exited.connect(func() -> void:
		if _hovered == control:
			_hovered = null
			_update_card())


## The card would be in the way of a dragged item, and the empty slots show so it can be put down.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_hovered = null
		_card.visible = false
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		_dragging = what == NOTIFICATION_DRAG_BEGIN
		for tile: ItemTile in _bag_tiles:
			tile.visible = tile.item != null or _dragging


static func _link_start(link: Vector2i) -> Vector2:
	return ARM_AT + (SOCKET_AT + Vector2(6, SOCKET_STEP * link.x + 12)) * ARM_PIXEL


static func _link_end(link: Vector2i) -> Vector2:
	return ARM_AT + (SOCKET_AT + Vector2(6, SOCKET_STEP * link.y)) * ARM_PIXEL
