extends SceneTree
## Draws two sheets from assets/sprites/viking.png:
## viking_back.png has the same frames in the same places, seen from behind.
## viking_attack.png has the chest and arms in an attack. One row for each kind, with three
## poses from the front and then three from behind.
## Run: godot --headless --script tools/make_viking_frames.gd

const FRAME := 32
const SOURCE := "res://assets/sprites/viking.png"
const BACK_SHEET := "res://assets/sprites/viking_back.png"
const ATTACK_SHEET := "res://assets/sprites/viking_attack.png"
const COLORS := {
	"A": Color("0d131a"), "B": Color("000000"), "D": Color("e59352"), "F": Color("a85a2c"),
	"E": Color("8fa3b8"), "G": Color("42546a"), "S": Color("4a2a18"),
	"H": Color("7ae9ff"), "I": Color("52cfff"), "J": Color("183f4e"), "C": Color("ffffff"),
}
## Over the head, which loses its eyes: a steel ridge from the brow to the neck.
const HEAD_AT := Vector2i(14, 5)
const HEAD: Array[String] = [
	"  EE  ",
	"  EG  ",
	" AEGB ",
	"ABEGBB",
	"ABGBBB",
	"ABGBBB",
	"ABBBBB",
	"ABBBBB",
]
## Over the chest, which is mirrored first, since the bracer is on his other side from here.
## A fur collar, and a strap over the shoulder.
const BACK_AT := Vector2i(12, 14)
const BACK: Array[String] = [
	" EE   EE ",
	"EEGEEEGEE",
	"GESFFFDGE",
	"  FSFFD  ",
	"  FFSFD  ",
	"  FFFSD  ",
	"  FFFFS  ",
	"  GGGGE  ",
]

## The glowing bracer, on an arm to the left.
const GLOW: Array[String] = [" HI", "HCI", " IJ"]
## Each pose: the bracer arm from the shoulder to where the bracer is, then the other arm.
## Rows are a throw, a slam and a nova.
const FRONT_POSES: Array[Array] = [
	[[Vector2i(12, 16), Vector2i(9, 10), Vector2i(20, 17), Vector2i(20, 19)],
		[Vector2i(14, 17), Vector2i(24, 16), Vector2i(20, 17), Vector2i(20, 18)],
		[Vector2i(14, 17), Vector2i(21, 20), Vector2i(20, 17), Vector2i(20, 18)]],
	[[Vector2i(12, 15), Vector2i(9, 9), Vector2i(20, 15), Vector2i(24, 9)],
		[Vector2i(13, 17), Vector2i(18, 23), Vector2i(20, 17), Vector2i(20, 23)],
		[Vector2i(13, 17), Vector2i(16, 21), Vector2i(20, 17), Vector2i(20, 21)]],
	[[Vector2i(13, 17), Vector2i(17, 18), Vector2i(20, 17), Vector2i(16, 20)],
		[Vector2i(12, 16), Vector2i(6, 13), Vector2i(20, 16), Vector2i(26, 13)],
		[Vector2i(12, 17), Vector2i(8, 19), Vector2i(20, 17), Vector2i(24, 19)]],
]
const BACK_POSES: Array[Array] = [
	[[Vector2i(20, 16), Vector2i(23, 10), Vector2i(12, 17), Vector2i(12, 19)],
		[Vector2i(20, 16), Vector2i(27, 14), Vector2i(12, 17), Vector2i(12, 18)],
		[Vector2i(20, 17), Vector2i(23, 20), Vector2i(12, 17), Vector2i(12, 18)]],
	[[Vector2i(20, 15), Vector2i(23, 9), Vector2i(12, 15), Vector2i(8, 9)],
		[Vector2i(20, 17), Vector2i(21, 23), Vector2i(12, 17), Vector2i(11, 23)],
		[Vector2i(20, 17), Vector2i(21, 21), Vector2i(12, 17), Vector2i(11, 21)]],
	[[Vector2i(20, 17), Vector2i(20, 19), Vector2i(12, 17), Vector2i(12, 19)],
		[Vector2i(20, 16), Vector2i(26, 13), Vector2i(12, 16), Vector2i(6, 13)],
		[Vector2i(20, 17), Vector2i(24, 19), Vector2i(12, 17), Vector2i(8, 19)]],
]


func _init() -> void:
	var front := Image.load_from_file(SOURCE)
	front.convert(Image.FORMAT_RGBA8)
	var back := front.duplicate() as Image
	for frame: int in front.get_width() / FRAME:
		var at := Vector2i(frame * FRAME, 0)
		_stamp(back, at + HEAD_AT, HEAD)
		at.y = FRAME
		for y: int in FRAME:
			for x: int in FRAME:
				# Around the middle of the chest.
				back.set_pixelv(at + Vector2i(x, y), front.get_pixelv(at + Vector2i(FRAME - x, y)) if x > 0 else Color.TRANSPARENT)
		_stamp(back, at + BACK_AT, BACK)
		at.y = FRAME * 2
		# The toes point away, so nothing sticks out past the heels.
		for y: int in range(28, FRAME):
			for x: int in FRAME:
				var here := at + Vector2i(x, y)
				if x >= 21 or (x >= 15 and x < 19):
					back.set_pixelv(here, Color.TRANSPARENT)
	back.save_png(BACK_SHEET)

	var attack := Image.create_empty(front.get_width(), front.get_height(), false, Image.FORMAT_RGBA8)
	for row: int in FRONT_POSES.size():
		for pose: int in 3:
			_pose(attack, Vector2i(pose, row) * FRAME, front, FRONT_POSES[row][pose], false)
			_pose(attack, Vector2i(pose + 3, row) * FRAME, back, BACK_POSES[row][pose], true)
	attack.save_png(ATTACK_SHEET)
	quit()


## The chest without its arms, and then the arms where they are in this pose.
func _pose(image: Image, at: Vector2i, body: Image, arms: Array, from_behind: bool) -> void:
	for y: int in FRAME:
		for x: int in FRAME:
			if y < 17 or (x >= 14 and x <= 18):
				image.set_pixelv(at + Vector2i(x, y), body.get_pixel(x, FRAME + y))
	_limb(image, at + arms[2], at + arms[3])
	_limb(image, at + arms[0], at + arms[1])
	for y: int in 3:
		for x: int in 3:
			# The bright side points away from him.
			var key := GLOW[y][2 - x if from_behind or arms[1].x > arms[0].x else x]
			if key != " ":
				image.set_pixelv(at + arms[1] + Vector2i(x - 1, y - 1), COLORS[key])


## Two pixels thick, with the lighter edge on the left like the rest of him.
func _limb(image: Image, from: Vector2i, to: Vector2i) -> void:
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	var flat := absi(to.x - from.x) > absi(to.y - from.y)
	for part: Array in [[Vector2i.ZERO, "A"], [Vector2i.DOWN if flat else Vector2i.RIGHT, "B"]]:
		for i: int in steps + 1:
			image.set_pixelv(Vector2i(Vector2(from).lerp(Vector2(to), float(i) / steps).round()) + part[0], COLORS[part[1]])


func _stamp(image: Image, at: Vector2i, rows: Array[String]) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != " ":
				image.set_pixelv(at + Vector2i(x, y), COLORS[rows[y][x]])
