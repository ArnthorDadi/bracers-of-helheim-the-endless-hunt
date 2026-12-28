class_name MapTableView
extends ScreenFrame
## The hunt's map: its three places from the bottom up and the way out over them. The place he is in lies open, with its
## stages and roads; those behind him are folded, those ahead dark. Off the map, three doors side by side.

signal chosen(offer: MapOffer)

const PANEL := Palette.PANEL
const QUIET := Palette.QUIET
const GOLD := Palette.GOLD

var inventory: Inventory
## Everything of the table's own stands on this: the 1280 by 720 box, wherever the window puts it.
var _board := Control.new()
## A line at the bottom left: what the oath or the door under the mark means.
var _says := ""

const CARD := Vector2(352, 460)
## The picture of the place, along the foot of a card.
const PICTURE := 100.0
const GAP := 32.0
## Five oath buttons share the width of the three cards.
const OATH_GAP := 8.0
const OATH_WIDTH := (3.0 * 352.0 + 2.0 * GAP - 4.0 * OATH_GAP) / 5.0

var _cards: Array[Button] = []
## One for each of Oaths.ALL, over the cards, where a hunt begins.
var _oaths: Array[Button] = []
const OATH := Color(1.0, 0.45, 0.35)
## The stage these doors lead to.
var _depth := 1
## The hunt's map and the road he has walked on it. Null where no road binds him: three doors side by side, as before the map.
var _map: HuntMap
var _path: Array[int] = []
var _on_the_way := false
## A stage of the map: every one of them, by row and then column.
var _nodes: Array[Button] = []
## The card of a stage he points at but cannot take.
var _peek: Button
## The stage whose card is shown: row and column.
var _pointed := Vector2i(-1, -1)
const CARD_AT := Vector2(848, 156)
## Where the map lies.
const CHART := Rect2(80, 162, 750, 478)
## The end boss's stage, whatever door it stands behind.
const BOSS_NODE := Color(0.86, 0.3, 0.26)
const MAP_LEFT := 170.0
const MAP_STEP := Vector2(230.0, 76.0)
## From the foot of an open place to the middle of its first row.
const MAP_EDGE := 40.0
## How high a folded place is, and the way out until he stands before it.
const FOLDED := 68.0
const FOLDED_TOP := 64.0
## The stages he took in a folded place: where the first stands, how far to the next, and how large.
const STOP_AT := 470.0
const STOP_STEP := 62.0
const STOP := 11.0
## Seconds a place takes to come out of the dark.
const REVEAL := 1.4
const NODE := 46.0
const TOP_NODE := 64.0
var _chart: Control
var _sheet: Control
## 0 to 1: how far the place he has just reached has come out of the dark.
var _revealed := 1.0
var _reveals := false
## What stands on a stage for its prize, by MapOffer.Reward.
## A bonus's picture, by MapOffer.Prize: an artifact, souls, a rune, renown.
const BONUS_PICTURES: Array[StringName] = [&"relic_claw", &"soul", &"mjolnir", &"renown"]
const PRIZE_PICTURES: Array[StringName] = [&"", &"renown", &"relic_claw", &"coin", &"ember", &"rest"]


## Lays the hunt's map under the doors. Before set_offers. Null takes it away.
func set_map(map: HuntMap, path: Array[int]) -> void:
	_map = map
	_path = path.duplicate()


## The strip of the sheet a place lies on while `open` is the one laid open. They climb from the bottom, the way out at the top.
static func strip(place: int, open: int) -> Rect2:
	var high := func(at: int) -> float:
		var shut := FOLDED_TOP if at == Realm.WAY_OUT else FOLDED
		if at != open:
			return shut
		return CHART.size.y - FOLDED * Realm.COUNT if open == Realm.WAY_OUT else CHART.size.y - FOLDED * (Realm.COUNT - 1) - FOLDED_TOP
	var foot := CHART.size.y
	for below: int in place:
		foot -= high.call(below)
	var tall: float = high.call(place)
	return Rect2(0.0, foot - tall, CHART.size.x, tall)


## Where a stage stands on the sheet while its place lies open. A row does not stand like a ruled grid.
static func node_at(stage: int, column: int, in_row: int) -> Vector2:
	var place := Realm.of(stage)
	var ground := strip(place, place)
	if place == Realm.WAY_OUT or in_row == 1:
		return Vector2(CHART.size.x / 2.0, ground.end.y - 92.0)
	var sway: float = [-22.0, 16.0, -8.0, 24.0, -14.0][(stage * 3 + column * 2) % 5]
	return Vector2(MAP_LEFT + MAP_STEP.x * column + sway, ground.end.y - MAP_EDGE - (stage - Realm.first_stage(place)) * MAP_STEP.y)


## Where a stage stands whether its place lies open or folded.
func _stop_at(stage: int, column: int) -> Vector2:
	var open := Realm.of(_path.size() + 1)
	var place := Realm.of(stage)
	if place == open:
		return node_at(stage, column, _map.rows[stage - 1].size())
	return Vector2(STOP_AT + STOP_STEP * (stage - Realm.first_stage(place)), strip(place, open).get_center().y)


