class_name RunPage
extends RefCounted
## What is written over the end of a run. First nothing, while he is taken (see `LastScene`). Then a few words
## across a black band. Then they rise to the top, and under them stands what his run came to.

const FALL_WORDS := "HEL TAKES YOU"
const WIN_WORDS := "VALHALLA AWAITS"
## The words come a little before the scene is over, and stand so long.
const EARLY := 0.12
const STAND := 2.1
const RISE := 0.45
## A key takes him on to the page, but not in the first moment: he was still fighting.
const DEAF := 0.8
const SIZE := 78.0
const WEIGHT := 11.0
const BAND := 210.0
## On the page the words are this much smaller, and stand here.
const SMALL := 0.5
const TOP := 62.0
const COUNT_TIME := 0.6
const WIDE := 1040.0
const MOST_BARS := 5
const BAR_GAP := 34.0
const ICON := 48.0
const RED := Palette.DANGER
## A boss with no more than this share of his health left was nearly down, and the page says so.
const NEAR := 0.25

var words := FALL_WORDS
var _color := RED.darkened(0.12)
var _horn := &"hel_takes"
## Real seconds from the end of the fight.
var _words_at := HelsHands.DONE - EARLY
var _page_at := _words_at + STAND
var _age := 0.0
var _killer := ""
var _close := ""
## Each is [label, number or -1, what is written once it is counted, color].
var _numbers: Array[Array] = []
## What he carried: each is [what draws it at a place, its name].
var _carried: Array[Array] = []
## Each is [picture's drawer or null, name, amount].
var _dealt: Array[Array] = []
var _hurt: Array[Array] = []
var _told := 0
## What the hunt raised in his collection, in words, and the age of the page when they were shown to him one by
## one: they stand on the page from then. Under 0 while they have not been.
var raised: Array[String] = []
var raised_at := -1.0


## The last of the run is down.
func show_win(level: Level) -> void:
	_count(level)
	words = WIN_WORDS
	_color = Palette.GOLD.darkened(0.08)
	_horn = &"valkyrie_takes"
	_words_at = Valkyrie.DONE - EARLY
	_page_at = _words_at + STAND
	_killer = "The last of them lies still"
	_numbers[0] = ["Stages cleared", level.depth, "%d of %d" % [level.depth, Bare.length], Palette.GOLD]


func show_fall(level: Level, killer: String) -> void:
	_count(level)
	_killer = "" if killer == "" else "Slain by %s" % killer
	if level.boss != null and level.awake.has(level.boss):
		_close = near_words(level.boss.short_name, level.boss.health / level.boss.max_health)


## How near he came to felling the boss who stands. "" when he was not near.
static func near_words(boss_name: String, left: float) -> String:
	if left <= 0.0 or left > NEAR:
		return ""
	return ("So close: %s had %d%% of his health left." if left > 0.1 else "A blow or two more: %s had %d%% of his health left.") % [boss_name, ceili(left * 100.0)]


## A snapshot, because the fight goes on around him.
func _count(level: Level) -> void:
	var player := level.player
	var tally := player.tally
	_close = ""
	_numbers = [
		["Stage reached", level.depth, "%d of %d" % [level.depth, Bare.length], Palette.TEXT],
		["Time", -1, RunTally.clock(tally.seconds), Palette.TEXT],
		["Kills", tally.kills, str(tally.kills), Palette.TEXT],
		["Level", player.inventory.growth.level(), str(player.inventory.growth.level()), Palette.GOLD],
		["Souls earned", tally.souls, str(tally.souls), Palette.SOUL],
		["Renown earned", tally.renown, str(tally.renown), Palette.RENOWN]]
	_carried = []
	for rune: Rune in player.inventory.bracer.sockets:
		if rune != null:
			_carried.append([ItemArt.draw_rune.bind(rune), rune.title])
	for spec: SkillSpec in player.side_skills:
		_carried.append([ItemArt.draw_rune.bind(spec.rune), spec.rune.title])
	for id: StringName in player.inventory.artifacts.held:
		_carried.append([ItemArt.draw_artifact.bind(id), Artifacts.title(id)])
	_dealt = []
	for id: StringName in RunTally.ranked(tally.dealt, MOST_BARS):
		var rune := RuneLibrary.find(id) if id != RunTally.NO_HAND else null
		_dealt.append([ItemArt.draw_rune.bind(rune) if rune != null else Callable(), rune.title if rune != null else "Traps and the rest", tally.dealt[id], rune.color if rune != null else Palette.QUIET])
	_hurt = []
	for whose: String in RunTally.ranked(tally.hurt, MOST_BARS):
		_hurt.append([Callable(), RunTally.plain_name(whose), tally.hurt[whose], RED])


