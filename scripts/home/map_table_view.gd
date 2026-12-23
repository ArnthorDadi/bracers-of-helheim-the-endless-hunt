class_name MapTableView
extends StationView
## Three maps side by side: what each one costs, and what it pays.

signal chosen(offer: MapOffer)

const CARD := Vector2(352, 370)
const GAP := 32.0

var _cards: Array[Button] = []


func set_offers(offers: Array[MapOffer], depth: int) -> void:
	_title = "Map table"
	_line = "Depth %d. Harder maps pay better." % depth
	for card: Button in _cards:
		card.queue_free()
	_cards.clear()
	for i: int in offers.size():
		_cards.append(_add_card(offers[i], Vector2(80 + i * (CARD.x + GAP), 170)))


func open() -> void:
	super()
	_cards[0].grab_focus()


func _add_card(offer: MapOffer, at: Vector2) -> Button:
	var card := Button.new()
	card.position = at
	card.size = CARD
	style_card(card, offer.color())
	card.pressed.connect(func() -> void:
		Sound.play(&"ui_press")
		close()
		chosen.emit(offer))
	add_child(card)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = Vector2(24, 22)
	text.size = CARD - Vector2(48, 44)
	text.add_theme_font_size_override("normal_font_size", 19)
	text.text = _describe(offer)
	card.add_child(text)
	return card


static func _describe(offer: MapOffer) -> String:
	var lines: PackedStringArray = ["[font_size=28][color=#%s]%s[/color][/font_size]" % [offer.color().to_html(false), offer.title()], ""]
	if offer.dangers.is_empty():
		lines.append("Nothing out of the ordinary.")
		lines.append("")
		lines.append("The usual loot.")
	else:
		lines.append("[color=#%s]Danger[/color]" % Color(1.0, 0.45, 0.35).to_html(false))
		for danger: MapOffer.Danger in offer.dangers:
			lines.append(MapOffer.DANGERS[danger])
		lines.append("")
		lines.append("[color=#%s]Reward[/color]" % Color(0.55, 0.94, 0.55).to_html(false))
		for prize: MapOffer.Prize in offer.prizes:
			lines.append(MapOffer.PRIZES[prize])
	return "\n".join(lines)
