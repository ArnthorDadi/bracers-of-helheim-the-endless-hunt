class_name PauseMenu
extends Control
## Shown with Esc during a map. The owner pauses the game while this is open.

signal resumed
signal left
signal gave_up
signal settings_changed
## In a bare run: the page that turns its numbers.
signal dev_wanted

var _page: MenuList
var _in_settings := false
var _in_controls := false
var _on_map := true
var _can_leave := true


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())


## `on_map` is false before a hunt, where there is nothing to give up. `can_leave` is false over a choice he must
## make first: leaving would lose it.
func open(on_map := true, can_leave := true) -> void:
	_on_map = on_map
	_can_leave = can_leave
	# Over whatever screen it was opened on: those are added to the interface after it.
	move_to_front()
	visible = true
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
	menu.add_heading("Paused")
	menu.add_item("Continue", back)
	if Bare.on:
		menu.add_item("Dev menu", dev_wanted.emit)
	menu.add_item("Settings", _show_settings)
	if _on_map and not Bare.on:
		menu.add_item("Give up the hunt", _ask_give_up)
	if _can_leave:
		menu.add_item("Back to the title" if Bare.on else "Save and leave", left.emit)
	else:
		menu.add_heading("Choose first, then you can save and leave.", 16)
	if _on_map and not Bare.on:
		menu.add_heading("Giving up ends the hunt: all you carry is lost. Leaving keeps it: Continue takes it up again at this stage.", 16)
	_swap(menu)


func _show_settings() -> void:
	_in_settings = true
	_in_controls = false
	var menu := SettingsMenu.new()
	# Cut letters, as when it is opened from the title: one look for both.
	menu.carved = true
	menu.closed.connect(back)
	menu.controls_wanted.connect(_show_controls)
	menu.changed.connect(settings_changed.emit)
	_swap(menu)


## Giving up cannot be undone, so it is asked once more, with the safe answer first.
func _ask_give_up() -> void:
	_in_settings = true
	_in_controls = false
	var menu := MenuList.new()
	menu.carved = true
	menu.add_heading("Give up the hunt?")
	menu.add_heading("All you carry is lost. This cannot be undone.", 16)
	menu.add_item("Keep hunting", back)
	menu.tint(menu.add_item("Give up", gave_up.emit), Palette.DANGER.darkened(0.15), Palette.DANGER)
	_swap(menu)


func _show_controls() -> void:
	_in_controls = true
	var menu := ControlsMenu.new()
	# Cut letters, as when it is opened from the title: one look for both.
	menu.carved = true
	menu.closed.connect(back)
	_swap(menu)


func _swap(page: MenuList) -> void:
	if _page != null:
		_page.queue_free()
	_page = page
	add_child(page)
	# Tall pages move up, so the last row stays on screen.
	page.position = Vector2(size.x / 2.0 - 190.0, minf(170.0, size.y - page.get_combined_minimum_size().y - 24.0))
	page.focus_first()
