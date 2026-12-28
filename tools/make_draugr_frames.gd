extends SceneTree
## Draws assets/sprites/draugr_frames.png from draugr.png: five poses from the front, then the
## same five from behind, all in one picture so a swarm is quick to draw.
## The poses are Draugr.Pose, and change the chest and arms. The row of legs has its own five:
## standing, and then the four steps of a walk.
## The archer gets a sheet of its own in the same order: pale clothes and a bow, which it draws
## and then lets go where the others claw.
## The bloated one stands and lifts his arms like the draugr, with a swollen belly on top.
## The Jarl's sheet has larger frames, to fit his axe: a crown, a cloak with a fur collar and
## burning eyes. His cloak hangs behind the legs from the front and over the back from behind.
## The Bone Seer uses the same frames: a hood with antlers, a robe to her feet and a staff.
## The son of Muspel is no dead man: burnt black, with fire in his cracks and for hair, and his sword is a sheet of
## its own with two frames, so that it flickers.
## Run: godot --headless --script tools/make_draugr_frames.gd

const FRAME := 32
const SOURCE := "res://assets/sprites/draugr.png"
const SHEET := "res://assets/sprites/draugr_frames.png"
const ARCHER_SHEET := "res://assets/sprites/archer_frames.png"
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

## The brown of hair and shirt, and what it becomes.
const PALE := {"4a3b32": Color("9a917c"), "524137": Color("7d755f"), "514037": Color("b5ab92"), "5f4c40": Color("b5ab92")}
const ARCHER_FRONT: Array[Array] = [
	[Vector2i(21, 15), Vector2i(26, 14), Vector2i(11, 15), Vector2i(15, 15)],
	[Vector2i(21, 15), Vector2i(26, 14), Vector2i(10, 15), Vector2i(5, 12)],
	[Vector2i(21, 16), Vector2i(24, 20), Vector2i(10, 16), Vector2i(8, 21)],
	[Vector2i(21, 16), Vector2i(24, 20), Vector2i(10, 16), Vector2i(8, 21)],
]
const ARCHER_BACK: Array[Array] = [
	[Vector2i(10, 15), Vector2i(12, 16), Vector2i(21, 15), Vector2i(26, 12)],
	[Vector2i(10, 15), Vector2i(5, 13), Vector2i(21, 15), Vector2i(26, 12)],
	[Vector2i(10, 16), Vector2i(8, 21), Vector2i(21, 16), Vector2i(24, 20)],
	[Vector2i(10, 16), Vector2i(8, 21), Vector2i(21, 16), Vector2i(24, 20)],
]
const WOOD := Color("c08a4a")
const STRING := Color("e8e4d4")
const BLOATED_SHEET := "res://assets/sprites/bloated_frames.png"
const SICKLY := {"4a3b32": Color("3d4527"), "524137": Color("30381f"), "514037": Color("5d6b3a"), "5f4c40": Color("55602f")}
const BELLY := Color("93a35c")
const GAS := Color("d4ff5e")
const JARL_SHEET := "res://assets/sprites/jarl_frames.png"
const JARL_FRAME := 48
## From a corner of his frame to the same corner of a draugr's in it.
const JARL_INSET := Vector2i(8, 16)
const JARL_COLORS := {"4a3b32": Color("8d8f96"), "524137": Color("6f717a"), "514037": Color("3b3f4e"), "5f4c40": Color("a7a9ae")}
const EMBER := Color("ffb03a")
const GOLD := Color("f2c14e")
const CLOAK := Color("8e2430")
const FUR := Color("cfc4ae")
const STEEL := Color("aeb9c6")
const AXE_LENGTH := 27.0
const JARL_AXE := "res://assets/sprites/jarl_axe.png"
## Arms as above, then the end of the axe's handle and the way it points. Where the others coil
## and claw he draws the axe back and has thrown it, so the last pose has no axe.
const JARL_FRONT: Array[Array] = [
	[Vector2i(21, 16), Vector2i(25, 19), Vector2i(10, 16), Vector2i(8, 21), Vector2(26, 30), Vector2(0, -1)],
	[Vector2i(21, 15), Vector2i(22, 5), Vector2i(10, 15), Vector2i(12, 5), Vector2(23, 14), Vector2(-0.3, -1)],
	[Vector2i(21, 16), Vector2i(23, 23), Vector2i(10, 17), Vector2i(17, 23), Vector2(9, 18), Vector2(1, 0.22)],
	[Vector2i(21, 15), Vector2i(27, 13), Vector2i(10, 15), Vector2i(5, 9), Vector2(8, 17), Vector2(-0.3, -1)],
	[Vector2i(21, 15), Vector2i(28, 13), Vector2i(11, 17), Vector2i(26, 18)],
]
const JARL_BACK: Array[Array] = [
	[Vector2i(10, 16), Vector2i(8, 21), Vector2i(21, 16), Vector2i(25, 19), Vector2(26, 30), Vector2(0, -1)],
	[Vector2i(10, 15), Vector2i(12, 5), Vector2i(21, 15), Vector2i(22, 5), Vector2(23, 14), Vector2(-0.3, -1)],
	[Vector2i(10, 16), Vector2i(12, 20), Vector2i(21, 16), Vector2i(25, 17), Vector2(9, 20), Vector2(1, -0.3)],
	[Vector2i(10, 15), Vector2i(5, 9), Vector2i(21, 15), Vector2i(27, 12), Vector2(8, 17), Vector2(-0.3, -1)],
	[Vector2i(13, 15), Vector2i(24, 9), Vector2i(21, 16), Vector2i(28, 13)],
]
const SHIELD_SHEET := "res://assets/sprites/shield_bearer_frames.png"
const RUST := {"4a3b32": Color("5e2a24"), "524137": Color("4b211d"), "514037": Color("6b6f78"), "5f4c40": Color("585c66")}
const MUSPEL_SHEET := "res://assets/sprites/muspel_frames.png"
const MUSPEL_SWORD := "res://assets/sprites/muspel_sword.png"
const CHAR := Color("2b2226")
const HARNESS := Color("6b2a1c")
const FIRE_RED := Color("d9381e")
const FIRE_ORANGE := Color("ff7a1f")
const FIRE_YELLOW := Color("ffc844")
const FIRE_WHITE := Color("fff2b8")
const HEXER_SHEET := "res://assets/sprites/hexer_frames.png"
const CHANTER_SHEET := "res://assets/sprites/chanter_frames.png"
const TEAL := {"4a3b32": Color("1f5a5c"), "524137": Color("184849"), "514037": Color("2e7d78"), "5f4c40": Color("276b68")}
const SKULL := Color("e6e0cc")
const SEER_SHEET := "res://assets/sprites/seer_frames.png"
const SEER_COLORS := {"4a3b32": Color("3a2f52"), "524137": Color("2f2645"), "514037": Color("54447a"), "5f4c40": Color("4a3b6b")}
const ROBE := Color("4b3a78")
const ANTLER := Color("d9cfb4")
const GLOW := Color("d9a6ff")
const STAFF_LENGTH := 23.0
## The staff never leaves her hands. Where the Jarl has thrown his axe she points it.
const SEER_THRUST := [Vector2(11, 19), Vector2(1, -0.1)]
## Which of the poses above each column shows.
const JARL_POSES: Array[int] = [0, 3, 4, 1, 2]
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

	_sheet(front, back, FRONT_POSES, BACK_POSES, false).save_png(SHEET)
	var bloated := _sheet(_recolored(front, SICKLY), _recolored(back, SICKLY), FRONT_POSES, BACK_POSES, false)
	for column: int in 10:
		_belly(bloated, Vector2i(column * FRAME, FRAME), column >= 5)
	bloated.save_png(BLOATED_SHEET)
	var jarl_front := _recolored(front, JARL_COLORS)
	var jarl_back := _recolored(back, JARL_COLORS)
	_jarl(jarl_front, jarl_back).save_png(JARL_SHEET)
	var axe := Image.create_empty(JARL_FRAME, JARL_FRAME, false, Image.FORMAT_RGBA8)
	_axe(axe, JARL_INSET, Vector2(16, 21), Vector2.UP)
	axe.save_png(JARL_AXE)
	_jarl(_recolored(front, SEER_COLORS), _recolored(back, SEER_COLORS), true).save_png(SEER_SHEET)
	var chanter := _sheet(_recolored(front, TEAL), _recolored(back, TEAL), FRONT_POSES, BACK_POSES, false)
	for column: int in 10:
		_skull(chanter, Vector2i(column * FRAME, 0), column >= 5)
	chanter.save_png(CHANTER_SHEET)
	var hexer := _sheet(_recolored(front, SEER_COLORS), _recolored(back, SEER_COLORS), FRONT_POSES, BACK_POSES, false)
	for column: int in 10:
		_hood(hexer, Vector2i(column * FRAME, 0), column >= 5)
	hexer.save_png(HEXER_SHEET)
	var muspel := _sheet(front, back, FRONT_POSES, BACK_POSES, false)
	for column: int in 10:
		_burn(muspel, column * FRAME, column >= 5)
	muspel.save_png(MUSPEL_SHEET)
	_burning_sword().save_png(MUSPEL_SWORD)
	_sheet(_recolored(front, RUST), _recolored(back, RUST), FRONT_POSES, BACK_POSES, false).save_png(SHIELD_SHEET)
	_sheet(_recolored(front, PALE), _recolored(back, PALE), ARCHER_FRONT, ARCHER_BACK, true).save_png(ARCHER_SHEET)
	quit()


