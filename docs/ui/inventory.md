# UI inventory

Every menu as it looks today. The pictures were made on 2027-01-01 by a script, so they can be made again after any UI change:

```bash
godot --audio-driver Dummy --fixed-fps 60 --script tools/ui_shots.gd
```

It opens a window for about a minute and writes to `docs/ui/shots/`. It touches no save file. To take only some of them, name a folder and a part (`title`, `pause`, `run`, `ends` or `lesson`): `-- res://docs/ui/shots pause`. Once in five runs it stopped drawing part way and had to be stopped and run again; the cause is not found.

Look at the pictures before they are committed: a step of the script can go stale without failing.

The rules these screens keep are in the [UX rules](ux-rules.md), and what they are made of in the [style](style.md).

## Screens

Paths are under `scripts/`.

### The start menu

| Screen | Picture | Code |
|---|---|---|
| Title | ![](shots/01_title.jpg) | `menu/title.gd`, `menu/title_gate.gd`, `world/gate_picture.gd` |
| Settings | ![](shots/02_title_settings.jpg) | `menu/settings_menu.gd` |
| Controls | ![](shots/03_title_controls.jpg) | `menu/controls_menu.gd` |
| "Delete all your progress?" | ![](shots/06_title_delete.jpg) | `menu/title.gd` |
| Title, after some hunts | ![](shots/07_title_after_hunts.jpg) | `menu/title.gd`, `menu/title_gate.gd`, `world/gate_picture.gd` |
| Collection | ![](shots/12_collection.jpg) | `home/collection_view.gd`, `home/open_book.gd`, `home/bookmark.gd`, `loot/cards.gd` |
| Collection, a card lifted | ![](shots/13_collection_card.jpg) | `home/lifted_card.gd`, `ui/dealt_card.gd` |
| Collection after a first hunt: what becomes a card | ![](shots/56_lesson_found.jpg) | `home/card_lesson.gd` |
| The card he is led to | ![](shots/57_lesson_buy.jpg) | `home/card_lesson.gd` |
| That card lifted | ![](shots/58_lesson_lifted.jpg) | `home/card_lesson.gd` |
| That card bought | ![](shots/59_lesson_bought.jpg) | `home/card_lesson.gd` |

The collection is a book with seven ribbons: upgrades, main skills, support skills, artifacts, secondary weapons, enemies and level-up cards. All that is bought between hunts is bought there.

### Pause

| Screen | Picture | Code |
|---|---|---|
| Pause on a run | ![](shots/40_pause_hunt.jpg) | `menu/pause_menu.gd` |
| Settings from pause | ![](shots/16_pause_settings.jpg) | `menu/settings_menu.gd` |
| Controls from pause | ![](shots/17_pause_controls.jpg) | `menu/controls_menu.gd` |

The dev menu (`menu/dev_menu.gd`) opens from pause too. It is a tool, and has no picture here.

### On a run: what stops the fight

| Screen | Picture | Code |
|---|---|---|
| A stage begins | ![](shots/29_intro.jpg) | `ui/run_intro.gd` |
| An enemy met for the first time | ![](shots/35_meet.jpg) | `ui/meet_view.gd`, `ui/show_stage.gd` |
| Level up | ![](shots/32_level_up.jpg) | `ui/level_view.gd`, `ui/dealt_card.gd` |
| Hoard, face down | ![](shots/33_hoard_spinning.jpg) | `ui/hoard_view.gd` |
| Hoard, turned over | ![](shots/34_hoard_landed.jpg) | `ui/hoard_view.gd` |
| Pause over a choice | ![](shots/42_pause_over_choice.jpg) | `menu/pause_menu.gd` |

### On a run: HUD and endings

| Screen | Picture | Code |
|---|---|---|
| HUD | ![](shots/30_hud.jpg) | `ui/hud.gd` and its helpers |
| Large map | ![](shots/31_minimap_large.jpg) | `ui/minimap.gd` |
| Stage cleared tally | ![](shots/50_map_clear.jpg) | `ui/clear_view.gd` |
| Fall | ![](shots/51_fall.jpg) | `ui/fall_screen.gd`, `ui/run_page.gd` |
| What the hunt raised | ![](shots/53_raised.jpg) | `ui/raised_view.gd` |
| Win | ![](shots/52_win.jpg) | `ui/fall_screen.gd`, `ui/run_page.gd` |
| The end of a first hunt, fallen | ![](shots/54_first_fall.jpg) | `ui/fall_screen.gd` |
| The end of a first hunt, won | ![](shots/55_first_win.jpg) | `ui/fall_screen.gd` |

# How it was before the overhaul

History, from 2026-12-26, kept for the reasons behind the [overhaul plan](overhaul-plan.md). "Today" below is that day, and most of these screens are gone. The small pictures are cut from the big ones of that time by hand.

## Pieces

