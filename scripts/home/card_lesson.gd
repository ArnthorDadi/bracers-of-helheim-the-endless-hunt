class_name CardLesson
extends Control
## The lesson of the collection, once, after his first hunt: what he meets and finds becomes a card, and souls buy cards.
## A strip of paper over the book says it, and a light goes round what he is to choose next. It only points: every other
## card, ribbon and way out works as ever. The collection tells it where he is and what he bought.

## NONE while there is no lesson. Then that what he met is a card, that souls buy one, and that the one he bought is his.
enum Step { NONE, FOUND, BUY, BOUGHT }

const SIZE := Vector2(660, 62)
## The upgrade he is led to, if he can pay for it: the cheapest there is.
const VIGOR := 0
## How fast the light beats, and how far outside a thing it goes round it.
const BEAT := 4.0
const AROUND := 5.0

var step := Step.NONE
var _said: Array[String] = ["", ""]
var _light := Rect2()
var _age := 0.0


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_on() -> bool:
	return step != Step.NONE


## He has turned to a tab: the upgrades are where he is to buy.
func turned_to(tab: int) -> void:
	if step == Step.FOUND and tab == Cards.Kind.UPGRADES:
		step = Step.BUY


## Whether the light is to go round the ribbon of the upgrades.
func wants_ribbon(tab: int) -> bool:
	return tab != Cards.Kind.UPGRADES and (step == Step.FOUND or step == Step.BUY)


## The upgrade he is to lift: Vigor, or another he can pay for when he has all of that. -1 when he can pay for none.
static func to_buy(deck: Cards) -> int:
	var can: Array = deck.keys_of(Cards.Kind.UPGRADES).filter(func(boon: int) -> bool: return deck.can_buy(Cards.Kind.UPGRADES, boon))
	return -1 if can.is_empty() else VIGOR if can.has(VIGOR) else can[0]


## What the strip says now: the lesson, and under it what to do.
func words(deck: Cards, tab: int, is_lifted: bool) -> Array[String]:
	var go := "Open the lit ribbon, Upgrades. %s and %s go between the ribbons." % [Keys.name_of(&"skill_3"), Keys.name_of(&"skill_4")]
	match step:
		Step.FOUND:
			return ["All you meet and find on a hunt becomes a card here.", go]
		Step.BUY:
			if to_buy(deck) < 0:
				return ["Souls buy cards. Bosses pay them.", ""]
			var has := "Souls buy cards. You have %d." % deck.saga.souls
			if tab != Cards.Kind.UPGRADES:
				return [has, go]
			return [has, "The button under the card buys it." if is_lifted else "Lift this one."]
		Step.BOUGHT:
			return ["Yours for good.", "The other ribbons sell runes and artifacts."]
	return ["", ""]


## Says this, with the light round `light`, which is measured from the strip's parent. No light where that is empty.
func show_now(said: Array[String], light: Rect2, delta: float) -> void:
	_age += delta
	_said = said
	_light = light
	queue_redraw()


func _draw() -> void:
	if not is_on() or _said[0] == "":
		return
	if _light.has_area():
		var beat := 0.5 + 0.5 * sin(_age * BEAT) if Settings.screen_effects else 1.0
		var around := Rect2(_light.position - position, _light.size).grow(AROUND)
		draw_rect(around.grow(3.0), Palette.faded(Palette.GOLD, 0.15 + 0.2 * beat), false, 8.0)
		draw_rect(around, Palette.faded(Palette.GOLD, 0.6 + 0.4 * beat), false, 3.0)
	# A strip cut by hand: no edge is quite straight.
	var sheet := PackedVector2Array([Vector2(3, 2), Vector2(SIZE.x * 0.4, 0), Vector2(SIZE.x - 2, 3), Vector2(SIZE.x, SIZE.y - 4), Vector2(SIZE.x * 0.55, SIZE.y), Vector2(0, SIZE.y - 2)])
	draw_colored_polygon(sheet, Palette.PAGE)
	sheet.append(sheet[0])
	draw_polyline(sheet, Palette.INK, 2.0, true)
	var font := ThemeDB.fallback_font
	var two := _said[1] != ""
	draw_string(font, Vector2(12.0, 26.0 if two else 38.0), _said[0], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 24.0, TypeScale.LEAD, Palette.INK)
	if two:
		draw_string(font, Vector2(12.0, 49.0), _said[1], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 24.0, TypeScale.BODY, Palette.INK)
