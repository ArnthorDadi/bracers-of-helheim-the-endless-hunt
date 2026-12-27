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
## A darker strip behind the numbers: the hunter lies or stands right where they are counted.
## Dark enough that his body, which lies in the middle of the screen where the camera left it, does not show through the numbers.
const BAND := Palette.SHADE
const RED := Palette.DANGER
const GOLD := Palette.GOLD
const HEL := Color(0.6, 0.88, 1.0)
const STORY_HEIGHT := 28.0
const NOTE_HEIGHT := 26.0
## Of the lines that say what waits at home.
const NEXT := Color(0.62, 0.95, 0.75)
## Room under the last line, for the buttons of the screen that shows this.
const FOOT := 104.0
## The least room over the title's line.
const TITLE_ROOM := 48.0
const FALL_WORDS := "All you carried is lost."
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
var _closing := ""
## What is within reach at home, and the gifts of this hunt: lines under the numbers.
var _next: Array[String] = []
var _gifts := ""
var _relics := ""
## Who he met on the way in this hunt, in one line. "" when nobody.
var _met := ""
## What his fall leaves behind for the next hunt, "" on a win or with no gift to keep.
var _cairn := ""
var _inventory: Inventory
## The row that counts cleared stages, until it is known whether that is a record. -1 when there is none.
var _stages_row := -1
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
	if level.boss != null and level.awake.has(level.boss):
		var near := near_words(level.boss.short_name, level.boss.health / level.boss.max_health)
		if near != "":
			_story = [near]
	var lesson := lesson_words(level.player.harm, Draugr.tips_heard)
	if lesson != "":
		_story.append(lesson)
	_closing = FALL_WORDS
	_title = "You fell at %s" % Run.title(level.depth).to_lower()
	_killer = slain_words(killer, level.player.harm)
	_rows = [["Kills", level.kills, "", Color.WHITE]]
	# What the hunt's kills made of him, lost with the rest.
	if level.player.inventory.growth.level() > 1:
		_rows.append(["Level reached", level.player.inventory.growth.level(), "", GOLD])
	if level.best_streak >= StreakView.LEAST:
		_rows.append(["Longest streak", level.best_streak, "", KillStreak.color_of(level.best_streak)])
	if level.boss != null and level.awake.has(level.boss):
		# Never 0, because he is still standing. Divided first, or rounding can make it 101.
		_rows.append(["%s's health left" % level.boss.short_name, ceili(100.0 * (level.boss.health / level.boss.max_health)), "%", GOLD])
	if not Run.is_depths(level.depth):
		_stages_row = _rows.size()
		_rows.append(["Stages cleared", level.depth - 1, "", Color.WHITE])
	if Bare.on:
		_clear_notes()
		_closing = ""
		return
	_add_kept(level.player.inventory)
	if not level.player.inventory.oaths.is_empty():
		_rows.append(broken_row(level.player.inventory))
	_gifts = gifts_text("Gifts lost", level.player.inventory.blessings.taken)
	_relics = artifacts_text("Artifacts lost", level.player.inventory.artifacts.held)
	_met = met_text(level.player.inventory.road)
	_cairn = cairn_text(level.player.inventory, level.depth)


## A bare run has nothing to keep or lose, so nothing is said of it.
func _clear_notes() -> void:
	_stages_row = -1
	_next = []
	_gifts = ""
	_relics = ""
	_met = ""
	_cairn = ""


## The last boss of a bare run is down. `seconds` is the whole run's fighting.
func show_bare_win(level: Level, seconds: float) -> void:
	_age = 0.0
	_rows_heard = 0
	_color = GOLD
	_title = "The run is won"
	_killer = "%d:%02d of fighting" % [int(seconds) / 60, int(seconds) % 60]
	_story = []
	_rows = [["Stages cleared", Bare.length, "", Color.WHITE], ["Lowest health on the last", ceili(level.player.lowest * 100.0), "%", Color.WHITE]]
	_clear_notes()
	_closing = "Press any key to fight again"


## What his fall leaves for the hunts to come: "Your cairn on stage 4 keeps Tyr's Edge for you". "" when he held no plain gift.
static func cairn_text(inventory: Inventory, stage: int) -> String:
	var left := inventory.cairn_for(stage)
	return "" if left.is_empty() else "Your cairn on stage %d keeps %s for you" % [left[0], Blessings.title(left[1])]


## A boss left under this share of his health when the hunter fell was nearly beaten.
const NEAR := 0.25