## Everything of the dead man in one column of the sheet turned to coal and fire: his head, his chest and arms, his legs.
func _burn(sheet: Image, left: int, from_behind: bool) -> void:
	for y: int in FRAME * 3:
		for x: int in FRAME:
			var color := sheet.get_pixel(left + x, y)
			if color.a == 0.0:
				continue
			var brown := color.r > color.g
			var bright := color.get_luminance()
			var burnt := CHAR.lightened(clampf((bright - 0.25) * 0.5, 0.0, 0.2))
			if y < FRAME and brown:
				# His hair, hottest where it leaves the head.
				burnt = FIRE_ORANGE if y > 6 else FIRE_YELLOW
				if (x * 5 + y * 3) % 7 == 0:
					burnt = FIRE_RED
			elif y < FRAME and color.g > 0.75 and color.b > 0.5:
				burnt = FIRE_WHITE
			elif bright > 0.75:
				burnt = FIRE_YELLOW
			elif y >= FRAME and brown:
				burnt = HARNESS.darkened(0.15 * (y % 2))
			elif (x * 7 + y * 4) % 13 < 2:
				burnt = FIRE_ORANGE
			sheet.set_pixel(left + x, y, burnt)
	# The fire stands up from his head and leans back as he goes.
	var way := 1 if from_behind else -1
	for tongue: Array in [[12, 3], [14, 5], [16, 4], [18, 5], [19, 2]]:
		for i: int in tongue[1]:
			var at := Vector2i(left + tongue[0] + (way if i > 1 else 0), 3 - i)
			if at.y >= 0:
				sheet.set_pixelv(at, FIRE_YELLOW if i == 0 else FIRE_ORANGE if i < 3 else FIRE_RED)


