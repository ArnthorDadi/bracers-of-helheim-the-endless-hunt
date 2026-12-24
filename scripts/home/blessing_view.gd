class_name BlessingView
extends StationView
## Three gifts side by side, of which he takes one for the rest of the hunt. There is no way out but to choose.

signal chosen(blessing: int)

const CARD := Vector2(352, 300)
const GAP := 32.0

var _cards: Array[Button] = []
var _picked := false


func _init() -> void:
	super()
	_title = "A gift of the gods"
	_line = "Choose one. It is yours until the hunt ends."
	_footer = ""


## `second` for the gift a cursed road adds.
func set_offers(blessings: Array[int], second := false) -> void:
	_picked = false
	_title = "A second gift, for the cursed road" if second else "A gift of the gods"
	for card: Button in _cards:
		card.queue_free()
	_cards.clear()
	for i: int in blessings.size():
		_cards.append(_add_card(blessings[i], Vector2(80 + i * (CARD.x + GAP), 176)))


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


func _add_card(blessing: int, at: Vector2) -> Button:
	var card := Button.new()
	card.position = at
	card.size = CARD
	style_card(card, Blessings.color(blessing))
	card.pressed.connect(func() -> void:
		Sound.play(&"power_up")
		_picked = true
		close()
		chosen.emit(blessing))
	add_child(card)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = Vector2(24, 26)
	text.size = CARD - Vector2(48, 52)
	text.add_theme_font_size_override("normal_font_size", 21)
	text.text = describe(inventory.blessings, blessing)
	card.add_child(text)
	return card


## What a card says: the gift, how it stands with what he carries, and what it leads to.
static func describe(gifts: Blessings, blessing: int) -> String:
	var held := gifts.held(blessing)
	var lines: PackedStringArray = ["[font_size=30][color=#%s]%s[/color][/font_size]" % [Blessings.color(blessing).to_html(false), Blessings.title(blessing)]]
	if Blessings.is_joined(blessing):
		var both := Blessings.parents(blessing)
		lines.append("[font_size=18][color=#%s]Joined gift of %s and %s[/color][/font_size]" % [GOLD.to_html(false), Blessings.title(both[0]), Blessings.title(both[1])])
	if Blessings.is_runed(blessing):
		lines.append("[font_size=18][color=#%s]For a rune on your bracer[/color][/font_size]" % Blessings.color(blessing).to_html(false))
	lines.append("")
	lines.append(Blessings.text(blessing))
	lines.append("")
	if Blessings.is_joined(blessing) or Blessings.is_runed(blessing):
		lines.append("[color=#%s]Given once.[/color]" % QUIET.to_html(false))
	else:
		lines.append("[color=#%s]%s[/color]" % [QUIET.to_html(false), "New to this hunt." if held == 0 else "You carry %d. This adds another." % held])
	# Only the first time: after that the way is already open or already known.
	if held == 0:
		for way: Array in gifts.leads_to(blessing):
			var joined: int = way[0]
			var other: int = way[1]
			if gifts.held(other) > 0:
				lines.append("[font_size=18][color=#%s]Opens %s[/color][/font_size]" % [GOLD.to_html(false), Blessings.title(joined)])
			else:
				lines.append("[font_size=18][color=#%s]With %s, opens %s[/color][/font_size]" % [QUIET.to_html(false), Blessings.title(other), Blessings.title(joined)])
	return "\n".join(lines)
