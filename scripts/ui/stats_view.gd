class_name StatsView
extends Control
## The character sheet: what he can do now, with everything he wears. Opens anywhere, not only at home.

signal closed

var inventory: Inventory

const TITLE := "Your stats"
const LINE := "Everything you wear, added up. Point at a line to see where it comes from."
const BODY: PackedScene = preload("res://scenes/viking_body.tscn")
const FEET := Vector2(196, 560)
const LEFT := 340.0
const RIGHT := 700.0
const TOP := 160.0
const LEFT_WIDTH := 300.0
const RIGHT_WIDTH := 500.0
const STEP := 27.0
const SKILL_STEP := 46.0
const GROUP_GAP := 38.0
const GIFT_GAP := 28.0
const GIFT_STEP := 25.0
## The lowest a line of the page may end.
const PAGE_END := 712.0
## Over the figure's head, left of the columns.
const OATHS_LEFT := 80.0
const OATHS_WIDTH := 232.0

## One line of the sheet. Hovering it shows where the number comes from.
class Row extends Control:
	var label := ""
	var value := ""
	var color := Palette.TEXT
	var picture: Texture2D
	var detail := ""
	var card_title := ""
	var card := ""
	var lit := false

	func _draw() -> void:
		if lit or has_focus():
			# The mark: the same light every list's row has under it.
			draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.LIT, CarvedButton.GLOW))
			draw_rect(Rect2(0.0, size.y - 1.0, size.x, 1.0), Color(Palette.LIT, 0.7))
		var base := size.y / 2.0 + 6.0
		var x := 8.0
		if picture != null:
			draw_texture_rect(picture, Rect2(6, size.y / 2.0 - 18.0, 36, 36), false)
			x = 54.0
		if detail != "":
			TitleCard.draw_text(self, detail, Vector2(x, base + 11.0), TypeScale.SMALL, Palette.QUIET, 0)
			base -= 8.0
		TitleCard.draw_text(self, label, Vector2(x, base), TypeScale.BODY, Palette.TEXT, 0)
		TitleCard.draw_text(self, value, Vector2(size.x - 8.0 - TitleCard.width_of(value, TypeScale.BODY), size.y / 2.0 + 6.0), TypeScale.BODY, color, 0)

var player: Player
var _rows: Array[Row] = []
var _headings: Array[Array] = []
var _body: VikingBody
var _card := HoverCard.new()


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	ScreenFrame.centre(self)
	_body = BODY.instantiate()
	_body.position = FEET
	_body.scale = Vector2(9, 9)
	add_child(_body)
	add_child(_card)


## The mark starts on the first line, so the keys can read the sheet from the moment it opens.
func open() -> void:
	visible = true
	_refresh()
	queue_redraw()
	# Down from the last line is the first, as in every list.
	if _rows.size() > 1:
		_rows[0].focus_neighbor_top = _rows[0].get_path_to(_rows[-1])
		_rows[-1].focus_neighbor_bottom = _rows[-1].get_path_to(_rows[0])
	_mark.call_deferred()


## The first line as it is when the frame ends: opened twice in one frame, the rows of the first are gone.
func _mark() -> void:
	if visible and not _rows.is_empty():
		_rows[0].grab_focus()


func close() -> void:
	_card.put_away()
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	if visible:
		_body.animate(delta, Vector2.ZERO, Vector2.RIGHT)


