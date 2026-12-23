extends ProtoStage
## PROTOTYPE variant B. No menu at all: the first screen is already the game. He stands in a camp,
## and every choice is a thing to walk up to.

const SPEED := 74.0
const REACH := 46.0
const VIKING: PackedScene = preload("res://scenes/viking_body.tscn")
## Where each thing stands, as a share of the screen, and its colour.
const THINGS := [[Vector2(0.8, 0.44), Color(0.45, 0.85, 1.0)], [Vector2(0.52, 0.24), Color(1.0, 0.72, 0.35)], [Vector2(0.15, 0.56), Color(1.0, 0.42, 0.36)], [Vector2(0.33, 0.84), Color(0.76, 0.62, 1.0)], [Vector2(0.9, 0.82), Color(0.72, 0.78, 0.84)]]
const FIRE := Vector2(0.48, 0.58)
const SNOW := Color(0.075, 0.105, 0.155)

var _holder := Node2D.new()
var _viking: VikingBody
var _front := Node2D.new()
var _facing := Vector2.DOWN
var _near: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _prints: Array[Vector2] = []


func built() -> void:
	picked = -1
	viewport.add_child(_holder)
	_viking = VIKING.instantiate()
	_holder.add_child(_viking)
	_front.draw.connect(_paint_front)
	viewport.add_child(_front)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") and picked >= 0:
		_viking.swing(Rune.Shape.SLAM, _at(picked) - _holder.position)
		choose()


func _at(i: int) -> Vector2:
	return (THINGS[i][0] as Vector2) * small()


func tick(delta: float) -> void:
	var s := small()
	if _holder.position == Vector2.ZERO:
		_holder.position = FIRE * s + Vector2(26, 8)
	var move := (Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") + Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")).limit_length(1.0)
	if move != Vector2.ZERO:
		_facing = move
		var to := (_holder.position + move * SPEED * delta).clamp(Vector2(10, 34), s - Vector2(10, 22))
		# Round the fire, not through it.
		if to.distance_to(FIRE * s) > 13.0:
			_holder.position = to
		if _prints.is_empty() or _prints.back().distance_to(_holder.position) > 7.0:
			_prints.append(_holder.position)
			if _prints.size() > 90:
				_prints.pop_front()
	_viking.animate(delta, move, _facing)
	var best := -1
	for i: int in THINGS.size():
		if _holder.position.distance_to(_at(i) + Vector2(0, 12)) < REACH and (best < 0 or _holder.position.distance_to(_at(i)) < _holder.position.distance_to(_at(best))):
			best = i
	if best != picked:
		picked = best
		if best >= 0:
			Sound.play(&"ui_move")
	for i: int in _near.size():
		_near[i] = lerpf(_near[i], 1.0 if i == picked else 0.0, 1.0 - exp(-9.0 * delta))
	_front.queue_redraw()


