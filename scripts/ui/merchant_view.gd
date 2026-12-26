class_name MerchantView
extends Control
## A merchant on the hunt's map: no fight. His wares lie in rows, each sold once and for gold; he buys what
## he can pay for and goes on. The merchant buys too: on a page of its own lie the support runes of his
## bracer and his side weapons, each for gold. That is how he is rid of one. Rows as at a rest site.

signal left

const ROW := Vector2(640, 72)
const GAP := 10.0
## Between rows that had to be made lower to fit.
const LOW_GAP := 7.0
## Where the first row stands, and how far above the foot of the screen the last may end.
const TOP := 216.0
const FOOT := 16.0
## No key or click buys sooner than this, in real seconds.
const DEAF := 0.4
const SELL_COLOR := Color(1.0, 0.8, 0.4)

## Each: title, says, price, color, picture, buy (what happens when it is paid for) and sold.
var wares: Array[Dictionary] = []
## What he can sell. Each: title, says, price, color, rune (its picture), sell (does it, and returns the gold) and sold.
var sales: Array[Dictionary] = []
## Whether the page of what he can sell is the one shown.
var selling := false
var _inventory: Inventory
var _cursor := 0
var _opened_at := 0
## When the page was last turned: a second press of the same click or key must not trade on the new page.
var _turned_at := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(inventory: Inventory, p_wares: Array[Dictionary], p_sales: Array[Dictionary] = []) -> void:
	_inventory = inventory
	wares = p_wares
	sales = p_sales
	selling = false
	_cursor = 0
	_opened_at = Time.get_ticks_msec()
	show()
	queue_redraw()


func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= DEAF * 1000.0


## Whether a press trades or turns the page now: not right after the page was turned.
func is_trading() -> bool:
	return is_listening() and Time.get_ticks_msec() - _turned_at >= DEAF * 1000.0


## The rows of the page shown. Buying: every ware, the way to the other page when he has something to
## sell, and the way on. Selling: everything he can sell, and the way back.
func rows() -> int:
	return sales.size() + 1 if selling else wares.size() + int(not sales.is_empty()) + 1


## The row that opens the page of what he can sell, or -1 when he has nothing to sell.
func sell_row() -> int:
	return wares.size() if not selling and not sales.is_empty() else -1


## The last row: the way on, or back from the page of what he can sell.
func go_row() -> int:
	return rows() - 1


func can_buy(row: int) -> bool:
	return not selling and row >= 0 and row < wares.size() and not wares[row].sold and _inventory.gold >= int(wares[row].price)


func can_sell(row: int) -> bool:
	return selling and row >= 0 and row < sales.size() and not sales[row].sold


func handle(event: InputEvent) -> void:
	if not is_listening():
		return
	if event is InputEventMouse:
		for row: int in rows():
			if row_rect(row).has_point((event as InputEventMouse).position):
				if _cursor != row:
					_cursor = row
					Sound.play(&"ui_move")
				if is_trading() and event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					press(row)
				return
		return
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			var next := clampi(_cursor + way, 0, rows() - 1)
			if next != _cursor:
				_cursor = next
				Sound.play(&"ui_move")
			return
	if not is_trading():
		return
	if selling and event.is_action_pressed(&"ui_cancel"):
		press(go_row())
		return
	if event.is_action_pressed(&"ui_accept"):
		press(_cursor)


## A ware's row buys it, a row of his own sells it; the last row goes on, or back to the wares.
func press(row: int) -> void:
	if not visible or row < 0 or row >= rows():
		return
	if selling:
		if row == go_row():
			selling = false
			_turned_at = Time.get_ticks_msec()
			_cursor = sell_row() if sell_row() >= 0 else go_row()
			Sound.play(&"ui_move")
			queue_redraw()
		else:
			sell(row)
	elif row == go_row():
		hide()
		left.emit()
	elif row == sell_row():
		selling = true
		_turned_at = Time.get_ticks_msec()
		# On the way back, not on something to sell: nothing is sold by a key pressed once too often.
		_cursor = go_row()
		Sound.play(&"ui_move")
		queue_redraw()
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


## True when it was his to sell. He is paid by what the row does.
func sell(row: int) -> bool:
	if not can_sell(row):
		return false
	if int((sales[row].sell as Callable).call()) <= 0:
		return false
	sales[row].sold = true
	Sound.play(&"pickup")
	queue_redraw()
	return true


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


## How far one row's top is from the next: as they come while they fit, closer when there are many.
func row_step() -> float:
	return clampf((size.y - TOP - FOOT) / maxi(1, rows()), LOW_GAP + 24.0, ROW.y + GAP)