func _refresh() -> void:
	_card.put_away()
	for row: Row in _rows:
		row.free()
	_rows.clear()
	_headings.clear()

	var at := Vector2(LEFT, TOP)
	at = _add_group("Survive", at, LEFT_WIDTH, [
		_number("Health", &"max_health", player.max_health(), Player.BASE_HEALTH),
		_number("Damage you take", &"damage_taken", player.damage_taken() * 100.0, 100.0, "%d%%", true, "At least %d%% of a hit always gets through." % roundi(Player.LEAST_DAMAGE * 100.0)),
		_number("Health a second", &"regen", inventory.stat(&"regen", 0.0), 0.0, "%.1f"),
		_number("Health per kill", &"life_on_kill", inventory.stat(&"life_on_kill", 0.0), 0.0),
		_number("Healing from blood", &"blood", inventory.stat(&"blood", Loot.HEAL), Loot.HEAL),
		_last_stand(),
	])
	var left_end := _add_group("Move", at + Vector2(0, GROUP_GAP), LEFT_WIDTH, [
		_number("Run speed", &"move_speed", player.run_speed(), Player.SPEED, "%d", false, "Running without attacking builds up to a sprint, %d%% faster." % roundi(Player.SPRINT * 100.0)),
		_number("Dodges", &"dodges", player.max_dodges(), Player.DODGES),
		_number("Seconds to refill a dodge", &"dodge_recharge", player.dodge_refill(), Player.DODGE_RECHARGE, "%.2f", true),
		_number("Dodge length", &"dodge_length", player.dodge_time() * Player.DODGE_SPEED, Player.DODGE_TIME * Player.DODGE_SPEED),
		_number("Fire behind a dodge", &"fire_trail", player.fire_damage(), 0.0, "%d damage", false, "Damage to an enemy that stands in it until it goes out. It grows with your strongest skill."),
	])

	var attacks: Array[Row] = []
	var bracer := inventory.bracer
	for socket: int in bracer.socket_count:
		if bracer.sockets[socket] != null and bracer.sockets[socket].is_skill():
			attacks.append(_skill(socket))
	at = _add_group("Kill", Vector2(RIGHT, TOP), RIGHT_WIDTH, attacks, SKILL_STEP)
	var explode := _number("Slain enemies explode", &"explode", inventory.stat(&"explode", 0.0) * 100.0, 0.0, "%d%% of their health")
	var crits := _number("Critical hits", &"crit_chance", player.crit_chance() * 100.0, 0.0, "%d%%", false, "A critical hit lands %d times as hard." % roundi(Player.CRIT_DAMAGE))
	at = _add_rows(at, RIGHT_WIDTH, [crits, explode], STEP)
	var right_end := _add_group("Find", at + Vector2(0, GROUP_GAP), RIGHT_WIDTH, [
		_number("Rarer loot", &"find", inventory.stat(&"find", 1.0) * 100.0 - 100.0, 0.0, "%+d%%"),
		_number("Pickup range", &"pickup", player.pickup_range, Player.PICKUP_RANGE),
		_number("Map sight", &"sight", inventory.stat(&"sight", Minimap.SIGHT), Minimap.SIGHT),
		_yes_no("Ambushes on the map", &"warn"),
	])
	# The right column is the shorter one: the gifts stand under it, and the artifacts under both.
	_add_artifacts(maxf(left_end.y, _add_gifts(right_end.y + GROUP_GAP)) + GIFT_GAP)
	_add_oaths()
	# Over the rows.
	move_child(_card, -1)


func _draw() -> void:
	draw_rect(ScreenFrame.ground_of(self), Palette.dim())
	# As ScreenFrame draws them: a carved heading, a plain line under it, the keys at the bottom right.
	var height := TypeScale.CARVED_HEADING
	RuneTitle.carve(self, TITLE.to_upper(), Vector2(ScreenFrame.SIDE, 62), height, TypeScale.weight_of(height), Palette.ICE)
	TitleCard.draw_text(self, LINE, Vector2(ScreenFrame.SIDE, 124), TypeScale.BODY, Palette.QUIET, TypeScale.outline_of(TypeScale.BODY))
	TitleCard.draw_text(self, ScreenFrame.BACK_HINT, Vector2(size.x - ScreenFrame.SIDE - TitleCard.width_of(ScreenFrame.BACK_HINT, TypeScale.SMALL), size.y - 32), TypeScale.SMALL, Palette.QUIET, TypeScale.outline_of(TypeScale.SMALL))
	# The figure is black, so it needs light behind it.
	for i: int in 8:
		draw_circle(FEET - Vector2(0, 140), 180.0 - i * 18.0, Color(0.6, 0.8, 1.0, 0.035))
	draw_set_transform(FEET, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 66.0, Color(0, 0, 0, 0.4))
	draw_arc(Vector2.ZERO, 72.0, 0.0, TAU, 48, Color(0.5, 0.85, 1.0, 0.6), 4.0)
	draw_set_transform(Vector2.ZERO)
	for heading: Array in _headings:
		var at: Vector2 = heading[1]
		TitleCard.draw_text(self, heading[0], at + Vector2(8, 0), TypeScale.LEAD, Palette.GOLD, TypeScale.outline_of(TypeScale.LEAD))
		draw_line(at + Vector2(0, 10), at + Vector2(heading[2], 10), Palette.BORDER, 2.0)
	var power := "Attack power %d" % roundi(inventory.bracer.power())
	TitleCard.draw_text(self, power, Vector2(RIGHT + RIGHT_WIDTH - 8.0 - TitleCard.width_of(power, TypeScale.BODY), TOP), TypeScale.BODY, Palette.TEXT, TypeScale.outline_of(TypeScale.BODY))


