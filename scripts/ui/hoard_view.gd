class_name HoardView
extends Control
## The opening of a hoard, the one golden chest of a map, as a gamble: the fight stands still, the lid flies,
## and three collectable cards (DealtCard) stand side by side over the chest, each with a reel in its window. Two spin and land on a prize each. The third stays dark unless the
## hoard is a rich one or a king's: then it catches light and spins too. Then he takes ONE of what they
## landed on, each card saying what its prize is and does: the mouse or left and right pick a card, a click or the accept key takes it. Any key lands
## every reel at once before that. There is no way out but to choose.

signal chosen(prize: Loot)

const GOLD := Palette.GOLD
const TITLES: Array[String] = ["A hoard", "A rich hoard", "A king's hoard"]
const TITLE_COLORS: Array[Color] = [Palette.GOLD, Color(1.0, 0.92, 0.6), Color(1.0, 0.97, 0.85)]
const REELS := 3
## The chest shakes this long before its lid flies and the reels start.
const SHAKE := 0.45
## When each reel lands, in seconds from the start. The third waits for the second, then makes him wait.
const LANDS: Array[float] = [1.25, 1.95, 3.45]
## Until then the third reel flickers: will it light?
const TEASE_ENDS := 2.5
## Pictures that run past before a reel lands.
const SPINS: Array[int] = [14, 20, 22]
const QUIET := Palette.QUIET
## No key closes it sooner than this, so the blow that opened the chest does not skip it.
const DEAF := 0.3
const RAYS: Array[int] = [8, 12, 18]
const COINS: Array[int] = [26, 44, 80]
## The cards stand side by side, right of the middle: his bracer and numbers are left of them, and what a prize
## does in full stands on their right.
const CARD_GAP := 18.0
const CARD_SHIFT := 26.0
## A picture in a card's window, and how far apart two of them run.
const PICTURE := 112.0
const RUN := 150.0
## A support he may give up, and what lies between two of them.
const SWAP_LINE := 38.0
const SWAP_GAP := 10.0
const PANEL := Palette.PANEL
## Pixels of one block of the chest.
const BLOCK := 7.0
## Golden, as it stands on the map.
const WOOD := Chest.HOARD_WOOD
const METAL := Chest.HOARD_METAL

## A fallen boss's prize has a look of its own: no chest and no coins, his crown in a red light.
const BOSS_COLOR := Color(1.0, 0.45, 0.4)
const BOSS_TITLE := Color(1.0, 0.8, 0.72)
## Left of the cards in both menus: the bracer he wears and what he is worth, so the choice is an informed one.
const MORE := Palette.BETTER
const LESS := Palette.WORSE
const HIS_AT := Vector2(18.0, 176.0)
const HIS_WIDE := 196.0
const HIS_STEP := 24.0

var tier := 0
## Whose numbers stand beside the prizes. Without one only the bracer is shown.
var player: Player
## Whose gear the prizes are compared with.
var inventory: Inventory
## A common chest, not the map's hoard.
var plain := false
## Whose hoard it is, when it is a boss's. "" for a chest's own title.
var words := ""
## It is his waking bracer that offers, not a boss: its own light instead of the boss's red.
var wakes := false
## Beside the reels: what the gear under the cursor would change, and what he wears there now.
var _compare := RichTextLabel.new()
var _compared: Loot
var _prizes: Array[Loot] = []
## A support rune he took that has no socket: he is choosing which of his supports it replaces.
var _swap: Loot
## The support he chose to destroy for the rune he took, or null.
var replaced: Rune
## What runs past on each reel; its last picture is the prize.
var _strips: Array[Array] = []
var _age := 0.0
## How many reels have landed, and the picture each showed last, for their sounds.
var _landed := 0
## How far the cards shake now, in pixels.
var _shake := 0.0
## What each card says now, so it is printed only when that changes.
var _told: Array[Loot] = [null, null, null]
var _ticked: Array[int] = [0, 0, 0]
var _opened := false
var _lit := false
## The reel whose prize he is about to take.
var _cursor := 0
## The card he left for "Leave them all".
var _from := 0
## Each is [place, speed, size], thrown when the lid flies.
var _coins: Array[Array] = []
var _dice := RandomNumberGenerator.new()
## One for each reel, which runs in its window.
var _cards: Array[DealtCard] = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for reel: int in REELS:
		var card := DealtCard.new()
		# This view walks them itself.
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_mode = Control.FOCUS_NONE
		card.draw_window = _draw_strip.bind(reel)
		card.jolted.connect(func(far: float) -> void: _shake = maxf(_shake, far))
		add_child(card)
		_cards.append(card)
	_compare.bbcode_enabled = true
	_compare.fit_content = true
	_compare.scroll_active = false
	_compare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compare.add_theme_font_size_override(&"normal_font_size", TypeScale.BODY)
	_compare.add_theme_color_override(&"default_color", Palette.TEXT)
	add_child(_compare)
	hide()


