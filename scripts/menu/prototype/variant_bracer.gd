extends ProtoStage
## PROTOTYPE variant A. No list: the menu is the bracer on his arm, and every choice is a rune set in it.

const RUNES := [[&"leap", Color(1.0, 0.72, 0.35)], [&"nifl", Color(0.6, 0.9, 1.0)], [&"fang", Color(1.0, 0.42, 0.36)], [&"thread", Color(0.76, 0.62, 1.0)], [&"coal", Color(0.72, 0.78, 0.84)]]
const GAP := 46.0
const STEEL := Color(0.2, 0.25, 0.31)

## 0 to 1 for each rune: how brightly it burns.
var _lit: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _color := Color.WHITE


func tick(delta: float) -> void:
	for i: int in _lit.size():
		_lit[i] = lerpf(_lit[i], 1.0 if i == picked else 0.0, 1.0 - exp(-10.0 * delta))
	_color = _color.lerp(RUNES[picked][1], 1.0 - exp(-8.0 * delta))


func _socket(i: int) -> Vector2:
	var s := small()
	return Vector2(s.x / 2.0 - 132.0 + i * GAP, s.y / 2.0 + 14.0) + _jolt()


## The arm drops and comes back when a rune is struck.
func _jolt() -> Vector2:
	return Vector2(0, 5.0 * exp(-chosen_for * 9.0) * cos(chosen_for * 30.0)) if chosen_for >= 0.0 else Vector2(0, sin(age * 1.3) * 1.5)


func hover(at: Vector2) -> bool:
	for i: int in RUNES.size():
		if at.distance_to(_socket(i)) < 19.0:
			pick(i)
			return true
	return false


