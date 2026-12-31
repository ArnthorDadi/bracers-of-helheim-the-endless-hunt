class_name Palette
extends RefCounted
## The colours every menu is built from. What each is for, and where it comes from, is in docs/ui/style.md.
## A thing in the world keeps its own colour (a rune, a blessing, a rarity): these are for the frame around it.

## The outline behind every letter, and the dim behind a screen.
const DARK := Color(0.01, 0.02, 0.05)
const OUTLINE_ALPHA := 0.9
const DIM_ALPHA := 0.88
## A band behind numbers that lie over the game.
const SHADE := Color(0.0, 0.0, 0.0, 0.78)
## The fill of a card or box, and its edge at rest. The edge is never text: too dim on the fill.
const PANEL := Color(0.055, 0.075, 0.11)
const BORDER := Color(0.33, 0.42, 0.53)
const ICE := Color(0.78, 0.94, 1.0)
const TEXT := Color(0.9, 0.92, 0.95)
## A button's label at rest.
const IDLE := Color(0.7, 0.8, 0.88)
const QUIET := Color(0.62, 0.72, 0.8)
## A choice he cannot take. Always with a word that says why.
const DIMMED := Color(0.5, 0.57, 0.65)
## The marked choice, and only that.
const LIT := Color(1.0, 0.76, 0.4)
## Money, and "the best yet".
const GOLD := Color(1.0, 0.9, 0.45)
const DANGER := Color(1.0, 0.42, 0.36)
const BETTER := Color(0.55, 0.94, 0.55)
const WORSE := Color(1.0, 0.54, 0.45)
const SOUL := Color(0.55, 0.95, 0.85)
const RENOWN := Color(0.35, 0.85, 1.0)
## Words printed on paper: the face of a collectable card.
const INK := Color(0.09, 0.08, 0.11)
## The collection's book: its cover, its pages, and the pages where the light does not reach.
const COVER := Color(0.3, 0.16, 0.1)
const PAGE := Color(0.8, 0.71, 0.54)
const PAGE_SHADE := Color(0.58, 0.46, 0.31)
const BRASS := Color(0.74, 0.56, 0.24)
## The dyes of the north, for the book's ribbons: madder, woad, weld, weld over woad, walnut, lichen, and wool
## left as it was shorn.
const MADDER := Color(0.66, 0.17, 0.13)
const WOAD := Color(0.2, 0.34, 0.55)
const WELD := Color(0.84, 0.69, 0.24)
const MOSS := Color(0.34, 0.45, 0.2)
const WALNUT := Color(0.44, 0.28, 0.15)
## Oak gall and iron: the grey of old ink.
const GALL := Color(0.42, 0.45, 0.5)
const LICHEN := Color(0.45, 0.25, 0.44)
const WOOL := Color(0.86, 0.81, 0.69)

## Every colour words are written in. Each must be readable on a panel and on the dimmed game.
const WORDS: Array[Color] = [ICE, TEXT, IDLE, QUIET, DIMMED, LIT, GOLD, DANGER, BETTER, WORSE, SOUL, RENOWN]
## The least that text must stand out from what is behind it, as WCAG counts it.
const LEAST_CONTRAST := 4.5


static func outline() -> Color:
	return Color(DARK, OUTLINE_ALPHA)


## A colour as solid as `seen`, 0 to 1.
static func faded(color: Color, seen: float) -> Color:
	return Color(color, seen)


## What lies over the game behind a full screen.
static func dim() -> Color:
	return Color(DARK, DIM_ALPHA)


## A colour dark enough to be read on pale paper, still its own hue, with some to spare for light that falls on it.
static func inked(color: Color, page: Color) -> Color:
	var made := color
	while contrast(made, page) < LEAST_CONTRAST + 1.5:
		made = made.darkened(0.08)
	return made


## How far two colours stand apart, 1 to 21, as WCAG counts it. Both are taken as solid: lay a see-through one
## over what is behind it first.
static func contrast(one: Color, other: Color) -> float:
	var lights := Vector2(_light(one), _light(other))
	return (maxf(lights.x, lights.y) + 0.05) / (minf(lights.x, lights.y) + 0.05)


static func _light(color: Color) -> float:
	var parts: Array[float] = []
	for part: float in [color.r, color.g, color.b]:
		parts.append(part / 12.92 if part <= 0.03928 else pow((part + 0.055) / 1.055, 2.4))
	return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
