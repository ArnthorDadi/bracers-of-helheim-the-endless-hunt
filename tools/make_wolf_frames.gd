extends SceneTree
## Draws assets/sprites/wolf_frames.png and garm_frames.png: a barrow wolf and the hound Garm, from the side, looking right. One row, in
## the order of Wolf.Frame: standing, the four steps of a gallop, crouching and leaping.
## Run: godot --headless --script tools/make_wolf_frames.gd

const SHEET := "res://assets/sprites/wolf_frames.png"
const GARM_SHEET := "res://assets/sprites/garm_frames.png"
## Garm is black, with eyes and a spine like embers.
const GARM := {"fur": Color("2b2733"), "belly": Color("121016"), "leg": Color("231f2a"), "eye": Color("ff6a3c")}
const SIZE := Vector2i(56, 36)
## Room around the poses below, for the ears, the tail and the outline.
const MARGIN := Vector2(4, 5)
const WOLF := {"fur": Color("6a5f66"), "belly": Color("3c353d"), "leg": Color("544a52"), "eye": Color("6dffcf")}
const OUTLINE := Color("17141b")
const BONE := Color("dcd6c0")
var _colors := WOLF
## How far the body is lowered, how far the head is lowered on top of that, the slope of the
## back, and the feet: two behind, two in front. The first of each two is on the far side.
const POSES: Array[Array] = [
	[0.0, 0.0, 0.0, [Vector2(16, 28), Vector2(12, 28), Vector2(32, 28), Vector2(29, 28)]],
	[-1.0, 1.0, 0.06, [Vector2(23, 27), Vector2(20, 28), Vector2(27, 26), Vector2(24, 25)]],
	[-1.0, 0.0, -0.1, [Vector2(13, 28), Vector2(9, 28), Vector2(36, 23), Vector2(33, 24)]],
	[-3.0, 0.0, 0.0, [Vector2(6, 23), Vector2(4, 21), Vector2(41, 22), Vector2(38, 24)]],
	[0.0, 1.0, 0.1, [Vector2(11, 24), Vector2(8, 23), Vector2(34, 28), Vector2(31, 28)]],
	[5.0, 2.0, 0.1, [Vector2(14, 28), Vector2(10, 28), Vector2(36, 28), Vector2(33, 28)]],
	[-3.0, -1.0, -0.12, [Vector2(5, 25), Vector2(3, 23), Vector2(41, 19), Vector2(39, 22)]],
]


func _init() -> void:
	for path: String in [SHEET, GARM_SHEET]:
		_colors = GARM if path == GARM_SHEET else WOLF
		var sheet := Image.create_empty(SIZE.x * POSES.size(), SIZE.y, false, Image.FORMAT_RGBA8)
		for i: int in POSES.size():
			var frame := _wolf(POSES[i], i == POSES.size() - 1)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * i, 0))
		sheet.save_png(path)
	quit()


