class_name MapTableView
extends StationView
## Three maps side by side: what each one costs, what it pays, and what the place looks like.

signal chosen(offer: MapOffer)

const CARD := Vector2(352, 460)
## The picture of the place, along the foot of a card.
const PICTURE := 100.0
const GAP := 32.0

var _cards: Array[Button] = []


## `on_the_way` between two stages of a hunt, where a door must be picked.
func set_offers(offers: Array[MapOffer], depth: int, on_the_way := false) -> void:
	_title = "The way on" if on_the_way else "Map table"
	_footer = "Choose where the hunt goes next" if on_the_way else "Esc: back"
	_line = "%s. %s" % [Run.title(depth), "The last of this hunt." if Run.is_last(depth) else "Harder maps pay better."]
	for card: Button in _cards:
		card.queue_free()
	_cards.clear()
	for i: int in offers.size():
		_cards.append(_add_card(offers[i], Vector2(80 + i * (CARD.x + GAP), 156), on_the_way, Level.waits(depth, offers[i])))


func _draw() -> void:
	super()
	# What he has set out to do, beside the title: a reason to pick one map over another.
	TitleCard.draw_text(self, "Deeds", Vector2(700, 58), 18, GOLD, 4)
	var row := 0
	for deed: Deeds.Deed in inventory.deeds.active:
		var at := Vector2(700, 84 + row * 23)
		TitleCard.draw_text(self, deed.text(), at, 17, Color(0.9, 0.92, 0.95), 4)
		TitleCard.draw_text(self, deed.progress(), at + Vector2(300, 0), 17, QUIET, 4)
		TitleCard.draw_text(self, "%d renown" % deed.renown, at + Vector2(400, 0), 17, Station.RUNE, 4)
		row += 1


func open() -> void:
	super()
	_cards[0].grab_focus()


func _add_card(offer: MapOffer, at: Vector2, on_the_way := false, waits := "") -> Button:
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
	text.text = _describe(offer, on_the_way)
	card.add_child(text)
	var picture := BiomePicture.create(Biome.of(offer.biome), offer.color())
	picture.position = Vector2(24, CARD.y - PICTURE - 20)
	picture.size = Vector2(CARD.x - 48, PICTURE)
	card.add_child(picture)
	if waits != "":
		# Who he will meet at the end of it, along the top of the picture.
		var foe := _tag(" %s " % waits, Color(1.0, 0.62, 0.5))
		foe.name = "BossTag"
		foe.position = picture.position + Vector2(6, 6)
		card.add_child(foe)
		var fallen := Level.END_TITLES.find(waits)
		if fallen >= 0:
			# A trophy to take, or one he has.
			var times := inventory.trophies[fallen]
			var trophy := _tag(" %s " % trophy_words(times), GOLD if times == 0 else QUIET)
			trophy.name = "TrophyTag"
			trophy.position = picture.position + Vector2(6, 30)
			card.add_child(trophy)
	if inventory.deeds.wants(offer):
		# On the picture, where no card's words can reach it.
		var tag := _tag(" Counts for a deed ", GOLD)
		tag.name = "DeedTag"
		tag.position = picture.position + Vector2(6, PICTURE - 28)
		card.add_child(tag)
	return card


## What an end boss is worth to him now.
static func trophy_words(times: int) -> String:
	if times == 0:
		return "Never slain: +%d renown" % Inventory.TROPHY_RENOWN
	return "Slain once" if times == 1 else "Slain %d times" % times


## A few words on a dark strip, to lie on a card's picture.
func _tag(words: String, color: Color) -> Label:
	var tag := Label.new()
	tag.text = words
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", color)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.03, 0.05, 0.85)
	tag.add_theme_stylebox_override("normal", back)
	return tag


static func _describe(offer: MapOffer, on_the_way := false) -> String:
	var lines: PackedStringArray = ["[font_size=28][color=#%s]%s[/color][/font_size]" % [offer.color().to_html(false), offer.title()]]
	# Right under the name: it is what the door is picked for.
	lines.append("" if offer.reward == MapOffer.Reward.NONE else "[font_size=20][color=#%s]Prize: %s[/color][/font_size]" % [MapOffer.REWARD_COLORS[offer.reward].to_html(false), MapOffer.REWARDS[offer.reward]])
	if on_the_way and offer.gifts() > 1:
		lines.append("[font_size=20][color=#%s]The gods give twice[/color][/font_size]" % GOLD.to_html(false))
	else:
		lines.append("")
	if offer.dangers.is_empty():
		lines.append("Nothing out of the ordinary.")
		lines.append("")
		lines.append("No bonus.")
	else:
		lines.append("[color=#%s]Danger[/color]" % Color(1.0, 0.45, 0.35).to_html(false))
		for danger: MapOffer.Danger in offer.dangers:
			lines.append(MapOffer.DANGERS[danger])
		lines.append("")
		lines.append("[color=#%s]Bonus[/color]" % Color(0.55, 0.94, 0.55).to_html(false))
		for prize: MapOffer.Prize in offer.prizes:
			lines.append(MapOffer.PRIZES[prize])
	return "\n".join(lines)