## A fallen boss's prize, not a chest's.
func is_boss() -> bool:
	return words != ""


func _hue() -> Color:
	return Awakening.COLOR if wakes else BOSS_COLOR


## What he wears in his bracer, top to bottom: [rune or null for an empty socket, what it is]. The main rune first.
static func bracer_lines(bracer: Bracer) -> Array[Array]:
	var lines: Array[Array] = []
	var main := bracer.main_rune()
	if main != null:
		lines.append([main, "Main rune, level %d" % main.level])
	for socket: int in bracer.socket_count:
		var rune := bracer.sockets[socket]
		if rune == null:
			lines.append([null, "Empty socket"])
		elif rune != main:
			lines.append([rune, "Support, level %d" % rune.level if not rune.is_skill() else "Skill, level %d" % rune.level])
	return lines


## What he is worth right now, as [name, number]: the few numbers a prize is weighed against.
static func stat_lines(p_player: Player) -> Array[Array]:
	var bag := p_player.inventory
	return [
		["Health", "%d / %d" % [ceili(p_player.health), roundi(p_player.max_health())]],
		["Attack power", "%d" % roundi(bag.bracer.power())],
		["Critical hits", "%d%%" % roundi(p_player.crit_chance() * 100.0)],
		["Run speed", "%d" % roundi(p_player.run_speed())],
		["Dodges", "%d" % p_player.max_dodges()],
		["Level", "%d" % bag.growth.level()],
		["Artifacts", "%d" % bag.artifacts.held.size()],
	]


## Whether a number in his panel went up (1), down (-1) or stayed (0): by the last figure written, so health
## goes by the most he can have.
static func way(was: String, now: String) -> int:
	var before := was.get_slice(" ", was.get_slice_count(" ") - 1).to_float()
	var after := now.get_slice(" ", now.get_slice_count(" ") - 1).to_float()
	return signi(roundi(after - before))


## His numbers as they would stand with this prize taken: an artifact held, a support in its empty socket, a rune
## he has a level higher, a support in the place of the one he would give up for it. Tried on and taken off
## again, with no word to anyone. A support that must replace one, before he has said which, and what changes
## no number (an orb) leave them as they are.
static func stat_lines_with(p_player: Player, prize: Loot, replaced: Rune = null) -> Array[Array]:
	var bag := p_player.inventory
	if prize == null:
		return stat_lines(p_player)
	if prize.kind == Loot.Kind.ARTIFACT and not bag.artifacts.has(prize.artifact):
		bag.artifacts.held.append(prize.artifact)
		bag.bless()
		var with_it := stat_lines(p_player)
		bag.artifacts.held.erase(prize.artifact)
		bag.bless()
		return with_it
	if prize.kind == Loot.Kind.RUNE:
		var owned := bag.find_rune(prize.rune.id)
		if owned != null:
			owned.level += prize.rune.level
			var grown := stat_lines(p_player)
			owned.level -= prize.rune.level
			return grown
		var socket := bag.open_socket_for(prize.rune)
		if socket >= 0 and not prize.rune.is_skill():
			# A support he lacks may open its own socket: the numbers are those of the bracer with it open.
			var opens := socket >= bag.bracer.socket_count
			var links_were := bag.bracer.links.duplicate()
			# Nothing is told of it (no signal): this runs each frame the card is looked at.
			if opens:
				bag.bracer.socket_count += 1
				bag.bracer.pack_links()
				bag.bracer.regrade()
			bag.bracer.sockets[socket] = prize.rune
			var fed := stat_lines(p_player)
			bag.bracer.sockets[socket] = null
			if opens:
				bag.bracer.socket_count -= 1
				bag.bracer.links = links_were
				bag.bracer.regrade()
			return fed
		var given_up := bag.bracer.sockets.find(replaced) if replaced != null and bag.swap_choices(prize.rune).has(replaced) else -1
		if given_up >= 0:
			bag.bracer.sockets[given_up] = prize.rune
			var swapped := stat_lines(p_player)
			bag.bracer.sockets[given_up] = replaced
			return swapped
	return stat_lines(p_player)


## The prize his numbers are shown with: the one under the cursor, once he is choosing.
func previewed() -> Loot:
	if _swap != null:
		return _swap
	return _prizes[_cursor] if is_choosing() and _cursor >= 0 and _cursor < _prizes.size() else null


## The support under the cursor while he chooses which one the rune he took replaces. Null on "back".
func given_up() -> Rune:
	var choices := swap_choices()
	return choices[_cursor] if _cursor >= 0 and _cursor < choices.size() else null


