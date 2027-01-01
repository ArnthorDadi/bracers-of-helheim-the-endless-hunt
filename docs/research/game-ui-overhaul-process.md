# How professionals break up a game UI overhaul

Researched 2026-12-25. The repo had no notes folder, so this file starts `docs/research/`.

The research stands. "Applied to this project" at the end describes the game as it was that day and is history: the work was done by the [overhaul plan](../ui/overhaul-plan.md), and many of the screens and files it names are gone.

How to read the citations: every link below was opened during this research unless it sits in the "Could not verify" section. Pages were read through a fetch tool that returns a summary with quotes, so short quotes are as that tool relayed them; check the page before quoting one publicly. The last section, "Applied to this project", is my inference and is not sourced fact.

## Summary

- Practitioners agree on the broad shape: take stock of what exists, decide the rules, settle layout and flow in grey boxes, settle the look on a small sample, build the shared pieces, prove them on one important screen, then roll out screen by screen, then polish motion, input and accessibility, testing with players throughout.
- They disagree on where art direction goes. Juicy Beast puts it after interactive grey-box mockups. Roblox's official curriculum and Greg Lobanov (Beastieball) put it first. Brad Frost says the component-to-page order is not linear at all. For this project the question is mostly moot, because the title screen already is the art direction.
- The strongest reasons given for the order are cost reasons: layout changes are cheap in a wireframe and expensive in code; a shared button changed in one place beats weeks of hand edits; the hardest screen, done first, makes the rest easier.
- Godot 4 has what this project lacks: one project-wide Theme, with named colours, font sizes, constants and StyleBoxes that code-drawn `_draw()` UI can read with `get_theme_color()` and friends. Custom type names are allowed, so a code-drawn "card" can have its own theme entry.
- I found no first-hand account from the UI people at Supergiant, Mega Crit or Motion Twin of how they built their reward screens. What exists for the genre is thinner than for the general process, and is marked as such below.

## Phases in order

### 1. Inventory of what exists

What: screenshot every screen and every distinct piece (headings, buttons, cards, panels, tooltips), then sort the screenshots so variants of the same piece sit side by side.

Why first: Brad Frost, who named the "interface inventory", gives the reasons: it shows inconsistency plainly once near-duplicates are next to each other, it sets the scope so nothing turns up as "a nasty surprise" later, and it is the groundwork for a style guide or pattern library. https://bradfrost.com/blog/post/interface-inventory/

Tools: screenshots plus any slide or board tool. Frost suggests Keynote or PowerPoint with one page per category (same link). This is a web-design source; I found no game studio write-up that describes the audit step in the same detail. The Larian iOS postmortem, the closest game redesign account I could open, does not mention an audit. https://www.gamedeveloper.com/game-platforms/postmortem-larian-studios-and-elverils-on-divinity-original-sin-2-definitive-edition-for-ios

### 2. Goals and UX rules

What: a short written set of rules the UI must follow, separate from how it looks. Om Tandon's "UX style guide" lists: product fit, audience, heuristics and core principles, information architecture, "red routes", and UX writing. He contrasts it with a UI style guide, which covers colour, font, icons and buttons. https://www.gamedeveloper.com/disciplines/game-ux-style-guide-why-do-you-need-one-

Why before visuals: the rules settle arguments later. Tandon says the guide helps resolve conflicts when a request clashes with agreed principles (same link). Subset Games worked from one such rule on Into the Breach: "we would sacrifice cool ideas for the sake of clarity every time" (Justin Ma). https://www.gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-

How screens get ranked: Tandon's "red routes" are maps of the actions players take most often; frequent paths get the most care and rare ones get clearer explanation (same Tandon link). Juicy Beast ranks differently: start with the most important or most complex screen, because solving it makes the rest easier. https://interfaceingame.com/articles/burrito-bison-launcha-libre-ui-design-process/ The two rules usually pick the same screens, but not always. I found no source that ranks by "how much the owner dislikes it".

Tools: a text document. Industry standard is a wiki page (Confluence, Notion); for a solo dev a Markdown file in the repo does the same job.

### 3. Flows and layout in grey boxes

