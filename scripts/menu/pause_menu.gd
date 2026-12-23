class_name PauseMenu
extends Control
## Shown with Esc during a map. The owner pauses the game while this is open.

signal resumed
signal left
signal settings_changed

var _page: MenuList
var _in_settings := false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.78))


func open() -> void:
	visible = true
	_show_list()


## One step back: from settings to the list, from the list to the game.
func back() -> void:
	if _in_settings:
		_show_list()
	else:
		visible = false
		resumed.emit()


func _show_list() -> void:
	_in_settings = false
	var menu := MenuList.new()
	menu.add_heading("Paused")
	menu.add_item("Back to the hunt", back)
	menu.add_item("Settings", _show_settings)
	menu.add_item("Save and leave", left.emit)
	menu.add_heading("Leaving ends this map. Your loot and depth are kept.", 16)
	_swap(menu)


func _show_settings() -> void:
	_in_settings = true
	var menu := SettingsMenu.new()
	menu.closed.connect(back)
	menu.changed.connect(settings_changed.emit)
	_swap(menu)


func _swap(page: MenuList) -> void:
	if _page != null:
		_page.queue_free()
	_page = page
	page.position = Vector2(size.x / 2.0 - 190.0, 170.0)
	add_child(page)
	page.focus_first()
