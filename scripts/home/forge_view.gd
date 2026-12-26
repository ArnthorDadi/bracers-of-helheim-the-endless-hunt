class_name ForgeView
extends StationView
## Sells embers for gold. No socket is sold: one opens with each support rune he takes.

const ART := Rect2(910, 190, 260, 260)

var _menu: MenuList


func _init() -> void:
	super()
	_title = "Forge"
	_line = "Buy what you lack, and make what you wear better."


func _draw() -> void:
	super()
	var bracer := inventory.bracer
	draw_rect(ART.grow(24.0), PANEL)
	draw_rect(ART.grow(24.0), bracer.color().darkened(0.25), false, 3.0)
	ItemArt.draw_bracer(self, ART, bracer)
	_centered(bracer.title, ART.end.y + 58.0, 22, bracer.color())
	_centered("%d of %d sockets" % [bracer.socket_count, Bracer.MAX_SOCKETS], ART.end.y + 86.0, 17, QUIET)
	_draw_grades(bracer, ART.end.y + 122.0)
	for i: int in Orb.USED.size():
		var kind := Orb.USED[i]
		var orb := inventory.find_orb(kind)
		var place := Rect2(80 + i * 190, 150, 44, 44)
		ItemArt.draw_picture(self, place, RuneArt.picture(Orb.PICTURES[kind], Orb.COLORS[kind]), 0.9)
		TitleCard.draw_text(self, "%d %s" % [0 if orb == null else orb.count, Orb.PLURALS[kind]], place.position + Vector2(54, 30), 20, Orb.COLORS[kind], 4)
	RuneArt.draw_count(self, &"coin", "%d gold" % inventory.gold, Vector2(80 + Orb.USED.size() * 190 + 54, 180), 20, GOLD, 4)


## Every grade in a row, the one it has lit: what more sockets are for.
func _draw_grades(bracer: Bracer, y: float) -> void:
	if bracer.grade() < 0:
		return
	var step := 40.0
	var from := ART.get_center().x - step * (Bracer.GRADES.size() - 1) / 2.0
	for i: int in Bracer.GRADES.size():
		var lit := i == bracer.grade()
		var color := Bracer.GRADE_COLORS[i] if lit else Color(QUIET, 0.45)
		var at := Vector2(from + step * i, y)
		if lit:
			draw_rect(Rect2(at - Vector2(15, 21), Vector2(30, 30)), color, false, 2.0)
		TitleCard.draw_text(self, Bracer.GRADES[i], at - Vector2(7, 0), 20 if lit else 17, color, 4)


func _refresh() -> void:
	var focused := _menu.get_children().find(get_viewport().gui_get_focus_owner()) if _menu != null else -1
	if _menu != null:
		_menu.queue_free()
	_menu = MenuList.new()
	_menu.position = Vector2(80, 222)
	add_child(_menu)
	_menu.add_heading("Your bracer sleeps: the first boss to fall wakes it." if inventory.bracer.is_asleep() else "Your bracer has every socket." if inventory.bracer.socket_count >= Bracer.MAX_SOCKETS else "A socket opens for a support rune you lack.", 20)
	for kind: int in Orb.USED:
		_add_choice("Buy an ember:  %d gold" % Inventory.ORB_PRICES[kind], inventory.gold >= Inventory.ORB_PRICES[kind], _buy.bind(kind))
	var done := _menu.add_item("Done", close)
	if focused >= 0 and focused < _menu.get_child_count() and _menu.get_child(focused) is Button and not (_menu.get_child(focused) as Button).disabled:
		(_menu.get_child(focused) as Button).grab_focus()
	else:
		# Never on another choice, or a second press would buy more than he asked for.
		done.grab_focus()
	queue_redraw()


func _add_choice(text: String, possible: bool, action: Callable) -> void:
	var button := _menu.add_item(text, action)
	button.custom_minimum_size.x = 660
	button.disabled = not possible
	if not possible:
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_entered.disconnect(button.grab_focus)
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW
		button.add_theme_color_override("font_disabled_color", Color(QUIET, 0.45))


func _buy(kind: Orb.Kind) -> void:
	if inventory.buy_orb(kind):
		Sound.play(&"equip")
	_refresh()


func _centered(text: String, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(self, text, Vector2(ART.get_center().x - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, 4)
