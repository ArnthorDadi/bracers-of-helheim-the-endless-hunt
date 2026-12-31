class_name CollectionView
extends ScreenFrame
## A page of the start menu, in six tabs, and every thing on it a collectable card (DealtCard): the upgrades his souls
## buy, the main and the support runes his souls carve, the artifacts and the secondary weapons he has held, and the
## enemies he has met. Q and E go between the tabs. The cards of a tab lie side by side, as large as they all fit,
## and the one the mark is on is shown at its full size beside them, with a line under it for what a click does.
## A secondary weapon he has never held and an enemy he has never met lie face down. A rune he does not know and an
## artifact he has never held are shown, dimmed, with their price: souls buy them.
## A rune, an artifact and a secondary weapon are shown as the best of that card he has held on any hunt: worn,
## plain or mint (Inventory.best).
## The button under the shown card buys an upgrade, a rune or an artifact, and makes a main rune he knows the one
## every hunt begins with. A click on a card only takes the mark to that button.

## A tab of the book: a ribbon that lies between its leaves with only its end showing, and on its end a sign of
## what it is. With the pointer on it, it alone comes out (`out`, 0 to 1) and says its name. The open one shows a
## little more of itself.
class Bookmark extends Control:
	signal chosen
	const OUT := 152.0
	const SHY := 128.0
	const TIP := 36.0
	const TIP_OPEN := 52.0
	enum Sign { UPGRADES, MAINS, SUPPORTS, ARTIFACTS, SECONDARIES, ENEMIES, RISES, SOULS }
	var sign := Sign.UPGRADES
	## Seconds it stays out with no pointer on it: after its tab was stepped to by key.
	var held := 0.0
	var _slid := 0.0
	const TALL := 34.0
	var words := ""
	var ribbon := Palette.LIT
	var open := false:
		set(value):
			open = value
			out = out
	var out := 0.0:
		set(value):
			out = value
			size = Vector2(lerpf(TIP_OPEN if open else TIP, OUT if open else SHY, out), TALL)
			queue_redraw()
	## Said small at its end: how many of the tab's things are his. And whether one of them is new.
	var count := "":
		set(value):
			count = value
			queue_redraw()
	var fresh := false:
		set(value):
			fresh = value
			queue_redraw()

	func _init(said: String, color: Color, shown: Sign) -> void:
		words = said
		ribbon = color
		sign = shown
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		out = 0.0
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			UiSound.move()
			chosen.emit()

	func _process(delta: float) -> void:
		held = maxf(0.0, held - delta)
		var over := is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		_slid = move_toward(_slid, 1.0 if over or held > 0.0 else 0.0, delta * 6.0)
		var eased := smoothstep(0.0, 1.0, _slid)
		if not is_equal_approx(eased, out):
			out = eased

	## The sign at the ribbon's end, cut plain in one colour, about `r` to each side of `at`.
	static func draw_sign(on: CanvasItem, sign: int, at: Vector2, r: float, ink: Color, under: Color) -> void:
		match sign:
			Sign.UPGRADES:
				for step: float in [-0.45, 0.45]:
					on.draw_polyline(PackedVector2Array([at + Vector2(-r * 0.8, r * (step + 0.35)), at + Vector2(0, r * (step - 0.45)), at + Vector2(r * 0.8, r * (step + 0.35))]), ink, 2.4, true)
			Sign.MAINS:
				# A sword, point up.
				on.draw_line(at + Vector2(-r * 0.75, r * 0.75), at + Vector2(r * 0.8, -r * 0.8), ink, 2.6, true)
				on.draw_line(at + Vector2(-r * 0.75, -r * 0.05), at + Vector2(0.0, r * 0.7), ink, 2.4, true)
			Sign.SUPPORTS:
				# A rune: a stave with two arms.
				on.draw_line(at + Vector2(-r * 0.3, -r), at + Vector2(-r * 0.3, r), ink, 2.4, true)
				on.draw_line(at + Vector2(-r * 0.3, -r * 0.2), at + Vector2(r * 0.7, -r), ink, 2.2, true)
				on.draw_line(at + Vector2(-r * 0.3, r * 0.5), at + Vector2(r * 0.7, -r * 0.3), ink, 2.2, true)
			Sign.ARTIFACTS:
				# A ring with a stone.
				on.draw_arc(at + Vector2(0.0, r * 0.3), r * 0.65, 0.0, TAU, 20, ink, 2.4, true)
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -r * 1.05), at + Vector2(r * 0.45, -r * 0.55), at + Vector2(0.0, -r * 0.05), at + Vector2(-r * 0.45, -r * 0.55)]), ink)
			Sign.SECONDARIES:
				# An axe.
				on.draw_line(at + Vector2(-r * 0.6, r), at + Vector2(r * 0.25, -r), ink, 2.4, true)
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(r * 0.05, -r * 0.85), at + Vector2(r * 0.95, -r * 0.9), at + Vector2(r * 0.9, r * 0.15), at + Vector2(-r * 0.15, -r * 0.25)]), ink)
			Sign.ENEMIES:
				# A skull.
				on.draw_circle(at + Vector2(0.0, -r * 0.2), r * 0.8, ink)
				on.draw_rect(Rect2(at + Vector2(-r * 0.45, r * 0.3), Vector2(r * 0.9, r * 0.6)), ink)
				for side: float in [-1.0, 1.0]:
					on.draw_circle(at + Vector2(side * r * 0.34, -r * 0.2), r * 0.22, under)
			Sign.RISES:
				# A star of four points: what a level gives.
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(r * 0.28, -r * 0.28), at + Vector2(r, 0.0), at + Vector2(r * 0.28, r * 0.28),
					at + Vector2(0.0, r), at + Vector2(-r * 0.28, r * 0.28), at + Vector2(-r, 0.0), at + Vector2(-r * 0.28, -r * 0.28)]), ink)
			Sign.SOULS:
				# A drop, as souls are shown.
				on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -r), at + Vector2(r * 0.7, r * 0.2), at + Vector2(r * 0.45, r * 0.8), at + Vector2(0.0, r), at + Vector2(-r * 0.45, r * 0.8), at + Vector2(-r * 0.7, r * 0.2)]), ink)

	func _draw() -> void:
		var over := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		var fill := ribbon.lightened(0.16) if open or over else ribbon
		# A ribbon with a notch cut in its end.
		var cut := 10.0
		var shape := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - cut, size.y / 2.0), size, Vector2(0, size.y)])
		draw_colored_polygon(shape, fill)
		draw_polyline(shape, Palette.INK, 2.0)
		# Pale on a dark dye, ink on a pale one.
		var plain := Palette.INK if fill.get_luminance() > 0.42 else Palette.WOOL
		var sign_room := 24.0
		draw_sign(self, sign, Vector2(size.x - cut - sign_room / 2.0, size.y / 2.0), 7.5, plain, fill)
		if fresh:
			draw_circle(Vector2(size.x - cut - 2.0, 5.0), 5.5, Palette.INK)
			draw_circle(Vector2(size.x - cut - 2.0, 5.0), 3.5, Palette.GOLD)
		if out < 0.7:
			return
		var ink := Palette.faded(plain, (out - 0.7) / 0.3)
		var letters := TypeScale.SMALL
		var font := ThemeDB.fallback_font
		var small := letters - 3
		var counted := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + (6.0 if count != "" else 0.0)
		var room := size.x - cut - 14.0 - counted - sign_room
		var said := words if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x <= room else words.split(" ")[0]
		var line := (size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2.0
		draw_string(font, Vector2(8.0, line), said, HORIZONTAL_ALIGNMENT_LEFT, room + 2.0, letters, ink)
		draw_string(font, Vector2(size.x - cut - sign_room - counted, line - 1.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)


## Beside the book: turns a page back or on. A cut arrow of paper. Not there when there is no page that way.
class PageArrow extends Control:
	signal chosen
	var way := 1

	func _init(to: int) -> void:
		way = to
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		size = Vector2(40, 64)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			chosen.emit()

	func _draw() -> void:
		var over := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		var tip := size.x if way > 0 else 0.0
		var back := 0.0 if way > 0 else size.x
		var shape := PackedVector2Array([Vector2(back, 0), Vector2(tip, size.y / 2.0), Vector2(back, size.y), Vector2(lerpf(back, tip, 0.3), size.y / 2.0)])
		draw_colored_polygon(Transform2D(0.0, Vector2(4, 5)) * shape, Palette.faded(Palette.INK, 0.5))
		draw_colored_polygon(shape, Palette.LIT if over else Palette.PAGE)
		shape.append(shape[0])
		draw_polyline(shape, Palette.INK, 2.0)


enum Tab { UPGRADES, MAINS, SUPPORTS, ARTIFACTS, SIDES, ENEMIES, RISES }

const TITLES: Array[String] = ["Upgrades", "Main skills", "Support skills", "Artifacts", "Secondary weapons", "Enemies", "Level-up cards"]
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
## A lifted card is this share of its full size, and comes up and goes down this fast.
const LIFTED := 1.2
## With the keepings he has had of it beside it, two cards and three are this share, and stand this far apart.
const LIFTED_SHARES: Array[float] = [1.2, 1.2, 1.0, 0.85]
const LIFTED_GAP := 30.0
## How far under its card a button that keeps a worse keeping out stands, and how much room the row of them takes.
const BAR_UNDER := 4.0
const BAR_TALL := 44.0
## The room between two ribbons.
const RIBBON_GAP := 6.0
const LIFT_SPEED := 5.5
## The cover shows this far around the pages, the cards keep this far from a page's edge, and a page takes this
## long to turn.
const PAGE_PAD := 20.0
const TURN := 0.6
## Done stands this far over the book, at its left, behind an arrow that points back.
const DONE_OVER := 66.0
## The leaf that turns is this many strips, and its fold follows its outer edge by this share of the turn.
const LEAF_STRIPS := 16
const LEAF_LAG := 0.6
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
## The words under a lifted card are this wide.
const SHOWN_WIDE := 420.0
## A picture for each upgrade: one of RuneArt's.
const UPGRADE_PICTURES: Array[StringName] = [&"rest", &"mercy", &"relic_hide", &"rage", &"reach", &"tide", &"awl", &"relic_cloak", &"eye", &"mercy"]
## An upgrade's card is rarer the more of its ranks he has: none, some, half, all.
const UPGRADE_RANKS: Array[float] = [0.0, 0.01, 0.5, 1.0]
## A keeping in words, as Keeping counts them.
const KEPT_WORDS: Array[String] = ["plain", "worn", "mint"]

var inventory: Inventory
var tabs := MenuTabs.new(TITLES, 0.0)
## The cards lie on a sheet over the book. Those of the leaf that lies open show: `_page` is the one he turned
## to, and `_lying` the one whose cards are there, which follows once the leaf that turns has left the page.
var _shelf := Control.new()
var _sheet := Control.new()
var _page := 0
var _lying := 0
var _marks: Array[Bookmark] = []
## The book on the page, and the left page's leaf as it turns: how far, 1 when it lies, and which way (1 on, -1 back).
var _book := Rect2()
var _turn := 1.0
var _turn_way := 1
var _leaf := Control.new()
var _art := BookArt.new()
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
## A page is printed with what lies on it, so that it can bend with the leaf that turns and swing with the board
## that opens: the left one with a page of cards, the right one with the shown card and its words. `_printing`
## frames pass before a print is used, for the cards to be drawn on it.
var _print_left := SubViewport.new()
var _print_right := SubViewport.new()
var _printing := 0
## A leaf that turns into the next or the last tab: the tab to open once the faces of the leaf are printed, and
## which way. While such a leaf goes on, the page it will land on still shows its old cards, printed (`_covered`).
var _print_under := SubViewport.new()
var _tab_next := -1
var _tab_way := 1
## Whether the first card of the tab it turns into gets the mark: when he walked there with the keys.
var _tab_marked := true
## A leaf turned into the tab before lands on its last page. A ribbon opens a tab at its first.
var _tab_at_end := true
## How many leaves go over in a turn: one, or as many as lie between here and the tab whose ribbon he took, up to
## `RIFFLE_MOST`. Then each takes `RIFFLE` seconds and starts `RIFFLE_GAP` after the one before. All but the first
## and the last are bare: `_blank_left` and `_blank_right` are a leaf with nothing on it.
const RIFFLE_MOST := 8
const RIFFLE := 0.34
const RIFFLE_GAP := 0.085
var _leaves := 1
var _leaves_next := 1
var _flipped := 1
var _blank_left := SubViewport.new()
var _blank_right := SubViewport.new()
var _covered := false
## A leaf that has landed is still there for `SETTLE` seconds, going clear over the cards that are under it now.
const SETTLE := 0.2
var _settle := 0.0
## Over everything on the book while it opens: its front board, and then the inside of it with the first page.
var _board := Control.new()
var _next := PageArrow.new(1)
var only_buyable := false
var _enter := ENTER + SHOWS
var _opened := true
## How many of the open tab are his, as the right page's head says it.
var _counted := ""
## The card he clicked comes up off the page to the middle, large, and the book goes dim behind it: how far up it
## is, which card, and the dark between it and the book. A click anywhere lets it down again.
var _lift := 0.0
var _lifted := -1
var _veil := Control.new()
## Beside a lifted card that is his: a card for each worse keeping he has had of it, and under each a button that
## keeps it out of his hunts for souls, or lets it back in. `_under` is the line of those buttons and `_buy`.
var _extras: Array[DealtCard] = []
var _bars: Array[CarvedButton] = []
var _under: Array[Control] = []
var _kinds := 1
var _tab := -1
## The cards of the open tab, and what each is: an upgrade's place, a rune's or an artifact's id, an enemy's name.
var _cards: Array[DealtCard] = []
var _keys: Array = []
## Rows of things the mark walks, from the top to "Done".
var _lines: Array[Array] = []
## The card the mark is on, at full size: seen only while it is lifted. And the words under it.
var _shown := DealtCard.new()
var _says := Label.new()
var _on := 0
## The place of the card he clicked, which is lifted, or -1 for none.
var _picked := -1
## The cost on the shown card swells and wiggles for `NUDGE` seconds every `NUDGE_EVERY`, while he can pay.
const NUDGE_EVERY := 2.8
const NUDGE := 0.55
const NUDGE_GROWN := 0.45
const NUDGE_LEAN := 0.16
var _nudge := 0.0
var _places: Array[Vector2] = []
var _done := CarvedButton.new("Done")
## Under the lifted card: buys it, carves it or makes it his main rune. Hidden where there is nothing to do.
var _buy := CarvedButton.new("Buy")
## How fast the shake of a card that bursts dies, in pixels a second, and how fast what he owns counts down.
const SHAKE_FADE := 40.0
const COUNT_SPEED := 9.0
var _shake := 0.0
## The thing whose card is turning away after he bought it: it keeps its old face until its back is up.
var _turning: Variant = null
## What the purse says he has: it counts down to what he has after he has paid.
var _souls_said := 0.0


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
	_shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown.focus_mode = Control.FOCUS_NONE
	_shown.lit = true
	content.add_child(_shown)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.add_theme_font_size_override(&"font_size", TypeScale.BODY)
	_says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_says)
	_done.chosen.connect(close)
	content.add_child(_done)
	_buy.height = TypeScale.CARVED_LIST
	_buy.chosen.connect(func() -> void: press(_on))
	content.add_child(_buy)
	_only.chosen.connect(func() -> void:
		only_buyable = not only_buyable
		show_tab(_tab))
	content.add_child(_only)
	_signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_signs.draw.connect(_draw_signs)
	_sheet.add_child(_signs)
	for view: SubViewport in [_print_left, _print_right, _print_under, _blank_left, _blank_right]:
		view.transparent_bg = true
		view.gui_disable_input = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaf.draw.connect(func() -> void: _draw_leaf(_leaf))
	content.add_child(_leaf)
	# Sized, or the engine takes them for nothing and leaves out what they draw.
	for layer: Control in [_board, _leaf, _signs]:
		layer.size = BOX
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	content.add_child(_board)
	# The dark behind a lifted card, over all of the book, and the card and what is under it over that.
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.draw.connect(func() -> void: _veil.draw_rect(Rect2(Vector2.ZERO, _veil.size), Palette.faded(Palette.INK, 0.66 * smoothstep(0.0, 1.0, _lift))))
	_veil.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_veil.accept_event()
			_drop())
	content.add_child(_veil)
	for over: Control in [_shown, _says, _buy]:
		content.move_child(over, -1)
	_shown.backed.connect(_turned)
	_shown.jolted.connect(func(far: float) -> void:
		_shake = maxf(_shake, far * 2.0)
		Sound.play(&"power_up"))


