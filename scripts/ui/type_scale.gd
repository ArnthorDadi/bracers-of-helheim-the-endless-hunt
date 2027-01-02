class_name TypeScale
extends RefCounted
## The sizes every menu is written in. What each is for is in docs/ui/style.md.
## Plain sizes are font sizes. Carved heights are cap heights of RuneTitle's letters, each with its weight.

## Words across the screen: a fall, a win, a boss.
const BANNER := 46
const HEADING := 30
## A button's label.
const BUTTON := 26
## A card's name; a number that matters.
const LEAD := 22
## A row in a long list; a tab.
const LIST := 18
const BODY := 16
const SMALL := 14
## Print on a card or a tag, where SMALL has no room. Nothing is written smaller: at 1080 lines it is 18 pixels.
const SMALLEST := 12

const PLAIN: Array[int] = [BANNER, HEADING, BUTTON, LEAD, LIST, BODY, SMALL]

## The game's name.
const CARVED_DISPLAY := 50.0
const CARVED_BANNER := 36.0
const CARVED_HEADING := 24.0
const CARVED_BUTTON := 21.0
const CARVED_LIST := 15.0

## The weight of the stroke for each carved height.
const WEIGHTS: Dictionary[float, float] = {CARVED_DISPLAY: 7.5, CARVED_BANNER: 5.6, CARVED_HEADING: 3.8, CARVED_BUTTON: 3.4, CARVED_LIST: 2.4}

## The dark outline of plain text is this wide at LEAD and above, and OUTLINE_SMALL below.
const OUTLINE := 6
const OUTLINE_SMALL := 5


static func outline_of(size: int) -> int:
	return OUTLINE if size >= LEAD else OUTLINE_SMALL


## The weight for a carved height. One that is not in the table gets the share the table's own keep to.
static func weight_of(height: float) -> float:
	return WEIGHTS.get(height, height * 0.16)
