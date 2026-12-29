class_name ChoiceScreen
extends ScreenFrame
## A screen that asks him to choose: cards in a column (or side by side, `in_row`), and carved buttons under them. Level up, a blessing, the
## merchant and the rest are built on it, so they are walked, chosen and left alike.
##
## The cards and buttons are real controls and the mark is Godot's focus: the mouse, the arrows, W and S and a
## controller's stick all move the same mark. Up from the first goes to the last. Accept takes the marked one.
## Tests and other code use `cursor`, `count()`, `card_rect()`, `press()` and `is_listening()`, never its insides.

## He took the card with this number, counted from the top.
signal chosen(card: int)

## No key or click chooses sooner than this after it opens, in real seconds: he was in a fight, hammering.
const DEAF := 0.6
## Cards arrive one after another.
const ROW_DELAY := 0.045
const ROW_TIME := 0.22
const GAP := 8
const ROW_GAP := 30
## Room under a row, for a card that leans out of it.
const ROW_UNDER := 20.0

## Seconds it does not listen after opening. A screen he opened himself, in peace, sets this to 0.
var deaf := DEAF
## Which stop is marked when it opens.
var start := 0
## The stop the mark is on, cards first and then buttons, from 0. -1 when nothing is marked.
var cursor: int:
	get:
		for i: int in _stops.size():
			if _stops[i].has_focus():
				return i
		return -1
	set(value):
		if value >= 0 and value < _stops.size():
			_stops[value].grab_focus()

## Its cards stand side by side: left and right walk them, up and down go between them and the buttons.
## Set before the first card.
var in_row := false:
	set(value):
		in_row = value
		# As wide as the box, so the cards stand in its middle.
		_list.custom_minimum_size.x = BOX.x - 2.0 * SIDE
		if _row.get_parent() == null:
			_list.add_child(_row)
			_list.move_child(_row, 0)

## Seconds until the first of a row turns over, and from one to the next. Each waits for its own rank besides.
const FIRST_TURN := 0.56
const NEXT_TURN := 0.2
const FLY_DELAY := 0.09

## How far the screen shakes now, in pixels.
var _shake := 0.0
var _list := VBoxContainer.new()
var _row := HBoxContainer.new()
var _stops: Array[Button] = []
var _cards: Array[ChoiceCard] = []
var _opened_at := 0
var _dealt_at := 0
## The stop the mark was on last, for when it comes back from the pause menu.
var _last := -1
## The card of a row he was on last: up from the buttons comes back to it.
var _last_card := -1


func _init() -> void:
	super()
	_list.add_theme_constant_override("separation", GAP)
	content.add_child(_list)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", ROW_GAP)
	opened.connect(_on_opened)


## A card, under those already there. Taking it emits `chosen` with its number.
func add_card(card: ChoiceCard) -> ChoiceCard:
	var number := _cards.size()
	_cards.append(card)
	# Cards stand above the buttons, whatever order they were added in.
	_stops.insert(number, card)
	var holder: BoxContainer = _row if in_row else _list
	holder.add_child(card)
	if in_row:
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if card is DealtCard:
			(card as DealtCard).jolted.connect(func(far: float) -> void: _shake = maxf(_shake, far))
		_row.custom_minimum_size.y = maxf(_row.custom_minimum_size.y, card.custom_minimum_size.y + ROW_UNDER)
	holder.move_child(card, number)
	card.chosen.connect(func() -> void: chosen.emit(number))
	card.focus_entered.connect(func() -> void:
		_last = _stops.find(card)
		if in_row:
			_last_card = number
			_link())
	_link()
	return card


## A carved button under the cards, such as "Skip" or "Go on". Connect its own `chosen`.
func add_button(button: CarvedButton) -> CarvedButton:
	_stops.append(button)
	_list.add_child(button)
	button.focus_entered.connect(func() -> void: _last = _stops.find(button))
	_link()
	return button