## His bracer and his numbers, left of the cards.
func _draw_his(font: Font) -> void:
	if inventory == null:
		return
	var at := HIS_AT
	var panel := Rect2(at - Vector2(8, 26), Vector2(HIS_WIDE + 10.0, 0.0))
	var lines := bracer_lines(inventory.bracer)
	var stats: Array[Array] = stat_lines(player) if player != null else ([] as Array[Array])
	var prize := previewed()
	var would: Array[Array] = stat_lines_with(player, prize, given_up()) if player != null and prize != null else stats
	panel.size.y = 30.0 + lines.size() * 40.0 + (34.0 + stats.size() * HIS_STEP if not stats.is_empty() else 0.0) + 8.0
	draw_rect(panel, Color(PANEL, 0.82))
	draw_rect(panel, Palette.BORDER, false, 2.0)
	draw_string(font, at, "Your bracer", HORIZONTAL_ALIGNMENT_LEFT, HIS_WIDE, TypeScale.BODY, GOLD)
	at.y += 12.0
	for line: Array in lines:
		var rune: Rune = line[0]
		var tile := Rect2(at, Vector2(30, 30))
		draw_rect(tile, Color(0, 0, 0, 0.45))
		draw_rect(tile, Color(rune.color if rune != null else QUIET, 0.7), false, 2.0)
		if rune != null:
			draw_texture_rect(RuneArt.texture(rune), tile.grow(-3.0), false)
			draw_string(font, at + Vector2(38, 13), rune.title, HORIZONTAL_ALIGNMENT_LEFT, HIS_WIDE - 40.0, TypeScale.SMALL, rune.color)
		draw_string(font, at + Vector2(38, 13 if rune == null else 28), line[1], HORIZONTAL_ALIGNMENT_LEFT, HIS_WIDE - 40.0, 12, Palette.TEXT)
		at.y += 40.0
	if stats.is_empty():
		return
	at.y += 22.0
	draw_string(font, at, "You", HORIZONTAL_ALIGNMENT_LEFT, HIS_WIDE, TypeScale.BODY, GOLD)
	for i: int in stats.size():
		var stat := stats[i]
		at.y += HIS_STEP
		draw_string(font, at, stat[0], HORIZONTAL_ALIGNMENT_LEFT, HIS_WIDE, TypeScale.SMALL, QUIET)
		# What the prize under the cursor would make of a number stands in its place: green and up for more,
		# red and down for less. Every number here is one he wants more of.
		if would[i][1] != stat[1]:
			var more := way(stat[1], would[i][1]) > 0
			draw_string(font, at, "%s %s" % ["↑" if more else "↓", would[i][1]], HORIZONTAL_ALIGNMENT_RIGHT, HIS_WIDE - 6.0, TypeScale.SMALL, MORE if more else LESS)
		else:
			draw_string(font, at, stat[1], HORIZONTAL_ALIGNMENT_RIGHT, HIS_WIDE - 6.0, TypeScale.SMALL, Palette.TEXT)


## Where the chest stood, a fallen boss leaves his crown in a red light.
func _draw_crown(at: Vector2, since: float) -> void:
	var risen := clampf(since / 0.4, 0.0, 1.0) if _opened else 0.0
	var side := 92.0
	var bob := sin(_age * 2.2) * 4.0 * risen
	var place := Rect2(at + Vector2(-side / 2.0, -side - 10.0 - 26.0 * risen + bob), Vector2(side, side))
	draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 92.0, Color(0, 0, 0, 0.5))
	draw_arc(Vector2.ZERO, 98.0, 0.0, TAU, 48, Color(_hue(), 0.35 + 0.35 * risen), 4.0)
	draw_set_transform(Vector2.ZERO)
	# His own bracer stands where a boss's crown would: it is the bracer that gives.
	draw_texture_rect(RuneArt.picture(&"cuff" if wakes else &"crown", _hue().lerp(Color.WHITE if wakes else GOLD, 0.5 * risen)), place, false, Color(1, 1, 1, 0.55 + 0.45 * risen))


## Where a prize's card stands: side by side.
func _card(reel: int) -> Rect2:
	var wide := REELS * DealtCard.FACE.x + (REELS - 1) * CARD_GAP
	return Rect2(Vector2((size.x - wide) / 2.0 - CARD_SHIFT + reel * (DealtCard.FACE.x + CARD_GAP), size.y * 0.245), DealtCard.FACE)


## The pictures that run down through a card's window: the one in it slides out below while the next comes in from
## above. The third, not yet lit, is barred.
func _draw_strip(canvas: CanvasItem, hole: Rect2, reel: int) -> void:
	if not _opened:
		return
	if reel >= _prizes.size() or (reel == 2 and not _lit):
		_draw_bars(canvas, hole)
		return
	var place := _place(reel)
	var strip: Array = _strips[reel]
	var first := mini(int(place), strip.size() - 1)
	var slid := place - first
	for step: int in 2:
		if first + step < strip.size():
			_draw_picture(canvas, strip[first + step], Rect2(hole.get_center() - Vector2.ONE * PICTURE / 2.0 + Vector2(0.0, (slid - step) * RUN), Vector2.ONE * PICTURE))