## Pointing right, held at the middle of the frame. Two frames: the fire along the blade moves.
func _burning_sword() -> Image:
	var sheet := Image.create_empty(FRAME * 2, FRAME, false, Image.FORMAT_RGBA8)
	for frame: int in 2:
		var left := frame * FRAME
		sheet.fill_rect(Rect2i(left + 6, 15, 4, 2), WOOD.darkened(0.5))
		sheet.fill_rect(Rect2i(left + 10, 12, 2, 8), STEEL.darkened(0.35))
		sheet.fill_rect(Rect2i(left + 12, 14, 16, 4), FIRE_YELLOW)
		sheet.fill_rect(Rect2i(left + 12, 15, 17, 2), FIRE_WHITE)
		sheet.fill_rect(Rect2i(left + 28, 15, 2, 2), FIRE_YELLOW)
		for x: int in range(12, 29):
			for side: int in [-1, 1]:
				var tall := (x * 5 + frame * 3 + side) % 4
				for i: int in tall:
					sheet.set_pixel(left + x, (13 - i) if side < 0 else (18 + i), FIRE_ORANGE if i == 0 else FIRE_RED)
	return sheet


func _recolored(body: Image, colors: Dictionary) -> Image:
	var result := body.duplicate() as Image
	for y: int in FRAME * 2:
		for x: int in FRAME:
			var color := body.get_pixel(x, y)
			if color.a > 0.0 and colors.has(color.to_html(false)):
				result.set_pixel(x, y, colors[color.to_html(false)])
	return result


