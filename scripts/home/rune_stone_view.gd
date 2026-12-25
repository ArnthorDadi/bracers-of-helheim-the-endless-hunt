class_name RuneStoneView
extends StationView
## Carves runes he does not know yet. Only known runes are found on a hunt.

## The height the list has, from under the renown down to the words in the corner.
const ROOM := 464.0
## What the list leaves between two rows.
const GAP := 6.0
## And when the rows no longer fit at full height.
const TIGHT_GAP := 2.0

var _menu: MenuList
## What the rune under the pointer does, so a locked one is something to want.
var _card := HoverCard.new()
## The rune each row carves, for the tests.
var _shown: Dictionary[Button, Rune] = {}


func _init() -> void:
	super()
	_title = "Rune stone"
	_line = "Renown from deeds carves new runes. Only the runes you know are found on a hunt."
	add_child(_card)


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
	_shown.clear()
	_card.visible = false
	var unknown := RuneLibrary.all().filter(func(rune: Rune) -> bool: return not inventory.known.has(rune.id))
	var fit := row_fit(unknown.size() + 1)
	_menu.add_theme_constant_override("separation", int(gap_fit(unknown.size() + 1)))
	_menu.row_height = fit.x
	_menu.font_size = fit.y
	if unknown.is_empty():
		_menu.add_heading("Every rune is carved.", 20)
	for rune: Rune in unknown:
		var button := _menu.add_item(text_of(rune), _carve.bind(rune.id))
		button.custom_minimum_size.x = 760
		button.icon = RuneArt.texture(rune)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 22)
		button.add_theme_constant_override("h_separation", 10)
		_shown[button] = rune
		button.mouse_entered.connect(_point_at.bind(button))
		button.focus_entered.connect(_point_at.bind(button))
		button.mouse_exited.connect(_point_away.bind(button))
		button.focus_exited.connect(_point_away.bind(button))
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
	move_child(_card, -1)
	queue_redraw()


func _point_at(button: Button) -> void:
	var rune := _shown[button]
	_card.show_card(Rect2(_menu.position + button.position, button.size), rune.title, rune.color,
		BuildText.rune(rune, -1, inventory.bracer, price_line(rune, inventory.renown)), RuneArt.texture(rune))


func _point_away(button: Button) -> void:
	if not button.has_focus() and not button.is_hovered():
		_card.visible = false


## How high a row is and how large its words, so that many rows, "Done" among them, all stand on the screen:
## full height while they fit, closer as he has more runes left to carve.
static func row_fit(rows: int) -> Vector2i:
	var height := clampi(int(ROOM / maxi(rows, 1) - gap_fit(rows)), 18, 46)
	return Vector2i(height, clampi(int(height * 0.75), 15, 26))


static func gap_fit(rows: int) -> float:
	return GAP if rows * (46.0 + GAP) <= ROOM else TIGHT_GAP


## What stands between him and this rune.
static func price_line(rune: Rune, renown: int) -> String:
	var price := Inventory.rune_price(rune)
	if renown >= price:
		return "Click to carve it for %d renown" % price
	return "%d more renown carves it" % (price - renown)


## One line a rune: its name, what kind it is, what it does in a word or two, and its price.
static func text_of(rune: Rune) -> String:
	return "%s  -  %s: %s  -  %d renown" % [rune.title, "skill" if rune.is_skill() else "support", rune.short.to_lower(), Inventory.rune_price(rune)]


func _carve(id: StringName) -> void:
	if inventory.learn_rune(id):
		Sound.play(&"power_up")
	_refresh()
