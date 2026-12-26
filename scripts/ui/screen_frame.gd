class_name ScreenFrame
extends Control
## What every full screen shares: the dim over the game, a carved heading, a line under it, what he owns beside
## it, a line of keys at the bottom, and a box in the middle of the window for the screen's own things.
## While one is open the game is paused and the HUD is hidden. Laid out by docs/ui/ux-rules.md.
##
## A screen adds its controls to `content`, which is the box inside the margins. Built beside StationView, which
## the screens leave one by one.

signal opened
signal closed

## The box every screen is laid out in, whatever the window's shape, and its margins.
const BOX := Vector2(1280, 720)
const SIDE := 80.0
const TOP := 48.0
const BOTTOM := 32.0
## From the top margin to the foot of the heading's letters, of the line under it, and to where content begins.
const LINE_AT := 62.0
const CONTENT_AT := 92.0
## It fades in, and the heading is cut stroke by stroke.
const FADE_TIME := 0.15
const CARVE_TIME := 0.45
## Anything in this group is hidden while a screen is open.
const HUD_GROUP := &"hud"
const BACK_HINT := "Esc  back"
## Room kept free under the content for the line of keys.
const HINT_ROOM := 24.0

## The screens open now, the one on top last. The game stays paused and the HUD hidden until the last closes.
static var _open: Array[ScreenFrame] = []
static var _was_paused := false
static var _hidden: Array[CanvasItem] = []

## Carved, top left.
var heading := "":
	set(value):
		heading = value
		queue_redraw()
## One plain line under the heading.
var line := "":
	set(value):
		line = value
		queue_redraw()
## The keys that work here, bottom right. A screen with no way back says so by leaving "Esc  back" out.
var hint := BACK_HINT:
	set(value):
		hint = value
		queue_redraw()
## What he owns, right of the heading: each a resource of RuneArt and the words beside it.
var purse: Array[Dictionary] = []
## False for a choice he must make: Esc does not close it.
var closable := true:
	set(value):
		closable = value
		if not closable and hint == BACK_HINT:
			hint = ""
## The screen's own things go in here.
var content := Control.new()

var _age := 0.0


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# It is open while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	content.name = "Content"
	add_child(content)
	resized.connect(_lay_out)
	# Hidden by other code than close(): the game must still go on.
	visibility_changed.connect(func() -> void:
		if not visible and _open.has(self):
			_release())


func _ready() -> void:
	_lay_out()


## One thing he owns, shown beside the heading. `id` is a resource RuneArt has a picture of.
func add_purse(id: StringName, words: String, color: Color) -> void:
	purse.append({"id": id, "words": words, "color": color})
	queue_redraw()


func clear_purse() -> void:
	purse.clear()
	queue_redraw()


func open() -> void:
	if visible:
		return
	_age = 0.0
	modulate.a = 0.0
	visible = true
	if _open.is_empty():
		_was_paused = get_tree().paused
		for node: Node in get_tree().get_nodes_in_group(HUD_GROUP):
			if node is CanvasItem and (node as CanvasItem).visible:
				(node as CanvasItem).visible = false
				_hidden.append(node as CanvasItem)
	_open.append(self)
	get_tree().paused = true
	queue_redraw()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	if _open.has(self):
		_release()


func _release() -> void:
	_open.erase(self)
	if _open.is_empty():
		get_tree().paused = _was_paused
		for node: CanvasItem in _hidden:
			if is_instance_valid(node):
				node.visible = true
		_hidden.clear()
	closed.emit()


## Esc: a step back, with its sound. A choice he must make stays, and says false.
func back() -> bool:
	if not visible or not closable:
		return false
	UiSound.back()
	close()
	return true


## The pause menu was opened over it and has closed again. A choice screen marks its card anew.
func resumed() -> void:
	pass


## Freed while open, it must not leave the game paused and the HUD away.
func _exit_tree() -> void:
	close()


## Closes every open screen, the top one first: the hunt they belonged to is over.
## Keeps a full-screen page that is laid out for the box's width in the middle of a wider window. Call it
## when the page is ready, and draw its ground with `ground_of`.
static func centre(page: Control) -> void:
	var fit := func() -> void:
		var spare := maxf(0.0, (page.get_parent_area_size().x - BOX.x) / 2.0)
		page.offset_left = spare
		page.offset_right = -spare
		page.queue_redraw()
	var window := page.get_viewport()
	window.size_changed.connect(fit)
	# The window outlives the page.
	page.tree_exiting.connect(func() -> void: window.size_changed.disconnect(fit))
	fit.call()


## The whole window, in the coordinates of a page that `centre` holds in its middle.
static func ground_of(page: Control) -> Rect2:
	return Rect2(-page.offset_left, 0.0, page.size.x + 2.0 * page.offset_left, page.size.y)


static func close_all() -> void:
	var all := _open.duplicate()
	all.reverse()
	# A copy: something that hears `closed` may open another, and that one stays.
	for frame: ScreenFrame in all:
		frame.close()


static func any_open() -> bool:
	return not _open.is_empty()


## The screen on top, or null.
static func top() -> ScreenFrame:
	return null if _open.is_empty() else _open[-1]


## The box, in this control's own coordinates: 1280×720, in the middle of the window.
func box() -> Rect2:
	return Rect2(((size - BOX) / 2.0).floor(), BOX)


func _lay_out() -> void:
	var inside := box()
	content.position = inside.position + Vector2(SIDE, TOP + CONTENT_AT)
	content.size = Vector2(BOX.x - SIDE * 2.0, BOX.y - TOP - CONTENT_AT - BOTTOM - HINT_ROOM)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or _age > maxf(FADE_TIME, CARVE_TIME):
		return
	_age += delta
	modulate.a = clampf(_age / FADE_TIME, 0.0, 1.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# In the game Main sees Esc first and calls back() itself. This is for a screen that stands alone.
	if event.is_action_pressed(&"ui_cancel") and top() == self and back():
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dim())
	var inside := box()
	var left := inside.position.x + SIDE
	var right := inside.end.x - SIDE
	var top := inside.position.y + TOP
	var height := TypeScale.CARVED_HEADING
	RuneTitle.carve(self, heading.to_upper(), Vector2(left, top), height, TypeScale.weight_of(height), Palette.ICE, clampf(_age / CARVE_TIME, 0.0, 1.0))
	_words(line, Vector2(left, top + LINE_AT), TypeScale.BODY, Palette.QUIET)
	# What he owns, from the right edge inwards, on the heading's line.
	var at := right
	for i: int in range(purse.size() - 1, -1, -1):
		var held := purse[i]
		var words: String = held["words"]
		var id: StringName = held["id"]
		var color: Color = held["color"]
		at -= RuneArt.count_room(TypeScale.LEAD) + TitleCard.width_of(words, TypeScale.LEAD)
		RuneArt.draw_count(self, id, words, Vector2(at, top + height - 2.0), TypeScale.LEAD, color, TypeScale.outline_of(TypeScale.LEAD))
		at -= 28.0
	var hint_wide := TitleCard.width_of(hint, TypeScale.SMALL)
	_words(hint, Vector2(right - hint_wide, inside.end.y - BOTTOM), TypeScale.SMALL, Palette.QUIET)


func _words(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TypeScale.outline_of(font_size), Palette.outline())
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
