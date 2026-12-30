class_name LevelView
extends ChoiceScreen
## A level reached: the fight stands still and he chooses one of three small rises, dealt side by side as
## collectable cards that tilt under the mouse. Under them
## stand two buttons: one deals the cards anew, a few times a hunt, and one lets the level pass for a little exp.
## He must choose: Esc opens the pause menu over it.

signal rise_chosen(rise: int)

## A fist, a hide, an eye, the wind, a boot, a drop of blood, an anvil and a widening ring, in the order of Growth.RISES.
const RISE_PICTURES: Array[StringName] = [&"rage", &"relic_hide", &"eye", &"gale", &"relic_boot", &"oath", &"relic_anvil", &"reach"]
const QUIET := Palette.QUIET
## A little larger than a hoard's: nothing stands beside them here.
const CARD := Vector2(268, 380)
const BUTTON_WIDE := 520.0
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
	in_row = true
	# The middle card.
	start = 1
	chosen.connect(take)
	_reroll.chosen.connect(_deal_again)
	_skip.chosen.connect(func() -> void:
		close()
		rise_chosen.emit(Growth.SKIP))
	for button: CarvedButton in [_reroll, _skip]:
		button.custom_minimum_size.x = BUTTON_WIDE
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
		add_card(DealtCard.new(CARD))
	for i: int in _offers.size():
		var rise := _offers[i]
		var shown := card(i) as DealtCard
		var side := Growth.side_rune(rise)
		var rarity := Growth.tier(rise)
		shown.title = Growth.title(rise)
		shown.body = _growth.words(rise)
		shown.color = Growth.color(rise)
		shown.held = held_text(rise, _growth.held(rise), _growth.worth(rise))
		# A side weapon shows its rune, a rise the picture of what it is called.
		shown.picture = RuneArt.texture(side) if side != null else RuneArt.picture(RISE_PICTURES[Growth.kind(rise)], shown.color)
		# A rise rarer than common says so under its picture, and the ground behind it shows it.
		shown.rank = rarity if side == null else 0
		shown.suit = DealtCard.Suit.WEAPON if side != null else DealtCard.Suit.RISE
		var keeping := Growth.kept(rise)
		shown.kept = Keeping.look(keeping)
		shown.note = Keeping.named(keeping, "Side weapon" if side != null else String(Growth.TIERS[0][0]))
		shown.tag = Keeping.named(keeping, String(Growth.TIERS[rarity][0])) if side == null and rarity > 0 else ""
		shown.tag_color = Growth.TIERS[rarity][2]
	var left := _growth.rerolls_left()
	_reroll.trailing = "%d left this hunt" % left if left > 0 else ""
	_reroll.locked = "" if left > 0 else "None left this hunt"
	_skip.trailing = "+%d exp, no rise" % _growth.skip_xp()


## The foot of a card: what he has of this rise now and what choosing it makes it, in the rise's own number ("Now +6, with this +12.").
static func held_text(rise: int, held: int, worth := -1.0) -> String:
	if Growth.is_side(rise):
		return "New side weapon." if held == 0 else "Now level %d, with this level %d. Highest: %d." % [held, held + 1, Growth.side_most()]
	if held == 0:
		return "New to this hunt."
	var words: String = Growth.says(rise)
	if StatMod.times(words, held) == "":
		return "Chosen %d time%s." % [held, "" if held == 1 else "s"]
	var has := float(held) if worth < 0.0 else worth
	return "Now %s, with this %s." % [StatMod.times(words, has), StatMod.times(words, has + Growth.tier_times(rise))]
