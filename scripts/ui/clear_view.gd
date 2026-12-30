class_name ClearView
extends RefCounted
## What the stage came to, counted up at the side once its boss is down. It stays until he leaves.

## Seconds until the heading, so the boss's own words come first.
const WAIT := 1.4
const ROW_GAP := 0.3
const COUNT_TIME := 0.45
const ROW_HEIGHT := 28.0
const WIDTH := 230.0
const GOLD := Palette.GOLD

var _title := ""
## Each is [label, number, whether the number is seconds].
var _rows: Array[Array] = []
## Negative while there is nothing to show.
var _age := -1.0
var _rows_heard := 0
## Under the rows: what is still on the map. Gold once there is nothing.
var _left := ""
var _swept := false
var _swept_at := 0.0


func show(level: Level, seconds: float) -> void:
	_age = 0.0
	_rows_heard = 0
	_swept = false
	_left = ""
	_title = "Stage %d cleared" % level.depth
	_rows = [["Kills", level.kills, false], ["Time", maxi(1, int(seconds)), true]]


## Label and number of every row, as they end.
func rows() -> Array:
	return _rows.map(func(row: Array) -> Array: return [row[0], row[1]])


## The last row tells what he walked past, or that there was nothing.
func leave(enemies: int, ambushes: int) -> void:
	if not is_shown() or _swept:
		return
	_left = "%d left behind" % enemies if ambushes == 0 else "%d left, %d ambush%s" % [enemies, ambushes, "" if ambushes == 1 else "es"]


func sweep() -> void:
	_swept = true
	_swept_at = _age
	_left = "Map swept"
	Sound.play(&"streak", -2.0, 2.0)


func is_swept() -> bool:
	return _swept


func clear() -> void:
	_swept = false
	_left = ""
	_age = -1.0


func is_shown() -> bool:
	return _age >= 0.0


func update(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	while _rows_heard < _rows.size() and _age >= _row_start(_rows_heard):
		Sound.play(&"socket", 2.0, pow(2.0, _rows_heard * 3.0 / 12.0))
		_rows_heard += 1


## `corner` is the top right of the list.
func draw(canvas: CanvasItem, corner: Vector2) -> void:
	if _age < WAIT:
		return
	var shown := minf(1.0, (_age - WAIT) / 0.25)
	var left := corner.x - WIDTH
	canvas.draw_rect(Rect2(left - 14.0, corner.y - 26.0, WIDTH + 28.0, 44.0 + (_rows.size() + 1) * ROW_HEIGHT), Color(Palette.DARK, 0.55 * shown))
	TitleCard.draw_text(canvas, _title, Vector2(left, corner.y), TypeScale.LEAD, Color(GOLD, shown), 5)
	for i: int in _rows.size():
		var age := _age - _row_start(i)
		if age < 0.0:
			continue
		var row := _rows[i]
		var alpha := minf(1.0, age / 0.15)
		var counted := roundi(float(row[1]) * ease(minf(1.0, age / COUNT_TIME), 0.4))
		var number := "%d:%02d" % [counted / 60, counted % 60] if row[2] else str(counted)
		var y := corner.y + 32.0 + i * ROW_HEIGHT
		TitleCard.draw_text(canvas, row[0], Vector2(left, y), TypeScale.LIST, Color(Palette.QUIET, alpha), 4)
		TitleCard.draw_text(canvas, number, Vector2(corner.x - TitleCard.width_of(number, TypeScale.LEAD), y + 1), TypeScale.LEAD, Color(Palette.TEXT, alpha), 5)
	if _left != "" and _age >= _row_start(_rows.size()):
		var y := corner.y + 32.0 + _rows.size() * ROW_HEIGHT
		var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - (_age - _swept_at) / 0.3) if _swept else 1.0
		TitleCard.draw_text(canvas, _left, Vector2(left, y), roundi(TypeScale.LIST * pop), Color(GOLD, 1.0) if _swept else Palette.QUIET, 4)


static func _row_start(index: int) -> float:
	return WAIT + 0.35 + index * ROW_GAP