## Takes every card and button away, for a screen that deals anew.
func clear() -> void:
	for stop: Button in _stops:
		stop.get_parent().remove_child(stop)
		stop.queue_free()
	_stops.clear()
	_cards.clear()
	_last = -1
	_last_card = -1


## Cards and buttons together.
func count() -> int:
	return _stops.size()


func card(number: int) -> ChoiceCard:
	return _cards[number]


## Where a stop stands in the window, for a test that clicks it.
func card_rect(stop: int) -> Rect2:
	return _stops[stop].get_global_rect()


## Whether a key or click would choose now.
func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= deaf * 1000.0


## What accept does on a stop: takes it, or is refused if he cannot have it. Nothing while it does not listen.
func press(stop: int) -> void:
	if is_listening() and stop >= 0 and stop < _stops.size():
		_stops[stop].pressed.emit()


## Moves the mark one stop up (-1) or down (1), round the ends.
func step(way: int) -> void:
	if _stops.is_empty():
		return
	if in_row and not _cards.is_empty():
		var floors := _stops.size() - _cards.size() + 1
		var at := maxi(0, cursor - _cards.size() + 1)
		var to := posmod(at + way, floors)
		cursor = _row_stop() if to == 0 else _cards.size() + to - 1
		return
	cursor = posmod(maxi(cursor, 0) + way, _stops.size())


## Opens it, or when it is open already with new cards, deals those: the mark and the wait start anew.
func open_anew() -> void:
	if visible:
		deal()
	else:
		open()


## Deals the cards from the first: they arrive one after another. On opening it also does not listen for a
## moment; a reroll he asked for himself passes false and can be answered at once.
func deal(wait := true) -> void:
	_dealt_at = Time.get_ticks_msec()
	if wait:
		_opened_at = _dealt_at
	for dealt: ChoiceCard in _cards:
		dealt.reveal = 0.0
	_deal_row()
	if start >= 0 and start < _stops.size():
		_mark_quietly(_stops[start])


## A row is thrown face down and turned over one by one: the plainest first, so the best is waited for.
func _deal_row() -> void:
	var row: Array[DealtCard] = []
	for one: ChoiceCard in _cards:
		if one is DealtCard:
			row.append(one as DealtCard)
	var turning := row.duplicate()
	turning.sort_custom(func(a: DealtCard, b: DealtCard) -> bool: return a.rank < b.rank if a.rank != b.rank else a.get_index() < b.get_index())
	var at := FIRST_TURN
	for i: int in turning.size():
		var turned := turning[i] as DealtCard
		at += DealtCard.CHARGE[turned.rank]
		var place := row.find(turned)
		turned.enter(place * FLY_DELAY, Vector2((1 - place) * 180.0 - 260.0, 520.0), i, at)
		at += NEXT_TURN


## Whether every card lies face up.
func is_settled() -> bool:
	return _cards.all(func(one: ChoiceCard) -> bool: return not one is DealtCard or (one as DealtCard).is_settled())


## Turns them all over at once, for one who will not wait.
func settle() -> void:
	for one: ChoiceCard in _cards:
		if one is DealtCard:
			(one as DealtCard).settle()


## The pause menu closed over it: the mark returns, and it does not listen for a moment again.
func resumed() -> void:
	_opened_at = Time.get_ticks_msec()
	var back_to := _last if _last >= 0 else start
	if back_to >= 0 and back_to < _stops.size():
		_mark_quietly(_stops[back_to])


func _on_opened() -> void:
	deal()


func _mark_quietly(stop: Button) -> void:
	if stop is ChoiceCard:
		(stop as ChoiceCard).mark_quietly()
	elif stop is CarvedButton:
		(stop as CarvedButton).mark_quietly()


## The card that stands for its row when he comes to it from a button.
func _row_stop() -> int:
	return clampi(_last_card if _last_card >= 0 else start, 0, _cards.size() - 1)


