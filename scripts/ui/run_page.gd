class_name RunPage
extends RefCounted
## What is written over the end of a run. First nothing, while he is taken (see `LastScene`). Then a few words
## across a black band. Then the saga's book comes up under them, open at this hunt: on its left page how it
## ended, on its right what it came to. FallScreen lays the cards on it.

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
## The book, both halves, and how far under the top of the screen it lies at the least.
const BOOK := Vector2(980.0, 560.0)
const BOOK_TOP := 20.0
## What is under the book: the ways on.
const UNDER_BOOK := 106.0
## How dark the fight behind the book is: it is still seen.
const DIM := 0.62
const MOST_BARS := 4
const BAR_GAP := 20.0
const ICON := 30.0
const ROW := 28.0
## The card of who slew him, on the left page: its top under the page's, and how large it is of a card's face.
const SLAIN_TOP := 104.0
const SLAIN_SHARE := 0.98
## Those the hunt raised, in a row at the foot of the right page.
const FOUND_SHARE := 0.32
const FOUND_STEP := 86.0
const MOST_FOUND := 5
## A hunt still going is one loose page: its size, how it leans, how dark the fight behind it is, and how far
## under its top the rows of its menu begin.
const LEAF := Vector2(460.0, 636.0)
const LEAN := -0.022
const LEAF_DIM := 0.45
const MENU_TOP := 84.0
## How far the rag of its tear sticks out, and which of the book's leaves it is stained as.
const TEAR := 9.0
const LEAF_PAGE := 58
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
## The card of who slew him lies on the left page: the words make room for it.
var has_card := false
var _book := OpenBook.new()
var _leaf_art := BookArt.new()


## The last of the run is down.
func show_win(level: Level) -> void:
	_count(level)
	words = WIN_WORDS
	_color = Palette.GOLD.darkened(0.08)
	_horn = &"valkyrie_takes"
	_words_at = Valkyrie.DONE - EARLY
	_page_at = _words_at + STAND
	_killer = "The last of them lies still"
	_numbers[0] = ["Stages cleared", level.depth, "%d of %d" % [level.depth, StageNumbers.length], Palette.GOLD]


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
		["Stage reached", level.depth, "%d of %d" % [level.depth, StageNumbers.length], Palette.TEXT],
		["Time", -1, RunTally.clock(tally.seconds), Palette.TEXT],
		["Kills", tally.kills, str(tally.kills), Palette.TEXT],
		["Level", player.inventory.growth.level(), str(player.inventory.growth.level()), Palette.GOLD],
		["Souls earned", tally.souls, str(tally.souls), Palette.SOUL]]
	_carried = []
	for rune: Rune in player.inventory.bracer.sockets:
		if rune != null:
			_carried.append([ItemArt.draw_rune.bind(rune), rune.title])
	for spec: SkillSpec in player.casting.side_skills:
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


func _number_at(index: int) -> float:
	return RISE * 0.6 + index * 0.14


## How far the book has come up, 0 to 1.
func risen() -> float:
	return smoothstep(0.0, RISE, page_age())


## Where the book lies on a screen this large, as far up as it has come.
func book_rect(size: Vector2) -> Rect2:
	var top := maxf(BOOK_TOP, (size.y - BOOK.y - UNDER_BOOK) / 2.0)
	return Rect2((size.x - BOOK.x) / 2.0, top + pow(1.0 - risen(), 2.0) * size.y, BOOK.x, BOOK.y)


## Where the card of who slew him lies: its corner, and its share of a card's face.
func slain_place(size: Vector2) -> Vector3:
	var book := book_rect(size)
	var middle := book.position.x + BookArt.EDGE + (BOOK.x / 2.0 - BookArt.EDGE) / 2.0
	return Vector3(middle - DealtCard.FACE.x * SLAIN_SHARE / 2.0 + 6.0, book.position.y + BookArt.EDGE + SLAIN_TOP, SLAIN_SHARE)


## Where the card of what the hunt raised lies, by its place in the row.
func found_place(size: Vector2, index: int) -> Vector3:
	var book := book_rect(size)
	return Vector3(book.position.x + BOOK.x / 2.0 + 36.0 + index * FOUND_STEP, book.end.y - BookArt.EDGE - 16.0 - DealtCard.FACE.y * FOUND_SHARE, FOUND_SHARE)


