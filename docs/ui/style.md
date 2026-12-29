# Style: what the title screen is made of

The title screen is the approved look. This page writes down its numbers so the other screens can be built from them. Task 3 of the [overhaul plan](overhaul-plan.md). Task 4 turns the two tables into `Palette` and `TypeScale`.

Read from `scripts/menu/title_gate.gd`, `menu_list.gd`, `title.gd`, `rune_title.gd`, `settings_menu.gd` and `controls_menu.gd`.

Where the title has no answer (a dimmed choice, a card's edge) the value is taken from the screen that does it best today, and the row says so.

## Colours

Names say what a colour is for.

| Name | Value | For | Today it is |
|---|---|---|---|
| `dark` | 0.01, 0.02, 0.05 | The outline behind every letter, at alpha 0.9. The dim behind a screen, at alpha 0.88. | Outline of `MenuList` text; `RuneTitle` uses 0.01, 0.03, 0.06; the title's wall dark is 0.0, 0.01, 0.03 |
| `shade` | 0, 0, 0 at alpha 0.78 | A band behind numbers that lie over the game | `FallView.BAND`; the HUD's own are 0.55 to 0.78 |
| `panel` | 0.055, 0.075, 0.11 | Fill of a card or box | `StationView.PANEL`; level up 0.05, 0.07, 0.11; hoard 0.05, 0.06, 0.1 |
| `border` | 0.33, 0.42, 0.53 | Edge of a card or box at rest. Never text: 3.4 to 1 on `panel`. | `StationView.BORDER` |
| `ice` | 0.78, 0.94, 1.0 | Headings | `RuneTitle.ICE`, the game's name. Headings of the title's pages are white today. |
| `text` | 0.9, 0.92, 0.95 | Body text, numbers | Notes on "Start over?" |
| `idle` | 0.7, 0.8, 0.88 | A button's label at rest | `MenuList.IDLE` |
| `quiet` | 0.62, 0.72, 0.8 | Sub-lines, hints, what matters less | `MenuList.NOTE`; `QUIET` 0.62, 0.69, 0.77 in three files; `Station.QUIET` 0.75, 0.8, 0.88 at alpha 0.75 |
| `dimmed` | 0.5, 0.57, 0.65 | A choice he cannot take. Always with a word that says why. | New. Today `QUIET` at alpha 0.45 or 0.5, which is under 4.5 to 1 on `panel`; this is 5.8, and 4.9 on the game at its brightest behind the dim. |
| `lit` | 1.0, 0.76, 0.4 | The marked choice, and only that | `MenuList.LIT` |
| `gold` | 1.0, 0.9, 0.45 | Money, and "the best yet" | New value. Today nine golds in six values, most often 1.0, 0.85, 0.4, which is too near `lit` to tell apart. |
| `danger` | 1.0, 0.42, 0.36 | What destroys or costs blood; a fall | `Title.DANGER`, `FallView.RED` |
| `better` | 0.55, 0.94, 0.55 | A number that rose | `ItemTile.BETTER`; `PowerView` 0.55, 1.0, 0.55; hoard 0.55, 0.95, 0.6 |
| `worse` | 1.0, 0.54, 0.45 | A number that fell | `ItemTile.WORSE`; two others close by |
| `soul` | 0.55, 0.95, 0.85 | Souls | `Station.SOUL` |
| `renown` | 0.35, 0.85, 1.0 | Renown | `Station.RUNE` |

Every text colour here is at least 4.5 to 1 on `panel` and on the dimmed game, even where the game behind is white. The lowest are `dimmed` at 4.9 and `danger` at 5.6. A test holds them to it.

Not in the palette, on purpose:

- **The colour of a thing in the world** (a rune, a blessing, a room kind, a rarity). A card takes that colour from the thing it shows. The palette is for the frame around it.
- **The title picture's own colours**, such as the amber of "The endless hunt". They belong to that picture.

**`lit` and `gold` have two jobs.** Today gold marks headings, money, the marked card and "the best yet" alike. After the overhaul the marked choice is always `lit`, and nothing else is.

## Letters

Two kinds.

**Carved** (`RuneTitle`): capitals only, drawn as strokes. A dark stroke `weight + 4` wide, then the colour darkened by 0.42 at `weight`, then the colour itself at 0.55 of the weight, lifted up and left by 0.14 of it. Height is cap height.

The set has A to Z, 0 to 9 and `' . , ! ? % + / ( ) - :`. Any other character draws a crossed box, so a gap shows on screen. A test reads every button label and short heading in the scripts and fails if one would lose a character.

Tried at every height in the table (task 7). At 21 and above it reads well. At 15 it reads, but digits and `%` are tight: use 15 for short words such as a tab's name, not for a price or a sentence.

**Plain:** the engine's default font, with a `dark` outline.

| Name | Plain size | Carved height | Carved weight | For | Today |
|---|---|---|---|---|---|
| `display` | – | 50 | 7.5 | The game's name | `NAME_HEIGHT` |
| `banner` | 46 | 36 | 5.6 | Words across the screen: a fall, a win, a boss | 38, 44, 46, 48 on fall, hoard, merchant, rest site, omen, station headings |
| `heading` | 30 | 24 | 3.8 | Screen heading | `add_heading` 30 |
| `button` | 26 | 21 | 3.4 | A button's label | `font_size` 26; title rows 21 high at 3.4 |
| `lead` | 22 | – | – | A card's name; a number that matters | 20, 22, 24 |
| `list` | 18 | 15 | 2.4 | A row in a long list; a tab | 17, 18, 19; `UNDER_HEIGHT` 15 at 2.4 |
| `body` | 16 | – | – | Sentences, a card's body, sub-lines | 15, 16 |
| `small` | 14 | – | – | Hints, small print | 13, 14 |

- **The table's numbers are the constants.** A carved height is about 0.8 of the plain size it stands in for, and its weight about 0.16 of the height; `MenuList` computes both today (20.8 and 3.3 for a button), the title's own rows use 21 and 3.4.
- **Outline of plain text** (a new rule; today it varies from 4 to 6 without pattern): 6 px at `lead` and above, 5 px below.
- `small` at 14 is above the floor in the [UX rules](ux-rules.md) (12). 13 goes.
- Screen headings shrink: 38 to 48 today on stations and choice screens, `heading` after. `banner` is for the few moments that are words and nothing else.

## Spacing

| What | Value | From |
|---|---|---|
| Content box | 1280×720, margins 80 left and right, 48 top, 32 bottom | [UX rules](ux-rules.md); title pages start at 78, stations at 80 |
| Row of a button list | 46 high, 6 apart | `MenuList.row_height`, separation |
| Row of a settings list | 38 high, 3 apart | `settings_menu.gd` |
| Row of a long list | 26 high, 0 apart | `controls_menu.gd` |
| Label inset in its row | 14, and 14 more when marked | `MARGIN`, `STEP` |
| Title's rows side by side | 54 apart | `ROW_GAP` |
| Edge of a card | 3 px | `StationView.style_card` |
| Edge of a small box | 2 px | `HoverCard` |

## The mark on the chosen row

The title has two, and both stay, each for its own case.

**In a column** (every list, every card). This is `MenuList._mark`, and it is the standard:

- The label steps 14 px to the right and turns `lit`, following at a rate of 18 a second.
- Behind it, a band of `lit`: alpha 0.29 at the left edge (0.13 × 2.2), nothing at the right.
- Before the label, a cut diamond: 0.6 of the letter height across, its middle 18 px left of the words.
- Under the row, a 2 px line: `lit` at the left, nothing at the right.
- A press flashes the band to full alpha at the left edge, fading in a third of a second.

**Side by side** (the title's own row, tabs). This is `TitleGate._draw_over`:

- At rest the label is `idle` darkened by 0.25.
- Marked, it rises 3 px and turns `lit`, following at a rate of 14 a second.
- Under it, 9 px below the letters, a 2 px line as wide as the word plus 8 px each side, with a 5 px square at each end.

**A card** is a row in a column: marked, its edge turns `lit` and the diamond stands before its name. No second frame, no white box.

**A collectable card** (`DealtCard`, level up and the hoard) is a piece of paper held in the hand: name, picture in a window, what it is, what it does. Marked, it rises, its edge turns `lit`, and it tilts towards the mouse; under the keys it sways. The others step back in the hoard. The `screen effects` setting scales the tilt, and at 0 it lies still. Its words are `INK` on paper, a colour on it goes through `Palette.inked`.

How rare it is shows in the ground behind the picture, always with the word printed under it where a thing has a rarity:

| Rank | Ground | Rim |
|---|---|---|
| Common | The thing's own colour, dark | Paper |
| Rare | The same, brighter | Blue |
| Epic | A night with clouds at two depths | Violet |
| Legendary | The night with cosmos foil: three sheets of shapes, the deeper sliding more, the tilt picking each one's colour, and sparks | All colours, shifting |

**Its way in** is the reward, so it is never plain. On a level up the cards are thrown in face down and slapped on the table, then turn over one by one, the plainest first and the best last. An epic or legendary one trembles and shines through its back before it turns (0.4 and 0.72 s). Turned, each bursts with light, sparks and a jolt of the screen, more the rarer it is, and `card_rare`, `card_epic` or `card_legendary` sounds. In the hoard the cards fly out of the chest and burst as their reels land. A deal takes 1.2 s when all are plain, 2 s with one legendary and 3.4 s with three, and accept or a click ends it at once without taking a card. `Screen effects` scales the spin, the trembling and the jolt.

Only a level's rises have a rarity. In the hoard it is a look alone (`HoardView.rank_of`): an artifact with a boon and a price is legendary, a rune is epic, the rest are plain.

## Motion

| What | Value | From |
|---|---|---|
| Rows in a column arrive one after another | 0.045 s apart, 0.22 s each, gliding 46 px from the right | `ROW_DELAY`, `ROW_TIME`, `ROW_GLIDE` |
| Rows side by side arrive | 0.06 s apart, 0.3 s each, rising 14 px | `TitleGate` |
| Easing | Fast, then slowing: `1 - (1 - t)³` | `_entered` |
| A heading is cut stroke by stroke | 0.45 to 0.8 s | `carve(progress)` on the title |

Rows can be used from the first frame; they do not wait for the glide.

## Backdrop

The title dims its picture on the left, fading to clear at 0.62 of the width. Other screens have no picture of their own: they dim the game with `dark` at alpha 0.88 all over.

## What this decides

- One focus mark for columns, one for rows side by side.
- `lit` only for the marked choice; `gold` only for money and records, and moved away from `lit` so the two can be told apart.
- Headings are `ice`, carved, at one size. Not gold, and not a colour per screen. A screen's own colour (the merchant's purple, the rest site's green) goes on a small mark beside the heading.
- Eight type sizes, where about seventeen are in use.
- A dimmed colour that can still be read.

## The world: cut paper

The hunter, the dead and every icon are pieces of cut paper on a dark page.

- **The dead** are cut by `tools/make_dead.gd` (`godot --audio-driver Dummy --script tools/make_dead.gd`), each kind with an outline of its own. To change one, change it there and run it again.
- **The rooms** are coloured card too (`Paper.card`, `shaders/paper_card.gdshader`): every stone is cut a little crooked, with ink between and a marker run over it its own way.
- **The title** is a stack of sheets (`GatePicture`), from the sky at the bottom to the pillars on top. A sheet is one number, `near`: how far it slides with the pointer and how much it grows as he goes in. To add to the picture, lay the piece on the sheet at its depth with `_piece` (shadow, pale edge, face) or `_flat` (stuck on). Warm light is only at the fires, cold light only from the gate.
- **The surface of a body** (strokes, fibres, raised edges) is painted into its picture by `MARKER` in `tools/make_hunter_pieces.gd`, so it costs nothing while playing. Run both tools after changing it.
- **Light falls on the room only.** Hunter and dead are unlit (`Draugr.unlit`), so the room can be dark and they are not.
- **Edges tell rank:** pale paper for the crowd, the elite's own colour for a named one, gold for a boss. A named one is also printed on foil (`shaders/foil.gdshader`).
- **Elements** have one colour and one shape everywhere (`Element`): fire an orange tongue, ice a pale blue splinter, lightning a yellow bolt, a plain blow a bone-white cut.
- **Icons** are still written as 12 by 12 letters in `RuneArt`, which cuts them smooth and inks them.
