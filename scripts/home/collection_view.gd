class_name CollectionView
extends ScreenFrame
## A page of the start menu, a book with a ribbon for each of its seven tabs, and every thing in it a collectable card
## (DealtCard): the upgrades his souls buy, the main and the support runes his souls carve, the artifacts and the
## secondary weapons he has held, the enemies he has met, and the cards a level offers. Q and E go between the
## tabs. The cards of a tab lie side by side on its pages, and the one he clicks is lifted off the page, large.
## A secondary weapon he has never held and an enemy he has never met lie face down. A rune he does not know and an
## artifact he has never held are shown, dimmed, with their price: souls buy them.
## A rune, an artifact and a secondary weapon are shown as the best of that card he has held on any hunt: worn,
## plain or mint (Saga.best).
## The button under the lifted card buys an upgrade, a rune or an artifact, and makes a main rune he knows the one
## every hunt begins with.

const TITLES: Array[String] = ["Upgrades", "Main runes", "Support runes", "Artifacts", "Secondary weapons", "Enemies", "Level-up cards"]
## Under the heading while a tab is open: what its cards are and how he comes by them.
const LINES: Array[String] = [
	"Souls buy these, and no fall takes them.",
	"Every hunt begins with one. Souls carve those you do not know.",
	"A hunt can turn up those you know. Souls carve the rest.",
	"Chests and champions have them. Souls buy a worn one.",
	"A level can offer one. It strikes by itself, beside your main rune.",
	"The dead you have met, and what to do about each.",
]
## The collection is a book lying open. Each of its two pages holds this many cards of the open tab, side by side
## and in rows: a tab with more than both hold has more leaves. A card he clicks is lifted off the page.
const ACROSS := 3
const ROWS := 2
## What lies open at once: both pages.
const SPREAD := ACROSS * ROWS * 2
## The tab's name is written at the head of the left page, in this much room.
const HEAD := 26.0
## The room between two ribbons.
const RIBBON_GAP := 6.0
## The cover shows this far around the pages, and the cards keep this far from a page's edge.
const PAGE_PAD := 20.0
## Done stands this far over the book, at its left, behind an arrow that points back.
const DONE_OVER := 66.0
## As it opens the book comes up for `RISE` seconds, is held shut, and is open `ENTER` seconds in. What lies on its
## pages then shows over `SHOWS` more.
const RISE := 0.5
const HELD := 0.18
const ENTER := 1.3
const SHOWS := 0.22
## A ribbon for each tab, in the colour of its cards.
const RIBBONS: Array[Color] = [Palette.WELD, Palette.MADDER, Palette.WOAD, Palette.LICHEN, Palette.MOSS, Palette.WALNUT, Palette.GALL]
## Between two cards, and between the tabs and the cards.
const GAP := 12.0
## A card on a page is never smaller than this share of its full size.
const LEAST := 0.45

## The cards it shows.
var deck: Cards
var tabs := MenuTabs.new(TITLES, 0.0)
## The cards lie on a sheet over the book. Those of the leaf that lies open show: `_page` is the one he turned
## to, and `_lying` the one whose cards are there, which follows once the leaf that turns has left the page.
var _shelf := Control.new()
var _sheet := Control.new()
var _page := 0
var _lying := 0
var _marks: Array[Bookmark] = []
## The book on the page, the leaf that goes over, and the card that is lifted off it.
var _book := OpenBook.new()
var _leaf := TurningLeaf.new(_book)
var _raised := LiftedCard.new(_book)
## Over the cards of the page: a tag on what is new, a star on what a hunt has turned up better kept, and under each of his
## cards a pip for every keeping he has had it in.
var _signs := Control.new()
var _share := 1.0
## For each card of the tab, as of the last refresh: whether he can pay for it, whether it is new, and its pips.
var _signed: Array[Array] = []
var _beat := 0.0
## The ribbon under the tabs: with it out, a tab shows only what he can pay for now.
var _only := Bookmark.new("Can buy", Palette.WOOL, Bookmark.Sign.SOULS)
var _prev := PageArrow.new(-1)
## A leaf that turns into the next or the last tab: the tab to open once the faces of the leaf are printed, which way,
## and how many leaves go over.
var _tab_next := -1
var _tab_way := 1
var _leaves_next := 1
## Whether the first card of the tab it turns into gets the mark: when he walked there with the keys.
var _tab_marked := true
## A leaf turned into the tab before lands on its last page. A ribbon opens a tab at its first.
var _tab_at_end := true
## Over everything on the book while it opens: its front board, and then the inside of it with the first page.
var _board := Control.new()
var _next := PageArrow.new(1)
var only_buyable := false
var _enter := ENTER + SHOWS
var _opened := true
## How many of the open tab are his, as the right page's head says it.
var _counted := ""
var _tab := -1
## The cards of the open tab, and what each is: an upgrade's place, a rune's or an artifact's id, an enemy's name.
var _cards: Array[DealtCard] = []
var _keys: Array = []
## Rows of things the mark walks, from the top to "Done".
var _lines: Array[Array] = []
## The place of the card the mark is on.
var _on := 0
## The place of the card he clicked, which is lifted, or -1 for none.
var _picked := -1
## The one that is up off the page, also while it goes down again.
var _lifted := -1
var _places: Array[Vector2] = []
var _done := CarvedButton.new("Done")
## How fast the shake of a card that bursts dies, in pixels a second, and how fast what he owns counts down.
const SHAKE_FADE := 40.0
const COUNT_SPEED := 9.0
var _shake := 0.0
## The thing whose card is turning away after he bought it: it keeps its old face until its back is up.
var _turning: Variant = null
## What the purse says he has: it counts down to what he has after he has paid.
var _souls_said := 0.0
## What a strip over the book teaches him the first time he comes here after a hunt.
var lesson := CardLesson.new()