What: for each screen, block in where things go using plain shapes, no colour or final type, and map how the player moves between screens.

Why before visuals:
- Roblox's official UI curriculum: wireframing lets you rearrange and find pain points before spending "time and resources on a problematic design". https://create.roblox.com/docs/tutorials/curriculums/user-interface-design/wireframe-your-layouts
- Theresa Chien (Kongregate): grey boxes hold only structure, so nobody is distracted by type, colour or copy. https://www.gamedeveloper.com/design/a-simple-10-minute-ui-litmus-test
- Yanko Oliveira: iterate on outside mockups "as much as possible before jumping into Unity", to save development time. https://www.gamedeveloper.com/programming/a-ui-system-architecture-and-workflow-for-unity

Then make it interactive. Juicy Beast's third step is an interactive mockup in the engine, because a static picture does not show whether the UI is usable, and "anyone on the team is free to tinker with it" (Juicy Beast link above). Larian built Axure RP prototypes they could play on an iPad before any programming, and wrote the programming brief from them (Larian link above).

Tools named by practitioners: Photoshop or Adobe XD for layout (Juicy Beast); Balsamiq, Axure, InVision (Oliveira); Axure RP (Larian); PowerPoint (a Molemen Must Die case study that I saw only as a search result and did not open). Figma is the tool I expected to see named most and it is the one with official docs for the later steps, but none of the practitioner pages I could open names it; treat "Figma is the industry standard" as my unverified assumption. For a solo dev whose UI is code-drawn, grey boxes drawn straight in the engine are the cheapest interactive mockup.

### 4. Art direction on a small sample

What: decide the visual language (shapes, palette, type, icon style) on something smaller than a full screen.

Sources disagree on timing:
- After layout works: Juicy Beast do art direction as step four, once the interactive mockup is usable, and say "all elements should look consistently the same" across screens (link above).
- Before layout: Roblox's curriculum order is "Choose an art style", then "Wireframe your layouts", then "Implement designs". https://create.roblox.com/docs/tutorials/curriculums/user-interface-design
- First, and it drives the rest: Greg Lobanov says the game's art direction "naturally guides the appearance of the UI". He then fixes a few motifs (one shape, one global tilt angle, indexed palettes) and applies them everywhere, even where that makes some information harder to show. https://www.gamedeveloper.com/art/deep-dive-developing-a-clear-and-consistent-visual-language-in-the-ui-of-beastieball

Style tiles are the usual small sample in web work: fonts, colours and interface elements without layout, for when "a moodboard is too vague and a comp is too literal". https://styletil.es/ I found no game source that uses the term; game teams call the same thing a style guide. Riot's League client rebuild is described as writing style guides that suit the team's needs and designing for future features. https://gdcvault.com/play/1024452/-League-of-Legends-Client

Tools: Pinterest and Milanote for reference boards (Juicy Beast). Reference libraries for game UI: Interface In Game, which sorts screenshots by element (menu, in game, inventory, settings and so on) and has a Hades page with 17 screen categories. https://interfaceingame.com/ and https://interfaceingame.com/games/hades/ The Game UI Database is the other well-known one; its site refused the fetch (see "Could not verify"). Mega Crit did this kind of study: "We studied a lot of different games when making Slay the Spire, especially for UI/UX", about twenty by Casey Yano's count. https://seattleindies.org/?p=7206

Pixel-art specifics: Aseprite can mark 9-slice regions on a sprite and exports the centre rectangle in its JSON. https://www.aseprite.org/docs/slices/ Godot's docs say most pixel-art games use a viewport between 256×224 and 640×480 with `viewport` stretch and integer scaling; they give no pixel-art advice for UI or fonts. https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html

### 5. Shared pieces and named values (UI kit, tokens)

What: build the small reusable parts (button, card, panel, heading, tooltip) and give every colour, size and spacing a name that all screens read.

