class_name ChoiceScreen
extends ScreenFrame
## A screen that asks him to choose: cards in a column, and carved buttons under them. Level up, a blessing, the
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

var _list := VBoxContainer.new()
var _stops: Array[Button] = []
var _cards: Array[ChoiceCard] = []
var _opened_at := 0
var _dealt_at := 0
## The stop the mark was on last, for when it comes back from the pause menu.
var _last := -1


func _init() -> void:
	super()
	_list.add_theme_constant_override("separation", GAP)
	content.add_child(_list)
	opened.connect(_on_opened)


## A card, under those already there. Taking it emits `chosen` with its number.
func add_card(card: ChoiceCard) -> ChoiceCard:
	var number := _cards.size()
	_cards.append(card)
	# Cards stand above the buttons, whatever order they were added in.
	_stops.insert(number, card)
	_list.add_child(card)
	_list.move_child(card, number)
	card.chosen.connect(func() -> void: chosen.emit(number))
	card.focus_entered.connect(func() -> void: _last = _stops.find(card))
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
		_list.remove_child(stop)
		stop.queue_free()
	_stops.clear()
	_cards.clear()
	_last = -1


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
	if start >= 0 and start < _stops.size():
		_mark_quietly(_stops[start])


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


## Up from the first is the last, and down from the last the first.
func _link() -> void:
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
	# W and S walk the list as the arrows do; the arrows themselves move Godot's focus.
	for way: int in [-1, 1]:
		var walk: StringName = &"move_up" if way < 0 else &"move_down"
		var arrow: StringName = &"ui_up" if way < 0 else &"ui_down"
		if event.is_action_pressed(walk, true) and not event.is_action(arrow):
			step(way)
			get_viewport().set_input_as_handled()
			return
