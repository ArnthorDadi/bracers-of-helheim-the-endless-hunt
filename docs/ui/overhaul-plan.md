# UI overhaul plan

**Finished, and kept as history.** Every task is done but 15, the owner's own hunt. Much of what the tasks name is gone since: the hall with its well, forge, rune stone and map table, and the older hunt with its merchant, omens, rest sites, blessings and bracer screen. Their files (`well_view.gd`, `merchant_view.gd` and the like) are not in the repo. What holds today is in the [UX rules](ux-rules.md), the [style](style.md) and the [inventory](inventory.md).

Goal: every menu looks and behaves like it belongs with the title screen. The title screen is the approved look.

Background and sources: [../research/game-ui-overhaul-process.md](../research/game-ui-overhaul-process.md).

Each checkbox is one small PR. Tick it when merged.

Reviewed against the code by a second reader on 2026-12-26; this version has the fixes.

## Decisions

- **The older hunt is gone** (2026-12-29): its map, merchant, omens, rest sites, blessings, oaths, orbs, gold and the Gear and Stats tabs. Tasks and notes below that name them are history.
- **Upgrades between runs stay** (2026-12-26). A run pays out currencies; they are spent at home on upgrades that make the next run easier, as in Vampire Survivors, Megabonk and Hades. What he carries is lost on death; what he bought at home is not.
  - **Well:** souls for permanent boons. Fits as it is. UI rework only.
  - **Rune stone:** permanent rune unlocks and the starting skill. Fits as it is. UI rework only.
  - **Forge:** sells three orbs for gold and adds a socket for embers. It takes in no gear, so losing gear does not break it. Orbs bought there last for the next run only.
- **Controller: maybe later, not in the MVP** (2026-12-25). Every screen must work with keys alone and show focus, so a controller can be added without rebuilding. No joypad bindings or glyphs now.
- **Hoard chest: the floating cards and the spin stay** (2026-12-26). The picture on each card still runs through prizes before it lands.
- **Carved lettering on every button's label** (2026-12-26). The label is the few words that name the button. Numbers, prices and sentences stay in plain letters beside it, as the title already does.
- **Gold is kept between runs; orbs are not** (2026-12-26). Orbs belong to the run and are deleted when it ends.
- **Playtests are the owner's own** (2026-12-26). No outside tester.
- **World-space text is out of scope** (task 1, 2026-12-26; proposed, not yet confirmed by the owner): damage numbers, enemy health bars and name tags, station labels, drop labels. They belong to the fight. They only take their colours from `Palette`, in task 28.
- **Hero screen: level up** (2026-12-25). It is the reference for card screens only. The well is the second reference, for station screens.

Technical choices (mine, change them if they prove wrong):

- **Colours and type sizes live in a plain script, not a Godot Theme.** `Palette` and `TypeScale` classes with constants. Reason: 79 colour constants and about 420 inline `Color(...)` calls sit in code that a Theme lookup cannot serve: constant arrays, static functions, thirteen `RefCounted` drawing helpers, and tests that read `HoardView.GOLD` and the like. A Theme can be added later for the few real `Button` and `Label` nodes.
- **New frame is built beside `StationView`**, and screens move to it one at a time. Restyling `StationView` in place would change seven screens at once before the look is judged.

## Open

Settled inside a task:

- Input model for choice screens (task 11): **settled.** Real controls with Godot's focus; `ChoiceScreen` owns the list.
- Whether carved letters read at small sizes (task 7).

## Done when

Every task that changes a screen is done when:

- its part of the playtest passes,
- its screenshot in the [inventory page](inventory.md) is replaced (`tools/ui_shots.gd` makes them all again),
- the touched files have no colour or type-size constant of their own left.

## Tasks

### Foundations