func _init() -> void:
	super()
	# No heading and no line under it: the book says what it is. Done stands where the heading would.
	heading = ""
	for arrow: PageArrow in [_prev, _next]:
		arrow.chosen.connect(func() -> void: _page_by(arrow.way))
		content.add_child(arrow)
	_done.focus_entered.connect(queue_redraw)
	_done.focus_exited.connect(queue_redraw)
	content.clip_contents = false
	tabs.chosen.connect(show_tab)
	tabs.stepped.connect(step)
	content.add_child(tabs)
	# The book has ribbons for tabs. The row of tabs still keeps which one is open.
	tabs.modulate.a = 0.0
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in TITLES.size():
		var mark := Bookmark.new(TITLES[i], RIBBONS[i], i as Bookmark.Sign)
		mark.chosen.connect(riffle_to.bind(i, false))
		content.add_child(mark)
		_marks.append(mark)
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.add_child(_sheet)
	content.add_child(_shelf)
	_done.chosen.connect(close)
	content.add_child(_done)
	_only.chosen.connect(func() -> void:
		only_buyable = not only_buyable
		show_tab(_tab))
	content.add_child(_only)
	_signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signs.draw.connect(_draw_signs)
	_sheet.add_child(_signs)
	content.add_child(_leaf)
	# Sized, or the engine takes them for nothing and leaves out what they draw.
	for layer: Control in [_board, _leaf, _signs]:
		layer.size = BOX
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(func() -> void:
		if _enter < ENTER:
			_book.draw_board(_board, _opened_by(), _enter, OpenBook.page_no(_tab, _lying, false), _leaf.left.get_texture()))
	content.add_child(_board)
	content.add_child(_raised)
	content.add_child(lesson)
	# However he leaves, he is not taught it again.
	closed.connect(func() -> void:
		if lesson.is_on():
			lesson.step = CardLesson.Step.NONE
			deck.saga.end_cards_lesson())
	_raised.let_down.connect(_drop)
	_raised.barred.connect(_bar)
	_raised.buy.chosen.connect(func() -> void: press(_on))
	_raised.shown.backed.connect(_turned)
	_raised.shown.jolted.connect(func(far: float) -> void:
		_shake = maxf(_shake, far * 2.0)
		Sound.play(&"power_up"))


## Opens on Done: Enter held from the menu buys nothing.
func open() -> void:
	super()
	_done.position = Vector2(30.0, -DONE_OVER)
	_souls_said = deck.saga.souls
	deck.open_looked()
	_enter = 0.0 if Settings.screen_effects else ENTER + SHOWS
	_opened = _enter > 0.0
	_after_open.call_deferred()
	if not _opened:
		Sound.play(&"card_flip", -6.0, 0.7)
	if deck.saga.owes_cards_lesson():
		# On a card and not on Done: a key pressed once too often must not leave before he has read a word.
		lesson.step = CardLesson.Step.FOUND
		show_tab(Cards.Kind.ENEMIES)
	else:
		show_tab(maxi(_tab, 0), false)
		_done.mark_quietly()


func _after_open() -> void:
	if _enter < ENTER:
		_print(_leaf.left, false, page())


## Where content stands when the book lies open in its place, and how far off that the book is as it comes.
func _home() -> Vector2:
	return box().position + Vector2(SIDE, TOP + CONTENT_AT)


func _opened_by() -> float:
	return smoothstep(RISE + HELD, ENTER, _enter)


func _book_off() -> Vector2:
	var risen := clampf(_enter / RISE, 0.0, 1.0)
	# Shut, its middle is the page's middle. Open, its fold is.
	return Vector2(-_book.rect.size.x / 4.0 * (1.0 - _opened_by()), pow(1.0 - risen, 3.0) * (size.y - _home().y + 60.0))


