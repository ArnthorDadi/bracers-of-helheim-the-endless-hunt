class_name SiteView
extends ChoiceScreen
## A rest site on the hunt's map: no fight. He chooses one thing by the fire and goes on: to rest, which
## closes wounds, or to work on one rune of his bracer or one side weapon, which gains a level.

## What a card is: rest, a level for a rune in his bracer, a level for a side weapon.
enum Kind { REST, RUNE, SIDE }
## Rest is always the first card.
const REST := 0
## More choices than this stand as low cards, a line each, so all of them fit.
const WHOLE_CARDS := 5
const WORK_COLOR := Color(0.5, 0.75, 1.0)

var _player: Player
## What he chooses from (see `choices`).
var _choices: Array[Dictionary] = []


func _init() -> void:
	super()
	closable = false
	heading = "Rest site"
	line = "No one hunts you here. Rest, or work on one thing: it gains a level. Then the way goes on."
	# Before anyone else hears of the choice, so what they open stands over nothing.
	chosen.connect(func(_card: int) -> void: close())


func open_for(player: Player) -> void:
	_player = player
	_choices = choices(player)
	clear()
	var low := _choices.size() > WHOLE_CARDS
	for said: Dictionary in _choices:
		var shown := ChoiceCard.new()
		shown.low = low
		shown.title = said["title"]
		shown.body = said["short"] if low else said["says"]
		shown.color = said["color"]
		if said["kind"] == Kind.REST:
			shown.picture = RuneArt.picture(&"rest", said["color"])
		else:
			var rune: Rune = said["rune"]
			shown.draw_picture = func(on: ChoiceCard, middle: Vector2, _color: Color) -> void:
				var side := minf(48.0, on.size.y - 12.0)
				ItemArt.draw_rune(on, Rect2(middle - Vector2(side, side) / 2.0, Vector2(side, side)), rune)
		add_card(shown)
	# The mark starts on what he needs more: rest when he is hurt, else the first thing to work on.
	start = REST if player.health < player.max_health() * 0.7 or _choices.size() == 1 else 1
	open_anew()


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


## For a test or a tool: it does not wait as a key or a click must.
func take(number: int) -> void:
	if visible and number >= 0 and number < _choices.size():
		card(number).pressed.emit()