## `on_the_way` between two stages of a hunt, where a door must be picked.
func set_offers(offers: Array[MapOffer], depth: int, on_the_way := false) -> void:
	_depth = depth
	_on_the_way = on_the_way
	heading = "The way on" if on_the_way or depth > 1 else "A new hunt"
	# On the way a door must be taken: Esc pauses over the doors and never leaves them.
	closable = not on_the_way
	_says = "Choose where the hunt goes next" if on_the_way else ""
	var swears := not on_the_way and depth == 1
	line = "%s. %s" % [Run.title(depth), "The last of this hunt." if Run.is_last(depth) else ("Swear an oath: a harder hunt, more renown." if swears else "Harder maps pay better.")]
	# On the way the oaths stand: a reminder of what he swore.
	if on_the_way and not inventory.oaths.is_empty():
		line = "%s. Sworn: %s." % [Run.title(depth), Oaths.names(inventory.oaths)]
	for card: Button in _cards:
		card.queue_free()
	_cards.clear()
	for i: int in offers.size():
		var who := Level.waits(depth, offers[i])
		var card := _add_card(offers[i], CARD_AT if _map != null else Vector2(80 + i * (CARD.x + GAP), 156), on_the_way, who)
		# Over the map one card shows at a time: that of the stage he points at.
		card.visible = _map == null or i == 0
		# How the one behind this door fights, under the cards while it is pointed at. 
		if on_the_way and Level.way_of(who) != "":
			var says := func() -> void:
				_says = "%s: %s" % [who.get_slice(",", 0), Level.way_of(who)]
				queue_redraw()
			card.focus_entered.connect(says)
			card.mouse_entered.connect(says)
		_cards.append(card)
	_build_nodes()
	if _map != null and on_the_way:
		_says = "Choose a stage your road leads to"
	for button: Button in _oaths:
		button.queue_free()
	_oaths.clear()
	# Oaths are sworn or taken back before the first map, and stand from hunt to hunt until then.
	if swears:
		for oath: int in Oaths.ALL.size():
			_oaths.append(_add_oath(oath, Vector2(80 + oath * (OATH_WIDTH + OATH_GAP), 131)))
		_link_oaths()


## The oaths lie over the map: up from a stage and down from an oath. Sideways too: left of the first stage is the last
## oath, right of the last oath the first stage.
func _link_oaths() -> void:
	var open := _open_nodes()
	var sworn: Array[Button] = []
	for oath: Button in _oaths:
		if oath.visible and oath.focus_mode != Control.FOCUS_NONE and not oath.disabled:
			sworn.append(oath)
	if open.is_empty() or sworn.is_empty():
		return
	open[0].focus_neighbor_left = open[0].get_path_to(sworn[-1])
	for node: Button in open:
		node.focus_neighbor_top = node.get_path_to(sworn[0])
	for i: int in sworn.size():
		var oath := sworn[i]
		oath.focus_neighbor_left = oath.get_path_to(sworn[maxi(0, i - 1)])
		oath.focus_neighbor_right = oath.get_path_to(sworn[i + 1] if i + 1 < sworn.size() else open[0])
		oath.focus_neighbor_top = oath.get_path_to(oath)
		oath.focus_neighbor_bottom = oath.get_path_to(open[0])


func _draw() -> void:
	super()
	if inventory == null:
		return
	# The table's own drawing is laid out in the box, as its controls are.
	draw_set_transform(box().position)
	_draw_board()
	draw_set_transform(Vector2.ZERO)


func _lay_out() -> void:
	super()
	_board.position = box().position
	_board.size = BOX


func _draw_board() -> void:
	TitleCard.draw_text(self, _says, Vector2(SIDE, BOX.y - BOTTOM), TypeScale.SMALL, QUIET, TypeScale.outline_of(TypeScale.SMALL))
	# What he has set out to do, beside the title: a reason to pick one map over another.
	# All three rows end above the oaths' row (y 131), which the third once ran into.
	TitleCard.draw_text(self, "Deeds", Vector2(700, DEEDS_AT - 23.0), TypeScale.LIST, GOLD, TypeScale.outline_of(TypeScale.LIST))
	var row := 0
	for deed: Deeds.Deed in inventory.deeds.active:
		var at := Vector2(700, DEEDS_AT + row * DEED_HEIGHT)
		TitleCard.draw_text(self, deed.text(), at, TypeScale.BODY, Palette.TEXT, TypeScale.outline_of(TypeScale.BODY))
		TitleCard.draw_text(self, deed.progress(), at + Vector2(300, 0), TypeScale.BODY, QUIET, TypeScale.outline_of(TypeScale.BODY))
		RuneArt.draw_count(self, &"renown", "%d renown" % deed.renown, at + Vector2(400, 0), TypeScale.BODY, Palette.RENOWN, TypeScale.outline_of(TypeScale.BODY))
		row += 1
	if _map != null:
		# A darker ground under the map: the game's own words behind it would read as part of it.
		draw_rect(Rect2(0.0, CHART.position.y - 6.0, BOX.x, CHART.size.y + 24.0), Color(0.015, 0.02, 0.035, 0.6))
		_draw_legend()
	else:
		_draw_track()


## The whole hunt as a row of marks under the doors: what is behind him, where he goes now, and who waits further on.
func _draw_track() -> void:
	_draw_met_legend()
	var marks := track(_depth, inventory.records["wins"] >= 1)
	var step := (BOX.x - 160.0) / marks.size()
	for i: int in marks.size():
		var mark: Array = marks[i]
		var state: int = mark[1]
		var at := Vector2(80.0 + step * (i + 0.5), 638.0)
		var color: Color = [Palette.DIMMED, GOLD, Palette.TEXT][state]
		var reach := 9.0 if state == TRACK_NOW else 6.0
		if i > 0:
			draw_line(at - Vector2(step - 14.0, 0), at - Vector2(14.0, 0), Color(Palette.DIMMED, 0.6), 2.0)
		var diamond: PackedVector2Array = [at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)]
		if state == TRACK_AHEAD:
			draw_polyline(diamond + PackedVector2Array([diamond[0]]), color, 2.0)
		else:
			draw_colored_polygon(diamond, color)
		# Who he met on the way to that stage, as small marks over it: the hunt's own story.
		var met := met_colors(int(inventory.road.get(i + 1, 0)))
		for m: int in met.size():
			draw_circle(at + Vector2((m - (met.size() - 1) / 2.0) * 11.0, -16.0), 4.0, met[m])
		# Where his last fall left a cairn, still ahead of him: something of his own to walk toward.
		if i + 1 == cairn_stage(inventory, _depth):
			_draw_cairn(at + Vector2(0, -19.0))
		var words: String = mark[0]
		var wide := ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		TitleCard.draw_text(self, words, at + Vector2(-wide / 2.0, 26.0), TypeScale.SMALL, color, TypeScale.outline_of(TypeScale.SMALL))