## Prints a half: its leaf, what is written on it, and the cards that lie on it when leaf `at_page` is open.
func _print(view: SubViewport, right: bool, at_page: int) -> void:
	var half := _leaf.empty(view, right)
	var leaf := Control.new()
	leaf.size = half.size
	# As the tab is now: it may be another by the time the print is used.
	var tab := _tab
	var of_pages := pages()
	var counted := _counted
	leaf.draw.connect(func() -> void:
		_book.art.draw_leaf(leaf, Vector2(0.0 if right else half.size.x, 0.0), 1.0 if right else -1.0, OpenBook.page_no(tab, at_page, right))
		_book.draw_words(leaf, Vector2.ZERO, right, tab, TITLES[tab], at_page, of_pages, counted))
	view.add_child(leaf)
	var first := at_page * SPREAD + (SPREAD / 2 if right else 0)
	for i: int in range(first, mini(first + SPREAD / 2, _keys.size())):
		var card := DealtCard.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_mode = Control.FOCUS_NONE
		card.scale = Vector2.ONE * _share
		card.position = _places[i] - half.position
		view.add_child(card)
		_dress(card, _keys[i])
		# As the card on the page is, from the first: or it would grow dim and fan out again before his eyes.
		card.look_as(_cards[i])
	# And their signs, as they are on the page, so that nothing comes to it when the leaf has landed.
	var signs := Control.new()
	signs.size = half.size
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var which: Array = range(first, mini(first + SPREAD / 2, mini(_keys.size(), _signed.size())))
	var signed := _signed.duplicate()
	var places := _places.duplicate()
	signs.draw.connect(func() -> void: CardSigns.draw(signs, which, signed, places, -half.position, _share, _beat))
	view.add_child(signs)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## One tab to the left or right, round at the ends.
func step(way: int) -> void:
	riffle_to(wrapi(_tab + way, 0, TITLES.size()), true)
	# Stepped to by key, its ribbon comes out a while to say where he is.
	_marks[wrapi(_tab + way, 0, TITLES.size()) if _tab_next >= 0 else _tab].held = 1.4


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not visible:
		return
	for at: int in 2:
		if event.is_action_pressed([&"skill_3", &"skill_4"][at]):
			step(-1 if at == 0 else 1)
			get_viewport().set_input_as_handled()


## The wheel turns a page.
func _input(event: InputEvent) -> void:
	# With the mark on nothing, after a leaf was turned by an arrow, a key puts it on the leaf's first card.
	if visible and _picked < 0 and get_viewport().gui_get_focus_owner() == null and [&"ui_left", &"ui_right", &"ui_up", &"ui_down"].any(func(way: StringName) -> bool: return event.is_action_pressed(way)):
		if _page * SPREAD < _cards.size():
			_cards[_page * SPREAD].mark_quietly()
		else:
			_done.mark_quietly()
		get_viewport().set_input_as_handled()
		return
	if visible and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right")) and _walk_off(-1 if event.is_action_pressed(&"ui_left") else 1):
		get_viewport().set_input_as_handled()
		return
	var wheel := event as InputEventMouseButton
	if visible and wheel != null and wheel.pressed and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_page_by(1 if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)


## Esc lets a lifted card down before it leaves the book.
func back() -> bool:
	if _picked >= 0:
		_drop()
		return true
	return super()


