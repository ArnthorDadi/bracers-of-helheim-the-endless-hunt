# Style: what the title screen is made of

The title screen is the approved look, and every other menu is built from the numbers on this page. The code holds the same numbers in `scripts/ui/palette.gd` (`Palette`) and `scripts/ui/type_scale.gd` (`TypeScale`), and a unit test holds each screen folder to how many colours it may write for itself. Where this page and those two disagree, they are right and this page is wrong.

How it came to be is in the [overhaul plan](overhaul-plan.md).

## Colours

Names say what a colour is for.

| Name | Value | For |
|---|---|---|
| `DARK` | 0.01, 0.02, 0.05 | The outline behind every letter, at alpha 0.9. The dim behind a screen, at alpha 0.88. |
| `SHADE` | 0, 0, 0 at alpha 0.78 | A band behind numbers that lie over the game |
| `PANEL` | 0.055, 0.075, 0.11 | Fill of a card or box |
| `BORDER` | 0.33, 0.42, 0.53 | Edge of a card or box at rest. Never text: 3.4 to 1 on `PANEL`. |
| `ICE` | 0.78, 0.94, 1.0 | Headings |
| `TEXT` | 0.9, 0.92, 0.95 | Body text, numbers |
| `IDLE` | 0.7, 0.8, 0.88 | A button's label at rest |
| `QUIET` | 0.62, 0.72, 0.8 | Sub-lines, hints, what matters less |
| `DIMMED` | 0.5, 0.57, 0.65 | A choice he cannot take. Always with a word that says why. |
| `LIT` | 1.0, 0.76, 0.4 | The marked choice, and only that |
| `GOLD` | 1.0, 0.9, 0.45 | "The best yet", a win, a hoard |
| `DANGER` | 1.0, 0.42, 0.36 | What destroys or costs blood; a fall |
| `BETTER` | 0.55, 0.94, 0.55 | A number that rose |
| `WORSE` | 1.0, 0.54, 0.45 | A number that fell |
| `SOUL` | 0.55, 0.95, 0.85 | Souls, the only money |
| `INK` | 0.09, 0.08, 0.11 | Words printed on paper: the face of a collectable card |

`RENOWN` is still in `Palette`, but renown became souls and no screen shows it.

The collection's book has colours of its own there too: `COVER`, `PAGE`, `PAGE_SHADE` and `BRASS`, and a dye for each ribbon (`WELD`, `MADDER`, `WOAD`, `LICHEN`, `MOSS`, `WALNUT`, `GALL`, and `WOOL`).

Every text colour here is at least 4.5 to 1 on `PANEL` and on the dimmed game, even where the game behind is white. The lowest are `DIMMED` at 4.9 and `DANGER` at 5.6. A test holds them to it.

Not in the palette, on purpose:

- **The colour of a thing in the world** (a rune, an element, a rarity). A card takes that colour from the thing it shows. The palette is for the frame around it.
- **The title picture's own colours**, such as the amber of "The endless hunt". They belong to that picture.

**`LIT` and `GOLD` have two jobs.** The marked choice is always `LIT`, and nothing else is.

## Letters

Two kinds.

**Carved** (`RuneTitle`): capitals only, drawn as strokes. A dark stroke `weight + 4` wide, then the colour darkened by 0.42 at `weight`, then the colour itself at 0.55 of the weight, lifted up and left by 0.14 of it. Height is cap height.

The set has A to Z, 0 to 9 and `' . , ! ? % + / ( ) - :`. Any other character draws a crossed box, so a gap shows on screen. A test reads every button label and short heading in the scripts and fails if one would lose a character.

Tried at every height in the table (task 7). At 21 and above it reads well. At 15 it reads, but digits and `%` are tight: use 15 for short words such as a tab's name, not for a price or a sentence.

**Plain:** the engine's default font, with a `DARK` outline.

| Name | Plain size | Carved height | Carved weight | For |
|---|---|---|---|---|
| `DISPLAY` | – | 50 | 7.5 | The game's name |
| `BANNER` | 46 | 36 | 5.6 | Words across the screen: a fall, a win, a boss |
| `HEADING` | 30 | 24 | 3.8 | Screen heading |
| `BUTTON` | 26 | 21 | 3.4 | A button's label |
| `LEAD` | 22 | – | – | A card's name; a number that matters |
| `LIST` | 18 | 15 | 2.4 | A row in a long list; a tab |
| `BODY` | 16 | – | – | Sentences, a card's body, sub-lines |
| `SMALL` | 14 | – | – | Hints, small print |

- **The table's numbers are the constants,** the carved ones with `CARVED_` before the name. A carved height is about 0.8 of the plain size it stands in for, and its weight about 0.16 of the height. The title's four rows are larger: 27 high at 4.0.
- **Outline of plain text:** 6 px at `LEAD` and above, 5 px below.
- `SMALL` at 14 is above the floor in the [UX rules](ux-rules.md) (12).
- `BANNER` is for the few moments that are words and nothing else.

## Spacing

| What | Value | Where |
|---|---|---|
| Content box | 1280×720, margins 80 left and right, 48 top, 32 bottom | `ScreenFrame` |
| Row of a button list | 46 high, 6 apart | `MenuList` |
| Row of a settings list | 38 high, 3 apart | `settings_menu.gd` |
| Row of a long list | 26 high, 0 apart | `controls_menu.gd` |
| Label inset in its row | 14, and 14 more when marked | `CarvedButton` (`MARGIN`, `STEP`) |
| The title's rows | 54 from one to the next, 78 from the left | `TitleGate` |
| Edge of a card | 3 px | `ChoiceCard` |

## The mark on the chosen row

There are two, each for its own case.