The same job, done differently from screen to screen. Each row is one job; each cell is one way it is done today.

### Screen heading

| Carved, white, left | Plain, white, left | Plain, gold, left | Plain, coloured, centred |
|---|---|---|---|
| ![](pieces/heading_carved.jpg) | ![](pieces/heading_pause.jpg) | ![](pieces/heading_station.jpg) | ![](pieces/heading_choice.jpg) |
| Title sub-pages | Pause and its sub-pages | Stations, stats, blessing | Level up, hoard, rest site, merchant, omen. A different colour on each. |

### Button in a list

| Carved | Plain, large | Plain, small | Boxed |
|---|---|---|---|
| ![](pieces/row_carved.jpg) | ![](pieces/row_plain.jpg) | ![](pieces/row_small.jpg) | ![](pieces/row_boxed.jpg) |
| Title sub-pages | Pause, forge, well | Controls rows, rune stone | Reroll and Skip, "Leave them all", oath buttons |

All four mark the chosen row differently: gold underline on the title's main row, gold bar with a warm band in lists, a white frame on boxed buttons.

### Card to choose

| Level up | Hoard | Blessing | Merchant | Map table |
|---|---|---|---|---|
| ![](pieces/card_level.jpg) | ![](pieces/card_hoard.jpg) | ![](pieces/card_blessing.jpg) | ![](pieces/card_merchant.jpg) | ![](pieces/card_map.jpg) |
| Picture box, name, one line, note at right. Cream frame, blue inner frame when rare. | Same shape, frame in the prize's colour, kind at right. | Twice as wide, no picture box, text in two columns. | Level-up shape, price at right. | Tall, three side by side, picture at the foot. |

Rest site and omen use the level-up card with other colours.

### Currency readout

| HUD | Merchant | Forge | Rune stone | Well |
|---|---|---|---|---|
| ![](pieces/coin_hud.jpg) | ![](pieces/coin_merchant.jpg) | ![](pieces/coin_forge.jpg) | ![](pieces/coin_runes.jpg) | ![](pieces/coin_well.jpg) |
| Top left, small | Centred under the sub-line | A row of three under the sub-line | Large, left | Beside the heading |

### Hint line: what the keys do

| Title | Stations | Tabs |
|---|---|---|
| ![](pieces/hint_title.jpg) | ![](pieces/hint_station.jpg) | ![](pieces/hint_tabs.jpg) |
| Bottom right: arrows, Enter, Esc | Bottom left: "Esc: back" | Keys drawn on the tabs; "Esc: close" at the foot |

The choice screens on a hunt have no hint line at all.

### Backdrop behind a screen

- **Title:** its own picture, left side darkened for sub-pages.
- **Stations, stats, blessing:** the game dimmed almost to black, with the HUD still showing through.
- **Choice screens:** the game dimmed less, HUD showing through at full place.
- **Hoard:** dimmed, HUD hidden, light rays from the chest.
- **Pause:** the game dimmed lightly.

### Side panel

| Hoard: "Your bracer / You" | Stage cleared |
|---|---|
| ![](pieces/panel_hoard.jpg) | ![](pieces/panel_clear.jpg) |
| Boxed, gold section heads | No frame, dark band |

### Text on its own

- **Sub-line under a heading:** grey-blue on stations and choice screens; white on pause; absent on title sub-pages.
- **Numbers table:** stats sheet (section heads with a rule), win and fall summary (centred pairs on a dark strip), stage cleared (right panel). Three layouts.
- **Hover card:** bracer, stats, rune stone use `HoverCard`; the hoard writes its own text beside the cards.
- **Messages and tips:** a strip with a gold bar, lower middle of the HUD.

## What it shows

1. **Three looks, not one.** Carved title pages; plain station pages; boxed choice cards. Nothing but the gold-bar list row is shared between any two of them.
2. **The same screen has two looks.** Settings and Controls are carved from the title and plain from pause.
3. **Headings disagree on everything:** carved or plain, left or centred, white, gold or a colour per screen.
4. **Five card designs** for one job, picking one of a few.
5. **Five places for the purse.**
6. **No hint line on the screens that interrupt a fight**, where he most needs to know what the keys do.
7. **The HUD shows through** most full screens, at different strengths.
8. **The title's main row and its sub-pages mark the chosen row differently** (underline, or bar and band).

## Check of the task list

Against [overhaul-plan.md](overhaul-plan.md):

- Every screen above has a rollout task.
- **The tab bar shows Q and E as bare key boxes** at its ends, with no word or arrow. They step one tab left and right. Task 25 should make that readable.
- **World-space text** (damage numbers, enemy health bars, enemy name tags, drop labels): out of scope for the overhaul. They are part of the fight, not of a menu, and are read in a different way. One exception: they should take their colours from `Palette` in task 28, so gold is the same gold everywhere.