func _process(delta: float) -> void:
	super(delta)
	# A picked card comes up off the page, and the book goes dim behind it.
	var is_there := _lifted >= 0 and _lifted < _places.size()
	_raised.tick(delta, _picked >= 0, is_there, _places[_lifted] if is_there else Vector2.ZERO, _share)
	# A card that bursts shakes the page, and what he paid is counted off his purse.
	_shake = maxf(0.0, _shake - SHAKE_FADE * delta)
	position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.0 and Settings.screen_effects else Vector2.ZERO
	if deck != null and (not is_equal_approx(_souls_said, deck.saga.souls)):
		_souls_said = move_toward(_souls_said, deck.saga.souls, maxf(1.0, absf(deck.saga.souls - _souls_said)) * COUNT_SPEED * delta)
		_say_purse()
	_beat += delta
	if deck != null:
		_teach(delta)
	_signs.queue_redraw()
	# The book comes up and opens, and then what lies on its pages shows.
	if _enter < ENTER + SHOWS:
		_enter += delta
		queue_redraw()
		_board.queue_redraw()
		if not _opened and _enter >= RISE + HELD:
			_opened = true
			Sound.play(&"card_flip", -2.0, 0.55)
		# The page inside the board goes clear over the cards themselves, as a leaf that has landed does.
		if _enter >= ENTER and _enter - delta < ENTER and not _leaf.is_turning():
			_leaf.clear_over(1)
	# What lies on the pages is there all along and comes with the book, under its board. The first page of cards
	# is printed inside the board until that lies flat. What is not of the book shows once it is open.
	content.position = (_home() + _book_off()).round()
	for apart: Control in [_done, _prev, _next]:
		apart.modulate.a = clampf((_enter - ENTER) / SHOWS, 0.0, 1.0)
	# A leaf turns once its two faces are printed.
	if _leaf.is_turning() and _leaf.printing == 0:
		queue_redraw()
	if _leaf.tick(delta) == TurningLeaf.Came.PRINTED:
		if _tab_next >= 0:
			_switch_tab()
		else:
			# The cards change under the leaf as it lifts: where it will land, the old ones stay, printed.
			_lying = _page
			_leaf.covered = true
	if _leaf.is_turning() or _leaf.settle > 0.0 or _enter < ENTER:
		_leaf.redraw_signs()
	# A leaf has its own cards and nothing of the one before or after it. As the book opens, those of the left
	# page are printed inside the board, and are there themselves once it lies flat. A lifted one is off the page.
	for i: int in _cards.size():
		var here := i / SPREAD == _lying and (_enter >= ENTER or i % SPREAD >= SPREAD / 2)
		_cards[i].modulate.a = 1.0 if here and not (i == _lifted and _raised.up > 0.0) else 0.0
		_cards[i].mouse_filter = Control.MOUSE_FILTER_STOP if here else Control.MOUSE_FILTER_IGNORE


## The strip over the book, and the light round the ribbon or the card he is to choose.
func _teach(delta: float) -> void:
	lesson.visible = lesson.is_on() and _enter >= ENTER
	if not lesson.visible:
		return
	# Clear of a lifted card, which stands a little over the edge of the book.
	lesson.position = Vector2((_book.rect.size.x - CardLesson.SIZE.x) / 2.0, -CardLesson.SIZE.y - 28.0)
	lesson.modulate.a = clampf((_enter - ENTER) / SHOWS, 0.0, 1.0)
	var light := Rect2()
	if _picked < 0 and _tab_next < 0 and not _leaf.is_turning():
		if lesson.wants_ribbon(_tab):
			var ribbon := _marks[Cards.Kind.UPGRADES]
			# It stays out, so its name can be read.
			ribbon.held = maxf(ribbon.held, 0.2)
			light = Rect2(ribbon.position, ribbon.size)
		elif lesson.step == CardLesson.Step.BUY:
			var at := _keys.find(CardLesson.to_buy(deck))
			if at >= 0 and at / SPREAD == _lying:
				light = Rect2(_shelf.position + _places[at], DealtCard.FACE * _share)
	lesson.show_now(lesson.words(deck, _tab, _picked >= 0), light, delta)


## Keeps a worse keeping of the lifted card out of his hunts, or lets it back in, for souls.
func _bar(kept: int) -> void:
	if _picked < 0:
		return
	var named := Cards.key_of(_tab, _keys[_picked])
	var at := deck.keepings(_tab, _keys[_picked]).find(kept)
	if not (deck.saga.unbar(named, kept) if deck.saga.is_barred(named, kept) else deck.saga.bar(named, kept)):
		UiSound.deny()
		return
	Sound.play(&"equip")
	_refresh()
	if at >= 0 and at < _raised.bars.size():
		_raised.bars[at].mark_quietly()


## Lets the lifted card down again, and the mark goes back to it.
func _drop() -> void:
	if _picked < 0:
		return
	var at := _picked
	_picked = -1
	_refresh()
	if at < _cards.size() and not _cards[at].has_focus():
		_cards[at].mark_quietly()