## The stage his own cairn waits on, when the doors have not led past it; 0 when none stands.
static func cairn_stage(inventory: Inventory, stage: int) -> int:
	return inventory.grave_stage if inventory.grave_stage >= stage and inventory.grave_gift >= 0 else 0


## What the track's cairn stands for: "Your cairn keeps Tyr's Edge".
static func cairn_words(inventory: Inventory) -> String:
	return "Your cairn keeps %s" % Blessings.title(inventory.grave_gift)


## Three stones, two under one.
func _draw_cairn(at: Vector2) -> void:
	for stone: Vector2 in [Vector2(-4.5, 3.0), Vector2(4.5, 3.0), Vector2(0, -3.5)]:
		draw_circle(at + stone, 4.0, MapOffer.CAIRN_COLOR)
		draw_arc(at + stone, 4.0, 0.0, TAU, 12, MapOffer.CAIRN_COLOR.darkened(0.45), 1.0)


## The colours of those met on one road, the smith first.
static func met_colors(met: int) -> Array[Color]:
	var colors: Array[Color] = []
	if met & MapOffer.MET_SMITH:
		colors.append(MapOffer.SMITH_COLOR)
	if met & MapOffer.MET_SHRINE:
		colors.append(MapOffer.SHRINE_COLOR)
	if met & MapOffer.MET_CAIRN:
		colors.append(MapOffer.CAIRN_COLOR)
	return colors


## Says what the marks over the track stand for, right of the boss's hint; only once there is a mark to explain.
func _draw_met_legend() -> void:
	var met := 0
	for seen: int in inventory.road.values():
		met |= seen
	var at := BOX.x - 80.0
	if cairn_stage(inventory, _depth) > 0:
		var kept := cairn_words(inventory)
		at -= ThemeDB.fallback_font.get_string_size(kept, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		TitleCard.draw_text(self, kept, Vector2(at, 688.0), TypeScale.SMALL, MapOffer.CAIRN_COLOR, TypeScale.outline_of(TypeScale.SMALL))
		_draw_cairn(Vector2(at - 13.0, 683.0))
		at -= 40.0
	for who: Array in [[MapOffer.MET_CAIRN, "Cairn", MapOffer.CAIRN_COLOR], [MapOffer.MET_SHRINE, "Hel's shrine", MapOffer.SHRINE_COLOR], [MapOffer.MET_SMITH, "Brokk", MapOffer.SMITH_COLOR]]:
		if met & int(who[0]) == 0:
			continue
		var words: String = who[1]
		at -= ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		TitleCard.draw_text(self, words, Vector2(at, 688.0), TypeScale.SMALL, Palette.QUIET, TypeScale.outline_of(TypeScale.SMALL))
		draw_circle(Vector2(at - 9.0, 683.0), 4.0, who[2])
		at -= 30.0


## The first deed's baseline and the rows' height: the last of three ends at 110, clear of the oaths.
const DEEDS_AT := 68.0
const DEED_HEIGHT := 21.0
const TRACK_DONE := 0
const TRACK_NOW := 1
const TRACK_AHEAD := 2


## One mark for each stage of the hunt: [who waits there, whether it is done, now or ahead]. `stage` is the one the doors lead to.
## The place below the last map shows only to one who has won before.
static func track(stage: int, knows_below: bool) -> Array[Array]:
	var marks: Array[Array] = []
	for at: int in range(1, Run.LENGTH + (2 if knows_below else 1)):
		var who := "Helheim" if Run.is_depths(at) else ("The last" if Run.is_last(at) else Level.BOSS_TITLES[Level.boss_of(at, 0)].get_slice(",", 0))
		marks.append([who, TRACK_DONE if at < stage else (TRACK_NOW if at == stage else TRACK_AHEAD)])
	return marks


func _init() -> void:
	super()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)


func open() -> void:
	super()
	_mark()
	if _reveals:
		_reveals = false
		Sound.play(&"streak", -6.0, 0.5)
		var out := create_tween()
		out.tween_method(_reveal, 0.0, 1.0, REVEAL).set_trans(Tween.TRANS_SINE)


func _reveal(share: float) -> void:
	_revealed = share
	for node: Button in _nodes:
		if is_instance_valid(node):
			node.modulate.a = share
	if _sheet != null:
		_sheet.queue_redraw()


## The pause menu was opened over the doors and has closed: the mark comes back.
func resumed() -> void:
	_mark.call_deferred()


## The mark starts on the first stage he may take, or the first door.
func _mark() -> void:
	if not visible:
		return
	var first := _open_nodes()
	if not first.is_empty():
		first[0].grab_focus()
	elif not _cards.is_empty():
		_cards[0].grab_focus()


## The frame every card wears: the palette's edge, and the lit edge under the mouse or the mark.
static func _frame_button(button: Button, edge: Color, lit_edge: Color, ground: Color, wide: int) -> void:
	for state: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		var lit := state in ["hover", "focus", "pressed"]
		box.bg_color = ground.lerp(Palette.LIT, 0.06) if lit else ground
		box.border_color = lit_edge if lit else edge
		box.set_border_width_all(wide)
		button.add_theme_stylebox_override(state, box)


## The stages he may take now, left to right.
func _open_nodes() -> Array[Button]:
	var open: Array[Button] = []
	for node: Button in _nodes:
		if node.focus_mode == Control.FOCUS_ALL:
			open.append(node)
	return open


