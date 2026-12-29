class_name HoverCard
extends PanelContainer
## A solid card beside whatever the mouse or the mark is on, telling more of it. It never covers the place it
## is given. One look for every screen: the palette's panel and edge, the thing's own colour on its name.
##
## A screen makes one, and calls `watch` for each control that has more to tell. The card then shows on hover
## and on focus alike, so the keys reach what the mouse reaches.

const WIDTH := 330.0
const GAP := 14.0

var _picture := TextureRect.new()
var _title := Label.new()
var _text := RichTextLabel.new()
var _style := StyleBoxFlat.new()
var _beside := Rect2()
var _hung := false
## What the card is showing for now, so that leaving another control does not hide it.
var _told_of: Control
## Every control it watches, and whether the mouse is on it now.
var _watched: Dictionary[Control, bool] = {}
var _tells: Dictionary[Control, Callable] = {}


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over everything else on the screen, also runes that drop in.
	z_index = 5
	_style.bg_color = Palette.PANEL
	_style.border_color = Palette.BORDER
	_style.set_border_width_all(2)
	_style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", _style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	_picture.custom_minimum_size = Vector2(48, 48)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_picture)
	_title.add_theme_font_size_override("font_size", TypeScale.LEAD)
	_title.add_theme_constant_override("outline_size", TypeScale.outline_of(TypeScale.LEAD))
	_title.add_theme_color_override("font_outline_color", Palette.outline())
	head.add_child(_title)
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size.x = WIDTH
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override("normal_font_size", TypeScale.BODY)
	_text.add_theme_color_override("default_color", Palette.TEXT)
	column.add_child(_text)
	# The height is known only after the text has been laid out.
	resized.connect(_place)


## The card goes beside this place, which is in the same space as the card.
## `hung` hangs it from the top of that place instead of centering it there.
func show_card(beside: Rect2, title: String, color: Color, text: String, picture: Texture2D = null, hung := false) -> void:
	_beside = beside
	_hung = hung
	_picture.texture = picture
	_picture.visible = picture != null
	_title.text = title
	_title.add_theme_color_override("font_color", color)
	_text.text = text
	visible = true
	reset_size()
	_place()


## From now on the card tells of `control` while the mouse or the mark is on it. `tell` is asked each time and
## answers {"title", "color", "text"} and maybe "picture" and "hung"; an empty answer shows no card.
## "beside", a place in the card's own space, stands in for the control's place when the card must keep clear of more.
## The card shows where the control stood when it was asked; a control that moves under it must ask again.
func watch(control: Control, tell: Callable) -> void:
	if _watched.has(control):
		return
	_watched[control] = false
	_tells[control] = tell
	# Methods of the card, not lambdas: the engine drops them when either side is freed.
	control.mouse_entered.connect(_on_reached.bind(control, tell, true))
	control.focus_entered.connect(_on_reached.bind(control, tell, false))
	control.mouse_exited.connect(_on_left.bind(control, true))
	control.focus_exited.connect(_on_left.bind(control, false))
	control.visibility_changed.connect(_on_gone.bind(control, false))
	control.tree_exiting.connect(_on_gone.bind(control, true))


func put_away() -> void:
	visible = false
	_told_of = null


## What `control` has to tell has changed under the card that tells of it.
func tell_again(control: Control) -> void:
	if _told_of == control and _tells.has(control):
		_on_reached(control, _tells[control], false)


func _on_reached(control: Control, tell: Callable, by_mouse: bool) -> void:
	if by_mouse:
		_watched[control] = true
	var told: Dictionary = tell.call()
	if told.is_empty():
		# Nothing to tell of this one. The card of another he has left goes.
		if _told_of != null and _told_of != control and not _told_of.has_focus() and not _watched.get(_told_of, false):
			put_away()
		return
	_told_of = control
	# The card and the control may hang from different parents.
	var beside := control.get_global_rect()
	if get_parent_control() != null:
		beside = get_parent_control().get_global_transform().affine_inverse() * beside
	show_card(told.get("beside", beside), str(told.get("title", "")), told.get("color", Palette.TEXT), str(told.get("text", "")), told.get("picture"), told.get("hung", false))


## The mouse left it, or the mark did. The card stays while the other is still on it.
func _on_left(control: Control, by_mouse: bool) -> void:
	if by_mouse:
		_watched[control] = false
	if _told_of == control and not control.has_focus() and not _watched.get(control, false):
		put_away()


## It was hidden, or taken out of the tree: no exit will come.
func _on_gone(control: Control, freed: bool) -> void:
	if freed:
		_watched.erase(control)
		_tells.erase(control)
	elif control.is_visible_in_tree():
		return
	else:
		_watched[control] = false
	if _told_of == control:
		put_away()


func _place() -> void:
	if is_inside_tree():
		position = place_beside(_beside, size, get_parent_area_size(), _hung)


## Where a card of `card` size goes: right of what it tells of, or left when the right has no room.
## Centered on it, or with `hung` level with its top, so nothing above it is covered.
static func place_beside(beside: Rect2, card: Vector2, room: Vector2, hung := false) -> Vector2:
	var at := Vector2(beside.end.x + GAP, beside.position.y if hung else beside.get_center().y - card.y / 2.0)
	if at.x + card.x > room.x - GAP:
		at.x = beside.position.x - GAP - card.x
	return Vector2(at.x, clampf(at.y, GAP, maxf(GAP, room.y - card.y - GAP)))