## Lays out the cards of a tab. `marked` puts the mark on its first card.
func show_tab(tab: int, marked := true) -> void:
	_turning = null
	_tab = tab
	lesson.turned_to(tab)
	tabs.show_tab(tab)
	for card: DealtCard in _cards:
		_sheet.remove_child(card)
		card.queue_free()
	_cards.clear()
	_places.clear()
	_picked = -1
	_lifted = -1
	_keys = deck.keys_of(tab).filter(func(key: Variant) -> bool: return deck.can_buy(tab, key)) if only_buyable else deck.keys_of(tab)
	# The book lies from the top of the page to above Done, and its ribbons hang out at the right.
	# In whole pixels, and each half too: a print of a page is then laid on it pixel for pixel, and is as sharp.
	_book.rect = Rect2(0.0, 0.0, floorf((content.size.x - Bookmark.OUT + 8.0) / 2.0) * 2.0, floorf(content.size.y - _done.get_combined_minimum_size().y - GAP))
	_leaf.fit()
	var half := _book.rect.size.x / 2.0
	for i: int in _marks.size():
		_marks[i].open = i == tab
		_marks[i].position = Vector2(_book.rect.end.x - BookArt.EDGE - 2.0, BookArt.EDGE + 14.0 + i * (Bookmark.TALL + RIBBON_GAP))
	_only.open = only_buyable
	_only.position = Vector2(_book.rect.end.x - BookArt.EDGE - 2.0, BookArt.EDGE + 28.0 + _marks.size() * (Bookmark.TALL + RIBBON_GAP))
	# The arrows stand under the last ribbon, clear of it: a ribbon that comes out must not lie over one.
	var arrows := maxf(_book.rect.size.y - _next.size.y - 12.0, _only.position.y + Bookmark.TALL + 10.0)
	_prev.position = Vector2(-_prev.size.x - 12.0, arrows)
	_next.position = Vector2(_book.rect.end.x + 12.0, arrows)
	var top := BookArt.EDGE + 10.0 + HEAD + DealtCard.LABEL * 0.6
	var room := Vector2(half - BookArt.EDGE - PAGE_PAD * 2.0, _book.rect.size.y - BookArt.EDGE - PAGE_PAD - top - 14.0)
	var share := minf(((room.x + GAP) / ACROSS - GAP) / DealtCard.FACE.x, ((room.y + GAP) / ROWS - GAP) / DealtCard.FACE.y)
	_share = share
	var cell := DealtCard.FACE * share + Vector2(GAP, GAP)
	# Each page's cards stand in the middle of it.
	var inset := PAGE_PAD + (room.x - (cell.x * ACROSS - GAP)) / 2.0
	var lefts: Array[float] = [BookArt.EDGE + inset, half + inset]
	_shelf.position = _book.rect.position
	_shelf.size = _book.rect.size
	_sheet.position = Vector2.ZERO
	_page = 0
	_lying = 0
	_leaf.lie()
	_lines.clear()
	_lines.append([_done] as Array[Control])
	_show_arrows()
	var lines: Array[Array] = []
	for i: int in _keys.size():
		# In the order he reads them: the left page's lines, then the right page's.
		var slot := i % SPREAD
		var row := (slot % (SPREAD / 2)) / ACROSS
		var card := DealtCard.new()
		card.scale = Vector2.ONE * share
		card.position = Vector2(lefts[slot / (SPREAD / 2)] + (slot % ACROSS) * cell.x, top + row * cell.y)
		card.focus_entered.connect(_mark.bind(i))
		card.chosen.connect(pick.bind(i))
		_sheet.add_child(card)
		_cards.append(card)
		_places.append(card.position)
		# A line the mark walks runs across both pages.
		var line := (i / SPREAD) * ROWS + row
		while lines.size() <= line:
			lines.append([] as Array[Control])
		lines[line].append(card)
	_lines.append_array(lines)
	_sheet.move_child(_signs, -1)
	_raised.lie()
	_lines.append(_raised.stops)
	queue_redraw()
	_on = 0
	_refresh()
	# The cards of a tab lie there as they are: they do not grow dim or fan out as it opens.
	for card: DealtCard in _cards:
		card.settle_look()
	if marked and not _cards.is_empty():
		_cards[0].mark_quietly()


## How many pages the open tab has, and which one lies open, from 0.
func pages() -> int:
	return maxi(1, ceili(_keys.size() / float(SPREAD)))


func page() -> int:
	return _page


func _show_arrows() -> void:
	_prev.visible = page() > 0 or _tab > 0
	_next.visible = page() < pages() - 1 or _tab < TITLES.size() - 1


## Opens a tab as a hand would, by its ribbon: the leaves between here and there go over, many for a tab far off
## and few for one near, and it lies open at its first page. `marked` puts the mark on its first card.
func riffle_to(tab: int, marked := true) -> void:
	if tab == _tab or not Settings.screen_effects or _enter < ENTER:
		show_tab(tab, marked)
		return
	if _tab_next >= 0:
		return
	_drop()
	var way := 1 if tab > _tab else -1
	# The leaves of this tab that lie that way, and all of those of the tabs between.
	var between := (pages() - page()) if way > 0 else page() + 1
	for other: int in range(mini(tab, _tab) + 1, maxi(tab, _tab)):
		between += maxi(1, ceili(deck.keys_of(other).size() / float(SPREAD)))
	if not marked:
		var has_mark := get_viewport().gui_get_focus_owner()
		if has_mark is DealtCard and _cards.has(has_mark):
			has_mark.release_focus()
	_begin_tab_turn(tab, way, marked, false, clampi(between, 1, TurningLeaf.RIFFLE_MOST))