func _build_nodes() -> void:
	for node: Button in _nodes:
		node.queue_free()
	_nodes.clear()
	if _peek != null:
		_peek.queue_free()
		_peek = null
	_pointed = Vector2i(-1, -1)
	if _chart != null:
		_chart.visible = _map != null
	if _map == null:
		return
	if _chart == null:
		_chart = Control.new()
		_chart.position = CHART.position
		_chart.size = CHART.size
		_chart.clip_contents = true
		_chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(_chart)
		_sheet = Control.new()
		_sheet.size = CHART.size
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.draw.connect(_draw_roads)
		_chart.add_child(_sheet)
	var place := Realm.of(_path.size() + 1)
	# Its prey has just fallen: the next place comes out of the dark as the map opens.
	_reveals = _on_the_way and _path.size() + 1 == Realm.first_stage(place)
	_revealed = 0.0 if _reveals else 1.0
	_sheet.queue_redraw()
	var reach := _map.reachable(_path)
	for row: int in _map.rows.size():
		if Realm.of(row + 1) != place:
			continue
		for column: int in _map.rows[row].size():
			var offer: MapOffer = _map.rows[row][column]
			var card := reach.find(column) if row == _path.size() else -1
			var side := TOP_NODE if _map.rows[row].size() == 1 else NODE
			var node := Button.new()
			node.size = Vector2(side, side)
			node.position = node_at(row + 1, column, _map.rows[row].size()) - node.size / 2.0
			var walked := row < _path.size() and _path[row] == column
			# Bright where he may go, gold-rimmed where he has been, faint where no road of his leads.
			var strength := 1.0 if card >= 0 or walked else (0.3 if row <= _path.size() else 0.62)
			for state: String in ["normal", "hover", "focus", "pressed", "disabled"]:
				var box := StyleBoxFlat.new()
				var lit := state in ["hover", "focus", "pressed"]
				var is_boss := _map.rows[row].size() == 1
				box.bg_color = Color((BOSS_NODE if is_boss else offer.color()).darkened(0.0 if lit else 0.18), strength)
				box.set_corner_radius_all(int(side / 2.0))
				box.set_border_width_all(3 if card >= 0 or walked else 0)
				box.border_color = GOLD if walked else (Palette.LIT if lit else Color(Palette.TEXT, 0.55))
				if is_boss and card < 0 and not walked:
					# Seen from the first stage on: where the hunt ends.
					box.set_border_width_all(3)
					box.border_color = Color(GOLD, 0.9)
				node.add_theme_stylebox_override(state, box)
			var prize := &"crown" if _map.rows[row].size() == 1 else picture_of(offer)
			if prize != &"":
				var picture := TextureRect.new()
				picture.texture = RuneArt.picture(prize, Color(0.07, 0.08, 0.12))
				picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				picture.size = Vector2(36, 36) if _map.rows[row].size() == 1 else Vector2(26, 26)
				picture.position = (node.size - picture.size) / 2.0
				picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
				picture.modulate.a = strength
				node.add_child(picture)
			var point := _point_at.bind(row, column)
			node.mouse_entered.connect(point)
			node.focus_mode = Control.FOCUS_ALL if card >= 0 else Control.FOCUS_NONE
			if card >= 0:
				node.mouse_entered.connect(node.grab_focus)
				node.focus_entered.connect(point)
				node.focus_entered.connect(UiSound.move)
				node.pressed.connect(func() -> void: _cards[card].pressed.emit())
			node.modulate.a = _revealed
			_sheet.add_child(node)
			_nodes.append(node)
	# Every step between them is named: the engine's own search would wander over the whole map.
	var open := _open_nodes()
	for i: int in open.size():
		var node := open[i]
		node.focus_neighbor_left = node.get_path_to(open[maxi(0, i - 1)])
		node.focus_neighbor_right = node.get_path_to(open[mini(open.size() - 1, i + 1)])
		node.focus_neighbor_top = node.get_path_to(node)
		node.focus_neighbor_bottom = node.get_path_to(node)
	if not open.is_empty():
		_point_at(_path.size(), reach[0])


## Shows the card of the stage in `row` and `column`: his to take if a road leads there, else only to read.
func _point_at(row: int, column: int) -> void:
	if _map == null or _pointed == Vector2i(row, column):
		return
	_pointed = Vector2i(row, column)
	if _peek != null:
		_peek.queue_free()
		_peek = null
	var card := _map.reachable(_path).find(column) if row == _path.size() else -1
	for i: int in _cards.size():
		_cards[i].visible = i == card
	if card < 0:
		var offer: MapOffer = _map.rows[row][column]
		_peek = _add_card(offer, CARD_AT, _on_the_way, Level.waits(row + 1, offer))
		_peek.disabled = true
		_peek.focus_mode = Control.FOCUS_NONE
		_peek.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_peek.modulate = Color(1, 1, 1, 0.8)
		var why := _tag(" %s " % peek_words(row + 1, _path.size() + 1), QUIET)
		why.name = "PeekTag"
		why.position = Vector2(CARD.x - 24, 8)
		why.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_peek.add_child(why)
	_sheet.queue_redraw()


## Why a stage he points at is not his to take.
static func peek_words(stage: int, now: int) -> String:
	if stage < now:
		return "Behind you"
	return "No road leads here" if stage == now else "Stage %d, ahead" % stage


## Who stands on the map's stages, by MapOffer's flags: the picture, its colour and the name the legend gives it.
const MEETINGS: Array[Array] = [[&"ember", MapOffer.SMITH_COLOR, "Brokk the smith"], [&"soul", MapOffer.SHRINE_COLOR, "Hel's shrine"], [&"renown", MapOffer.CAIRN_COLOR, "A cairn"], [&"relic_mask", MapOffer.ELITE_COLOR, "Elite hunt"]]


## Which of them stand on a door: indices into MEETINGS.
static func meetings(offer: MapOffer) -> Array[int]:
	var met: Array[int] = []
	if offer.smith:
		met.append(0)
	if offer.shrine:
		met.append(1)
	if offer.cairn:
		met.append(2)
	if offer.elite:
		met.append(3)
	return met