## Whether those the hunt raised lie on the page yet, and how long they have.
func found_for() -> float:
	return page_age() - raised_at if raised_at >= 0.0 else -1.0


func draw(canvas: CanvasItem, size: Vector2) -> void:
	if _age < _words_at:
		return
	var said := _age - _words_at
	var up := risen()
	var seen := smoothstep(0.0, 0.7, said) if page_age() < 0.0 else 1.0
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Palette.faded(Palette.DARK, DIM * up + 0.25 * seen * (1.0 - up)))
	_draw_band(canvas, size, seen * (1.0 - up))
	# They never quite stand still: they come nearer all the while. As the book comes up they go: it says them too.
	if up < 1.0:
		var grown := 1.0 + 0.045 * minf(said / STAND, 1.0)
		var wide := RuneTitle.width_of(words, SIZE)
		var middle := Vector2(size.x / 2.0, size.y * 0.5)
		canvas.draw_set_transform(middle, 0.0, Vector2.ONE * grown)
		RuneTitle.carve(canvas, words, Vector2(-wide / 2.0, -SIZE / 2.0), SIZE, WEIGHT, _color, 1.0, seen * (1.0 - up))
		canvas.draw_set_transform(Vector2.ZERO)
		var named := smoothstep(0.7, 1.2, said) if page_age() < 0.0 else 1.0 - up
		_centered(canvas, _killer, size.x / 2.0, middle.y + SIZE * grown * 0.5 + 48.0, TypeScale.LEAD, Palette.faded(Palette.TEXT, named))
	if page_age() >= 0.0:
		_draw_book(canvas, size)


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


## The hunt as it stands, for a page that is there at once: nothing is counted up, nothing sounds.
func show_now(level: Level) -> void:
	_count(level)
	# He is still in it.
	_numbers[0][0] = "Stage"
	_age = _page_at + 60.0


## Where the rows of a menu begin on the loose page, which leans: the menu leans with it.
func menu_place(size: Vector2) -> Vector2:
	return size / 2.0 + Vector2(-LEAF.x / 2.0 + 44.0, -LEAF.y / 2.0 + MENU_TOP).rotated(LEAN)


## Where the loose page lies, before it leans.
func leaf_rect(size: Vector2) -> Rect2:
	return Rect2((size - LEAF) / 2.0, LEAF)


## A hunt still going, on one page torn out of the saga and held up over the fight, which is seen on both sides
## of it: its heading, room for a menu `menu_tall` high, then what the hunt has come to and what he carries.
func draw_paused(canvas: CanvasItem, size: Vector2, heading: String, menu_tall: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Palette.faded(Palette.DARK, LEAF_DIM))
	canvas.draw_set_transform(size / 2.0, LEAN)
	var leaf := Rect2(-LEAF / 2.0, LEAF)
	_draw_leaf(canvas, leaf, size / 2.0)
	var top := leaf.position.y
	var faint := Palette.faded(Palette.INK, 0.35)
	var ink := _inked(Palette.TEXT)
	_pen(canvas, heading, Vector2(-RuneTitle.width_of(heading, 26.0) / 2.0, top + 30.0), 26.0, ink, 3.2)
	var x := leaf.position.x + 38.0
	var end := leaf.end.x - 32.0
	canvas.draw_line(Vector2(x, top + 70.0), Vector2(end, top + 70.0), faint, 1.0, true)
	var y := top + MENU_TOP + menu_tall + 16.0
	canvas.draw_line(Vector2(x, y), Vector2(end, y), faint, 1.0, true)
	_pen(canvas, "THIS HUNT", Vector2(x, y + 14.0), 11.0, Palette.faded(ink, 0.9), 1.3)
	y = _draw_ledger(canvas, x, end, y + 54.0) + 20.0
	_pen(canvas, "YOU CARRY", Vector2(x, y - 12.0), 11.0, Palette.faded(ink, 0.9), 1.3)
	_draw_carried_named(canvas, Rect2(x, y + 10.0, end - x, leaf.end.y - 16.0 - y - 10.0), 3)
	canvas.draw_set_transform(Vector2.ZERO)