## Opens on Done: Enter held from the menu buys nothing.
func open() -> void:
	super()
	_done.position = Vector2(30.0, -DONE_OVER)
	_souls_said = inventory.souls
	# A save from before new things were marked: all he has, he has looked at.
	if not inventory.looked_known:
		inventory.looked_known = true
		for tab: int in TITLES.size():
			for key: Variant in keys_of(tab):
				if has(tab, key) and not inventory.looked.has(_name_of(tab, key)):
					inventory.looked.append(_name_of(tab, key))
	# How well kept a thing was when he last looked is kept from now on: what he has looked at, he saw as it is.
	for tab: int in TITLES.size():
		for key: Variant in keys_of(tab):
			var named := _name_of(tab, key)
			if inventory.looked.has(named) and not inventory.looked_tiers.has(named):
				inventory.looked_tiers[named] = _standing(tab, key)
	_enter = 0.0 if Settings.screen_effects else ENTER + SHOWS
	_opened = _enter > 0.0
	_after_open.call_deferred()
	if not _opened:
		Sound.play(&"card_flip", -6.0, 0.7)
	show_tab(maxi(_tab, 0), false)
	_done.mark_quietly()


func _after_open() -> void:
	if _enter < ENTER:
		_print(_print_left, false, page())


## Where content stands when the book lies open in its place, and how far off that the book is as it comes.
func _home() -> Vector2:
	return box().position + Vector2(SIDE, TOP + CONTENT_AT)


func _opened_by() -> float:
	return smoothstep(RISE + HELD, ENTER, _enter)


func _book_off() -> Vector2:
	var risen := clampf(_enter / RISE, 0.0, 1.0)
	# Shut, its middle is the page's middle. Open, its fold is.
	return Vector2(-_book.size.x / 4.0 * (1.0 - _opened_by()), pow(1.0 - risen, 3.0) * (size.y - _home().y + 60.0))


## A half of the book, in content's own coordinates.
func _half_rect(right: bool) -> Rect2:
	return Rect2(_book.position + Vector2(_book.size.x / 2.0 if right else 0.0, 0.0), Vector2(_book.size.x / 2.0, _book.size.y))