## Under the map: what the marks on its stages mean.
func _draw_legend() -> void:
	var at := Vector2(CHART.position.x + 300.0, BOX.y - 32.0)
	for meeting: Array in MEETINGS:
		draw_texture_rect(RuneArt.picture(meeting[0], meeting[1]), Rect2(at.x, at.y - 15.0, 18, 18), false)
		TitleCard.draw_text(self, meeting[2], at + Vector2(24, 0), TypeScale.SMALL, Color(meeting[1], 0.95), TypeScale.outline_of(TypeScale.SMALL))
		at.x += 34.0 + TitleCard.width_of(meeting[2], TypeScale.SMALL)
	# Above them, what the map's own marks mean: a stage's picture is its prize, its colour its danger.
	at = Vector2(CHART.position.x, BOX.y - 58.0)
	for prize: int in range(1, MapOffer.Reward.size()):
		draw_texture_rect(RuneArt.picture(PRIZE_PICTURES[prize], MapOffer.REWARD_COLORS[prize]), Rect2(at.x, at.y - 15.0, 18, 18), false)
		TitleCard.draw_text(self, MapOffer.REWARD_NAMES[prize], at + Vector2(23, 0), TypeScale.SMALL, Color(MapOffer.REWARD_COLORS[prize], 0.95), TypeScale.outline_of(TypeScale.SMALL))
		at.x += 37.0 + TitleCard.width_of(MapOffer.REWARD_NAMES[prize], TypeScale.SMALL)
	at.x += 14.0
	for mood: int in MapOffer.MOODS.size():
		draw_circle(at + Vector2(7, -6), 7.0, MapOffer.COLORS[mood])
		TitleCard.draw_text(self, MapOffer.MOODS[mood], at + Vector2(20, 0), TypeScale.SMALL, Color(MapOffer.COLORS[mood], 0.95), TypeScale.outline_of(TypeScale.SMALL))
		at.x += 34.0 + TitleCard.width_of(MapOffer.MOODS[mood], TypeScale.SMALL)
	for room: Array in [["Rest site", MapOffer.SITE_COLOR], ["Treasure", MapOffer.TROVE_COLOR], ["Merchant", MapOffer.SHOP_COLOR], ["Omen", MapOffer.OMEN_COLOR]]:
		draw_circle(at + Vector2(7, -6), 7.0, room[1])
		TitleCard.draw_text(self, room[0], at + Vector2(20, 0), TypeScale.SMALL, Color(room[1], 0.95), TypeScale.outline_of(TypeScale.SMALL))
		at.x += 34.0 + TitleCard.width_of(room[0], TypeScale.SMALL)


## A road not yet his is a broken line: so long a stroke, so long a gap.
const ROAD_DASH := 9.0


## The stage he stands on: row and column, or (-1, -1) before the hunt's first step.
static func here(path: Array[int]) -> Vector2i:
	return Vector2i(path.size() - 1, path[-1]) if not path.is_empty() else Vector2i(-1, -1)


func _draw_roads() -> void:
	if _map == null:
		return
	var now := _path.size() + 1
	var open := Realm.of(now)
	for place: int in Realm.COUNT + 1:
		_draw_place(place, strip(place, open), now)
	# The roads of the place he is in, then those he walked, and last those he may take now.
	for row: int in _map.links.size():
		for column: int in _map.links[row].size():
			for to: int in _map.links[row][column]:
				var from := _stop_at(row + 1, column)
				var end := _stop_at(row + 2, to)
				if row + 1 < _path.size() and _path[row] == column and _path[row + 1] == to:
					_sheet.draw_line(from, end, GOLD, 3.0, true)
				elif row == _path.size() - 1 and _path[row] == column:
					_sheet.draw_line(from, end, Color(Palette.TEXT, 0.9 * _revealed), 3.0, true)
				elif Realm.of(row + 1) == open and Realm.of(row + 2) == open:
					_sheet.draw_dashed_line(from, end, Color(Palette.TEXT, 0.4 * _revealed), 2.0, ROAD_DASH, true, true)
	for row: int in _path.size():
		if Realm.of(row + 1) != open and _path[row] >= 0 and _path[row] < _map.rows[row].size():
			_draw_stop(_map.rows[row][_path[row]], _stop_at(row + 1, _path[row]))
	for row: int in _map.rows.size():
		if Realm.of(row + 1) != open or open == Realm.WAY_OUT:
			continue
		# Who waits at the end of each stage, along the left edge. The prey is on the last row.
		var who := Level.waits(row + 1, _map.rows[row][0]).get_slice(",", 0)
		var hunted := row + 1 == Realm.first_stage(open) + Realm.STAGES - 1
		var ink: Color = GOLD if row + 1 == now else (Palette.DANGER if hunted else Palette.TEXT)
		TitleCard.draw_text(_sheet, "%d  %s" % [row + 1, who], Vector2(12, node_at(row + 1, 0, 3).y + 5.0), TypeScale.SMALL, Color(ink, (0.55 if row + 1 < now else 1.0) * _revealed), TypeScale.outline_of(TypeScale.SMALL))
	# Where he stands: a gold ring around his stage and the words beside it.
	var stands := here(_path)
	if stands.x >= 0 and stands.x < _map.rows.size() and stands.y >= 0:
		var spot := _stop_at(stands.x + 1, stands.y)
		var folded := Realm.of(stands.x + 1) != open
		var reach := STOP if folded else NODE / 2.0
		_sheet.draw_arc(spot, reach + 5.0, 0.0, TAU, 40, GOLD, 2.0, true)
		_sheet.draw_arc(spot, reach + 9.0, 0.0, TAU, 40, Color(GOLD, 0.35), 1.0, true)
		var wide := TitleCard.width_of("You are here", TypeScale.SMALL)
		TitleCard.draw_text(_sheet, "You are here", spot + (Vector2(reach + 16.0, 5.0) if folded else Vector2(-wide / 2.0, reach + 21.0)), TypeScale.SMALL, GOLD, TypeScale.outline_of(TypeScale.SMALL))
	if _pointed.x >= 0:
		var side := (TOP_NODE if _map.rows[_pointed.x].size() == 1 else NODE) / 2.0 + 5.0
		_sheet.draw_arc(node_at(_pointed.x + 1, _pointed.y, _map.rows[_pointed.x].size()), side, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 2.0, true)
	# Whom he may meet, on every stage of the map: a road can be chosen for them.
	for row: int in _map.rows.size():
		if Realm.of(row + 1) != open:
			continue
		for column: int in _map.rows[row].size():
			var met := meetings(_map.rows[row][column])
			# Whom he did meet stays bright behind him; whom he passed by fades.
			var behind := row < _path.size() and _path[row] != column
			for m: int in met.size():
				var at := node_at(row + 1, column, _map.rows[row].size()) + Vector2(NODE / 2.0 + 2.0 + m * 24.0, -NODE / 2.0 - 6.0)
				_sheet.draw_circle(at + Vector2(10, 10), 13.0, Color(0.04, 0.05, 0.08, (0.5 if behind else 0.95) * _revealed))
				_sheet.draw_arc(at + Vector2(10, 10), 13.0, 0.0, TAU, 24, Color(MEETINGS[met[m]][1], (0.35 if behind else 0.9) * _revealed), 1.5, true)
				_sheet.draw_texture_rect(RuneArt.picture(MEETINGS[met[m]][0], MEETINGS[met[m]][1]), Rect2(at, Vector2(20, 20)), false, Color(1, 1, 1, (0.4 if behind else 1.0) * _revealed))


