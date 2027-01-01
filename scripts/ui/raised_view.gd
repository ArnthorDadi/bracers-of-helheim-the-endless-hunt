class_name RaisedView
extends Control
## After a hunt: every card of his collection that the hunt raised a step, one at a time. The card lies there as it
## was kept before, turns away, and comes round as it is kept now, in a burst, and the next follows by itself. The
## dead he slew a harder one of come first, then the cards he held a better one of. One alone rises from the foot of
## the screen and sinks back. Several come from the right, and each leaves to the left as the next comes. A key or a
## click skips to the card as it is now.

signal done

## Seconds a card lies as it was before it turns, and how long it is looked at after it has come round.
const BEFORE := 0.5
const AFTER := 1.4
## The same after a key hurried it there, and how long a card slides in or off.
const AFTER_HURRIED := 0.7
const SLIDE := 0.38
enum { COMING, LYING, TURNING, SHOWN }
## A key is not heard this long after a card comes, so the one that hurried him here skips nothing.
const DEAF := 0.3
const CARD_SCALE := 1.25
const SHAKE_FADE := 40.0
const KEPT_WORDS: Array[String] = ["Plain", "Worn", "Mint"]

## Each as Cards.raised says it.
var _raised: Array[Array] = []
var _deck: Cards
var _at := -1
var _age := 0.0
var _stage := COMING
## How far in the card has slid, 0 to 1, and the same for the one sliding off.
var _slid := 0.0
var _gone: DealtCard
var _gone_slid := 0.0
var _stays := AFTER
var _settled := 0.0
var _shake := 0.0
var _card: DealtCard


## One of them in words for the page of the run: "Wolves: worn > plain".
static func words_of(one: Array) -> String:
	var place := Cards.at_key(one[0])
	var named: String = place[1] if place[0] == Cards.Kind.ENEMIES else str(Growth.RISES[place[1]][0]) if place[0] == Cards.Kind.RISES else Artifacts.title(place[1]) if place[0] == Cards.Kind.ARTIFACTS else RuneLibrary.find(place[1]).title
	return "%s: %s > %s" % [named, sort_of(one, false).to_lower(), sort_of(one, true).to_lower()]


## Whether this one grew rarer, and not only better kept.
static func is_rarer(one: Array) -> bool:
	return one.size() >= 5


## The words for one as it was, or as it is now: "Worn", "Epic plain", "Legendary mint".
static func sort_of(one: Array, now: bool) -> String:
	var kept: String = KEPT_WORDS[one[2] if now else one[1]]
	var rarity: String = Keeping.RARE_WORDS[one[4] if now else one[3]] if is_rarer(one) else ""
	return kept if rarity == "" else "%s %s" % [rarity, kept.to_lower()]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func is_open() -> bool:
	return visible


func open(saga: Saga, raised: Array[Array]) -> void:
	_deck = Cards.new(saga)
	_raised = raised
	_at = -1
	for old: DealtCard in [_card, _gone]:
		if old != null:
			old.queue_free()
	_card = null
	_gone = null
	visible = not raised.is_empty()
	if visible:
		_next()
	else:
		done.emit()


## A key or a click: the card is there at once as it is kept now, and the next follows shortly. On one that is
## already shown, the next comes now.
func hurry() -> void:
	if not visible or _card == null or _age < DEAF:
		return
	if _stage >= SHOWN:
		_leave()
		return
	if _stage < TURNING:
		_card.unlock()
	_dress(true)
	_card.settle()
	_stage = SHOWN
	_slid = 1.0
	_settled = _age
	_stays = AFTER_HURRIED
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		hurry()


## Where a card comes from and goes to, from the middle: one alone rises from the foot of the screen and sinks back,
## one of several comes from the right and leaves to the left as the next comes.
func _way(out: bool) -> Vector2:
	if _raised.size() == 1:
		return Vector2(0, size.y)
	return Vector2(-size.x if out else size.x, 0)