func _sheet(front: Image, back: Image, front_poses: Array[Array], back_poses: Array[Array], has_bow: bool) -> Image:
	var poses := front_poses.size() + 1
	var sheet := Image.create_empty(poses * 2 * FRAME, FRAME * 3, false, Image.FORMAT_RGBA8)
	for pose: int in poses:
		for side: int in 2:
			var body := back if side == 1 else front
			var at := Vector2i((pose + side * poses) * FRAME, 0)
			sheet.blit_rect(body, Rect2i(0, 0, FRAME, FRAME * 3), at)
			# The archer stands with its bow in hand, so it has no use for the arms in the source.
			if pose > 0 or has_bow:
				var arms: Array = (back_poses if side == 1 else front_poses)[pose - 1]
				_pose(sheet, at + Vector2i(0, FRAME), body, arms, side == 1, not has_bow)
				if has_bow:
					_bow(sheet, at + Vector2i(0, FRAME), arms[3] if side == 1 else arms[1], pose == 1)
			_legs(sheet, at + Vector2i(0, FRAME * 2), STEPS[pose])
	return sheet


func _jarl(front: Image, back: Image, is_seer := false) -> Image:
	var poses := JARL_POSES.size()
	var sheet := Image.create_empty(poses * 2 * JARL_FRAME, JARL_FRAME * 3, false, Image.FORMAT_RGBA8)
	for column: int in poses * 2:
		var side := column / poses
		var body := back if side == 1 else front
		var arms: Array = (JARL_BACK if side == 1 else JARL_FRONT)[JARL_POSES[column % poses]]
		if is_seer and arms.size() == 4:
			arms = arms + SEER_THRUST
		var whole := Rect2i(0, 0, FRAME, FRAME)
		var head := Vector2i(column * JARL_FRAME, 0) + JARL_INSET
		var chest := head + Vector2i(0, JARL_FRAME)
		var legs := chest + Vector2i(0, JARL_FRAME)

		var part := Image.create_empty(FRAME, FRAME, false, Image.FORMAT_RGBA8)
		part.blit_rect(body, whole, Vector2i.ZERO)
		for y: int in FRAME:
			for x: int in FRAME:
				var color := part.get_pixel(x, y)
				if color.a > 0.0 and color.g > 0.7 and color.r < 0.4:
					part.set_pixel(x, y, GLOW if is_seer else EMBER)
		sheet.blit_rect(part, whole, head)
		if is_seer:
			_hood(sheet, head, side == 1)
		else:
			_crown(sheet, head)

		part.blit_rect(body, Rect2i(0, FRAME * 2, FRAME, FRAME), Vector2i.ZERO)
		_legs(part, Vector2i.ZERO, STEPS[column % poses])
		if side == 0:
			_cloak(sheet, legs, [8, 7, 5, 7, 9][column % poses], 22, ROBE if is_seer else CLOAK)
		sheet.blend_rect(part, whole, legs)
		if is_seer:
			_cloak(sheet, legs, 8, 23, ROBE)

		_pose(part, Vector2i.ZERO, body, arms, side == 1, false)
		if side == 1 and arms.size() > 4:
			(_staff if is_seer else _axe).call(sheet, chest, arms[4], arms[5])
		sheet.blend_rect(part, whole, chest)
		if side == 1:
			_cloak(sheet, chest, 8, 23, ROBE if is_seer else CLOAK)
		for x: int in range(9, 23):
			for y: int in range(14, 17 if x < 12 or x > 19 else 16):
				var collar := ROBE.lightened(0.25) if is_seer else FUR
				sheet.set_pixelv(chest + Vector2i(x, y), collar if (x + y * 2) % 3 > 0 else collar.darkened(0.25))
		if side == 0 and arms.size() > 4:
			(_staff if is_seer else _axe).call(sheet, chest, arms[4], arms[5])
	return sheet