## The gifts of this hunt, side by side under the right column. After the other rows, so they keep their places.
## Returns where they end.
func _add_gifts(top: float) -> float:
	var gifts := inventory.blessings
	if gifts.taken.is_empty():
		return top - GROUP_GAP
	var full := RIGHT_WIDTH
	_headings.append(["Gifts of the gods", Vector2(RIGHT, top), full])
	var at := Vector2(RIGHT, top + 14.0)
	for blessing: int in Blessings.ALL.size():
		var held := gifts.held(blessing)
		if held == 0:
			continue
		var row := Row.new()
		row.value = Blessings.title(blessing) if held == 1 else "%s x%d" % [Blessings.title(blessing), held]
		row.color = Blessings.color(blessing)
		row.card_title = row.value
		row.card = gift_card(gifts, blessing)
		var width := TitleCard.width_of(row.value, TypeScale.BODY) + 16.0
		if at.x + width > RIGHT + full:
			at = Vector2(RIGHT, at.y + GIFT_STEP)
		_add_rows(at, width, [row], GIFT_STEP)
		at.x += width + 8.0
	return at.y + GIFT_STEP


## The artifacts he took from chests and bosses on this hunt, under both columns, in the order he took them.
func _add_artifacts(top: float) -> void:
	var held := inventory.artifacts.held
	if held.is_empty():
		return
	var full := RIGHT + RIGHT_WIDTH - LEFT
	_headings.append(["Artifacts", Vector2(LEFT, top), full])
	# Names that would need a third line stand closer, and then the lines do, so the page keeps its height.
	var places: Array[Rect2] = []
	# The roomiest of these that still ends on the page: with every one of them held, the closest.
	for fit: Array in [[16.0, 8.0, GIFT_STEP], [16.0, 2.0, GIFT_STEP], [16.0, 2.0, 19.0], [16.0, 2.0, 16.5]]:
		places = _artifact_places(held, Vector2(LEFT, top + 14.0), full, fit[0], fit[1], fit[2])
		if places[-1].end.y <= PAGE_END:
			break
	# With many gifts over them even the closest lines can run off the page: then the last place counts the rest.
	var shown := on_page(places, PAGE_END)
	if shown < held.size():
		shown = maxi(shown - 1, 0)
		while shown > 0 and places[shown].position.x + TitleCard.width_of(rest_words(held.size() - shown), TypeScale.BODY) + 16.0 > LEFT + full:
			shown -= 1
	for i: int in shown:
		var row := Row.new()
		row.value = Artifacts.title(held[i])
		row.color = Artifacts.COLOR
		row.card_title = row.value
		row.card = "%s\n%s" % [Artifacts.says(held[i]), BuildText.quiet("From a chest or a boss. Yours until the hunt ends.")]
		_add_rows(places[i].position, places[i].size.x, [row], places[i].size.y)
	if shown < held.size():
		var rest := Row.new()
		rest.value = rest_words(held.size() - shown)
		rest.color = Artifacts.COLOR
		rest.card_title = "%d more artifacts" % (held.size() - shown)
		rest.card = ", ".join(held.slice(shown).map(Artifacts.title))
		_add_rows(places[shown].position, TitleCard.width_of(rest.value, TypeScale.BODY) + 16.0, [rest], places[shown].size.y)


## How many of the names end on the page, counted from the first.
static func on_page(places: Array[Rect2], page_end: float) -> int:
	var count := 0
	for place: Rect2 in places:
		if place.end.y > page_end:
			break
		count += 1
	return count


## What stands in the last place when the page cannot hold every name.
static func rest_words(hidden: int) -> String:
	return "+%d more" % hidden


## Where each name stands: one after the other, on a new line when the width is used up.
static func _artifact_places(held: Array[StringName], from: Vector2, full: float, pad: float, gap: float, step: float) -> Array[Rect2]:
	var places: Array[Rect2] = []
	var at := from
	for id: StringName in held:
		var width := TitleCard.width_of(Artifacts.title(id), TypeScale.BODY) + pad
		if at.x + width > from.x + full:
			at = Vector2(from.x, at.y + step)
		places.append(Rect2(at, Vector2(width, step)))
		at.x += width + gap
	return places


