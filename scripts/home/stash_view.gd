class_name StashView
extends StationView
## The chest at home. One tab of it on the left, the bag on the right. More tabs cost gold.

const COLUMNS := 6
const STEP := Vector2(98, 112)
const STASH_AT := Vector2(34, 214)
const BAG_AT := Vector2(664, 214)
const TAB_SIZE := Vector2(52, 36)

## A tab that also takes items dropped on it.
class TabButton extends Button:
	signal dropped(from: ItemTile)

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is ItemTile

	func _drop_data(_at: Vector2, data: Variant) -> void:
		dropped.emit(data as ItemTile)

var _tab := 0
var _stash_tiles: Array[ItemTile] = []
var _bag_tiles: Array[ItemTile] = []
var _tabs: Array[TabButton] = []
var _buy := Button.new()
var _card := HoverCard.new()
var _hovered: ItemTile
var _note := ""


func _init() -> void:
	super()
	_title = "Stash"
	_line = "Click an item to move it across, or drag it. F locks gear, so it is never broken down."


func _ready() -> void:
	for i: int in Inventory.SLOTS:
		var cell := STEP * Vector2(i % COLUMNS, i / COLUMNS)
		_stash_tiles.append(_add_tile(ItemTile.Place.STASH, i, STASH_AT + cell))
		_bag_tiles.append(_add_tile(ItemTile.Place.BAG, i, BAG_AT + cell))
	_buy.size = Vector2(190, TAB_SIZE.y)
	_buy.pressed.connect(_buy_tab)
	style_card(_buy, GOLD)
	add_child(_buy)
	_add_sort(Vector2(STASH_AT.x + STEP.x * COLUMNS - 96, 164), func() -> void: inventory.sort(inventory.stash[_tab]))
	_add_sort(Vector2(BAG_AT.x + STEP.x * COLUMNS - 96, 164), func() -> void: inventory.sort(inventory.slots))
	add_child(_card)


func _input(event: InputEvent) -> void:
	# Keys could change the tab under an item that is being dragged.
	if visible and event is InputEventKey and get_viewport().gui_is_dragging() and not event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"use"):
		if _hovered != null and _hovered.item is Gear:
			inventory.toggle_lock(_hovered.item as Gear)
			Sound.play(&"socket")
			_refresh()
		get_viewport().set_input_as_handled()


func open() -> void:
	_note = ""
	super()
	# Not on an item, or pressing F twice would lock it.
	_tabs[_tab].grab_focus()


func close() -> void:
	_hovered = null
	_card.visible = false
	super()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_hovered = null
		_card.visible = false


func _add_tile(place: ItemTile.Place, index: int, at: Vector2) -> ItemTile:
	var tile := ItemTile.create(place, index, ItemTile.BAG_SIZE)
	tile.position = at
	tile.take_focus()
	tile.clicked.connect(_click)
	tile.item_dropped.connect(_move)
	tile.mouse_entered.connect(_point_at.bind(tile))
	tile.focus_entered.connect(_point_at.bind(tile))
	tile.focus_exited.connect(_point_away.bind(tile))
	add_child(tile)
	return tile