func paint(c: CanvasItem, s: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, s), SNOW)
	for k: int in 70:
		var at := Vector2(fposmod(k * 97.3, s.x), fposmod(k * 57.1, s.y))
		c.draw_rect(Rect2(at, Vector2(6 + k % 9, 2 + k % 2)), SNOW.lightened(0.05) if k % 3 else SNOW.darkened(0.25))
	# The name of the game, scraped into the snow.
	RuneTitle.carve(c, "BRACERS", Vector2(12, 12), 22.0, 3.0, Color(0.42, 0.58, 0.7))
	RuneTitle.carve(c, "OF HELHEIM", Vector2(13, 42), 12.0, 2.0, Color(0.42, 0.58, 0.7))
	RuneTitle.carve(c, "THE ENDLESS HUNT", Vector2(13, 61), 5.0, 1.0, RuneTitle.AMBER)
	var fire := FIRE * s
	var flicker := 1.0 + 0.06 * sin(age * 11.0) + 0.04 * sin(age * 17.3)
	for ring: int in 16:
		c.draw_circle(fire, (118.0 - ring * 7.0) * flicker, Color(1.0, 0.55, 0.2, 0.016))
	for i: int in THINGS.size():
		for ring: int in 6:
			c.draw_circle(_at(i) + Vector2(0, 6), 44.0 - ring * 6.0, Color(THINGS[i][1] as Color, 0.012 + 0.03 * _near[i]))
	for i: int in _prints.size():
		c.draw_rect(Rect2(_prints[i] + Vector2(-3 if i % 2 else 1, -1), Vector2(2, 2)), Color(SNOW.darkened(0.5), float(i) / _prints.size()))
	# The way out, trodden to the edge.
	for k: int in 9:
		c.draw_rect(Rect2(_at(4) + Vector2(8 + k * 6, 10 + sin(k * 1.3) * 3.0), Vector2(4, 2)), SNOW.darkened(0.4))
	# Fire: stones, logs and three tongues.
	for stone: int in 8:
		c.draw_rect(Rect2(fire + Vector2.from_angle(stone * TAU / 8.0) * Vector2(11, 6) - Vector2(2, 1), Vector2(4, 3)), Color(0.2, 0.22, 0.27))
	c.draw_line(fire + Vector2(-7, 2), fire + Vector2(7, -1), Color(0.2, 0.12, 0.08), 3.0)
	c.draw_line(fire + Vector2(-6, -2), fire + Vector2(6, 3), Color(0.26, 0.15, 0.09), 3.0)
	for tongue: int in 3:
		var tall := 9.0 + 5.0 * sin(age * (9.0 + tongue * 2.3) + tongue)
		var foot := fire + Vector2(-4 + tongue * 4, 0)
		c.draw_colored_polygon([foot + Vector2(-3, 0), foot + Vector2(3, 0), foot + Vector2(sin(age * 6.0 + tongue) * 2.0, -tall)], Color(1.0, 0.5 + tongue * 0.15, 0.15))
	c.draw_rect(Rect2(fire + Vector2(-2, -4), Vector2(4, 4)), Color(1.0, 0.95, 0.6))
	for k: int in 8:
		var t := fposmod(age * 0.5 + k * 0.29, 1.0)
		c.draw_rect(Rect2(fire + Vector2(sin(k * 9.1 + age) * 6.0, -8.0 - t * 40.0), Vector2(1, 1)), Color(1.0, 0.7, 0.3, 1.0 - t))
	for i: int in THINGS.size():
		if _at(i).y <= _holder.position.y:
			_thing(c, i)


func _paint_front() -> void:
	var s := small()
	for i: int in THINGS.size():
		if _at(i).y > _holder.position.y:
			_thing(_front, i)
	if chosen_for >= 0.0 and picked >= 0:
		_front.draw_arc(_at(picked), 8.0 + chosen_for * 200.0, 0.0, TAU, 40, Color(THINGS[picked][1] as Color, maxf(0.0, 1.0 - chosen_for * 1.8)), 3.0)
	for k: int in 60:
		var fall := Vector2(fposmod(k * 71.3 + age * (8.0 + k % 5 * 3.0) + sin(age + k) * 4.0, s.x), fposmod(k * 43.7 + age * (14.0 + k % 7 * 4.0), s.y))
		_front.draw_rect(Rect2(fall, Vector2(1 + k % 2, 1 + k % 2)), Color(0.8, 0.9, 1.0, 0.35 + 0.1 * (k % 4)))
	# Night closes in at the edges.
	for edge: int in 12:
		var w := 4.0 * (12 - edge)
		for rect: Rect2 in [Rect2(0, 0, s.x, w), Rect2(0, s.y - w, s.x, w), Rect2(0, 0, w, s.y), Rect2(s.x - w, 0, w, s.y)]:
			_front.draw_rect(rect, Color(0.0, 0.01, 0.03, 0.045))