## A page back or on, through the whole book: past a tab's last page lies the first of the next, and before its
## first the last of the one before.
func _page_by(way: int) -> void:
	_drop()
	# Turned by an arrow or the wheel, no card of the new leaf has the mark: he has not chosen one.
	var marked := get_viewport().gui_get_focus_owner()
	if marked is DealtCard and _cards.has(marked):
		marked.release_focus()
	if page() + way >= 0 and page() + way < pages():
		_turn_to(page() + way)
	else:
		_turn_tab(way, false)


## Turns into the tab before or after, if there is one. The leaf's faces are printed first, and then the tab
## changes under it.
func _turn_tab(way: int, marked := true) -> bool:
	var to := _tab + way
	if to < 0 or to >= TITLES.size() or _tab_next >= 0:
		return false
	if not Settings.screen_effects:
		show_tab(to, marked)
		if way < 0:
			_to_last_page(marked)
		return true
	_begin_tab_turn(to, way, marked, true, 1)
	return true


## The leaf's faces are printed first, and then the tab changes under it (`_switch_tab`).
func _begin_tab_turn(to: int, way: int, marked: bool, at_end: bool, leaves: int) -> void:
	_tab_marked = marked
	_tab_at_end = at_end
	_leaves_next = leaves
	_tab_next = to
	_tab_way = way
	# The leaf's face is the page it lifts off, and where it will land the old page stays till then.
	_print(_leaf.right if way > 0 else _leaf.left, way > 0, page())
	_print(_leaf.under, way < 0, page())
	_leaf.wait()


func _switch_tab() -> void:
	var way := _tab_way
	var to := _tab_next
	_tab_next = -1
	show_tab(to, _tab_marked)
	if way < 0 and _tab_at_end:
		_to_last_page(_tab_marked)
	# Its back is the page of the new tab that it lands as.
	_print(_leaf.left if way > 0 else _leaf.right, way < 0, page())
	_leaf.covered = true
	_leaf.lift(way, _leaves_next)
	_show_arrows()
	Sound.play(&"card_flip", -4.0, 1.2)
	queue_redraw()


func _to_last_page(marked := true) -> void:
	_page = pages() - 1
	_lying = _page
	if marked and not _cards.is_empty():
		_cards[_page * SPREAD].mark_quietly()
	_show_arrows()
	queue_redraw()


## Left on the first card of a line and right on its last turn the leaf, and the mark goes with it. Returns
## whether it did.
func _walk_off(way: int) -> bool:
	var at := _cards.find(get_viewport().gui_get_focus_owner() as DealtCard)
	if at < 0:
		return false
	var slot := at % SPREAD
	var column := (slot / (SPREAD / 2)) * ACROSS + slot % ACROSS
	if (way < 0 and column != 0) or (way > 0 and column != ACROSS * 2 - 1 and at != _cards.size() - 1):
		return false
	var to := page() + way
	if to < 0 or to >= pages():
		return _turn_tab(way)
	var row := (slot % (SPREAD / 2)) / ACROSS
	_cards[mini(to * SPREAD + row * ACROSS + (SPREAD / 2 + ACROSS - 1 if way < 0 else 0), _cards.size() - 1)].grab_focus()
	return true


## Turns to a page, if there is one: its leaf goes over, and the cards change under it.
func _turn_to(to: int) -> void:
	to = clampi(to, 0, pages() - 1)
	if to == page():
		return
	var from := page()
	var way := 1 if to > from else -1
	_page = to
	# The leaf has the page it lifts off on its face and the page it lands as on its back. Where it will land,
	# the old page stays until then, printed. The cards themselves change under it as it lifts.
	if Settings.screen_effects:
		_print(_leaf.right, true, from if way > 0 else to)
		_print(_leaf.left, false, to if way > 0 else from)
		_print(_leaf.under, way < 0, from)
		_leaf.lift(way)
		_leaf.wait()
	else:
		_lying = to
	_show_arrows()
	Sound.play(&"card_flip", -4.0, 1.2)
	queue_redraw()


## The card of the open tab for this thing, or null.
func card(key: Variant) -> DealtCard:
	var at := _keys.find(key)
	return _cards[at] if at >= 0 else null


## Left and right walk a line, round at its ends. Up and down go to what stands nearest on the line above or below.
func _link() -> void:
	# A line with nothing to stop on is no line: the button under the shown card is not always there.
	var rows: Array[Array] = []
	for line_of: Array in _lines:
		var row: Array = line_of.filter(func(stop: Control) -> bool: return stop.visible)
		if not row.is_empty():
			rows.append(row)
	for l: int in rows.size():
		var row: Array = rows[l]
		for i: int in row.size():
			var stop: Control = row[i]
			stop.focus_neighbor_left = stop.get_path_to(row[wrapi(i - 1, 0, row.size())])
			stop.focus_neighbor_right = stop.get_path_to(row[wrapi(i + 1, 0, row.size())])
			stop.focus_neighbor_top = stop.get_path_to(_nearest(stop, rows[wrapi(l - 1, 0, rows.size())]))
			stop.focus_neighbor_bottom = stop.get_path_to(_nearest(stop, rows[wrapi(l + 1, 0, rows.size())]))