Why before screens:
- Oliveira: split the UI into as many prefabs as possible and drive button styling from one config, so a change is made once. His counter-example is a manual button recolour that took interns weeks. (Oliveira link above.)
- Lobanov: each element picks a colour by index from a small palette, which "ensures that every visual element is harmonious" and makes adjustments easy. (Lobanov link above.)
- Frost: small single-purpose parts are easier to test, reuse and keep consistent. https://atomicdesign.bradfrost.com/chapter-2/
- Turtle Rock's talk on Marvel's Midnight Suns says shared functionality is what let the team build the number of screens the game needed (abstract only; the talk is behind the Vault login). https://gdcvault.com/play/1028880/UI-Engineering-Patterns-from-Marvel
- Tandon suggests limiting a project to roughly five or six flexible widgets (Tandon link above).

Where sources qualify this: Frost says "atomic design is not a linear process"; parts and pages are worked on together, moving between the detail and the whole (same Frost link). So "components before screens" in practice means "components alongside the first screen", which is the next phase.

Tools: in mockup tools, Figma components (an instance receives updates made to the main component) and variables (Figma's own docs say to use them "to implement design tokens"; available on all plans, library publishing on paid plans). https://help.figma.com/hc/en-us/articles/360038662654-Guide-to-components-in-Figma and https://help.figma.com/hc/en-us/articles/15339657135383-Guide-to-variables-in-Figma In engine: Unity prefabs and ScriptableObjects (Oliveira); in Godot, the Theme resource (see the Godot section).

### 6. One hero screen

What: take one important screen to finished quality using the shared pieces, and use it as the reference for the others.

Why: Juicy Beast start with the most important or complex screen because it makes the rest easier, and later screens go faster by reusing elements (link above). Boris Kiselev's article on redesigning a released game's UI describes starting with several key benchmark screens as references for all others; I saw this only as a search-result summary because Medium refused the fetch, so it is unverified. https://medium.com/hypemasters/game-ui-redesign-is-it-worth-it-69e6cbb0a6f7

Tools: the engine. A mockup of the hero screen is optional when the UI is drawn in code.

### 7. Rollout screen by screen

What: repeat for every screen, in priority order, reusing the pieces; add a piece only when a screen needs one the kit lacks.

Why this way: Juicy Beast call this step "Iterations": repeat the earlier steps until every page is designed, with reuse speeding each one (link above). Oliveira's order per screen is mockup approved, artist builds the screen, developer wires it, artist returns for tweaks; placeholder "programmer art" can stand in and be swapped later (link above).

### 8. Motion, sound, polish

What: transitions, hover and press feedback, sounds, alignment, states.

Why last: Juicy Beast's final loop is "implementation and polish", fixing alignment, states, animation and feedback once screens exist (link above). Lobanov drives most small UI motion with one shared "lazy tween" (`position += (target - position) * speed`), which is itself a shared piece and so can be built earlier (link above). Subset Games found animation doing explanatory work, not just polish: a short animation in a tooltip was "a thousand times more effective" than text (Into the Breach link above). So motion that explains belongs with the screen; motion that decorates comes last.

Tools: Adobe Animate with a custom exporter (Juicy Beast); code tweens (Lobanov). In Godot, Tween or hand-rolled lerps, which `scripts/menu/menu_list.gd` already uses.

### 9. Input, focus and accessibility

What: every menu works with keyboard and controller alone; focus is always visible and moves predictably; text is large enough and has enough contrast.

What the guidelines say:
- Xbox Accessibility Guideline 112: UI fully navigable by keyboard and controller digital input alone; navigation order logical and consistent across the game; repeated components in the same place; interaction prompts consistent; linear menus wrap from last to first; always a way back. https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112 (archived copy; Microsoft points to docs.xbox.com for the current one).
- Guideline 101: default text at least 18 px at 1080p on PC and 26 px at 1080p on console; stylised fonts should have a plain alternative. https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101
- Game Accessibility Guidelines: text contrast at least 4.5:1. https://gameaccessibilityguidelines.com/provide-high-contrast-between-text-and-background/

Where it sits in the order: the sources above are guidelines, not process accounts, and do not say when to do this. I list it late because that is where a checklist pass fits, but consistent prompts and focus rules are UX rules (phase 2) and are cheaper to build into the shared pieces (phase 5) than to retrofit. That placement is my judgement.

### 10. Playtests, throughout

What: watch people use the UI, starting with paper or grey-box versions.

Why throughout and not at the end:
- Sebastian Long (Player Research): early studies use "prototypes and on-paper designs"; use different players for every playtest so assumed knowledge does not mislead; teams often delay feedback until fixes are expensive. https://www.gamedeveloper.com/business/what-is-games-user-experience-ux-and-how-does-it-help-
- Subset Games saw their damage indicators only made sense to themselves once outside testers played (Into the Breach link above). Larian say their playtesting "started later than it should have" (Larian link above).
- Blizzard's Derek Sakamoto on Hearthstone: UI is often neglected until the final stages, and considering it early pays off; the team designed, scrapped and redesigned the interface. https://www.gamedeveloper.com/design/video-designing-an-immersive-user-interface-for-i-hearthstone-i-
- Jakob Nielsen: five users find about 85% of usability problems; three rounds of five beat one round of fifteen. This is general usability research, not game-specific. https://www.nngroup.com/articles/why-you-only-need-to-test-with-5-users/

Cheap methods a solo dev can run:
- Chien's ten-minute test: list a screen's three most important elements, blur one screenshot and grey-scale another, and check that the same three still stand out. (Chien link above.)
- Casey Yano's method as summarised in a podcast's show notes: one person plays for 90 minutes and the notes become the update tickets. https://justingarydesign.substack.com/p/casey-yano-designing-with-detail
- Mega Crit kept a playtest Slack channel and shipped a build every day; their metrics server recorded card pick rates and win rates. https://seattleindies.org/?p=7206

## Tools by phase

"Named by" means a practitioner source above names it. "Standard" claims without a source are my assumption.

| Phase | Tool | Status | Fits a solo dev |
| --- | --- | --- | --- |
| Inventory | Screenshots in a slide deck or board | Named by Frost | Yes |
| UX rules | A written page | Named by Tandon | Yes, Markdown in repo |
| Reference | Interface In Game; Game UI Database | Both widely used; second not opened | Yes, free to browse |
| Mood boards | Pinterest, Milanote | Named by Juicy Beast | Yes |
| Wireframes | Photoshop, Adobe XD, Balsamiq, Axure, InVision, PowerPoint | Named by Juicy Beast, Oliveira, Larian | Paper or in-engine boxes are cheaper |
| Mockups, kit | Figma components and variables | Official Figma docs; "standard" is my assumption | Optional for code-drawn UI |
| Pixel art | Aseprite, with 9-slice data | Official Aseprite docs; common in indie pixel art (assumption) | Yes |
| In-engine prototype | Unity (Juicy Beast); the game's own engine | Named | Yes, Godot |
| Tokens | Unity ScriptableObjects (Oliveira); indexed palettes (Lobanov); Godot Theme | Named / official docs | Yes |
| Playtests | Fresh players, think-aloud, blur test, pick-rate metrics | Named by Long, Chien, Mega Crit | Yes, 3 to 5 people per round |
| Accessibility | Xbox guidelines, Game Accessibility Guidelines, a contrast checker | Official guidelines | Yes |

## Godot 4 specifics

All from the official docs, `stable` branch. The project file says Godot 4.8; I did not confirm that `stable` is 4.8 on the day of reading, so check anything version-sensitive against the 4.8 pages.

Theme resource
- "The skinning system is driven by the Theme resource." A theme holds items of these kinds: Color, Constant (an integer), Font, Font size, Icon, StyleBox, and (on the stable page) Sound. Each item belongs to one theme type and is identified by name, data type and theme type. https://docs.godotengine.org/en/stable/tutorials/ui/gui_skinning.html
- Lookup order for an item: the control's local overrides; then each theme set on the control and its ancestors, walking up the tree, checking the control's type variation, class name and parent class names; then the project theme; then the engine default theme (same link).
- The project-wide theme is the project setting GUI > Theme > Custom (`gui/theme/custom`); GUI > Theme > Custom Font sets the fallback font (same link). `ThemeDB.get_project_theme()` returns it, and `ThemeDB.fallback_font` is "the fallback font of every Control node and Theme resource". https://docs.godotengine.org/en/stable/classes/class_themedb.html
- A local override (`add_theme_color_override` and the like) wins over every theme and affects only that control, not its children (skinning link). This is what the project does per file today, which is why nothing is shared.
- A theme can be built in code: `set_color`, `set_constant`, `set_font`, `set_font_size`, `set_stylebox`, `set_type_variation`, `merge_with`. https://docs.godotengine.org/en/stable/classes/class_theme.html

Theme type variations
- A variation extends a base type, replaces some items and keeps the rest; a control opts in through `theme_type_variation`. Variations can extend other variations. The Inspector dropdown lists only variations in the project theme, and the docs recommend keeping all variations there. https://docs.godotengine.org/en/stable/tutorials/ui/gui_theme_type_variations.html
- Example use here: `Button` variations for "text row" (title style) and "card".

Custom type names
- The theme editor lets you add a type "by choosing a control type or entering a custom name". https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_theme_editor.html So a type such as `Card` or `Palette` that matches no class is allowed.

Reading the theme from `_draw()` code
- `get_theme_color(name, theme_type = "")`, `get_theme_constant`, `get_theme_font`, `get_theme_font_size`, `get_theme_stylebox`, `get_theme_icon` exist on every Control. With `theme_type` given, they look up that type through the same order as above; the docs' own example is `get_theme_color("font_color", "Button")`. https://docs.godotengine.org/en/stable/classes/class_control.html
- So a code-drawn control can call `get_theme_color(&"gold", &"Palette")` in `_draw()` in place of a file constant.
- `NOTIFICATION_THEME_CHANGED` (and the `theme_changed` signal) fires when the theme, the variation or an override changes, and on entering the tree; the docs warn it arrives with enter-tree, before children are ready (same link). A code-drawn control should `queue_redraw()` on it.
- `StyleBox.draw(canvas_item, rect)` draws a stylebox onto any canvas item, so a panel defined once in the theme can be painted from `_draw()`. StyleBox kinds: Empty, Flat, Line, Texture. https://docs.godotengine.org/en/stable/classes/class_stylebox.html
- `_draw()` output is cached until `queue_redraw()`; the docs' text example uses `ThemeDB.fallback_font`, as this project does. https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html
- For custom controls the docs say to check `size` in `_draw()`, call `has_focus()` there to draw a focus indicator ("it is always desired to show some sort of indicator"), and set a minimum size so containers do not squash the control. https://docs.godotengine.org/en/stable/tutorials/ui/custom_gui_controls.html

Containers versus manual layout
- Anchors are enough for simple cases; for complex interfaces "they can become difficult to use", and containers take over child placement (manual changes are ignored). Containers nest. A custom container is a script that handles `NOTIFICATION_SORT_CHILDREN` and calls `fit_child_in_rect()`. https://docs.godotengine.org/en/stable/tutorials/ui/gui_containers.html

Focus and controller navigation
- Keyboard and controller navigation needs one control to hold focus first; without it "pressing buttons or keys won't do anything". Call `grab_focus()` when a screen opens, deferred inside `_ready()`. https://docs.godotengine.org/en/stable/tutorials/ui/gui_navigation.html
- Unset focus neighbours fall back to the engine's guess of the nearest control; the docs advise setting them explicitly in complex layouts. The built-in `ui_*` actions drive focus and "should not be used for any gameplay code" (same link).
- Focus styleboxes are drawn as an overlay, so the focus style should be an outline or translucent box (skinning link).

## Genre practice: roguelites

This section has the weakest sourcing. I looked for first-hand accounts from the UI people at Supergiant (Hades), Mega Crit (Slay the Spire) and Motion Twin / Evil Empire (Dead Cells) and found none that describe their reward, build or run-summary screens. What I could source:

"Pick one of N" screens
- Slay the Spire's card pick came from Hearthstone's Arena draft, per Anthony Giovannetti. https://www.gamedeveloper.com/design/designing-for-deck-building-in-video-games
- Mega Crit tracked how often each card is picked when offered, and used it with win rates to balance (Seattle Indies link above). A choice screen is therefore also the natural place to log what was offered and what was taken.
- Lee May (Hand of Fate) in the same article: choosing among a few makes for more interesting decisions than choosing among many.

Tooltips and keywords
- Alexis Kennedy (Cultist Simulator): "Treat the problem of detailed card information as a first-rank UI problem"; a tooltip alone is not enough (deck-building link above).
- Image & Form (SteamWorld Quest): make each card recognisable at a glance by its picture, and pace new cards so players are not overwhelmed (same link).
- Subset Games: an animation showing what a weapon does beat written description (Into the Breach link above).
- Lobanov: limit the game design so the UI can explain it, for example a cap on how many status effects a move applies; ideas with "no easy way to explain" get cut (Lobanov link above).

Build screens and run summary
- No primary source found. The practical route is reference study, as Mega Crit did: Interface In Game files Hades screens under Character, Stats, Skill tree, Game over and others (Hades link above).

Dead Cells
- Searches found only patch coverage (the 2022 accessibility update adding UI size, transparency and font options), all secondary, none opened. No process write-up found.

## Could not verify

- Medium and UX Collective returned HTTP 403: Boris Kiselev, "Game UI redesign. Is it worth it?" (https://medium.com/hypemasters/game-ui-redesign-is-it-worth-it-69e6cbb0a6f7); Akhil Dakinedi, "Video game UI: The design process explained" (https://medium.com/@a_kill_/video-game-ui-the-design-process-explained-14c23fa70d37); "Creating space for UX in game development" (https://uxdesign.cc/creating-space-for-ux-in-game-development-13a0eef6aa5b). The first is cited above from a search summary only; the other two are not used.
- Game UI Database (https://www.gameuidatabase.com/) returned 403. Its existence and purpose are common knowledge; its filters and counts are not confirmed here.
- Ars Technica's Slay the Spire "War Stories" interview, said to cover the interface and enemy intents, is blocked to the search tool. Not used.
- Riot's 2XKO UI session page (schedule.gdconf.com) returned 403. Not used.
- GDC Vault talks are cited from their public abstracts only: League client (Laura DeYoung, 2017), Midnight Suns UI patterns (Joel Gonzales, 2023), Hardspace: Shipbreaker interface redesign (Vidhi Shah, 2021, https://gdcvault.com/play/1027158/Cutting-Apart-The-Diegetic-Interface), Destiny interface (David Candland, 2016, https://gdcvault.com/play/1023107/Tenacious-Design-and-The-Interface). I did not watch them.
- "Figma is the industry-standard mockup tool" and "Aseprite is the usual pixel-art tool" are assumptions; no opened source states either.
- The claim that Into the Breach spent about half its development on UI appears in retellings; I found no source for it and do not rely on it.
- The Xbox guideline pages opened are Microsoft's archived copies; the current ones are on docs.xbox.com and were not opened.
- The Theme class page does not itself say custom type names are allowed; the theme editor page does.
- Whether the `stable` Godot docs match 4.8 on the Sound theme item and `grab_focus(hide_focus)` was not checked.

## Applied to this project (inference, not sourced)

Grounding from a skim of the code on branch `fix/side-weapon-slots`:
- No project theme: `project.godot` has no `gui/theme/custom`. Window is 1280×720, `canvas_items` stretch, `expand` aspect.
- Text is drawn with `ThemeDB.fallback_font` or `get_theme_default_font()` at literal sizes. I counted at least eleven distinct sizes (14, 15, 18, 20, 22, 24, 26, 28, 30, 38, 46).
- Colour constants are per file: three `PANEL` values, three `WOOD`, two `RED`, two `RUNE`, two `WORSE`, `GOLD` as (1.0, 0.85, 0.4) in three files and (1.0, 0.8, 0.45) in `station_view.gd`, `QUIET` in two values plus `MenuList.NOTE` and `IDLE` as further quiet blues.
- `StationView.style_card()` builds five `StyleBoxFlat`s per button with overrides. The mid-hunt choice screens each handle `ui_up`/`ui_down`/`ui_accept` themselves.
- `project.godot` has no joypad events in its input map, so controller support today rests on the engine's built-in `ui_*` defaults only.
- Biggest files: `hoard_view.gd` 835 lines, `map_table_view.gd` 691, `bracer_screen.gd` 639, `hud.gd` 458, `stats_view.gd` 393, `fall_view.gd` 363.

How the phases map: phase 4 is mostly done, since the title screen is the approved look; the job is to extract it, not to explore. Phases 1 and 2 are a day of notes. Phase 5 is the Theme. Phase 6 is the level-up screen. Mockup tools can be skipped; grey boxes in the engine are the mockup.

Proposed task list. Each item is meant to be one small PR. Items 3 to 6 change no pixels on purpose, so they are easy to review.

Foundations
1. Inventory page: one screenshot per menu and one board of every distinct piece (headings, rows, cards, panels, tooltips, footers), in `docs/ui/`. No code.
2. UX rules page, about one screen long: what confirm, back and tab keys are everywhere; where the title, the hint line and the currency sit; how many choices a screen may show; which three things each screen must make obvious. No code.
3. Style extraction from the title screen: write down its palette, type sizes, spacing and motion numbers from `menu_list.gd`, `title.gd`, `rune_title.gd` as a named list (for example ink, quiet, lit, gold, panel, border, danger, soul; five type sizes). No code.
4. Add a project Theme (`gui/theme/custom`), built from that list, with a `Palette` type for colours and a type-size scale. Nothing reads it yet.
5. Point existing constants at the theme where the value is already identical. No visual change.
6. Collapse near-duplicates one family per PR (quiet blues; golds; panels; reds; type sizes down to the scale). Each PR has a small visible change and before/after screenshots.

Shared pieces
7. Screen frame: backdrop, carved heading, sub-line, footer hint, open and close. `StationView` already has the shape; restyle it to the title look and move it to `scripts/ui/`.
8. Choice card: one control that draws a card (art, name, body, cost, focus state) from the theme, with `has_focus()` drawing.
9. Choice screen base: lays out N cards, owns up/down/accept/back, grabs focus on open, emits `chosen`. Logs offered and taken for `tools/run_report.gd`.
10. Keyword tooltip: one path through `hover_card.gd` and `build_text.gd` so every screen explains a keyword the same way.

Hero screen
11. Level up (`level_view.gd`) rebuilt on 7 to 9 and taken to finished quality. It is the most frequent mid-hunt choice (my assumption; confirm with a run report). This is the reference for the rest. Run the blur test and one outside playtest before moving on.

Rollout, most frequent first
12. Blessing (`blessing_view.gd`) onto the choice base.
13. Omen (`omen_view.gd`).
14. Rest site (`site_view.gd`).
15. Merchant (`merchant_view.gd`): choice base plus prices and "cannot afford" state.
16. Hoard chest (`hoard_view.gd`): last of this group because the reels are bespoke; first only swap colours, type and card frame, then decide whether the reels stay.
17. Station frame applied to well and forge (small files).
18. Rune stone (`rune_stone_view.gd`).
19. Map table (`map_table_view.gd`), its own PR, likely two.
20. Tab bar (`menu_tabs.gd`) restyled as title-style text tabs.
21. Bracer screen (`bracer_screen.gd`), likely two PRs: layout, then tiles and tooltips.
22. Stats sheet (`stats_view.gd`).
23. Fall and win summary (`fall_view.gd`).
24. Map clear tally: move it out of `hud.gd` into `clear_view.gd` fully, then restyle.
25. HUD, minimap, item tile, pointer: theme values only, then one HUD layout pass.

Finishing passes
26. Motion: one shared open/close and focus-step animation taken from `MenuList`, applied to every screen.
27. Sound: one place that plays move, accept, back and deny, so screens cannot differ.
28. Input: every screen usable with keys alone; focus always visible; linear lists wrap; decide whether to add joypad bindings.
29. Readability: check smallest text against 18 px at 1080p and contrast against 4.5:1; fix by changing theme values.
30. Cleanup: delete unused constants; add a test that fails if a file under `scripts/ui`, `scripts/home` or `scripts/menu` declares a `Color` constant outside the theme.

Open questions for the owner
- Is controller play a goal? It changes items 9 and 28.
- Should the hoard reels survive, or become a normal choice screen?
- Is the carved rune lettering meant for headings only, or for every button? It decides the type scale in item 3.
- Is there anyone outside the project who can do a 20-minute playtest after item 11?