## One place as it stands for a hunter before stage `now`: folded with its prey struck through, open, or only a shape.
func _draw_place(place: int, box: Rect2, now: int) -> void:
	var open := Realm.of(now)
	var light := 0.55 if place < open else (_revealed if place == open else 0.0)
	RealmPicture.draw_on(_sheet, place, box, light)
	var tint: Color = Realm.COLORS[place]
	var foot := Vector2(16.0, box.end.y)
	if place == open:
		# A shade over the picture, so what stands on it is read first.
		_sheet.draw_rect(box, Color(Palette.DARK, 0.42))
		_sheet.draw_rect(Rect2(box.position, Vector2(box.size.x, 50.0)), Color(Palette.DARK, 0.5))
		RuneTitle.carve(_sheet, Realm.title(place).to_upper(), box.position + Vector2(16, 10), 17.0, 2.5, tint, 1.0, _revealed)
		TitleCard.draw_text(_sheet, Lore.PLACES_SAY[place], box.position + Vector2(16, 44), TypeScale.SMALL, Color(Palette.TEXT, _revealed), TypeScale.outline_of(TypeScale.SMALL))
		_draw_prey(place, box.position + Vector2(box.size.x - 32.0, 25.0))
	elif place < open:
		_sheet.draw_rect(box, Color(Palette.DARK, 0.3))
		var kind := Realm.prey(place)
		var mark := Vector2(38.0, box.get_center().y)
		_sheet.draw_circle(mark, 21.0, Palette.DARK)
		PreyMark.draw_mark(_sheet, kind, mark, 1.6, Palette.TEXT)
		PreyMark.strike(_sheet, mark, 19.0)
		RuneTitle.carve(_sheet, Realm.title(place).to_upper(), Vector2(74.0, box.position.y + 16.0), 15.0, 2.2, tint.darkened(0.2))
		TitleCard.draw_text(_sheet, "%s is slain" % Level.BOSS_TITLES[kind].get_slice(",", 0), foot + Vector2(58.0, -14.0), TypeScale.SMALL, Palette.QUIET, TypeScale.outline_of(TypeScale.SMALL))
	elif place == Realm.WAY_OUT:
		var left := Realm.stages_left(now)
		RuneTitle.carve(_sheet, Realm.WAY_OUT_NAME.to_upper(), box.position + Vector2(16, 15), 15.0, 2.2, tint)
		TitleCard.draw_text(_sheet, "%d stage%s away" % [left, "" if left == 1 else "s"], foot + Vector2(0, -12.0), TypeScale.SMALL, Palette.TEXT, TypeScale.outline_of(TypeScale.SMALL))
	else:
		# Something is there, and that is all he knows.
		var mark := Vector2(38.0, box.get_center().y)
		_sheet.draw_circle(mark, 21.0, Palette.DARK)
		PreyMark.draw_mark(_sheet, Realm.prey(place), mark, 1.5, Palette.BORDER.darkened(0.45))
		TitleCard.draw_text(_sheet, "Past %s, in the dark" % Level.BOSS_TITLES[Realm.prey(open)].get_slice(",", 0) if place == open + 1 else "Further still", Vector2(74.0, box.get_center().y + 5.0), TypeScale.SMALL, Palette.DIMMED, TypeScale.outline_of(TypeScale.SMALL))
	_sheet.draw_line(box.position, box.position + Vector2(box.size.x, 0), Color(tint, 0.25 if place > open else 0.6), 1.0)


## Whom he hunts in the open place, at the right end of its heading: his mark, his name, and what the hunter has of him.
func _draw_prey(place: int, middle: Vector2) -> void:
	var last: MapOffer = _map.rows[-1][0]
	var kind := last.ender if place == Realm.WAY_OUT else Realm.prey(place)
	if kind < 0:
		return
	_sheet.draw_circle(middle, 20.0, Color(Palette.DARK, _revealed))
	_sheet.draw_arc(middle, 20.0, 0.0, TAU, 40, Color(Palette.DANGER, _revealed), 2.0, true)
	PreyMark.draw_mark(_sheet, kind, middle, 1.35, Color(GOLD if inventory.trophies[kind] > 0 else Palette.TEXT, _revealed))
	var called: String = (Level.END_TITLES if place == Realm.WAY_OUT else Level.BOSS_TITLES)[kind]
	var words := "Your prey" if inventory.trophies[kind] <= 0 else "Your prey, and a trophy of yours"
	TitleCard.draw_text(_sheet, words, middle + Vector2(-32.0 - TitleCard.width_of(words, TypeScale.SMALL), -4.0), TypeScale.SMALL, Color(Palette.QUIET, _revealed), TypeScale.outline_of(TypeScale.SMALL))
	TitleCard.draw_text(_sheet, called, middle + Vector2(-32.0 - TitleCard.width_of(called, TypeScale.BODY), 16.0), TypeScale.BODY, Color(Palette.DANGER, _revealed), TypeScale.outline_of(TypeScale.BODY))


## A stage he took in a place behind him: small, in the colour it had, with its prize.
func _draw_stop(offer: MapOffer, at: Vector2) -> void:
	_sheet.draw_circle(at, STOP + 2.0, GOLD)
	_sheet.draw_circle(at, STOP, offer.color().darkened(0.18))
	var prize := picture_of(offer)
	if prize != &"":
		_sheet.draw_texture_rect(RuneArt.picture(prize, Palette.DARK), Rect2(at - Vector2(8, 8), Vector2(16, 16)), false)


