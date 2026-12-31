class_name BookArt
extends RefCounted
## The collection's book, in cut paper like the gate of the title: an old book of spells bound in leather with brass
## on its corners, its leaves of deer skin, uneven and stained. Every piece has a pale cut edge and throws a shadow
## on the one under it, which makes the flat pieces deep. It can slide its pieces by `lean`, the deepest most, but
## the collection lets it lie still.
##
## A half of the book is cut once for a size (`cut`) and drawn from the fold outwards: x from 0 at the fold to the
## half's width, mirrored for the left one. The front of the shut book is drawn the same way from its spine.

## The shadow a piece throws, and how far the bottom piece slides for a pointer at the screen's edge.
const DROP := Vector2(5.0, 7.0)
const SLIDE := 14.0
## The cover shows this far around the leaves.
const EDGE := 14.0
## Leaves under the two that lie open: each shows this much further out than the one over it.
const UNDER := 3
const UNDER_STEP := 2.5

## One side of the open book: [[how deep it lies 0 to 1, [[shape, colour], ...]], ...], from the bottom up.
var _halves: Array[Array] = [[], []]
var _front: Array[Array] = []
var _size := Vector2.ZERO
var _dice := RandomNumberGenerator.new()


## Cuts the book for a half this large. Nothing if it is cut so already.
func cut(half: Vector2) -> void:
	if half.is_equal_approx(_size):
		return
	_size = half
	for side: int in 2:
		_dice.seed = 77 + side * 13
		_halves[side] = _cut_half(half, -1.0 if side == 0 else 1.0)
	_dice.seed = 5
	_front = _cut_front(half)


## A half of the open book, from the bottom up: leather, brass, the leaves under, and the leaf that lies open.
## `way` is -1 for the left half, which is drawn mirrored: its shadows are cut to the other side so they fall
## the same way on the screen.
func _cut_half(half: Vector2, way: float) -> Array[Array]:
	var out: Array[Array] = []
	var drop := Vector2(DROP.x * way, DROP.y)
	var leather := _by_hand(_box(Rect2(0.0, 0.0, half.x, half.y)), 1.2, true)
	out.append([1.0, _piece(leather, Palette.COVER, 3.0, drop * 1.6)])
	# Tooled lines in the leather, and brass on the two outer corners.
	var brass: Array = []
	for corner: int in 2:
		var at := Vector2(half.x, 0.0 if corner == 0 else half.y)
		var up := 1.0 if corner == 0 else -1.0
		brass.append_array(_piece(_by_hand([at, at + Vector2(-46.0, 0), at + Vector2(-30.0, 16.0 * up), at + Vector2(-16.0, 30.0 * up), at + Vector2(0, 46.0 * up)], 0.8, false), Palette.BRASS, 2.0, drop * 0.5))
	out.append([0.9, brass])
	var leaves := Rect2(0.0, EDGE, half.x - EDGE, half.y - EDGE * 2.0)
	for under: int in range(UNDER, 0, -1):
		var grown := Rect2(leaves.position, leaves.size + Vector2(under * UNDER_STEP, under * UNDER_STEP))
		out.append([0.25 + 0.15 * under, _piece(_skin(grown, 1.6), Palette.PAGE_SHADE.lerp(Palette.PAGE, 0.25 * (UNDER - under)), 1.0, drop * 0.35)])
	var top := _piece(_skin(leaves, 2.6), Palette.PAGE, 1.5, drop * 0.5)
	# Deer skin is never one colour: darker where it was handled, and a pale patch or two.
	for stain: int in 9:
		var at := Vector2(_dice.randf_range(30.0, leaves.size.x - 30.0), leaves.position.y + _dice.randf_range(20.0, leaves.size.y - 20.0))
		var dark := stain % 3 != 0
		top.append([_blot(at, _dice.randf_range(18.0, 54.0)), Palette.faded(Palette.PAGE_SHADE if dark else Paper.EDGE, 0.2 if dark else 0.14)])
	# It darkens towards its edges.
	for rim: int in 4:
		top.append([_box(Rect2(leaves.end.x - (rim + 1) * 7.0, leaves.position.y, 7.0, leaves.size.y)), Palette.faded(Palette.PAGE_SHADE, 0.24 - rim * 0.05)])
		top.append([_box(Rect2(0.0, leaves.position.y + rim * 6.0, leaves.size.x, 6.0)), Palette.faded(Palette.PAGE_SHADE, 0.2 - rim * 0.05)])
		top.append([_box(Rect2(0.0, leaves.end.y - (rim + 1) * 6.0, leaves.size.x, 6.0)), Palette.faded(Palette.PAGE_SHADE, 0.2 - rim * 0.05)])
	# And falls away into the fold.
	for step: int in 12:
		var far := step / 12.0
		top.append([_box(Rect2(step * 3.0, leaves.position.y, 3.0, leaves.size.y)), Palette.faded(Palette.INK, 0.26 * (1.0 - far) * (1.0 - far))])
	out.append([0.0, top])
	return out