## Prints a half: its leaf, what is written on it, and the cards that lie on it when leaf `at_page` is open.
func _print(view: SubViewport, right: bool, at_page: int) -> void:
	for old: Node in view.get_children():
		view.remove_child(old)
		old.queue_free()
	var half := _half_rect(right)
	_art.cut(half.size)
	view.size = Vector2i(half.size.ceil())
	var leaf := Control.new()
	leaf.size = half.size
	# As the tab is now: it may be another by the time the print is used.
	var tab := _tab
	var of_pages := pages()
	var counted := _counted
	leaf.draw.connect(func() -> void:
		_art.draw_leaf(leaf, Vector2(0.0 if right else half.size.x, 0.0), 1.0 if right else -1.0, _page_no(tab, at_page, right))
		_draw_page_words(leaf, Vector2.ZERO, right, tab, at_page, of_pages, counted))
	view.add_child(leaf)
	var first := at_page * SPREAD + (SPREAD / 2 if right else 0)
	for i: int in range(first, mini(first + SPREAD / 2, _keys.size())):
		var card := DealtCard.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_mode = Control.FOCUS_NONE
		card.scale = Vector2.ONE * _share
		card.position = _places[i] - half.position
		view.add_child(card)
		dress(card, _tab, _keys[i])
		# As the card on the page is, from the first: or it would grow dim and fan out again before his eyes.
		card.look_as(_cards[i])
	# And their signs, as they are on the page, so that nothing comes to it when the leaf has landed.
	var signs := Control.new()
	signs.size = half.size
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var which: Array = range(first, mini(first + SPREAD / 2, mini(_keys.size(), _signed.size())))
	var signed := _signed.duplicate()
	var places := _places.duplicate()
	signs.draw.connect(func() -> void: _draw_signs_on(signs, which, signed, places, -half.position))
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
	var lift := move_toward(_lift, 1.0 if _picked >= 0 else 0.0, delta * LIFT_SPEED) if Settings.screen_effects else float(_picked >= 0)
	if lift != _lift:
		_lift = lift
		_veil.queue_redraw()
	var up := smoothstep(0.0, 1.0, _lift)
	_veil.position = -content.global_position
	_veil.size = get_viewport_rect().size
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP if _picked >= 0 else Control.MOUSE_FILTER_IGNORE
	_shown.visible = _lift > 0.0 and _lifted >= 0 and _lifted < _places.size()
	if _shown.visible:
		_shown.scale = Vector2.ONE * lerpf(_share, _lift_share(), up)
		_shown.position = _places[_lifted].lerp(_lifted_at(), up)
	for under: Control in [_says, _buy] + _extras + _bars:
		under.modulate.a = clampf((_lift - 0.6) / 0.4, 0.0, 1.0)
	for extra: DealtCard in _extras:
		extra.visible = _lift > 0.0
	_says.visible = _lift > 0.0
	# A card that bursts shakes the page, and what he paid is counted off his purse.
	_shake = maxf(0.0, _shake - SHAKE_FADE * delta)
	position = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.0 and Settings.screen_effects else Vector2.ZERO
	if inventory != null and (not is_equal_approx(_souls_said, inventory.souls)):
		_souls_said = move_toward(_souls_said, inventory.souls, maxf(1.0, absf(inventory.souls - _souls_said)) * COUNT_SPEED * delta)
		_say_purse()
	_nudge = fmod(_nudge + delta, NUDGE_EVERY)
	var beat := clampf(_nudge / NUDGE, 0.0, 1.0)
	var calls := _buy.visible and _buy.locked == "" and beat < 1.0 and Settings.screen_effects
	_shown.price_lean = NUDGE_LEAN * sin(beat * TAU * 2.0) * (1.0 - beat) if calls else 0.0
	_shown.price_swell = NUDGE_GROWN * sin(beat * PI) if calls else 0.0
	_beat += delta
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
		if _enter >= ENTER and _enter - delta < ENTER and _turn >= 1.0:
			_turn_way = 1
			_settle = SETTLE
	# What lies on the pages is there all along and comes with the book, under its board. The first page of cards
	# is printed inside the board until that lies flat. What is not of the book shows once it is open.
	content.position = (_home() + _book_off()).round()
	for apart: Control in [_done, _prev, _next]:
		apart.modulate.a = clampf((_enter - ENTER) / SHOWS, 0.0, 1.0)
	# A leaf turns once its two faces are printed.
	if _printing > 0:
		_printing -= 1
		_leaf.queue_redraw()
		if _printing == 0 and _tab_next >= 0:
			_switch_tab()
		elif _printing == 0:
			# The cards change under the leaf as it lifts: where it will land, the old ones stay, printed.
			_lying = _page
			_covered = true
	elif _turn < 1.0:
		_turn = minf(1.0, _turn + delta / _turn_total())
		# Each leaf is heard as it lifts.
		while _flipped < _leaves and _turn * _turn_total() >= _flipped * RIFFLE_GAP:
			Sound.play(&"card_flip", -7.0, 1.25 + 0.04 * _flipped)
			_flipped += 1
		queue_redraw()
		_leaf.queue_redraw()
		if _turn >= 1.0:
			_covered = false
			_settle = SETTLE
	elif _settle > 0.0:
		_settle = maxf(0.0, _settle - delta)
		_leaf.queue_redraw()
		if _settle == 0.0:
			for view: SubViewport in [_print_left, _print_right, _print_under]:
				view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# The signs on a print beat as those on the page do.
	if _turn < 1.0 or _settle > 0.0 or _enter < ENTER:
		for view: SubViewport in [_print_left, _print_right, _print_under]:
			if view.get_child_count() > 0:
				(view.get_child(-1) as Control).queue_redraw()
	# A leaf has its own cards and nothing of the one before or after it. As the book opens, those of the left
	# page are printed inside the board, and are there themselves once it lies flat. A lifted one is off the page.
	for i: int in _cards.size():
		var here := i / SPREAD == _lying and (_enter >= ENTER or i % SPREAD >= SPREAD / 2)
		_cards[i].modulate.a = 1.0 if here and not (i == _lifted and _lift > 0.0) else 0.0
		_cards[i].mouse_filter = Control.MOUSE_FILTER_STOP if here else Control.MOUSE_FILTER_IGNORE


## Where a lifted card stands: over the middle of the book.
func _lifted_at() -> Vector2:
	return _kind_at(_kinds - 1)


## How large a lifted card is: smaller with the other keepings of it beside it.
func _lift_share() -> float:
	return LIFTED_SHARES[clampi(_kinds, 0, LIFTED_SHARES.size() - 1)]


## Where each stands in the row over the middle of the book: the worst at the left, the best, which is the lifted
## card itself, at the right.
func _kind_at(place: int) -> Vector2:
	var wide := DealtCard.FACE.x * _lift_share()
	var row := wide * _kinds + LIFTED_GAP * (_kinds - 1)
	return Vector2(_book.get_center().x - row / 2.0 + place * (wide + LIFTED_GAP), _book.get_center().y - DealtCard.FACE.y * _lift_share() / 2.0 - 34.0)


## The name his keepings of a tab's thing are kept by, or "" for one that has none.
static func _kept_key(tab: int, key: Variant) -> String:
	if tab < Tab.MAINS or tab == Tab.ENEMIES:
		return ""
	return _best_key(tab, key)


## The keepings of a thing that he has had, the worst first: all up to the best he has held. None for what is not
## his or has no keeping.
func kinds(tab: int, key: Variant) -> Array[int]:
	var out: Array[int] = []
	if _kept_key(tab, key) == "" or not has(tab, key):
		return out
	for kept: int in [Keeping.WORN, Keeping.PLAIN, Keeping.MINT]:
		if Keeping.worth(kept) <= Keeping.worth(inventory.best_of(_kept_key(tab, key))):
			out.append(kept)
	return out


## Whether he has paid to keep both worse keepings of this out of his hunts.
func is_refined(tab: int, key: Variant) -> bool:
	var named := _kept_key(tab, key)
	return named != "" and inventory.is_barred(named, Keeping.WORN) and inventory.is_barred(named, Keeping.PLAIN)


