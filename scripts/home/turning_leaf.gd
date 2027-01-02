class_name TurningLeaf
extends Control
## The leaves of the collection's book that go over, drawn over the cards. A page is printed with what lies on it, so that it
## can bend with the leaf: whoever turns the book prints the faces (`empty`, then what lies there), calls `wait`, and is
## told by `tick` when the prints are ready and the cards may change under the leaf.

## What a tick brought: nothing, or that the faces are printed.
enum Came { NOTHING, PRINTED }

const TURN := 0.6
## A leaf is this many strips, and its fold follows its outer edge by this share of the turn.
const STRIPS := 16
const LAG := 0.6
## How many leaves go over in a turn: one, or as many as lie between here and the tab whose ribbon he took, up to
## `RIFFLE_MOST`. Then each takes `RIFFLE` seconds and starts `RIFFLE_GAP` after the one before. All but the first
## and the last are bare: `_blank_left` and `_blank_right` are a leaf with nothing on it.
const RIFFLE_MOST := 8
const RIFFLE := 0.34
const RIFFLE_GAP := 0.085
## A leaf that has landed is still there for `SETTLE` seconds, going clear over the cards that are under it now.
const SETTLE := 0.2

## The prints of the left and the right page, and of the one the leaf will land on.
var left := SubViewport.new()
var right := SubViewport.new()
var under := SubViewport.new()
## How far over it is, 1 when it lies, and which way it goes (1 on, -1 back).
var turn := 1.0
var way := 1
var leaves := 1
## Frames that pass before a print is used, for the cards to be drawn on it.
var printing := 0
## While a leaf goes on, the page it will land on still shows its old cards, printed.
var covered := false
var settle := 0.0
var _flipped := 1
var _blank_left := SubViewport.new()
var _blank_right := SubViewport.new()
var _book: OpenBook


func _init(book: OpenBook) -> void:
	_book = book
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for view: SubViewport in [left, right, under, _blank_left, _blank_right]:
		view.transparent_bg = true
		view.gui_disable_input = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)


## The bare leaves are as large as the pages are now.
func fit() -> void:
	if _blank_left.size != Vector2i((_book.rect.size * Vector2(0.5, 1.0)).ceil()):
		_print_blank(_blank_left, false)
		_print_blank(_blank_right, true)


## Takes the old print off and makes it as large as that page, whose place in the book it returns.
func empty(view: SubViewport, right_page: bool) -> Rect2:
	for old: Node in view.get_children():
		view.remove_child(old)
		old.queue_free()
	var half := _book.half_rect(right_page)
	_book.art.cut(half.size)
	view.size = Vector2i(half.size.ceil())
	return half


## The faces are laid out: they are printed in a moment.
func wait() -> void:
	printing = 3


## So many leaves lift now.
func lift(to_way: int, many := 1) -> void:
	way = to_way
	leaves = many
	_flipped = 1
	turn = 0.0
	queue_redraw()


## Nothing turns.
func lie() -> void:
	turn = 1.0
	settle = 0.0
	printing = 0
	covered = false
	queue_redraw()


## What is printed for the page it landed on goes clear over the page itself.
func clear_over(to_way: int) -> void:
	way = to_way
	settle = SETTLE


func is_turning() -> bool:
	return turn < 1.0


func tick(delta: float) -> Came:
	if printing > 0:
		printing -= 1
		queue_redraw()
		return Came.PRINTED if printing == 0 else Came.NOTHING
	if turn < 1.0:
		turn = minf(1.0, turn + delta / _lasts())
		# Each leaf is heard as it lifts.
		while _flipped < leaves and turn * _lasts() >= _flipped * RIFFLE_GAP:
			Sound.play(&"card_flip", -7.0, 1.25 + 0.04 * _flipped)
			_flipped += 1
		queue_redraw()
		if turn >= 1.0:
			covered = false
			settle = SETTLE
	elif settle > 0.0:
		settle = maxf(0.0, settle - delta)
		queue_redraw()
		if settle == 0.0:
			for view: SubViewport in [left, right, under]:
				view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return Came.NOTHING


## The signs on a print beat as those on the page do. They lie last on it.
func redraw_signs() -> void:
	for view: SubViewport in [left, right, under]:
		if view.get_child_count() > 0:
			(view.get_child(-1) as Control).queue_redraw()


## A bare leaf of a half: what goes by between the first and the last of many leaves.
func _print_blank(view: SubViewport, right_page: bool) -> void:
	var half := empty(view, right_page)
	var leaf := Control.new()
	leaf.size = half.size
	leaf.draw.connect(func() -> void: _book.art.draw_leaf(leaf, Vector2(0.0 if right_page else half.size.x, 0.0), 1.0 if right_page else -1.0, OpenBook.BARE_PAGE))
	view.add_child(leaf)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The leaf that turns, over the cards. It is a row of strips from the fold out, each bent a little further than
