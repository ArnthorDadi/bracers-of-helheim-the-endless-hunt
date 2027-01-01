# How Hades and The Binding of Isaac build their rooms

Researched 2026-12-31, for the room templates of a hunt. They are built: how a room is drawn today is in [rooms.md](../rooms.md), and where the two differ that page holds.

How to read this: every linked claim was checked against the linked page during the research, some of them through a fetch tool that summarises, so check a page before quoting it publicly. "Primary" is a developer's own words, an official post, the game's own scripts, or a tool's code for what that tool reads. "Secondary" is a wiki, community docs, press or analysis. Each game's section ends with what could not be verified. The section "What this means for our rooms" is my inference.

## Summary

- Both games draw every room by hand and let the dice choose only which room comes, and a few things inside it. Neither generates a room's geometry.
- Isaac: a room is a small grid (13x7 tiles) in a room file, with a type, a shape, a difficulty, a weight and its doors. Each spawn tile holds a weighted list of what may stand there, and one is picked. A floor's map is grown first; rooms are picked from the stage's pool last, by shape, doors, difficulty and weight.
- Hades: a chamber is a hand-built map with authored spawn points, trap pads and points for optional finds. The encounter (who comes, in how many waves, on what budget) is drawn separately from the map, and so is the reward. A combat map comes at most once per biome, and the whole map is mirrored half the time.
- Pool sizes differ by a factor of ten. Hades ships 12 to 24 combat maps per biome. The original Isaac had about 150 rooms per chapter, and its makers draw 20 to 30 rooms an hour.
- Isaac does not flip normal rooms at random, as far as the sources show; Hades does.
- Stated design rules are few and plain: keep hazards about two tiles from doors, spread enemies apart, small rooms early and larger ones later, switch doors off for more dramatic rooms.

## What this means for our rooms

My inference, not a finding.

- Draw rooms as small grids in text files, as Isaac does: one file a room, the layout as rows of characters. A room of ours is 11x11 blocks, close to Isaac's 13x7.
- Keep three things apart, as Hades does: the layout (walls, cover, hazards, spawn points), who fights there (a few sets per template, one is drawn), and what the floor gives (chest, spring, shrine: already separate here).
- Mirror at random, as Hades does. Our rooms are square, so they can be turned as well: one drawing gives up to eight rooms.
- Let a template say which doors it takes, as Isaac does, so that some rooms have a closed side.
- No template twice on a floor (Hades: once per biome).
- Tag by biome and by how deep (Hades: early-only and late-only maps; Isaac: difficulty 1 to 20 by floor of a chapter).
- A first set nearer Hades' numbers than Isaac's: about a dozen per biome is where Hades shipped; with turning and mirroring fewer drawings go further.
- Rules for drawing them: no mud or spikes within two blocks of a door; the dead stand apart and away from doors; spawn points and hazards are in the drawing, not thrown.

## The Binding of Isaac


Read 2026-12-31. Every linked claim was checked against the linked page (some through a page summariser). Recall is only in the last section.

**[P]** primary: developer statement, official Steam post, or a tool's own code for what that tool reads. **[S]** secondary: wiki, community docs, press, analysis. IsaacDocs, REPENTOGON and Basement Renovator are community projects, not Nicalis docs.

### 1. Room files

