class_name Hud
extends Control

const MESSAGE_TIME := 3.5
const MAX_MESSAGES := 6
const BOSS_BAR_TIME := 0.9
const LEVEL_FLASH_TIME := 0.7
## Shares of the level bar the blue fills in a second, catching up with what a kill gave.
const LEVEL_FILL_SPEED := 0.5
const TIP_TIME := 6.0
## With this many enemies or fewer on the map, their number is shown.
const FEW_LEFT := 20
## From the sides of the screen in to everything that hangs on them.
const EDGE := 24.0
## How far everything at the top stands lower, to be clear of the experience bar (ExpBar).
const UNDER_EXP := 16.0
const TIP_SIZE := TypeScale.LIST
const TIP_COLOR := Palette.LIT
const DODGE_READY := Color(0.32, 0.81, 1.0)
const DODGE_FILLING := Color(0.09, 0.25, 0.31)

@export var player: Player
@export var level: Level

## Each is [text, color, seconds left].
var _messages: Array[Array] = []
## Each is [title, text]. The first is on screen; the rest wait their turn.
var _tips: Array[Array] = []
var _tip_left := 0.0
## What a lesson says for as long as it lasts: [title, text], where a tip stands. Empty for none.
var _lesson: Array = []
## How far above the bottom a tip stands.
const TIP_UP := 196.0
## The clock's line, and how far the boss's name and bar stand under where they would without it.
const CLOCK_Y := 36.0 + UNDER_EXP
const BOSS_DOWN := 30.0 + UNDER_EXP
## How tall a boss's bar is: his health stands in it as a number.
const BOSS_TALL := 22.0
const BOSS_FILL := Color(0.8, 0.18, 0.14)
const BOSS_FRAME := Color(0.75, 0.6, 0.45)
var _health := LifeBar.new()
var _boss_health := TrailBar.new()
## Each boss's own bar when several fight at once, by who they are.
var _lord_bars: Dictionary[int, TrailBar] = {}
## From 0 to 1 while the boss bar appears.
var _boss_filled := 0.0
## Seconds the boss has been awake, and how long his way of fighting is shown under his bar.
var _boss_met := 0.0
## From 1 to 0 after a level is taken: the bar and its words light up.
var _level_flash := 0.0
## How much of the level bar is blue. It runs after the true share, so a kill is seen filling it.
var _level_shown := 0.0
const BOSS_WAY_TIME := 8.0
var _card := TitleCard.new()
## The screen a fall and a won run are shown on: while it is up, much here stays away.
var fall: FallScreen
var _clear := ClearView.new()
## Seconds on this stage so far.
var _map_time := 0.0
var _skills := SkillBar.new()
## Share of the screen height.
var _card_height := 0.0


func _ready() -> void:
	# A full screen hides it while it is open.
	add_to_group(ScreenFrame.HUD_GROUP)


func show_message(text: String, color: Color) -> void:
	_messages.append([text, color, MESSAGE_TIME])
	if _messages.size() > MAX_MESSAGES:
		_messages.pop_front()


func show_tip(title: String, text: String) -> void:
	_tips.append([title, text])
	if _tips.size() == 1:
		_tip_left = TIP_TIME


## A line that stays until he has done what it says: teach("", "") takes it away.
func teach(title: String, text: String) -> void:
	_lesson = [] if text == "" else [title, text]


func lesson_words() -> String:
	return "" if _lesson.is_empty() else _lesson[1]


func _ending() -> bool:
	return fall != null and fall.is_ending()


## The words stay off whatever they are about: low when it is above the player, else high.
func announce(title: String, line: String, color: Color, at: Vector2) -> void:
	_card_height = 0.72 if at.y <= player.position.y else 0.2
	_card.show(title, line, color)


## The boss is down: what the map came to.
func show_clear() -> void:
	_clear.show(level, _map_time)


## Nothing is left on the map: the tally says so.
func show_swept() -> void:
	_clear.sweep()


func clear_for_new_map() -> void:
	_clear.clear()
	_map_time = 0.0
	_card.clear()
	_skills.clear()