func age() -> float:
	return _age


## Seconds the page itself has been up, under 0 while it has not.
func page_age() -> float:
	return _age - _page_at


## On to the page at once. False while it is too early, or it is there already.
func skip() -> bool:
	if _age < DEAF or _age >= _page_at:
		return false
	_age = _page_at
	return true


func update(delta: float) -> void:
	_age += delta
	if _told == 0 and _age >= _words_at:
		_told = 1
		if _age < _page_at:
			Sound.play(_horn)
	if _told == 1 and _age >= _page_at:
		_told = 2
		Sound.hush(false)
	# One knock for each number.
	while _told >= 2 and _told < 2 + _numbers.size() and page_age() >= _number_at(_told - 2):
		Sound.play(&"socket", 2.0, pow(2.0, (_told - 2) * 3.0 / 12.0))
		_told += 1


func draw(canvas: CanvasItem, size: Vector2) -> void:
	if _age < _words_at:
		return
	var said := _age - _words_at
	var risen := smoothstep(0.0, RISE, page_age())
	var seen := smoothstep(0.0, 0.7, said) if page_age() < 0.0 else 1.0
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Palette.faded(Palette.DARK, 0.9 * risen + 0.25 * seen * (1.0 - risen)))
	_draw_band(canvas, size, seen * (1.0 - risen))
	# They never quite stand still: they come nearer all the while.
	var grown := lerpf(1.0 + 0.045 * minf(said / STAND, 1.0), SMALL, risen)
	var wide := RuneTitle.width_of(words, SIZE)
	var middle := Vector2(size.x / 2.0, lerpf(size.y * 0.5, TOP, risen))
	canvas.draw_set_transform(middle, 0.0, Vector2.ONE * grown)
	RuneTitle.carve(canvas, words, Vector2(-wide / 2.0, -SIZE / 2.0), SIZE, WEIGHT, _color, 1.0, seen)
	canvas.draw_set_transform(Vector2.ZERO)
	var named := smoothstep(0.7, 1.2, said) if page_age() < 0.0 else 1.0
	var under := middle.y + SIZE * grown * 0.5 + lerpf(48.0, 34.0, risen)
	_centered(canvas, _killer, size.x / 2.0, under, TypeScale.LEAD, Palette.faded(Palette.TEXT, named))
	if page_age() < 0.0:
		return
	if _close != "":
		_centered(canvas, _close, size.x / 2.0, under + 28.0, TypeScale.LIST, Palette.faded(Palette.GOLD, risen))
	_draw_page(canvas, size)


## Black across the whole screen, soft along its top and its bottom.
func _draw_band(canvas: CanvasItem, size: Vector2, seen: float) -> void:
	if seen <= 0.0:
		return
	var steps := [0.0, 0.3, 0.7, 1.0]
	var darks := [0.0, 0.88, 0.88, 0.0]
	for i: int in 3:
		var top: float = size.y / 2.0 + (steps[i] - 0.5) * BAND * 1.5
		var bottom: float = size.y / 2.0 + (steps[i + 1] - 0.5) * BAND * 1.5
		var from := Palette.faded(Palette.DARK, darks[i] * seen)
		var to := Palette.faded(Palette.DARK, darks[i + 1] * seen)
		canvas.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, bottom), Vector2(0, bottom)]), PackedColorArray([from, from, to, to]))


func _number_at(index: int) -> float:
	return RISE * 0.6 + index * 0.14


func _draw_page(canvas: CanvasItem, size: Vector2) -> void:
	var left := (size.x - WIDE) / 2.0
	var row := 206.0
	for i: int in _numbers.size():
		var since := page_age() - _number_at(i)
		var seen := clampf(since / 0.15, 0.0, 1.0)
		var at := left + WIDE * (i + 0.5) / _numbers.size()
		var number: Array = _numbers[i]
		var counting := clampf(since / COUNT_TIME, 0.0, 1.0)
		var text: String = number[2] if counting >= 1.0 or number[1] < 0 else str(roundi(number[1] * ease(counting, 0.4)))
		_centered(canvas, text, at, row, TypeScale.BANNER, Palette.faded(number[3], seen))
		_centered(canvas, number[0], at, row + 26.0, TypeScale.BODY, Palette.faded(Palette.QUIET, seen))
	var rest := smoothstep(0.75, 1.05, page_age())
	if rest <= 0.0:
		return
	_draw_carried(canvas, left, 268.0, rest)
	var half := (WIDE - 40.0) / 2.0
	# What the hunt raised has a line of its own, and the bars step down for it.
	var bars := 416.0
	if not raised.is_empty() and raised_at >= 0.0:
		bars += 26.0
		var seen := clampf((page_age() - raised_at) / 0.4, 0.0, 1.0)
		var line := "Raised in your collection:   " + "   ·   ".join(raised)
		if TitleCard.width_of(line, TypeScale.BODY) > WIDE:
			line = "Raised in your collection:   %d cards" % raised.size()
		_centered(canvas, line, size.x / 2.0, 412.0, TypeScale.BODY, Palette.faded(Palette.GOLD, seen))
	_draw_bars(canvas, "Damage you did", _dealt, Vector2(left, bars), half, rest)
	_draw_bars(canvas, "What hurt you", _hurt, Vector2(left + half + 40.0, bars), half, rest)