## Beside the lifted card, the worse keepings he has had of it, and under each the button that keeps it out of
## his hunts or lets it back in.
func _lay_kinds() -> void:
	for old: Control in _extras + _bars:
		content.remove_child(old)
		old.queue_free()
	_extras.clear()
	_bars.clear()
	_under.clear()
	if _picked < 0 or _picked >= _keys.size():
		_under.append(_buy)
		_place_says()
		return
	var key: Variant = _keys[_picked]
	var had := kinds(_tab, key)
	_kinds = maxi(1, had.size())
	var named := _kept_key(_tab, key)
	var foot := _kind_at(0).y + DealtCard.FACE.y * _lift_share()
	for place: int in had.size() - 1:
		var kept := had[place]
		var out := inventory.is_barred(named, kept)
		var card := DealtCard.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_mode = Control.FOCUS_NONE
		card.scale = Vector2.ONE * _lift_share()
		card.position = _kind_at(place)
		content.add_child(card)
		dress(card, _tab, key, kept)
		card.price = ""
		card.aside = out
		card.held = "Kept out of hunts" if out else ""
		card.settle_look()
		_extras.append(card)
		var price := 0 if out else Inventory.bar_price(named, kept)
		var short := price - inventory.souls
		var button := CarvedButton.new("Put back" if out else "Remove")
		button.height = TypeScale.CARVED_LIST
		button.trailing = "" if out else "%d" % price
		# In order: the worn goes out before the plain, and comes back after it.
		button.locked = ("Plain first" if out else "Worn first") if not inventory.bar_in_turn(named, kept) else "%d short" % short if short > 0 else ""
		button.chosen.connect(_bar.bind(kept))
		# The drop that souls are shown by, before what it costs.
		button.draw.connect(func() -> void:
			if button.trailing == "":
				return
			var wide := ThemeDB.fallback_font.get_string_size(button.trailing, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
			Bookmark.draw_sign(button, Bookmark.Sign.SOULS, Vector2(button.size.x - wide - CarvedButton.MARGIN - 10.0, button.size.y / 2.0), 6.0,
				Palette.DIMMED if button.is_locked() else Palette.SOUL, Palette.INK))
		content.add_child(button)
		button.size = button.get_combined_minimum_size() + Vector2(8.0, 0.0)
		button.position = Vector2(card.position.x + DealtCard.FACE.x * _lift_share() / 2.0 - button.size.x / 2.0, foot + BAR_UNDER)
		_bars.append(button)
		_under.append(button)
	_under.append(_buy)
	_place_says()


## Under the row of cards: the buttons that keep a worse one out stand right under their cards, the words under those.
func _place_says() -> void:
	_says.position = Vector2(_book.get_center().x - SHOWN_WIDE / 2.0, _lifted_at().y + DealtCard.FACE.y * _lift_share() + (10.0 if _bars.is_empty() else BAR_UNDER + BAR_TALL))


## Keeps a worse keeping of the lifted card out of his hunts, or lets it back in, for souls.
func _bar(kept: int) -> void:
	if _picked < 0:
		return
	var named := _kept_key(_tab, _keys[_picked])
	var at := kinds(_tab, _keys[_picked]).find(kept)
	if not (inventory.unbar(named, kept) if inventory.is_barred(named, kept) else inventory.bar(named, kept)):
		UiSound.deny()
		return
	Sound.play(&"equip")
	_refresh()
	if at >= 0 and at < _bars.size():
		_bars[at].mark_quietly()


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
	tabs.show_tab(tab)
	for card: DealtCard in _cards:
		_sheet.remove_child(card)
		card.queue_free()
	_cards.clear()
	_places.clear()
	_picked = -1
	_lift = 0.0
	_lifted = -1
	_veil.queue_redraw()
	_keys = keys_of(tab).filter(func(key: Variant) -> bool: return can_buy(tab, key)) if only_buyable else keys_of(tab)
	# The book lies from the top of the page to above Done, and its ribbons hang out at the right.
	# In whole pixels, and each half too: a print of a page is then laid on it pixel for pixel, and is as sharp.
	_book = Rect2(0.0, 0.0, floorf((content.size.x - Bookmark.OUT + 8.0) / 2.0) * 2.0, floorf(content.size.y - _done.get_combined_minimum_size().y - GAP))
	if _blank_left.size != Vector2i((_book.size * Vector2(0.5, 1.0)).ceil()):
		_print_blank(_blank_left, false)
		_print_blank(_blank_right, true)
	var half := _book.size.x / 2.0
	for i: int in _marks.size():
		_marks[i].open = i == tab
		_marks[i].position = Vector2(_book.end.x - BookArt.EDGE - 2.0, BookArt.EDGE + 14.0 + i * (Bookmark.TALL + RIBBON_GAP))
	_only.open = only_buyable
	_only.position = Vector2(_book.end.x - BookArt.EDGE - 2.0, BookArt.EDGE + 28.0 + _marks.size() * (Bookmark.TALL + RIBBON_GAP))
	# The arrows stand under the last ribbon, clear of it: a ribbon that comes out must not lie over one.
	var arrows := maxf(_book.size.y - _next.size.y - 12.0, _only.position.y + Bookmark.TALL + 10.0)
	_prev.position = Vector2(-_prev.size.x - 12.0, arrows)
	_next.position = Vector2(_book.end.x + 12.0, arrows)
	var top := BookArt.EDGE + 10.0 + HEAD + DealtCard.LABEL * 0.6
	var room := Vector2(half - BookArt.EDGE - PAGE_PAD * 2.0, _book.size.y - BookArt.EDGE - PAGE_PAD - top - 14.0)
	var share := minf(((room.x + GAP) / ACROSS - GAP) / DealtCard.FACE.x, ((room.y + GAP) / ROWS - GAP) / DealtCard.FACE.y)
	_share = share
	var cell := DealtCard.FACE * share + Vector2(GAP, GAP)
	# Each page's cards stand in the middle of it.
	var inset := PAGE_PAD + (room.x - (cell.x * ACROSS - GAP)) / 2.0
	var lefts: Array[float] = [BookArt.EDGE + inset, half + inset]
	_shelf.position = _book.position
	_shelf.size = _book.size
	_sheet.position = Vector2.ZERO
	_page = 0
	_lying = 0
	_turn = 1.0
	_settle = 0.0
	_printing = 0
	_covered = false
	_leaf.queue_redraw()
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
	_kinds = 1
	_lay_kinds()
	_lines.append(_under)
	_says.size = Vector2(SHOWN_WIDE, 0)
	_place_says()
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


## Every page of the book has a number of its own, by which its leaf is cut: no two are stained or worn alike.
## The bare leaves that go by between two tabs have one too.
const BARE_PAGE := 9000
static func _page_no(tab: int, at_page: int, right: bool) -> int:
	return 1 + tab * 64 + at_page * 2 + int(right)


## A bare leaf of a half: what goes by between the first and the last of many leaves.
func _print_blank(view: SubViewport, right: bool) -> void:
	for old: Node in view.get_children():
		view.remove_child(old)
		old.queue_free()
	var half := _half_rect(right)
	_art.cut(half.size)
	view.size = Vector2i(half.size.ceil())
	var leaf := Control.new()
	leaf.size = half.size
	leaf.draw.connect(func() -> void: _art.draw_leaf(leaf, Vector2(0.0 if right else half.size.x, 0.0), 1.0 if right else -1.0, BARE_PAGE))
	view.add_child(leaf)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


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
		between += maxi(1, ceili(keys_of(other).size() / float(SPREAD)))
	if not marked:
		var has_mark := get_viewport().gui_get_focus_owner()
		if has_mark is DealtCard and _cards.has(has_mark):
			has_mark.release_focus()
	_begin_tab_turn(tab, way, marked, false, clampi(between, 1, RIFFLE_MOST))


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
	_print(_print_right if way > 0 else _print_left, way > 0, page())
	_print(_print_under, way < 0, page())
	_printing = 3


func _switch_tab() -> void:
	var way := _tab_way
	var to := _tab_next
	_tab_next = -1
	show_tab(to, _tab_marked)
	if way < 0 and _tab_at_end:
		_to_last_page(_tab_marked)
	_leaves = _leaves_next
	_flipped = 1
	# Its back is the page of the new tab that it lands as.
	_print(_print_left if way > 0 else _print_right, way < 0, page())
	_covered = true
	_turn_way = way
	_turn = 0.0
	_show_arrows()
	Sound.play(&"card_flip", -4.0, 1.2)
	queue_redraw()
	_leaf.queue_redraw()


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
	_turn_way = 1 if to > from else -1
	_page = to
	# The leaf has the page it lifts off on its face and the page it lands as on its back. Where it will land,
	# the old page stays until then, printed. The cards themselves change under it as it lifts.
	if Settings.screen_effects:
		_print(_print_right, true, from if _turn_way > 0 else to)
		_print(_print_left, false, to if _turn_way > 0 else from)
		_print(_print_under, _turn_way < 0, from)
		_leaves = 1
		_turn = 0.0
		_printing = 3
	else:
		_lying = to
	_show_arrows()
	Sound.play(&"card_flip", -4.0, 1.2)
	queue_redraw()


## What a tab holds, in its order.
func keys_of(tab: int) -> Array:
	match tab:
		Tab.UPGRADES:
			return Array(Boons.offered())
		Tab.MAINS:
			return runes().filter(func(rune: Rune) -> bool: return rune.is_skill()).map(func(rune: Rune) -> StringName: return rune.id)
		Tab.SUPPORTS:
			return runes().filter(func(rune: Rune) -> bool: return not rune.is_skill()).map(func(rune: Rune) -> StringName: return rune.id)
		Tab.ARTIFACTS:
			return Array(artifacts())
		Tab.SIDES:
			return Array(Growth.SIDE)
		Tab.RISES:
			# Blood is never offered.
			return range(Growth.RISES.size()).filter(func(rise: int) -> bool: return rise != Growth.BLOOD)
	return Array(enemies())


## The card of the open tab for this thing, or null.
func card(key: Variant) -> DealtCard:
	var at := _keys.find(key)
	return _cards[at] if at >= 0 else null


## Whether he has this thing of a tab: an upgrade's first rank, a rune he knows, an artifact found, a weapon held, an
## enemy met.
func has(tab: int, key: Variant) -> bool:
	match tab:
		Tab.UPGRADES:
			return inventory.boons.ranks[key] > 0
		Tab.MAINS, Tab.SUPPORTS:
			return inventory.known.has(key)
		Tab.ARTIFACTS:
			return inventory.seen.has(key)
		Tab.SIDES:
			return has_held(key)
		Tab.RISES:
			return inventory.best.has(Inventory.RISE + str(key))
	return has_met(key)


## How many of a tab's things are his.
func count(tab: int) -> int:
	return keys_of(tab).filter(func(key: Variant) -> bool: return has(tab, key)).size()


## The runes a hunt has a use for, the skills first.
static func runes() -> Array[Rune]:
	var here := RuneLibrary.all().filter(func(rune: Rune) -> bool: return not Bare.NO_RUNES.has(rune.id))
	return here.filter(func(rune: Rune) -> bool: return rune.is_skill()) + here.filter(func(rune: Rune) -> bool: return not rune.is_skill())


## Every enemy there is to meet, by name: the kinds of the dead with a way of their own, then the bosses.
static func enemies() -> Array[String]:
	var names: Array[String] = []
	for kind: Array in Bestiary.KINDS:
		names.append(kind[0])
	return names + Level.BOSS_TITLES


static func scene_of(title: String) -> String:
	var boss := Level.BOSS_TITLES.find(title)
	if boss >= 0:
		return Level.BOSSES[boss].resource_path
	return Bestiary.KINDS.filter(func(kind: Array) -> bool: return kind[0] == title)[0][1]


## Whether he has seen this enemy. A boss he has slain he has met, whatever his save says of it.
func has_met(title: String) -> bool:
	var boss := Level.BOSS_TITLES.find(title)
	return inventory.met.has(title) or (boss >= 0 and inventory.trophies[boss] > 0)


## Whether he has ever held this side weapon.
func has_held(id: StringName) -> bool:
	return inventory.met.has(Inventory.SIDE + id)


## The artifacts a hunt can turn up.
static func artifacts() -> Array[StringName]:
	var ids: Array[StringName] = []
	for one: Array in Artifacts.here():
		if Bare.minutes > 0.0 or not Artifacts.touches(one[0], &"stage_time"):
			ids.append(one[0])
	return ids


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
		dress(_cards[i], _tab, _keys[i])
	_counted = "%d / %d" % [count(_tab), keys_of(_tab).size()]
	_signed.clear()
	for key: Variant in _keys:
		_signed.append([can_buy(_tab, key), is_new(_tab, key), pips(_tab, key), is_raised(_tab, key),
			(inventory.barred.get(_kept_key(_tab, key), []) as Array).map(func(kept: int) -> int: return Keeping.worth(kept))])
	for tab: int in _marks.size():
		var all := keys_of(tab)
		_marks[tab].count = "%d/%d" % [count(tab), all.size()]
		_marks[tab].fresh = all.any(func(key: Variant) -> bool: return is_new(tab, key))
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
		_lay_kinds()
	else:
		for button: CarvedButton in _bars:
			button.visible = false
	_offer()
	_link()
	if _keys.is_empty():
		_says.text = ""
		_says.max_lines_visible = -1
		_says.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		return
	# One that is still going down keeps its face, whatever the mark is on by then.
	dress(_shown, _tab, _keys[_lifted if _picked < 0 and _lift > 0.0 and _lifted >= 0 and _lifted < _keys.size() else _on])
	var said := says(_tab, _keys[_on])
	# With both worse keepings out, the lifted card comes legendary more often: said first.
	_says.text = ("Worn and plain are out: it comes legendary 1 time in 10.\n" if _picked >= 0 and is_refined(_tab, _keys[_on]) else "") + str(said[0])
	# Never down into the button under it.
	_says.max_lines_visible = 1 if _buy.visible else -1
	# Cut short only there: with no height of its own, a label that trims shows none of many lines.
	_says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if _buy.visible else TextServer.OVERRUN_NO_TRIMMING
	# Pale, on the dark behind the lifted card.
	_says.add_theme_color_override(&"font_color", Palette.TEXT)


## What the button under the shown card does now: [its word, the price beside it, why he cannot], or [] for none.
func offer(tab: int, key: Variant) -> Array:
	match tab:
		Tab.UPGRADES:
			var price := inventory.boons.cost(key)
			if price == 0:
				return []
			var short := price - inventory.souls
			return ["Buy a rank", "%d %s" % [price, "soul" if price == 1 else "souls"], "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
		Tab.MAINS, Tab.SUPPORTS:
			var rune := RuneLibrary.find(key)
			if not inventory.known.has(key):
				var short := Inventory.rune_price(rune) - inventory.souls
				return ["Carve it", "%d souls" % Inventory.rune_price(rune), "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
			if rune.is_skill() and key != inventory.main_rune:
				return ["Make it your main rune", "", ""]
		Tab.ARTIFACTS:
			if not inventory.seen.has(key):
				var short := Inventory.artifact_price(key) - inventory.souls
				return ["Buy it", "%d souls" % Inventory.artifact_price(key), "Need %d more %s" % [short, "soul" if short == 1 else "souls"] if short > 0 else ""]
	return []


func _offer() -> void:
	var offered := offer(_tab, _keys[_on]) if not _keys.is_empty() else []
	var marked := _buy.has_focus()
	_buy.visible = not offered.is_empty() and _picked >= 0
	if _buy.visible:
		_buy.custom_minimum_size = Vector2.ZERO
		# The card says what it costs. The button only says what he lacks, when he lacks it.
		_buy.trailing = ""
		_buy.locked = offered[2]
		_buy.set_label(offered[0])
		_buy.size = _buy.get_combined_minimum_size()
		_buy.position = Vector2(_lifted_at().x + DealtCard.FACE.x * _lift_share() / 2.0 - _buy.get_combined_minimum_size().x / 2.0, _says.position.y + 34.0)
	elif marked and _on < _cards.size():
		_cards[_on].mark_quietly()


## Makes a card say all of one thing: which game it is of, its name, picture and words, and how rare it looks.
## The best keeping he has held of a card, or `as_kept` where a card is to show another one.
func _kept_as(named: String, as_kept: int) -> int:
	return as_kept if as_kept >= 0 else inventory.shown_kept(named)


func dress(shown: DealtCard, tab: int, key: Variant, as_kept := -1) -> void:
	var mine: bool = has(tab, key) and not _is_turning(key)
	shown.face_down = not mine and tab > Tab.ARTIFACTS
	shown.aside = not mine and tab <= Tab.ARTIFACTS
	shown.kept = DealtCard.Kept.PLAINLY
	shown.tag = ""
	shown.held = ""
	shown.draw_window = Callable()
	# What it costs stands at the right end of its foot: only the number, after the picture of souls.
	var offered := offer(tab, key) if not _is_turning(key) else []
	shown.price = str(str(offered[1]).to_int()) if not offered.is_empty() and offered[1] != "" else ""
	match tab:
		Tab.UPGRADES:
			var boon: int = key
			var rank: int = inventory.boons.ranks[boon]
			var price := inventory.boons.cost(boon)
			shown.suit = DealtCard.Suit.RISE
			shown.title = Boons.ALL[boon][0]
			shown.body = Boons.gives(boon)
			shown.note = "Upgrade"
			shown.note_color = Palette.QUIET
			shown.color = Palette.SOUL
			# One he has no rank of keeps its picture in shadow.
			shown.picture = RuneArt.picture(UPGRADE_PICTURES[boon], Palette.SOUL) if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(RuneArt.picture(UPGRADE_PICTURES[boon], Palette.SOUL))
			shown.held = "%d of %d%s" % [rank, Boons.most(boon), "      Full" if price == 0 else ""]
			var share := float(rank) / Boons.most(boon)
			shown.rank = UPGRADE_RANKS.filter(func(from: float) -> bool: return share >= from).size() - 1
		Tab.MAINS, Tab.SUPPORTS:
			var rune := RuneLibrary.find(key)
			var prize := Loot.of_rune(rune)
			var chosen: bool = key == inventory.main_rune
			shown.suit = DealtCard.Suit.RUNE
			shown.title = rune.title
			shown.body = rune.description
			shown.note = HoardView.tag(prize)
			shown.note_color = Palette.QUIET
			shown.color = rune.color
			# One he does not know keeps its picture in shadow.
			shown.picture = RuneArt.texture(rune) if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(RuneArt.texture(rune))
			shown.held = "Your main rune" if chosen else ""
			shown.rank = inventory.rarest_of(Inventory.BEST_RUNE + key) if mine else 0
			shown.kept = Keeping.look(_kept_as(Inventory.BEST_RUNE + key, as_kept)) if mine else DealtCard.Kept.PLAINLY
			shown.note = Keeping.sort(_kept_as(Inventory.BEST_RUNE + key, as_kept), shown.rank, shown.note) if mine else shown.note
		Tab.ARTIFACTS:
			var prize := Loot.of_artifact(key)
			shown.suit = DealtCard.Suit.ARTIFACT
			shown.title = Artifacts.title(key)
			# One he does not have is shown as the worn card souls buy.
			var keeping := _kept_as(Inventory.BEST_ARTIFACT + key, as_kept) if mine else Keeping.WORN
			var rarity := inventory.rarest_of(Inventory.BEST_ARTIFACT + key) if mine else 0
			shown.body = Artifacts.says_kept(key, keeping, rarity)
			shown.note = Keeping.sort(keeping, rarity, HoardView.tag(prize))
			shown.kept = Keeping.look(keeping)
			shown.note_color = Palette.QUIET
			shown.color = Artifacts.tint(key)
			var art := RuneArt.picture(StringName("relic_%s" % key), Artifacts.tint(key))
			shown.picture = art if mine else null
			if not mine:
				shown.draw_window = _draw_shadow.bind(art)
			shown.rank = rarity
		Tab.SIDES:
			var rune := RuneLibrary.find(key)
			var grown: Array = Growth.EVOLVED[Growth.SIDE.find(key)]
			shown.suit = DealtCard.Suit.WEAPON
			shown.title = rune.title if mine else ""
			shown.body = "Strikes by itself at whatever is near. At its highest level it can become %s." % grown[0] if mine else ""
			var keeping := _kept_as(Inventory.SIDE + key, as_kept)
			shown.rank = inventory.rarest_of(Inventory.SIDE + key) if mine else 0
			shown.tag = Keeping.sort(keeping, shown.rank, "Weapon") if mine else ""
			shown.kept = Keeping.look(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.tag_color = rune.color
			shown.color = rune.color
			shown.picture = RuneArt.texture(rune) if mine else null
		Tab.ENEMIES:
			var title: String = key
			var boss := Level.BOSS_TITLES.find(title)
			var elite := Bestiary.tint(title) != Color.WHITE
			# One of the dead is a creature of the game the runes are from.
			shown.suit = DealtCard.Suit.RUNE
			shown.title = title if mine else ""
			shown.body = (Level.BOSS_WAYS[boss] if boss >= 0 else Bestiary.tip(title)) if mine else ""
			# How he is kept is the best of his kind ever slain, and his foot says how many of them fell.
			var best_slain := inventory.shown_kept(Inventory.BEST_ENEMY + title)
			var rarest_slain := inventory.rarest_of(Inventory.BEST_ENEMY + title)
			# A boss was counted by his trophies before the slain were.
			var slain := maxi(inventory.kills_of(title), inventory.trophies[boss] if boss >= 0 else 0)
			shown.note = Keeping.sort(best_slain, rarest_slain, "Boss" if boss >= 0 else "Elite" if elite else "Enemy") if mine else ""
			shown.kept = Keeping.look(best_slain) if mine else DealtCard.Kept.PLAINLY
			shown.note_color = Palette.QUIET
			shown.color = Palette.GOLD if boss >= 0 else Bestiary.tint(title) if elite else Palette.ICE
			shown.picture = null
			if mine:
				shown.draw_window = _draw_dead.bind(Bestiary.picture(scene_of(title)), Bestiary.tint(title))
			shown.held = "" if not mine else "Not yet slain" if slain == 0 else "%d slain" % slain
			# How rare the rarest of his kind ever slain was.
			shown.rank = rarest_slain if mine else 0
		Tab.RISES:
			var place: int = key
			var named := Inventory.RISE + str(place)
			var keeping := _kept_as(named, as_kept)
			var rarity := inventory.rarest_of(named)
			var tint: Color = Growth.RISES[place][5]
			shown.suit = DealtCard.Suit.RISE
			shown.title = Growth.RISES[place][0] if mine else ""
			# What the best card of it he has chosen gave.
			shown.body = StatMod.scaled(str(Growth.RISES[place][1]), Growth.tier_times(Growth.kept_as(place + rarity * Growth.TIER_STEP, keeping))) if mine else ""
			shown.note = Keeping.named(keeping, String(Growth.TIERS[0][0])) if mine else ""
			shown.note_color = Palette.QUIET
			shown.tag = Keeping.named(keeping, String(Growth.TIERS[rarity][0])) if mine and rarity > 0 else ""
			shown.tag_color = Growth.TIERS[rarity][2]
			shown.kept = Keeping.look(keeping) if mine else DealtCard.Kept.PLAINLY
			shown.color = tint
			shown.picture = RuneArt.picture(LevelView.RISE_PICTURES[place], tint) if mine else null
			shown.rank = rarity if mine else 0
	shown.queue_redraw()


## The picture of a card he does not have, in its window: only its shadow, so he wonders what it is.
static func _draw_shadow(canvas: CanvasItem, hole: Rect2, art: Texture2D) -> void:
	var side := minf(hole.size.x, hole.size.y) * 0.8
	canvas.draw_texture_rect(art, Rect2(hole.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false, Palette.INK)


## One of the dead in a card's window: as he stands, as large as it allows.
static func _draw_dead(canvas: CanvasItem, hole: Rect2, pieces: Array[Array], tint: Color) -> void:
	if pieces.is_empty():
		return
	var frame: Vector2 = (pieces[0][1] as Rect2).size
	var room := hole.size - Vector2(12, 12)
	var drawn := frame * minf(room.x / frame.x, room.y / frame.y)
	var into := Rect2(hole.get_center() - drawn / 2.0, drawn)
	for piece: Array in pieces:
		canvas.draw_texture_rect_region(piece[0], into, piece[1], tint)


## The line under the card the mark is on, and its colour: what a click does, or how he comes by it.
func says(tab: int, key: Variant) -> Array:
	match tab:
		Tab.UPGRADES:
			# With the button under it there is room for one short line, and the card says what a rank gives itself:
			# only what all his ranks give together is said here.
			if not offer(tab, key).is_empty():
				var all := StatMod.times(Boons.gives(key), inventory.boons.ranks[key]) if inventory.boons.ranks[key] >= 2 else ""
				return ["You have %s" % all if all != "" else "", Palette.SOUL]
			return ["%s\n%s" % [gives_text(key), soul_line(key)], Palette.SOUL]
		Tab.MAINS, Tab.SUPPORTS:
			if not inventory.known.has(key):
				return ["A bought card comes worn", Palette.SOUL]
			# The button under it has room for one short line above it.
			if not offer(tab, key).is_empty():
				return ["Best held: %s" % KEPT_WORDS[inventory.best_of(Inventory.BEST_RUNE + key)], Palette.SOUL]
			return ["%s\n%s" % [rune_line(RuneLibrary.find(key), inventory), best_words(Inventory.BEST_RUNE + key)], Palette.SOUL]
		Tab.ARTIFACTS:
			return [best_words(Inventory.BEST_ARTIFACT + key) if has(tab, key) else "A bought card comes worn", Palette.SOUL]
		Tab.SIDES:
			var grown: Array = Growth.EVOLVED[Growth.SIDE.find(key)]
			return ["%s\n%s: %s" % [best_words(Inventory.SIDE + key), grown[0], str(grown[2]).to_lower()] if has(tab, key) else "Not yet held. A level can offer a secondary weapon.", Palette.QUIET]
		Tab.RISES:
			return ["The best of it you have chosen: %s." % Keeping.sort(inventory.shown_kept(Inventory.RISE + str(key)), inventory.rarest_of(Inventory.RISE + str(key)), "Card").to_lower() if has(tab, key) else "Not yet chosen. A level offers three of these.", Palette.QUIET]
	if not has(tab, key):
		return ["Not yet met. You will know it when you see it.", Palette.QUIET]
	# What the best of his kind he has slain was, and what a harder one is to him.
	var slain := inventory.best_of(Inventory.BEST_ENEMY + key)
	if inventory.kills_of(key) == 0:
		return ["Slay one, and the next hunt can raise a plain one: %s." % dead_words(Keeping.PLAIN), Palette.QUIET]
	return ["Best slain: %s.%s" % [KEPT_WORDS[slain], "" if slain == Keeping.MINT else " A hunt can raise one %s: %s." % [KEPT_WORDS[Keeping.above(slain)], dead_words(Keeping.above(slain))]], Palette.QUIET]


## What one of the dead kept so has over a worn one: "+50% health, +25% damage, 2x exp".
static func dead_words(kept: int) -> String:
	return "+%d%% health, +%d%% damage, %sx exp" % [roundi((Keeping.DEAD_HEALTH[kept] - 1.0) * 100.0), roundi((Keeping.DEAD_DAMAGE[kept] - 1.0) * 100.0), String.num(Keeping.DEAD_PAYS[kept])]


## Whether he can pay for this now.
func can_buy(tab: int, key: Variant) -> bool:
	var offered := offer(tab, key)
	return not offered.is_empty() and offered[1] != "" and offered[2] == ""


## A thing's name in what he has looked at.
static func _name_of(tab: int, key: Variant) -> String:
	return "%d:%s" % [tab, key]


## Whether this is his and he has not had the mark on it yet. Not upgrades: those he buys here.
func is_new(tab: int, key: Variant) -> bool:
	return tab != Tab.UPGRADES and has(tab, key) and not inventory.looked.has(_name_of(tab, key))


## Whether a hunt has turned this up better kept than it was when he last looked at it.
func is_raised(tab: int, key: Variant) -> bool:
	return not is_new(tab, key) and _standing(tab, key) > int(inventory.looked_tiers.get(_name_of(tab, key), 99))


func _look(tab: int, key: Variant) -> void:
	var seen := is_new(tab, key) or is_raised(tab, key)
	if is_new(tab, key):
		inventory.looked.append(_name_of(tab, key))
	if has(tab, key) and tab != Tab.UPGRADES:
		inventory.looked_tiers[_name_of(tab, key)] = _standing(tab, key)
	if seen:
		inventory.changed.emit()
		_refresh.call_deferred()


## How many keepings of a thing he has had, 0 to 3: worn, then plain, then mint. None for upgrades.
func pips(tab: int, key: Variant) -> int:
	if tab == Tab.UPGRADES or not has(tab, key) or (tab == Tab.ENEMIES and inventory.kills_of(key) == 0):
		return 0
	return [2, 1, 3][inventory.best_of(_best_key(tab, key))]


## The name Inventory keeps the best of a tab's thing by.
static func _best_key(tab: int, key: Variant) -> String:
	return str([Inventory.BEST_RUNE, Inventory.BEST_RUNE, Inventory.BEST_ARTIFACT, Inventory.SIDE, Inventory.BEST_ENEMY, Inventory.RISE][tab - 1]) + str(key)


## How good the best of a thing he has is, as one number: how rare first, then how it was kept. What the star on a
## card is told by.
func _standing(tab: int, key: Variant) -> int:
	return 0 if pips(tab, key) == 0 else inventory.rarest_of(_best_key(tab, key)) * 10 + pips(tab, key)


## How much of everything in the book is his: [his, all].
func in_all() -> Array[int]:
	var his := 0
	var all := 0
	for tab: int in TITLES.size():
		his += count(tab)
		all += keys_of(tab).size()
	return [his, all]


func _draw_signs() -> void:
	if inventory == null:
		return
	# Only the cards of the leaf that lies open, and of them those that are there.
	var first := _lying * SPREAD
	var there: Array = range(first, mini(first + SPREAD, mini(_cards.size(), _signed.size()))).filter(func(i: int) -> bool: return _cards[i].modulate.a >= 1.0)
	_draw_signs_on(_signs, there, _signed, _places, Vector2.ZERO)


## The signs of these cards, on the page itself or on a print of it.
func _draw_signs_on(on: CanvasItem, which: Array, signed: Array, places: Array, off: Vector2) -> void:
	for i: int in which:
		var box := Rect2(places[i] + off, DealtCard.FACE * _share)
		if signed[i][1]:
			var tag := PackedVector2Array([box.position + Vector2(-6, -8), box.position + Vector2(40, -8), box.position + Vector2(34, 1), box.position + Vector2(40, 10), box.position + Vector2(-6, 10)])
			on.draw_colored_polygon(tag, Palette.DANGER)
			on.draw_polyline(tag, Palette.INK, 1.5)
			on.draw_string(ThemeDB.fallback_font, box.position + Vector2(-2, 6), "NEW", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.INK)
		# A star that shines at the top right corner of one that is better kept than when he last looked.
		if signed[i][3]:
			var at := box.position + Vector2(box.size.x - 5.0, 5.0)
			var beat := 0.5 + 0.5 * sin(_beat * 5.0) if Settings.screen_effects else 0.5
			var turned := _beat * 0.7 if Settings.screen_effects else 0.0
			on.draw_circle(at, 15.0 + 4.0 * beat, Palette.faded(Palette.GOLD, 0.16 + 0.14 * beat))
			for ray: int in 4:
				var way := Vector2.from_angle(turned + ray * PI / 2.0)
				on.draw_line(at - way * (15.0 + 5.0 * beat), at + way * (15.0 + 5.0 * beat), Palette.faded(Paper.EDGE, 0.5 + 0.3 * beat), 1.4, true)
			var star: PackedVector2Array = []
			for point: int in 10:
				star.append(at + Vector2.from_angle(-PI / 2.0 + point * PI / 5.0) * (10.0 + 1.5 * beat if point % 2 == 0 else 4.4))
			on.draw_colored_polygon(star, Palette.GOLD.lerp(Paper.EDGE, 0.25 + 0.45 * beat))
			star.append(star[0])
			on.draw_polyline(star, Palette.INK, 1.4, true)
		var had: int = signed[i][2]
		if had > 0:
			for pip: int in 3:
				var at := Vector2(box.get_center().x + (pip - 1) * 12.0, box.end.y - 1.0)
				var shape := PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)])
				# One he has paid to keep out of his hunts is struck out.
				var out: bool = (signed[i][4] as Array).has(pip)
				on.draw_colored_polygon(shape, Palette.DANGER.darkened(0.35) if out else Palette.GOLD if pip < had else Palette.PAGE_SHADE)
				shape.append(shape[0])
				on.draw_polyline(shape, Palette.INK, 1.2)


## Which keeping of a card is the best he has held, in words.
func best_words(key: String) -> String:
	var kept := inventory.best_of(key)
	var rarity := inventory.rarest_of(key)
	return "%sBest held: %s.%s" % ["Rarest held: %s. " % Keeping.RARE_WORDS[rarity].to_lower() if rarity > 0 else "", KEPT_WORDS[kept], "" if kept == Keeping.MINT else " A hunt can turn up one %s." % KEPT_WORDS[Keeping.above(kept)]]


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
	if _buy.visible:
		_buy.mark_quietly()


## The button under the shown card was pressed: what the card the mark was on offers is done, if he can pay.
func press(at: int) -> void:
	var offered := offer(_tab, _keys[at])
	if offered.is_empty():
		return
	if offered[2] != "":
		UiSound.deny()
		return
	_spend(at)


## Buys an upgrade, carves a rune or makes it his main rune, buys an artifact.
func _spend(at: int) -> void:
	match _tab:
		Tab.UPGRADES:
			buy(_keys[at])
		Tab.MAINS, Tab.SUPPORTS:
			press_rune(_keys[at])
		Tab.ARTIFACTS:
			if inventory.seen.has(_keys[at]):
				return
			if not inventory.buy_artifact(_keys[at]):
				UiSound.deny()
				return
			Sound.play(&"equip")
			_bought(_keys[at], true)


func buy(boon: int) -> void:
	var first: bool = inventory.boons.ranks[boon] == 0
	if not inventory.buy_boon(boon):
		UiSound.deny()
		return
	Sound.play(&"equip")
	_bought(boon, first)


## Carves a rune he does not know, or makes a skill he knows his main rune.
func press_rune(id: StringName) -> void:
	var first := not inventory.known.has(id)
	if first:
		if not inventory.learn_rune(id):
			UiSound.deny()
			return
	elif id == inventory.main_rune or not inventory.choose_main(id):
		return
	# One that becomes his sounds when it turns over.
	Sound.play(&"equip" if first else &"power_up")
	_bought(id, first)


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
		_shown.unlock()
		if bought != null:
			bought.unlock()
		return
	if bought != null:
		bought.burst(bought.rank)
	_shown.struck = 1.0


## How far a boon is and what a rank gives, and what he has of it once that is more than one rank.
func gives_text(boon: int) -> String:
	var rank: int = inventory.boons.ranks[boon]
	var gives := Boons.gives(boon)
	if rank >= 2 and StatMod.times(gives, rank) != "":
		gives += ", you have %s" % StatMod.times(gives, rank)
	return "%d of %d   %s" % [rank, Boons.most(boon), gives]


## What stands between him and the next rank.
func soul_line(boon: int) -> String:
	var price := inventory.boons.cost(boon)
	if price == 0:
		return "You have it in full"
	if inventory.souls >= price:
		return "Click to buy it for %d %s" % [price, "soul" if price == 1 else "souls"]
	var short := price - inventory.souls
	return "%d more %s it" % [short, "soul buys" if short == 1 else "souls buy"]


## What a click on this rune does, or what stands between him and it.
static func rune_line(rune: Rune, bag: Inventory) -> String:
	if bag.known.has(rune.id):
		if not rune.is_skill():
			return "You know it: a hunt can turn it up"
		return "Your main rune: every hunt begins with it" if rune.id == bag.main_rune else "Click to make it your main rune"
	var price := Inventory.rune_price(rune)
	return "Click to carve it for %d souls" % price if bag.souls >= price else "%d more souls carve it" % (price - bag.souls)


## His records in one line. Only those he has.
static func record_words(records: Dictionary) -> String:
	var said: PackedStringArray = ["Hunts %d" % records["runs"], "Won %d" % records["wins"]]
	if int(records["deepest"]) > 0:
		said.append("Deepest stage cleared %d" % records["deepest"])
	return "     ".join(said)


func _draw() -> void:
	super()
	if inventory == null or _tab < 0:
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
	var whole := in_all()
	var bar := Rect2(foot.x + 4.0, foot.y - 13.0, 130.0, 10.0)
	draw_rect(bar.grow(2.0), Palette.INK)
	draw_rect(bar, Palette.PANEL)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * whole[0] / float(maxi(whole[1], 1)), bar.size.y)), Palette.GOLD)
	TitleCard.draw_text(self, "%d / %d collected" % whole, Vector2(bar.end.x + 12.0, foot.y), TypeScale.SMALL, Palette.TEXT, TypeScale.outline_of(TypeScale.SMALL))