## What stands on a stage: its prize, or what kind of room it is.
static func picture_of(offer: MapOffer) -> StringName:
	return &"eye" if offer.omen else &"relic_mead" if offer.shop else &"coin" if offer.trove else &"rest" if offer.site else PRIZE_PICTURES[offer.reward]


func _add_oath(oath: int, at: Vector2) -> Button:
	var button := Button.new()
	button.position = at
	button.size = Vector2(OATH_WIDTH, 22)
	button.clip_text = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", TypeScale.SMALL)
	var show_it := func() -> void:
		var sworn := inventory.oaths.has(oath)
		button.text = " " + Oaths.line(oath, sworn)
		_frame_button(button, OATH if sworn else Palette.BORDER, OATH if sworn else Palette.LIT, PANEL, 2)
		for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			button.add_theme_color_override(state, OATH if sworn else QUIET)
	show_it.call()
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(func() -> void:
		UiSound.move()
		_says = Oaths.told(oath)
		queue_redraw())
	button.pressed.connect(func() -> void:
		UiSound.accept()
		inventory.swear(oath)
		show_it.call())
	_board.add_child(button)
	return button


func _add_card(offer: MapOffer, at: Vector2, on_the_way := false, waits := "") -> Button:
	var card := Button.new()
	card.position = at
	card.size = CARD
	_frame_button(card, Palette.BORDER, Palette.LIT, PANEL.lerp(offer.color(), 0.05), 3)
	card.mouse_entered.connect(card.grab_focus)
	card.focus_entered.connect(UiSound.move)
	card.pressed.connect(func() -> void:
		UiSound.accept()
		close()
		chosen.emit(offer))
	_board.add_child(card)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = Vector2(24, 22)
	text.size = CARD - Vector2(48, 44)
	text.add_theme_font_size_override("normal_font_size", TypeScale.LIST)
	text.add_theme_color_override("default_color", Palette.TEXT)
	text.text = _describe(offer, on_the_way)
	card.add_child(text)
	var picture := BiomePicture.create(Biome.of(offer.biome), offer.color())
	picture.position = Vector2(24, CARD.y - PICTURE - 20)
	picture.size = Vector2(CARD.x - 48, PICTURE)
	card.add_child(picture)
	# No one waits at a rest site, and nothing done there counts for a deed.
	if waits != "" and not offer.site:
		# Who he will meet at the end of it, along the top of the picture.
		var foe := _tag(" %s " % waits, Color(1.0, 0.62, 0.5))
		foe.name = "BossTag"
		foe.position = picture.position + Vector2(6, 6)
		card.add_child(foe)
		var fallen := Level.END_TITLES.find(waits)
		if fallen >= 0:
			# A trophy to take, or one he has.
			var times := inventory.trophies[fallen]
			var cursed_door := offer.dangers.size() >= MapOffer.CURSED
			var has_cursed := inventory.cursed_trophies[fallen] > 0
			var pays := times == 0 or (cursed_door and not has_cursed)
			var trophy := _tag(" %s " % trophy_words(times, cursed_door, has_cursed), GOLD if pays else QUIET)
			trophy.name = "TrophyTag"
			trophy.position = picture.position + Vector2(6, 30)
			card.add_child(trophy)
	if offer.smith:
		# Never on an end boss's door, so the second row of the picture is free.
		var smith := _tag(" Brokk the smith: %d embers " % Inventory.SMITH_EMBERS, MapOffer.SMITH_COLOR)
		smith.name = "SmithTag"
		smith.position = picture.position + Vector2(6, 30)
		Flourish.glint(smith, MapOffer.SMITH_COLOR.lightened(0.5))
		card.add_child(smith)
	if offer.cairn:
		# Never on the smith's door nor the shrine's, so the same row is free.
		var cairn := _tag(" A fallen hunter's cairn: one gift, freely " if offer.cairn_gift < 0 else " Your own cairn keeps %s " % Blessings.title(offer.cairn_gift), MapOffer.CAIRN_COLOR)
		cairn.name = "CairnTag"
		cairn.position = picture.position + Vector2(6, 30)
		Flourish.glint(cairn, MapOffer.CAIRN_COLOR.lightened(0.5))
		card.add_child(cairn)
	if offer.shrine:
		# Never on the smith's door nor an end boss's, so the same row is free.
		var shrine := _tag(" Hel's shrine: %d%% health now, +%d souls " % [roundi(MapOffer.SHRINE_PRICE * 100.0), MapOffer.SHRINE_SOULS], MapOffer.SHRINE_COLOR)
		shrine.name = "ShrineTag"
		shrine.position = picture.position + Vector2(6, 30)
		Flourish.glint(shrine, MapOffer.SHRINE_COLOR.lightened(0.5))
		card.add_child(shrine)
	if offer.elite:
		# Never where someone waits, so the same row is free.
		var elite := _tag(" Elite hunt: %d named dead a pack " % MapOffer.ELITE_EACH, MapOffer.ELITE_COLOR)
		elite.name = "EliteTag"
		elite.position = picture.position + Vector2(6, 30)
		Flourish.glint(elite, MapOffer.ELITE_COLOR.lightened(0.5))
		card.add_child(elite)
		# What it pays, on the row under it: the card's own words have no line to spare.
		var pays := _tag(" And a choice of %d artifacts " % MapOffer.ELITE_ARTIFACTS, MapOffer.ELITE_COLOR)
		pays.name = "ElitePrizeTag"
		pays.position = picture.position + Vector2(6, 51)
		card.add_child(pays)
	if inventory.deeds.wants(offer) and not offer.site:
		# On the picture, where no card's words can reach it.
		var tag := _tag(" Counts for a deed ", GOLD)
		tag.name = "DeedTag"
		tag.position = picture.position + Vector2(6, PICTURE - 28)
		card.add_child(tag)
	return card