func _process(delta: float) -> void:
	for message: Array in _messages:
		message[2] -= delta
	_messages = _messages.filter(func(message: Array) -> bool: return message[2] > 0.0)
	# A tip waits its turn while a title card is up: the two were written over each other.
	if not _tips.is_empty() and not get_tree().paused and not _card.is_shown():
		_tip_left -= delta
		if _tip_left <= 0.0:
			_tips.pop_front()
			_tip_left = TIP_TIME
	if not get_tree().paused:
		# Real seconds, so the words land hard even in slow motion.
		_card.update(level.hit_stop.real_delta)
		_clear.leave(level.left(), level.hidden())
		_clear.update(level.hit_stop.real_delta)
		if not _clear.is_shown() and not player.is_dead():
			_map_time += level.hit_stop.real_delta
		_boss_filled = minf(1.0, _boss_filled + delta / BOSS_BAR_TIME) if _boss_awake() else 0.0
		_boss_met = _boss_met + delta if _boss_awake() else 0.0
		_level_flash = maxf(0.0, _level_flash - level.hit_stop.real_delta / LEVEL_FLASH_TIME)
		var share := player.inventory.growth.share()
		# A new level, or a new hunt, starts the bar over.
		_level_shown = share if share < _level_shown else move_toward(_level_shown, share, LEVEL_FILL_SPEED * level.hit_stop.real_delta)
		_skills.update(player.casting.skills, player.casting.cooldowns, delta)
		_health.update(player.health, player.max_health(), delta)
		if level.boss != null:
			_boss_health.update(level.boss.health, level.boss.max_health, delta)
		var lords := level.lords()
		if lords.is_empty():
			_lord_bars.clear()
		for lord: Boss in lords:
			(_lord_bars.get_or_add(lord.get_instance_id(), TrailBar.new()) as TrailBar).update(lord.health, lord.max_health, delta)
	queue_redraw()


## The line at the top left: the stage, his kills, and of the chests that stand on this map how many he has opened.
static func top_line(stage: String, kills: int, opened: int, chests: int) -> String:
	var line := "%s    Kills %d" % [stage, kills]
	return line if chests <= 0 else "%s    Chests %d / %d" % [line, opened, chests]


func _draw() -> void:
	# The summary after a fall has its own count, which no longer changes.
	if not player.is_dead():
		_text(top_line(Run.title(level.depth), level.kills, level.chests_opened, level.chests_here), Vector2(EDGE, 36 + UNDER_EXP), TypeScale.LEAD)
		if level.shut_room != null:
			var here := level.foes_in(level.shut_room).size()
			if here > 0:
				_text("%d left in this room" % here, Vector2(EDGE, 88 + UNDER_EXP), TypeScale.LIST, TIP_COLOR)
		elif level.sealed and level.boss == null and not level.guards.is_empty():
			_text("%d champion%s left" % [level.guards.size(), "" if level.guards.size() == 1 else "s"], Vector2(EDGE, 88 + UNDER_EXP), TypeScale.LIST, TIP_COLOR)
		elif level.left() <= FEW_LEFT and (level.left() > 0 or level.hidden() > 0):
			# Only near the end, when it is a reason to stay and not a chore.
			var ambushes := "" if level.hidden() == 0 else "%s%d ambush%s" % ["" if level.left() == 0 else "  +  ", level.hidden(), "" if level.hidden() == 1 else "es"]
			_text("%s%s" % ["" if level.left() == 0 else "%d left" % level.left(), ambushes], Vector2(EDGE, 88 + UNDER_EXP), TypeScale.LIST, TIP_COLOR)
		if player.soaked_left > 0.0:
			_text("Soaked  %d s" % ceili(player.soaked_left), Vector2(EDGE, 62 + UNDER_EXP), TypeScale.LIST, Palette.ICE)
		# The artifacts he holds, small, in the order he took them. The one under the pointer says what it is.
		var held := player.inventory.artifacts.held
		for i: int in held.size():
			ItemArt.draw_artifact(self, artifact_rect(i), held[i])
		var pointed := artifact_index(get_local_mouse_position(), held.size())
		if pointed >= 0:
			_draw_artifact_words(held[pointed], pointed, held.size())
	# A fallen hunter has no bars: the ways on from his fall stand where they were.
	if not player.is_dead():
		_health.draw(self, Rect2(EDGE, size.y - 50, 280, 24))
	# A fall and an ending have the screen to themselves: the clock and the boss's bar lay over their words.
	var over := player.is_dead() or _ending()
	if level.is_timed() and not over:
		_draw_clock()
	if not over:
		_draw_pointers()
	if not player.is_dead():
		_draw_dodges()
		_draw_skills()
	if _boss_awake() and not over:
		_draw_boss_bar()
	for i: int in _messages.size():
		var message := _messages[_messages.size() - 1 - i]
		_text(message[0], Vector2(EDGE, size.y - 128 - i * 24), TypeScale.LIST, Color(message[1], minf(1.0, message[2])))
	if not _tips.is_empty() and not player.is_dead() and not _card.is_shown():
		_draw_tip(_tips[0], minf(1.0, minf(_tip_left, TIP_TIME - _tip_left) * 3.0))
	elif not _lesson.is_empty() and not player.is_dead() and not _card.is_shown():
		_draw_tip(_lesson, 1.0)
	if not player.is_dead():
		# Under the minimap.
		_clear.draw(self, Vector2(size.x - 30, 330 + UNDER_EXP))
		_card.draw(self, Vector2(size.x / 2.0, size.y * _card_height))


