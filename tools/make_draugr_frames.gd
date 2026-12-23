extends SceneTree
## Draws assets/sprites/draugr_frames.png from draugr.png: five poses from the front, then the
## same five from behind, all in one picture so a swarm is quick to draw.
## The poses are Draugr.Pose, and change the chest and arms. The row of legs has its own five:
## standing, and then the four steps of a walk.
## Run: godot --headless --script tools/make_draugr_frames.gd

const FRAME := 32
const SOURCE := "res://assets/sprites/draugr.png"
const SHEET := "res://assets/sprites/draugr_frames.png"
const COLORS := {
	"A": Color("524137"), "B": Color("4a3b32"), "J": Color("5f4c40"), "C": Color("5c7065"),
	"F": Color("60766a"), "G": Color("4f6057"), "H": Color("1d332a"), "I": Color("1a2e26"),
	"N": Color("d8d4bc"), "S": Color("8f9a86"),
}
## Matted hair over the face.
const HEAD_AT := Vector2i(12, 4)
const HEAD: Array[String] = [
	"ABBJBBB",
	"ABBBBJBB",
	"ABJBBBBB",
	"ABJBBJBB",
	"ABBBBJBB",
	"ABBJBBBB",
	"AJBJBBJB",
	"FBBBBJBG",
	"FCBBJCG",
]
## A torn shirt, with the spine and ribs showing.
const BACK_AT := Vector2i(12, 15)
const BACK: Array[String] = [
	"BBBBSBBB",
	"BBGCSCBB",
	"BBBGSGBB",
	"BBGCSCGB",
	"BBBGSGBB",
	"BBBCSCB",
	"BBBBSBB",
]
## Each pose: the far arm and then the near arm, from the shoulder to the hand.
## The far one is behind the chest when he is seen from behind.
const FRONT_POSES: Array[Array] = [
	[Vector2i(21, 16), Vector2i(25, 19), Vector2i(10, 15), Vector2i(5, 9)],
	[Vector2i(21, 15), Vector2i(28, 13), Vector2i(11, 17), Vector2i(26, 18)],
	[Vector2i(21, 15), Vector2i(24, 6), Vector2i(10, 15), Vector2i(7, 6)],
	[Vector2i(21, 16), Vector2i(19, 25), Vector2i(10, 16), Vector2i(13, 25)],
]
const BACK_POSES: Array[Array] = [
	[Vector2i(10, 16), Vector2i(7, 20), Vector2i(21, 15), Vector2i(25, 8)],
	[Vector2i(13, 15), Vector2i(24, 7), Vector2i(21, 16), Vector2i(28, 12)],
	[Vector2i(10, 15), Vector2i(7, 6), Vector2i(21, 15), Vector2i(24, 6)],
	[Vector2i(10, 16), Vector2i(9, 23), Vector2i(21, 16), Vector2i(22, 23)],
]

## Where the far foot and the near foot are. He drags the near one, so its step is shorter.
const HIPS_BOTTOM := 25
const FAR_HIP := 16
const NEAR_HIP := 12
const STEPS: Array[Array] = [
	[Vector2i(18, 31), Vector2i(11, 31)],
	[Vector2i(21, 31), Vector2i(8, 30)],
	[Vector2i(15, 31), Vector2i(12, 30)],
	[Vector2i(9, 30), Vector2i(17, 31)],
	[Vector2i(16, 28), Vector2i(13, 31)],
]