## What an end boss is worth to him now.
## Behind a cursed door there is a second trophy to take, until he `has_cursed`.
static func trophy_words(times: int, cursed_door := false, has_cursed := false) -> String:
	var more := Inventory.CURSED_RENOWN if cursed_door and not has_cursed else 0
	if times == 0:
		return "Never slain: +%d renown" % (Inventory.TROPHY_RENOWN + more)
	if more > 0:
		return "Never slain cursed: +%d renown" % more
	var count := "Slain once" if times == 1 else "Slain %d times" % times
	return count + ", and cursed" if has_cursed else count


## A few words on a dark strip, to lie on a card's picture.
func _tag(words: String, color: Color) -> Label:
	var tag := Label.new()
	tag.text = words
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", TypeScale.SMALL)
	tag.add_theme_color_override("font_color", color)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.03, 0.05, 0.85)
	tag.add_theme_stylebox_override("normal", back)
	return tag


static func _describe(offer: MapOffer, on_the_way := false) -> String:
	var lines: PackedStringArray = ["[font_size=%d][color=#%s]%s[/color][/font_size]" % [TypeScale.BUTTON, offer.color().to_html(false), offer.title()]]
	if offer.omen:
		lines.append("[font_size=18][color=#%s]No fight here[/color][/font_size]" % offer.color().to_html(false))
		lines.append("")
		lines.append("Something waits by the road.")
		lines.append("%s A choice, and each choice a trade: blood, gold or luck" % RuneArt.inline(&"eye", MapOffer.OMEN_COLOR, 16))
		lines.append("")
		lines.append("No gift of the gods, no boss, no souls.")
		return "\n".join(lines)
	if offer.shop:
		lines.append("[font_size=18][color=#%s]No fight here[/color][/font_size]" % offer.color().to_html(false))
		lines.append("")
		lines.append("A merchant has laid out his wares.")
		lines.append("%s Artifacts: %d gold each" % [RuneArt.inline(&"relic_claw", MapOffer.REWARD_COLORS[MapOffer.Reward.ARTIFACTS], 16), MapOffer.SHOP_ARTIFACT_PRICE])
		lines.append("%s Mead, %d%% health: %d gold" % [RuneArt.inline(&"rest", MapOffer.SITE_COLOR, 16), roundi(MapOffer.SHOP_MEAD_HEAL * 100.0), MapOffer.SHOP_MEAD_PRICE])
		lines.append("%s An ember: %d gold" % [RuneArt.inline(&"ember", MapOffer.REWARD_COLORS[MapOffer.Reward.ORBS], 16), MapOffer.SHOP_EMBER_PRICE])
		lines.append("")
		lines.append("No gift of the gods, no boss, no souls.")
		return "\n".join(lines)
	if offer.trove:
		lines.append("[font_size=18][color=#%s]No fight here[/color][/font_size]" % offer.color().to_html(false))
		lines.append("")
		lines.append("A chest stands unguarded.")
		lines.append("%s Take one of its three prizes" % RuneArt.inline(&"coin", MapOffer.TROVE_COLOR, 16))
		lines.append("")
		lines.append("No gift of the gods, no boss, no souls.")
		return "\n".join(lines)
	if offer.site:
		lines.append("[font_size=18][color=#%s]No fight here[/color][/font_size]" % offer.color().to_html(false))
		lines.append("")
		lines.append("Choose one by the fire:")
		lines.append("%s Rest: %d%% of your health back" % [RuneArt.inline(&"rest", MapOffer.SITE_COLOR, 16), roundi(MapOffer.SITE_HEAL * 100.0)])
		lines.append("%s Work: one rune or side weapon gains a level" % RuneArt.inline(&"renown", SiteView.WORK_COLOR, 16))
		lines.append("")
		lines.append("No gift of the gods, no boss, no souls.")
		return "\n".join(lines)
	# Right under the name: it is what the door is picked for.
	var prize_color := MapOffer.REWARD_COLORS[offer.reward]
	var prize_picture := PRIZE_PICTURES[offer.reward]
	if offer.ender >= 0:
		lines.append("[font_size=18][color=#%s]The end of the hunt[/color][/font_size]" % BOSS_NODE.lightened(0.25).to_html(false))
	else:
		lines.append("" if offer.reward == MapOffer.Reward.NONE else "[font_size=18][color=#%s]%s Prize: %s[/color][/font_size]" % [
		prize_color.to_html(false), RuneArt.inline(prize_picture, prize_color, 20), MapOffer.reward_words(offer.reward)])
	if on_the_way and offer.gifts() > 1:
		lines.append("[font_size=18][color=#%s]The gods give twice[/color][/font_size]" % GOLD.to_html(false))
	else:
		lines.append("")
	if offer.dangers.is_empty():
		if on_the_way:
			lines.append("[color=#%s]A quiet road: wounds close by %d%%[/color]" % [Color(0.55, 0.9, 0.6).to_html(false), roundi(MapOffer.QUIET_REST * 100.0)])
		else:
			lines.append("Nothing out of the ordinary.")
		lines.append("")
		lines.append("No bonus.")
	else:
		var danger_head := "[font_size=18]Cursed: blows land %d%% harder[/font_size]" % roundi((MapOffer.CURSE_HARM - 1.0) * 100.0) if offer.is_cursed() else "Danger"
		lines.append("[color=#%s]%s[/color]" % [Palette.DANGER.to_html(false), danger_head])
		for danger: MapOffer.Danger in offer.dangers:
			lines.append(MapOffer.DANGERS[danger])
		# A door where the gods give twice has one line more: its bonus follows its dangers at once, or a long prize pushes it off the card.
		if not (on_the_way and offer.gifts() > 1):
			lines.append("")
		lines.append("[color=#%s]Bonus[/color]" % Palette.BETTER.to_html(false))
		for prize: MapOffer.Prize in offer.prizes:
			var bonus := BONUS_PICTURES[prize]
			lines.append("%s %s" % [RuneArt.inline(bonus, RuneArt.RESOURCE_COLORS.get(bonus, Palette.TEXT), 16), MapOffer.PRIZES[prize]])
	return "\n".join(lines)
