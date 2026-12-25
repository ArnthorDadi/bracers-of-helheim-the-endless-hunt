class_name MerchantView
extends Control
## A merchant on the hunt's map: no fight. His wares lie in rows, each sold once and for gold; he buys what
## he can pay for and goes on. Rows as at a rest site.

signal left

const ROW := Vector2(640, 72)
const GAP := 10.0
## No key or click buys sooner than this, in real seconds.
const DEAF := 0.4

## Each: title, says, price, color, picture, buy (what happens when it is paid for) and sold.
var wares: Array[Dictionary] = []
var _inventory: Inventory
var _cursor := 0
var _opened_at := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(inventory: Inventory, p_wares: Array[Dictionary]) -> void:
	_inventory = inventory
	wares = p_wares
	_cursor = 0
	_opened_at = Time.get_ticks_msec()
	show()
	queue_redraw()


func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= DEAF * 1000.0


## The rows: every ware, and under them the way on.
func rows() -> int:
	return wares.size() + 1


func can_buy(row: int) -> bool:
	return row >= 0 and row < wares.size() and not wares[row].sold and _inventory.gold >= int(wares[row].price)


func handle(event: InputEvent) -> void:
	if not is_listening():
		return
	if event is InputEventMouse:
		for row: int in rows():
			if row_rect(row).has_point((event as InputEventMouse).position):
				if _cursor != row:
					_cursor = row
					Sound.play(&"ui_move")
				if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					press(row)
		return
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			var next := clampi(_cursor + way, 0, rows() - 1)
			if next != _cursor:
				_cursor = next
				Sound.play(&"ui_move")
			return
	if event.is_action_pressed(&"ui_accept"):
		press(_cursor)


## A ware's row buys it; the last row goes on.
func press(row: int) -> void:
	if not visible:
		return
	if row == wares.size():
		hide()
		left.emit()
	else:
		buy(row)


## True when it was his to buy and he could pay.
func buy(row: int) -> bool:
	if not can_buy(row) or not _inventory.spend_gold(int(wares[row].price)):
		return false
	wares[row].sold = true
	(wares[row].buy as Callable).call()
	Sound.play(&"equip")
	queue_redraw()
	return true


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func row_rect(row: int) -> Rect2:
	return Rect2((size.x - ROW.x) / 2.0, size.y * 0.3 + row * (ROW.y + GAP), ROW.x, ROW.y)


func _draw() -> void:
	var age := (Time.get_ticks_msec() - _opened_at) / 1000.0
	var fade := minf(1.0, age / 0.15)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, 0.78 * fade))
	var font := get_theme_default_font()
	var title := "Merchant"
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	draw_string(font, Vector2((size.x - width) / 2.0, size.y * 0.17), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(MapOffer.SHOP_COLOR, fade))
	var line := "No one hunts you here. Buy what you can pay for, then the way goes on."
	var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, Vector2((size.x - line_width) / 2.0, size.y * 0.17 + 40.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(LevelView.QUIET, fade))
	var purse := "%d gold" % _inventory.gold
	var purse_width := font.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	RuneArt.draw_count(self, &"coin", purse, Vector2((size.x - purse_width) / 2.0 - 12.0, size.y * 0.17 + 72.0), 20, Color(Loot.GOLD_COLOR, fade), 4)
	for row: int in rows():
		var rect := row_rect(row)
		var marked := row == _cursor and is_listening()
		var going := row == wares.size()
		var color: Color = MapOffer.SHOP_COLOR if going else wares[row].color
		var dim := 1.0 if going or can_buy(row) else 0.4
		Paper.sheet(self, rect, fade)
		draw_rect(rect, Color(LevelView.PANEL, fade))
		draw_rect(rect, Color(color, fade * dim * (1.0 if marked else 0.55)), false, 4.0 if marked else 2.0)
		if marked:
			draw_rect(rect.grow(7.0), Color(1, 1, 1, 0.8), false, 2.0)
		if going:
			var words := "Go on"
			var words_width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string(font, Vector2(rect.get_center().x - words_width / 2.0, rect.get_center().y + 8.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(color, fade))
			continue
		var ware := wares[row]
		var mark := Rect2(rect.position, Vector2(ROW.y, ROW.y))
		draw_rect(mark, Color(color, fade * 0.16 * dim))
		draw_texture_rect(RuneArt.picture(ware.picture, color), Rect2(mark.get_center() - Vector2(20, 20), Vector2(40, 40)), false, Color(1, 1, 1, fade * dim))
		draw_string(font, Vector2(mark.end.x + 18.0, rect.position.y + 29.0), ware.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(color, fade * dim))
		draw_string(font, Vector2(mark.end.x + 18.0, rect.position.y + 54.0), ware.says, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - mark.end.x - 150.0, 15, Color(1, 1, 1, fade * dim))
		var price := "Sold" if ware.sold else "%d gold" % int(ware.price)
		var price_color := LevelView.QUIET if ware.sold else Loot.GOLD_COLOR if can_buy(row) else Color(1.0, 0.45, 0.4)
		var price_width := font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2(rect.end.x - price_width - 18.0, rect.get_center().y + 7.0), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(price_color, fade))