## One old leaf of the saga's own skin, stained and worn as the book's leaves are, torn out along its left side,
## folded once and since flattened.
func _draw_leaf(canvas: CanvasItem, leaf: Rect2, middle: Vector2) -> void:
	var torn := RandomNumberGenerator.new()
	torn.seed = 7
	# What was left of it along the tear: under the leaf, and ragged.
	var rag := PackedVector2Array([leaf.position + Vector2(TEAR + 4.0, 6.0), Vector2(leaf.position.x + TEAR + 4.0, leaf.end.y - 6.0)])
	var y := leaf.end.y - 10.0
	while y > leaf.position.y + 10.0:
		rag.append(Vector2(leaf.position.x + torn.randf_range(0.0, TEAR), y))
		y -= torn.randf_range(7.0, 16.0)
	var shadow := PackedVector2Array()
	for point: Vector2 in rag:
		shadow.append(point + Vector2(5.0, 8.0))
	canvas.draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.35))
	canvas.draw_colored_polygon(rag, Palette.PAGE.darkened(0.12))
	rag.append(rag[0])
	canvas.draw_polyline(rag, Palette.faded(Palette.INK, 0.45), 1.2, true)
	# The leaf itself is cut as a leaf of the book is, from where it was sewn in.
	_leaf_art.cut(Vector2(leaf.size.x - TEAR + BookArt.EDGE, leaf.size.y + BookArt.EDGE * 2.0))
	_leaf_art.draw_leaf(canvas, middle + (leaf.position + Vector2(TEAR, -BookArt.EDGE)).rotated(LEAN), 1.0, LEAF_PAGE, LEAN)
	canvas.draw_set_transform(middle, LEAN)
	# It was carried folded.
	var fold := leaf.position.y + leaf.size.y * 0.52
	canvas.draw_line(Vector2(leaf.position.x + TEAR + 2.0, fold), Vector2(leaf.end.x - 4.0, fold + 3.0), Palette.faded(Palette.INK, 0.13), 2.0, true)
	canvas.draw_line(Vector2(leaf.position.x + TEAR + 2.0, fold + 2.0), Vector2(leaf.end.x - 4.0, fold + 5.0), Color(1.0, 1.0, 1.0, 0.1), 1.0, true)


## The build, each thing with its name, in columns. What has no room is counted in the last place.
func _draw_carried_named(canvas: CanvasItem, room: Rect2, columns: int) -> void:
	if _carried.is_empty():
		_ink(canvas, "Nothing yet", room.position + Vector2(0.0, 16.0), TypeScale.BODY, Palette.faded(Palette.INK, 0.6))
		return
	var step := 30.0
	var gap := 10.0
	var rows := maxi(1, floori(room.size.y / step))
	var places := rows * columns
	var column := (room.size.x - gap * (columns - 1)) / columns
	for i: int in mini(_carried.size(), places):
		var at := room.position + Vector2((i % columns) * (column + gap), (i / columns) * step)
		if i == places - 1 and _carried.size() > places:
			_ink(canvas, "and %d more" % (_carried.size() - places + 1), at + Vector2(0.0, 18.0), TypeScale.SMALL, Palette.faded(Palette.INK, 0.7))
			break
		(_carried[i][0] as Callable).call(canvas, Rect2(at, Vector2(24.0, 24.0)))
		_ink(canvas, ChoiceCard.fit(_carried[i][1], TypeScale.SMALL, column - 30.0), at + Vector2(30.0, 17.0), TypeScale.SMALL, Palette.INK)


## The book's two halves where it lies. Returns the top of its fold.
func _open_book(canvas: CanvasItem, size: Vector2) -> Vector2:
	_book.rect = book_rect(size)
	var half := _book.half_size()
	_book.art.cut(half)
	var fold := _book.rect.position + Vector2(half.x, 0.0)
	_book.art.draw_half(canvas, fold, 1.0, Vector2.ZERO, OpenBook.BARE_PAGE + 3)
	_book.art.draw_half(canvas, fold, -1.0, Vector2.ZERO, OpenBook.BARE_PAGE + 2)
	return fold