## The book, in cut paper (BookArt). As the collection opens it comes up shut from under the screen, stops in the
## middle, and its front board swings over to lie as the left half.
func _draw_book() -> void:
	var half := Vector2(_book.size.x / 2.0, _book.size.y)
	_art.cut(half)
	var fold := content.position + _book.position + Vector2(half.x, 0.0)
	# The right half lies there all along, under the board while the book is shut.
	_art.draw_half(self, fold, 1.0, Vector2.ZERO, _page_no(_tab, _lying, true))
	_draw_page_words(self, fold, true, _tab, _lying, pages(), _counted)
	if _enter < ENTER:
		return
	_art.draw_half(self, fold, -1.0, Vector2.ZERO, _page_no(_tab, _lying, false))
	_draw_page_words(self, fold - Vector2(half.x, 0.0), false, _tab, _lying, pages(), _counted)
	if _keys.is_empty() and only_buyable:
		var none := "Nothing here that you can pay for now."
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(fold.x - half.x / 2.0 - font.get_string_size(none, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x / 2.0, fold.y + half.y * 0.45), none, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY, Palette.INK)


## What is written on a page, with a pen, in the letters of the game: at the head of the left one the tab's sign
## and name, at the head of the right one how many of its things are his, and at the left one's foot which leaf of
## the tab lies open. `corner` is the half's top left.
func _draw_page_words(on: CanvasItem, corner: Vector2, right: bool, tab: int, at_page: int, of_pages: int, counted: String) -> void:
	var half := Vector2(_book.size.x / 2.0, _book.size.y)
	var middle := corner.x + (half.x - BookArt.EDGE) / 2.0 + (0.0 if right else BookArt.EDGE)
	var ink := Palette.faded(Palette.INK, 0.85)
	var tall := 15.0
	var said := counted if right else TITLES[tab].to_upper()
	var from := Vector2(middle - RuneTitle.width_of(said, tall) / 2.0 + (0.0 if right else 12.0), corner.y + BookArt.EDGE + 13.0)
	for stroke: PackedVector2Array in RuneTitle.strokes_of(said, from, tall):
		if stroke.size() >= 2:
			on.draw_polyline(stroke, ink, 1.6, true)
	if not right:
		Bookmark.draw_sign(on, tab, from + Vector2(-20.0, tall / 2.0), 7.5, ink, Palette.PAGE)
	on.draw_line(Vector2(middle - 110.0, from.y + tall + 8.0), Vector2(middle + 110.0, from.y + tall + 8.0), Palette.faded(Palette.INK, 0.35), 1.0, true)
	if not right and of_pages > 1:
		var leaf := "%d / %d" % [at_page + 1, of_pages]
		var small := 14.0
		for stroke: PackedVector2Array in RuneTitle.strokes_of(leaf, Vector2(middle - RuneTitle.width_of(leaf, small) / 2.0, corner.y + half.y - BookArt.EDGE - 12.0 - small), small):
			if stroke.size() >= 2:
				on.draw_polyline(stroke, ink, 1.4, true)