func row_height() -> float:
	return row_step() - GAP if row_step() >= ROW.y + GAP else minf(ROW.y, row_step() - LOW_GAP)


func row_rect(row: int) -> Rect2:
	return Rect2((size.x - ROW.x) / 2.0, TOP + row * row_step(), ROW.x, row_height())


func _draw() -> void:
	var age := (Time.get_ticks_msec() - _opened_at) / 1000.0
	var fade := minf(1.0, age / 0.15)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.DARK, Palette.DIM_ALPHA * fade))
	var font := get_theme_default_font()
	var title := "Merchant"
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	draw_string(font, Vector2((size.x - width) / 2.0, size.y * 0.17), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(MapOffer.SHOP_COLOR, fade))
	var line := "What you sell is gone for good. Its socket stays open, its place is free." if selling else "No one hunts you here. Buy what you can pay for, then the way goes on."
	var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, Vector2((size.x - line_width) / 2.0, size.y * 0.17 + 40.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(LevelView.QUIET, fade))
	var purse := "%d gold" % _inventory.gold
	var purse_width := font.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	RuneArt.draw_count(self, &"coin", purse, Vector2((size.x - purse_width) / 2.0 - 12.0, size.y * 0.17 + 72.0), 20, Color(Loot.GOLD_COLOR, fade), 4)
	var height := row_height()
	# Lower rows say it all in one line.
	var low := height < 60.0
	for row: int in rows():
		var rect := row_rect(row)
		var marked := row == _cursor and is_listening()
		var plain := row == go_row() or row == sell_row()
		if plain:
			var color := SELL_COLOR if row == sell_row() else MapOffer.SHOP_COLOR
			_draw_frame(rect, color, 1.0, marked, fade)
			var words := "Sell a support rune or a side weapon" if row == sell_row() else "Back to his wares" if selling else "Go on"
			var words_width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if not low else 18).x
			draw_string(font, Vector2(rect.get_center().x - words_width / 2.0, rect.get_center().y + 8.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if not low else 18, Color(color, fade))
			continue
		var ware := sales[row] if selling else wares[row]
		var open := can_sell(row) if selling else can_buy(row)
		var dim := 1.0 if open else 0.4
		var color: Color = ware.color
		_draw_frame(rect, color, dim, marked, fade)
		var mark := Rect2(rect.position, Vector2(height, height))
		draw_rect(mark, Color(color, fade * 0.16 * dim))
		var picture := Rect2(mark.get_center() - Vector2.ONE * minf(20.0, height * 0.32), Vector2.ONE * minf(40.0, height * 0.64))
		if selling:
			ItemArt.draw_rune(self, picture, ware.rune as Rune)
			# The rune's picture has no fade of its own: the panel's colour over it dims it with its row.
			draw_rect(picture, Color(LevelView.PANEL, 1.0 - fade * dim))
		else:
			draw_texture_rect(RuneArt.picture(ware.picture, color), picture, false, Color(1, 1, 1, fade * dim))
		var price := "Sold" if ware.sold else "+ %d gold" % int(ware.price) if selling else "%d gold" % int(ware.price)
		var price_color := Palette.DIMMED if ware.sold else Loot.GOLD_COLOR if open else Palette.WORSE
		var price_width := font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2(rect.end.x - price_width - 18.0, rect.get_center().y + 7.0), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(price_color, fade))
		var left := mark.end.x + 18.0
		if low:
			var name_width := font.get_string_size(ware.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string(font, Vector2(left, rect.get_center().y + 6.0), ware.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(color, fade * dim))
			draw_string(font, Vector2(left + name_width + 14.0, rect.get_center().y + 5.0), ware.says, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - left - name_width - price_width - 50.0, 14, Color(1, 1, 1, fade * dim * 0.9))
		else:
			draw_string(font, Vector2(left, rect.position.y + height * 0.4), ware.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(color, fade * dim))
			draw_string(font, Vector2(left, rect.position.y + height * 0.75), ware.says, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - mark.end.x - 150.0, 15, Color(1, 1, 1, fade * dim))
	# Last, over its neighbours: low rows stand closer than the cursor's outline is wide.
	if is_listening() and _cursor < rows():
		draw_rect(row_rect(_cursor).grow(minf(7.0, row_step() - height - 1.0)), Color(1, 1, 1, 0.8), false, 2.0)


func _draw_frame(rect: Rect2, color: Color, dim: float, marked: bool, fade: float) -> void:
	Paper.sheet(self, rect, fade)
	draw_rect(rect, Color(LevelView.PANEL, fade))
	draw_rect(rect, Color(color, fade * dim * (1.0 if marked else 0.55)), false, 4.0 if marked else 2.0)