- [x] 1. **Inventory page** in `docs/ui/`: one screenshot per menu and one board of every distinct piece (headings, rows, cards, panels, tooltips, footers). No code. Then check this task list against it. Known gaps the list below already covers: pause menu, confirms, sparring picker. Decide here whether world-space text is in scope: damage numbers, enemy health bars and name tags, station labels, drop labels.
- [x] 2. **UX rules**, one page: [ux-rules.md](ux-rules.md). No code. It must state:
  - keys for confirm, back and switch tab, the same everywhere;
  - where the title, hint line and currency sit;
  - how many choices a screen may show;
  - one delay before a choice screen listens (today 0.3 to 0.6 s, five values);
  - lists wrap or stop at the ends (today menus wrap, choice screens stop);
  - what Esc does on a screen with no way out;
  - the game pauses and the HUD hides behind a full screen;
  - content sits in a centred 1280×720 box (today station screens are pinned top-left on wide windows);
  - long text clips or wraps, one rule;
  - smallest text 18 px at 1080p, contrast at least 4.5:1.
- [x] 3. **Style extraction** from the title screen, in [style.md](style.md): palette, type sizes, spacing, motion numbers and the focus mark, as a named list. Sources: `title_gate.gd` (the main title rows), `menu_list.gd`, `title.gd`, `rune_title.gd`, `shaders/title_gate.gdshader`. The title has two focus marks today, an underline on the main rows and a band with a diamond on sub-pages; pick one as the standard. No code.
- [x] 4. **`Palette` and `TypeScale` scripts** (`scripts/ui/palette.gd`, `type_scale.gd`) built from that list. Nothing reads them yet. No pixel change.
- [x] 5. **Point constants at `Palette`** where the value is already identical. Pure rename; tests that read view constants are updated. No pixel change: compare playtest screenshots before and after.
- [x] 6. **Collapse near-duplicate colours**, one family per PR, with before and after screenshots:
  - [x] quiet blues, and the dimmed colour for what he cannot take
  - [x] golds: one gold; the tab he is on and a hovered box are lit
  - [x] panels, and one dim behind every full screen
  - [x] reds, and the greens and reds of a number that rose or fell

  Type sizes are not collapsed here. Widths are measured from them, so each screen moves to the scale in its own rollout task.

### Shared pieces

Each carries its own motion and sound, so screens cannot differ.

- [x] 7. **Carved letter set:** add 0 to 9 and `' . , % + / ( ) ?`. An unknown character draws a visible mark. A test checks that every carved string in the game loses no character. Try carved text at 15 px and record whether it reads.
- [x] 8. **Carved button** (`CarvedButton`, `UiSound`): one piece any screen can use, with the focus mark chosen in task 3, its move, accept and deny sounds, and a disabled state.
- [x] 9. **Screen frame** (`ScreenFrame`): new, beside `StationView`. Backdrop, carved heading, sub-line, currency readout, footer hint, open and close motion, the centred 1280×720 box. Pauses the game and hides the HUD.
- [x] 10. **Choice card** (`ChoiceCard`): one control drawn from `Palette`. Slots: picture, name, body, cost, rarity tag and frame, right-aligned "held" line, mark (bargain, lucky), states (focused, cannot pay, sold).
- [x] 11. **Choice screen base** (`ChoiceScreen`): lays out N cards; owns up, down, accept, back, the listen delay and focus on open; emits `chosen`. Replaces the per-screen input chain in `main.gd`. Decide the input model here: real Controls with Godot focus (my pick, cheaper controller support later) or the hand-kept cursor. Exposes a public surface for tests (`cursor`, `card_rect(i)`, `press(i)`, `is_listening()`); playtests stop reaching into private members.
- [x] 12. **Hover card** (`HoverCard.watch`; each screen moves to it in its own task): one style and one placement rule for every hover card, shown on focus as well as on hover. Today bracer, stats and rune stone use `HoverCard` and the hoard builds its own text. Not a glossary of terms.

### Reference screens