## The front board, over what lies on the right page: shut, and then swinging over the fold. Past upright its
## inside shows, with the first page of cards printed on it, until it lies flat and the cards themselves are there.
func _draw_board() -> void:
	if _enter >= ENTER:
		return
	var half := Vector2(_book.size.x / 2.0, _book.size.y)
	_art.cut(half)
	var fold := _book.position + Vector2(half.x, 0.0)
	var swing := cos(_opened_by() * PI)
	if swing > 0.0:
		_art.draw_front(_board, fold, swing)
		# The stone in its knot, alight.
		var stone := _art.stone()
		var beat := 0.5 + 0.5 * sin(_enter * 9.0)
		var stone_at := fold + Vector2(stone.x * swing, stone.y)
		_board.draw_circle(stone_at, stone.z * swing * (1.25 + 0.3 * beat), Palette.faded(Palette.SOUL, 0.25))
		_board.draw_circle(stone_at, stone.z * swing, Palette.SOUL.lerp(Palette.ICE, beat * 0.5))
		return
	_art.draw_half(_board, fold, swing, Vector2.ZERO, _page_no(_tab, _lying, false))
	_board.draw_set_transform(fold, 0.0, Vector2(-swing, 1.0))
	_board.draw_texture_rect(_print_left.get_texture(), Rect2(-half.x, 0.0, half.x, half.y), false)
	_board.draw_set_transform(Vector2.ZERO)


