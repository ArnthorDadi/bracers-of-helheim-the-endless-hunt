class_name FallScreen
extends Control
## The end of a run as a screen of its own: the saga's book open at what `RunPage` sums up, the card of who slew
## him and those the hunt raised lying on its pages, and under it the ways on as carved buttons, so the keys and
## the mouse both have something to choose.

## He goes back to the start menu.
signal home
## He hunts again at once.
signal again
## He goes to look at his cards, which is offered him once.
signal cards

## Seconds the page has stood before its buttons hear anything: the key that hurried him there chooses nothing.
const DEAF := 0.35
## From the bottom of the screen up to the buttons.
const FOOT := 68.0
## Seconds between one raised card coming to the page and the next, and for each to come.
const DEAL_STEP := 0.12
const DEAL_TIME := 0.3
## How each card on the page is turned, by its place: nobody lays cards down straight.
const TURNS: Array[float] = [-0.06, 0.03, -0.02, 0.05, -0.04]
const GAP := 56
## Seconds the page stands before what the hunt raised is shown over it.
const RAISE_AT := 1.8

var player: Player
## The real seconds of this frame, which slow motion does not stretch.
var clock := func() -> float: return 0.0
## Null while there is none.
var page: RunPage
var _ending := false
var _buttons := HBoxContainer.new()
var _armed := false
## What the hunt raised in his collection (Cards.raised), shown card by card over the page before the ways
## on are offered, and whose collection it is.
var raised: Array[Array] = []
var keep: Saga
var raise := RaisedView.new()
var _raise_shown := false
## The card of who slew him, on the left page: the boss's when he won. Null when that has no card.
var slain: DealtCard
## Those the hunt raised, on the right page, the first few of them.
var found: Array[DealtCard] = []
var _cards := Control.new()
## A line over the buttons at the end of his first hunt, which then also offers him his cards. Empty for none. Set
## before `fell` or `show_ending`.
var lesson := ""
## A menu lies over this: it is not seen, and its buttons are no stops, so no key of the menu's presses one.
var covered := false:
	set(value):
		covered = value
		modulate.a = 0.0 if covered else 1.0
		if covered:
			_disarm()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Only its buttons take the mouse.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_buttons.add_theme_constant_override("separation", GAP)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards)
	add_child(_buttons)
	add_child(raise)
	raise.done.connect(func() -> void:
		if page != null:
			page.raised_at = page.page_age())
	visible = false


## He fell.
func fell(level: Level, killer: String) -> void:
	_ending = false
	page = RunPage.new()
	page.show_fall(level, killer)
	var title := ""
	for enemy: Draugr in level.enemies:
		if is_instance_valid(enemy) and enemy.spoken_name() == killer:
			title = (enemy as Boss).title if enemy is Boss else enemy.card_title()
			break
	# Named by his card already: nobody of that name need stand there still.
	if title == "" and Cards.enemies().has(killer):
		title = killer
	_offer_page(title)


## The run is won, and he is fetched.
func show_ending(level: Level) -> void:
	_ending = true
	page = RunPage.new()
	page.show_win(level)
	_offer_page(Foes.bosses()[Level.boss_of(level.depth)].title)


## What the hunt raised is still to be shown, or is being shown.
func is_raising() -> bool:
	return page != null and not raised.is_empty() and (not _raise_shown or raise.is_open())


## A key while it is: the cards come at once, the one that lies there turns, or the next comes.
func hurry_raise() -> void:
	if not _raise_shown and _heard():
		_raise_shown = true
		raise.open(keep, raised)
	else:
		raise.hurry()


func _offer_page(slain_title: String) -> void:
	_raise_shown = false
	_clear_cards()
	var deck := Cards.new(keep) if keep != null else null
	# Only a card that is his: one he has not met would lie face down.
	if deck != null and Cards.enemies().has(slain_title) and deck.has(Cards.Kind.ENEMIES, slain_title):
		slain = _lay(deck, Cards.Kind.ENEMIES, slain_title, -1, -1)
		page.has_card = true
	for one: Array in raised:
		page.raised.append(RaisedView.words_of(one))
		var place := Cards.at_key(one[0])
		if deck != null and found.size() < RunPage.MOST_FOUND and not place.is_empty():
			found.append(_lay(deck, place[0], place[1], one[2], one[4] if RaisedView.is_rarer(one) else -1))
	Sound.hush(true)
	var ways := [["Hunt again", &"use", again], ["Back to the menu", &"restart", home]]
	if lesson != "":
		ways.push_front(["See your cards", &"", cards])
	_offer(ways)


## A key while he is taken, or over the words, takes him on to the page. The keys he moves with do not: he is
## still running. Returns whether the key is used up: until the page stands, none does anything else.
func hurries(event: InputEvent) -> bool:
	if page == null or not visible or covered or page.page_age() >= DEAF:
		return false
	if event.is_action(&"ui_cancel") or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventAction):
		return false
	var moves := [&"move_left", &"move_right", &"move_up", &"move_down"].any(func(way: StringName) -> bool: return event.is_action(way))
	if event.is_pressed() and not event.is_echo() and not moves and page.skip() and is_instance_valid(player.last_scene):
		player.last_scene.finish()
	return true


