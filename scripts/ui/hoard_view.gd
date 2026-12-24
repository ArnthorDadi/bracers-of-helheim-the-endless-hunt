class_name HoardView
extends Control
## The opening of a hoard, the one golden chest of a map: the fight stands still, the lid flies, and what it
## held is shown piece by piece, the best last. It closes by itself; any key or button hurries it.
## Nothing is given here: when it closes, the prizes jump out of the chest as they always did.

signal closed

const GOLD := Color(1.0, 0.85, 0.4)
const TITLES: Array[String] = ["A hoard", "A rich hoard", "A king's hoard"]
const TITLE_COLORS: Array[Color] = [Color(1.0, 0.85, 0.4), Color(1.0, 0.92, 0.6), Color(1.0, 0.97, 0.85)]
## The chest shakes this long before its lid flies.
const SHAKE := 0.45
## Between two prizes. A richer hoard takes its time.
const TILE_GAPS: Array[float] = [0.18, 0.2, 0.22]
## Seconds it stays once everything is shown.
const HOLD := 1.6
## No key closes it sooner than this, so the blow that opened the chest does not skip it.
const DEAF := 0.3
const RAYS: Array[int] = [8, 12, 18]
const COINS: Array[int] = [26, 44, 80]
const TILE := 84.0
const TILE_GAP := 14.0
## Pixels of one block of the chest.
const BLOCK := 7.0
## Golden, as it stands on the map.
const WOOD := Chest.HOARD_WOOD
const METAL := Chest.HOARD_METAL

var tier := 0
var _prizes: Array[Loot] = []
var _age := 0.0
## How many prizes have been shown, for their sounds.
var _shown := 0
var _opened := false
## Each is [place, speed, size], thrown when the lid flies.
var _coins: Array[Array] = []
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


## Shows these prizes, the least of them first.
func open(prizes: Array[Loot], p_tier: int) -> void:
	tier = clampi(p_tier, 0, TITLES.size() - 1)
	_prizes = prizes.duplicate()
	_prizes.sort_custom(func(a: Loot, b: Loot) -> bool: return worth(a) < worth(b))
	_age = 0.0
	_shown = 0
	_opened = false
	_coins.clear()
	_dice.seed = 7 + tier
	show()
	queue_redraw()


## Where a prize stands in the row: gold and blood first, then orbs, runes and gear by rarity.
static func worth(loot: Loot) -> int:
	match loot.kind:
		Loot.Kind.GOLD:
			return 0
		Loot.Kind.BLOOD:
			return 1
		Loot.Kind.THREAD, Loot.Kind.EMBER:
			return 2
		Loot.Kind.RUNE:
			return 5
	# Plain and magic gear before a rune, rare and mythic gear after it.
	return 3 + int(loot.gear().rarity) if loot.gear().rarity <= Gear.Rarity.MAGIC else 4 + int(loot.gear().rarity)


## Seconds from the start until everything is shown.
func shown_after() -> float:
	return SHAKE + 0.25 + TILE_GAPS[tier] * _prizes.size()


## Seconds from the start until it closes by itself.
func length() -> float:
	return shown_after() + HOLD


## A key or button: first everything is shown at once, then it closes.
func hurry() -> void:
	if _age < DEAF:
		return
	if _age < shown_after():
		_age = shown_after()
		_step(0.0)
	else:
		_close()


func _process(delta: float) -> void:
	if visible:
		_step(delta)


func _step(delta: float) -> void:
	_age += delta
	if not _opened and _age >= SHAKE:
		_opened = true
		Sound.play(&"norns" if tier == 2 else &"anvil" if tier == 1 else &"equip")
		for i: int in COINS[tier]:
			_coins.append([Vector2(_dice.randf_range(-60.0, 60.0), 0.0), Vector2(_dice.randf_range(-260.0, 260.0), _dice.randf_range(-760.0, -360.0)), _dice.randf_range(4.0, 7.0)])
	for coin: Array in _coins:
		coin[1] += Vector2(0.0, 1500.0) * delta
		coin[0] += coin[1] * delta
	var due := clampi(int((_age - SHAKE - 0.25) / TILE_GAPS[tier]) + 1, 0, _prizes.size()) if _age >= SHAKE + 0.25 else 0
	while _shown < due:
		var prize := _prizes[_shown]
		if prize.is_special():
			Sound.play(&"drop_rare")
		else:
			Sound.play(&"pickup", 0.0, pow(2.0, Drop.SCALE[mini(_shown, Drop.SCALE.size() - 1)] / 12.0))
		_shown += 1
	if _age >= length():
		_close()
	queue_redraw()