## The front of the shut book, as a stack of cut pieces, each throwing its shadow on the one under it: the leaves,
## the board of leather, a second sheet of leather on it, a dark panel in that, a frame of brass, plates on the
## corners with a smaller plate and a rivet on each, bands over the spine, and in the middle a disc of dark brass,
## the three-cornered knot of the cards' backs on it, a hub, and the socket of a stone that glows.
func _cut_front(half: Vector2) -> Array[Array]:
	var out: Array[Array] = []
	# The leaves, seen past the board at the right and the foot.
	var block: Array = []
	for leaf: int in 3:
		block.append_array(_piece(_skin(Rect2(6.0, EDGE - 2.0 + leaf * 2.0, half.x - 4.0 + leaf * 2.0, half.y - EDGE * 2.0 + 6.0), 1.2), Palette.PAGE_SHADE.lerp(Palette.PAGE, leaf * 0.3), 1.0, DROP * 0.4))
	out.append([1.0, block])
	var board := _piece(_by_hand(_box(Rect2(0.0, 0.0, half.x, half.y)), 1.2, true), Palette.COVER, 3.0, DROP * 1.6)
	# The spine, darker, where the leather was folded round.
	board.append([_box(Rect2(0.0, 0.0, SPINE, half.y)), Palette.faded(Palette.INK, 0.4)])
	out.append([0.8, board])
	var frame := _frame()
	var leather: Array = []
	leather.append_array(_piece(_by_hand(_box(frame.grow(14.0)), 1.4, true), Palette.COVER.lightened(0.09), 1.5, DROP * 0.9))
	leather.append_array(_piece(_by_hand(_box(frame.grow(-12.0)), 1.2, true), Palette.COVER.darkened(0.3), 1.5, DROP * 0.5))
	out.append([0.6, leather])
	var fittings: Array = []
	for band: int in 3:
		var across := half.y * (0.2 + band * 0.3)
		fittings.append_array(_piece(_by_hand(_box(Rect2(-5.0, across - 11.0, SPINE + 12.0, 22.0)), 0.8, true), Palette.BRASS.darkened(0.3), 1.5, DROP * 0.6))
		fittings.append_array(_piece(_disc(Vector2(SPINE + 1.0, across), 3.5, 8), Palette.BRASS.lightened(0.2), 0.0, DROP * 0.2))
	# A frame of brass on the dark panel, as four strips, and a small plate in the middle of each.
	var strip := 6.0
	for bar: Rect2 in [Rect2(frame.position, Vector2(frame.size.x, strip)), Rect2(frame.position.x, frame.end.y - strip, frame.size.x, strip),
			Rect2(frame.position, Vector2(strip, frame.size.y)), Rect2(frame.end.x - strip, frame.position.y, strip, frame.size.y)]:
		fittings.append_array(_piece(_by_hand(_box(bar), 0.6, true), Palette.BRASS.darkened(0.12), 1.0, DROP * 0.5))
		var mid := bar.get_center()
		fittings.append_array(_piece(PackedVector2Array([mid + Vector2(0, -13), mid + Vector2(13, 0), mid + Vector2(0, 13), mid + Vector2(-13, 0)]), Palette.BRASS.lightened(0.1), 1.2, DROP * 0.5))
	out.append([0.45, fittings])
	# The corners: a plate over the frame's corner, a smaller one on it, and a rivet.
	var plates: Array = []
	for corner: int in 4:
		var right := 1.0 if corner % 2 == 0 else -1.0
		var down := 1.0 if corner < 2 else -1.0
		var at := Vector2(frame.position.x - 16.0 if right > 0.0 else frame.end.x + 16.0, frame.position.y - 16.0 if down > 0.0 else frame.end.y + 16.0)
		var large: PackedVector2Array = [at, at + Vector2(70.0 * right, 0), at + Vector2(54.0 * right, 22.0 * down), at + Vector2(22.0 * right, 54.0 * down), at + Vector2(0, 70.0 * down)]
		var small: PackedVector2Array = [at + Vector2(7.0 * right, 7.0 * down), at + Vector2(44.0 * right, 7.0 * down), at + Vector2(7.0 * right, 44.0 * down)]
		plates.append_array(_piece(_by_hand(large, 0.8, true), Palette.BRASS.darkened(0.35), 1.5, DROP * 0.8))
		plates.append_array(_piece(small, Palette.BRASS, 1.2, DROP * 0.5))
		plates.append_array(_piece(_disc(at + Vector2(17.0 * right, 17.0 * down), 4.5, 8), Palette.BRASS.lightened(0.3), 0.0, DROP * 0.3))
	out.append([0.3, plates])
	var middle := frame.get_center()
	var reach := _reach()
	var seat: Array = []
	seat.append_array(_piece(_disc(middle, reach * 1.22, 28), Palette.BRASS.darkened(0.5), 2.0, DROP * 0.9))
	seat.append_array(_piece(_disc(middle, reach * 1.04, 28), Palette.COVER.darkened(0.15), 1.2, DROP * 0.4))
	out.append([0.2, seat])
	# The knot: three triangles laid over each other, each of three bars so the one under shows through it.
	var knot: Array = []
	for turn: int in 3:
		var outer: PackedVector2Array = []
		var inner: PackedVector2Array = []
		for point: int in 3:
			var way := Vector2.from_angle(-PI / 2.0 + TAU * point / 3.0 + turn * TAU / 9.0)
			outer.append(middle + way * reach)
			inner.append(middle + way * (reach - 18.0))
		for bar: int in 3:
			var shape: PackedVector2Array = [outer[bar], outer[(bar + 1) % 3], inner[(bar + 1) % 3], inner[bar]]
			knot.append_array(_piece(shape, Palette.BRASS.darkened(0.12).lightened(0.12 * turn), 1.2, DROP * 0.6))
	out.append([0.1, knot])
	var hub: Array = []
	hub.append_array(_piece(_disc(middle, reach * 0.42, 18), Palette.BRASS.lightened(0.12), 1.5, DROP * 0.7))
	hub.append_array(_piece(_disc(middle, reach * 0.3, 14), Palette.INK, 0.0, Vector2.ZERO))
	out.append([0.0, hub])
	return out