## A card on the page: seen, not chosen.
func _lay(deck: Cards, kind: int, key: Variant, kept: int, rare: int) -> DealtCard:
	var card := DealtCard.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.focus_mode = Control.FOCUS_NONE
	card.modulate.a = 0.0
	_cards.add_child(card)
	CardFace.dress(card, deck, kind, key, kept, rare)
	return card


func _clear_cards() -> void:
	for card: Node in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	slain = null
	found.clear()


## Each card where the page has it, as far up as the book has come.
func _place_cards() -> void:
	if slain != null:
		var at := page.slain_place(size)
		slain.position = Vector2(at.x, at.y)
		slain.scale = Vector2.ONE * at.z
		slain.rotation = -0.045
		slain.modulate.a = 1.0 if page.page_age() >= 0.0 else 0.0
	for i: int in found.size():
		var at := page.found_place(size, i)
		# Dealt one after another, from a little above.
		var come := ease(clampf((page.found_for() - i * DEAL_STEP) / DEAL_TIME, 0.0, 1.0), 0.4)
		found[i].position = Vector2(at.x, at.y - (1.0 - come) * 40.0)
		found[i].scale = Vector2.ONE * at.z * (1.0 + (1.0 - come) * 0.25)
		found[i].rotation = TURNS[i % TURNS.size()]
		found[i].modulate.a = come


func close_ending() -> void:
	_ending = false
	_shut()


func is_ending() -> bool:
	return _ending


## The buttons under a fall, in order.
func buttons() -> Array[CarvedButton]:
	var all: Array[CarvedButton] = []
	for child: Node in _buttons.get_children():
		if not child.is_queued_for_deletion():
			all.append(child as CarvedButton)
	return all


func is_armed() -> bool:
	return _armed


## The key an action hangs on, for the words beside a button.
static func key_of(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			return OS.get_keycode_string(key.physical_keycode if key.keycode == KEY_NONE else key.keycode)
	return "?"


func _exit_tree() -> void:
	Sound.hush(false)


func _offer(ways: Array) -> void:
	for old: Node in _buttons.get_children():
		_buttons.remove_child(old)
		old.queue_free()
	for way: Array in ways:
		var button := CarvedButton.new(way[0])
		# The key that does the same, as before there were buttons.
		button.trailing = key_of(way[1]) if way[1] != &"" else ""
		button.trailing_color = Palette.QUIET
		# Until the screen is armed it is no stop and hears no click.
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var told: Signal = way[2]
		button.chosen.connect(func() -> void:
			_shut()
			told.emit())
		_buttons.add_child(button)
	_buttons.modulate.a = 0.0
	_armed = false
	visible = true


func _shut() -> void:
	visible = false
	raise.visible = false
	raised = []
	_clear_cards()
	if page != null:
		page = null
		_ending = false
		Sound.hush(false)
	_disarm()


## The buttons hear nothing and hold no mark, until `_process` arms them again.
func _disarm() -> void:
	_armed = false
	for button: CarvedButton in buttons():
		if button.has_focus():
			button.release_focus()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if not visible:
		return
	# He stands again: a key took him on.
	if not _ending and not player.is_dead():
		_shut()
		return
	page.update(clock.call())
	_place_cards()
	_buttons.reset_size()
	_buttons.position = Vector2((size.x - _buttons.size.x) / 2.0, size.y - FOOT)
	if not _raise_shown and not covered and not raised.is_empty() and page.page_age() >= RAISE_AT:
		hurry_raise()
	# Not while the key that chooses is still down from the fight: it must be let go first.
	if not _armed and not covered and not is_raising() and _heard() and not buttons().is_empty() and not Input.is_action_pressed(&"ui_accept"):
		_armed = true
		for button: CarvedButton in buttons():
			button.focus_mode = Control.FOCUS_ALL
			button.mouse_filter = Control.MOUSE_FILTER_STOP
	_buttons.modulate.a = move_toward(_buttons.modulate.a, 1.0 if _armed else 0.0, clock.call() * 4.0)
	# The mark is on the first way on, and comes back to it when a menu over this has closed.
	if _armed and get_viewport().gui_get_focus_owner() == null:
		buttons()[0].mark_quietly()
	queue_redraw()


func _heard() -> bool:
	return page.page_age() >= DEAF


func _draw() -> void:
	if page != null:
		page.draw(self, size)
		if lesson != "" and _heard():
			var font := ThemeDB.fallback_font
			var wide := font.get_string_size(lesson, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LIST).x
			var at := Vector2((size.x - wide) / 2.0, size.y - FOOT - 18.0)
			draw_string_outline(font, at, lesson, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LIST, TypeScale.outline_of(TypeScale.LIST), Palette.outline())
			draw_string(font, at, lesson, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LIST, Palette.LIT)