## The card that is shown slides off, and the next slides in as it does. After the last, it is done once that is off.
func _leave() -> void:
	if _gone != null:
		_gone.queue_free()
	_gone = _card
	_gone_slid = 0.0
	_card = null
	Sound.play(&"card_deal", -6.0, 0.8)
	_next()


func _next() -> void:
	_at += 1
	_age = 0.0
	_stage = COMING
	_slid = 0.0
	_settled = 0.0
	_stays = AFTER
	queue_redraw()
	if _at >= _raised.size():
		return
	_card = DealtCard.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.focus_mode = Control.FOCUS_NONE
	_card.lit = true
	_card.scale = Vector2.ONE * CARD_SCALE
	add_child(_card)
	_card.backed.connect(_dress.bind(true))
	_card.jolted.connect(func(far: float) -> void:
		_shake = far * 1.4
		Sound.play(&"power_up"))
	_dress(false)
	_place(_card, _way(false))
	Sound.play(&"card_deal")


## The card as it was kept before the hunt, or as it is now.
func _dress(now: bool) -> void:
	if _card == null:
		return
	var one := _raised[_at]
	var place := Cards.at_key(one[0])
	var rarity: int = (one[4] if now else one[3]) if is_rarer(one) else -1
	CardFace.dress(_card, _deck, place[0], place[1], one[2] if now else one[1], rarity)
	_card.price = ""


func _place(card: DealtCard, off: Vector2) -> void:
	card.position = (size - DealtCard.FACE * CARD_SCALE) / 2.0 + off


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _gone != null:
		_gone_slid = minf(1.0, _gone_slid + delta / SLIDE)
		_place(_gone, _way(true) * ease(_gone_slid, 2.2))
		if _gone_slid >= 1.0:
			_gone.queue_free()
			_gone = null
	if _card == null:
		# The last one is off the screen.
		if _gone == null:
			visible = false
			done.emit()
		return
	_slid = minf(1.0, _slid + delta / SLIDE)
	if _stage == COMING and _slid >= 1.0:
		_stage = LYING
		_age = 0.0
		queue_redraw()
	elif _stage == LYING and _age >= BEFORE:
		_stage = TURNING
		_card.unlock()
	elif _stage == TURNING and _card.is_settled():
		_stage = SHOWN
		_settled = _age
		queue_redraw()
	elif _stage == SHOWN and _age - _settled >= _stays:
		_leave()
		return
	_shake = move_toward(_shake, 0.0, SHAKE_FADE * delta)
	_place(_card, _way(false) * (1.0 - ease(_slid, 0.35)) + Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())
	# No words while a card is on its way in.
	if _at < 0 or _at >= _raised.size() or _stage == COMING:
		return
	var one := _raised[_at]
	var font := ThemeDB.fallback_font
	var face := DealtCard.FACE * CARD_SCALE
	var top := (size.y - face.y) / 2.0 - 0.0
	var dead: bool = Cards.at_key(one[0])[0] == Cards.Kind.ENEMIES
	var heading := ("You slew a rarer one" if dead else "You held a rarer one") if is_rarer(one) else "You slew a harder one" if dead else "You held a better one"
	draw_string(font, Vector2(0, top - 30.0), heading, HORIZONTAL_ALIGNMENT_CENTER, size.x, TypeScale.LIST, Palette.GOLD)
	var words := "%s  >  %s" % [sort_of(one, false), sort_of(one, true)] if _stage == SHOWN else sort_of(one, false)
	draw_string(font, Vector2(0, top + face.y + 46.0), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, TypeScale.LIST, Palette.LIT if _stage == SHOWN else Palette.QUIET)
	draw_string(font, Vector2(0, top + face.y + 76.0), "%d of %d" % [_at + 1, _raised.size()], HORIZONTAL_ALIGNMENT_CENTER, size.x, TypeScale.SMALL, Palette.QUIET)