## The brass frame on the front of the shut book, from its spine, and how far the knot reaches from its middle.
const SPINE := 26.0
func _frame() -> Rect2:
	var inset := 42.0
	return Rect2(SPINE + inset - 6.0, inset, _size.x - SPINE - inset * 2.0 + 12.0, _size.y - inset * 2.0)


func _reach() -> float:
	var frame := _frame()
	return minf(frame.size.x, frame.size.y) * 0.27


## Where the stone sits on the front of the shut book, from its spine, and how large it is.
func stone() -> Vector3:
	var middle := _frame().get_center()
	return Vector3(middle.x, middle.y, _reach() * 0.22)


## A round piece, cut nearly true.
func _disc(at: Vector2, reach: float, corners: int) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in corners:
		out.append(at + Vector2.from_angle(TAU * i / corners) * reach * _dice.randf_range(0.97, 1.03))
	return out


## Draws one half of the open book from the fold at `fold`. `way` is how wide it is drawn and to which side: 1 the
## right half, -1 the left, between them a half that is swinging over. `lean` is where the pointer pulls the pieces,
## -0.5 to 0.5 each way.
func draw_half(on: CanvasItem, fold: Vector2, way: float, lean := Vector2.ZERO) -> void:
	_draw(on, _halves[0 if way < 0.0 else 1], fold, way, lean)


