class_name RuneStoneView
extends StationView
## Carves runes he does not know yet. Only known runes are found on a hunt.

## The most runes that fit in rows of full height.
const ROOMY := 7

var _menu: MenuList


func _init() -> void:
	super()
	_title = "Rune stone"
	_line = "Renown from deeds carves new runes. Only the runes you know are found on a hunt."


func _draw() -> void:
	super()
	TitleCard.draw_text(self, "%d renown" % inventory.renown, Vector2(80, 172), 26, Station.RUNE, 5)
	var known := "You know %d of %d runes" % [inventory.known.size(), RuneLibrary.all().size()]
	TitleCard.draw_text(self, known, Vector2(320, 172), 18, QUIET, 4)


func _refresh() -> void:
	var focused := _menu.get_children().find(get_viewport().gui_get_focus_owner()) if _menu != null else -1
	if _menu != null:
		_menu.queue_free()
	_menu = MenuList.new()
	_menu.position = Vector2(80, 196)
	add_child(_menu)
	var unknown := RuneLibrary.all().filter(func(rune: Rune) -> bool: return not inventory.known.has(rune.id))
	if unknown.size() > ROOMY:
		_menu.row_height = 32.0
		_menu.font_size = 20
	if unknown.is_empty():
		_menu.add_heading("Every rune is carved.", 20)
	for rune: Rune in unknown:
		var button := _menu.add_item(text_of(rune), _carve.bind(rune.id))
		button.custom_minimum_size.x = 760
		if inventory.renown < Inventory.rune_price(rune):
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_entered.disconnect(button.grab_focus)
			button.mouse_default_cursor_shape = Control.CURSOR_ARROW
			button.add_theme_color_override("font_disabled_color", Color(QUIET, 0.5))
	var done := _menu.add_item("Done", close)
	if focused >= 0 and focused < _menu.get_child_count() and _menu.get_child(focused) is Button and not (_menu.get_child(focused) as Button).disabled:
		(_menu.get_child(focused) as Button).grab_focus()
	else:
		done.grab_focus()
	queue_redraw()


## One line a rune: its name, what kind it is, what it does in a word or two, and its price.
static func text_of(rune: Rune) -> String:
	return "%s  -  %s: %s  -  %d renown" % [rune.title, "skill" if rune.is_skill() else "support", rune.short.to_lower(), Inventory.rune_price(rune)]


func _carve(id: StringName) -> void:
	if inventory.learn_rune(id):
		Sound.play(&"power_up")
	_refresh()