## Shut. While the others spin it flickers: it may yet light.
func _draw_bars(canvas: CanvasItem, hole: Rect2) -> void:
	var teasing := _age >= LANDS[1] and _age < TEASE_ENDS
	var flicker := 0.5 + 0.5 * sin(_age * 38.0) if teasing else 0.0
	for bar: int in 3:
		canvas.draw_rect(Rect2(hole.size.x * (0.25 + 0.25 * bar) - 4.0, 12.0, 8.0, hole.size.y - 24.0), GOLD.darkened(0.6).lerp(GOLD, flicker))


## A prize on a card: its picture alone. The ground behind it is the card's.
func _draw_picture(canvas: CanvasItem, prize: Loot, rect: Rect2) -> void:
	match prize.kind:
		Loot.Kind.RUNE:
			canvas.draw_texture_rect(RuneArt.texture(prize.rune), rect, false)
			if prize.rune.level > 1:
				ItemArt.draw_count(canvas, rect, prize.rune.level)
		Loot.Kind.ARTIFACT:
			canvas.draw_texture_rect(RuneArt.picture(StringName("relic_%s" % prize.artifact), Artifacts.tint(prize.artifact)), rect, false)
		_:
			_draw_prize(canvas, prize, rect)


## How rare a prize's card looks, by the places of Growth.TIERS. Prizes have no rarity of their own: it is a look and
## nothing more. An artifact with a great boon and a price is legendary, a rune is epic, the rest are plain.
static func rank_of(prize: Loot) -> int:
	match prize.kind:
		Loot.Kind.ARTIFACT:
			return 3 if Artifacts.has_price(prize.artifact) else 0
		Loot.Kind.RUNE:
			return 2
	return 0


## Makes the cards say what is known: nothing while a reel spins, all of it once it has landed.
func _tell_cards() -> void:
	for reel: int in REELS:
		var card := _cards[reel]
		card.visible = _opened and _swap == null
		card.position = _card(reel).position + (Vector2(sin(_age * 90.0), cos(_age * 71.0)) * _shake * Settings.screen_effects).round()
		var has := reel < _prizes.size()
		var done := has and _age >= LANDS[reel]
		card.spinning = _opened and not done and (has or _age < TEASE_ENDS)
		card.lit = has and is_choosing() and reel == _cursor
		card.aside = (reel == 2 and not _lit) or (is_choosing() and not card.lit)
		var rank := rank_of(_prizes[reel]) if has else 0
		if has and not done and DealtCard.CHARGE[rank] > 0.0 and _age > LANDS[reel] - DealtCard.CHARGE[rank]:
			# It is slowing down on something great.
			card.tremble(1.0 - (LANDS[reel] - _age) / DealtCard.CHARGE[rank], rank)
		var said := _prizes[reel] if done else null
		if said == _told[reel]:
			continue
		_told[reel] = said
		card.title = said.title() if done else ""
		card.body = card_words(said) if done else ""
		# A support that would not feed his skill says so on the card itself, in the Gear screen's own words and
		# colour. So does a rune he has already, and a skill rune that would take the place of the skill he casts.
		var corner := corner_of(said) if done else ["", QUIET]
		card.note = corner[0]
		card.note_color = corner[1]
		card.color = said.color() if done else GOLD.darkened(0.3)
		card.rank = rank if done else 0


## Spins for these prizes, the least of them first, so the best lands last.
func open(prizes: Array[Loot], p_tier: int) -> void:
	tier = clampi(p_tier, 0, TITLES.size() - 1)
	_prizes = prizes.slice(0, REELS)
	_prizes.sort_custom(func(a: Loot, b: Loot) -> bool: return worth(a) < worth(b))
	_age = 0.0
	_landed = 0
	_ticked = [0, 0, 0]
	_opened = false
	_lit = false
	# On the best of them, which landed last.
	_cursor = _prizes.size() - 1
	_from = _cursor
	_swap = null
	replaced = null
	_compared = null
	_compare.hide()
	_coins.clear()
	_dice.seed = 7 + tier
	for card: DealtCard in _cards:
		card.hide()
	_strips.clear()
	for reel: int in _prizes.size():
		var strip: Array[Loot] = []
		for i: int in SPINS[reel]:
			# What might have been: mostly plain things, now and then a treasure to wish for.
			strip.append(Loot.treasure(1, _dice) if _dice.randf() < 0.2 else Loot.prize(1, 0.0, _dice))
		strip.append(_prizes[reel])
		_strips.append(strip)
	show()
	queue_redraw()


## Where a prize stands among the reels: gold first, then orbs, runes and gear by rarity.
static func worth(loot: Loot) -> int:
	match loot.kind:
		Loot.Kind.GOLD:
			return 0
		Loot.Kind.BLOOD:
			return 1
		Loot.Kind.THREAD, Loot.Kind.EMBER, Loot.Kind.AWL:
			return 2
		Loot.Kind.ROOM:
			return 4
		Loot.Kind.RUNE:
			return 5
		Loot.Kind.ARTIFACT:
			return 6
	# Plain and magic gear before a rune, rare and mythic gear after it.
	return 3 + int(loot.gear().rarity) if loot.gear().rarity <= Gear.Rarity.MAGIC else 4 + int(loot.gear().rarity)