## Cards side by side: left and right walk them round, and up and down take the row and each button in turn.
func _link_row() -> void:
	var cards := _cards.size()
	for i: int in _stops.size():
		var up := 0
		var down := 0
		var left := i
		var right := i
		if i < cards:
			up = _stops.size() - 1 if _stops.size() > cards else i
			down = cards if _stops.size() > cards else i
			left = posmod(i - 1, cards)
			right = posmod(i + 1, cards)
		else:
			up = i - 1 if i > cards else _row_stop()
			down = i + 1 if i + 1 < _stops.size() else _row_stop()
		_stops[i].focus_neighbor_top = _stops[i].get_path_to(_stops[up])
		_stops[i].focus_neighbor_bottom = _stops[i].get_path_to(_stops[down])
		_stops[i].focus_neighbor_left = _stops[i].get_path_to(_stops[left])
		_stops[i].focus_neighbor_right = _stops[i].get_path_to(_stops[right])
		_stops[i].focus_previous = _stops[i].get_path_to(_stops[posmod(i - 1, _stops.size())])
		_stops[i].focus_next = _stops[i].get_path_to(_stops[posmod(i + 1, _stops.size())])


## Up from the first is the last, and down from the last the first.
func _link() -> void:
	if in_row and not _cards.is_empty():
		_link_row()
		return
	for i: int in _stops.size():
		_stops[i].focus_neighbor_top = _stops[i].get_path_to(_stops[posmod(i - 1, _stops.size())])
		_stops[i].focus_neighbor_bottom = _stops[i].get_path_to(_stops[posmod(i + 1, _stops.size())])
		_stops[i].focus_previous = _stops[i].focus_neighbor_top
		_stops[i].focus_next = _stops[i].focus_neighbor_bottom
		# Left and right stay put: the engine's own search could land on a control of another screen.
		_stops[i].focus_neighbor_left = NodePath(".")
		_stops[i].focus_neighbor_right = NodePath(".")


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	if in_row:
		# The buttons come when the last card lies face up.
		var there := is_settled()
		for i: int in range(_cards.size(), _stops.size()):
			_stops[i].modulate.a = move_toward(_stops[i].modulate.a, float(there), delta * (6.0 if there else 20.0))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake * exp(-9.0 * delta) - delta)
		content.position = box().position + Vector2(SIDE, TOP + CONTENT_AT) + (Vector2(sin(Time.get_ticks_msec() * 0.09), cos(Time.get_ticks_msec() * 0.071)) * _shake * Settings.screen_effects).round()
	# Real time: a kill may have slowed the world.
	var age := (Time.get_ticks_msec() - _dealt_at) / 1000.0
	for i: int in _cards.size():
		var shown := clampf((age - i * ROW_DELAY) / ROW_TIME, 0.0, 1.0)
		if not is_equal_approx(_cards[i].reveal, shown):
			_cards[i].reveal = shown


func _input(event: InputEvent) -> void:
	if not visible or ScreenFrame.top() != self:
		return
	# Something over it has the mark, as the pause menu does: the keys are that one's.
	var marked := get_viewport().gui_get_focus_owner()
	if marked != null and not is_ancestor_of(marked):
		return
	if not is_listening():
		# Deaf to what would choose or move. Esc still reaches Main, which pauses over it.
		# Everything but the mouse moving: a key, a click, a pad, and an action sent by code.
		if not event is InputEventMouseMotion and not event.is_action(&"ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if not is_settled():
		# Still being dealt: accept or a click turns them all over, and takes none. Nothing else is heard but Esc.
		if event.is_action_pressed(&"ui_accept") or (event is InputEventMouseButton and event.is_pressed()):
			settle()
		if not event is InputEventMouseMotion and not event.is_action(&"ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	# W and S walk the list as the arrows do; the arrows themselves move Godot's focus.
	for way: int in [-1, 1]:
		var walk: StringName = &"move_up" if way < 0 else &"move_down"
		var arrow: StringName = &"ui_up" if way < 0 else &"ui_down"
		if event.is_action_pressed(walk, true) and not event.is_action(arrow):
			step(way)
			get_viewport().set_input_as_handled()
			return
