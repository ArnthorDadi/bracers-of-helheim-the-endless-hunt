# UX rules

What every menu does the same way. The shared pieces build these in: `ScreenFrame`, `ChoiceScreen`, `MenuList`, `CarvedButton` and `UiSound`. Pictures of every screen are in the [inventory](inventory.md).

Where the game does not keep a rule today, "Not so today" says how.

## What a screen must make obvious

At a glance, without reading the body text:

1. **Where he is:** one heading, top left.
2. **What he can choose, and which one is marked.**
3. **What it costs or gives.**

## Layout

- **One box.** Everything sits in a 1280×720 box in the middle of the window. A wider or taller window shows more backdrop, never moved content.
- **Margins:** 80 px left and right, 48 px top, 32 px bottom.
- **Heading:** top left of the box, carved. One per screen. The collection has none: the book says what it is. *Not so today: the hoard's stands in the middle.*
- **Sub-line:** one sentence under the heading, quiet colour. Says what to do here, not a story. Optional.
- **Purse:** on the heading's line, at the right edge of the box. Only what this screen spends. Souls are the only money, and the collection the only screen that spends them.
- **Hint line:** bottom right of the box, quiet colour, and only for a key he could not guess. That the arrows choose, Enter takes and Esc goes back goes without saying: the line that said so on every screen was taken out on 2026-12-27.
- **Choices:** in the middle. Lists in one column, and cards in one column too, but for the collectable cards (`DealtCard`), which stand side by side: three at most on level up and in the hoard, and six to a page in the collection's book.

## How many choices

- **Cards:** at most 4 in a column. More becomes a list.
- **List rows:** at most 12 on screen. More scrolls, and the list shows that it does. *Not so today: Settings has 13, and does not scroll.*
- **Buttons beside the main choice** (reroll, skip, leave): at most 2, below the cards, smaller than a card.

## Keys

The same on every screen. He can change the keys; these are the actions.

| Action | Keys as shipped | Does |
|---|---|---|
| Move | Arrows, and the move keys (W A S D) | Next choice. Up and down in a column. Left and right change a slider, or step between buttons or collectable cards side by side. |
| Accept | Enter, Space, left click | Takes the marked choice. This is the engine's fixed accept action; the dodge key does not accept. *Not so today: the hoard also takes the dodge key.* |
| Back | Esc | One step back: sub-page to page, page to game. |
| Tab left, tab right | Q, E | On tabbed screens only. |

- **The mouse marks what it is over** and a click takes it. Keys and mouse always agree on which choice is marked.
- **A row of collectable cards:** left and right walk it round the ends. Down goes to the buttons under it, one by one, and then back to the card he was on.
- **Lists and columns wrap:** down from the last is the first. Where buttons stand under the cards, cards and buttons are one loop: down from the last card is the left button, down from a button is the first card, up from the first card is the left button. Left and right step between buttons side by side and do nothing on a card.
- **A choice he cannot take stays visible**, dimmed, says why ("Need 12 more souls"), and can be marked but not taken. Accept on it plays the deny sound.

## Screens that stop a fight

Level up, the hoard, and the card that shows an enemy he meets for the first time.

- **The game pauses** when one opens and runs again when it closes. The screen does this itself; no caller has to.
- **It does not listen for 0.6 seconds** after it opens, for keys or mouse, so a blow he was throwing does not choose for him: left click is both attack and accept. Level up's cards still turn over for a while after that: a press then turns them all, and takes none. *Not so today: the hoard waits 0.3.*
- **Nothing behind it takes input** while it is open.
- **Esc where there is a way out** (hoard's "Leave them all") takes that way out.
- **Esc where there is none** (level up) opens the pause menu over the screen. He can always reach settings or leave the game; he cannot skip the choice. Closing the pause menu comes back to the choice with the game still paused, and the 0.6 seconds start again. "Back to the menu" is not shown there: leaving would lose the choice, so the pause menu says "Choose first, then you can leave."
- **The hoard** opens its own way: the wait guards the key that turns all its cards over at once, and Esc leaves only once they are turned.
- **The card of an enemy** has nothing to choose: accept, a click or Esc goes on to the next one met, or back to the fight.

## Lessons

- **A lesson points and never locks.** A light goes round the next thing to choose, and every other choice and way out works as ever.
- **It is given once.** Doing it or leaving it ends it. "Show hints again" brings it back at the same place in a hunt, and turns no card of the collection face down.
- **The collection's lesson** is owed from the end of a first hunt, and is given when he next opens the collection. It opens with the mark on a card, not on Done, so one press too many does not leave it unread. A save from before it has nothing owed.

## Backdrop and the HUD

- **A full screen hides the HUD** and the minimap, and dims the game behind it to one strength.
- **The pause menu** dims the game the same way. *Not so today: the HUD shows through it, faintly.*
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

These were choices, not facts:

- Purse at the right of the heading's line.
- 0.6 seconds of not listening, the longest in use at the time.
- Lists wrap.
- Esc on a forced choice opens the pause menu.
