class_name MerchantView
extends ChoiceScreen
## A merchant on the hunt's map: no fight. His wares lie as cards, each sold once and for gold; he buys what
## he can pay for and goes on. The merchant buys too: on a page of its own lie the support runes of his
## bracer and his side weapons, each for gold. That is how he is rid of one.

signal left

const WIDTH := 1120.0
## More cards than this on a page stand as low cards, a line each, so the buttons under them fit.
const WHOLE_CARDS := 4
const SELL_COLOR := Color(1.0, 0.8, 0.4)

## Each: title, says, price, color, picture, buy (what happens when it is paid for) and sold.
var wares: Array[Dictionary] = []
## What he can sell. Each: title, says, price, color, rune (its picture), sell (does it, and returns the gold) and sold.
var sales: Array[Dictionary] = []
## Whether the page of what he can sell is the one shown.
var selling := false
var _inventory: Inventory


func _init() -> void:
	super()
	closable = false
	heading = "Merchant"
	chosen.connect(_trade)


func open_for(inventory: Inventory, p_wares: Array[Dictionary], p_sales: Array[Dictionary] = []) -> void:
	_inventory = inventory
	wares = p_wares
	sales = p_sales
	selling = false
	_fill(0)
	open_anew()


## Esc takes the way out that is on the screen: back to the wares from what he can sell, and on from the wares.
func back() -> bool:
	if not visible:
		return false
	UiSound.back()
	if selling:
		_turn(false)
	else:
		_go()
	return true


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


func row_rect(row: int) -> Rect2:
	return card_rect(row)


func can_buy(row: int) -> bool:
	return not selling and row >= 0 and row < wares.size() and not wares[row].sold and _inventory.gold >= int(wares[row].price)


func can_sell(row: int) -> bool:
	return selling and row >= 0 and row < sales.size() and not sales[row].sold


## True when it was his to buy and he could pay.
func buy(row: int) -> bool:
	if not can_buy(row) or not _inventory.spend_gold(int(wares[row].price)):
		return false
	wares[row].sold = true
	(wares[row].buy as Callable).call()
	Sound.play(&"equip")
	_refresh()
	return true


## True when it was his to sell. He is paid by what the row does.
func sell(row: int) -> bool:
	if not can_sell(row):
		return false
	if int((sales[row].sell as Callable).call()) <= 0:
		return false
	sales[row].sold = true
	Sound.play(&"pickup")
	_refresh()
	return true


func _trade(row: int) -> void:
	if selling:
		sell(row)
	else:
		buy(row)


## To the page of what he can sell, or back to the wares. The new page waits a moment: a key pressed once too
## often must not trade on it.
func _turn(to_selling: bool) -> void:
	selling = to_selling
	# On the way back, not on something to sell; and back on the row he came through.
	_fill(sales.size() if selling else wares.size())
	deal()


func _go() -> void:
	close()
	left.emit()


## Lays out the page shown, with the mark to start on `marked`.
func _fill(marked: int) -> void:
	clear()
	# Esc goes back from what he can sell, and on from the wares.
	hint = BACK_HINT if selling else "Esc  go on"
	line = "What you sell is gone for good. Its socket stays open, its place is free." if selling else "No one hunts you here. Buy what you can pay for, then the way goes on."
	var page := sales if selling else wares
	for ware: Dictionary in page:
		var shown := ChoiceCard.new()
		shown.custom_minimum_size.x = WIDTH
		shown.low = page.size() > WHOLE_CARDS
		shown.title = ware.title
		shown.body = ware.says
		shown.color = ware.color
		if selling:
			var rune: Rune = ware.rune
			shown.draw_picture = func(on: ChoiceCard, middle: Vector2, _color: Color) -> void:
				var side := minf(48.0, on.size.y - 12.0)
				ItemArt.draw_rune(on, Rect2(middle - Vector2(side, side) / 2.0, Vector2(side, side)), rune)
		else:
			shown.picture = RuneArt.picture(ware.picture, ware.color)
		add_card(shown)
	if not selling and not sales.is_empty():
		var sell_page := CarvedButton.new("Sell")
		sell_page.trailing = "a support rune or a side weapon"
		sell_page.trailing_color = SELL_COLOR
		sell_page.custom_minimum_size.x = WIDTH
		sell_page.chosen.connect(_turn.bind(true))
		add_button(sell_page)
	var go := CarvedButton.new("Back to his wares" if selling else "Go on")
	go.custom_minimum_size.x = WIDTH
	if selling:
		go.chosen.connect(_turn.bind(false))
	else:
		go.chosen.connect(_go)
	add_button(go)
	start = marked
	_refresh()


## Makes every card say what is true now: what is sold, and what his gold still reaches.
func _refresh() -> void:
	clear_purse()
	add_purse(&"coin", "%d gold" % _inventory.gold, Palette.GOLD)
	var page := sales if selling else wares
	for row: int in mini(page.size(), count()):
		var shown := card(row)
		var price := int(page[row].price)
		shown.cost = "+ %d gold" % price if selling else "%d gold" % price
		shown.sold = page[row].sold
		shown.locked = "" if selling or page[row].sold or _inventory.gold >= price else "You lack %d gold" % (price - _inventory.gold)