## The build in pictures, each with its name under it. When there are many the names go, and the pictures stay.
func _draw_carried(canvas: CanvasItem, left: float, top: float, seen: float) -> void:
	_heading(canvas, "What you carried", Vector2(left, top), WIDE, seen)
	if _carried.is_empty():
		return
	var step := minf(116.0, WIDE / _carried.size())
	var side := minf(ICON, step - 6.0)
	canvas.draw_set_transform(Vector2.ZERO)
	for i: int in _carried.size():
		var middle := left + step * (i + 0.5)
		if seen > (i + 1.0) / (_carried.size() + 1.0) * 0.8:
			(_carried[i][0] as Callable).call(canvas, Rect2(middle - side / 2.0, top + 18.0, side, side))
			if step >= 80.0:
				_named(canvas, _carried[i][1], middle, top + 18.0 + side + 18.0, step - 6.0, seen)


## A name in at most two lines, no wider than its place.
func _named(canvas: CanvasItem, text: String, middle: float, y: float, room: float, seen: float) -> void:
	var lines: PackedStringArray = [""]
	for word: String in text.split(" "):
		var longer := word if lines[-1] == "" else "%s %s" % [lines[-1], word]
		if lines[-1] != "" and TitleCard.width_of(longer, TypeScale.SMALL) > room and lines.size() < 2:
			lines.append(word)
		else:
			lines[-1] = longer
	for i: int in lines.size():
		_centered(canvas, lines[i], middle, y + i * 16.0, TypeScale.SMALL, Palette.faded(Palette.TEXT, seen))


func _draw_bars(canvas: CanvasItem, heading: String, bars: Array[Array], at: Vector2, wide: float, seen: float) -> void:
	_heading(canvas, heading, at, wide, seen)
	if bars.is_empty():
		TitleCard.draw_text(canvas, "Nothing", at + Vector2(0, 34), TypeScale.BODY, Palette.faded(Palette.QUIET, seen), TypeScale.OUTLINE_SMALL)
		return
	var most: float = bars[0][2]
	for i: int in bars.size():
		var bar: Array = bars[i]
		var y := at.y + 14.0 + i * BAR_GAP
		var x := at.x
		if (bar[0] as Callable).is_valid():
			(bar[0] as Callable).call(canvas, Rect2(x, y, 26, 26))
			x += 34.0
		var grown := ease(clampf((page_age() - 0.9 - i * 0.07) / 0.5, 0.0, 1.0), 0.3)
		var room := at.x + wide - x
		canvas.draw_rect(Rect2(x, y + 20.0, room, 5.0), Palette.faded(Palette.PANEL, seen))
		canvas.draw_rect(Rect2(x, y + 20.0, room * float(bar[2]) / most * grown, 5.0), Palette.faded(bar[3], seen))
		TitleCard.draw_text(canvas, bar[1], Vector2(x, y + 14.0), TypeScale.BODY, Palette.faded(Palette.TEXT, seen), TypeScale.OUTLINE_SMALL)
		var amount := str(roundi(float(bar[2]) * grown))
		TitleCard.draw_text(canvas, amount, Vector2(at.x + wide - TitleCard.width_of(amount, TypeScale.BODY), y + 14.0), TypeScale.BODY, Palette.faded(Palette.TEXT, seen), TypeScale.OUTLINE_SMALL)


func _heading(canvas: CanvasItem, text: String, at: Vector2, wide: float, seen: float) -> void:
	TitleCard.draw_text(canvas, text, at, TypeScale.BODY, Palette.faded(Palette.ICE, seen), TypeScale.OUTLINE_SMALL)
	canvas.draw_line(at + Vector2(0, 7), at + Vector2(wide, 7), Palette.faded(Palette.BORDER, 0.7 * seen), 1.0)


static func _centered(canvas: CanvasItem, text: String, middle: float, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(canvas, text, Vector2(middle - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, TypeScale.outline_of(font_size))
