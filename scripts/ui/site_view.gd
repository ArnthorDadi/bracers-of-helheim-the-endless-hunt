class_name SiteView
extends Control
## A rest site on the hunt's map: no fight. He chooses one thing by the fire and goes on: to rest, which
## closes wounds, or to work on one rune of his bracer or one side weapon, which gains a level.
## Cards as at a level reached.

signal chosen(choice: int)

## What a card is: rest, a level for a rune in his bracer, a level for a side weapon.
enum Kind { REST, RUNE, SIDE }
## Rest is always the first card.
const REST := 0
const CARD := Vector2(640, 88)
const GAP := 12.0
## Between cards that had to be made lower to fit.
const LOW_GAP := 7.0
## Where the first card stands, and how far above the foot of the screen the last may end.
const TOP := 250.0
const FOOT := 16.0
## No key or click chooses sooner than this, in real seconds.
const DEAF := 0.4
const WORK_COLOR := Color(0.5, 0.75, 1.0)

var _player: Player
## What he chooses from (see `choices`).
var _choices: Array[Dictionary] = []
var _cursor := 0
var _opened_at := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


func open(player: Player) -> void:
	_player = player
	_choices = choices(player)
	# The cursor starts on what he needs more: rest when he is hurt, else the first thing to work on.
	_cursor = REST if player.health < player.max_health() * 0.7 or _choices.size() == 1 else 1
	_opened_at = Time.get_ticks_msec()
	show()
	queue_redraw()


## Every card for him as he stands there, rest first: its kind, what it raises (a Rune, or a side weapon's
## rise), its name, what it says, its colour.
static func choices(player: Player) -> Array[Dictionary]:
	var bag := player.inventory
	var gain := minf(player.max_health() - player.health, player.max_health() * MapOffer.SITE_HEAL)
	var found: Array[Dictionary] = [{"kind": Kind.REST, "title": "Rest", "color": MapOffer.SITE_COLOR, "short": "%d%% of your health back (+%d now)" % [roundi(MapOffer.SITE_HEAL * 100.0), roundi(gain)],
		"says": "Sleep by the fire: %d%% of your health back (+%d now)." % [roundi(MapOffer.SITE_HEAL * 100.0), roundi(gain)]}]
	for socket: int in bag.bracer.socket_count:
		var rune := bag.bracer.sockets[socket]
		# One that does nothing where it sits would gain a level for nothing: no card for it.
		if rune == null or bag.bracer.is_idle(socket) or bag.misfit(rune):
			continue
		var step := 15 if rune.is_skill() else 5
		var from := (rune.level - 1) * step
		var more := "%d%% to %d%% more damage%s" % [from, from + step, "" if rune.is_skill() else " for the skill it feeds"]
		found.append({"kind": Kind.RUNE, "rune": rune, "title": "Work on %s" % rune.title, "color": rune.color,
			"short": "Level %d to %d: %d%% to %d%% %s" % [rune.level, rune.level + 1, from, from + step, "damage" if rune.is_skill() else "skill damage"],
			"says": "%s rune, level %d to %d: %s." % ["Skill" if rune.is_skill() else "Support", rune.level, rune.level + 1, more]})
	for rise: int in bag.growth.sides():
		var level := bag.growth.held(rise)
		# One whose rune is the skill he casts now stays silent (Inventory.side_specs): no card for it.
		var cast := bag.bracer.main_rune()
		if level >= Growth.SIDE_MOST or (cast != null and cast.id == Growth.SIDE[rise - Growth.SIDE_BASE]):
			continue
		found.append({"kind": Kind.SIDE, "rise": rise, "rune": Growth.side_rune(rise), "title": "Work on %s" % bag.growth.side_title(rise), "color": Growth.color(rise),
			"short": "Level %d to %d: %d%% to %d%% power" % [level, level + 1, roundi(Growth.side_power(level) * 100.0), roundi(Growth.side_power(level + 1) * 100.0)],
			"says": "Side weapon, level %d to %d: it fires with %d%% of its power, not %d%%." % [level, level + 1, roundi(Growth.side_power(level + 1) * 100.0), roundi(Growth.side_power(level) * 100.0)]})
	return found


