class_name WellView
extends StationView
## Mimir's well: souls for boons that outlast every hunt.

const SOUL := Color(0.55, 0.95, 0.85)

var _menu: MenuList


func _init() -> void:
	super()
	_title = "Mimir's well"
	_line = "The souls of the bosses you fell buy what no fall can take from you."


func _draw() -> void:
	super()
	RuneArt.draw_count(self, &"soul", "%d %s" % [inventory.souls, "soul" if inventory.souls == 1 else "souls"], Vector2(340, 82), 26, SOUL, 5)


func _refresh() -> void:
	var focused := _menu.get_children().find(get_viewport().gui_get_focus_owner()) if _menu != null else -1
	if _menu != null:
		_menu.queue_free()
	_menu = MenuList.new()
	_menu.position = Vector2(80, 144)
	add_child(_menu)
	for boon: int in Boons.COUNT:
		var price := inventory.boons.cost(boon)
		var button := _menu.add_item(text_of(boon), _buy.bind(boon))
		button.custom_minimum_size.x = 760
		if price > 0:
			RuneArt.price_tag(button, &"soul", inventory.souls < price)
		if price == 0 or inventory.souls < price:
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_entered.disconnect(button.grab_focus)
			button.mouse_default_cursor_shape = Control.CURSOR_ARROW
			# What he has in full stays bright: it is his, not out of reach.
			button.add_theme_color_override("font_disabled_color", Color(SOUL, 0.8) if price == 0 else Color(QUIET, 0.5))
	var done := _menu.add_item("Done", close)
	if focused >= 0 and focused < _menu.get_child_count() and _menu.get_child(focused) is Button and not (_menu.get_child(focused) as Button).disabled:
		(_menu.get_child(focused) as Button).grab_focus()
	else:
		done.grab_focus()
	queue_redraw()


## One line a boon: its name, how far it is, what a rank gives, what he has of it once that is more than one rank,
## and what the next one costs.
func text_of(boon: int) -> String:
	var price := inventory.boons.cost(boon)
	var rank: int = inventory.boons.ranks[boon]
	var gives: String = Boons.ALL[boon][1]
	if rank >= 2 and StatMod.times(gives, rank) != "":
		gives += ", you have %s" % StatMod.times(gives, rank)
	return "%s  %d of %d:  %s  -  %s" % [Boons.ALL[boon][0], rank, Boons.most(boon), gives,
		"full" if price == 0 else "%d" % price]


func _buy(boon: int) -> void:
	if inventory.buy_boon(boon):
		Sound.play(&"equip")
	_refresh()