func _draw_book(canvas: CanvasItem, size: Vector2) -> void:
	var fold := _open_book(canvas, size)
	var half := _book.half_size()
	var top := _book.rect.position.y + BookArt.EDGE
	var foot := _book.rect.end.y - BookArt.EDGE
	var faint := Palette.faded(Palette.INK, 0.35)
	# The left page: how it ended.
	var left := _book.rect.position.x + BookArt.EDGE + (half.x - BookArt.EDGE) / 2.0
	var room := half.x - BookArt.EDGE - 60.0
	var tall := minf(26.0, 26.0 * room / RuneTitle.width_of(words, 26.0))
	_pen(canvas, words, Vector2(left + 6.0 - RuneTitle.width_of(words, tall) / 2.0, top + 16.0), tall, Palette.inked(_color, Palette.PAGE), 3.2 * tall / 26.0)
	canvas.draw_line(Vector2(left - 150.0, top + 56.0), Vector2(left + 162.0, top + 56.0), faint, 1.0, true)
	# With no card to show, the words say it larger, in the middle of the page.
	_ink_mid(canvas, _killer, left + 6.0, top + 82.0 if has_card else top + 180.0, TypeScale.LIST if has_card else TypeScale.LEAD, _inked(Palette.TEXT))
	if _close != "":
		_ink_mid(canvas, _close, left + 6.0, foot - 64.0, TypeScale.SMALL, Palette.inked(Palette.GOLD, Palette.PAGE))
	_draw_carried(canvas, left + 6.0, foot - 44.0, room)
	# The right page: the hunt in a ledger.
	var right := fold.x + (half.x - BookArt.EDGE) / 2.0
	var heading := "THIS HUNT"
	_pen(canvas, heading, Vector2(right - RuneTitle.width_of(heading, 15.0) / 2.0, top + 13.0), 15.0, _inked(Palette.TEXT))
	canvas.draw_line(Vector2(right - 110.0, top + 36.0), Vector2(right + 110.0, top + 36.0), faint, 1.0, true)
	var x := fold.x + 34.0
	var end := _book.rect.end.x - BookArt.EDGE - 30.0
	var y := _draw_ledger(canvas, x, end, top + 70.0)
	var rest := smoothstep(0.75, 1.05, page_age())
	if rest <= 0.0:
		return
	y += 26.0
	var column := (end - x - 24.0) / 2.0
	_draw_bars(canvas, "DAMAGE YOU DID", _dealt, Vector2(x, y), column, rest)
	_draw_bars(canvas, "WHAT HURT YOU", _hurt, Vector2(x + column + 24.0, y), column, rest)
	if not raised.is_empty() and raised_at >= 0.0:
		var seen := clampf(found_for() / 0.4, 0.0, 1.0)
		var said := "FOUND THIS HUNT" if raised.size() <= MOST_FOUND else "FOUND THIS HUNT: %d" % raised.size()
		_pen(canvas, said, Vector2(x, found_place(size, 0).y - 26.0), 11.0, Palette.faded(_inked(Palette.TEXT), seen * 0.9), 1.3)


## The hunt's numbers, one under another from `x` to `end`. Returns where the next line would stand.
func _draw_ledger(canvas: CanvasItem, x: float, end: float, y: float) -> float:
	for i: int in _numbers.size():
		var number: Array = _numbers[i]
		var since := page_age() - _number_at(i)
		var seen := clampf(since / 0.15, 0.0, 1.0)
		var counting := clampf(since / COUNT_TIME, 0.0, 1.0)
		var text: String = number[2] if counting >= 1.0 or number[1] < 0 else str(roundi(number[1] * ease(counting, 0.4)))
		# The last is what he keeps of it: boxed, and larger.
		var kept := i == _numbers.size() - 1
		var font_size := TypeScale.HEADING if kept else TypeScale.LEAD
		var color := Palette.faded(_inked(number[3]), seen * 0.9)
		if kept:
			y += 10.0
			var box := Rect2(x - 8.0, y - 27.0, end - x + 16.0, 40.0)
			canvas.draw_rect(box, Palette.faded(Palette.INK, 0.07 * seen))
			canvas.draw_rect(box, Palette.faded(Palette.INK, 0.35 * seen), false, 1.0)
		_ink(canvas, number[0], Vector2(x, y), TypeScale.LIST, Palette.faded(_inked(Palette.TEXT), seen * 0.9))
		var wide := TitleCard.width_of(text, font_size)
		_ink(canvas, text, Vector2(end - wide, y + (4.0 if kept else 0.0)), font_size, color)
		if not kept:
			var from := x + TitleCard.width_of(number[0], TypeScale.LIST) + 10.0
			canvas.draw_dashed_line(Vector2(from, y - 4.0), Vector2(end - wide - 10.0, y - 4.0), Palette.faded(Palette.INK, 0.35 * seen), 1.0, 3.0)
		y += ROW
	return y