## Only the leaf that lies open on a half, with its stains and worn edge: what a turning leaf is printed from.
func draw_leaf(on: CanvasItem, fold: Vector2, way: float) -> void:
	_draw(on, [_halves[0 if way < 0.0 else 1][-1]], fold, way, Vector2.ZERO)


## The front of the shut book, from its spine at `spine`, as wide as `way` of itself.
func draw_front(on: CanvasItem, spine: Vector2, way := 1.0, lean := Vector2.ZERO) -> void:
	_draw(on, _front, spine, way, lean)


func _draw(on: CanvasItem, layers: Array, from: Vector2, way: float, lean: Vector2) -> void:
	if absf(way) < 0.02:
		return
	for layer: Array in layers:
		# The deeper a piece lies, the further it slides away from the pointer.
		on.draw_set_transform(from - lean * SLIDE * float(layer[0]), 0.0, Vector2(way, 1.0))
		for piece: Array in layer[1]:
			on.draw_colored_polygon(piece[0], piece[1])
	on.draw_set_transform(Vector2.ZERO)


## A piece of cut paper: the shadow it throws, its pale edge and its own colour, as [[shape, colour], ...].
func _piece(shape: PackedVector2Array, color: Color, edge: float, thrown: Vector2) -> Array:
	var out: Array = []
	if thrown != Vector2.ZERO:
		out.append([Transform2D(0.0, thrown) * shape, Palette.faded(Palette.INK, 0.5)])
	if edge > 0.0:
		for pale: PackedVector2Array in Geometry2D.offset_polygon(shape, edge, Geometry2D.JOIN_ROUND):
			out.append([pale, Paper.EDGE.lerp(color, 0.45)])
	out.append([shape, color])
	return out


## Cut by hand: long edges get corners of their own, and every corner misses its mark a little. The edge at the
## fold (x of 0) stays straight where `all` is false.
func _by_hand(shape: PackedVector2Array, miss: float, all: bool) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in shape.size():
		var from := shape[i]
		var to := shape[(i + 1) % shape.size()]
		var parts := maxi(1, int(from.distance_to(to) / 64.0))
		for part: int in parts:
			var at := from.lerp(to, float(part) / parts)
			var keeps := not all and is_zero_approx(at.x)
			out.append(at if keeps else at + Vector2(_dice.randf_range(-miss, miss), _dice.randf_range(-miss, miss)))
	return out


## A leaf of skin: no edge of it is straight but the one sewn into the fold, and its outer corners are worn round.
func _skin(leaf: Rect2, miss: float) -> PackedVector2Array:
	var worn := 12.0
	var out: PackedVector2Array = [leaf.position]
	for corner: Array in [[Vector2(leaf.end.x, leaf.position.y), Vector2(-1, 0), Vector2(0, 1)], [leaf.end, Vector2(0, -1), Vector2(-1, 0)]]:
		var at: Vector2 = corner[0]
		for step: int in 4:
			var turn := step / 3.0 * PI / 2.0
			out.append(at + (corner[1] as Vector2) * worn * (1.0 - sin(turn)) + (corner[2] as Vector2) * worn * (1.0 - cos(turn)))
	out.append(Vector2(leaf.position.x, leaf.end.y))
	var wavy: PackedVector2Array = []
	for i: int in out.size():
		var from := out[i]
		var to := out[(i + 1) % out.size()]
		var parts := maxi(1, int(from.distance_to(to) / 38.0))
		for part: int in parts:
			var at := from.lerp(to, float(part) / parts)
			wavy.append(at if is_equal_approx(at.x, leaf.position.x) or from.distance_to(to) < 20.0 else at + Vector2(_dice.randf_range(-miss, miss), _dice.randf_range(-miss, miss)))
	return wavy


func _blot(at: Vector2, reach: float, corners := 14) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in corners:
		out.append(at + Vector2.from_angle(TAU * i / corners) * reach * _dice.randf_range(0.7, 1.1))
	return out


func _box(box: Rect2) -> PackedVector2Array:
	return [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