func _wolf(pose: Array, bites: bool) -> Image:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var down: float = pose[0]
	var tilt: float = pose[2]
	var middle := Vector2(22, 15 + down) + MARGIN
	var at := func(x: float, y: float) -> Vector2: return middle + Vector2(x, y).rotated(tilt)
	var hip: Vector2 = at.call(-8, 0)
	var chest: Vector2 = at.call(7, 0)
	var head: Vector2 = at.call(15, -5) + Vector2(0, pose[1])
	var feet: Array = (pose[3] as Array).map(func(foot: Vector2) -> Vector2: return foot + MARGIN)

	_leg(image, hip + Vector2(1, 1), feet[0], _colors["leg"].darkened(0.35), -1.0)
	_leg(image, chest + Vector2(1, 1), feet[2], _colors["leg"].darkened(0.35), 1.0)
	_part(image, hip + Vector2(-3, -2), hip + Vector2(-11, 1.0 if bites else -4.0), 2.0, 0.9, _colors["fur"].darkened(0.15))
	_part(image, hip, chest, 4.2, 5.4, _colors["fur"])
	_part(image, chest + Vector2(1, -2), head, 4.4, 3.0, _colors["fur"])
	_leg(image, hip, feet[1], _colors["leg"], -1.0)
	_leg(image, chest, feet[3], _colors["leg"], 1.0)
	_part(image, head, head + Vector2(1, 0), 3.2, 3.0, _colors["fur"].lightened(0.08))
	_part(image, head + Vector2(3, 0.5), head + Vector2(7, 1), 1.7, 1.1, _colors["fur"].darkened(0.1))
	if bites:
		_part(image, head + Vector2(2, 3), head + Vector2(6, 4.5), 1.1, 0.8, _colors["fur"].darkened(0.3))
		for x: int in [4, 6]:
			_dot(image, head + Vector2(x, 2.4), BONE)
	for ear: Vector2 in [Vector2(-2, -4), Vector2(1, -4)]:
		for spot: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2(-1, 0), Vector2(-1, -2)]:
			_dot(image, head + ear + spot, _colors["fur"].darkened(0.2))
	# He has been dead for a while: ribs show through his side.
	for i: int in 3:
		for y: int in 4:
			_dot(image, at.call(-1.0 + i * 3, -1.0 + y), BONE.darkened(0.12 * y))
	_dot(image, head + Vector2(1.5, -0.6), _colors["eye"])
	_dot(image, head + Vector2(2.5, -0.6), _colors["eye"])
	_dot(image, head + Vector2(8, 0.5), OUTLINE)
	if _colors == GARM:
		for i: int in 7:
			_dot(image, at.call(-9.0 + i * 3, -5.0 - (i % 2)), _colors["eye"].lightened(0.2 * (i % 2)))
	return _outlined(image)


## A rounded shape from one point to another, lit from above.
func _part(image: Image, from: Vector2, to: Vector2, from_radius: float, to_radius: float, color: Color) -> void:
	var way := to - from
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var spot := Vector2(x, y)
			var along := clampf((spot - from).dot(way) / way.length_squared(), 0.0, 1.0)
			var radius := lerpf(from_radius, to_radius, along)
			var off := spot - (from + way * along)
			if off.length() > radius:
				continue
			var height := off.y / radius
			var shade := color.lightened(0.22) if height < -0.55 else color if height < 0.35 else color.lerp(_colors["belly"], 0.7)
			# Rough fur.
			if (x * 5 + y * 3) % 7 == 0:
				shade = shade.darkened(0.14)
			image.set_pixel(x, y, shade)


## `bend` pushes the knee forward above 0 and back below.
func _leg(image: Image, from: Vector2, foot: Vector2, color: Color, bend: float) -> void:
	var knee := (from + foot) / 2.0 + Vector2(bend * 1.8, 0)
	for part: Array in [[from, knee, 2.0], [knee, foot, 1.0]]:
		for i: int in 13:
			var spot: Vector2 = part[0].lerp(part[1], i / 12.0)
			_dot(image, spot, color)
			_dot(image, spot + Vector2.RIGHT, color.darkened(0.12))
			if part[2] > 1.0:
				_dot(image, spot + Vector2.LEFT, color.lightened(0.08))
	_dot(image, foot + Vector2(2, 0), color)


func _dot(image: Image, at: Vector2, color: Color) -> void:
	var spot := Vector2i(at.round())
	if Rect2i(Vector2i.ZERO, SIZE).has_point(spot):
		image.set_pixelv(spot, color)


func _outlined(image: Image) -> Image:
	var result := image.duplicate() as Image
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			if image.get_pixel(x, y).a > 0.0:
				continue
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := Vector2i(x, y) + side
				if Rect2i(Vector2i.ZERO, SIZE).has_point(next) and image.get_pixelv(next).a > 0.0:
					result.set_pixel(x, y, OUTLINE)
	return result