func _thing(c: CanvasItem, i: int) -> void:
	var at := _at(i)
	var color: Color = THINGS[i][1]
	var near := _near[i]
	var rock := Color(0.2, 0.23, 0.29)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
	c.draw_circle(Vector2(0, 28), 16.0, Color(0, 0, 0, 0.3))
	c.draw_set_transform(Vector2.ZERO)
	match i:
		0:
			# The way down: the game's own portal, awake.
			for side: float in [-1.0, 1.0]:
				c.draw_colored_polygon([at + Vector2(side * 17, 12), at + Vector2(side * 21, -14), at + Vector2(side * 15, -22), at + Vector2(side * 11, 12)], rock)
				c.draw_line(at + Vector2(side * 15, -22), at + Vector2(side * 11, 12), rock.lightened(0.2), 1.0)
			c.draw_set_transform(at + Vector2(0, -6), 0.0, Vector2(0.62, 1.0))
			c.draw_circle(Vector2.ZERO, 17.0, Color(0.05, 0.12, 0.3))
			for arc: int in 4:
				var turn := age * (1.5 + arc * 0.6)
				c.draw_arc(Vector2.ZERO, 16.0 - arc * 4.0, turn, turn + 4.4, 20, Color(color, 1.0 - arc * 0.18), 2.0)
			c.draw_set_transform(Vector2.ZERO)
		1:
			# A gate nobody has walked through. It kindles when he comes near.
			c.draw_rect(Rect2(at + Vector2(-17, -20), Vector2(7, 32)), rock)
			c.draw_rect(Rect2(at + Vector2(10, -20), Vector2(7, 32)), rock)
			c.draw_rect(Rect2(at + Vector2(-20, -26), Vector2(40, 7)), rock.lightened(0.08))
			c.draw_rect(Rect2(at + Vector2(-20, -27), Vector2(40, 2)), Color(0.75, 0.85, 0.92))
			c.draw_rect(Rect2(at + Vector2(-10, -19), Vector2(20, 31)), Color(0.02, 0.03, 0.05).lerp(color.darkened(0.55), near))
			for k: int in 7:
				var t := fposmod(age * 0.9 + k * 0.31, 1.0)
				c.draw_rect(Rect2(at + Vector2(-8 + k * 2.6, 10.0 - t * 26.0), Vector2(2, 2)), Color(color, near * (1.0 - t)))
		2:
			# A straw man to hit.
			var sway := sin(age * 9.0) * 0.12 * near
			c.draw_set_transform(at + Vector2(0, 12), sway)
			c.draw_rect(Rect2(-1.5, -34, 3, 34), Color(0.3, 0.19, 0.11))
			c.draw_rect(Rect2(-13, -25, 26, 3), Color(0.3, 0.19, 0.11))
			c.draw_rect(Rect2(-6, -24, 12, 16), Color(0.62, 0.5, 0.25))
			c.draw_rect(Rect2(-6, -24, 3, 16), Color(0.75, 0.62, 0.32))
			c.draw_rect(Rect2(-4, -34, 8, 9), Color(0.62, 0.5, 0.25))
			c.draw_circle(Vector2(9, -17), 7.0, color.darkened(0.35))
			c.draw_circle(Vector2(9, -17), 2.0, Color(0.7, 0.75, 0.8))
			c.draw_set_transform(Vector2.ZERO)
		3:
			# A stone that listens: settings.
			c.draw_colored_polygon([at + Vector2(-10, 12), at + Vector2(-12, -8), at + Vector2(-4, -22), at + Vector2(7, -20), at + Vector2(12, -4), at + Vector2(10, 12)], rock)
			c.draw_polyline([at + Vector2(-12, -8), at + Vector2(-4, -22), at + Vector2(7, -20)], Color(0.75, 0.85, 0.92), 2.0)
			var mark := color.darkened(0.5).lerp(color.lightened(0.2), 0.3 + 0.7 * near)
			c.draw_polyline([at + Vector2(-4, 6), at + Vector2(-4, -12), at + Vector2(4, -6), at + Vector2(-4, -1), at + Vector2(5, 6)], mark, 2.0)
		4:
			# A signpost on the way out.
			c.draw_rect(Rect2(at + Vector2(-1.5, -22), Vector2(3, 34)), Color(0.3, 0.19, 0.11))
			c.draw_colored_polygon([at + Vector2(-9, -22), at + Vector2(10, -22), at + Vector2(16, -17), at + Vector2(10, -12), at + Vector2(-9, -12)], Color(0.4, 0.27, 0.16).lerp(color.darkened(0.3), near * 0.5))
			c.draw_rect(Rect2(at + Vector2(-9, -23), Vector2(19, 2)), Color(0.75, 0.85, 0.92))


func overlay(c: CanvasItem) -> void:
	for i: int in THINGS.size():
		var color: Color = THINGS[i][1]
		var at := _at(i) * SHRINK + Vector2(0, -112.0 - 14.0 * _near[i])
		carved(c, (options[i]["name"] as String).to_upper(), at, 13.0 + 13.0 * _near[i], color.darkened(0.4).lerp(color, _near[i]))
		if _near[i] > 0.5:
			words(c, options[i]["note"], at + Vector2(0, 38), 16, Color(1, 1, 1, _near[i]))
			words(c, "Enter", _at(i) * SHRINK + Vector2(0, 70), 15, Color(RuneTitle.AMBER, _near[i]))
