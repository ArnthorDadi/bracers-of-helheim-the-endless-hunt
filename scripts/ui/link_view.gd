class_name LinkView
extends Control
## One link between two sockets. Color runs along it from a support to the skill it helps.
## A link that helps nothing is broken iron, or dim iron while a socket beside it is empty.

const LANE := 7.0
const SPEED := 46.0
const IRON := Color(0.36, 0.41, 0.48)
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

## Each is [color, whether it runs to the right].
var _lanes: Array[Array] = []
var _time := 0.0


static func create(p_link: Vector2i, place: Rect2) -> LinkView:
	var view := LinkView.new()
	view.link = p_link
	view.position = place.position
	view.size = place.size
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
	var middle := size.y / 2.0
	if not is_live():
		var broken := bracer.sockets[link.x] != null and bracer.sockets[link.y] != null
		draw_rect(Rect2(0, middle - 7, size.x, 14), EDGE)
		draw_rect(Rect2(0, middle - 4, size.x, 8), IRON if broken else IRON.darkened(0.45))
		if broken:
			draw_colored_polygon([Vector2(size.x * 0.42, middle - 8), Vector2(size.x * 0.66, middle - 8),
				Vector2(size.x * 0.58, middle + 8), Vector2(size.x * 0.34, middle + 8)], EDGE)
		return
	var height := _lanes.size() * (LANE + 3.0) + 3.0
	draw_rect(Rect2(0, middle - height / 2.0 - 2.0, size.x, height + 4.0), EDGE)
	for i: int in _lanes.size():
		var y := middle - height / 2.0 + 3.0 + i * (LANE + 3.0)
		var color: Color = _lanes[i][0]
		draw_rect(Rect2(0, y, size.x, LANE), color.darkened(0.35))
		# Arrowheads that travel towards the skill.
		for k: int in 3:
			var along := fposmod(_time * SPEED + k * size.x / 3.0, size.x)
			var tip := along if _lanes[i][1] else size.x - along
			var back := -LANE if _lanes[i][1] else LANE
			var tail := clampf(tip + back, 0.0, size.x)
			if absf(tail - tip) > 1.0:
				draw_colored_polygon([Vector2(tip, y + LANE / 2.0), Vector2(tail, y), Vector2(tail, y + LANE)], color.lightened(0.55))