func _close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _draw() -> void:
	var fade := minf(1.0, _age / 0.2)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, 0.78 * fade))
	var chest_at := Vector2(size.x / 2.0, size.y * 0.74)
	var since := _age - SHAKE
	if _opened:
		_draw_rays(chest_at - Vector2(0, 40), since)
	_draw_chest(chest_at, since)
	for coin: Array in _coins:
		var at: Vector2 = chest_at - Vector2(0, 60) + coin[0]
		if at.y < size.y:
			draw_circle(at + Vector2(0, 2), coin[2], GOLD.darkened(0.5))
			draw_circle(at, coin[2], GOLD)
			draw_circle(at - Vector2(1.5, 1.5), float(coin[2]) * 0.4, GOLD.lightened(0.6))
	var font := get_theme_default_font()
	# The title drops in as the lid flies.
	if _opened:
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - since / 0.18)
		var words := TITLES[tier]
		var title_size := roundi(44 * pop)
		var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		draw_string(font, Vector2((size.x - width) / 2.0, size.y * 0.17 + title_size * 0.35), words, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, TITLE_COLORS[tier])
	_draw_prizes(font)
	# What is left of its time, as a line that runs out: it says "this closes by itself" without a word.
	var held := _age - shown_after()
	if held > 0.0:
		var left := clampf(1.0 - held / HOLD, 0.0, 1.0)
		draw_rect(Rect2(size.x / 2.0 - 120.0 * left, size.y * 0.56, 240.0 * left, 3.0), Color(GOLD, 0.55))


func _draw_rays(at: Vector2, since: float) -> void:
	var grown := minf(1.0, since / 0.3)
	var count := RAYS[tier]
	for i: int in count:
		var angle := i * TAU / count + since * 0.35
		var half := TAU / count * 0.22
		var reach := (620.0 + 80.0 * sin(since * 2.0 + i)) * grown
		var bright := Color(TITLE_COLORS[tier], 0.16 + 0.05 * tier)
		draw_polygon([at, at + Vector2.from_angle(angle - half) * reach, at + Vector2.from_angle(angle + half) * reach], [bright, Color(bright, 0.0), Color(bright, 0.0)])
	draw_circle(at, 90.0 * grown, Color(GOLD, 0.16))
	draw_circle(at, 55.0 * grown, Color(GOLD, 0.2))


## Seen from the front, in blocks, like everything else here.
func _draw_chest(at: Vector2, since: float) -> void:
	var shake := 0.0 if _opened else sin(_age * 70.0) * _age / SHAKE * 7.0
	var wide := 26
	var tall := 11
	var corner := at + Vector2(-wide * BLOCK / 2.0 + shake, -tall * BLOCK)
	# The lid: on the body while it shakes, then thrown up and back.
	var flown := clampf(since / 0.28, 0.0, 1.0) if _opened else 0.0
	var lid_tall := 6
	var lid_at := corner + Vector2(0, -lid_tall * BLOCK) + Vector2(0, -sin(flown * PI) * 60.0 - flown * 34.0)
	var lid_squash := lerpf(1.0, 0.45, flown)
	if _opened:
		# What shines inside, behind the front board.
		draw_rect(Rect2(corner + Vector2(BLOCK, -3.0 * BLOCK), Vector2((wide - 2) * BLOCK, 4.0 * BLOCK)), GOLD.lightened(0.3))
		for i: int in 9:
			draw_circle(corner + Vector2((2.5 + i * 2.6) * BLOCK, (-1.0 - absf(sin(i * 2.3)) * 1.6) * BLOCK), BLOCK * 1.15, GOLD.darkened(0.12 * (i % 3)))
	for x: int in wide:
		var band := x in [3, 4, wide - 5, wide - 4] or x == 0 or x == wide - 1
		for y: int in tall:
			var color := METAL if band or y == 0 or y == tall - 1 else (WOOD if y % 4 != 3 else WOOD.darkened(0.25))
			if x in [12, 13] and y in [1, 2, 3]:
				color = Color(1.0, 0.95, 0.65)
			draw_rect(Rect2(corner + Vector2(x, y) * BLOCK, Vector2(BLOCK, BLOCK)), color.darkened(0.18 if x < 2 else 0.0))
		for y: int in lid_tall:
			# Rounded: the top rows are drawn in at the ends.
			var inset: int = [4, 2, 1, 0, 0, 0][y]
			if x < inset or x >= wide - inset:
				continue
			var color := METAL if band or y == lid_tall - 1 or x == inset or x == wide - inset - 1 else WOOD.lightened(0.08)
			if flown > 0.5:
				# Open, he looks into it from below.
				color = color.darkened(0.35)
			draw_rect(Rect2(lid_at + Vector2(x * BLOCK, y * BLOCK * lid_squash), Vector2(BLOCK, BLOCK * lid_squash + 0.5)), color)
	if not _opened:
		# Light leaks out under the lid.
		draw_rect(Rect2(corner + Vector2(0, -2.0), Vector2(wide * BLOCK, 4.0)), Color(GOLD, _age / SHAKE))