## The leaf that turns, over the cards. It is a row of strips from the fold out, each bent a little further than
## the one before: his hand has the outer edge, so that leads and the fold follows, and the leaf curls as paper does.
## Its face shows while it still stands on the side it came from and its back once it is over. It throws a shadow
## on the page under it. Drawn by `_leaf`, which lies over the cards.
func _draw_leaf(on: CanvasItem) -> void:
	if _printing > 0 or not Settings.screen_effects:
		return
	if _turn >= 1.0:
		# Landed: it lies flat on its page and goes clear, and the cards themselves are under it.
		if _settle > 0.0:
			var landed := Rect2(_book.position + Vector2(0.0 if _turn_way > 0 else _book.size.x / 2.0, 0.0), Vector2(_book.size.x / 2.0, _book.size.y))
			on.draw_texture_rect((_print_left if _turn_way > 0 else _print_right).get_texture(), landed, false, Palette.faded(Color.WHITE, _settle / SETTLE))
		return
	var wide := _book.size.x / 2.0
	var lands := Rect2(_book.position + Vector2(0.0 if _turn_way > 0 else wide, 0.0), Vector2(wide, _book.size.y))
	var lifts := Rect2(_book.position + Vector2(wide if _turn_way > 0 else 0.0, 0.0), Vector2(wide, _book.size.y))
	var blank_lifts := (_blank_right if _turn_way > 0 else _blank_left).get_texture()
	var blank_lands := (_blank_left if _turn_way > 0 else _blank_right).get_texture()
	var last := _leaves - 1
	# The page the leaves land on keeps its old cards until the first is down, and is then the back of whichever
	# landed last: a bare leaf, until the last of them.
	if _covered:
		on.draw_texture_rect(blank_lands if _leaf_gone(0) >= 1.0 else _print_under.get_texture(), lands, false)
	# Where they lift from, the leaves still to go lie over the page that will be there: bare ones.
	if last > 0 and _leaf_gone(last) <= 0.0:
		on.draw_texture_rect(blank_lifts, lifts, false)
	# Of the leaves in the air, those still on the side they lift from lie under the ones that left before them,
	# and those over the fold lie on the ones that went before. The first has the page that lay open on its face
	# and the last the page that will on its back: the rest are bare.
	var face := (_print_right if _turn_way > 0 else _print_left).get_texture()
	var back := (_print_left if _turn_way > 0 else _print_right).get_texture()
	for leaf: int in range(last, -1, -1):
		var gone := _leaf_gone(leaf)
		if gone < 0.5 and (gone > 0.0 or leaf == 0):
			_draw_one_leaf(on, gone, face if leaf == 0 else blank_lifts, back if leaf == last else blank_lands)
	for leaf: int in _leaves:
		var gone := _leaf_gone(leaf)
		if gone >= 0.5 and gone < 1.0:
			_draw_one_leaf(on, gone, face if leaf == 0 else blank_lifts, back if leaf == last else blank_lands)


