class_name LiftedCard
extends Control
## The card he clicked, up off the page of the collection and large, with the book dim behind it: what is said under it, the
## button that buys it, and beside it a card for each worse keeping he has had of it. A click anywhere else lets it down.

## He clicked beside it.
signal let_down
## The button under the keeping `kept` was pressed: it is kept out of his hunts for souls, or let back in.
signal barred(kept: int)

## With the keepings he has had of it beside it, two cards and three are this share of their full size, and stand this
## far apart.
const SHARES: Array[float] = [1.2, 1.2, 1.0, 0.85]
const BESIDE := 30.0
## How far under its card a button that keeps a worse keeping out stands, and how much room the row of them takes.
const BAR_UNDER := 4.0
const BAR_TALL := 44.0
## It comes up and goes down this fast.
const SPEED := 5.5
## The words under it are this wide.
const WIDE := 420.0
## The cost on it swells and wiggles for `NUDGE` seconds every `NUDGE_EVERY`, while he can pay.
const NUDGE_EVERY := 2.8
const NUDGE := 0.55
const NUDGE_GROWN := 0.45
const NUDGE_LEAN := 0.16

## How far up it is, 0 on the page to 1.
var up := 0.0
var shown := DealtCard.new()
var says := Label.new()
## Buys it, carves it or makes it his main rune. Hidden where there is nothing to do.
var buy := CarvedButton.new("Buy")
var extras: Array[DealtCard] = []
var bars: Array[CarvedButton] = []
## The buttons under the cards, in a line the mark walks: `bars` and `buy`.
var stops: Array[Control] = []
var _kinds := 1
## 1 while Odin's card stands beside it: the rune he was lent, which Odin has again.
var _odin := 0
var _nudge := 0.0
var _veil := Control.new()
var _book: OpenBook


func _init(book: OpenBook) -> void:
	_book = book
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The dark behind it, over all of the book, and the card and what is under it over that.
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.draw.connect(func() -> void: _veil.draw_rect(Rect2(Vector2.ZERO, _veil.size), Palette.faded(Palette.INK, 0.66 * smoothstep(0.0, 1.0, up))))
	_veil.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_veil.accept_event()
			let_down.emit())
	add_child(_veil)
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.focus_mode = Control.FOCUS_NONE
	shown.lit = true
	add_child(shown)
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.add_theme_font_size_override(&"font_size", TypeScale.BODY)
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(says)
	buy.height = TypeScale.CARVED_LIST
	add_child(buy)


## None is lifted, and none is on its way down.
func lie() -> void:
	up = 0.0
	_kinds = 1
	_odin = 0
	_veil.queue_redraw()
	lay(null, 0, null)
	says.size = Vector2(WIDE, 0)
	_place()


## Comes up while `is_up` and goes down when not, from where its card lies on the page at `from_share` of its full size.
## `is_there` is false when it has no such card.
func tick(delta: float, is_up: bool, is_there: bool, from: Vector2, from_share: float) -> void:
	var now := move_toward(up, 1.0 if is_up else 0.0, delta * SPEED) if Settings.screen_effects else float(is_up)
	if now != up:
		up = now
		_veil.queue_redraw()
	var eased := smoothstep(0.0, 1.0, up)
	_veil.position = -global_position
	_veil.size = get_viewport_rect().size
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP if is_up else Control.MOUSE_FILTER_IGNORE
	shown.visible = up > 0.0 and is_there
	if shown.visible:
		shown.scale = Vector2.ONE * lerpf(from_share, share(), eased)
		shown.position = from.lerp(at(), eased)
	for beside: Control in [says, buy] + extras + bars:
		beside.modulate.a = clampf((up - 0.6) / 0.4, 0.0, 1.0)
	for extra: DealtCard in extras:
		extra.visible = up > 0.0
	says.visible = up > 0.0
	_nudge = fmod(_nudge + delta, NUDGE_EVERY)
	var beat := clampf(_nudge / NUDGE, 0.0, 1.0)
	var calls := buy.visible and buy.locked == "" and beat < 1.0 and Settings.screen_effects
	shown.price_lean = NUDGE_LEAN * sin(beat * TAU * 2.0) * (1.0 - beat) if calls else 0.0
	shown.price_swell = NUDGE_GROWN * sin(beat * PI) if calls else 0.0


## Where it stands: over the middle of the book.
func at() -> Vector2:
	return stands_at(_kinds - 1 - _odin)


## How large a lifted card is: smaller with the other keepings of it beside it.
func share() -> float:
	return SHARES[clampi(_kinds, 0, SHARES.size() - 1)]


## Where each stands in the row over the middle of the book: the worst at the left, the best, which is the lifted
## card itself, at the right.
func stands_at(place: int) -> Vector2:
	var wide := DealtCard.FACE.x * share()
	var row := wide * _kinds + BESIDE * (_kinds - 1)
	return Vector2(_book.rect.get_center().x - row / 2.0 + place * (wide + BESIDE), _book.rect.get_center().y - DealtCard.FACE.y * share() / 2.0 - 34.0)


