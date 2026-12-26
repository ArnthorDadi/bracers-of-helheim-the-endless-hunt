class_name LevelView
extends ChoiceScreen
## A level reached: the fight stands still and he chooses one of three small rises, dealt as cards. Under them
## stand two buttons: one deals the cards anew, a few times a hunt, and one lets the level pass for a little exp.
## He must choose: Esc opens the pause menu over it.

signal rise_chosen(rise: int)

const QUIET := Palette.QUIET
## The stops under the three cards, for `cursor` and `press`.
const REROLL := Growth.OFFERED
const SKIP := Growth.OFFERED + 1

var _growth: Growth
var _offers: Array[int] = []
var _reroll := CarvedButton.new("Deal again")
var _skip := CarvedButton.new("Skip")


func _init() -> void:
	super()
	closable = false
	line = "Choose one. It is yours until the hunt ends."
	# The middle card, as when they were dealt side by side.
	start = 1
	chosen.connect(take)
	_reroll.chosen.connect(_deal_again)
	_skip.chosen.connect(func() -> void:
		close()
		rise_chosen.emit(Growth.SKIP))
	for button: CarvedButton in [_reroll, _skip]:
		button.custom_minimum_size.x = ChoiceCard.SIZE.x
		add_button(button)


func open_for(growth: Growth) -> void:
	_growth = growth
	_offers = growth.offer()
	heading = "Level %d" % growth.level()
	_fill()
	open()


func offers() -> Array[int]:
	return _offers


func take(card: int) -> void:
	if not visible or card < 0 or card >= _offers.size():
		return
	close()
	rise_chosen.emit(_offers[card])


## Deals the cards anew while he has rerolls. He asked for it, so it can be answered at once.
func _deal_again() -> void:
	if not _growth.reroll():
		return
	_offers = _growth.offer()
	_fill()
	deal(false)
	cursor = REROLL


## Makes the cards and the buttons say what is offered now.
func _fill() -> void:
	while count() - 2 < _offers.size():
		add_card(ChoiceCard.new())
	for i: int in _offers.size():
		var rise := _offers[i]
		var shown := card(i)
		var side := Growth.side_rune(rise)
		var rarity := Growth.tier(rise)
		shown.title = Growth.title(rise)
		shown.body = _growth.words(rise)
		shown.color = Growth.color(rise)
		shown.held = held_text(rise, _growth.held(rise), _growth.worth(rise))
		# A side weapon shows its rune's picture where a rise shows its arrow.
		shown.picture = RuneArt.texture(side) if side != null else null
		shown.draw_picture = Callable() if side != null else _draw_arrow
		# A rise rarer than common says so beside its name.
		shown.tag = String(Growth.TIERS[rarity][0]) if side == null and rarity > 0 else ""
		shown.tag_color = Growth.TIERS[rarity][2]
	var left := _growth.rerolls_left()
	_reroll.trailing = "%d left this hunt" % left if left > 0 else ""
	_reroll.locked = "" if left > 0 else "None left this hunt"
	_skip.trailing = "+%d exp, no rise" % _growth.skip_xp()


## A rise's mark: an arrow up, in the rise's own colour.
func _draw_arrow(on: ChoiceCard, middle: Vector2, color: Color) -> void:
	on.draw_colored_polygon([middle + Vector2(0, -22), middle + Vector2(20, 2), middle + Vector2(8, 2), middle + Vector2(8, 22), middle + Vector2(-8, 22), middle + Vector2(-8, 2), middle + Vector2(-20, 2)], color)


## The foot of a card: what he has of this rise now and what choosing it makes it, in the rise's own number ("Now +6, with this +12.").
static func held_text(rise: int, held: int, worth := -1.0) -> String:
	if Growth.is_side(rise):
		return "New side weapon." if held == 0 else "Now level %d, with this level %d. Highest: %d." % [held, held + 1, Growth.SIDE_MOST]
	if held == 0:
		return "New to this hunt."
	var words: String = Growth.RISES[Growth.kind(rise)][1]
	if StatMod.times(words, held) == "":
		return "Chosen %d time%s." % [held, "" if held == 1 else "s"]
	var has := float(held) if worth < 0.0 else worth
	return "Now %s, with this %s." % [StatMod.times(words, has), StatMod.times(words, has + Growth.tier_times(rise))]
