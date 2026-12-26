class_name ForgeView
extends ChoiceScreen
## Sells embers for gold. No socket is sold: one opens with each support rune he takes.
## Beside the rows stands the bracer he wears, its sockets and its grade.

const WIDTH := 620.0
## The bracer's picture, in the content box, and the frame around it.
const ART := Rect2(820, 24, 220, 220)
const ART_EDGE := 20.0
## From one grade's letter to the next.
const GRADE_STEP := 40.0

var inventory: Inventory
## A row for each orb the forge sells, in Orb.USED's order.
var _rows: Array[CarvedButton] = []
var _done := CarvedButton.new("Done")


func _init() -> void:
	super()
	heading = "Forge"
	# He walked up and asked: nothing to guard against.
	deaf = 0.0
	for kind: Orb.Kind in Orb.USED:
		var row := CarvedButton.new(buy_words(kind))
		row.custom_minimum_size.x = WIDTH
		row.trailing_color = Palette.GOLD
		row.chosen.connect(_buy.bind(kind))
		_rows.append(row)
		add_button(row)
	_done.chosen.connect(close)
	add_button(_done)
	start = Orb.USED.size()


## What the row that sells this orb says.
static func buy_words(kind: Orb.Kind) -> String:
	return "Buy an ember" if kind == Orb.Kind.EMBER else "Buy %s" % Orb.PLURALS[kind]


## Opens on Done, as every station does: Enter held from the walk buys nothing.
func open() -> void:
	_refresh()
	super()


## Makes the rows and the purse say what the inventory holds now.
func _refresh() -> void:
	line = line_words(inventory.bracer)
	clear_purse()
	for kind: Orb.Kind in Orb.USED:
		var orb := inventory.find_orb(kind)
		add_purse(Orb.PICTURES[kind], "%d %s" % [0 if orb == null else orb.count, Orb.PLURALS[kind]], Orb.COLORS[kind])
	add_purse(&"coin", "%d gold" % inventory.gold, Palette.GOLD)
	for i: int in Orb.USED.size():
		var price: int = Inventory.ORB_PRICES[Orb.USED[i]]
		_rows[i].trailing = "%d gold" % price
		_rows[i].locked = locked_text(price, inventory.gold)
	queue_redraw()


## What the forge says of the bracer he wears.
static func line_words(bracer: Bracer) -> String:
	if bracer.is_asleep():
		return "Your bracer sleeps: the first boss to fall wakes it."
	if bracer.socket_count >= Bracer.MAX_SOCKETS:
		return "Your bracer has every socket."
	return "A socket opens with each support rune you take on a hunt."


## Why he cannot buy, or nothing when he can.
static func locked_text(price: int, gold: int) -> String:
	return "%d, need %d more" % [price, price - gold] if gold < price else ""


func _buy(kind: Orb.Kind) -> void:
	if inventory.buy_orb(kind):
		Sound.play(&"equip")
	_refresh()


func _draw() -> void:
	super()
	if inventory == null:
		return
	var bracer := inventory.bracer
	var art := Rect2(content.position + ART.position, ART.size)
	draw_rect(art.grow(ART_EDGE), Palette.PANEL)
	draw_rect(art.grow(ART_EDGE), Palette.BORDER, false, 3.0)
	ItemArt.draw_bracer(self, art, bracer)
	_centered(art, bracer.title, art.end.y + ART_EDGE + 36.0, TypeScale.LEAD, bracer.color())
	_centered(art, "%d of %d sockets" % [bracer.socket_count, Bracer.MAX_SOCKETS], art.end.y + ART_EDGE + 64.0, TypeScale.BODY, Palette.QUIET)
	_draw_grades(art, bracer, art.end.y + ART_EDGE + 102.0)


## Every grade in a row, the one it has lit: what more sockets are for.
func _draw_grades(art: Rect2, bracer: Bracer, y: float) -> void:
	if bracer.grade() < 0:
		return
	var from := art.get_center().x - GRADE_STEP * (Bracer.GRADES.size() - 1) / 2.0
	for i: int in Bracer.GRADES.size():
		var lit := i == bracer.grade()
		var color := Bracer.GRADE_COLORS[i] if lit else Palette.DIMMED
		var at := Vector2(from + GRADE_STEP * i, y)
		var font_size := TypeScale.LEAD if lit else TypeScale.LIST
		if lit:
			draw_rect(Rect2(at - Vector2(15, 22), Vector2(30, 30)), color, false, 2.0)
		TitleCard.draw_text(self, Bracer.GRADES[i], at - Vector2(TitleCard.width_of(Bracer.GRADES[i], font_size) / 2.0, 0), font_size, color, TypeScale.outline_of(font_size))


func _centered(art: Rect2, text: String, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(self, text, Vector2(art.get_center().x - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, TypeScale.outline_of(font_size))