## Beside the lifted card, the worse keepings he has had of it, and under each the button that keeps it out of
## his hunts or lets it back in. `key` is null when none is lifted.
func lay(deck: Cards, tab: int, key: Variant) -> void:
	for old: Control in extras + bars:
		remove_child(old)
		old.queue_free()
	extras.clear()
	bars.clear()
	stops.clear()
	if key == null:
		stops.append(buy)
		_place()
		return
	var had := deck.keepings(tab, key)
	# Odin's card of the rune he was lent stands at the right, past the best he has: what there is to find.
	_odin = int(tab == Cards.Kind.MAINS and key == deck.saga.lent_rune and deck.saga.lent == Saga.Lent.BACK and had.size() <= 2)
	_kinds = maxi(1, had.size()) + _odin
	var named := Cards.key_of(tab, key)
	var foot := stands_at(0).y + DealtCard.FACE.y * share()
	for place: int in had.size() - 1:
		var kept := had[place]
		var out := deck.saga.is_barred(named, kept)
		var card := DealtCard.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_mode = Control.FOCUS_NONE
		card.scale = Vector2.ONE * share()
		card.position = stands_at(place)
		add_child(card)
		CardFace.dress(card, deck, tab, key, kept)
		card.price = ""
		card.aside = out
		card.held = "Removed from hunts" if out else ""
		card.settle_look()
		extras.append(card)
		var price := 0 if out else Saga.bar_price(named, kept)
		var short := price - deck.saga.souls
		var button := CarvedButton.new("Put back" if out else "Remove")
		button.height = TypeScale.CARVED_LIST
		button.trailing = "" if out else "%d" % price
		# In order: the worn goes out before the plain, and comes back after it.
		button.locked = ("Plain first" if out else "Worn first") if not deck.saga.bar_in_turn(named, kept) else "%d short" % short if short > 0 else ""
		button.chosen.connect(barred.emit.bind(kept))
		# The drop that souls are shown by, before what it costs.
		button.draw.connect(func() -> void:
			if button.trailing == "":
				return
			var wide := ThemeDB.fallback_font.get_string_size(button.trailing, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
			Bookmark.draw_sign(button, Bookmark.Sign.SOULS, Vector2(button.size.x - wide - CarvedButton.MARGIN - 10.0, button.size.y / 2.0), 6.0,
				Palette.DIMMED if button.is_locked() else Palette.SOUL, Palette.INK))
		add_child(button)
		button.size = button.get_combined_minimum_size() + Vector2(8.0, 0.0)
		button.position = Vector2(card.position.x + DealtCard.FACE.x * share() / 2.0 - button.size.x / 2.0, foot + BAR_UNDER)
		bars.append(button)
		stops.append(button)
	if _odin > 0:
		var odins := DealtCard.new()
		odins.mouse_filter = Control.MOUSE_FILTER_IGNORE
		odins.focus_mode = Control.FOCUS_NONE
		odins.scale = Vector2.ONE * share()
		odins.position = stands_at(_kinds - 1)
		add_child(odins)
		CardFace.dress(odins, deck, tab, key, Keeping.MINT, Keeping.LEGENDARY)
		odins.price = ""
		odins.held = CardFace.ODINS
		odins.settle_look()
		extras.append(odins)
	stops.append(buy)
	_place()


## Under the row of cards: the buttons that keep a worse one out stand right under their cards, the words under those.
func _place() -> void:
	says.position = Vector2(_book.rect.get_center().x - WIDE / 2.0, at().y + DealtCard.FACE.y * share() + (10.0 if bars.is_empty() else BAR_UNDER + BAR_TALL))


## What he can do with it (Cards.offer), or nothing when that is empty.
func offer(offered: Array) -> void:
	buy.visible = not offered.is_empty()
	if not buy.visible:
		return
	buy.custom_minimum_size = Vector2.ZERO
	# The card says what it costs. The button only says what he lacks, when he lacks it.
	buy.trailing = ""
	buy.locked = offered[2]
	buy.set_label(offered[0])
	buy.size = buy.get_combined_minimum_size()
	buy.position = Vector2(at().x + DealtCard.FACE.x * share() / 2.0 - buy.get_combined_minimum_size().x / 2.0, says.position.y + 34.0)


func say(words: String) -> void:
	says.text = words
	# Never down into the button under it.
	says.max_lines_visible = 1 if buy.visible and words != "" else -1
	# Cut short only there: with no height of its own, a label that trims shows none of many lines.
	says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if buy.visible and words != "" else TextServer.OVERRUN_NO_TRIMMING
	# Pale, on the dark behind the card.
	says.add_theme_color_override(&"font_color", Palette.TEXT)
