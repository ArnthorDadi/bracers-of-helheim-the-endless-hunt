class_name PauseMenu
extends Control
## Shown with Esc during a run. The owner pauses the game while this is open. In a hunt it is one page torn
## out of the saga and held up over the fight: the ways on written at its top, and under them what the hunt has
## come to and what he carries. Its settings are a form on a leaf of its own, as from the title.

signal resumed
signal left
signal settings_changed
## The page that turns the run's numbers.
signal dev_wanted
## He asked in the settings to be told everything again.
signal hints_wanted

var _page: MenuList
var _in_settings := false
var _in_controls := false
var _can_leave := true
## The hunt he is on, or null when there is none.
var hunt := func() -> Level: return null
## What the hunt has come to, as it was when he paused. Null when there is no hunt.
var _sum: RunPage


func _draw() -> void:
	if on_page():
		_sum.draw_paused(self, size, "PAUSED", _page.get_combined_minimum_size().y if _page != null else 0.0)
	else:
		# Its settings lie on a leaf of their own: the fight is seen beside that one too.
		draw_rect(Rect2(Vector2.ZERO, size), Palette.faded(Palette.DARK, RunPage.LEAF_DIM) if _page != null and _page.sheet else Palette.dim())


## The list lies on the loose page, and not on the dark.
func on_page() -> bool:
	return _sum != null and not _in_settings


## Where the loose page lies.
func page_rect() -> Rect2:
	return _sum.leaf_rect(size) if _sum != null else Rect2()


## `can_leave` is false over a choice he must make first.
func open(can_leave := true) -> void:
	_can_leave = can_leave
	# Over whatever screen it was opened on: those are added to the interface after it.
	move_to_front()
	visible = true
	var level: Level = hunt.call()
	_sum = null
	if level != null and is_instance_valid(level.player):
		_sum = RunPage.new()
		_sum.show_now(level)
	_show_list()


## One step back: from the controls to settings, from settings to the list, from the list to the game.
func back() -> void:
	if _in_controls:
		_show_settings()
	elif _in_settings:
		_show_list()
	else:
		visible = false
		resumed.emit()


func _show_list() -> void:
	_in_settings = false
	_in_controls = false
	var menu := MenuList.new()
	menu.carved = true
	# The page says it over the rows, in its own hand.
	menu.inked = on_page()
	if not menu.inked:
		menu.add_heading("Paused")
	menu.add_item("Continue", back)
	menu.add_item("Dev menu", dev_wanted.emit)
	menu.add_item("Settings", _show_settings)
	if _can_leave:
		menu.add_item("Back to the menu", left.emit)
	elif menu.inked:
		menu.add_note("Choose first, then you can leave.", Palette.INK).add_theme_constant_override("outline_size", 0)
	else:
		menu.add_heading("Choose first, then you can leave.", 16)
	_swap(menu)


func _show_settings() -> void:
	_in_settings = true
	_in_controls = false
	var menu := SettingsMenu.new()
	# On an old leaf, as when it is opened from the title: one look for both.
	menu.inked = true
	menu.sheet = true
	menu.closed.connect(back)
	menu.controls_wanted.connect(_show_controls)
	menu.changed.connect(settings_changed.emit)
	menu.hints_wanted.connect(hints_wanted.emit)
	_swap(menu)


func _show_controls() -> void:
	_in_controls = true
	var menu := ControlsMenu.new()
	# On an old leaf, as when it is opened from the title: one look for both.
	menu.inked = true
	menu.sheet = true
	menu.closed.connect(back)
	_swap(menu)


func _swap(page: MenuList) -> void:
	if _page != null:
		_page.queue_free()
	_page = page
	add_child(page)
	# Tall pages move up, so the last row stays on screen.
	page.position = Vector2(size.x / 2.0 - 190.0, minf(170.0, size.y - page.get_combined_minimum_size().y - 24.0))
	if on_page():
		page.position = _sum.menu_place(size)
		page.rotation = RunPage.LEAN
	elif page.sheet:
		var needs := page.get_combined_minimum_size()
		page.position = ((size - needs) / 2.0).max(MenuList.SHEET_PAD + Vector2(4.0, 4.0))
	queue_redraw()
	page.focus_first()
