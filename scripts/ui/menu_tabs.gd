class_name MenuTabs
extends Control
## The bar on top of the menus he can open anywhere. Every tab shows its own key.

signal chosen(tab: Tab)
## One tab to the left (-1) or right (1).
signal stepped(way: int)

enum Tab { NONE = -1, GEAR, STATS }

const TITLES: Array[String] = ["Gear", "Stats"]
## The actions that open each tab, for the key drawn on it.
const KEYS: Array[StringName] = [&"bracer", &"stats"]
const HEIGHT := 46.0
const WIDTH := 150.0
## The tab he is on.
const LIT := Palette.LIT
const QUIET := ItemTile.QUIET

var current := Tab.NONE
## The tabs, then the two arrows.
var _buttons: Array[Button] = []


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tab: int in TITLES.size():
		_add_button(chosen.emit.bind(tab))
	for way: int in [-1, 1]:
		_add_button(stepped.emit.bind(way))
	resized.connect(_lay_out)


func show_tab(tab: Tab) -> void:
	current = tab
	visible = tab != Tab.NONE
	queue_redraw()


func button(tab: Tab) -> Button:
	return _buttons[tab]


func _add_button(action: Callable) -> void:
	var button_node := Button.new()
	button_node.flat = true
	# The keys on the tabs do the same, and Space must never press one.
	button_node.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed"]:
		button_node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button_node.pressed.connect(action)
	button_node.mouse_entered.connect(queue_redraw)
	button_node.mouse_exited.connect(queue_redraw)
	add_child(button_node)
	_buttons.append(button_node)


func _lay_out() -> void:
	var left := (size.x - WIDTH * TITLES.size()) / 2.0
	for tab: int in TITLES.size():
		_buttons[tab].position = Vector2(left + WIDTH * tab, 0)
		_buttons[tab].size = Vector2(WIDTH, HEIGHT)
	_buttons[-2].position = Vector2(left - 60.0, 0)
	_buttons[-1].position = Vector2(left + WIDTH * TITLES.size() + 10.0, 0)
	for arrow: Button in _buttons.slice(-2):
		arrow.size = Vector2(50, HEIGHT)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, HEIGHT), StationView.PANEL)
	draw_line(Vector2(0, HEIGHT), Vector2(size.x, HEIGHT), StationView.BORDER, 2.0)
	for tab: int in TITLES.size():
		var place := Rect2(_buttons[tab].position, _buttons[tab].size)
		var on := tab == current
		if on:
			draw_rect(place, Color(LIT, 0.12))
			draw_rect(Rect2(place.position.x, HEIGHT - 3.0, WIDTH, 4), LIT)
		var color := LIT if on else (Color.WHITE if _buttons[tab].is_hovered() else QUIET)
		var width := TitleCard.width_of(TITLES[tab], 20) + 34.0
		var at := place.position + Vector2((WIDTH - width) / 2.0, 30)
		TitleCard.draw_text(self, TITLES[tab], at, 20, color, 0)
		_draw_key(Keys.name_of(KEYS[tab], true), at + Vector2(width - 12.0, -7), color)
	for i: int in 2:
		var arrow := _buttons[i - 2]
		_draw_key("QE"[i], arrow.position + arrow.size / 2.0, Color.WHITE if arrow.is_hovered() else QUIET)


## A key cap around `middle`.
func _draw_key(key: String, middle: Vector2, color: Color) -> void:
	# A long word, as for a key he chose himself, widens the cap.
	var wide := maxf(24.0, TitleCard.width_of(key, 14) + 10.0)
	var cap := Rect2(middle - Vector2(wide / 2.0, 12), Vector2(wide, 24))
	draw_rect(cap, Color(0.02, 0.03, 0.05))
	draw_rect(cap, Color(color, 0.7), false, 1.5)
	TitleCard.draw_text(self, key, middle + Vector2(-TitleCard.width_of(key, 14) / 2.0, 5), 14, color, 0)