## Round, lit from above, with veins and boils that glow. From behind there are fewer of them.
func _belly(sheet: Image, at: Vector2i, from_behind: bool) -> void:
	for y: int in range(14, 29):
		for x: int in range(6, 27):
			var out := Vector2((x - 16.0) / 9.0, (y - 21.0) / 6.6).length()
			if out > 1.0:
				continue
			var color := BELLY.lightened(0.18) if y < 18 and out < 0.85 else BELLY.darkened(0.45 if out > 0.84 else 0.3 * maxf(0.0, (y - 20.0) / 8.0))
			if (x * 3 + y * 7) % 17 == 0:
				color = BELLY.darkened(0.35)
			sheet.set_pixelv(at + Vector2i(x, y), color)
	var boils: Array[Vector2i] = [Vector2i(12, 17), Vector2i(20, 24)]
	if not from_behind:
		boils = [Vector2i(13, 19), Vector2i(19, 17), Vector2i(17, 23), Vector2i(11, 24), Vector2i(22, 21)]
	for boil: Vector2i in boils:
		for spot: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			sheet.set_pixelv(at + boil + spot, GAS if spot != Vector2i.ONE else GAS.darkened(0.3))


## A skull worn as a helm, with horns. From behind only its dome shows.
func _skull(sheet: Image, at: Vector2i, from_behind: bool) -> void:
	for y: int in range(3, 9):
		for x: int in range(11, 21):
			var edge := (x == 11 or x == 20) and y == 3
			if edge or sheet.get_pixelv(at + Vector2i(x, y)).a == 0.0:
				continue
			if y < 6 or from_behind:
				sheet.set_pixelv(at + Vector2i(x, y), SKULL if y > 3 else SKULL.lightened(0.3))
			elif y == 8 and x % 2 == 0 and x > 12 and x < 19:
				sheet.set_pixelv(at + Vector2i(x, y), SKULL)
	for side: int in [-1, 1]:
		for i: int in 4:
			sheet.set_pixelv(at + Vector2i(15 + (i + 5) * side + (1 if side > 0 else 0), 5 - i - (1 if i > 1 else 0)), SKULL.darkened(0.15 if side < 0 else 0.0))


func _crown(sheet: Image, at: Vector2i) -> void:
	for x: int in range(11, 21):
		sheet.set_pixelv(at + Vector2i(x, 4), GOLD.darkened(0.35))
		sheet.set_pixelv(at + Vector2i(x, 3), GOLD)
		var height: int = [4, 2, 0, 5, 2, 2, 5, 0, 2, 4][x - 11]
		for y: int in height:
			sheet.set_pixelv(at + Vector2i(x, 2 - y), GOLD if y < height - 1 else GOLD.lightened(0.4))


