class_name DealtCard
extends ChoiceCard
## One thing he may choose, as a collectable card he could hold: a name, a picture in its window, what it is and
## what it does. Level up and the hoard (artifacts and runes) deal these side by side.
##
## Under the mouse it tilts towards him like a card turned in the light; marked by the keys it sways a little by
## itself. How rare it is shows in the ground behind its picture (`rank`): epic has a night sky, legendary has
## cosmos foil and sparks on it (dealt_card.gdshader). The word for it is printed too.
##
## It is walked, taken and refused as every ChoiceCard. `low`, `cost`, `mark` and `sold` are not printed on it.

const FACE := Vector2(232, 340)
const SHADER: Shader = preload("res://shaders/dealt_card.gdshader")
## The face is drawn at this many times its size, so its words stay sharp when it leans.
const FINE := 2
## Room around the card for what leans out of it, its shadow and its mark.
const ROOM := 56.0
const MARGIN := 18.0
const WINDOW_TOP := 48.0
## The window's share of the card's height.
const WINDOW_TALL := 0.44
const PICTURE := 112.0
## How far a marked card rises.
const RISE := 8.0
## It follows the mouse this fast, and sways this far without one.
const TURN := 11.0
const SWAY := 0.42
## The foil stirs this much on its own, so that it lives while nothing touches it.
const STIR := 0.12
const DEAL_FROM := 44.0

## 0 common, 1 rare, 2 epic, 3 legendary: the places of Growth.TIERS.
var rank := 0:
	set(value):
		rank = value
		_print()
## Marked by a screen that walks its cards itself and never gives them the focus.
var lit := false
## Steps back while another is marked.
var aside := false
## Draws what is in the window in place of `picture`: called with the window's canvas and its rect.
var draw_window := Callable()
## The window's picture moves: it is drawn anew each frame.
var spinning := false:
	set(value):
		if spinning != value:
			spinning = value
			_print()
## Struck by light, 1 at the most. It fades by itself.
var struck := 0.0

var _paper := Control.new()
var _paint := ShaderMaterial.new()
var _view := SubViewport.new()
var _words_on := Control.new()
var _art := Control.new()
var _tilt := Vector2.ZERO
var _lift := 0.0
var _dim := 0.0
var _age := 0.0


func _init(face := FACE) -> void:
	super()
	custom_minimum_size = face
	size = face
	_paint.shader = SHADER
	_view.size = Vector2i(face) * FINE
	_view.size_2d_override = Vector2i(face)
	_view.size_2d_override_stretch = true
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_words_on.size = face
	_words_on.draw.connect(_draw_words)
	_view.add_child(_words_on)
	_art.clip_contents = true
	# The pictures are small and square-edged: they stay so.
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.draw.connect(_draw_art)
	_view.add_child(_art)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.material = _paint
	_paper.draw.connect(func() -> void: _paper.draw_rect(Rect2(Vector2.ZERO, size).grow(ROOM), Palette.TEXT))
	add_child(_paper)
	resized.connect(_lay_out)
	_lay_out()


func _ready() -> void:
	_paint.set_shader_parameter(&"face", _view.get_texture())
	_print()


func is_marked() -> bool:
	return lit or has_focus()


## Where the picture stands in the card.
func window() -> Rect2:
	return Rect2(MARGIN - 4.0, WINDOW_TOP, size.x - 2.0 * MARGIN + 8.0, roundf(size.y * WINDOW_TALL))


## How far it leans now, -1 to 1 each way.
func tilt() -> Vector2:
	return _tilt


func _lay_out() -> void:
	_view.size = Vector2i(size) * FINE
	_view.size_2d_override = Vector2i(size)
	_words_on.size = size
	_art.position = window().position
	_art.size = window().size
	_paint.set_shader_parameter(&"size", size)
	var hole := window()
	_paint.set_shader_parameter(&"window", Vector4(hole.position.x, hole.position.y, hole.size.x, hole.size.y))
	_paper.queue_redraw()
	_print()


## Prints the face anew: something on it changed.
func _print() -> void:
	_words_on.queue_redraw()
	_art.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if spinning else SubViewport.UPDATE_ONCE
	_paint.set_shader_parameter(&"rank", rank)
	_paint.set_shader_parameter(&"tint", color)
	_paint.set_shader_parameter(&"page", Paper.EDGE)
	_paint.set_shader_parameter(&"ink", Palette.INK)
	_paint.set_shader_parameter(&"mark", Palette.LIT)
	_paint.set_shader_parameter(&"edge", Paper.EDGE if rank == 0 else Paper.EDGE.lerp(Growth.TIERS[rank][2], 0.75))
	_paint.set_shader_parameter(&"cut", float(absi(title.hash()) % 97))


