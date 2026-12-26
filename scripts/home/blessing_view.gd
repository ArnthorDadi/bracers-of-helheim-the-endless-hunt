class_name BlessingView
extends ChoiceScreen
## Three gifts as a column of wide cards, as a level's rises stand: on each its name, what it gives, what kind
## of gift it is and what it leads to, and at the right how it stands with what he carries.
## He takes one for the rest of the hunt. There is no way out but to choose: Esc opens the pause menu over it.

signal gift_chosen(blessing: int)

const WIDTH := 1120.0
const BARGAIN := Color(1.0, 0.45, 0.35)
const GOLD := Palette.GOLD
const QUIET := Palette.QUIET
## The pictures of stats no artifact changes: those of the support runes that do the same.
const OTHER_PICTURES: Dictionary = {&"life_on_hit": &"oath", &"aftershock": &"echo", &"burning": &"pyre"}

var inventory: Inventory
var _offers: Array[int] = []
## The card that is Hel's bargain, or -1, and whether he took it.
var _bargain := -1
var bargained := false
## The card the Norns smiled on, or -1, and whether he took it.
var _lucky := -1
var lucked := false
var _carried := Control.new()


func _init() -> void:
	super()
	closable = false
	heading = "A gift of the gods"
	line = "Choose one. It is yours until the hunt ends."
	_carried.custom_minimum_size = Vector2(WIDTH, 0)
	_carried.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carried.draw.connect(_draw_carried)
	_list.add_child(_carried)
	chosen.connect(_take)


## `second` for the gift a cursed road adds.
## `bargain` is the card that comes twice for a price, or -1.
func set_offers(blessings: Array[int], second := false, bargain := -1, lucky := -1) -> void:
	_offers = blessings.duplicate()
	_bargain = bargain
	bargained = false
	_lucky = lucky
	lucked = false
	heading = "A second gift" if second else "A gift of the gods"
	line = "For the cursed road. Choose one. It is yours until the hunt ends." if second else "Choose one. It is yours until the hunt ends."
	if bargain >= 0:
		line = "Choose one. The last is Hel's bargain: more, at a price."
	# Whose gifts these are and why, where there is something to say: his first of the hunt, and Hel's hand in it.
	if bargain >= 0:
		line = "%s %s" % [Lore.WHY_HEL, line]
	elif not second and inventory != null and inventory.blessings.taken.is_empty():
		line = "%s %s" % [Lore.WHY_GODS, line]
	if lucky >= 0:
		heading = "The Norns smile on you"
		line = "Choose one. A rare thing: one of them is given twice, freely."
	clear()
	for i: int in blessings.size():
		var card := add_card(_card_of(blessings[i], i == bargain, i == lucky))
		if i == lucky:
			Flourish.glint(card, Color(GOLD, 0.7), 110.0)
	_list.move_child(_carried, -1)
	# As tall as what he carries needs, and nothing when he carries nothing.
	_carried.custom_minimum_size.y = 0.0 if inventory == null or inventory.blessings.taken.is_empty() else 40.0 + 24.0 * _carried_rows().size()
	_carried.queue_redraw()


func _take(card: int) -> void:
	if not visible or card < 0 or card >= _offers.size():
		return
	Sound.play(&"power_up")
	bargained = card == _bargain
	lucked = card == _lucky
	close()
	gift_chosen.emit(_offers[card])


func _card_of(blessing: int, bargain: bool, lucky: bool) -> ChoiceCard:
	var gifts := inventory.blessings
	var words := card_words(gifts, blessing, bargain, lucky, Blessings.is_joined(blessing) and not inventory.found.has(blessing))
	var card := ChoiceCard.new()
	card.custom_minimum_size.x = WIDTH
	card.color = BARGAIN if bargain else GOLD if lucky else Blessings.color(blessing)
	card.title = words["title"]
	card.body = words["body"]
	card.note = words["note"]
	card.note_color = words["note_color"]
	card.held = words["held"]
	card.tag = words["tag"]
	card.tag_color = card.color
	# The Norns' own sound plays for theirs.
	card.sounds = true
	var art := picture_of(blessing)
	if art != &"":
		card.picture = RuneArt.picture(art, GOLD if lucky else Blessings.color(blessing))
	return card


## What he already carries, under the cards, so a choice can build on it.
func _draw_carried() -> void:
	if inventory == null or inventory.blessings.taken.is_empty():
		return
	var font := ThemeDB.fallback_font
	var say := func(words: String, at: Vector2, color: Color) -> float:
		_carried.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY, TypeScale.outline_of(TypeScale.BODY), Palette.outline())
		_carried.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY, color)
		return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
	say.call("You carry", Vector2(0, 30), GOLD)
	var rows := _carried_rows()
	for row: int in rows.size():
		var at := Vector2(0, 56 + 24 * row)
		for gift: Array in rows[row]:
			at.x += say.call(gift[0], at, gift[1]) + 28