- [x] 13. **Level up** (`level_view.gd`) on 8, 10 and 11, taken to finished quality: follows every rule in task 2, nothing drawn outside the shared pieces except its two small buttons.
- [x] 14. **Well** (`well_view.gd`, 64 lines) on 8 and 9: the reference for station screens. It has the frame, a currency, rows that are priced, owned or out of reach, and a Done button.
- [ ] 15. **Playtest** both: the owner plays a hunt, plus a blur test and a keys-only run. Fix what it finds before rollout.
  - Blur test, done 2026-12-26 on both screenshots shrunk to 150 px and enlarged: on each the marked row is the first thing seen, then the heading, then the other rows as equal blocks; the purse reads as a separate mark top right. Nothing to fix.
  - Keys-only run, done: `playtest.gd -- screen` walks, buys, refuses and leaves the well, and walks, pauses over, rerolls, skips and takes a level up with actions alone.
  - **Still owed: the owner's own hunt.** Rollout went on without it; what it finds is fixed in the pieces, which every later screen shares.

### Rollout: title flow and pause

Settings and Controls are carved when opened from the title and plain when opened from pause. One look for both.

- [x] 16. Pause menu and its "Give up the hunt?" confirm (`pause_menu.gd`); title's "Start over?" confirm
- [x] 17. Settings, Controls and sparring picker: same look from title and from pause

### Rollout: card screens

- [x] 18. Blessing (`blessing_view.gd`). Moves family: from `StationView` with buttons to the choice base.
- [x] 19. Omen (`omen_view.gd`) and rest site (`site_view.gd`)
- [x] 20. Merchant (`merchant_view.gd`): choice base plus prices and the "cannot pay" and "sold" states
- [x] 21. Hoard chest (`hoard_view.gd`, 835 lines), two PRs:
  - [x] colours, type and card frame
  - [x] walked and left as the choice screens are, spin kept. **Not moved onto `ChoiceScreen`:** the reels, the chest and the compare panel are its own drawing, and rebuilding 860 lines unseen was judged a worse risk than a screen that follows the rules by its own code. It wraps and makes the shared sounds; Esc takes "Leave them all" once the pictures have landed, as the rules say. Moving it for real is open, for after the owner's hunt.

### Rollout: station screens

- [x] 22. Rune stone (`rune_stone_view.gd`). First screen with a hover card: check task 12 here.
- [x] 23. Forge (`forge_view.gd`)
- [x] 24. Map table (`map_table_view.gd`, 691 lines), two PRs:
  - [x] door cards and oath buttons, and the table itself onto the shared frame
  - [x] the hunt map sheet and `biome_picture.gd`: sizes from the type scale, the lit edge on the stage under the mark, shared sounds. The hide, the roads and the biome pictures keep their own colours: they are pictures of things, not chrome.
- [x] 25. Stats sheet (`stats_view.gd`) and tab bar (`menu_tabs.gd`) as carved tabs. The "Gear" tab is renamed: the screen behind it shows the bracer, runes, orbs and artifacts, no gear. The bare Q and E key boxes at the ends of the bar get a word or an arrow.
- [x] 26. Bracer screen (`bracer_screen.gd`, 639 lines), three PRs.
  - [x] layout on the frame: the keys bottom right, Continue carved, sizes from the type scale. Centred in a wide window since task 31.
  - [x] tiles, links, forge effects, power number: the lit edge on the tile under the mouse, the power number from the type scale. The iron of the links and the forge's sparks keep their own colours: pictures of things. Artifact names keep 12 and 13 px where fourteen of them share the column; task 31 looks at that.
  - [x] keys-only: arrows walk the sockets, the bracer and the orbs, the card shows for the mark, Enter takes a rune or an orb up and sets it down or spends it, Esc sets it back, Shift + Delete destroys a support. A plain click takes an orb up too; a rune is taken up by Enter only, for the mouse drags it. Links are no stop: their card is for the mouse.

### Rollout: end of run and HUD