func _draw_prizes(font: Font) -> void:
	var count := _prizes.size()
	if count == 0:
		return
	var step := minf(TILE + TILE_GAP, (size.x - 80.0) / count)
	var scale_down := step / (TILE + TILE_GAP)
	var side := TILE * scale_down
	var left := (size.x - step * count) / 2.0 + (step - side) / 2.0
	var top := size.y * 0.29
	for i: int in mini(_shown, count):
		var prize := _prizes[i]
		var since := _age - (SHAKE + 0.25 + TILE_GAPS[tier] * i)
		var pop := 1.0 + (0.5 if prize.is_special() else 0.3) * maxf(0.0, 1.0 - since / 0.16)
		var rect := Rect2(Vector2(left + step * i, top), Vector2(side, side)).grow(side * (pop - 1.0) / 2.0)
		var color := prize.color()
		if prize.is_special():
			# A pillar of its colour, as rare loot has on the ground.
			var pulse := 0.75 + sin(_age * 4.0 + i) * 0.25
			draw_rect(Rect2(rect.position.x + rect.size.x * 0.25, top - 70.0, rect.size.x * 0.5, 70.0 + side), Color(color, 0.14 * pulse))
		draw_rect(rect, Color(0.05, 0.06, 0.1, 0.95))
		draw_rect(rect, color, false, 3.0 if prize.is_special() else 2.0)
		_draw_prize(prize, rect.grow(-side * 0.14))
		var words := prize.title()
		draw_multiline_string(font, Vector2(rect.get_center().x - (step - 4.0) / 2.0, top + side + 20.0), words, HORIZONTAL_ALIGNMENT_CENTER, step - 4.0, 13, 3, color)


func _draw_prize(prize: Loot, rect: Rect2) -> void:
	match prize.kind:
		Loot.Kind.GOLD:
			for i: int in 5:
				var at := rect.get_center() + Vector2((i % 3 - 1) * rect.size.x * 0.24, rect.size.y * 0.16 - (i / 3) * rect.size.y * 0.26)
				draw_circle(at + Vector2(0, 3), rect.size.x * 0.17, Loot.GOLD_COLOR.darkened(0.55))
				draw_circle(at, rect.size.x * 0.17, Loot.GOLD_COLOR)
				draw_circle(at - Vector2(2, 2), rect.size.x * 0.07, Loot.GOLD_COLOR.lightened(0.6))
		Loot.Kind.BLOOD:
			draw_circle(rect.get_center() + Vector2(0, rect.size.y * 0.1), rect.size.x * 0.3, prize.color().darkened(0.4))
			draw_circle(rect.get_center() + Vector2(0, rect.size.y * 0.08), rect.size.x * 0.24, prize.color())
			draw_colored_polygon([rect.get_center() + Vector2(-rect.size.x * 0.2, 0), rect.get_center() + Vector2(rect.size.x * 0.2, 0), rect.get_center() + Vector2(0, -rect.size.y * 0.42)], prize.color())
		Loot.Kind.RUNE:
			ItemArt.draw_rune(self, rect, prize.rune)
		Loot.Kind.BRACER:
			ItemArt.draw_bracer(self, rect, prize.bracer)
		Loot.Kind.ARMOR:
			ItemArt.draw_armor(self, rect, prize.armor)
		Loot.Kind.THREAD, Loot.Kind.EMBER:
			ItemArt.draw_orb(self, rect, Orb.create(Orb.Kind.THREAD if prize.kind == Loot.Kind.THREAD else Orb.Kind.EMBER))
