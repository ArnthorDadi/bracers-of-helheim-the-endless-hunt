class_name LinkView
extends Control
## One link between two sockets. Color runs along it from a support to the skill it helps.
## A link that helps nothing is broken iron, or dim iron while a socket beside it is empty.

const LANE := 8.0
const SPEED := 30.0
const IRON := Color(0.5, 0.56, 0.64)
const EDGE := Color(0.02, 0.03, 0.05)

var link: Vector2i
var bracer: Bracer:
	set(value):
		bracer = value
		_lanes.clear()
		if value != null:
			for flow: Array in value.flows():
				var lane := [value.sockets[flow[1]].color, flow[2] > flow[1]]
				if flow[0] == link and not _lanes.has(lane):
					_lanes.append(lane)
		queue_redraw()

## Each is [color, whether it runs down].
var _lanes: Array[Array] = []
var _time := 0.0


static func create(p_link: Vector2i, p_place: Rect2) -> LinkView:
	var view := LinkView.new()
	view.link = p_link
	view.position = p_place.position
	view.size = p_place.size
	return view


func is_live() -> bool:
	return not _lanes.is_empty()


func _process(delta: float) -> void:
	if is_live() and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	if bracer == null:
		return
	var middle := size.x / 2.0
	if not is_live():
		var broken := bracer.sockets[link.x] != null and bracer.sockets[link.y] != null
		draw_rect(Rect2(middle - 9, 0, 18, size.y), EDGE)
		draw_rect(Rect2(middle - 5, 0, 10, size.y), IRON if broken else IRON.darkened(0.5))
		if broken:
			draw_colored_polygon([Vector2(middle - 9, size.y * 0.56), Vector2(middle + 9, size.y * 0.24),
				Vector2(middle + 9, size.y * 0.5), Vector2(middle - 9, size.y * 0.82)], EDGE)
		return
	var width := _lanes.size() * (LANE + 3.0) + 3.0
	draw_rect(Rect2(middle - width / 2.0 - 2.0, 0, width + 4.0, size.y), EDGE)
	for i: int in _lanes.size():
		var x := middle - width / 2.0 + 3.0 + i * (LANE + 3.0)
		var color: Color = _lanes[i][0]
		draw_rect(Rect2(x, 0, LANE, size.y), color.darkened(0.35))
		# Arrowheads that travel towards the skill.
		for k: int in 2:
			var along := fposmod(_time * SPEED + k * size.y / 2.0, size.y)
			var tip := along if _lanes[i][1] else size.y - along
			var tail := clampf(tip + (-LANE if _lanes[i][1] else LANE), 0.0, size.y)
			if absf(tail - tip) > 1.0:
				draw_colored_polygon([Vector2(x + LANE / 2.0, tip), Vector2(x, tail), Vector2(x + LANE, tail)], color.lightened(0.55))
