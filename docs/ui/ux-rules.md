# UX rules

What every menu does the same way. Task 2 of the [overhaul plan](overhaul-plan.md). The shared pieces (tasks 7 to 12) build these in; the audits (tasks 29 to 31) check them.

Where a rule changes what the game does today, "Today" says how. Pictures of today are in the [inventory](inventory.md).

## What a screen must make obvious

At a glance, without reading the body text:

1. **Where he is:** one heading, top left.
2. **What he can choose, and which one is marked.**
3. **What it costs or gives, and which keys act.**

## Layout

- **One box.** Everything sits in a 1280×720 box in the middle of the window. A wider or taller window shows more backdrop, never moved content. *Today: station screens are pinned to the top left.*
- **Margins:** 80 px left and right, 48 px top, 32 px bottom.
- **Heading:** top left of the box, carved. One per screen.
- **Sub-line:** one sentence under the heading, quiet colour. Says what to do here, not a story. Optional.
- **Purse:** on the heading's line, at the right edge of the box. Only the currencies this screen spends. *Today: five different places.*
- **Hint line:** bottom right of the box, quiet colour, on every screen: `Arrows  choose    Enter  select    Esc  back`. A screen adds its own keys to the left of these. A screen with no way back leaves "Esc back" out. *Today: three forms, and none on the screens that stop a fight.*
- **Choices:** in the middle. Lists in one column, and cards in one column too, but for the collectable cards (`DealtCard`: level up and the hoard), which stand side by side, three at most.

## How many choices

- **Cards:** at most 4 in a column. More becomes a list.
- **List rows:** at most 12 on screen. More scrolls, and the list shows that it does.
- **Buttons beside the main choice** (reroll, skip, leave): at most 2, below the cards, smaller than a card.

## Keys

The same on every screen. He can change the keys; these are the actions.

| Action | Keys as shipped | Does |
|---|---|---|
| Move | Arrows, and the move keys (W A S D) | Next choice. Up and down in a column. Left and right change a slider, or step between buttons or collectable cards side by side. |
| Accept | Enter, Space, left click | Takes the marked choice. This is the engine's fixed accept action; the dodge key does not accept. *Today: the hoard also takes the dodge key.* |
| Back | Esc | One step back: sub-page to page, page to game. |
| Tab left, tab right | Q, E | On tabbed screens only. |

- **The mouse marks what it is over** and a click takes it. Keys and mouse always agree on which choice is marked.
- **A row of collectable cards:** left and right walk it round the ends. Down goes to the buttons under it, one by one, and then back to the card he was on.
- **Lists and columns wrap:** down from the last is the first. Where buttons stand under the cards, cards and buttons are one loop: down from the last card is the left button, down from a button is the first card, up from the first card is the left button. Left and right step between buttons side by side and do nothing on a card. *Today: menus wrap; choice screens stop on up and down, and left and right walk the cards round.*
- **A choice he cannot take stays visible**, dimmed, says why ("12 more gold"), and can be marked but not taken. Accept on it plays the deny sound. *Today: menus skip a row he cannot take.*

## Screens that stop a fight

Level up, hoard, blessing, rest site, merchant, omen.

- **The game pauses** when one opens and runs again when it closes. The screen does this itself; no caller has to.
- **It does not listen for 0.6 seconds** after it opens, for keys or mouse, so a blow he was throwing does not choose for him: left click is both attack and accept. The cards show that they are not ready (dimmed), then light. *Today: 0.3, 0.4 and 0.6 on different screens, and none on the blessing.*
- **Nothing behind it takes input** while it is open.
- **Esc where there is a way out** (merchant's "Go on", hoard's "Leave them all") takes that way out. *Today: the merchant ignores Esc.*
- **Esc where there is none** (level up, blessing, rest site, omen) opens the pause menu over the screen. He can always reach settings or leave the game; he cannot skip the choice. Closing the pause menu comes back to the choice with the game still paused, and the 0.6 seconds start again. "Give up" ends the hunt and the choice with it. "Save and leave" is not shown there: leaving would lose the choice, so the pause menu says "Choose first, then you can save and leave." *Today: Esc does nothing there.*
- **The hoard** opens its own way: the 0.6 seconds guard the key that lands the spinning pictures, and Esc leaves only once they have landed.

## Backdrop and the HUD

- **A full screen hides the HUD** and the minimap, and dims the game behind it to one strength. *Today: four backdrop strengths (0.78, 0.8, 0.84, 0.96); only the hoard and the Gear and Stats tabs hide the HUD.*
- **The pause menu** dims the game and hides the HUD the same way.
- **A side panel** (stage cleared) is part of the HUD and hides nothing.

## Text

- **Carved letters:** headings and the label of every button. A label is a few words.
- **Plain letters:** numbers, prices, sentences, key names, body text.
- **Smallest text:** 18 px at 1080p, which is 12 px in the 720-high box. Nothing smaller.
- **Contrast:** at least 4.5 to 1 against what is behind it, measured on the dimmed backdrop.
- **Long text:** a name is cut with "…" at its box's edge; a sentence wraps to at most 2 lines. A box never grows to fit its text.
- **Colour is never the only sign.** Rare, cursed, cannot pay: each also has a word or a mark.

## Motion and sound

- **One way to open and close:** the screen's pieces fade and glide in as the title's rows do. It can be used from the first frame, except where the 0.6 seconds apply.
- **Screen effects setting** scales glides and flashes, down to none at 0; fades stay.
- **Four sounds:** move, accept, back, deny. Played by the shared pieces, never by a screen. A screen's own event sounds stay its own (a reel's tick, a prize taken).

## Picked while writing this

The plan left these open. They are choices, not facts, and cheap to change before task 8:

- Purse at the right of the heading's line.
- Hint line bottom right, as on the title.
- 0.6 seconds of not listening, the longest in use today.
- Lists wrap.
- Esc on a forced choice opens the pause menu.