## What a fall says when the boss was nearly down: the pull to try again. "" when he was not close.
static func near_words(boss_name: String, left: float) -> String:
	if left <= 0.0 or left > NEAR:
		return ""
	return "So close: %s had %d%% of his health left." % [boss_name, ceili(left * 100.0)] if left > 0.1 else "A blow or two more: %s had %d%% of his health left." % [boss_name, ceili(left * 100.0)]


## The first key of an action, as it is written on the key.
static func key_of(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			return OS.get_keycode_string(key.physical_keycode if key.keycode == KEY_NONE else key.keycode)
	return "?"


## What to do about the kind that hurt him most this hunt, in the words the game first told it in. Empty when
## that one has no such words (a plain draugr, a boss).
static func lesson_words(harm: Dictionary[String, float], tips: Dictionary[String, String]) -> String:
	var worst := ""
	for attacker: String in harm:
		if worst == "" or harm[attacker] > harm[worst]:
			worst = attacker
	return tips.get(worst, "")


## Who struck last, and who hurt him most over the whole hunt, which is often someone else: so a fall teaches.
static func slain_words(killer: String, harm: Dictionary[String, float]) -> String:
	var worst := ""
	for attacker: String in harm:
		if worst == "" or harm[attacker] > harm[worst]:
			worst = attacker
	var slain := "" if killer == "" else "Slain by %s" % killer
	if worst == "":
		return slain
	var took := "%d%% of your health" % roundi(harm[worst] * 100.0)
	if worst == killer:
		return "%s, who hurt you most this hunt: %s" % [slain, took]
	# A boss by his name alone: the line is long.
	var most := "hurt most by %s: %s" % [worst.get_slice(",", 0), took]
	return most[0].to_upper() + most.substr(1) if slain == "" else "%s   ·   %s" % [slain, most]


## The oaths that fell with him, and the renown they would have paid.
static func broken_row(inventory: Inventory) -> Array:
	# Past three names the row would run off the screen.
	var which := "" if inventory.oaths.size() > 3 else "%s: " % Oaths.names(inventory.oaths)
	return ["Oaths broken", inventory.oaths.size(), "  %s%d renown lost" % [which, Oaths.renown(inventory.oaths)], RED]


## The oaths he kept through the hunt, and what they paid.
static func oath_row(inventory: Inventory) -> Array:
	var best := "  the most yet" if inventory.oaths_kept >= inventory.most_oaths and inventory.oaths_kept < Oaths.ALL.size() else ("  every oath" if inventory.oaths_kept == Oaths.ALL.size() else "")
	return ["Oaths kept", inventory.oaths_kept, " of %d   +%d renown%s" % [Oaths.ALL.size(), inventory.oath_renown, best], GOLD]


## Which end boss fell, and how many of them have: the reason to take another door next time.
static func trophy_row(inventory: Inventory) -> Array:
	var slain := inventory.trophies.filter(func(times: int) -> bool: return times > 0).size()
	# The name without the byname: the row is short.
	var fallen: String = Level.END_TITLES[inventory.last_trophy].get_slice(",", 0)
	var times := inventory.trophies[inventory.last_trophy]
	var note := "%s, %d times now" % [fallen, times]
	if inventory.trophy_is_new and inventory.trophy_is_cursed:
		note = "%s's first fall, cursed: +%d renown" % [fallen, Inventory.TROPHY_RENOWN + Inventory.CURSED_RENOWN]
	elif inventory.trophy_is_new:
		note = "%s's first fall: +%d renown" % [fallen, Inventory.TROPHY_RENOWN]
	elif inventory.trophy_is_cursed:
		note = "%s slain cursed: +%d renown" % [fallen, Inventory.CURSED_RENOWN]
	return ["End bosses slain", slain, " of %d   %s" % [inventory.trophies.size(), note], GOLD]


## The hunt is won: at the last stage, or `below` it where Hel fell. `hint` says that there is a below.
## `reached` is the level the won hunt ended on: by now a new hunt has begun and his own is 1 again.
func show_win(inventory: Inventory, below: bool, hint: bool, gifts: Array[int] = [], road: Dictionary[int, int] = {}, reached := 1, relics: Array[StringName] = []) -> void:
	_age = 0.0
	_rows_heard = 0
	_color = HEL if below else GOLD
	_title = "Hel has fallen" if below else "The hunt is won"
	_killer = "Helheim has no queen" if below else "The last of them lies still"
	var no_story: Array[String] = []
	_story = HEL_STORY if below else (STIRS if hint else no_story)
	_closing = WIN_WORDS
	_rows = [["Hunts won", inventory.records["wins"], "", GOLD], ["Hunts begun", inventory.records["runs"], "", Color.WHITE]]
	if reached > 1:
		_rows.append(["Level reached", reached, "", GOLD])
	_add_kept(inventory)
	if not below and inventory.last_trophy >= 0:
		_rows.append(trophy_row(inventory))
	if not below and inventory.oaths_kept > 0:
		_rows.append(oath_row(inventory))
	_stages_row = -1
	_gifts = gifts_text("Gifts carried", gifts)
	# Set every time, or a win would still show what an earlier fall lost.
	_relics = artifacts_text("Artifacts carried", relics)
	_met = met_text(road)
	_cairn = ""


func age() -> float:
	return _age


## What no end of a hunt takes from him.
func _add_kept(inventory: Inventory) -> void:
	_rows.append(["Souls kept", inventory.souls, "", Station.SOUL, &"soul"])
	_rows.append(["Renown kept", inventory.renown, "", Station.RUNE, &"renown"])
	_inventory = inventory
	_next = next_steps(inventory)


## What his souls and renown can buy at home, or how far off the cheapest thing is. A reason to go again.
static func next_steps(inventory: Inventory) -> Array[String]:
	var steps: Array[String] = []
	var cheapest: Rune = null
	for rune: Rune in RuneLibrary.all():
		if not inventory.known.has(rune.id) and (cheapest == null or Inventory.rune_price(rune) < Inventory.rune_price(cheapest)):
			cheapest = rune
	if cheapest != null:
		var short := Inventory.rune_price(cheapest) - inventory.renown
		steps.append("The rune stone can carve %s now." % cheapest.title if short <= 0 else "%d more renown carves %s." % [short, cheapest.title])
	var boon := -1
	for i: int in Boons.COUNT:
		if inventory.boons.cost(i) > 0 and (boon < 0 or inventory.boons.cost(i) < inventory.boons.cost(boon)):
			boon = i
	if boon >= 0:
		var lacking := inventory.boons.cost(boon) - inventory.souls
		steps.append("Mimir's well will give %s for your souls now." % Boons.ALL[boon][0] if lacking <= 0 else "%d more %s for %s at the well." % [lacking, "soul pays" if lacking == 1 else "souls pay", Boons.ALL[boon][0]])
	return steps


## Who was met on the roads of a hunt, in one line: "Met on the way: Brokk twice, Hel's shrine once". "" when nobody.
static func met_text(road: Dictionary[int, int]) -> String:
	var names: PackedStringArray = []
	for who: Array in [[MapOffer.MET_SMITH, "Brokk"], [MapOffer.MET_SHRINE, "Hel's shrine"], [MapOffer.MET_CAIRN, "a cairn"]]:
		var times := 0
		for met: int in road.values():
			times += int(met & int(who[0]) != 0)
		if times > 0:
			names.append("%s %s" % [who[1], "once" if times == 1 else ("twice" if times == 2 else "%d times" % times)])
	var met := "" if names.is_empty() else "Met on the way: %s" % ", ".join(names)
	var threads := 0
	for seen: int in road.values():
		threads += int(seen & MapOffer.WON_THREAD != 0)
	if threads == 0:
		return met
	var hung := "Won by a thread %s" % ("once" if threads == 1 else ("twice" if threads == 2 else "%d times" % threads))
	return hung if met == "" else "%s   ·   %s" % [met, hung]


## The gifts of a hunt in one line, each named once. "" when there were none.
static func artifacts_text(label: String, held: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for id: StringName in held:
		names.append(Artifacts.title(id))
	return listed(label, names)


## A label and its names in one line that stays on the screen: the first few, then how many more.
const NAMED := 6
static func listed(label: String, names: PackedStringArray) -> String:
	if names.is_empty():
		return ""
	if names.size() <= NAMED:
		return "%s: %s" % [label, ", ".join(names)]
	return "%s: %s, %s" % [label, ", ".join(names.slice(0, NAMED)), StatsView.rest_words(names.size() - NAMED)]


static func gifts_text(label: String, gifts: Array[int]) -> String:
	var names: PackedStringArray = []
	for blessing: int in Blessings.ALL.size():
		var held := gifts.count(blessing)
		if held > 0:
			names.append(Blessings.title(blessing) if held == 1 else "%s x%d" % [Blessings.title(blessing), held])
	return listed(label, names)


func update(delta: float) -> void:
	# The count of the hunt is closed by the same fall that opened this, in no fixed order: looked at a moment later.
	if _stages_row >= 0 and _age > 0.0:
		if _inventory.went_deeper:
			_rows[_stages_row][2] = "   further than ever"
			_rows[_stages_row][3] = GOLD
		_stages_row = -1
	_age += delta
	while _rows_heard < _rows.size() and _age >= _row_start(_rows_heard):
		Sound.play(&"socket", 2.0, pow(2.0, _rows_heard * 3.0 / 12.0))
		_rows_heard += 1


func draw(canvas: CanvasItem, size: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(DARKNESS, DARKNESS.a * minf(1.0, _age / DARK_TIME)))
	var rows_at := 92.0 + (_story.size() * STORY_HEIGHT + 14.0 if not _story.is_empty() else 0.0)
	var notes: Array[String] = _next.duplicate()
	# The hunt's own story last: who he met, then what he carried.
	var soft_from := notes.size()
	if _met != "":
		notes.append(_met)
	if _gifts != "":
		notes.append(_gifts)
	if _relics != "":
		notes.append(_relics)
	# And last what is not lost: the one line of a fall that looks ahead.
	if _cairn != "":
		notes.append(_cairn)
	var closing_at := rows_at + 24.0 + maxi(3, _rows.size()) * ROW_HEIGHT + (notes.size() * NOTE_HEIGHT + 12.0 if not notes.is_empty() else 0.0)
	# Higher up when there is much to say, so the last line stays on the screen.
	# Never so high that the title leaves the screen: with everything to say at once the last lines go low instead.
	var middle := Vector2(size.x / 2.0, maxf(TITLE_ROOM, minf(size.y * 0.34, size.y - FOOT - closing_at)))
	var landed := minf(1.0, _age / LAND)
	canvas.draw_set_transform(middle, 0.0, Vector2.ONE * lerpf(1.6, 1.0, landed * landed))
	_centered(canvas, _title, 0, 46, Color(_color, landed))
	canvas.draw_set_transform(middle)
	_centered(canvas, _killer, 36, 20, Color(1, 1, 1, 0.85 * smoothstep(LAND, LAND + 0.4, _age)))
	var words := Color(1, 1, 1, smoothstep(LAND, LAND + 0.4, _age))
	for i: int in _story.size():
		_centered(canvas, _story[i], 78.0 + i * STORY_HEIGHT, 18, Color(GOLD if _color == RED else Color.WHITE, words.a * 0.9))
	var band := band_rect(rows_at, _rows.size(), size.x)
	canvas.draw_rect(band, Color(BAND, BAND.a * words.a))
	for i: int in _rows.size():
		_draw_row(canvas, _rows[i], rows_at + i * ROW_HEIGHT, _age - _row_start(i))
	# Early, so nobody has to wait for the numbers.
	var notes_in := smoothstep(0.0, 0.4, _age - _row_start(_rows.size()))
	for i: int in notes.size():
		var gift_line := i >= soft_from
		var tint := MapOffer.CAIRN_COLOR if _cairn != "" and i == notes.size() - 1 else Palette.TEXT if gift_line else NEXT
		_centered(canvas, notes[i], closing_at - 12.0 - (notes.size() - i) * NOTE_HEIGHT, 17, Color(tint, notes_in))
	_centered(canvas, _closing, closing_at, 18, words)
	canvas.draw_set_transform(Vector2.ZERO)


## Label to the left of the middle, number to the right.
## The strip behind `count` rows whose first is written at `rows_at`, across a screen this wide, from the middle.
static func band_rect(rows_at: float, count: int, width: float) -> Rect2:
	return Rect2(-width / 2.0, rows_at - ROW_HEIGHT + 6.0, width, count * ROW_HEIGHT + 8.0)


func _draw_row(canvas: CanvasItem, row: Array, y: float, age: float) -> void:
	if age < 0.0:
		return
	var alpha := minf(1.0, age / 0.15)
	var counted := roundi(float(row[1]) * ease(minf(1.0, age / COUNT_TIME), 0.4))
	var label_at := Vector2(-14.0 - TitleCard.width_of(row[0], 20), y)
	TitleCard.draw_text(canvas, row[0], label_at, 20, Color(1, 1, 1, 0.7 * alpha), 5)
	if row.size() > 4:
		# What he keeps has its picture before its name, as wherever else it is counted.
		var id: StringName = row[4]
		canvas.draw_texture_rect(RuneArt.picture(id, RuneArt.RESOURCE_COLORS[id]), RuneArt.count_place(label_at - Vector2(RuneArt.count_room(20), 0), 20), false, Color(1, 1, 1, alpha))
	TitleCard.draw_text(canvas, "%d%s" % [counted, row[2]], Vector2(14, y + 2), 26, Color(row[3], alpha), 6)


static func _row_start(index: int) -> float:
	return FIRST_ROW + index * ROW_GAP


static func _centered(canvas: CanvasItem, text: String, y: float, font_size: int, color: Color) -> void:
	TitleCard.draw_text(canvas, text, Vector2(-TitleCard.width_of(text, font_size) / 2.0, y), font_size, color, 6)
