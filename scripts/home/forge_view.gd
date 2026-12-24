class_name ForgeView
extends StationView
## Turns spare gear and gold into orbs, and embers into sockets.

const ART := Rect2(910, 190, 260, 260)

var _menu: MenuList


func _init() -> void:
	super()
	_title = "Forge"
	_line = "Break down what you don't wear, buy what you lack, and make what you wear better."


func _draw() -> void:
	super()
	var bracer := inventory.bracer
	draw_rect(ART.grow(24.0), PANEL)
	draw_rect(ART.grow(24.0), bracer.color().darkened(0.25), false, 3.0)
	ItemArt.draw_bracer(self, ART, bracer)
	_centered(bracer.title, ART.end.y + 58.0, 22, bracer.color())
	_centered("%d of %d sockets" % [bracer.socket_count, Bracer.MAX_SOCKETS], ART.end.y + 86.0, 17, QUIET)
	for i: int in Orb.Kind.size():
		var kind := i as Orb.Kind
		var orb := inventory.find_orb(kind)
		var place := Rect2(80 + i * 190, 150, 44, 44)
		ItemArt.draw_picture(self, place, RuneArt.picture(Orb.PICTURES[kind], Orb.COLORS[kind]), 0.9)
		TitleCard.draw_text(self, "%d %s" % [0 if orb == null else orb.count, Orb.PLURALS[kind]], place.position + Vector2(54, 30), 20, Orb.COLORS[kind], 4)
	TitleCard.draw_text(self, "%d gold" % inventory.gold, Vector2(80 + Orb.Kind.size() * 190 + 54, 180), 20, GOLD, 4)


func _refresh() -> void:
	var focused := _menu.get_children().find(get_viewport().gui_get_focus_owner()) if _menu != null else -1
	if _menu != null:
		_menu.queue_free()
	_menu = MenuList.new()
	_menu.position = Vector2(80, 222)
	add_child(_menu)
	_add_scrap("Break down normal and magic", Bracer.Rarity.MAGIC)
	_add_scrap("Break down rare too", Bracer.Rarity.RARE)
	_menu.add_heading("Mythic and locked gear is never broken down here.", 16)
	var cost := inventory.socket_cost()
	var embers := inventory.find_orb(Orb.Kind.EMBER)
	if cost == 0:
		_menu.add_heading("Your bracer has every socket.", 20)
	else:
		_add_choice("Add a socket to your bracer:  %d embers" % cost, embers != null and embers.count >= cost, _add_socket)
		_menu.add_heading("The new socket is linked to the one above it.", 16)
	for kind: int in Orb.Kind.size():
		_add_choice("Buy %s:  %d gold" % [["a thread", "an ember", "an awl"][kind], Inventory.ORB_PRICES[kind]], inventory.gold >= Inventory.ORB_PRICES[kind], _buy.bind(kind))
	var done := _menu.add_item("Done", close)
	if focused >= 0 and focused < _menu.get_child_count() and _menu.get_child(focused) is Button and not (_menu.get_child(focused) as Button).disabled:
		(_menu.get_child(focused) as Button).grab_focus()
	else:
		# Never on another choice, or a second press would break down more than he asked for.
		done.grab_focus()
	queue_redraw()


func _add_scrap(text: String, highest: Bracer.Rarity) -> void:
	var slots := inventory.scrap_slots(highest)
	var gains := {Orb.Kind.THREAD: 0, Orb.Kind.EMBER: 0}
	for slot: int in slots:
		var value := Inventory.scrap_value(inventory.slots[slot] as Gear)
		for kind: Orb.Kind in gains:
			gains[kind] += value[kind]
	var result := "none" if slots.is_empty() else "%d for %d threads, %d embers" % [slots.size(), gains[Orb.Kind.THREAD], gains[Orb.Kind.EMBER]]
	_add_choice("%s:  %s" % [text, result], not slots.is_empty(), _scrap.bind(highest))


func _add_choice(text: String, possible: bool, action: Callable) -> void:
	var button := _menu.add_item(text, action)
	button.custom_minimum_size.x = 660
	button.disabled = not possible
	if not possible:
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_entered.disconnect(button.grab_focus)
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW
		button.add_theme_color_override("font_disabled_color", Color(QUIET, 0.45))


func _scrap(highest: Bracer.Rarity) -> void:
	if inventory.salvage_all(highest) > 0:
		Sound.play(&"salvage")
	_refresh()


func _buy(kind: Orb.Kind) -> void:
	if inventory.buy_orb(kind):
		Sound.play(&"equip")
	_refresh()


func _add_socket() -> void:
	if inventory.add_socket():
		Sound.play(&"equip")
	_refresh()


func _centered(text: String, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(self, text, Vector2(ART.get_center().x - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, 4)