## Pulled over the head, with antlers through it. Her face is in its shadow.
func _hood(sheet: Image, at: Vector2i, from_behind: bool) -> void:
	for y: int in range(2, 16):
		for x: int in range(9, 23):
			var out := Vector2((x - 15.5) / 6.4, (y - 9.5) / 7.6).length()
			if out > 1.0:
				continue
			var inside := Vector2((x - 16.5) / 4.0, (y - 10.0) / 4.8).length() < 1.0 and not from_behind
			if inside:
				var face := sheet.get_pixelv(at + Vector2i(x, y))
				if face != GLOW and face.a > 0.0:
					sheet.set_pixelv(at + Vector2i(x, y), face.darkened(0.35))
				elif face.a == 0.0:
					sheet.set_pixelv(at + Vector2i(x, y), ROBE.darkened(0.7))
			else:
				sheet.set_pixelv(at + Vector2i(x, y), ROBE.lightened(0.2) if y < 5 else ROBE.darkened(0.3 if out > 0.85 else 0.0))
	var horn: Array[Vector2i] = [Vector2i(3, 3), Vector2i(4, 2), Vector2i(5, 1), Vector2i(6, 0), Vector2i(6, -1), Vector2i(7, -2), Vector2i(7, -3),
		Vector2i(7, -4), Vector2i(6, -5), Vector2i(6, -6), Vector2i(5, -1), Vector2i(4, -2), Vector2i(4, -3), Vector2i(8, -2), Vector2i(9, -3), Vector2i(9, -4)]
	for spot: Vector2i in horn:
		sheet.set_pixelv(at + Vector2i(16 + spot.x, spot.y), ANTLER)
		sheet.set_pixelv(at + Vector2i(15 - spot.x, spot.y), ANTLER.darkened(0.2))


## Gnarled wood with a glowing stone in a claw at its end.
func _staff(sheet: Image, at: Vector2i, end: Vector2, points: Vector2) -> void:
	var way := points.normalized()
	for y: int in range(-JARL_INSET.y, FRAME):
		for x: int in range(-JARL_INSET.x, JARL_FRAME - JARL_INSET.x):
			var along := (Vector2(x, y) - end).dot(way)
			var out := (Vector2(x, y) - end).dot(-way.orthogonal())
			var from_stone := Vector2(along - STAFF_LENGTH, out).length()
			if from_stone < 2.6:
				sheet.set_pixelv(at + Vector2i(x, y), GLOW.lightened(0.6) if from_stone < 1.2 else GLOW)
			elif from_stone < 3.8 and along < STAFF_LENGTH + 1.0:
				sheet.set_pixelv(at + Vector2i(x, y), ANTLER)
			elif along >= 0.0 and along <= STAFF_LENGTH and out > -0.8 and out < 1.0:
				sheet.set_pixelv(at + Vector2i(x, y), WOOD.darkened(0.55 if int(along) % 6 == 0 else 0.4))


## From the shoulders to a torn hem, from `left` to `right` at the bottom.
func _cloak(sheet: Image, at: Vector2i, left: int, right: int, color: Color) -> void:
	for y: int in range(15, 31):
		var down := (y - 15) / 14.0
		for x: int in range(roundi(lerpf(10, left, down)), roundi(lerpf(21, right, down)) + 1):
			if y > 28 - (x * 5) % 4:
				continue
			var fold := (x + y / 6) % 4 == 0
			sheet.set_pixelv(at + Vector2i(x, y), color.darkened(0.35 if fold else 0.12 * down))


