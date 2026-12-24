class_name ItemTile
extends Control
## One place for an item: a socket, a slot for worn gear, or a slot in the bag or stash.

signal clicked(tile: ItemTile, button: MouseButton, shift: bool)
signal item_dropped(from: ItemTile, to: ItemTile)

enum Place { SOCKET, WORN, ARMOR, BAG }

const BETTER := Color(0.55, 0.94, 0.55)
const WORSE := Color(1.0, 0.54, 0.45)
const QUIET := Color(0.62, 0.69, 0.77)
const BAG_SIZE := Vector2(92, 104)
const PICTURE := 72.0

var place: Place
## Number of the socket or bag slot, or the Armor.Slot.
var index := 0
var item: RefCounted:
	set(value):
		item = value
		queue_redraw()

## A support in the bracer that helps nothing.
var idle := false:
	set(value):
		idle = value
		queue_redraw()

## A socket this bracer does not have.
var closed := false:
	set(value):
		closed = value
		queue_redraw()

## Attack power with this bracer on, compared with now. In percent.
var change := 0:
	set(value):
		change = value
		queue_redraw()

## The orb on the mouse, if any. Items it can be used on light up, and nothing can be dragged.
var orb: Orb:
	set(value):
		orb = value
		queue_redraw()

## Found since he last looked.
var is_new := false:
	set(value):
		is_new = value
		queue_redraw()

var _settling: Tween


static func create(p_place: Place, p_index: int, p_size: Vector2) -> ItemTile:
	var tile := ItemTile.new()
	tile.place = p_place
	tile.index = p_index
	tile.size = p_size
	return tile


## The item drops into place.
func settle() -> void:
	rest()
	pivot_offset = size / 2.0
	scale = Vector2.ONE * 1.4
	# Over its neighbours while it is larger than its place.
	z_index = 1
	_settling = create_tween()
	_settling.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_settling.tween_callback(rest)


func rest() -> void:
	if _settling != null:
		_settling.kill()
	scale = Vector2.ONE
	z_index = 0


## Whether an item from another place may go here, and what is here may go there.
func accepts(from: ItemTile) -> bool:
	if from == self:
		return false
	match place:
		Place.SOCKET:
			return not closed and from.item is Rune
		Place.WORN:
			return from.item is Bracer
		Place.ARMOR:
			return from.item is Armor and (from.item as Armor).slot == index
	if from.place == Place.ARMOR:
		return item == null or (item is Armor and (item as Armor).slot == from.index)
	# The worn bracer only leaves its slot when another takes it.
	return from.place != Place.WORN or item is Bracer


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## Lets the keyboard reach it, for screens that are not only for the mouse.
func take_focus() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if closed:
		_draw_cover(rect)
		return
	var boxed := place == Place.BAG or place == Place.ARMOR
	if boxed:
		draw_rect(rect, Color(0.09, 0.11, 0.15))
		draw_rect(rect, (item as Gear).color().darkened(0.25) if item is Gear else Color(0.2, 0.25, 0.32), false, 2.0)
	var picture := Rect2((size.x - PICTURE) / 2.0, 7.0, PICTURE, PICTURE) if boxed else rect
	if item is Rune:
		ItemArt.draw_rune(self, picture.grow(-6.0) if boxed else picture, item as Rune)
	elif item is Bracer:
		ItemArt.draw_bracer(self, picture, item as Bracer)
	elif item is Armor:
		ItemArt.draw_armor(self, picture.grow(-4.0), item as Armor)
		if boxed:
			TitleCard.draw_text(self, (item as Armor).letter(), Vector2(size.x - 17.0, 21.0), 16, (item as Armor).color(), 3)
	elif place == Place.ARMOR:
		ItemArt.draw_picture(self, picture.grow(-4.0), RuneArt.picture(Armor.PICTURES[index], Color(0.17, 0.21, 0.27)), 0.9)
	elif item is Orb:
		ItemArt.draw_orb(self, picture.grow(-6.0), item as Orb)
	if boxed and (item != null or place == Place.ARMOR):
		_draw_tag()
	if idle:
		draw_rect(rect, Color(0.03, 0.04, 0.07, 0.6))
	if orb != null:
		if item is Gear and orb.problem(item as Gear) == "":
			draw_rect(rect, Color(orb.color(), 0.16))
			draw_rect(rect, orb.color(), false, 4.0)
		elif place != Place.SOCKET:
			draw_rect(rect, Color(0.02, 0.03, 0.05, 0.65))
	if is_visible_in_tree() and rect.has_point(get_local_mouse_position()):
		draw_rect(rect, Color(1, 1, 1, 0.12))
	if item is Gear and (item as Gear).locked:
		_draw_lock(Vector2(size.x - 15.0, 14.0))
	if is_new:
		draw_circle(Vector2(11, 11), 6.0, Color(0.02, 0.03, 0.05))
		draw_circle(Vector2(11, 11), 4.5, StationView.GOLD)
	if has_focus():
		draw_rect(rect.grow(2.0), Color.WHITE, false, 2.0)