## One line low in the middle, on a dark band so it reads over a fight.
func _draw_tip(said: Array, alpha: float) -> void:
	var font := ThemeDB.fallback_font
	var title: String = said[0] + "  "
	var title_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TIP_SIZE).x
	var width := title_width + font.get_string_size(said[1], HORIZONTAL_ALIGNMENT_LEFT, -1, TIP_SIZE).x
	var left := (size.x - width) / 2.0
	# Above the lines of messages on the left, which reach the middle when they are long.
	var y := size.y - TIP_UP
	draw_rect(Rect2(left - 18, y - 24, width + 36, 36), Color(Palette.SHADE, Palette.SHADE.a * alpha))
	draw_rect(Rect2(left - 18, y - 24, 4, 36), Color(TIP_COLOR, alpha))
	_text(title, Vector2(left, y), TIP_SIZE, Color(TIP_COLOR, alpha))
	_text(said[1], Vector2(left + title_width, y), TIP_SIZE, Color(Palette.TEXT, alpha))


## What the clock shows, as minutes and seconds.
func clock_words() -> String:
	var seconds := ceili(level.time_left)
	return "%d:%02d" % [seconds / 60, seconds % 60]


func is_clock_red() -> bool:
	return level.time_left <= Level.LAST_SECONDS


## Top middle, always in the same place: the boss's name and bar come in under it. Red and beating in
## the last seconds.
func _draw_clock() -> void:
	var y := CLOCK_Y
	if not is_clock_red():
		_centered(clock_words(), y, TypeScale.BUTTON, Palette.TEXT)
		return
	var beat := 1.0 - fposmod(level.time_left, 1.0)
	_centered(clock_words(), y + 4.0, roundi(30.0 + 8.0 * (1.0 - beat)), Color(1.0, 0.25 + 0.3 * beat, 0.2 + 0.25 * beat))


## How many arrows at most, and how far in from the screen's edge they stand: clear of the clock above
## and of the bars below.
const POINTER_MOST := 4
const POINTER_IN := 40.0
const POINTER_TOP := 64.0 + UNDER_EXP
const POINTER_TOP_BOSS := 150.0 + UNDER_EXP
const POINTER_BOTTOM := 104.0


## The frame the arrows stand on. Lower at the top while the boss's bar is there.
func pointer_frame() -> Rect2:
	var top := POINTER_TOP_BOSS if _boss_awake() else POINTER_TOP
	return Rect2(POINTER_IN, top, size.x - POINTER_IN * 2.0, size.y - top - POINTER_BOTTOM)


