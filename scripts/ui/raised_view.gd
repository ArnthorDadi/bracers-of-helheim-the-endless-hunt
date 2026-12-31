class_name RaisedView
extends Control
## After a hunt: every card of his collection that the hunt raised a step, one at a time. The card lies there as it
## was kept before, turns away, and comes round as it is kept now, in a burst. The dead he slew a harder one of come
## first, then the cards he held a better one of. A key or a click goes on to the next.

signal done

## Seconds a card lies as it was before it turns, and how long it is looked at after it has come round.
const BEFORE := 0.75
const AFTER := 1.5
## A key is not heard this long after a card comes, so the one that hurried him here skips nothing.
const DEAF := 0.3
const CARD_SCALE := 1.25
const SHAKE_FADE := 40.0
const KEPT_WORDS: Array[String] = ["Plain", "Worn", "Mint"]

## Each is [Inventory's key of the card, how it was kept, how it is kept now].
var _raised: Array[Array] = []
var _inventory: Inventory
var _at := -1
var _age := 0.0
## 0 as it was, 1 turning, 2 come round.
var _stage := 0
var _settled := 0.0
var _shake := 0.0
var _card: DealtCard
## Dresses the cards as the collection does. Never in the tree.
var _dresser := CollectionView.new()


## What a hunt raised: every card kept better now than `before` (Inventory.best as the hunt began) that is his to
## see in the collection. The dead first.
static func raised_in(inventory: Inventory, before: Dictionary) -> Array[Array]:
	var dead: Array[Array] = []
	var cards: Array[Array] = []
	var dresser := CollectionView.new()
	dresser.inventory = inventory
	for key: String in inventory.best:
		var was := int(before.get(key, Keeping.WORN))
		var now := int(inventory.best[key])
		var place := place_of(key)
		if Keeping.worth(now) <= Keeping.worth(was) or place.is_empty() or not dresser.has(place[0], place[1]):
			continue
		(dead if place[0] == CollectionView.Tab.ENEMIES else cards).append([key, was, now])
	dresser.free()
	return dead + cards


## The tab and the key in the collection of one of Inventory's keys of a kept card, or [] for none.
static func place_of(key: String) -> Array:
	for way: Array in [[Inventory.BEST_ENEMY, CollectionView.Tab.ENEMIES], [Inventory.BEST_RUNE, CollectionView.Tab.MAINS],
			[Inventory.BEST_ARTIFACT, CollectionView.Tab.ARTIFACTS], [Inventory.SIDE, CollectionView.Tab.SIDES]]:
		if key.begins_with(way[0]):
			var named := key.substr(String(way[0]).length())
			return [way[1], named if way[1] == CollectionView.Tab.ENEMIES else StringName(named)]
	return []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _exit_tree() -> void:
	if is_instance_valid(_dresser):
		_dresser.free()


func is_open() -> bool:
	return visible


func open(inventory: Inventory, raised: Array[Array]) -> void:
	_inventory = inventory
	_dresser.inventory = inventory
	_raised = raised
	_at = -1
	visible = not raised.is_empty()
	if visible:
		_next()
	else:
		done.emit()


## A key or a click: the card turns at once, or the next one comes.
func hurry() -> void:
	if not visible or _age < DEAF:
		return
	if _stage == 0:
		_turn()
	elif _stage == 2:
		_next()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		hurry()


func _next() -> void:
	if _card != null:
		_card.queue_free()
		_card = null
	_at += 1
	if _at >= _raised.size():
		visible = false
		done.emit()
		return
	_age = 0.0
	_stage = 0
	_settled = 0.0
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
	Sound.play(&"card_deal")
	queue_redraw()


## The card as it was kept before the hunt, or as it is now.
func _dress(now: bool) -> void:
	var one := _raised[_at]
	var key: String = one[0]
	var place := place_of(key)
	# The collection dresses a card by the best he has held: for the old face that is put back for a moment.
	var real: int = _inventory.best[key]
	_inventory.best[key] = one[2] if now else one[1]
	_dresser.dress(_card, place[0], place[1])
	_inventory.best[key] = real
	_card.price = ""


func _turn() -> void:
	_stage = 1
	_card.unlock()


func _process(delta: float) -> void:
	if not visible or _card == null:
		return
	_age += delta
	if _stage == 0 and _age >= BEFORE:
		_turn()
	elif _stage == 1 and _card.is_settled() and _age > BEFORE:
		_stage = 2
		_settled = _age
		queue_redraw()
	elif _stage == 2 and _age - _settled >= AFTER and _at < _raised.size() - 1:
		_next()
		return
	_shake = move_toward(_shake, 0.0, SHAKE_FADE * delta)
	var face := DealtCard.FACE * CARD_SCALE
	_card.position = (size - face) / 2.0 + Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())
	if _at < 0 or _at >= _raised.size():
		return
	var one := _raised[_at]
	var font := ThemeDB.fallback_font
	var face := DealtCard.FACE * CARD_SCALE
	var top := (size.y - face.y) / 2.0 - 0.0
	var dead: bool = place_of(one[0])[0] == CollectionView.Tab.ENEMIES
	var heading := "You slew a harder one" if dead else "You held a better one"
	draw_string(font, Vector2(0, top - 30.0), heading, HORIZONTAL_ALIGNMENT_CENTER, size.x, TypeScale.LIST, Palette.GOLD)
	var words := "%s  >  %s" % [KEPT_WORDS[one[1]], KEPT_WORDS[one[2]]] if _stage == 2 else KEPT_WORDS[one[1]]
	draw_string(font, Vector2(0, top + face.y + 46.0), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, TypeScale.LIST, Palette.LIT if _stage == 2 else Palette.QUIET)
	draw_string(font, Vector2(0, top + face.y + 76.0), "%d of %d" % [_at + 1, _raised.size()], HORIZONTAL_ALIGNMENT_CENTER, size.x, TypeScale.SMALL, Palette.QUIET)