## Where he turns it: towards the mouse when that is on it, else a slow sway while it is marked.
func _leaning() -> Vector2:
	if not is_marked():
		return Vector2.ZERO
	var mouse := get_local_mouse_position()
	if Rect2(Vector2.ZERO, size).has_point(mouse):
		return (mouse / size * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	return Vector2(sin(_age * 1.1), cos(_age * 0.8) * 0.6) * SWAY


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	super(delta)
	_age += delta
	var moves := Settings.screen_effects
	var follow := 1.0 - exp(-TURN * delta)
	_tilt = _tilt.lerp(_leaning() * moves, follow)
	_lift = lerpf(_lift, float(is_marked()), follow)
	_dim = lerpf(_dim, float(aside or not is_open()), follow)
	struck = maxf(0.0, struck - delta * FLASH_FADE)
	if spinning:
		_art.queue_redraw()
	_paint.set_shader_parameter(&"tilt", _tilt)
	_paint.set_shader_parameter(&"shine", _tilt + Vector2(sin(_age * 0.7), cos(_age * 0.9)) * STIR * moves)
	_paint.set_shader_parameter(&"lift", _lift)
	_paint.set_shader_parameter(&"marked", _lift)
	_paint.set_shader_parameter(&"dim", _dim)
	_paint.set_shader_parameter(&"flash", maxf(struck, _flash))
	# Dealt from below, and raised when marked.
	_paper.position.y = DEAL_FROM * pow(1.0 - reveal, 3.0) - RISE * _lift


## A change to anything it says comes here, as on every ChoiceCard: the words go onto the paper, not the button.
func _draw() -> void:
	_print()


func _draw_art() -> void:
	var hole := Rect2(Vector2.ZERO, _art.size)
	if draw_window.is_valid():
		draw_window.call(_art, hole)
	elif picture != null:
		var side := minf(PICTURE, hole.size.y - 20.0)
		_art.draw_texture_rect(picture, Rect2(hole.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false)


func _draw_words() -> void:
	var font := ThemeDB.fallback_font
	var wide := size.x - 2.0 * MARGIN
	# The largest size its whole name fits in.
	var name_size := TypeScale.SMALL
	for one: int in [TypeScale.LEAD, TypeScale.LIST, TypeScale.BODY]:
		if _wide(font, title, one) <= wide:
			name_size = one
			break
	_words_on.draw_string(font, Vector2(MARGIN, WINDOW_TOP - 14.0), fit(title, name_size, wide), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Palette.INK)
	var at := Vector2(MARGIN, window().end.y + 20.0)
	# What it is: how rare, or what kind of thing.
	var kind := tag.to_upper() if tag != "" else note
	if kind != "":
		_words_on.draw_string(font, at, fit(kind, TypeScale.SMALL, wide), HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.SMALL, Palette.inked(tag_color if tag != "" else note_color, Paper.EDGE))
	at.y += 8.0
	# At the foot what he holds of it, or why he cannot have it.
	var foot := _paragraph(locked if locked != "" else held, TypeScale.SMALL, wide, 2)
	var foot_top := size.y - MARGIN - foot.get_size().y
	if locked != "" or held != "":
		foot.draw(_words_on.get_canvas_item(), Vector2(MARGIN, foot_top), Palette.inked(Palette.WORSE if locked != "" else Palette.QUIET, Paper.EDGE))
	else:
		foot_top = size.y - MARGIN
	var line_tall := font.get_height(TypeScale.BODY)
	var said := _paragraph(body, TypeScale.BODY, wide, maxi(1, int((foot_top - at.y) / line_tall)))
	said.draw(_words_on.get_canvas_item(), at, Palette.INK)


## Whether all of its body is printed, not cut with "…".
func says_all() -> bool:
	var room := size.y - MARGIN - window().end.y - 28.0
	if held != "":
		room -= _paragraph(held, TypeScale.SMALL, size.x - 2.0 * MARGIN, 2).get_size().y
	return _paragraph(body, TypeScale.BODY, size.x - 2.0 * MARGIN, 99).get_size().y <= room


func _paragraph(words: String, font_size: int, wide: float, most: int) -> TextParagraph:
	var lines := TextParagraph.new()
	lines.width = wide
	lines.max_lines_visible = most
	lines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_string(words, ThemeDB.fallback_font, font_size)
	return lines