static func _nearest(from: Control, others: Array) -> Control:
	var best: Control = others[0]
	for other: Control in others:
		if other.visible:
			best = other
			break
	var middle := from.position.x + from.size.x * from.scale.x / 2.0
	for other: Control in others:
		if other.visible and absf(other.position.x + other.size.x * other.scale.x / 2.0 - middle) < absf(best.position.x + best.size.x * best.scale.x / 2.0 - middle):
			best = other
	return best


func _mark(at: int) -> void:
	_look(_tab, _keys[at])
	# The mark on another card lets a lifted one down.
	if _picked >= 0 and at != _picked:
		_picked = -1
		_on = at
		_refresh()
	elif _picked < 0:
		_on = at
		_show()
	# The book turns to the leaf the mark is on.
	_turn_to(at / SPREAD)


## Prints every card of the tab anew, and what he owns beside the heading.
func _refresh() -> void:
	_say_purse()
	for i: int in _cards.size():
		_dress(_cards[i], _keys[i])
	_counted = "%d / %d" % [deck.count(_tab), deck.keys_of(_tab).size()]
	_signed.clear()
	for key: Variant in _keys:
		_signed.append([deck.can_buy(_tab, key), deck.is_new(_tab, key), deck.pips(_tab, key), deck.is_raised(_tab, key),
			(deck.saga.barred.get(Cards.key_of(_tab, key), []) as Array).map(func(kept: int) -> int: return Keeping.worth(kept))])
	for tab: int in _marks.size():
		var all := deck.keys_of(tab)
		_marks[tab].count = "%d/%d" % [deck.count(tab), all.size()]
		_marks[tab].fresh = all.any(func(key: Variant) -> bool: return deck.is_new(tab, key))
	queue_redraw()
	for i: int in _cards.size():
		_cards[i].lit = i == _picked
	_show()
	queue_redraw()


func _is_turning(key: Variant) -> bool:
	return _turning != null and typeof(_turning) == typeof(key) and _turning == key


## The bought card's back is up: its new face is put on behind it.
func _turned() -> void:
	if _turning != null:
		_turning = null
		_refresh()


func _say_purse() -> void:
	var souls := ceili(_souls_said - 0.001)
	clear_purse()
	add_purse(&"soul", "%d %s" % [souls, "soul" if souls == 1 else "souls"], Palette.SOUL)


## The card the mark is on, at full size, and the line under it.
func _show() -> void:
	if _picked >= 0:
		_raised.lay(deck, _tab, _keys[_picked] if _picked < _keys.size() else null)
	else:
		for button: CarvedButton in _raised.bars:
			button.visible = false
	var marked := _raised.buy.has_focus()
	_raised.offer(deck.offer(_tab, _keys[_on]) if _picked >= 0 and not _keys.is_empty() else [])
	if marked and not _raised.buy.visible and _on < _cards.size():
		_cards[_on].mark_quietly()
	_link()
	if _keys.is_empty():
		_raised.say("")
		return
	# One that is still going down keeps its face, whatever the mark is on by then.
	_dress(_raised.shown, _keys[_lifted if _picked < 0 and _raised.up > 0.0 and _lifted >= 0 and _lifted < _keys.size() else _on])
	var said := CardFace.says(deck, _tab, _keys[_on])
	# With both worse keepings out, the lifted card comes legendary more often: said first.
	var first := "Worn and plain are removed: it comes legendary 1 time in 10.\n" if _picked >= 0 and deck.is_refined(_tab, _keys[_on]) else ""
	# What Remove does, until he has removed one.
	if first == "" and _picked >= 0 and not _raised.bars.is_empty() and deck.saga.barred.is_empty():
		first = CardFace.REMOVES + "\n"
	_raised.say(first + str(said[0]))


func _draw_signs() -> void:
	if deck == null:
		return
	# Only the cards of the leaf that lies open, and of them those that are there.
	var first := _lying * SPREAD
	var there: Array = range(first, mini(first + SPREAD, mini(_cards.size(), _signed.size()))).filter(func(i: int) -> bool: return _cards[i].modulate.a >= 1.0)
	CardSigns.draw(_signs, there, _signed, _places, Vector2.ZERO, _share, _beat)


