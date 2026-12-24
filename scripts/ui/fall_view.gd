class_name FallView
extends RefCounted
## What the player sees when a hunt ends. After a fall: who did it, what he got done, how close he was
## and what he keeps. After a win: what it came to, and what waits.

const DARK_TIME := 0.9
const DARKNESS := Color(0.07, 0.0, 0.01, 0.72)
const LAND := 0.22
## Seconds until the first row, between rows, and to count one up.
const FIRST_ROW := 0.8
const ROW_GAP := 0.3
const COUNT_TIME := 0.45
const ROW_HEIGHT := 34.0
const RED := Color(1.0, 0.42, 0.36)
const GOLD := Color(1.0, 0.8, 0.4)
const HEL := Color(0.6, 0.88, 1.0)
const STORY_HEIGHT := 28.0
const FALL_WORDS := "The hunt is over, and all you carried is lost.    R: back to the hall"
const WIN_WORDS := "Press any key to begin a new hunt"
const STIRS: Array[String] = ["Something stirs below the last map.", "Win again to find the way down."]
const HEL_STORY: Array[String] = [
	"The queen of the dead lies still, and her hall is quiet.",
	"The bracers grow cold on your arm. They have nothing left to hunt.",
	"But the dead do not stay down, and neither do you.",
]

var _title := ""
var _killer := ""
var _color := RED
## Lines between the title and the numbers.
var _story: Array[String] = []
var _closing := FALL_WORDS
## Each is [label, number, text after the number, color].
var _rows: Array[Array] = []
var _age := 0.0
var _rows_heard := 0


## A snapshot, because the fight goes on around the body.
func show(level: Level, killer: String) -> void:
	_age = 0.0
	_rows_heard = 0
	_color = RED
	_story = []
	_closing = FALL_WORDS
	_title = "You fell at %s" % Run.title(level.depth).to_lower()
	_killer = "" if killer == "" else "Slain by %s" % killer
	_rows = [["Kills", level.kills, "", Color.WHITE]]
	if level.best_streak >= StreakView.LEAST:
		_rows.append(["Longest streak", level.best_streak, "", KillStreak.color_of(level.best_streak)])
	if level.boss != null and level.awake.has(level.boss):
		# Never 0, because he is still standing. Divided first, or rounding can make it 101.
		_rows.append(["%s's health left" % level.boss.short_name, ceili(100.0 * (level.boss.health / level.boss.max_health)), "%", GOLD])
	_add_kept(level.player.inventory)


## The hunt is won: at the last stage, or `below` it where Hel fell. `hint` says that there is a below.
func show_win(inventory: Inventory, below: bool, hint: bool) -> void:
	_age = 0.0
	_rows_heard = 0
	_color = HEL if below else GOLD
	_title = "Hel has fallen" if below else "The hunt is won"
	_killer = "Helheim has no queen" if below else "The last of them lies still"
	_story = HEL_STORY if below else (STIRS if hint else [] as Array[String])
	_closing = WIN_WORDS
	_rows = [["Hunts won", inventory.records["wins"], "", GOLD], ["Hunts begun", inventory.records["runs"], "", Color.WHITE]]
	_add_kept(inventory)


func age() -> float:
	return _age


## What no end of a hunt takes from him.
func _add_kept(inventory: Inventory) -> void:
	_rows.append(["Souls kept", inventory.souls, "", Station.SOUL])
	_rows.append(["Renown kept", inventory.renown, "", Station.RUNE])


func update(delta: float) -> void:
	_age += delta
	while _rows_heard < _rows.size() and _age >= _row_start(_rows_heard):
		Sound.play(&"socket", 2.0, pow(2.0, _rows_heard * 3.0 / 12.0))
		_rows_heard += 1


func draw(canvas: CanvasItem, size: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(DARKNESS, DARKNESS.a * minf(1.0, _age / DARK_TIME)))
	var middle := Vector2(size.x / 2.0, size.y * 0.34)
	var landed := minf(1.0, _age / LAND)
	canvas.draw_set_transform(middle, 0.0, Vector2.ONE * lerpf(1.6, 1.0, landed * landed))
	_centered(canvas, _title, 0, 46, Color(_color, landed))
	canvas.draw_set_transform(middle)
	_centered(canvas, _killer, 36, 20, Color(1, 1, 1, 0.85 * smoothstep(LAND, LAND + 0.4, _age)))
	var words := Color(1, 1, 1, smoothstep(LAND, LAND + 0.4, _age))
	for i: int in _story.size():
		_centered(canvas, _story[i], 78.0 + i * STORY_HEIGHT, 18, Color(words, words.a * 0.9))
	var rows_at := 92.0 + (_story.size() * STORY_HEIGHT + 14.0 if not _story.is_empty() else 0.0)
	for i: int in _rows.size():
		_draw_row(canvas, _rows[i], rows_at + i * ROW_HEIGHT, _age - _row_start(i))
	# Early, so nobody has to wait for the numbers.
	_centered(canvas, _closing, rows_at + 24.0 + maxi(3, _rows.size()) * ROW_HEIGHT, 18, words)
	canvas.draw_set_transform(Vector2.ZERO)


## Label to the left of the middle, number to the right.
func _draw_row(canvas: CanvasItem, row: Array, y: float, age: float) -> void:
	if age < 0.0:
		return
	var alpha := minf(1.0, age / 0.15)
	var counted := roundi(float(row[1]) * ease(minf(1.0, age / COUNT_TIME), 0.4))
	TitleCard.draw_text(canvas, row[0], Vector2(-14.0 - TitleCard.width_of(row[0], 20), y), 20, Color(1, 1, 1, 0.7 * alpha), 5)
	TitleCard.draw_text(canvas, "%d%s" % [counted, row[2]], Vector2(14, y + 2), 26, Color(row[3], alpha), 6)


static func _row_start(index: int) -> float:
	return FIRST_ROW + index * ROW_GAP


static func _centered(canvas: CanvasItem, text: String, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(canvas, text, Vector2(-TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, 6)
