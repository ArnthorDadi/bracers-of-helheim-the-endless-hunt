class_name WayTemplate
extends RefCounted
## A way between two rooms, drawn by hand as the rooms are: what lies to each side of its three blocks of floor.
## A drawing is a file in FOLDER: five rows of three marks. The way runs along a row, and the three middle rows are
## the way itself (docs/rooms.md).

const FOLDER := "res://data/ways"
## Blocks from the drawing of one room to the drawing of the next, and across a way with a block to each side.
const LONG := 3
const WIDE := 5
const ROCK := "#"
const FLOOR := "."
## Something to look at, against the wall of a bay.
const PROP := "p"

var name := ""
var weight := 1.0
var rows: PackedStringArray = []

static var _all: Array[WayTemplate] = []


static func all() -> Array[WayTemplate]:
	if _all.is_empty():
		var files := Array(DirAccess.get_files_at(FOLDER)).filter(func(file: String) -> bool: return file.ends_with(".json"))
		files.sort()
		for file: String in files:
			_all.append(read(file.get_basename(), FileAccess.get_file_as_string(FOLDER.path_join(file))))
	return _all


static func read(p_name: String, text: String) -> WayTemplate:
	var made := WayTemplate.new()
	made.name = p_name
	var data: Variant = JSON.parse_string(text)
	var given: Dictionary = data if data is Dictionary else {}
	made.weight = float(given.get("weight", 1.0))
	for row: Variant in given.get("rows", []):
		made.rows.append(str(row))
	return made


## One of these, each as often as its weight says: `chosen` is from 0 to 1.
static func pick(pool: Array[WayTemplate], chosen: float) -> WayTemplate:
	var whole := 0.0
	for one: WayTemplate in pool:
		whole += one.weight
	var at := chosen * whole
	for one: WayTemplate in pool:
		at -= one.weight
		if at < 0.0:
			return one
	return pool.back()


## The mark at a place: x along the way from 0, y across it from its middle line.
func at(point: Vector2i) -> String:
	return rows[point.y + WIDE / 2][point.x]


## The places beside the way itself that have one of these marks.
func points_of(marks: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y: int in [-WIDE / 2, WIDE / 2]:
		for x: int in LONG:
			if marks.contains(at(Vector2i(x, y))):
				found.append(Vector2i(x, y))
	return found


func problems() -> Array[String]:
	var found: Array[String] = []
	if rows.size() != WIDE or Array(rows).any(func(row: String) -> bool: return row.length() != LONG):
		found.append("a way is %d rows of %d marks" % [WIDE, LONG])
		return found
	for y: int in WIDE:
		for mark: String in rows[y]:
			if not (ROCK + FLOOR + PROP).contains(mark):
				found.append("no mark of a way is %s" % mark)
			elif absi(y - WIDE / 2) <= 1 and mark != FLOOR:
				found.append("the three middle rows are the way itself: floor")
	if weight <= 0.0:
		found.append("its weight is more than nothing")
	return found