## the one before: his hand has the outer edge, so that leads and the fold follows, and the leaf curls as paper does.
## Its face shows while it still stands on the side it came from and its back once it is over. It throws a shadow
## on the page under it.
func _draw() -> void:
	if printing > 0 or not Settings.screen_effects:
		return
	if turn >= 1.0:
		# Landed: it lies flat on its page and goes clear, and the cards themselves are under it.
		if settle > 0.0:
			var landed := Rect2(_book.rect.position + Vector2(0.0 if way > 0 else _book.rect.size.x / 2.0, 0.0), Vector2(_book.rect.size.x / 2.0, _book.rect.size.y))
			draw_texture_rect((left if way > 0 else right).get_texture(), landed, false, Palette.faded(Color.WHITE, settle / SETTLE))
		return
	var wide := _book.rect.size.x / 2.0
	var lands := Rect2(_book.rect.position + Vector2(0.0 if way > 0 else wide, 0.0), Vector2(wide, _book.rect.size.y))
	var lifts := Rect2(_book.rect.position + Vector2(wide if way > 0 else 0.0, 0.0), Vector2(wide, _book.rect.size.y))
	var blank_lifts := (_blank_right if way > 0 else _blank_left).get_texture()
	var blank_lands := (_blank_left if way > 0 else _blank_right).get_texture()
	var last := leaves - 1
	# The page the leaves land on keeps its old cards until the first is down, and is then the back of whichever
	# landed last: a bare leaf, until the last of them.
	if covered:
		draw_texture_rect(blank_lands if _gone(0) >= 1.0 else under.get_texture(), lands, false)
	# Where they lift from, the leaves still to go lie over the page that will be there: bare ones.
	if last > 0 and _gone(last) <= 0.0:
		draw_texture_rect(blank_lifts, lifts, false)
	# Of the leaves in the air, those still on the side they lift from lie under the ones that left before them,
	# and those over the fold lie on the ones that went before. The first has the page that lay open on its face
	# and the last the page that will on its back: the rest are bare.
	var face := (right if way > 0 else left).get_texture()
	var back := (left if way > 0 else right).get_texture()
	for leaf: int in range(last, -1, -1):
		var gone := _gone(leaf)
		if gone < 0.5 and (gone > 0.0 or leaf == 0):
			_draw_one(gone, face if leaf == 0 else blank_lifts, back if leaf == last else blank_lands)
	for leaf: int in leaves:
		var gone := _gone(leaf)
		if gone >= 0.5 and gone < 1.0:
			_draw_one(gone, face if leaf == 0 else blank_lifts, back if leaf == last else blank_lands)


## How long all the leaves of a turn take, and how far over one of them is, 0 to 1.
func _lasts() -> float:
	return TURN if leaves <= 1 else RIFFLE + (leaves - 1) * RIFFLE_GAP


func _gone(leaf: int) -> float:
	if leaves <= 1:
		return turn
	return clampf((turn * _lasts() - leaf * RIFFLE_GAP) / RIFFLE, 0.0, 1.0)


## One leaf, `far_over` of its way from the side it lifts from to the other, with `face` up until it is over the
## fold and `back` after.
func _draw_one(far_over: float, face: Texture2D, back: Texture2D) -> void:
	var sheet := _book.rect.grow(-BookArt.EDGE)
	var wide := _book.rect.size.x / 2.0
	var fold := _book.rect.position.x + wide
	var gone := smoothstep(0.0, 1.0, far_over)
	# Where the leaf's edge runs, from the fold out: how far across, and how high off the page.
	var across: PackedFloat32Array = [0.0]
	var lifted: PackedFloat32Array = [0.0]
	var bends: PackedFloat32Array = []
	for strip: int in STRIPS:
		var far := (strip + 0.5) / STRIPS
		var bend := PI * smoothstep(0.0, 1.0, clampf(gone * (1.0 + LAG) - LAG * (1.0 - far), 0.0, 1.0))
		bends.append(bend)
		across.append(across[-1] + cos(bend) * wide / STRIPS)
		lifted.append(lifted[-1] + sin(bend) * wide / STRIPS)
	# Its shadow first, flat on the pages, further off the higher the leaf stands.
	for strip: int in STRIPS:
		var high := (lifted[strip] + lifted[strip + 1]) / 2.0
		var from := fold + (across[strip] + lifted[strip] * 0.35) * way
		var to := fold + (across[strip + 1] + lifted[strip + 1] * 0.35) * way
		if absf(to - from) > 0.5:
			draw_colored_polygon([Vector2(from, sheet.position.y + 6.0), Vector2(to, sheet.position.y + 6.0), Vector2(to, sheet.end.y + 4.0), Vector2(from, sheet.end.y + 4.0)],
				Palette.faded(Palette.INK, 0.2 * clampf(high / (wide * 0.4), 0.0, 1.0)))
	var top: PackedVector2Array = []
	var foot: PackedVector2Array = []
	for point: int in STRIPS + 1:
		# Seen from above: what stands higher is nearer the eye, so it is drawn higher and a little taller.
		top.append(Vector2(fold + across[point] * way, _book.rect.position.y - lifted[point] * 0.2))
		foot.append(Vector2(fold + across[point] * way, _book.rect.end.y - lifted[point] * 0.05))
	for strip: int in STRIPS:
		if absf(top[strip + 1].x - top[strip].x) < 0.5:
			continue
		# Its face is the page it lifts off and its back the page it lands on, each printed with what lies on it:
		# so the leaf has the page's own worn edge, and the cards bend with it. A strip on edge is darkest.
		var is_back := cos(bends[strip]) < 0.0
		var is_right := (way > 0) != is_back
		var print := back if is_back else face
		var from := float(strip) / STRIPS
		var to := float(strip + 1) / STRIPS
		if not is_right:
			from = 1.0 - from
			to = 1.0 - to
		var shade := Color.WHITE.lerp(Palette.PAGE_SHADE.darkened(0.45), sin(bends[strip]) * 0.5)
		draw_polygon([top[strip], top[strip + 1], foot[strip + 1], foot[strip]], [shade, shade, shade, shade],
			[Vector2(from, 0.0), Vector2(to, 0.0), Vector2(to, 1.0), Vector2(from, 1.0)], print)