## Seconds from the start until every reel has landed, or the third has gone dark.
func shown_after() -> float:
	return LANDS[2] if _prizes.size() >= REELS else TEASE_ENDS


## The best of some prizes: what he is handed where there is no ceremony.
static func best(prizes: Array[Loot]) -> Loot:
	var found := prizes[0]
	for prize: Loot in prizes:
		if worth(prize) > worth(found):
			found = prize
	return found


## The row of his supports, one of which the rune he took replaces, and the way back.
func _draw_swap(font: Font) -> void:
	_title("Replace which?", GOLD)
	_say(font, Vector2(0, size.y * 0.13 + 52.0), "%s takes its socket. The one you choose is destroyed." % _swap.rune.title, TypeScale.LEAD, QUIET, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var choices := swap_choices()
	for choice: int in choices.size():
		var rune := choices[choice]
		var card := swap_rect(choice)
		var on := choice == _cursor
		Paper.sheet(self, card)
		draw_rect(card, PANEL)
		_frame(card, on)
		var base := card.position.y + card.size.y / 2.0 + 6.0
		_say(font, Vector2(card.position.x + 14.0, base), rune.title, TypeScale.LIST, rune.color)
		_say(font, Vector2(card.position.x + 14.0, base), "Level %d   %s" % [rune.level, rune.short], TypeScale.SMALL, Palette.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, card.size.x - 28.0)
	_button(leave_rect(), "Keep them", _cursor >= choices.size())


## How many reels show their prize.
func landed() -> int:
	return _landed


## Whether every reel has landed and he may take one.
func is_choosing() -> bool:
	return visible and _age >= shown_after()


## Every key and the mouse come here while it is open.
func handle(event: InputEvent) -> void:
	if _age < DEAF:
		return
	if not is_choosing():
		# Any key or button lands every reel at once.
		if event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion:
			_age = shown_after()
			_step(0.0)
		return
	if _swap != null:
		_handle_swap(event)
		return
	if event.is_action_pressed(&"ui_cancel"):
		# The way out is on the screen, so Esc takes it, as the rule for every such screen says.
		leave()
		return
	if event is InputEventMouse:
		if leave_rect().has_point((event as InputEventMouse).position):
			if _cursor != _prizes.size():
				_cursor = _prizes.size()
				UiSound.move()
			if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				leave()
			return
		for reel: int in _prizes.size():
			if _card(reel).grow(CARD_GAP / 2.0).has_point((event as InputEventMouse).position):
				if _cursor != reel:
					_cursor = reel
					UiSound.move()
				if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					take(reel)
		return
	# The cards stand side by side with "Leave them all" below: left and right walk the cards, round and round, and
	# up or down goes to the way out and back to the card he was on.
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			if _cursor < _prizes.size():
				_from = _cursor
				_cursor = _prizes.size()
			else:
				_cursor = clampi(_from, 0, _prizes.size() - 1)
			UiSound.move()
			return
		if event.is_action_pressed(&"ui_left" if way < 0 else &"ui_right") or event.is_action_pressed(&"move_left" if way < 0 else &"move_right"):
			# From the way out under them, left is the last card and right the first.
			_cursor = (_prizes.size() - 1 if way < 0 else 0) if _cursor >= _prizes.size() else posmod(_cursor + way, _prizes.size())
			UiSound.move()
			return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"dodge"):
		take(_cursor)


## Where "Leave them all" stands, under the cards.
func leave_rect() -> Rect2:
	return Rect2(size.x / 2.0 - CARD_SHIFT - 110.0, size.y - 58.0, 220.0, 36.0)


## The supports he may give up for the rune he took.
func swap_choices() -> Array[Rune]:
	if _swap == null or inventory == null:
		return []
	return inventory.swap_choices(_swap.rune)


## Whether he is choosing which support the rune he took replaces.
func is_swapping() -> bool:
	return _swap != null


## Where a support he may give up stands: one line each, a list where the reels were.
func swap_rect(choice: int) -> Rect2:
	var first := _card(0)
	return Rect2(first.position.x, first.position.y + choice * (SWAP_LINE + SWAP_GAP), _card(REELS - 1).end.x - first.position.x, SWAP_LINE)


## He gives up this support for the rune he took.
func replace(choice: int) -> void:
	var choices := swap_choices()
	if choice < 0 or choice >= choices.size():
		return
	replaced = choices[choice]
	var prize := _swap
	_swap = null
	Sound.play(&"power_up")
	hide()
	chosen.emit(prize)


## Back to the three: he keeps his supports and may take another prize.
func keep() -> void:
	if _swap == null:
		return
	_cursor = _prizes.find(_swap)
	_swap = null
	UiSound.back()
	queue_redraw()