func _init() -> void:
	var front := Image.load_from_file(SOURCE)
	front.convert(Image.FORMAT_RGBA8)
	var back := front.duplicate() as Image
	_stamp(back, HEAD_AT, HEAD)
	for y: int in FRAME:
		for x: int in FRAME:
			back.set_pixel(x, FRAME + y, front.get_pixel(FRAME - 1 - x, FRAME + y))
	_stamp(back, BACK_AT + Vector2i(0, FRAME), BACK)

	var poses := FRONT_POSES.size() + 1
	var sheet := Image.create_empty(poses * 2 * FRAME, FRAME * 3, false, Image.FORMAT_RGBA8)
	for pose: int in poses:
		for side: int in 2:
			var body := back if side == 1 else front
			var at := Vector2i((pose + side * poses) * FRAME, 0)
			sheet.blit_rect(body, Rect2i(0, 0, FRAME, FRAME * 3), at)
			if pose > 0:
				_pose(sheet, at + Vector2i(0, FRAME), body, (BACK_POSES if side == 1 else FRONT_POSES)[pose - 1], side == 1)
			_legs(sheet, at + Vector2i(0, FRAME * 2), STEPS[pose])
	sheet.save_png(SHEET)
	quit()


func _pose(sheet: Image, at: Vector2i, body: Image, arms: Array, from_behind: bool) -> void:
	sheet.fill_rect(Rect2i(at, Vector2i(FRAME, FRAME)), Color.TRANSPARENT)
	if from_behind:
		_arm(sheet, at + arms[0], at + arms[1])
	for y: int in FRAME:
		for x: int in range(11, 21):
			var color := body.get_pixel(x, FRAME + y)
			if color.a > 0.0:
				sheet.set_pixelv(at + Vector2i(x, y), color)
	if not from_behind:
		_arm(sheet, at + arms[0], at + arms[1])
	_arm(sheet, at + arms[2], at + arms[3])


## The hips stay, and the legs under them are drawn all the way to the ground.
func _legs(sheet: Image, at: Vector2i, feet: Array) -> void:
	sheet.fill_rect(Rect2i(at + Vector2i(0, HIPS_BOTTOM), Vector2i(FRAME, FRAME - HIPS_BOTTOM)), Color.TRANSPARENT)
	_leg(sheet, at, FAR_HIP, feet[0], COLORS["G"].darkened(0.25))
	_leg(sheet, at, NEAR_HIP, feet[1], COLORS["F"])


func _leg(sheet: Image, at: Vector2i, hip: int, foot: Vector2i, skin: Color) -> void:
	for y: int in range(HIPS_BOTTOM, foot.y + 1):
		var down := float(y - HIPS_BOTTOM) / (foot.y - HIPS_BOTTOM)
		# The knee is a little ahead of the line from hip to foot.
		var x := roundi(lerpf(hip, foot.x, down) + sin(down * PI) * 1.2)
		var cloth := y < HIPS_BOTTOM + 2
		sheet.set_pixelv(at + Vector2i(x, y), COLORS["H"] if cloth else skin)
		sheet.set_pixelv(at + Vector2i(x + 1, y), COLORS["I"] if cloth else skin.darkened(0.15))
	sheet.set_pixelv(at + foot + Vector2i(2, 0), skin)


## Two pixels thick: a sleeve, a rotten arm and three claws.
func _arm(sheet: Image, from: Vector2i, to: Vector2i) -> void:
	var way := to - from
	var steps := maxi(absi(way.x), absi(way.y))
	var flat := absi(way.x) > absi(way.y)
	var across := Vector2i.DOWN if flat else Vector2i.RIGHT
	for i: int in steps + 1:
		var here := Vector2i(Vector2(from).lerp(Vector2(to), float(i) / steps).round())
		var sleeve := i < 3
		sheet.set_pixelv(here, COLORS["H" if sleeve else "F"])
		sheet.set_pixelv(here + across, COLORS["I" if sleeve else "G"])
	var ahead := Vector2i(signi(way.x), 0) if flat else Vector2i(0, signi(way.y))
	sheet.set_pixelv(to + ahead, COLORS["F"])
	sheet.set_pixelv(to + ahead + across, COLORS["G"])
	for finger: int in [-1, 0, 2]:
		sheet.set_pixelv(to + ahead * 2 + across * finger, COLORS["N"])


func _stamp(image: Image, at: Vector2i, rows: Array[String]) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			image.set_pixelv(at + Vector2i(x, y), COLORS[rows[y][x]])