func _draw_lock(at: Vector2) -> void:
	draw_rect(Rect2(at - Vector2(9, 10), Vector2(18, 20)), Color(0.02, 0.03, 0.05, 0.85))
	draw_arc(at - Vector2(0, 2), 4.0, PI, TAU, 10, Color.WHITE, 2.0)
	draw_rect(Rect2(at + Vector2(-6, -2), Vector2(12, 9)), StationView.GOLD)


## A word or two along the bottom.
func _draw_tag() -> void:
	var text := ""
	var color := QUIET
	if item is Rune:
		text = (item as Rune).short
		color = (item as Rune).color
	elif item is Orb:
		text = Orb.SHORTS[(item as Orb).kind]
		color = (item as Orb).color()
	elif item is Armor:
		var mods := (item as Armor).mods
		text = mods[0].brief() if not mods.is_empty() else ""
		color = (item as Armor).color()
	elif item == null:
		text = Armor.NAMES[index]
	else:
		text = "same" if change == 0 else "%+d%%" % change
		color = QUIET if change == 0 else (BETTER if change > 0 else WORSE)
	TitleCard.draw_text(self, text, Vector2((size.x - TitleCard.width_of(text, 13)) / 2.0, size.y - 9.0), 13, color, 3)


## A steel lid with a rivet in each corner.
func _draw_cover(rect: Rect2) -> void:
	draw_rect(rect, Color("42546a"))
	draw_rect(Rect2(0, 0, rect.size.x, 6), Color("5b7089"))
	draw_rect(Rect2(0, rect.size.y - 6, rect.size.x, 6), Color("2b394a"))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		draw_rect(Rect2(Vector2(12, 12) + corner * (rect.size - Vector2(30, 30)), Vector2(6, 6)), Color("0d131a"))


func _gui_input(event: InputEvent) -> void:
	if focus_mode == Control.FOCUS_ALL and event.is_action_pressed(&"ui_accept"):
		clicked.emit(self, MOUSE_BUTTON_LEFT, false)
		accept_event()
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	# Left waits for the release, since the press may start a drag.
	if button.button_index == MOUSE_BUTTON_LEFT and not button.pressed and Rect2(Vector2.ZERO, size).has_point(button.position):
		clicked.emit(self, MOUSE_BUTTON_LEFT, shift_down(button))
	elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		clicked.emit(self, MOUSE_BUTTON_RIGHT, shift_down(button))
	accept_event()


## Whether Shift is held at this click. The click's own word for it is not always there
## (a trackpad's second-finger click can come without it), so the keyboard is asked too.
static func shift_down(button: InputEventMouseButton) -> bool:
	return button.shift_pressed or Input.is_key_pressed(KEY_SHIFT)


func _get_drag_data(_at: Vector2) -> Variant:
	if item == null or orb != null:
		return null
	var preview := ItemTile.create(Place.SOCKET, 0, Vector2(PICTURE, PICTURE))
	preview.item = item
	preview.modulate.a = 0.8
	# Over the effects of the last move.
	preview.z_index = 3
	set_drag_preview(preview)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is ItemTile and accepts(data as ItemTile)


func _drop_data(_at: Vector2, data: Variant) -> void:
	item_dropped.emit(data as ItemTile, self)