- [x] 27. Fall and win summary (`fall_view.gd`), and the death and ending prompts. It is a helper drawn on the HUD's canvas with its input in `main.gd`; it becomes a screen of its own on the frame. **Done as `FallScreen`, a screen of its own but not a `ScreenFrame`:** the fight goes on around the body, and the frame stops the game. A fall has carved buttons for its two ways on, deaf for 0.8 s; a won hunt keeps "any key". The summary's own sizes and colours are left for tasks 31 and 32.
- [x] 28. HUD, three PRs:
  - [x] `Palette` values only: `hud.gd`, life bar, trail bar, skill bar, streak, title card, clear tally, sparring line, messages. Words, their outline and the dark behind them are the palette's. **Left:** the colours that are a gauge's own meaning (health from red to green, a dodge's blue, the boss's red, a rune's own colour, flashes of white): task 32's test must let named gauge colours be, or they move to `Palette` there.
  - [x] layout pass: every size from the type scale, one margin (`Hud.EDGE`) from the sides. Nothing moved to another corner: where each thing stands was not what was wrong.
  - [x] minimap, pointer, danger and travel overlays: the map's ground, walls, chests, boss and his own dot, and the pointer's gold and rim, are the palette's. The danger edge and the travel fade are shaders with no words or palette colours in them: left as they are. The map's other marks (enemies, ways out, the portal) keep their own colours, as a legend does.

### Finishing

Audits with a checklist, not new building: the shared pieces already carry motion, sound and focus.

- [x] 29. Motion and sound audit: every screen opens, closes, moves and accepts through the shared pieces; no screen plays a UI sound itself
  - Found and moved to `UiSound`: the menu list, the title gate, the old station buttons, the map key. A test now fails if a script plays a `ui_` sound itself. Left on purpose: the hoard's reel tick (the move sound at its own pitch), the `socket` sounds of runes, orbs and counted rows, the `open` sound of the two tabs.
  - Motion: frames, choice screens and carved buttons carry their own. Not on shared motion, by their nature: the hoard's reels, the fall's landing title, the bracer screen (no opening motion). No change made.
- [x] 30. Keys-only audit: every screen can be finished without the mouse; focus is always visible; lists follow the task 2 rule
  - Fixed: W A S D moved the mark only on choice screens and the hoard; the walking keys are now lent to the menu actions everywhere, and follow a rebind. The oaths over the hunt's map could not be reached by keys; they are left of the first stage. The sparring menu and the stats sheet did not go round. In a menu list left and right could find a stop of the screen behind it.
  - **Open, for the owner:** on the hunt's map the stages he cannot take yet are read by the mouse only, and up and down can move the marked stage out of sight. The bracer screen opens with no mark until the first arrow (so the mouse sees none). Esc does nothing while making ready (Continue is the way on), so the pause menu is out of reach there. The tabs' Q and E caps are written as shipped, not as rebound. Links on the bracer have their card for the mouse only. The hint line says only what Esc does on most screens.
- [x] 31. Readability audit: smallest text 18 px at 1080p, contrast 4.5:1, a wide and a narrow window; fixed by changing `Palette` and `TypeScale`
  - Size: the smallest words are 12 in the 720-high frame, which is 18 px at 1080p: at the floor, not under it (the hoard's bracer lines, artifact lines on the bracer screen). A test fails on a named font size under 12.
  - Contrast: the palette's word colours are tested at 4.5:1 on a panel and on the dimmed game since task 3. Not measured: words drawn straight over the fight (HUD), which lean on their outline.
  - Wide window (1720 x 720): frames and choice screens were centred already; the bracer screen and the stats sheet hung on the left edge and are centred now (`ScreenFrame.centre`). Narrow and tall: the scripted hunts run in a taller frame and pass.
- [x] 32. Cleanup: delete `StationView` and unused constants. A test fails if a file under `scripts/ui`, `scripts/home` or `scripts/menu` holds a `Color(` or a literal font size outside `Palette` and `TypeScale`.
  - Done: `StationView` is deleted (the stats sheet, its last user, stands on its own), with the bracer screen's unused button maker.
  - **Not as written:** the test does not forbid every `Color(`. 295 are still written out in the three folders (ui 164, home 110, menu 21): gauges, effects, map legends, pictures. The test holds each folder to its number, which may only go down. A named font size under 12 fails (task 31); literal sizes at or over it are not yet forbidden.

## After the MVP

- Controller: joypad bindings, button glyphs, rebind screen support.
- A Godot Theme fed from `Palette`, if real `Button` and `Label` nodes grow in number.