## The oaths this hunt is sworn under, over the figure's head: what he took on himself, and what it pays.
## After the gifts, so every older row keeps its place.
func _add_oaths() -> void:
	if inventory.oaths.is_empty():
		return
	_headings.append(["Oaths sworn", Vector2(OATHS_LEFT, TOP), OATHS_WIDTH])
	var at := Vector2(OATHS_LEFT, TOP + 14.0)
	for oath: int in Oaths.ALL.size():
		if not inventory.oaths.has(oath):
			continue
		var row := Row.new()
		row.value = Oaths.word_of(oath)
		row.color = MapTableView.OATH
		row.card_title = Oaths.name_of(oath)
		row.card = oath_card(oath)
		var width := TitleCard.width_of(row.value, TypeScale.BODY) + 16.0
		if at.x + width > OATHS_LEFT + OATHS_WIDTH:
			at = Vector2(OATHS_LEFT, at.y + GIFT_STEP)
		_add_rows(at, width, [row], GIFT_STEP)
		at.x += width + 8.0


## What a sworn oath says when pointed at: what it does and what keeping it pays.
static func oath_card(oath: int) -> String:
	return "%s\n%s" % [Oaths.ALL[oath][4], BuildText.quiet("+%d renown if the hunt is won." % Oaths.renown_of(oath))]


## What a gift he holds says when pointed at: what it gives, and what it is on the way to.
static func gift_card(gifts: Blessings, blessing: int) -> String:
	var held := gifts.held(blessing)
	var lines: PackedStringArray = [Blessings.text(blessing)]
	var most := int(Blessings.ALL[blessing][5])
	if held > 1:
		lines.append(BuildText.quiet("You carry %s, and each gives this." % ("all %d" % most if held >= most else "%d of %d" % [held, most])))
	elif most > 1:
		lines.append(BuildText.quiet("You carry 1 of %d." % most))
	if Blessings.is_runed(blessing):
		lines.append(BuildText.quiet("Given for a rune on your bracer."))
	if Blessings.is_joined(blessing):
		var both := Blessings.parents(blessing)
		lines.append(BuildText.quiet("Joined gift of %s and %s." % [Blessings.title(both[0]), Blessings.title(both[1])]))
	for way: Array in gifts.leads_to(blessing):
		var joined: int = way[0]
		var other: int = way[1]
		if gifts.held(other) > 0:
			lines.append(BuildText.colored("%s is within reach: the gods will offer it." % Blessings.title(joined), Palette.GOLD.to_html(false)))
		else:
			lines.append(BuildText.quiet("With %s, opens %s." % [Blessings.title(other), Blessings.title(joined)]))
	return "\n".join(lines)


## A heading with rows under it. Returns where the next one can start.
func _add_group(title: String, at: Vector2, width: float, rows: Array[Row], step := STEP) -> Vector2:
	_headings.append([title, at, width])
	return _add_rows(at + Vector2(0, 14), width, rows, step)


func _add_rows(at: Vector2, width: float, rows: Array[Row], step: float) -> Vector2:
	for row: Row in rows:
		row.position = at
		row.size = Vector2(width, step)
		# The mark reaches every line the mouse reaches, so the keys read where a number comes from too.
		row.focus_mode = Control.FOCUS_ALL
		row.mouse_entered.connect(row.grab_focus)
		row.mouse_entered.connect(_light.bind(row, true))
		row.mouse_exited.connect(_light.bind(row, false))
		row.focus_entered.connect(row.queue_redraw)
		row.focus_entered.connect(UiSound.move)
		row.focus_exited.connect(row.queue_redraw)
		_card.watch(row, tell.bind(row))
		add_child(row)
		_rows.append(row)
		at.y += step
	return at


func _light(row: Row, on: bool) -> void:
	row.lit = on
	row.queue_redraw()


## What the card says of a line: where its number comes from. Nothing for a line with nothing to add.
func tell(row: Row) -> Dictionary:
	if row.card == "" and row.card_title == "":
		return {}
	return {"title": row.card_title, "color": row.color, "text": row.card, "picture": row.picture}