## A long axe with a broad blade, its edge on the right of the way it points.
func _axe(sheet: Image, at: Vector2i, end: Vector2, points: Vector2) -> void:
	var way := points.normalized()
	for y: int in range(-JARL_INSET.y, FRAME):
		for x: int in range(-JARL_INSET.x, JARL_FRAME - JARL_INSET.x):
			var along := (Vector2(x, y) - end).dot(way)
			var out := (Vector2(x, y) - end).dot(-way.orthogonal())
			var from_middle := absf(along - AXE_LENGTH + 4.0)
			var curve := 7.5 - from_middle * from_middle * 0.09
			if out > 0.9 and out <= curve and from_middle < 2.0 + out * out * 0.09:
				sheet.set_pixelv(at + Vector2i(x, y), STEEL.lightened(0.5) if out > curve - 1.2 else STEEL.darkened(0.25 if out < 3.0 else 0.0))
			elif out < -0.6 and out > -3.6 and from_middle < 1.6 + out * 0.25:
				sheet.set_pixelv(at + Vector2i(x, y), STEEL.darkened(0.2))
			elif along >= 0.0 and along <= AXE_LENGTH and out > -0.8 and out < 1.0:
				var bound := from_middle < 3.0 or int(along) % 9 == 0
				sheet.set_pixelv(at + Vector2i(x, y), GOLD.darkened(0.2) if bound else WOOD.darkened(0.35))


func _pose(sheet: Image, at: Vector2i, body: Image, arms: Array, from_behind: bool, claws: bool) -> void:
	sheet.fill_rect(Rect2i(at, Vector2i(FRAME, FRAME)), Color.TRANSPARENT)
	if from_behind:
		_arm(sheet, at + arms[0], at + arms[1], claws)
	for y: int in FRAME:
		for x: int in range(11, 21):
			var color := body.get_pixel(x, FRAME + y)
			if color.a > 0.0:
				sheet.set_pixelv(at + Vector2i(x, y), color)
	if not from_behind:
		_arm(sheet, at + arms[0], at + arms[1], claws)
	_arm(sheet, at + arms[2], at + arms[3], claws)


## Held upright in `hand`. When drawn, the string runs back to the other hand with an arrow on it.
func _bow(sheet: Image, at: Vector2i, hand: Vector2i, drawn: bool) -> void:
	var grip := at + hand + Vector2i(1, 0)
	for y: int in range(-7, 8):
		var bend := roundi(2.6 * (y * y) / 49.0)
		sheet.set_pixelv(grip + Vector2i(1 - bend, y), WOOD)
		if absi(y) < 5:
			sheet.set_pixelv(grip + Vector2i(2 - bend, y), WOOD.darkened(0.3))
	var pulled := 9 if drawn else 0
	for y: int in range(-6, 7):
		sheet.set_pixelv(grip + Vector2i(-2 - roundi(pulled * (1.0 - absf(y) / 7.0)), y), STRING)
	if drawn:
		for x: int in range(-pulled - 1, 4):
			sheet.set_pixelv(grip + Vector2i(x, 0), COLORS["N"])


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
func _arm(sheet: Image, from: Vector2i, to: Vector2i, claws: bool) -> void:
	var way := to - from
	var steps := maxi(absi(way.x), absi(way.y))
	var flat := absi(way.x) > absi(way.y)
	var across := Vector2i.DOWN if flat else Vector2i.RIGHT
	for i: int in steps + 1:
		var here := Vector2i(Vector2(from).lerp(Vector2(to), float(i) / steps).round())
		var sleeve := i < 3
		sheet.set_pixelv(here, COLORS["H" if sleeve else "F"])
		sheet.set_pixelv(here + across, COLORS["I" if sleeve else "G"])
	if not claws:
		return
	var ahead := Vector2i(signi(way.x), 0) if flat else Vector2i(0, signi(way.y))
	sheet.set_pixelv(to + ahead, COLORS["F"])
	sheet.set_pixelv(to + ahead + across, COLORS["G"])
	for finger: int in [-1, 0, 2]:
		sheet.set_pixelv(to + ahead * 2 + across * finger, COLORS["N"])


func _stamp(image: Image, at: Vector2i, rows: Array[String]) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			image.set_pixelv(at + Vector2i(x, y), COLORS[rows[y][x]])