func _handle_swap(event: InputEvent) -> void:
	var count := swap_choices().size()
	if event.is_action_pressed(&"ui_cancel"):
		keep()
		return
	if event is InputEventMouse:
		var pressed := event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if leave_rect().has_point((event as InputEventMouse).position):
			if _cursor != count:
				_cursor = count
				UiSound.move()
			if pressed:
				keep()
			return
		for choice: int in count:
			if swap_rect(choice).has_point((event as InputEventMouse).position):
				if _cursor != choice:
					_cursor = choice
					UiSound.move()
				if pressed:
					replace(choice)
		return
	# A list, and under it the way back: up and down walk all of it, round and round.
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			_cursor = posmod(_cursor + way, count + 1)
			UiSound.move()
			return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"dodge"):
		if _cursor >= count:
			keep()
		else:
			replace(_cursor)


## He takes none of them.
func leave() -> void:
	if not is_choosing():
		return
	UiSound.back()
	hide()
	chosen.emit(null)


## What stands beside the reels for a prize: nothing for an orb. A rune says all it does there, its cost too:
## its card has room for a word or two only.
func compare_words(prize: Loot) -> String:
	if inventory == null or prize == null:
		return ""
	if prize.kind == Loot.Kind.RUNE:
		return "%s\n%s\n%s\n\n%s" % [BuildText.colored(prize.rune.title, prize.color().to_html(false)), BuildText.quiet("Skill rune" if prize.rune.is_skill() else "Support rune"), prize.rune.description, BuildText.quiet(inventory.rune_fate(prize.rune))]
	if prize.kind == Loot.Kind.ARTIFACT:
		return "%s\n%s\n%s\n\n%s" % [BuildText.colored(prize.title(), prize.color().to_html(false)), BuildText.quiet(tag(prize)), Artifacts.says(prize.artifact),
			BuildText.quiet("Yours for the whole hunt. It replaces nothing.")]
	if prize.gear() == null:
		return ""
	var hint := "Taking it destroys what you wear."
	return "%s\n%s" % [BuildText.colored(prize.bracer.title, prize.color().to_html(false)), BuildText.bracer(inventory.preview(prize.bracer), inventory.bracer, inventory.lost_runes(prize.bracer), hint)]


func _refresh_compare() -> void:
	var prize: Loot = _prizes[_cursor] if is_choosing() and _cursor < _prizes.size() else null
	if _swap != null:
		# What he took stays beside the row while he chooses what it costs.
		prize = _swap
	if prize == _compared and _compare.visible == (compare_words(prize) != ""):
		return
	_compared = prize
	_compare.text = compare_words(prize)
	_compare.visible = _compare.text != ""
	_compare.position = Vector2(_card(REELS - 1).end.x + 24.0, _card(0).position.y)
	_compare.size = Vector2(maxf(200.0, size.x - _compare.position.x - 16.0), 0.0)


## He takes the prize of this reel, and the rest is gone.
func take(reel: int) -> void:
	if not is_choosing():
		return
	if reel >= _prizes.size():
		leave()
		return
	var prize := _prizes[reel]
	if prize.kind == Loot.Kind.RUNE and inventory != null and not inventory.swap_choices(prize.rune).is_empty():
		# It has no socket of its own: he says which support it replaces, or thinks again.
		_swap = prize
		_cursor = 0
		UiSound.accept()
		queue_redraw()
		return
	Sound.play(&"power_up")
	hide()
	chosen.emit(prize)


func _process(delta: float) -> void:
	if visible:
		_step(delta)
		_refresh_compare()


func _step(delta: float) -> void:
	_age += delta
	_shake = maxf(0.0, _shake * exp(-9.0 * delta) - delta)
	if not _opened and _age >= SHAKE:
		_opened = true
		Sound.play(&"equip")
		# The cards fly out of it, their reels already running.
		for reel: int in REELS:
			_cards[reel].enter(reel * 0.08, Vector2(size.x / 2.0 - CARD_SHIFT, size.y * 0.84) - _card(reel).get_center(), reel)
		for i: int in COINS[tier]:
			_coins.append([Vector2(_dice.randf_range(-60.0, 60.0), 0.0), Vector2(_dice.randf_range(-260.0, 260.0), _dice.randf_range(-760.0, -360.0)), _dice.randf_range(4.0, 7.0)])
	for coin: Array in _coins:
		coin[1] += Vector2(0.0, 1500.0) * delta
		coin[0] += coin[1] * delta
	if not _lit and _prizes.size() >= REELS and _age >= TEASE_ENDS:
		# The third reel catches light: the hoard is more than it seemed.
		_lit = true
		Sound.play(&"norns" if tier == 2 else &"anvil")
	for reel: int in _prizes.size():
		var at := int(_place(reel))
		if at != _ticked[reel] and _age < LANDS[reel]:
			_ticked[reel] = at
			Sound.play(&"ui_move", -6.0, 0.9 + 0.5 * _turned(reel))
	while _landed < _prizes.size() and _age >= LANDS[_landed]:
		# A card that shines has a sound of its own. The rest climb.
		var rank := rank_of(_prizes[_landed])
		if DealtCard.SHOWN[rank] == &"":
			Sound.play(&"pickup_rare" if _prizes[_landed].is_special() else &"pickup", 0.0, pow(2.0, Drop.SCALE[_landed * 2] / 12.0))
		_cards[_landed].settle()
		_cards[_landed].burst(rank)
		_landed += 1
	_tell_cards()
	queue_redraw()


