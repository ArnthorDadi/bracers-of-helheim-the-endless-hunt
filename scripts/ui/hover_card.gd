class_name HoverCard
extends PanelContainer
## A solid card beside whatever the mouse is on. It never covers the place it is given.

const WIDTH := 330.0
const GAP := 14.0

var _picture := TextureRect.new()
var _title := Label.new()
var _text := RichTextLabel.new()
var _style := StyleBoxFlat.new()
var _beside := Rect2()
var _hung := false


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over everything else on the screen, also runes that drop in.
	z_index = 5
	_style.bg_color = Color(0.055, 0.075, 0.11)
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
	_title.add_theme_font_size_override("font_size", 22)
	head.add_child(_title)
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size.x = WIDTH
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override("normal_font_size", 17)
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
	_style.border_color = color
	_text.text = text
	visible = true
	reset_size()
	_place()


func _place() -> void:
	position = place_beside(_beside, size, get_parent_area_size(), _hung)


## Where a card of `card` size goes: right of what it tells of, or left when the right has no room.
## Centered on it, or with `hung` level with its top, so nothing above it is covered.
static func place_beside(beside: Rect2, card: Vector2, room: Vector2, hung := false) -> Vector2:
	var at := Vector2(beside.end.x + GAP, beside.position.y if hung else beside.get_center().y - card.y / 2.0)
	if at.x + card.x > room.x - GAP:
		at.x = beside.position.x - GAP - card.x
	return Vector2(at.x, clampf(at.y, GAP, maxf(GAP, room.y - card.y - GAP)))