func _add_sort(at: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = "Sort"
	button.position = at
	button.size = Vector2(90, TAB_SIZE.y)
	style_card(button, BORDER)
	button.pressed.connect(func() -> void:
		action.call()
		Sound.play(&"socket")
		_refresh())
	add_child(button)


func _refresh() -> void:
	_tab = clampi(_tab, 0, inventory.stash.size() - 1)
	if _tabs.size() != inventory.stash.size():
		_make_tabs()
	for i: int in _tabs.size():
		color_card(_tabs[i], GOLD if i == _tab else BORDER.darkened(0.4))
		_tabs[i].add_theme_color_override("font_color", GOLD if i == _tab else QUIET)
	var cost := inventory.tab_cost()
	_buy.visible = cost > 0
	_buy.text = "New tab: %d gold" % cost
	_buy.disabled = inventory.gold < cost
	for i: int in Inventory.SLOTS:
		_put(_stash_tiles[i], inventory.stash[_tab][i])
		_put(_bag_tiles[i], inventory.slots[i])
	_update_card()
	queue_redraw()


func _make_tabs() -> void:
	for button: TabButton in _tabs:
		button.queue_free()
	_tabs.clear()
	for i: int in inventory.stash.size():
		var button := TabButton.new()
		button.text = str(i + 1)
		button.position = Vector2(STASH_AT.x + (TAB_SIZE.x + 6.0) * i, 164)
		button.size = TAB_SIZE
		style_card(button, GOLD)
		button.pressed.connect(_show_tab.bind(i))
		button.dropped.connect(_send.bind(i))
		add_child(button)
		_tabs.append(button)
	_buy.position = Vector2(STASH_AT.x + (TAB_SIZE.x + 6.0) * _tabs.size(), 164)
	move_child(_card, -1)


func _put(tile: ItemTile, item: RefCounted) -> void:
	tile.item = item
	tile.is_new = inventory.fresh.has(item)
	if item is Bracer:
		tile.change = inventory.gain(item as Bracer)


func _show_tab(tab: int) -> void:
	_tab = tab
	Sound.play(&"socket")
	_refresh()


func _buy_tab() -> void:
	if inventory.buy_tab():
		_tab = inventory.stash.size() - 1
		Sound.play(&"power_up")
		_note = ""
	_refresh()
	if _buy.disabled or not _buy.visible:
		_stash_tiles[0].grab_focus()


func _list(tile: ItemTile) -> Array:
	return inventory.stash[_tab] if tile.place == ItemTile.Place.STASH else inventory.slots


func _click(tile: ItemTile, button: MouseButton, _shift: bool) -> void:
	if button != MOUSE_BUTTON_LEFT or tile.item == null:
		return
	var to_bag := tile.place == ItemTile.Place.STASH
	_try_move(tile, inventory.slots if to_bag else inventory.stash[_tab], -1, "Your bag is full." if to_bag else "This tab is full.")


func _move(from: ItemTile, to: ItemTile) -> void:
	_try_move(from, _list(to), to.index, "")


## Onto a tab: anywhere in it.
func _send(from: ItemTile, tab: int) -> void:
	if from.place == ItemTile.Place.STASH and tab == _tab:
		return
	_try_move(from, inventory.stash[tab], -1, "That tab is full.")


## `reason` is why it could not, unless it is his only skill.
func _try_move(from: ItemTile, to: Array, slot: int, reason: String) -> void:
	if inventory.takes_last_skill(_list(from), from.index, to, slot):
		reason = "Keep one skill with you."
	_note = reason
	if inventory.move_item(_list(from), from.index, to, slot):
		_note = ""
		Sound.play(&"socket")
	_refresh()


func _point_at(tile: ItemTile) -> void:
	_hovered = tile
	inventory.fresh.erase(tile.item)
	tile.is_new = false
	_update_card()


func _point_away(tile: ItemTile) -> void:
	if _hovered == tile:
		_hovered = null
		_update_card()


func _update_card() -> void:
	if _hovered == null or _hovered.item == null or get_viewport().gui_is_dragging():
		_card.visible = false
		return
	var item := _hovered.item
	var hint := "Click to move it to your %s" % ("bag" if _hovered.place == ItemTile.Place.STASH else "stash")
	if item is Gear:
		hint += "\n" + BuildText.lock_hint(item as Gear)
	# Beside its own half, so the rest of that half stays readable.
	var left := STASH_AT.x if _hovered.place == ItemTile.Place.STASH else BAG_AT.x
	var beside := Rect2(left, _hovered.position.y, STEP.x * COLUMNS, _hovered.size.y)
	if item is Rune:
		var rune := item as Rune
		_card.show_card(beside, rune.title, rune.color, BuildText.rune(rune, -1, inventory.bracer, hint), RuneArt.texture(rune))
	elif item is Orb:
		var orb := item as Orb
		_card.show_card(beside, orb.title(), orb.color(), BuildText.orb(orb, hint), orb.texture())
	elif item is Armor:
		var piece := item as Armor
		_card.show_card(beside, piece.title, piece.color(), BuildText.armor(piece, inventory.armor[piece.slot], hint), RuneArt.picture(Armor.PICTURES[piece.slot], piece.color()))
	elif item is Bracer:
		var bracer := item as Bracer
		_card.show_card(beside, bracer.title, bracer.color(), BuildText.bracer(inventory.preview(bracer), inventory.bracer, inventory.lost_runes(bracer), hint), RuneArt.picture(&"cuff", bracer.color()))


func _draw() -> void:
	super()
	TitleCard.draw_text(self, "Bag", Vector2(BAG_AT.x, 190), 21, GOLD, 4)
	var gold := "%d gold" % inventory.gold
	TitleCard.draw_text(self, gold, Vector2(size.x - 40.0 - TitleCard.width_of(gold, 24), 88), 24, Loot.GOLD_COLOR, 4)
	if _note != "":
		TitleCard.draw_text(self, _note, Vector2(BAG_AT.x + 70, 190), 17, ItemTile.WORSE, 4)