func paint(c: CanvasItem, s: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.025, 0.022, 0.035))
	var mid := Vector2(s.x / 2.0, s.y / 2.0 + 14.0) + _jolt()
	var wrist := mid.x + 112.0
	var fist := Vector2(wrist + 40.0, mid.y - 2.0)
	# The light of the chosen rune gathers in the fist.
	for ring: int in 7:
		c.draw_circle(fist, 120.0 - ring * 15.0, Color(_color, 0.035 + ring * 0.006))
	for k: int in 18:
		var t := fposmod(age * (0.25 + 0.03 * (k % 5)) + k * 0.37, 1.0)
		var at := fist + Vector2(sin(k * 12.9) * 26.0 + sin(age + k) * 4.0, 10.0 - t * 95.0)
		c.draw_rect(Rect2(at, Vector2(2, 2)), Color(_color.lerp(Color.WHITE, 0.4), (1.0 - t) * 0.9))

	var skin := Color(0.045, 0.055, 0.085)
	var rim := Color(0.14, 0.2, 0.28).lerp(_color, 0.35)
	c.draw_colored_polygon([Vector2(-10, mid.y - 34), Vector2(wrist, mid.y - 22), Vector2(wrist, mid.y + 22), Vector2(-10, mid.y + 40)], skin)
	c.draw_line(Vector2(-10, mid.y - 34), Vector2(wrist, mid.y - 22), rim, 2.0)
	# A closed fist: the back of the hand, four knuckles and the thumb across them.
	c.draw_colored_polygon([Vector2(wrist, mid.y - 22), fist + Vector2(-8, -30), fist + Vector2(26, -28), fist + Vector2(36, -8), fist + Vector2(34, 22), fist + Vector2(4, 30), Vector2(wrist, mid.y + 22)], skin)
	c.draw_polyline([Vector2(wrist, mid.y - 22), fist + Vector2(-8, -30), fist + Vector2(26, -28), fist + Vector2(36, -8)], rim, 2.0)
	for finger: int in 4:
		var y := fist.y - 22.0 + finger * 12.0
		c.draw_line(Vector2(fist.x + 12, y), Vector2(fist.x + 35, y + 2), Color(_color, 0.25 + 0.2 * sin(age * 2.0 + finger)), 1.0)
		c.draw_rect(Rect2(fist.x + 30, y + 2, 5, 7), rim.lerp(_color, 0.3))
	c.draw_colored_polygon([fist + Vector2(-2, 6), fist + Vector2(20, 2), fist + Vector2(24, 12), fist + Vector2(2, 18)], skin.lightened(0.06))
	c.draw_polyline([fist + Vector2(-2, 6), fist + Vector2(20, 2), fist + Vector2(24, 12)], rim, 1.0)

	# The band of the bracer, with a collar at each end.
	var left := mid.x - 164.0
	var band := Rect2(left, mid.y - 36, wrist - 6.0 - left, 72)
	c.draw_rect(band, STEEL)
	c.draw_rect(Rect2(band.position, Vector2(band.size.x, 5)), STEEL.lightened(0.28))
	c.draw_rect(Rect2(band.position + Vector2(0, 5), Vector2(band.size.x, 2)), STEEL.lightened(0.1))
	c.draw_rect(Rect2(band.position + Vector2(0, band.size.y - 9), Vector2(band.size.x, 9)), STEEL.darkened(0.4))
	for k: int in 46:
		var speck := Vector2(band.position.x + fposmod(k * 53.7, band.size.x), band.position.y + 9.0 + fposmod(k * 29.3, band.size.y - 20.0))
		c.draw_rect(Rect2(speck, Vector2(2 + k % 3, 1)), STEEL.darkened(0.18) if k % 2 == 0 else STEEL.lightened(0.07))
	for end: float in [band.position.x - 4.0, band.end.x - 8.0]:
		c.draw_rect(Rect2(end, band.position.y - 4, 12, band.size.y + 8), STEEL.lightened(0.16))
		c.draw_rect(Rect2(end, band.position.y - 4, 12, 3), STEEL.lightened(0.45))
		c.draw_rect(Rect2(end, band.end.y - 1, 12, 5), STEEL.darkened(0.45))
		for rivet: int in 4:
			c.draw_rect(Rect2(end + 4, band.position.y + 6 + rivet * 19, 4, 4), STEEL.darkened(0.5))
			c.draw_rect(Rect2(end + 4, band.position.y + 6 + rivet * 19, 2, 2), STEEL.lightened(0.6))

	# A cut channel from every rune to the wrist. Light runs down the chosen one.
	var rail := mid.y + 25.0
	c.draw_line(Vector2(_socket(0).x, rail) , Vector2(band.end.x - 8, rail), STEEL.darkened(0.6), 3.0)
	for i: int in RUNES.size():
		c.draw_line(_socket(i) + Vector2(0, 14), Vector2(_socket(i).x, rail + 1), STEEL.darkened(0.6), 3.0)
	for i: int in RUNES.size():
		if _lit[i] < 0.03:
			continue
		var color: Color = RUNES[i][1]
		var path: PackedVector2Array = [_socket(i) + Vector2(0, 14), Vector2(_socket(i).x, rail), Vector2(band.end.x - 8, rail)]
		c.draw_polyline(path, Color(color, _lit[i] * 0.85), 1.0)
		var length := path[0].distance_to(path[1]) + path[1].distance_to(path[2])
		for bead: int in 5:
			var along := fposmod(age * 110.0 + bead * length / 5.0, length)
			var at := path[0].move_toward(path[1], along) if along < path[0].distance_to(path[1]) else path[1].move_toward(path[2], along - path[0].distance_to(path[1]))
			c.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), Color(color.lerp(Color.WHITE, 0.6), _lit[i]))

	for i: int in RUNES.size():
		var at := _socket(i)
		var color: Color = RUNES[i][1]
		var lit := _lit[i]
		for ring: int in 4:
			c.draw_circle(at, 30.0 - ring * 4.0, Color(color, lit * 0.07))
		c.draw_circle(at, 17.0, STEEL.darkened(0.65))
		c.draw_arc(at, 17.0, PI, TAU, 16, STEEL.lightened(0.05), 1.0)
		c.draw_arc(at, 17.0, 0.0, PI, 16, STEEL.lightened(0.4), 1.0)
		# The chosen stone stands a little out of its seat.
		var stone := at + Vector2(0, -3.0 * lit)
		var cut: PackedVector2Array = []
		for corner: int in 8:
			cut.append(stone + Vector2.from_angle(corner * TAU / 8.0 + TAU / 16.0) * 13.0)
		c.draw_colored_polygon(cut, color.darkened(0.78).lerp(color.darkened(0.45), lit))
		c.draw_polyline([cut[4], cut[5], cut[6], cut[7]], color.darkened(0.3).lerp(Color.WHITE, lit * 0.5), 1.0)
		c.draw_texture(RuneArt.picture(RUNES[i][0], color.darkened(0.25).lerp(color.lightened(0.35), lit)), stone - Vector2(6, 6), Color(1, 1, 1, 0.55 + 0.45 * lit))
	if chosen_for >= 0.0:
		var at := _socket(picked)
		c.draw_arc(at, 12.0 + chosen_for * 260.0, 0.0, TAU, 40, Color(_color, maxf(0.0, 1.0 - chosen_for * 1.6)), 3.0)
		c.draw_circle(at, 16.0, Color(1, 1, 1, maxf(0.0, 1.0 - chosen_for * 5.0)))
		c.draw_rect(Rect2(Vector2.ZERO, s), Color(_color, maxf(0.0, 0.3 - chosen_for) * Settings.screen_effects))


func overlay(c: CanvasItem) -> void:
	var s := small() * SHRINK
	carved(c, "BRACERS OF HELHEIM", Vector2(s.x / 2.0, 62), 46.0, RuneTitle.ICE)
	carved(c, "THE ENDLESS HUNT", Vector2(s.x / 2.0, 112), 16.0, RuneTitle.AMBER)
	for i: int in RUNES.size():
		var at := _socket(i) * SHRINK
		var color: Color = RUNES[i][1]
		var name: String = (options[i]["name"] as String).to_upper()
		# Every name sits over its rune. The chosen one grows.
		carved(c, name, at + Vector2(0, -72.0 - 10.0 * _lit[i]), 13.0 + 9.0 * _lit[i], color.darkened(0.45).lerp(color, _lit[i]))
	var option: Dictionary = options[picked]
	var foot := Vector2(s.x / 2.0, s.y / 2.0 + 14.0 * SHRINK + 168.0)
	words(c, option["note"], foot, 19, Color(_color.lerp(Color.WHITE, 0.5), 0.95))
	if option.has("more"):
		words(c, option["more"], foot + Vector2(0, 26), 15, Color(MenuList.NOTE, 0.9))