## The gifts he carries as rows of [words, colour] that each fit the cards' width.
func _carried_rows() -> Array[Array]:
	var font := ThemeDB.fallback_font
	var rows: Array[Array] = [[]]
	var used := 0.0
	for blessing: int in Blessings.ALL.size():
		var held := inventory.blessings.held(blessing)
		if held == 0:
			continue
		var words := Blessings.title(blessing) if held == 1 else "%s x%d" % [Blessings.title(blessing), held]
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
		if used + wide > WIDTH and not rows[-1].is_empty():
			rows.append([])
			used = 0.0
		rows[-1].append([words, Blessings.color(blessing)])
		used += wide + 28
	return rows


## The picture a gift's card shows: its rune's for a rune gift, else that of the artifact or support rune
## that changes the same thing, so one thing has one picture wherever he meets it. Empty when there is none.
static func picture_of(blessing: int) -> StringName:
	if Blessings.is_runed(blessing):
		return Blessings.rune_of(blessing)
	var stat: StringName = Blessings.ALL[blessing][2]
	for one: Array in Artifacts.ALL:
		if one[3] == stat and RuneArt.PICTURES.has(StringName("relic_%s" % one[0])):
			return StringName("relic_%s" % one[0])
	return OTHER_PICTURES.get(stat, &"")


## What a card says of the ones he carries already: how many of how many, and whether this pick fills it.
static func carry_words(held: int, most: int, adding: int) -> String:
	if held == 0:
		return "New to this hunt."
	var last := held + adding >= most
	var adds := ("the last two" if last else "two more") if adding > 1 else ("the last" if last else "another")
	return "You carry %d of %d. This adds %s." % [held, most, adds]


## What a card says, by where it stands on the card: "title", "tag" beside it, "body" (what the gift gives),
## "note" under it (what kind of gift it is and what it leads to) with "note_color", and "held" at the right.
static func card_words(gifts: Blessings, blessing: int, bargain := false, lucky := false, unfound := false) -> Dictionary:
	var held := gifts.held(blessing)
	var notes: PackedStringArray = []
	var tag := ""
	var opens := false
	if lucky:
		notes.append("The Norns smile: given twice, freely")
		tag = "Norns' gift"
	if bargain:
		notes.append("Hel's bargain: given twice, for %d%% of your health" % roundi(Blessings.BARGAIN_PRICE * 100.0))
		tag = "Hel's bargain"
	if Blessings.is_joined(blessing):
		var both := Blessings.parents(blessing)
		notes.append("Joined gift of %s and %s" % [Blessings.title(both[0]), Blessings.title(both[1])])
		tag = "Joined gift" if tag == "" else tag
	if Blessings.is_runed(blessing):
		notes.append("For a rune on your bracer")
		tag = "Rune gift" if tag == "" else tag
	# Only the first time: after that the way is already open or already known.
	if held == 0:
		var ways: PackedStringArray = []
		for way: Array in gifts.leads_to(blessing):
			var joined: int = way[0]
			var other: int = way[1]
			if gifts.held(other) > 0:
				# What it opens now stands before what it may open one day.
				ways.insert(0, "Opens %s" % Blessings.title(joined))
				opens = true
			else:
				ways.append("With %s: %s" % [Blessings.title(other), Blessings.title(joined)])
		notes.append_array(ways)
	# One colour a line: the price first, then what is rare, then what is his own rune's.
	var note_color := QUIET
	if bargain:
		note_color = BARGAIN
	elif lucky or opens or Blessings.is_joined(blessing):
		note_color = GOLD
	elif Blessings.is_runed(blessing):
		note_color = Blessings.color(blessing)
	var carry: String
	if Blessings.is_joined(blessing) or Blessings.is_runed(blessing):
		# A joined gift he has never held on any hunt says that instead: "given once" matters less than "new".
		carry = "Never held before." if unfound else "Given once."
	else:
		carry = carry_words(held, int(Blessings.ALL[blessing][5]), 2 if bargain or lucky else 1)
	return {"title": Blessings.title(blessing), "tag": tag,
		# The sum of both when it is given twice: nobody has to double it in his head while weighing the price.
		"body": Blessings.twice_text(blessing) if bargain or lucky else Blessings.text(blessing),
		"note": "   ".join(notes), "note_color": note_color, "held": carry}


## All a card says, a line each, for a test or a log.
static func describe(gifts: Blessings, blessing: int, bargain := false, lucky := false, unfound := false) -> String:
	var words := card_words(gifts, blessing, bargain, lucky, unfound)
	return "\n".join(PackedStringArray([words["title"], words["body"], words["note"].replace("   ", "\n"), words["held"]]))
