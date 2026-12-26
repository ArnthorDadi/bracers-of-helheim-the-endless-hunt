class_name OmenView
extends ChoiceScreen
## An omen on the hunt's map: no fight. Something waits by the road and he chooses what to do with it, each
## choice a trade; then the way goes on. As many cards as the omen has choices. He must choose: the last is
## always to walk on.

## Each: title, says, color, picture, and can (false where he cannot pay what it asks).
var cards: Array[Dictionary] = []


func _init() -> void:
	super()
	closable = false
	# Before anyone else hears of the choice, so what they open stands over nothing.
	chosen.connect(func(_card: int) -> void: close())


func open_for(omen: Dictionary) -> void:
	heading = omen.title
	line = omen.line
	cards.assign(omen.cards)
	clear()
	for one: Dictionary in cards:
		var shown := ChoiceCard.new()
		shown.title = one.title
		shown.body = one.says
		shown.color = one.color
		shown.picture = RuneArt.picture(one.picture, one.color)
		shown.locked = "" if one.can else "You cannot pay this"
		add_card(shown)
	open_anew()


## False, and nothing happens, where he cannot pay what the card asks.
func take(number: int) -> bool:
	if not visible or number < 0 or number >= cards.size() or not cards[number].can:
		return false
	card(number).pressed.emit()
	return true
