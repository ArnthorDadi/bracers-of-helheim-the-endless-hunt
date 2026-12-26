class_name WellView
extends ChoiceScreen
## Mimir's well: souls for boons that outlast every hunt. A row a boon: its name, how far it is and what a rank
## gives, and at the end what the next rank costs, or why he cannot have it.

const SOUL := Palette.SOUL
const WIDTH := 860.0
## Where what a boon gives begins, right of the longest name.
const GIVES_AT := 250.0

var inventory: Inventory
var _rows: Array[CarvedButton] = []
var _done := CarvedButton.new("Done")


func _init() -> void:
	super()
	heading = "Mimir's well"
	line = "The souls of the bosses you fell buy what no fall can take from you."
	# He walked up and asked: nothing to guard against.
	deaf = 0.0
	for boon: int in Boons.COUNT:
		var row := CarvedButton.new(Boons.ALL[boon][0])
		row.custom_minimum_size.x = WIDTH
		row.note_at = GIVES_AT
		row.trailing_color = SOUL
		row.chosen.connect(_buy.bind(boon))
		_rows.append(row)
		add_button(row)
	_done.chosen.connect(close)
	add_button(_done)
	start = Boons.COUNT


## Opens on Done, as every station does: Enter held from the walk buys nothing.
func open() -> void:
	_refresh()
	super()


## Makes every row say what the inventory holds now.
func _refresh() -> void:
	clear_purse()
	add_purse(&"soul", "%d %s" % [inventory.souls, "soul" if inventory.souls == 1 else "souls"], SOUL)
	for boon: int in Boons.COUNT:
		var row := _rows[boon]
		var price := inventory.boons.cost(boon)
		row.note = gives_text(boon)
		row.trailing = "%d %s" % [price, "soul" if price == 1 else "souls"] if price > 0 else ""
		row.locked = locked_text(boon)
		# What he has in full stays bright: it is his, not out of reach.
		row.locked_color = Color(SOUL, 0.8) if price == 0 else Palette.DIMMED


## How far a boon is and what a rank gives, and what he has of it once that is more than one rank.
func gives_text(boon: int) -> String:
	var rank: int = inventory.boons.ranks[boon]
	var gives: String = Boons.ALL[boon][1]
	if rank >= 2 and StatMod.times(gives, rank) != "":
		gives += ", you have %s" % StatMod.times(gives, rank)
	return "%d of %d   %s" % [rank, Boons.most(boon), gives]


## Why he cannot buy the next rank, or nothing when he can.
func locked_text(boon: int) -> String:
	var price := inventory.boons.cost(boon)
	if price == 0:
		return "Full"
	if inventory.souls < price:
		var short := price - inventory.souls
		return "%d, need %d more" % [price, short]
	return ""


func _buy(boon: int) -> void:
	if inventory.buy_boon(boon):
		Sound.play(&"equip")
	_refresh()
