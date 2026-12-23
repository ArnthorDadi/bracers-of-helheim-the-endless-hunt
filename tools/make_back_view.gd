extends SceneTree
## Draws assets/sprites/viking_back.png from viking.png, with the same frames in the same places.
## Run: godot --headless --script tools/make_back_view.gd

const FRAME := 32
const SOURCE := "res://assets/sprites/viking.png"
const TARGET := "res://assets/sprites/viking_back.png"
const COLORS := {
	"A": Color("0d131a"), "B": Color("000000"), "D": Color("e59352"), "F": Color("a85a2c"),
	"E": Color("8fa3b8"), "G": Color("42546a"), "S": Color("4a2a18"),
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
	back.save_png(TARGET)
	quit()


func _stamp(image: Image, at: Vector2i, rows: Array[String]) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != " ":
				image.set_pixelv(at + Vector2i(x, y), COLORS[rows[y][x]])