- Vanilla files are one per stage plus a shared one: `00.special rooms`, `01.basement`, `02.cellar`, `03.caves` in Rebirth. Later versions renumber them. [P, editor data](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/resources/StagesRebirth.xml)
- `.stb` is a binary format. Rebirth and Antibirth each have their own; Afterbirth onward share one. [P, editor README](https://github.com/Basement-Renovator/basement-renovator)
- Room fields: type, variant (ID), subtype, name, difficulty, weight, shape, width, height. [P, editor code](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/src/roomconvert.py)
- Door entries: x, y, `exists`. A layout can therefore switch off a door slot. [P, editor code](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/src/roomconvert.py)
- Each spawn is a tile (x, y) holding a list of entities, each with type, variant, subtype and weight. [P, editor code](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/src/roomconvert.py)
- Mods add rooms to a floor's pool through `content/rooms`; `resources/rooms` replaces the vanilla floor. [P, editor README](https://github.com/Basement-Renovator/basement-renovator)

### 2. Picking a room for a slot

- REPENTOGON's `GetRandomRoom` takes seed, reduce-weight flag, stage, type, shape, variant range, difficulty range, required doors and subtype. That is a close match for the selection keys. [S](https://repentogon.com/RoomConfig.html)
- Original game: easy, medium and hard pools. A chapter's first floor uses easy + medium, its second medium + hard. [S, from decompiled code and Himsl](https://www.boristhebrave.com/2020/09/12/dungeon-generation-in-binding-of-isaac/)
- Observed difficulty values are 1, 5, 10, 15, 20. [S](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/resources/Notes/Room%20Format.txt) Difficulty 0 never appears naturally. [S](https://wofsauge.github.io/IsaacDocs/rep/RoomConfig_Room.html)
- Difficulty range by floor of a chapter [S](https://bindingofisaacrebirth.wiki.gg/wiki/Level_Generation):

| Mode | First floor | Second floor |
|---|---|---|
| Normal | 1–5 | 5–10 |
| Hard, Repentance | 1–10 (1 and 10 rarer) | 5–15 (5 rarer) |

- 20 is for The Void. [S](https://bindingofisaacrebirth.wiki.gg/wiki/Level_Generation)
- Weight is also a rarity dial: Repentance rooms with certain enemies commonly use 0.25–0.75. [S, modders' mapping guide](https://docs.google.com/document/d/1w5oPL5JcVngrNwpvBzRTsFPasbCSoX-KyJSYF_mjbP8/edit)
- Repeats: a placed *large* room leaves the pool with 95% probability. [S](https://www.boristhebrave.com/2020/09/12/dungeon-generation-in-binding-of-isaac/) An article summarising Himsl's video says rooms should not repeat too often and some appear once. [S](https://dtf.ru/gamedev/701358)

### 3. What varies inside a fixed layout

- **Weighted alternatives:** a spawn has entries, `SumWeights`, and `PickEntry(r)` with r from 0 to 1. One entry is chosen per tile. [S](https://wofsauge.github.io/IsaacDocs/rep/RoomConfig_Spawn.html)
- **Random pickups:** `5.0.0` means any pickup; its subtypes exclude chests, items and so on. `5.10.0` is a random heart, `5.20.0` a random coin. [P, editor data](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/resources/EntitiesRebirth.xml)
- **Rocks:** bomb rocks and fool's gold have a small chance to replace normal rocks. Normally at most one tinted rock spawns per room. [S](https://bindingofisaacrebirth.wiki.gg/wiki/Rocks)
- **Opt-out:** the editor lists "non-replaceable" rocks and poops, so authors can pin a tile. [P, editor data](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/resources/EntitiesRepentance.xml)
- **Champions:** base chance 5%; 20% in Hard before Repentance; 75% in The Void (not Rebirth/Afterbirth). [S](https://bindingofisaacrebirth.wiki.gg/wiki/Champions)
- **Flipping: no evidence of random flipping of normal rooms.** Two real things may explain the belief:
  - The editor can save a mirrored *copy* as a separate room, which its docs call common for padding room counts. [P, editor docs](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/NicheFeatures.md)
  - Repentance's Mirrored World reflects the whole Downpour II / Dross II floor. [S, search extract only](https://bindingofisaacrebirth.wiki.gg/wiki/Mirrored_World)

### 4. Grid, shapes, doors

- A 1x1 room is 15x9 with walls, so 13x7 playable. A 2x2 is 28x16, so 26x14. [P, editor code](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/src/core.py)
- There are 12 shapes: 1x1, 1x2, 2x1, 2x2, four narrow corridors and four L-shapes. [S](https://wofsauge.github.io/IsaacDocs/rep/enums/RoomShape.html)
- There are 8 door slots: left, up, right, down, each 0 or 1. [S](https://wofsauge.github.io/IsaacDocs/rep/enums/DoorSlot.html) A 1x1 has 4, a corridor 2, a 2x2 or L 8. [P, editor code](https://github.com/Basement-Renovator/basement-renovator/blob/HEAD/src/core.py)
- In the original, doors sit at wall centres and every room works from all four sides, so any room fits anywhere. [S](https://www.boristhebrave.com/2020/09/12/dungeon-generation-in-binding-of-isaac/)

### 5. Pool sizes

- McMillen, 2014: about 150 rooms per chapter in the original, "well over 500" planned for Rebirth. [S, quoting McMillen's blog](https://gamewatcher.com/news/2014-01-07-binding-of-isaac-rebirth-will-be-three-times-the-size-of-the-original)
- The original Basement has 174 normal rooms. [S](https://www.boristhebrave.com/2020/09/12/dungeon-generation-in-binding-of-isaac/)
- An Afterbirth+ update added over 800. [S, headline](https://pcgamer.com/the-binding-of-isaac-afterbirth-update-adds-a-new-character-and-over-800-rooms)
- Repentance is sold with "5,000+ new room designs". [P, marketing](https://store.steampowered.com/app/1426300/)
- Repentance v1.7.5 added 200+ more. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/4971405952698827291)

### 6. Growing the floor

Original game, all from [BorisTheBrave](https://www.boristhebrave.com/2020/09/12/dungeon-generation-in-binding-of-isaac/) [S; decompiled code plus correspondence with Himsl and Rebirth's Simon Parzer]:

1. Grid is 9x8. Room count is `random(2) + 5 + level * 2.6`.
2. Queue the start room. For each queued cell, try all four neighbours.
3. Skip a neighbour if it is filled, already has more than one filled neighbour, the count is met, or a 50% roll fails. Otherwise add and queue it.
4. A cell that adds nothing is a dead end.
5. The last dead end, usually among the farthest, becomes the boss room. Other special rooms take random dead ends.
6. The secret room goes in an empty cell touching at least three rooms.
7. Restart if the count is wrong or the boss touches the start.
8. Normal room contents are picked from pools last.

Rebirth and later:

- The generator loops over a room's exits, tries large rooms first, and checks that the whole footprint is free. [S](https://www.boristhebrave.com/2020/09/12/dungeon-generation-in-binding-of-isaac/)
- Room count is about 3.33 × depth + 5–6, capped at 20; Hard adds 2–3. Each floor also needs a minimum number of dead ends (base 5). [S](https://bindingofisaacrebirth.wiki.gg/wiki/Level_Generation)
- Special rooms fill dead ends in a fixed order, farthest first, boss first. [S](https://bindingofisaacrebirth.wiki.gg/wiki/Level_Generation) The wiki's talk page disputes parts of this. [S](https://bindingofisaacrebirth.wiki.gg/wiki/Talk:Level_Generation)

### 7. Design rules from the makers

Nikola (LeatherIceCream), Repentance room and enemy designer:

- Makes about 20–30 rooms an hour, including testing and tweaking. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3895010671339419791)
- Starts with basic rooms of varying difficulty for a new enemy, then pairs it with complementary enemies. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3895010671339419791)
- Spreads enemies apart so strong builds cannot clear a room on entry. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3895010671339419791)
- Avoids spikes and other hazards within about 2 tiles of a door, because players backtrack. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3895010671339419791)
- Uses McMillen's older rooms as a guide, so players can read new rooms by habit. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3895010671339419791)
- Accepts slightly asymmetrical enemy placement, since large rooms have no true middle tile. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3884878205213585520)

Others:

- McMillen: switching doors off allows "more dramatic and cool looking areas". [S, quoting McMillen](https://gamewatcher.com/news/2014-01-07-binding-of-isaac-rebirth-will-be-three-times-the-size-of-the-original)
- Himsl concedes the original's difficulty balance was poor and very luck-dependent; capping hard rooms per floor would have helped. [S, article on his video](https://dtf.ru/gamedev/701358)
- Difficulty tags get corrected after release: a 2017 patch retagged all Easy Sheol/Cathedral rooms as Medium. [P](https://steamstore-a.akamaihd.net/news/externalpost/steam_community_announcements/3819571572130722907)
- Modders' guide: keep gaps between player and enemy to 3 tiles or fewer, for short-range builds. [S](https://docs.google.com/document/d/1w5oPL5JcVngrNwpvBzRTsFPasbCSoX-KyJSYF_mjbP8/edit)

### Could not verify

- Any stated rule that every room must be clearable without damage, or must be symmetrical. None found.
- Random flipping of normal rooms. Not found in the sources read; absence is not proof.
- How repeats of normal-size rooms are avoided. `ReduceWeight` and the separate `Weight` / `InitialWeight` fields suggest weight drops after use, but no source read says so.
- Per-tile odds for tinted rocks and poop variants, or any random pit replacement.
- Exact room totals per chapter after the original, or for the whole game. The figures above are plans, headlines or marketing.
- The mapping guide's difficulty-5 line is garbled, so the wiki's ranges are used. The guide's author was not identified.
- **Could not open:** McMillen's 2014 post (404); Gematsu on Afterbirth's room count (403).
- **Not watched:** Himsl's video; no transcript found. The [McMillen/Himsl post-mortem](https://www.gamedeveloper.com/business/postmortem-mcmillen-and-himsl-s-i-the-binding-of-isaac-i-) opened, but says nothing on room authoring.
- **Recall only:** Afterbirth advertised roughly 1,000 new rooms (a search extract agrees; page not read).

## Hades


**Sources.** *Primary (code)*: Hades' shipped Lua scripts, read in a third-party GitHub mirror. The room, run, event and encounter files are identical (ignoring whitespace) in two other mirrors. *Primary (dev)*: level designer Eduardo Gorinstein. *Secondary*: press. Developer and press pages were read through a summarising fetch tool, so check quotes before reprinting. Sections 1-5 were read, not recalled; "inference" marks my reading of the code.

### 1. Hand-authored chambers

- Each chamber is a named map file plus a data entry of the same name. (code) [Maps folder](https://github.com/xuqifzz/hades-mod-tutorial/tree/7e0633850672137d707fe8cb52d3715fd8286c75/Maps)
- Combat maps with a live data entry: **Tartarus 24, Asphodel 12, Elysium 15, Styx 20** (14 small wing rooms, 6 larger wing ends). My count. (code) [RoomDataTartarus.lua L1009](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L1009), [RoomDataAsphodel.lua L98](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataAsphodel.lua#L98), [RoomDataElysium.lua L74](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataElysium.lua#L74), [RoomDataStyx.lua L118](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataStyx.lua#L118)
- Prefix is the biome (A, B, C, D), then the kind: `Combat`, `MiniBoss`, `Shop`, `Story`, `Reprieve` (fountain), `Intro`, `PreBoss`, `Boss`, `PostBoss`; Styx adds `Mini` and `Hub`. (code) [Maps folder](https://github.com/xuqifzz/hades-mod-tutorial/tree/7e0633850672137d707fe8cb52d3715fd8286c75/Maps)
- Hades II keeps the scheme: its first biome lists `F_Combat01`-`22`. (code, single modding mirror, not cross-checked) [RoomDataF.lua L1272](https://github.com/cevasonic/Hades-II-Mod/blob/eeae74cfb5110de116c3bf5054bddc21b0ef3491/Scripts/RoomDataF.lua#L1272)

### 2. How the next room is picked

- When exits unlock, the game picks a room **for each door**, then a reward for each, then shows the previews. (code) [RoomManager.lua L4853](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L4853-L4933)
- Pick rule: filter the biome's rooms by eligibility. If any are "forced", choose uniformly among those; otherwise uniformly among all eligible. (code) [RunManager.lua L515](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L515-L589)
- Eligibility rejects the current room, rooms over `MaxAppearancesThisBiome` / `MaxAppearancesThisRun` / `MaxCreationsThisRun`, rooms before `ForceAtBiomeDepthMin`, and any failing `GameStateRequirements`. (code) [RunManager.lua L652](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L652-L729)
- Biome base rooms set `MaxAppearancesThisBiome = 1`, so a combat map is not replayed within a biome; small Styx rooms allow 2. (code) [RoomDataTartarus.lua L65](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L65), [RoomDataStyx.lua L451](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataStyx.lua#L451)
- Forcing uses a window: from `ForceAtBiomeDepthMin`, chance is `1 / (Max - depth)`, rising to certain. (code) [RunManager.lua L622](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L622-L635)
- Force windows by biome depth. (code) [RoomDataTartarus.lua L142](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L142), [RoomDataAsphodel.lua L355](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataAsphodel.lua#L355), [RoomDataElysium.lua L317](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataElysium.lua#L317)

| Biome | Shop | Mini-boss | Pre-boss |
|---|---|---|---|
| Tartarus | 4-7 | 5-9 | 11 |
| Asphodel | 3-5 | 4-6 | 7 |
| Elysium | 3-6 | 4-7 | 9 |

- Fountains are not depth-forced in the first three biomes: once unlocked, they join the pool from depth 3, once per run. Shops also need `RequiredMinExits = 2`. (code) [RoomDataTartarus.lua L1506](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L1506-L1576)
- Styx differs: a hub at depth 2 with `NumExits = 7` leads to wings of small rooms. (code) [RoomDataStyx.lua L1092](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataStyx.lua#L1092-L1132)
- Door count belongs to the map (`NumExits`). Tartarus combat rooms have 1 (13 maps) or 2 (11); Asphodel 1-3. (code) [RoomDataTartarus.lua L1009](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L1009), [RoomDataAsphodel.lua L98](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataAsphodel.lua#L98)
- **Reward is separate from room.** A store (`RunProgress` or `MetaProgress`) is rolled, steering towards a target ratio. (code) [RoomManager.lua L4829](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L4829-L4851)
- Each store is a bag: a drawn reward is removed, and a fresh set is added when nothing eligible remains. Doors avoid duplicate rewards unless allowed. (code) [RunManager.lua L1517](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L1517-L1627)

### 3. What varies inside a fixed chamber

- **Encounter:** drawn separately from the room's `LegalEncounters`, on leaving for that room. (code) [RunManager.lua L745](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L745-L824), [RoomManager.lua L5077](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L5077)
- The default Tartarus list is 9 generated entries, 2 survival, 1 Thanatos; repeats act as weights. (code) [EncounterSets.lua L3](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/EncounterSets.lua#L3-L8)
- **Budget:** base difficulty + biome depth x ramp, split across waves by fixed patterns (three waves: 30/15/55%), then spent on enemy types by cost. (code) [RunManager.lua L898](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L898-L985), [EncounterData.lua L3](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/EncounterData.lua#L3-L10), [RunManager.lua L1201](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RunManager.lua#L1201-L1274)
- **Waves** are a random count in a per-biome range: Tartarus 1-3, Asphodel and Elysium 2-3, large Styx rooms 3. Depth raises budget, enemy types and active cap, *not* wave count. (code) [EncounterData.lua L122](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/EncounterData.lua#L122-L330)
- **Active enemy cap** also grows with depth: Tartarus 2.3 + 0.35 per depth, maximum 8. (code) [EncounterData.lua L171](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/EncounterData.lua#L171-L180), [RoomEvents.lua L737](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomEvents.lua#L737-L768)
- **Spawn points** sit in the map. The game shuffles them and takes the first eligible by distance and occupancy; enemies may prefer a type. (code) [RoomEvents.lua L645](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomEvents.lua#L645-L733)
- **Traps:** in rooms that opt in, one trap type is chosen and a random 0-100% of authored disabled pads become it. (code) [RoomEvents.lua L302](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomEvents.lua#L302-L332), [RoomData.lua L82](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomData.lua#L82-L97)
- Asphodel's generated fights start with traps off and enable them on the second-to-last wave. (code) [EncounterData.lua L214](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/EncounterData.lua#L214-L242)
- **Urns:** positions are fixed; look and mirroring are random, and a few may become high-value. (code) [RoomManager.lua L3152](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L3152-L3205)
- **Flipping is real.** The whole map mirrors so entry direction matches the last exit. (dev) [Gorinstein thread](https://threadreaderapp.com/thread/1311777010239193088) Without a direction constraint it is `FlipHorizontalChance`, default 0.5; many special rooms set 0. (code) [RoomManager.lua L5069](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L5069-L5075)
- **Optional features** use authored points: Chaos and Erebus gates share `SecretPoint`; troves, wells and sell shops share `ChallengeSwitchBase`; fishing uses `FishingPoint`. (code) [RoomManager.lua L5589](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L5589-L5734)
- Each has a chance plus a cooldown in rooms. Tartarus: Chaos 15%, trove 25%, well 30%, fishing 25%. (code) [RoomDataTartarus.lua L14](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L14-L59)
- **Room reward** is not at one fixed spot: it uses the room's `SpawnRewardOnId` if set, else the spawn point nearest the player. Other loot uses authored `LootPoint`s. (code) [RoomManager.lua L2895](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomManager.lua#L2895-L2920)

### 4. Tagging

- Biome is the room set; kind lives in the name, templates and flags such as `IsMiniBossRoom`. (code, inference) [RoomDataStyx.lua L228](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataStyx.lua#L228-L262)
- Depth range: `RequiredMinBiomeDepth` / `RequiredMaxBiomeDepth`. Some Tartarus maps are early only (up to 6), others late only (7+). (code) [RoomDataTartarus.lua L1128](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L1128-L1156)
- Other tags: `NumExits`, `EntranceDirection`, `LegalEncounters`, `IneligibleRewards`, `ForcedReward`. (code) [RoomDataTartarus.lua L1055](https://github.com/xuqifzz/hades-mod-tutorial/blob/7e0633850672137d707fe8cb52d3715fd8286c75/Scripts/RoomDataTartarus.lua#L1055-L1069)
- The depth split is intentional: smaller chambers early, larger later, to match escalating fights. (dev) [Gorinstein thread](https://threadreaderapp.com/thread/1311777010239193088)

### 5. Why hand-authored

- Gorinstein first explored modular layouts, but roguelike randomness and Supergiant's painterly art "don't line up very naturally". (dev) [DigiPen interview](https://digipen.edu/showcase/news/eduardo-gorinstein-delivers-challenge-and-fun-hades)
- Randomising obstacles inside a room proved limited, and modular rooms took more effort than making more rooms. Variety was to come from combat. (dev) [DigiPen interview](https://digipen.edu/showcase/news/eduardo-gorinstein-delivers-challenge-and-fun-hades)
- Hiding gold in walls and huge rooms with scattered doors were tried; small discoveries (urns, troves, wells, fishing, gates) replaced them. (dev, via press) [Kotaku](https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545)

### Could not verify

- A Kasavin or Rao statement on "hand-crafted chambers in random order". None found; the reasoning above is Gorinstein's.
- Noclip, People Make Games, GMTK and GDC videos: not checked.
- Tom's Guide interview: page came back truncated. Hades Fandom wiki: could not open (HTTP 402).
- Object placement inside the binary maps: inferred from script lookups, not seen.
- Whether the mirrors match the latest patch. One other mirror (`zhang-wen-guang/Hades`) has edited spawn chances; do not cite it for numbers.
- Hades II beyond map names and force windows in its first biome.