## A click or accept on a card of the open tab buys nothing: it lifts the card off the page, large, with what it
## says under it and the button that is the one way to pay, and the mark goes to that button where there is one.
## A click anywhere, Esc, or accept on the card again lets it down.
func pick(at: int) -> void:
	if _picked == at:
		_drop()
		return
	_picked = at
	_lifted = at
	_on = at
	_refresh()
	UiSound.accept()
	if _raised.buy.visible:
		_raised.buy.mark_quietly()


## The button under the shown card was pressed: what the card the mark was on offers is done, if he can pay.
func press(at: int) -> void:
	var offered := deck.offer(_tab, _keys[at])
	if offered.is_empty():
		return
	if offered[2] != "":
		UiSound.deny()
		return
	_spend(at)


## What the card offers is done: an upgrade, a rune or an artifact bought, or a rune made his main one.
func _spend(at: int) -> void:
	var key: Variant = _keys[at]
	var taken := deck.take(_tab, key)
	if taken == Cards.Taken.NOTHING:
		UiSound.deny()
		return
	# One that becomes his sounds when it turns over.
	Sound.play(&"power_up" if taken == Cards.Taken.CHOSEN else &"equip")
	if lesson.is_on() and taken != Cards.Taken.CHOSEN:
		lesson.step = CardLesson.Step.BOUGHT
		deck.saga.end_cards_lesson()
	_bought(key, taken == Cards.Taken.NEW)


## One that has just become his still lies on its back while it turns over.
func _dress(shown: DealtCard, key: Variant) -> void:
	CardFace.dress(shown, deck, _tab, key, -1, -1, _is_turning(key))


## The mark is on a card: he looks at it.
func _look(tab: int, key: Variant) -> void:
	if deck.look(tab, key):
		_refresh.call_deferred()


## Its card says the new price, or what he can do with it now, and is struck by light. One that has just become
## his (`first`) lies on its back a moment and turns over: only then is its picture seen.
func _bought(key: Variant, first: bool) -> void:
	# What he buys here he is looking at.
	_look(_tab, key)
	if first:
		_turning = key
	_refresh()
	var bought := card(key)
	if first:
		_raised.shown.unlock()
		if bought != null:
			bought.unlock()
		return
	if bought != null:
		bought.burst(bought.rank)
	_raised.shown.struck = 1.0


func _draw() -> void:
	super()
	if deck == null or _tab < 0:
		return
	_draw_book()
	if _enter < ENTER:
		return
	# The arrow that points back, before Done.
	var back := content.position + _done.position + Vector2(-12.0, _done.size.y / 2.0)
	var arrow := PackedVector2Array([back + Vector2(-20, 0), back + Vector2(0, -13), back + Vector2(-6, 0), back + Vector2(0, 13)])
	draw_colored_polygon(arrow, Palette.LIT if _done.has_focus() else Palette.IDLE)
	var foot := content.position + Vector2(0.0, content.size.y - 12.0)
	# How much of the whole book is his, as a bar and in numbers.
	var whole := deck.in_all()
	var bar := Rect2(foot.x + 4.0, foot.y - 13.0, 130.0, 10.0)
	draw_rect(bar.grow(2.0), Palette.INK)
	draw_rect(bar, Palette.PANEL)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * whole[0] / float(maxi(whole[1], 1)), bar.size.y)), Palette.GOLD)
	TitleCard.draw_text(self, "%d / %d collected" % whole, Vector2(bar.end.x + 12.0, foot.y), TypeScale.SMALL, Palette.TEXT, TypeScale.outline_of(TypeScale.SMALL))


## The book, in cut paper (BookArt). As the collection opens it comes up shut from under the screen, stops in the
## middle, and its front board swings over to lie as the left half.
func _draw_book() -> void:
	var half := _book.half_size()
	_book.art.cut(half)
	var fold := content.position + _book.rect.position + Vector2(half.x, 0.0)
	# The right half lies there all along, under the board while the book is shut.
	_book.art.draw_half(self, fold, 1.0, Vector2.ZERO, OpenBook.page_no(_tab, _lying, true))
	_book.draw_words(self, fold, true, _tab, TITLES[_tab], _lying, pages(), _counted)
	if _enter < ENTER:
		return
	_book.art.draw_half(self, fold, -1.0, Vector2.ZERO, OpenBook.page_no(_tab, _lying, false))
	_book.draw_words(self, fold - Vector2(half.x, 0.0), false, _tab, TITLES[_tab], _lying, pages(), _counted)
	if _keys.is_empty() and only_buyable:
		var none := "Nothing here that you can pay for now."
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(fold.x - half.x / 2.0 - font.get_string_size(none, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x / 2.0, fold.y + half.y * 0.45), none, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY, Palette.INK)