## The build in pictures, in a row at the foot of the left page.
func _draw_carried(canvas: CanvasItem, middle: float, top: float, room: float) -> void:
	var seen := smoothstep(0.75, 1.05, page_age())
	if _carried.is_empty() or seen <= 0.0:
		return
	var step := minf(ICON + 8.0, room / _carried.size())
	var side := minf(ICON, step - 4.0)
	var from := middle - step * _carried.size() / 2.0
	for i: int in _carried.size():
		if seen > (i + 1.0) / (_carried.size() + 1.0) * 0.8:
			(_carried[i][0] as Callable).call(canvas, Rect2(from + step * i + (step - side) / 2.0, top, side, side))


func _draw_bars(canvas: CanvasItem, heading: String, bars: Array[Array], at: Vector2, wide: float, seen: float) -> void:
	var ink := Palette.faded(_inked(Palette.TEXT), seen * 0.9)
	_pen(canvas, heading, at + Vector2(0.0, -12.0), 11.0, ink, 1.3)
	if bars.is_empty():
		_ink(canvas, "Nothing", at + Vector2(0.0, 22.0), TypeScale.BODY, Palette.faded(Palette.INK, 0.6 * seen))
		return
	var most: float = bars[0][2]
	for i: int in bars.size():
		var bar: Array = bars[i]
		var y := at.y + 22.0 + i * BAR_GAP
		var grown := ease(clampf((page_age() - 0.9 - i * 0.07) / 0.5, 0.0, 1.0), 0.3)
		var amount := str(roundi(float(bar[2]) * grown))
		var counted := TitleCard.width_of(amount, TypeScale.SMALL)
		_ink(canvas, ChoiceCard.fit(bar[1], TypeScale.SMALL, wide - counted - 8.0), Vector2(at.x, y), TypeScale.SMALL, ink)
		_ink(canvas, amount, Vector2(at.x + wide - counted, y), TypeScale.SMALL, ink)
		canvas.draw_rect(Rect2(at.x, y + 3.0, wide, 3.0), Palette.faded(Palette.INK, 0.12 * seen))
		canvas.draw_rect(Rect2(at.x, y + 3.0, wide * float(bar[2]) / most * grown, 3.0), Palette.faded(Palette.inked(bar[3], Palette.PAGE), seen))


## A colour of the screens as ink on the page: plain words are ink itself, the rest keep their hue.
static func _inked(color: Color) -> Color:
	return Palette.INK if color == Palette.TEXT or color == Palette.QUIET else Palette.inked(color, Palette.PAGE)


## Letters drawn with a pen, as the book's own headings are.
static func _pen(canvas: CanvasItem, said: String, at: Vector2, tall: float, ink: Color, wide := 1.6) -> void:
	for stroke: PackedVector2Array in RuneTitle.strokes_of(said, at, tall):
		if stroke.size() >= 2:
			canvas.draw_polyline(stroke, ink, wide, true)


static func _ink(canvas: CanvasItem, text: String, at: Vector2, font_size: int, color: Color) -> void:
	canvas.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _ink_mid(canvas: CanvasItem, text: String, middle: float, y: float, font_size: int, color: Color) -> void:
	_ink(canvas, text, Vector2(middle - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color)


static func _centered(canvas: CanvasItem, text: String, middle: float, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(canvas, text, Vector2(middle - TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, TypeScale.outline_of(font_size))