## How long all the leaves of a turn take, and how far over one of them is, 0 to 1.
func _turn_total() -> float:
	return TURN if _leaves <= 1 else RIFFLE + (_leaves - 1) * RIFFLE_GAP


func _leaf_gone(leaf: int) -> float:
	if _leaves <= 1:
		return _turn
	return clampf((_turn * _turn_total() - leaf * RIFFLE_GAP) / RIFFLE, 0.0, 1.0)


## One leaf, `far_over` of its way from the side it lifts from to the other, with `face` up until it is over the
## fold and `back` after.
func _draw_one_leaf(on: CanvasItem, far_over: float, face: Texture2D, back: Texture2D) -> void:
	var leaves := Rect2(_book.position, _book.size).grow(-BookArt.EDGE)
	var wide := _book.size.x / 2.0
	var fold := _book.position.x + wide
	var gone := smoothstep(0.0, 1.0, far_over)
	# Where the leaf's edge runs, from the fold out: how far across, and how high off the page.
	var across: PackedFloat32Array = [0.0]
	var lifted: PackedFloat32Array = [0.0]
	var bends: PackedFloat32Array = []
	for strip: int in LEAF_STRIPS:
		var far := (strip + 0.5) / LEAF_STRIPS
		var bend := PI * smoothstep(0.0, 1.0, clampf(gone * (1.0 + LEAF_LAG) - LEAF_LAG * (1.0 - far), 0.0, 1.0))
		bends.append(bend)
		across.append(across[-1] + cos(bend) * wide / LEAF_STRIPS)
		lifted.append(lifted[-1] + sin(bend) * wide / LEAF_STRIPS)
	# Its shadow first, flat on the pages, further off the higher the leaf stands.
	for strip: int in LEAF_STRIPS:
		var high := (lifted[strip] + lifted[strip + 1]) / 2.0
		var from := fold + (across[strip] + lifted[strip] * 0.35) * _turn_way
		var to := fold + (across[strip + 1] + lifted[strip + 1] * 0.35) * _turn_way
		if absf(to - from) > 0.5:
			on.draw_colored_polygon([Vector2(from, leaves.position.y + 6.0), Vector2(to, leaves.position.y + 6.0), Vector2(to, leaves.end.y + 4.0), Vector2(from, leaves.end.y + 4.0)],
				Palette.faded(Palette.INK, 0.2 * clampf(high / (wide * 0.4), 0.0, 1.0)))
	var top: PackedVector2Array = []
	var foot: PackedVector2Array = []
	for point: int in LEAF_STRIPS + 1:
		# Seen from above: what stands higher is nearer the eye, so it is drawn higher and a little taller.
		top.append(Vector2(fold + across[point] * _turn_way, _book.position.y - lifted[point] * 0.2))
		foot.append(Vector2(fold + across[point] * _turn_way, _book.end.y - lifted[point] * 0.05))
	for strip: int in LEAF_STRIPS:
		if absf(top[strip + 1].x - top[strip].x) < 0.5:
			continue
		# Its face is the page it lifts off and its back the page it lands on, each printed with what lies on it:
		# so the leaf has the page's own worn edge, and the cards bend with it. A strip on edge is darkest.
		var is_back := cos(bends[strip]) < 0.0
		var is_right := (_turn_way > 0) != is_back
		var print := back if is_back else face
		var from := float(strip) / LEAF_STRIPS
		var to := float(strip + 1) / LEAF_STRIPS
		if not is_right:
			from = 1.0 - from
			to = 1.0 - to
		var shade := Color.WHITE.lerp(Palette.PAGE_SHADE.darkened(0.45), sin(bends[strip]) * 0.5)
		on.draw_polygon([top[strip], top[strip + 1], foot[strip + 1], foot[strip]], [shade, shade, shade, shade],
			[Vector2(from, 0.0), Vector2(to, 0.0), Vector2(to, 1.0), Vector2(from, 1.0)], print)