## The awake boss and elites he cannot see, nearest first: where on the screen's edge each is pointed at,
## which way, in what colour, and whether it is the boss. No more than a few, or the edge is a fence.
func pointers() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if player.is_dead():
		return found
	var view := Rect2(Vector2.ZERO, size)
	for enemy: Draugr in level.awake:
		if not is_instance_valid(enemy) or not (enemy is Boss or enemy.elite_name != ""):
			continue
		var at := enemy.get_global_transform_with_canvas().origin
		if view.has_point(at):
			continue
		found.append({
			"at": edge_point(at, size / 2.0, pointer_frame()),
			"way": (at - size / 2.0).normalized(),
			"color": Draugr.BOSS_RIM if enemy is Boss else enemy.elite_color,
			"boss": enemy is Boss,
			"far": enemy.ground.distance_to(player.ground),
		})
	# He knows which way the boss is once he has been next door.
	var waits := level.waiting_at()
	if waits != Vector2.INF and level.knows(level.map.boss_at()):
		var at := level.get_global_transform_with_canvas() * Iso.to_screen(waits)
		if not view.has_point(at):
			found.append({"at": edge_point(at, size / 2.0, pointer_frame()), "way": (at - size / 2.0).normalized(), "color": Seal.COLOR, "boss": true,
				"far": waits.distance_to(player.ground)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["far"] < b["far"] if a["boss"] == b["boss"] else a["boss"])
	return found.slice(0, POINTER_MOST)


## Where the line from `from`, inside `frame`, to `at` crosses the frame: `at` itself when it is inside.
static func edge_point(at: Vector2, from: Vector2, frame: Rect2) -> Vector2:
	var way := at - from
	var reach := Vector2(
		(frame.end.x - from.x) if way.x > 0.0 else (from.x - frame.position.x),
		(frame.end.y - from.y) if way.y > 0.0 else (from.y - frame.position.y))
	var share := minf(reach.x / maxf(absf(way.x), 0.001), reach.y / maxf(absf(way.y), 0.001))
	return from + way * minf(1.0, share)


func _draw_pointers() -> void:
	for pointer: Dictionary in pointers():
		var at: Vector2 = pointer["at"]
		var way: Vector2 = pointer["way"]
		var side := way.orthogonal()
		var long := 22.0 if pointer["boss"] else 16.0
		# Notched at the back, so which way it points is plain at a glance.
		var head: PackedVector2Array = [at + way * long, at - way * long * 0.8 + side * long * 0.62, at - way * long * 0.3, at - way * long * 0.8 - side * long * 0.62]
		var edge: PackedVector2Array = []
		for point: Vector2 in head:
			edge.append(at + (point - at) * 1.35)
		draw_colored_polygon(edge, Color(Palette.DARK, 0.85))
		draw_colored_polygon(head, pointer["color"])


func _boss_awake() -> bool:
	return level.boss != null and level.awake.has(level.boss)


func flash_level() -> void:
	_level_flash = 1.0


func is_level_lit() -> bool:
	return _level_flash > 0.0


## The blue share of the level bar. ExpBar draws it.
func level_shown() -> float:
	return _level_shown


## From 1 to 0 after a level: the bar along the top lights up.
func level_flash() -> float:
	return _level_flash


## Slanted bars beside the health that fill as dodges come back.
func _draw_dodges() -> void:
	for i: int in player.max_dodges():
		var filled := clampf(player.dodges - i, 0.0, 1.0)
		var at := Vector2(318 + i * 34, size.y - 50)
		for one: Array in [[1.0, Color(0, 0, 0, 0.7)], [filled, DODGE_READY if filled >= 1.0 else DODGE_FILLING]]:
			var width: float = 26.0 * one[0]
			if width > 0.1:
				draw_colored_polygon([at + Vector2(8, 0), at + Vector2(8 + width, 0), at + Vector2(width, 24), at + Vector2(0, 24)], one[1])


func _draw_skills() -> void:
	_skills.draw(self, size, player.casting.skills, player.casting.cooldowns)
	if player.casting.skills.is_empty():
		_centered("No skill rune!", size.y - 50, TypeScale.LIST, Palette.DANGER)
	# His side weapons stand small beside it: the rune, its level, and dark from below while it is not ready.
	# Every place he has for one is shown, the empty ones as frames: a level of a weapon takes no place.
	if not Bare.level_ups:
		return
	var growth := player.inventory.growth
	for i: int in range(player.casting.side_skills.size(), Growth.side_cap()):
		draw_rect(side_rect(i, size), Color(Palette.PANEL, 0.5))
		draw_rect(side_rect(i, size), Color(Palette.BORDER, 0.6), false, 1.0)
	for i: int in player.casting.side_skills.size():
		var spec := player.casting.side_skills[i]
		# By its rune, not its place among those he took: one that is also his main rune is not fired and not shown.
		var rise := Growth.SIDE_BASE + Growth.SIDE.find(spec.rune.id)
		var rect := side_rect(i, size)
		draw_rect(rect, Color(Palette.PANEL, 0.85))
		draw_texture_rect(RuneArt.texture(spec.rune), rect.grow(-3.0), false)
		var wait := clampf(player.casting.side_cooldowns[i] / maxf(spec.cooldown, 0.01), 0.0, 1.0)
		draw_rect(Rect2(rect.position.x, rect.end.y - rect.size.y * wait, rect.size.x, rect.size.y * wait), Color(0, 0, 0, 0.55))
		# An evolved one wears gold and no number.
		if growth.is_evolved(rise):
			draw_rect(rect, Palette.GOLD, false, 3.0)
			draw_rect(rect.grow(3.0), Color(Palette.GOLD, 0.45), false, 1.0)
		else:
			draw_rect(rect, Color(spec.rune.color, 0.8), false, 2.0)
			_text("%d" % growth.held(rise), rect.end - Vector2(9, 2), TypeScale.SMALL, Palette.GOLD)


## Where the side weapon he took as number `index` stands: right of his skill, at the foot of the screen.
static func side_rect(index: int, screen: Vector2) -> Rect2:
	return Rect2(screen.x / 2.0 + 44.0 + index * 42.0, screen.y - 82.0, 36.0, 36.0)


## Where bar number `index` of `count` bosses who fight at once stands: beside each other, so none covers the fight.
static func lord_rect(index: int, count: int, screen: Vector2) -> Rect2:
	var wide := 640.0 / count
	return Rect2((screen.x - wide * count - 20.0 * (count - 1)) / 2.0 + index * (wide + 20.0), 52.0 + BOSS_DOWN, wide, BOSS_TALL)


func _draw_lord_bars(lords: Array[Boss]) -> void:
	for i: int in lords.size():
		var bar := lord_rect(i, lords.size(), size)
		if not _card.is_shown():
			var width := ThemeDB.fallback_font.get_string_size(lords[i].short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
			_text(lords[i].short_name, Vector2(bar.get_center().x - width / 2.0, 44 + BOSS_DOWN), TypeScale.BODY, Palette.WORSE.lightened(0.2))
		var trail: TrailBar = _lord_bars.get(lords[i].get_instance_id())
		if trail != null:
			_draw_health_number(lords[i], trail.draw(self, bar, BOSS_FILL, BOSS_FRAME))


func _draw_boss_bar() -> void:
	var lords := level.lords()
	if not level.coming.is_empty() and not _card.is_shown():
		var more := "+ %d to come" % level.coming.size()
		if lords.size() > 1:
			_centered(more, 98 + BOSS_DOWN, TypeScale.BODY, Palette.WORSE.lightened(0.2))
		else:
			# Beside his bar: how he fights stands under it.
			_text(more, Vector2(size.x / 2.0 + 260.0, 69 + BOSS_DOWN), TypeScale.BODY, Palette.WORSE.lightened(0.2))
	if lords.size() > 1:
		_draw_lord_bars(lords)
		return
	if not _card.is_shown():
		_centered(level.boss.title, 42 + BOSS_DOWN, TypeScale.LEAD, Palette.WORSE.lightened(0.2))
		# How he fights, for the first seconds of the fight.
		var fades := clampf(BOSS_WAY_TIME - _boss_met, 0.0, 1.0) * _boss_filled
		if fades > 0.0:
			var ways: Array[String] = [Level.way_of(level.boss.title)]
			if level.boss.has_learned():
				ways.append(Level.LEARNED_WAYS[maxi(0, Level.BOSS_TITLES.find(level.boss.title))])
			for i: int in ways.size():
				_centered(ways[i], 98 + BOSS_DOWN + i * 22, TypeScale.BODY, Color(Palette.TEXT, fades))
	var bar := _boss_health.draw(self, Rect2(size.x / 2.0 - 240, 52 + BOSS_DOWN, 480, BOSS_TALL), BOSS_FILL, BOSS_FRAME, _boss_filled)
	if _boss_filled >= 1.0:
		_draw_health_number(level.boss, bar)


## What he has left of his health and what he had, in the middle of his bar.
func _draw_health_number(boss: Boss, bar: Rect2) -> void:
	var words := health_words(boss.health, boss.max_health)
	var width := ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.BODY).x
	_text(words, Vector2(bar.get_center().x - width / 2.0, bar.get_center().y + TypeScale.BODY * 0.36), TypeScale.BODY)


## "1,120 / 1,568"
static func health_words(health: float, most: float) -> String:
	return "%s / %s" % [_in_thousands(ceili(maxf(0.0, health))), _in_thousands(roundi(most))]


static func _in_thousands(number: int) -> String:
	var digits := str(number)
	for at: int in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return digits


func _centered(text: String, y: float, font_size: int, color: Color = Palette.TEXT) -> void:
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(text, Vector2((size.x - width) / 2.0, y), font_size, color)


func _text(text: String, at: Vector2, font_size: int, color: Color = Palette.TEXT) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TypeScale.outline_of(font_size), Color(Palette.DARK, Palette.OUTLINE_ALPHA * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Where the picture of the artifact he took as number `index` stands, under the gold.
static func artifact_rect(index: int) -> Rect2:
	return Rect2(22.0 + (index % 14) * 34.0, 98.0 + UNDER_EXP + (index / 14) * 34.0, 32.0, 32.0)


## Which of the `count` artifact pictures this point is on, or -1 for none.
static func artifact_index(point: Vector2, count: int) -> int:
	for i: int in count:
		if artifact_rect(i).has_point(point):
			return i
	return -1


## Its name, and what it gives.
static func artifact_words(id: StringName, kept := Keeping.PLAIN, rare := 0) -> Array[String]:
	return [Artifacts.title(id) if Keeping.label(kept, rare) == "" else "%s, %s" % [Artifacts.title(id), Keeping.label(kept, rare).to_lower()], Artifacts.says_kept(id, kept, rare)]


## Under the rows of pictures, so no picture is covered, with a frame around the one it tells of.
func _draw_artifact_words(id: StringName, index: int, count: int) -> void:
	var words := artifact_words(id, player.inventory.artifacts.kept.get(id, Keeping.PLAIN), player.inventory.artifacts.rare.get(id, 0))
	var font := ThemeDB.fallback_font
	var top := artifact_rect(count - 1).end.y + 6.0
	var wide := maxf(font.get_string_size(words[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.LIST).x, font.get_string_size(words[1], HORIZONTAL_ALIGNMENT_LEFT, -1, TypeScale.SMALL).x)
	draw_rect(Rect2(18.0, top, wide + 20.0, 50.0), Color(Palette.DARK, 0.85))
	draw_rect(artifact_rect(index).grow(1.0), Artifacts.COLOR, false, 2.0)
	_text(words[0], Vector2(28.0, top + 21.0), TypeScale.LIST, Artifacts.COLOR)
	_text(words[1], Vector2(28.0, top + 41.0), TypeScale.SMALL)