## `base` is what he has with no gear at all.
func _number(label: String, stat: StringName, now: float, base: float, format := "%d", less_is_better := false, note := "") -> Row:
	var row := Row.new()
	row.label = label
	# "None" where a zero would need words after it.
	row.value = "None" if is_zero_approx(now) and format.contains(" ") else _write(format, now)
	var gain := (base - now) if less_is_better else (now - base)
	if not is_zero_approx(gain):
		row.color = Color(BuildText.BETTER if gain > 0.0 else BuildText.WORSE)
	row.card_title = label
	row.card = _origin(stat, "None" if is_zero_approx(base) and format.contains(" ") else _write(format, base), note)
	return row


func _last_stand() -> Row:
	var row := Row.new()
	row.label = "Last Stand"
	row.value = "Ready" if player.has_last_stand else "Used"
	row.color = Player.STAND_COLOR if player.has_last_stand else Palette.QUIET
	row.card_title = row.label
	row.card = "Once on each map, a blow that would kill you leaves you with 1 health. It throws enemies back, and for %.1f seconds nothing can hurt you while you heal %d%%." % [Player.STAND_TIME, roundi(Player.STAND_HEALTH * 100.0)]
	return row


func _yes_no(label: String, stat: StringName) -> Row:
	var row := _number(label, stat, inventory.stat(stat, 0.0), 0.0)
	row.value = "Shown" if inventory.stat(stat, 0.0) > 0.0 else "Hidden"
	row.card = _origin(stat, "Hidden", "")
	return row


func _skill(socket: int) -> Row:
	var bracer := inventory.bracer
	var spec := bracer.spec_at(socket)
	var row := Row.new()
	row.label = spec.rune.title
	row.detail = "%s    %s%d damage, %.1f times a second" % [BuildText.key(bracer.skill_number(socket)), "%d x " % spec.projectiles if spec.projectiles > 1 else "", roundi(spec.hit_damage()), 1.0 / spec.cooldown]
	row.value = "%d a second" % roundi(spec.hit_damage() / spec.cooldown)
	row.color = spec.rune.color
	row.picture = RuneArt.texture(spec.rune)
	row.card_title = spec.rune.title
	var lines := BuildText.skill(spec.rune, socket, bracer)
	lines.append(BuildText.quiet("%s counts one hit on one enemy each time." % row.value))
	if spec.parts.size() > 1:
		for element: StringName in spec.parts:
			lines.append("%d of the damage is %s" % [roundi(spec.parts[element]), element])
	if not bracer.mods.is_empty():
		lines.append(BuildText.quiet("\n" + bracer.title))
		for mod: StatMod in bracer.mods:
			lines.append(mod.describe())
	row.card = "\n".join(lines)
	return row


## Each worn piece that changes this number, and what the well and the gods add.
func _origin(stat: StringName, base: String, note: String) -> String:
	var lines: PackedStringArray = ["Without gear: %s" % base]
	for gear: Gear in inventory.worn():
		for mod: StatMod in gear.mods:
			if mod.stat == stat:
				lines.append("%s: %s" % [BuildText.colored(gear.title, gear.color().to_html(false)), mod.describe()])
	for mod: StatMod in inventory.boons.mods():
		if mod.stat == stat:
			lines.append("%s: %s" % [BuildText.colored("Mimir's well", Station.SOUL.to_html(false)), mod.describe()])
	for mod: StatMod in inventory.blessings.mods():
		if mod.stat == stat:
			lines.append("%s: %s" % [BuildText.colored("Gifts of the gods", Palette.GOLD.to_html(false)), mod.describe()])
	for id: StringName in inventory.artifacts.held:
		if Artifacts.touches(id, stat):
			lines.append("%s: %s" % [BuildText.colored(Artifacts.title(id), Artifacts.COLOR.to_html(false)), Artifacts.says(id)])
	# What he chose at each level, or the lines above would not add up to the number.
	for mod: StatMod in inventory.growth.mods():
		if mod.stat == stat:
			lines.append("%s: %s" % [BuildText.colored("Levels gained", Palette.GOLD.to_html(false)), mod.describe()])
	if lines.size() == 1:
		lines.append(BuildText.quiet("Nothing you wear changes it."))
	if note != "":
		lines.append(BuildText.quiet("\n" + note))
	return "\n".join(lines)


static func _write(format: String, amount: float) -> String:
	return format % (amount if format.contains(".") else float(roundi(amount)))
