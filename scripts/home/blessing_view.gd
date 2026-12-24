class_name BlessingView
extends StationView
## Three gifts side by side, of which he takes one for the rest of the hunt. There is no way out but to choose.

signal chosen(blessing: int)

const CARD := Vector2(352, 300)
const GAP := 32.0
const BARGAIN := Color(1.0, 0.45, 0.35)
## Size of the line that says which joined gift a card leads to.
const WAY_SIZE := 15

var _cards: Array[Button] = []
var _picked := false
## The card that is Hel's bargain, or -1, and whether he took it.
var _bargain := -1
var bargained := false
## The card the Norns smiled on, or -1, and whether he took it.
var _lucky := -1
var lucked := false


func _init() -> void:
	super()
	_title = "A gift of the gods"
	_line = "Choose one. It is yours until the hunt ends."
	_footer = ""


## `second` for the gift a cursed road adds.
## `bargain` is the card that comes twice for a price, or -1.
func set_offers(blessings: Array[int], second := false, bargain := -1, lucky := -1) -> void:
	_picked = false
	_bargain = bargain
	bargained = false
	_lucky = lucky
	lucked = false
	_title = "A second gift, for the cursed road" if second else "A gift of the gods"
	_line = "Choose one. It is yours until the hunt ends." if bargain < 0 else "Choose one. The last is Hel's bargain: more, at a price."
	# Whose gifts these are and why, where there is something to say: his first of the hunt, and Hel's hand in it.
	if bargain >= 0:
		_line = "%s %s" % [Lore.WHY_HEL, _line]
	elif not second and inventory != null and inventory.blessings.taken.is_empty():
		_line = "%s %s" % [Lore.WHY_GODS, _line]
	if lucky >= 0:
		_title = "The Norns smile on you"
		_line = "Choose one. A rare thing: one of them is given twice, freely."
	for card: Button in _cards:
		card.queue_free()
	_cards.clear()
	for i: int in blessings.size():
		_cards.append(_add_card(blessings[i], Vector2(80 + i * (CARD.x + GAP), 176), i == bargain, i == lucky))


func open() -> void:
	super()
	_cards[0].grab_focus()


## Esc closes any station, but here it would throw the gift away.
func close() -> void:
	if _picked:
		super()


func _draw() -> void:
	super()
	if inventory.blessings.taken.is_empty():
		return
	# What he already carries, so a choice can build on it.
	TitleCard.draw_text(self, "You carry", Vector2(80, 520), 18, GOLD, 4)
	var at := Vector2(80, 548)
	for blessing: int in Blessings.ALL.size():
		var held := inventory.blessings.held(blessing)
		if held == 0:
			continue
		var words := Blessings.title(blessing) if held == 1 else "%s x%d" % [Blessings.title(blessing), held]
		if at.x + TitleCard.width_of(words, 17) > size.x - 80:
			at = Vector2(80, at.y + 26)
		TitleCard.draw_text(self, words, at, 17, Blessings.color(blessing), 4)
		at.x += TitleCard.width_of(words, 17) + 28


func _add_card(blessing: int, at: Vector2, bargain := false, lucky := false) -> Button:
	var card := Button.new()
	card.position = at
	card.size = CARD
	style_card(card, BARGAIN if bargain else (GOLD if lucky else Blessings.color(blessing)))
	card.pressed.connect(func() -> void:
		Sound.play(&"power_up")
		_picked = true
		bargained = bargain
		lucked = lucky
		close()
		chosen.emit(blessing))
	add_child(card)
	if lucky:
		Flourish.glint(card, Color(GOLD, 0.7), 110.0)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = Vector2(24, 26)
	text.size = CARD - Vector2(48, 52)
	text.add_theme_font_size_override("normal_font_size", 21)
	text.text = describe(inventory.blessings, blessing, bargain, lucky, Blessings.is_joined(blessing) and not inventory.found.has(blessing))
	card.add_child(text)
	return card


## What a card says: the gift, how it stands with what he carries, and what it leads to.
static func describe(gifts: Blessings, blessing: int, bargain := false, lucky := false, unfound := false) -> String:
	var held := gifts.held(blessing)
	var lines: PackedStringArray = ["[font_size=30][color=#%s]%s[/color][/font_size]" % [Blessings.color(blessing).to_html(false), Blessings.title(blessing)]]
	if lucky:
		lines.append("[font_size=18][color=#%s]The Norns smile: given twice, freely[/color][/font_size]" % GOLD.to_html(false))
	if bargain:
		lines.append("[font_size=18][color=#%s]Hel's bargain: given twice, for %d%% of your health[/color][/font_size]" % [BARGAIN.to_html(false), roundi(Blessings.BARGAIN_PRICE * 100.0)])
	if Blessings.is_joined(blessing):
		var both := Blessings.parents(blessing)
		lines.append("[font_size=18][color=#%s]Joined gift of %s and %s[/color][/font_size]" % [GOLD.to_html(false), Blessings.title(both[0]), Blessings.title(both[1])])
	if Blessings.is_runed(blessing):
		lines.append("[font_size=18][color=#%s]For a rune on your bracer[/color][/font_size]" % Blessings.color(blessing).to_html(false))
	lines.append("")
	if bargain or lucky:
		# The sum of both, in the colour of the line above that says "given twice": nobody has to double it
		# in his head while weighing the price. In place of the plain words, for the card has no line to spare.
		var sum := Blessings.twice_text(blessing)
		var first := sum.get_slice(". ", 0)
		lines.append("[color=#%s]%s[/color]%s" % [(BARGAIN if bargain else GOLD).to_html(false), first, sum.substr(first.length())])
	else:
		lines.append(Blessings.text(blessing))
	lines.append("")
	if Blessings.is_joined(blessing) or Blessings.is_runed(blessing):
		# A joined gift he has never held on any hunt says that instead, one more for the tally: the card has
		# no room for both, and "given once" matters less than "new".
		lines.append("[color=#%s]%s[/color]" % [(GOLD if unfound else QUIET).to_html(false), "Never held before." if unfound else "Given once."])
	else:
		var adds := "two more" if bargain or lucky else "another"
		lines.append("[color=#%s]%s[/color]" % [QUIET.to_html(false), "New to this hunt." if held == 0 else "You carry %d. This adds %s." % [held, adds]])
	# Only the first time: after that the way is already open or already known.
	if held == 0:
		for way: Array in gifts.leads_to(blessing):
			var joined: int = way[0]
			var other: int = way[1]
			if gifts.held(other) > 0:
				lines.append("[font_size=18][color=#%s]Opens %s[/color][/font_size]" % [GOLD.to_html(false), Blessings.title(joined)])
			else:
				# Short and small enough for one line each: Thor's Fury leads two ways, and two wrapped lines ran off the card.
				lines.append("[font_size=%d][color=#%s]With %s: %s[/color][/font_size]" % [WAY_SIZE, QUIET.to_html(false), Blessings.title(other), Blessings.title(joined)])
	return "\n".join(lines)