## The card at this place, or nothing: what Main acts on.
func choice(card: int) -> Dictionary:
	return _choices[card] if card >= 0 and card < _choices.size() else {}


func is_listening() -> bool:
	return visible and Time.get_ticks_msec() - _opened_at >= DEAF * 1000.0


func handle(event: InputEvent) -> void:
	if not is_listening():
		return
	if event is InputEventMouse:
		for card: int in _choices.size():
			if card_rect(card).has_point((event as InputEventMouse).position):
				if _cursor != card:
					_cursor = card
					Sound.play(&"ui_move")
				if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					take(card)
		return
	for way: int in [-1, 1]:
		if event.is_action_pressed(&"ui_up" if way < 0 else &"ui_down") or event.is_action_pressed(&"move_up" if way < 0 else &"move_down"):
			var next := clampi(_cursor + way, 0, _choices.size() - 1)
			if next != _cursor:
				_cursor = next
				Sound.play(&"ui_move")
			return
	if event.is_action_pressed(&"ui_accept"):
		take(_cursor)


func take(card: int) -> void:
	if not visible or card < 0 or card >= _choices.size():
		return
	hide()
	chosen.emit(card)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


## How far one card's top is from the next: as they come while they fit, closer when he has much to work on.
func card_step() -> float:
	return clampf((size.y - TOP - FOOT) / maxi(1, _choices.size()), LOW_GAP + 24.0, CARD.y + GAP)


## How high a card is. The gap between them shrinks with them.
func card_height() -> float:
	return card_step() - (GAP if card_step() >= CARD.y + GAP else LOW_GAP)


func card_rect(card: int) -> Rect2:
	return Rect2((size.x - CARD.x) / 2.0, TOP + card * card_step(), CARD.x, card_height())


func _draw() -> void:
	var age := (Time.get_ticks_msec() - _opened_at) / 1000.0
	var fade := minf(1.0, age / 0.15)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.DARK, Palette.DIM_ALPHA * fade))
	var font := get_theme_default_font()
	var title := "Rest site"
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	draw_string(font, Vector2((size.x - width) / 2.0, 150.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(MapOffer.SITE_COLOR, fade))
	var line := "No one hunts you here. Rest, or work on one thing: it gains a level. Then the way goes on."
	var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, Vector2((size.x - line_width) / 2.0, 192.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(LevelView.QUIET, fade))
	var height := card_height()
	# Lower cards say it all in one line.
	var low := height < 70.0
	for card: int in _choices.size():
		var rect := card_rect(card)
		var said := _choices[card]
		var color: Color = said["color"]
		var marked := card == _cursor and is_listening()
		Paper.sheet(self, rect, fade)
		draw_rect(rect, Color(LevelView.PANEL, fade))
		draw_rect(rect, Color(color, fade * (1.0 if marked else 0.55)), false, 4.0 if marked else 2.0)
		var mark := Rect2(rect.position, Vector2(height, height))
		draw_rect(mark, Color(color, fade * 0.16))
		var picture := mark.grow(-height * 0.2)
		if said["kind"] == Kind.REST:
			draw_texture_rect(RuneArt.picture(&"rest", color), picture, false, Color(1, 1, 1, fade))
		else:
			ItemArt.draw_rune(self, picture, said["rune"] as Rune)
		var left := mark.end.x + 20.0
		if low:
			var name_width := font.get_string_size(said["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string(font, Vector2(left, rect.get_center().y + 6.0), said["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(color, fade))
			var short_width := font.get_string_size(said["short"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(font, Vector2(rect.end.x - 16.0 - short_width, rect.get_center().y + 5.0), said["short"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, fade * 0.9))
		else:
			draw_string(font, Vector2(left, rect.position.y + 33.0), said["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(color, fade))
			draw_string(font, Vector2(left, rect.position.y + 62.0), said["says"], HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - left - 16.0, 16, Color(1, 1, 1, fade))
	# Last, over its neighbours: low cards stand closer than its outline is wide.
	if is_listening() and _cursor < _choices.size():
		draw_rect(card_rect(_cursor).grow(minf(7.0, card_step() - height - 1.0)), Color(1, 1, 1, 0.8), false, 2.0)