**In a list or under cards.** This is `CarvedButton.draw_mark`, and it is the standard:

- The label steps 14 px to the right and turns `LIT`, following at a rate of 18 a second.
- Behind it, a band of `LIT`: alpha 0.29 at the left edge (0.13 × 2.2), nothing at the right.
- Before the label, a cut diamond: 0.6 of the letter height across, its middle 18 px left of the words.
- Under the row, a 2 px line: `LIT` at the left, nothing at the right.
- A press flashes the band to full alpha at the left edge, fading in a third of a second.

A row with a slider, and a row of Controls, has a plainer one: a band of `LIT` and a bar at its left edge.

**The title's own four rows,** one under another at the left of the gate. This is `TitleGate._draw_over`:

- At rest the label is `IDLE` darkened by 0.25.
- Marked, it steps 14 px to the right and turns `LIT`, following at a rate of 14 a second. Quit turns `DANGER`.
- Under it, 8 px below the letters, a 2 px line as wide as the word, with a small square at each end.

**A plain card** (`ChoiceCard`) is a row in a column: marked, its edge turns `LIT` and the diamond stands before its name. No second frame, no white box. No screen has one today: all that is chosen from is collectable cards.

**A collectable card** (`DealtCard`: level up, the hoard, the collection, and what a hunt raised) is a piece of paper held in the hand: name, picture in a window, what it is, what it does. Marked, it rises, its edge turns `LIT`, and it tilts towards the mouse; under the keys it sways. The others step back in the hoard. The `screen effects` setting scales the tilt, and at 0 it lies still. Its words are `INK` on paper, a colour on it goes through `Palette.inked`.

How rare it is shows in the ground behind the picture, always with the word printed under it where a thing has a rarity:

| Rank | Ground | Rim |
|---|---|---|
| Common | The thing's own colour, dark | Paper |
| Rare | The same, brighter | Blue |
| Epic | A night with clouds at two depths | Violet |
| Legendary | The night with cosmos foil: three sheets of shapes, the deeper sliding more, the tilt picking each one's colour, and sparks | All colours, shifting |

**Its way in** is the reward, so it is never plain. On a level up the cards are thrown in face down and slapped on the table, then turn over one by one, the plainest first and the best last. An epic or legendary one trembles and shines through its back before it turns (0.4 and 0.72 s). Turned, each bursts with light, sparks and a jolt of the screen, more the rarer it is, and `card_rare`, `card_epic` or `card_legendary` sounds. In the hoard the cards fly out of the chest face down and turn over one by one, the least first, the last at 3.45 s; any key turns them all. A deal takes 1.2 s when all are plain, 2 s with one legendary and 3.4 s with three, and accept or a click ends it at once without taking a card. `Screen effects` scales the spin, the trembling and the jolt.

Every kind of card has a rarity of its own: what it is worth is in [economy.md](../economy.md). How it was kept shows too: a worn one is stained and creased, a mint one is clean.

## Motion

| What | Value | Where |
|---|---|---|
| Rows of a list arrive one after another | 0.045 s apart, 0.22 s each, gliding 46 px from the right | `MenuList` (`ROW_DELAY`, `ROW_TIME`, `ROW_GLIDE`) |
| The title's rows arrive | 0.06 s apart, 0.3 s each, gliding 24 px from the left | `TitleGate` |
| Easing | Fast, then slowing: `1 - (1 - t)³` | |
| A heading is cut stroke by stroke | 0.45 s; the game's name 0.8 s | `ScreenFrame.CARVE_TIME`, `TitleGate` |

Rows can be used from the first frame; they do not wait for the glide.

## Backdrop

The title dims its picture on the left, fading to clear at 0.62 of the width. Other screens have no picture of their own: they dim the game with `DARK` at alpha 0.88 all over.

## What this decides

- One focus mark for lists and cards, and one of its own for the title.
- `LIT` only for the marked choice; `GOLD` kept apart from it, so the two can be told apart.
- Headings are `ICE`, carved, at one size. A screen's own colour goes on a small mark beside the heading.
- A dimmed colour that can still be read.

Not so today: the headings of the pause menu, Settings and Controls are white, and the hoard's is gold and in the middle.

## The world: cut paper

The hunter, the dead and every icon are pieces of cut paper on a dark page.

- **The dead** are cut by `tools/make_dead.gd` (`godot --audio-driver Dummy --script tools/make_dead.gd`), each kind with an outline of its own. To change one, change it there and run it again.
- **The rooms** are coloured card too (`Paper.card`, `shaders/paper_card.gdshader`): every stone is cut a little crooked, with ink between and a marker run over it its own way.
- **The title** is a stack of sheets (`GatePicture`), from the sky at the bottom to the pillars on top. A sheet is one number, `near`: how far it slides with the pointer and how much it grows as he goes in. To add to the picture, lay the piece on the sheet at its depth with `_piece` (shadow, pale edge, face) or `_flat` (stuck on). Warm light is only at the fires, cold light only from the gate.
- **The surface of a body** (strokes, fibres, raised edges) is painted into its picture by `MARKER` in `tools/make_hunter_pieces.gd`, so it costs nothing while playing. Run both tools after changing it.
- **Light falls on the room only.** Hunter and dead are unlit (`CutOut.unlit`), so the room can be dark and they are not.
- **Edges tell rank:** pale paper for the crowd, the elite's own colour for a named one, gold for a boss. A named one is also printed on foil (`shaders/foil.gdshader`).
- **Elements** have one colour and one shape everywhere (`Element`): fire an orange tongue, ice a pale blue splinter, lightning a yellow bolt, a plain blow a bone-white cut.
- **Icons** are still written as 12 by 12 letters in `RuneArt`, which cuts them smooth and inks them.
