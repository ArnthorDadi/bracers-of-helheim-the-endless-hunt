class_name Paper
## The paper-cutout look. On as the game comes; the settings page turns it off (`on`, kept by Settings).
## Bodies and walls made after the switch changes follow it: the next stage, in practice.
## Animation, colours and shapes stay what they are.
## - his body becomes one piece of cut paper with a pale edge and a thrown shadow (wrap),
## - an enemy's body gets the same edge and shadow drawn behind its sprites (edge): there are many of them,
##   and a wrapped body costs a copy of the screen each,
## - walls get a pale cut edge along their top (Wall asks `on`),
## - the page's grain lies over the world (grain).

const CUT: Shader = preload("res://shaders/paper_cut.gdshader")
const GRAIN: Shader = preload("res://shaders/paper_grain.gdshader")
const FLAT: Shader = preload("res://shaders/paper_flat.gdshader")
const EDGE := Color(0.93, 0.89, 0.78)
## Where the copies of a drawn thing lie around it, to be its edge.
const AROUND: Array[Vector2] = [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]
## The edge of a drawn thing, in pixels of the screen.
const DRAWN_EDGE := 1.5

const CARD: Shader = preload("res://shaders/paper_card.gdshader")

static var _flat: ShaderMaterial
static var _card: ShaderMaterial
## Half the side of the sheet of grain that follows him.
const SHEET := 2400.0

static var on := true


## Whether bodies and walls are paper. Each takes the look when it is made.
static func set_on(wanted: bool) -> void:
	on = wanted


## Everything a body draws with becomes one piece of paper. Its parts keep their order and their own paint.
static func wrap(body: Node2D) -> void:
	if on and not body.has_node(^"Paper"):
		_as_one(body)


## One piece all the same with the look off, for what is done to the whole of him: no edge, no shadow.
static func hold(body: Node2D) -> CanvasGroup:
	if not body.has_node(^"Paper"):
		var paint := _as_one(body).material as ShaderMaterial
		paint.set_shader_parameter(&"width", 0.0)
		paint.set_shader_parameter(&"shade", 0.0)
	return body.get_node(^"Paper") as CanvasGroup


static func _as_one(body: Node2D) -> CanvasGroup:
	var piece := CanvasGroup.new()
	piece.name = &"Paper"
	piece.fit_margin = 14.0
	piece.clear_margin = 14.0
	var paint := ShaderMaterial.new()
	paint.shader = CUT
	piece.material = paint
	for part: Node in body.get_children():
		if part is CanvasItem:
			body.remove_child(part)
			piece.add_child(part)
	body.add_child(piece)
	return piece


## The same look for a body made of sprites, for a few draws: see PaperEdge.
static func edge(body: Node2D) -> void:
	if not on or body.has_node(^"Edge"):
		return
	var drawn := PaperEdge.new()
	drawn.name = &"Edge"
	body.add_child(drawn)
	body.move_child(drawn, 0)


## What paints a copy of a drawn thing as its pale edge: one for all of them, so they are drawn together.
static func flat() -> ShaderMaterial:
	if _flat == null:
		_flat = ShaderMaterial.new()
		_flat.shader = FLAT
		_flat.set_shader_parameter(&"edge", EDGE)
	return _flat


## What the rooms are painted with: coloured card with a marker run over it, one for all. None with the look off.
static func card() -> ShaderMaterial:
	if on and _card == null:
		_card = ShaderMaterial.new()
		_card.shader = CARD
	return _card if on else null


## The pale edge of a thing that draws itself: four copies behind it, one to each side, each painted by
## `paint` (which takes what to draw on) in the flat colour. Nothing when the look is off. Whoever redraws
## the thing redraws these.
static func copies(thing: Node2D, paint: Callable) -> Array[Node2D]:
	var made: Array[Node2D] = []
	if not on:
		return made
	for way: Vector2 in AROUND:
		var copy := Node2D.new()
		copy.position = way * DRAWN_EDGE / maxf(absf(thing.scale.x), 0.01)
		copy.show_behind_parent = true
		copy.material = flat()
		copy.draw.connect(paint.bind(copy))
		thing.add_child(copy)
		made.append(copy)
	return made


## A board of a menu as a sheet of paper lying on the screen: its thrown shadow and its pale edge, drawn on
## `on` before the board itself is. `seen` fades both with the board. Nothing when the look is off.
static func sheet(on: CanvasItem, board: Rect2, seen := 1.0) -> void:
	if not Paper.on:
		return
	on.draw_rect(Rect2(board.position + Vector2(7.0, 8.0), board.size), Color(0.0, 0.0, 0.0, 0.45 * seen))
	on.draw_rect(board.grow(4.0), Color(EDGE, seen))


## The page's grain over the world, carried by him so it is always under the camera.
static func grain(carrier: Node2D) -> void:
	if not on:
		return
	var sheet := ColorRect.new()
	sheet.name = &"Grain"
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.position = Vector2(-SHEET, -SHEET)
	sheet.size = Vector2(SHEET, SHEET) * 2.0
	sheet.z_index = 200
	var paint := ShaderMaterial.new()
	paint.shader = GRAIN
	sheet.material = paint
	carrier.add_child(sheet)
