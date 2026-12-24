class_name Pointer
extends Node
## The game's own mouse pointer, drawn here so no picture file is needed: a gold arrowhead with a dark
## rim wherever he chooses things, and an aiming ring while he fights, so the point he throws at is plain
## on the dark ground. As a node it switches between the two by itself, also while the tree is paused.

enum Kind { ARROW, AIM }

const SIZE := 40
const GOLD := Color(1.0, 0.78, 0.42)
const PALE := Color(1.0, 0.95, 0.8)
const RIM := Color(0.02, 0.02, 0.05)
## The arrowhead, its tip at the hot spot.
const ARROW_SHAPE: Array[Vector2] = [Vector2(3, 3), Vector2(3, 29), Vector2(10.5, 22.5), Vector2(15.5, 34), Vector2(20.5, 31.8), Vector2(15.5, 20.8), Vector2(25, 20.5)]
const ARROW_SPOT := Vector2(3, 3)
const AIM_SPOT := Vector2(SIZE / 2.0, SIZE / 2.0)
const AIM_RING := 11.0

static var kind := -1
static var _made := {}

## Says whether he is fighting right now. Asked every frame.
var aiming := Callable()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	use(Kind.AIM if not get_tree().paused and aiming.is_valid() and aiming.call() else Kind.ARROW)


func _exit_tree() -> void:
	use(Kind.ARROW)


static func use(wanted: Kind) -> void:
	if kind == wanted:
		return
	kind = wanted
	if DisplayServer.get_name() == "headless":
		return
	var spot := AIM_SPOT if wanted == Kind.AIM else ARROW_SPOT
	# Buttons ask for the pointing hand: they get the same pointer, so it never turns back into the system's.
	for shape: Input.CursorShape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(texture(wanted), shape, spot)


static func texture(wanted: Kind) -> ImageTexture:
	if not _made.has(wanted):
		_made[wanted] = ImageTexture.create_from_image(image(wanted))
	return _made[wanted]


## Each pixel is asked how far it lies from the shape: inside is gold, a little outside is the dark rim.
static func image(wanted: Kind) -> Image:
	var made := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			var color := Color(0, 0, 0, 0)
			# Four looks a pixel smooth the edges.
			for sub: Vector2 in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
				var part := _arrow_at(Vector2(x, y) + sub) if wanted == Kind.ARROW else _aim_at(Vector2(x, y) + sub)
				color += Color(part.r * part.a, part.g * part.a, part.b * part.a, part.a) * 0.25
			if color.a > 0.0:
				made.set_pixel(x, y, Color(color.r / color.a, color.g / color.a, color.b / color.a, color.a))
	return made


static func _arrow_at(at: Vector2) -> Color:
	var shape := PackedVector2Array(ARROW_SHAPE)
	var away := INF
	for i: int in shape.size():
		away = minf(away, at.distance_to(Geometry2D.get_closest_point_to_segment(at, shape[i], shape[(i + 1) % shape.size()])))
	if Geometry2D.is_point_in_polygon(at, shape):
		# A pale edge inside the rim, gold within.
		return PALE if away < 1.6 else GOLD
	return RIM if away < 2.2 else Color(0, 0, 0, 0)


static func _aim_at(at: Vector2) -> Color:
	var from_middle := at.distance_to(AIM_SPOT)
	var off := at - AIM_SPOT
	# The ring is open at its four corners, and four ticks point in from north, east, south and west.
	var on_axis := minf(absf(off.x), absf(off.y))
	var ring := absf(from_middle - AIM_RING) if absf(absf(off.x) - absf(off.y)) > 3.0 else INF
	var tick := on_axis if from_middle > AIM_RING and from_middle < AIM_RING + 6.0 else INF
	var away := minf(minf(ring - 1.7, tick - 1.3), from_middle - 2.2)
	if away <= 0.0:
		return PALE if from_middle <= 2.2 else GOLD
	return RIM if away < 1.8 else Color(0, 0, 0, 0)
