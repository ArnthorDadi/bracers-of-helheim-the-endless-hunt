class_name MenuTabs
extends Control
## The bar on top of the menus he can open anywhere. Every tab shows its own key.

signal chosen(tab: int)
## One tab to the left (-1) or right (1).
signal stepped(way: int)

enum Tab { NONE = -1, GEAR, STATS }

## The first is the screen of what he wears: the bracer, its runes, orbs and artifacts. No gear is left in the game.
const TITLES: Array[String] = ["Bracer", "Stats"]
## The actions that open each tab, for the key drawn on it.
const KEYS: Array[StringName] = [&"bracer", &"stats"]
const HEIGHT := 46.0
const WIDTH := 150.0
## The tab he is on.
const LIT := Palette.LIT
const QUIET := Palette.IDLE
## How high a tab's carved letters stand.
const LETTERS := TypeScale.CARVED_LIST

var current: int = Tab.NONE
## What stands on the bar: the words, the action that opens each one, if any, and how wide a tab is.
var titles: Array[String]
var keys: Array[StringName]
var wide: float
## The tabs, then the two arrows.
var _buttons: Array[Button] = []


func _init(p_titles := TITLES, p_keys := KEYS, p_wide := WIDTH) -> void:
	titles = p_titles
	keys = p_keys
	wide = p_wide
	visible = false
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tab: int in titles.size():
		_add_button(chosen.emit.bind(tab))
	for way: int in [-1, 1]:
		_add_button(stepped.emit.bind(way))
	resized.connect(_lay_out)


func show_tab(tab: int) -> void:
	current = tab
	visible = tab != Tab.NONE
	queue_redraw()


func button(tab: int) -> Button:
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
	var left := (size.x - wide * titles.size()) / 2.0
	for tab: int in titles.size():
		_buttons[tab].position = Vector2(left + wide * tab, 0)
		_buttons[tab].size = Vector2(wide, HEIGHT)
	_buttons[-2].position = Vector2(left - 60.0, 0)
	_buttons[-1].position = Vector2(left + wide * titles.size() + 10.0, 0)
	for arrow: Button in _buttons.slice(-2):
		arrow.size = Vector2(50, HEIGHT)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, HEIGHT), Palette.PANEL)
	draw_line(Vector2(0, HEIGHT), Vector2(size.x, HEIGHT), Palette.BORDER, 2.0)
	for tab: int in titles.size():
		var place := Rect2(_buttons[tab].position, _buttons[tab].size)
		var on := tab == current
		if on:
			draw_rect(place, Color(LIT, CarvedButton.GLOW))
			draw_rect(Rect2(place.position.x, HEIGHT - 3.0, wide, 4), LIT)
		var color := LIT if on else (Palette.TEXT if _buttons[tab].is_hovered() else QUIET)
		var words := titles[tab].to_upper()
		var width := RuneTitle.width_of(words, LETTERS) + (34.0 if tab < keys.size() else 0.0)
		var at := place.position + Vector2((wide - width) / 2.0, (HEIGHT - LETTERS) / 2.0)
		RuneTitle.carve(self, words, at, LETTERS, TypeScale.weight_of(LETTERS), color)
		if tab < keys.size():
			_draw_key(Keys.name_of(keys[tab], true), Vector2(at.x + width - 12.0, HEIGHT / 2.0), color)
	for i: int in 2:
		var arrow := _buttons[i - 2]
		var color := Palette.TEXT if arrow.is_hovered() else QUIET
		var middle := arrow.position + arrow.size / 2.0
		# The key, and beside it which way it turns the tabs.
		var way := -1.0 if i == 0 else 1.0
		_draw_key("QE"[i], middle - Vector2(way * 8.0, 0), color)
		var tip := middle + Vector2(way * 20.0, 0)
		draw_colored_polygon([tip, tip + Vector2(-way * 8.0, -6.0), tip + Vector2(-way * 8.0, 6.0)], color)


## A key cap around `middle`.
func _draw_key(key: String, middle: Vector2, color: Color) -> void:
	# A long word, as for a key he chose himself, widens the cap.
	var wide := maxf(24.0, TitleCard.width_of(key, TypeScale.SMALL) + 10.0)
	var cap := Rect2(middle - Vector2(wide / 2.0, 12), Vector2(wide, 24))
	draw_rect(cap, Palette.DARK)
	draw_rect(cap, Color(color, 0.7), false, 1.5)
	TitleCard.draw_text(self, key, middle + Vector2(-TitleCard.width_of(key, TypeScale.SMALL) / 2.0, 5), TypeScale.SMALL, color, 0)