## When a reel starts to spin.
func _starts(reel: int) -> float:
	return TEASE_ENDS if reel == 2 else SHAKE


## How far a reel has turned, from 0 to 1.
func _turned(reel: int) -> float:
	return clampf((_age - _starts(reel)) / (LANDS[reel] - _starts(reel)), 0.0, 1.0)


## Which picture of its strip is in the window, with the fraction on its way out. Fast at first, then slower.
func _place(reel: int) -> float:
	return SPINS[reel] * (1.0 - pow(1.0 - _turned(reel), 3.0))


func _draw() -> void:
	var fade := minf(1.0, _age / 0.2)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.03, 0.06, 0.84 * fade) if wakes else Color(0.05, 0.0, 0.02, 0.84 * fade) if is_boss() else Color(Palette.DARK, Palette.DIM_ALPHA * fade))
	var chest_at := Vector2(size.x / 2.0 - CARD_SHIFT, size.y * 0.88)
	var since := _age - SHAKE
	if _opened:
		_draw_rays(chest_at - Vector2(0, 40), since)
	if is_boss():
		_draw_crown(chest_at, since)
	else:
		_draw_chest(chest_at, since)
	for coin: Array in ([] as Array[Array]) if is_boss() else _coins:
		var at: Vector2 = chest_at - Vector2(0, 60) + coin[0]
		if at.y < size.y:
			draw_circle(at + Vector2(0, 2), coin[2], GOLD.darkened(0.5))
			draw_circle(at, coin[2], GOLD)
			draw_circle(at - Vector2(1.5, 1.5), float(coin[2]) * 0.4, GOLD.lightened(0.6))
	var font := get_theme_default_font()
	_draw_his(font)
	if _swap != null:
		_draw_swap(font)
		return
	# Its name comes last, once it is known how rich it was.
	var known := _age - shown_after()
	if known >= 0.0:
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - known / 0.18)
		var words := self.words if self.words != "" else "A chest" if plain else TITLES[tier]
		_title(words, (Awakening.COLOR.lightened(0.5) if wakes else BOSS_TITLE) if is_boss() else TITLE_COLORS[tier], pop)
		_say(font, Vector2(0, size.y * 0.13 + 52.0), "Take one.", TypeScale.LEAD, QUIET, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_button(leave_rect(), "Leave them all", _cursor == _prizes.size())


## The screen's name over the cards, cut in the title's letters where they have every one of its signs.
func _title(words: String, color: Color, pop := 1.0) -> void:
	var middle := Vector2(size.x / 2.0, size.y * 0.13)
	if RuneTitle.missing(words.to_upper()) != "":
		_say(get_theme_default_font(), Vector2(0, middle.y + 15.0), words, TypeScale.BANNER, color, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	var height := TypeScale.CARVED_BANNER * pop
	RuneTitle.carve(self, words.to_upper(), Vector2(middle.x - RuneTitle.width_of(words.to_upper(), height) / 2.0, middle.y - height / 2.0), height, TypeScale.weight_of(TypeScale.CARVED_BANNER) * pop, color)


## Plain words with the outline every screen's words have.
func _say(font: Font, at: Vector2, said: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	draw_string_outline(font, at, said, align, wide, font_size, TypeScale.outline_of(font_size), Palette.outline())
	draw_string(font, at, said, align, wide, font_size, color)


## The way out under the cards: carved words, lit and underlined when the mark is on them.
func _button(rect: Rect2, label: String, marked: bool) -> void:
	var height := float(TypeScale.CARVED_LIST)
	var wide := RuneTitle.width_of(label.to_upper(), height)
	var at := Vector2(rect.get_center().x - wide / 2.0, rect.get_center().y - height / 2.0)
	var color := Palette.LIT if marked else Palette.IDLE
	if marked:
		draw_rect(rect, Color(Palette.LIT, CarvedButton.GLOW))
		draw_rect(Rect2(rect.position.x, rect.end.y - 2.0, rect.size.x, 2.0), Palette.LIT)
	RuneTitle.carve(self, label.to_upper(), at, height, TypeScale.weight_of(TypeScale.CARVED_LIST), color)


## The frame of a card: the palette's edge, or the lit edge and a band of light on the one he is about to take.
func _frame(rect: Rect2, marked: bool, edge := Palette.BORDER) -> void:
	if marked:
		var near := Color(Palette.LIT, CarvedButton.GLOW * 2.2)
		var far := Color(Palette.LIT, 0.0)
		draw_polygon([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)], [near, far, far, near])
	draw_rect(rect.grow(-1.5), Palette.LIT if marked else edge, false, 3.0)


func _draw_rays(at: Vector2, since: float) -> void:
	var grown := minf(1.0, since / 0.3)
	# More light once the third reel has caught it.
	var shown := tier if _lit or _age >= shown_after() else 0
	var count := RAYS[shown]
	for i: int in count:
		var angle := i * TAU / count + since * 0.35
		var half := TAU / count * 0.22
		var reach := (620.0 + 80.0 * sin(since * 2.0 + i)) * grown
		var bright := Color(_hue() if is_boss() else TITLE_COLORS[shown], 0.14 + 0.05 * shown)
		draw_polygon([at, at + Vector2.from_angle(angle - half) * reach, at + Vector2.from_angle(angle + half) * reach], [bright, Color(bright, 0.0), Color(bright, 0.0)])
	draw_circle(at, 90.0 * grown, Color(_hue() if is_boss() else GOLD, 0.16))
	draw_circle(at, 55.0 * grown, Color(_hue() if is_boss() else GOLD, 0.2))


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


## Room on a card for what kind of thing it is: the longest is the one below.
const TAG_ROOM := 196.0
const MISFIT := "Doesn't fit your skill"


const LEVELS := "Levels up yours"
const REPLACES := "Replaces your skill"


## The words and the colour of a card's corner, for him who holds this bag: a rune says what taking it means
## for what he carries (red for no use, green for a gain, gold for a trade), all else what kind of thing it is.
func corner_of(prize: Loot) -> Array:
	if prize.kind == Loot.Kind.RUNE and inventory != null:
		if inventory.misfit(prize.rune):
			return [MISFIT, ItemTile.WORSE]
		if inventory.find_rune(prize.rune.id) != null:
			return [LEVELS, ItemTile.BETTER]
		if inventory.replaces_skill(prize.rune):
			return [REPLACES, GOLD]
	return [tag(prize), QUIET]


## The corner of a card: what kind of thing it is, or that it would do nothing for the skill he casts.
static func card_tag(prize: Loot, unfit: bool) -> String:
	return MISFIT if unfit else tag(prize)


## What kind of thing a prize is, in a word or two, for the corner of its card.
static func tag(prize: Loot) -> String:
	match prize.kind:
		Loot.Kind.ARTIFACT:
			# One that costs him something says so before he reads the line: it is not a plain gain.
			return "Artifact, at a price" if Artifacts.has_price(prize.artifact) else "Artifact"
		Loot.Kind.RUNE:
			return "Skill rune" if prize.rune.is_skill() else "Support rune"
		Loot.Kind.BRACER:
			return "Bracer"
		Loot.Kind.GOLD:
			return "Gold"
		Loot.Kind.ROOM:
			return "This room's prize"
		Loot.Kind.THREAD, Loot.Kind.EMBER, Loot.Kind.AWL:
			return "Orb"
	return ""


## What a prize does, for its card: the tag beside its name already says what kind of thing it is.
static func card_words(prize: Loot) -> String:
	match prize.kind:
		Loot.Kind.ARTIFACT:
			return Artifacts.says(prize.artifact)
		Loot.Kind.RUNE:
			return prize.rune.short
		Loot.Kind.BRACER:
			var words: PackedStringArray = ["%d sockets" % prize.bracer.socket_count]
			for mod: StatMod in prize.bracer.mods.slice(0, 3):
				words.append(mod.describe())
			return ",  ".join(words)
	return prize.says()


func _draw_prize(canvas: CanvasItem, prize: Loot, rect: Rect2, moved := Vector2.ZERO) -> void:
	rect.position += moved
	match prize.kind:
		Loot.Kind.GOLD:
			for i: int in 5:
				var at := rect.get_center() + Vector2((i % 3 - 1) * rect.size.x * 0.24, rect.size.y * 0.16 - (i / 3) * rect.size.y * 0.26)
				canvas.draw_circle(at + Vector2(0, 3), rect.size.x * 0.17, Loot.GOLD_COLOR.darkened(0.55))
				canvas.draw_circle(at, rect.size.x * 0.17, Loot.GOLD_COLOR)
				canvas.draw_circle(at - Vector2(2, 2), rect.size.x * 0.07, Loot.GOLD_COLOR.lightened(0.6))
		Loot.Kind.RUNE:
			ItemArt.draw_rune(canvas, rect, prize.rune)
		Loot.Kind.BRACER:
			ItemArt.draw_bracer(canvas, rect, prize.bracer)
		Loot.Kind.ARTIFACT:
			ItemArt.draw_artifact(canvas, rect, prize.artifact)
		Loot.Kind.ROOM:
			ItemArt.draw_picture(canvas, rect, RuneArt.picture(MapTableView.PRIZE_PICTURES[prize.reward], prize.color()), 0.8)
		Loot.Kind.THREAD, Loot.Kind.EMBER, Loot.Kind.AWL:
			ItemArt.draw_orb(canvas, rect, Orb.create(Loot.ORBS[prize.kind]))
