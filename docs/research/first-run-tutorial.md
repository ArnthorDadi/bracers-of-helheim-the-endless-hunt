# What makes a good first-run tutorial in this genre

Researched 2026-12-30.

Built since: the first hunt teaches itself (`Main.LESSON`, and the `learn_` drawings in `data/rooms/`), and a card shows each enemy the first time he meets it (`MeetView`). The suggestions below are what was proposed, not a description of the game.

How to read this: every link was opened during the research unless marked. Pages were read through a fetch tool that summarises, so check the page before quoting one publicly. I searched Steam patch notes for words like "tutorial" and "new players" through Steam's public news feed, because the linked pages need a browser to show their text. "Unverified" means from memory. "Snippet only" means I saw it in a search result but not on the page. The last section is my inference.

## Summary

- The games split into three kinds: a separate tutorial you can decline (Gungeon), a first run that is a trimmed version of the real one (Slay the Spire 2), and almost nothing (Vampire Survivors).
- For our audience the trimmed first run fits best. Teach the few things that differ from Vampire Survivors and Hades, in real rooms, one at a time.
- Risk of Rain 2 is the warning. It shipped with little guidance, players got lost looking for the exit, and its tutorial came years later.
- I found no developer of these ten games explaining their tutorial at length. The best first-hand evidence is their patch notes, where they fix what confused people.

## Findings per game

| Game | What it teaches in the first minutes | How | Skippable | Source |
|---|---|---|---|---|
| Hades | First-run prompts not confirmed. Weapon moves are taught in the practice courtyard. | Short objectives to perform while trying a weapon. Unverified: button prompts appear during the first escape, and most hub systems appear after the first death. | Not confirmed | [Patch 042](https://store.steampowered.com/news/app/1145360/view/3893864668628715652), [Dec 2020 patch](https://store.steampowered.com/news/app/1145360/view/3856733252025299436) |
| Binding of Isaac | The controls. Nothing on what items do. | Drawn on the first room's floor. No page I could open describes it first hand. A developer who copied the idea confirms the source. | Nothing to skip, you walk past it | [itch.io exchange](https://itch.io/post/13886711) |
| Vampire Survivors | Very little. You move, the weapon fires alone, early enemies are weak, a level-up offers a short list. | By playing. A "menu helpers" option for new players came in a December 2026 patch. | Helpers are an option | [TechRadar](https://techradar.com/features/vampire-survivors-is-everything-i-resent-in-a-game-and-i-cant-stop-playing-it), [1.17.127 notes](https://store.steampowered.com/news/app/1794680/view/1851729137133553) |
| Megabonk | No tutorial confirmed either way. Player guides explain the shrines. | Rarely needed settings are hidden by default to spare new players. | Not confirmed | [Spooky Update](https://store.steampowered.com/news/app/3405340/view/1818752592131516), [player guide](https://www.treyexgaming.com/megabonk-beginner-guide/) |
| Brotato | No tutorial confirmed. Shooting is automatic. | Short first waves: wave 1 lasts 20 seconds, and each later one adds 5, up to 60. | Not confirmed | [Waves wiki](https://brotato.wiki.spellsandguns.com/Waves), [Wikipedia](https://en.wikipedia.org/wiki/Brotato) |
| Halls of Torment | No tutorial confirmed. The quest stone opens after the first run (snippet only). | A 2026 update tracks a quest automatically if the player picked none, to help new players. | Not confirmed | [Archives II preview](https://store.steampowered.com/news/app/2218750/view/1839041357029299) |
| Dead Cells | A safe start with no enemies or traps, then mostly single weak enemies. | A Tutorial Knight meets you on the first three runs. By the fourth she is a corpse. | No prompt to skip found | [Gamepressure](https://www.gamepressure.com/dead-cells/the-prisoners-quarters/z39e32), [wiki](https://deadcells.wiki.gg/wiki/Tutorial_Knight) |
| Enter the Gungeon | In order: interact, dodge roll and when it protects you, roll over pits, blanks, shooting and reloading, active items, map and teleporters, then a boss. | A fixed 18-room tutorial floor. An NPC explains and each room asks for the action. | Yes, the NPC offers a skip. You can also repeat it. | [Dialogue](https://enterthegungeon.wiki.gg/wiki/Ser_Manuel/Dialogue), [layout](https://enterthegungeon.wiki.gg/wiki/Hall_of_Knowledge) |
| Slay the Spire 1 and 2 | The first game opens with a multi-page tutorial (contents not confirmed). The second holds back Neow's opening choice until the first run is done. | On that first run her map node is an ordinary fight. A separate popup explains Ascension the first time. | Not confirmed | [Patch 34](https://store.steampowered.com/news/app/646570/view/2412125660635978001), [Neow in 2](https://slaythespire.wiki.gg/wiki/Slay_the_Spire_2:Neow), [v0.107.1](https://store.steampowered.com/news/app/2868840/view/1835871199305790) |
| Risk of Rain 2 | At first, mostly an objective to find the teleporter. | A 2024 patch added tutorial support on the easiest difficulty, with highlighted objects. In November 2026 it reached normal difficulty and moved to above the Ready button. | Tied to difficulty | [Player thread](https://steamcommunity.com/app/632360/discussions/0/3076495389980342956), [V1.3.1](https://store.steampowered.com/news/app/632360/view/5875595438707043135), [1.5.1](https://store.steampowered.com/news/app/632360/view/1850460852999773) |

## What developers say

- **Motion Twin, Dead Cells.** They made the lowest difficulty harder because players were beating what they call the "tutorial" too quickly and then being crushed. The first difficulty has to teach the real game. [Update of Plenty](https://store.steampowered.com/news/app/588650/view/3444639924516071222)
- **Motion Twin again.** They later added a room to practise against any enemy you have already met. [Practice Makes Perfect](https://store.steampowered.com/news/app/588650/view/4038025597330113720)
- **Greg Kasavin, Hades.** Supergiant put special care into the moment of death, because players see it often, and wanted it to be something to look forward to. [Vice](https://www.vice.com/en/article/how-hades-made-a-genre-known-for-being-impossibly-hard-accessible)
- **Supergiant, Hades II.** An upgrade tutorial now repeats if the player ignored it, and the hub got a hint for new players who cannot find the way out. [Patch 1](https://store.steampowered.com/news/app/1145350/view/5747233970419041921), [Unseen Update](https://store.steampowered.com/news/app/1145350/view/1802354289729251)
- **Edmund McMillen, Isaac.** He wanted item effects to be a mystery that players solve by trying things and comparing notes, as in the first Zelda. He says nothing about the tutorial. [Postmortem](https://www.gamedeveloper.com/business/postmortem-mcmillen-and-himsl-s-i-the-binding-of-isaac-i-)
- **McMillen, Super Meat Boy.** The designer is a teacher who sets harder and harder problems. Frustration comes from the penalty for failing. [Game Developer](https://www.gamedeveloper.com/game-platforms/-i-super-meat-boy-i-s-mcmillen-explains-why-so-hard-)
- **Anthony Giovannetti, Slay the Spire.** After a loss, let the player start trying new things quickly. [Road to the IGF](https://www.gamedeveloper.com/disciplines/road-to-the-igf-mega-crit-games-i-slay-the-spire-i-)
- **poncle, Vampire Survivors.** They put an in-game price on one free expansion so that new players would not start it by accident and be overwhelmed. [Emerald Diorama](https://store.steampowered.com/news/app/1794680/view/1796631172250626)
- **Dave Crooks, Enter the Gungeon.** His first tip to new players is the roll and the half of it that protects you. [PlayStation Blog](https://blog.playstation.com/?p=172163)

## Principles

1. **Teach by doing.** Get the player to do the thing once and see the result. George Fan, tips 2 and 4. [Game Developer](https://www.gamedeveloper.com/design/gdc-2012-10-tutorial-tips-from-i-plants-vs-zombies-i-creator-george-fan)
2. **Hide the lesson in the game.** Fan's tip 1, same link. Miyamoto says the same of World 1-1: players should come to understand it naturally. [Game Developer](https://gamedeveloper.com/design/how-miyamoto-built-i-super-mario-bros-i-legendary-world-1-1)
3. **Eight words on screen at most.** Show them without stopping play. Fan's tips 5 and 6, same link.
4. **Few new things at once.** Celia Hodent, at Epic Games when she gave the talk, puts the limit at three while someone is learning. [Her GDC talk](https://celiahodent.com/gamers-brain-ux-onboarding/)
5. **Do not punish someone who is still learning.** Punish later, once it is a test. Hodent, same link.
6. **Safe, harder, twist, show off.** Koichi Hayashida's four steps for a Mario level: learn the mechanic, use it under pressure, meet a surprise, show mastery. [Game Developer](https://www.gamedeveloper.com/design/the-secret-to-i-mario-i-level-design)
7. **Hint only those who need it.** Fan showed some tips only to players making that mistake, so the rest feel smart. Tip 7, same link.
8. **Use what they already know.** Lean on genre habits and on art that shows its function. Fan's tips 9 and 10, same link.
9. **Spread it out.** Hold back side systems, and repeat a reminder later in a new setting. Fan's tip 3 and Hodent, same links.
10. **Let people skip, and let them come back.** Apple's guidance asks for both a skip and a reference to revisit. [Apple](https://developer.apple.com/app-store/onboarding-for-games/)

## Mistakes to avoid

- **Forcing it on people who know the game.** Players of the horror game Labyrinthine complain of a mandatory tutorial after they had already finished it. One says it put a friend off for good. It is not a roguelite, but the complaint carries over. [Steam thread](https://steamcommunity.com/app/1302240/discussions/1/4333105050952834689)
- **Naming a goal without showing where it is.** A Risk of Rain 2 player spent ten minutes looking for the teleporter and barely saw its particles. [Steam thread](https://steamcommunity.com/app/632360/discussions/0/4703539571985630235)
- **A helper that keeps interrupting.** Liz Finnegan's complaint about Valheim's raven. Optional tutorials are fine by her. [Escapist](https://www.escapistmagazine.com/forced-tutorials-are-a-nuisance-and-valheims-hugin-needs-to-stop-squawking/)
- **Many new systems with no explanation.** A Hades II early access critic found its new systems and currencies overwhelming next to the first game. [Digital Trends](https://www.digitaltrends.com/gaming/hades-2-one-change-i-want/)
- **A lesson that can get stuck.** Endless Dungeon players were locked in the tutorial with closed doors and a missing prompt. [Steam thread](https://steamcommunity.com/app/1485590/discussions/0/3877095200001087260)
- **A hint lost for good.** Slay the Spire 2 had to fix a tutorial that vanished if another popup was open. [v0.114.0](https://store.steampowered.com/news/app/2868840/view/1850460852979409)

Evidence here is thin: a few threads and two opinion pieces. Steam refused my wider search of player reviews and forums.

## What this suggests for our game

These are my suggestions, not sourced facts.

1. **Make the first run the tutorial.** Use the real stage 1 with its first few rooms fixed. No separate mode and no extra menu row.
2. **Draw the move keys on the first room's floor.** It suits the paper look, needs no popup, and never has to be skipped. Leave the room empty and safe.
3. **Say once that the hammer throws itself.** Do it with one weak enemy in the second room and one short line. Vampire Survivors players will get it at once. Hades players will look for an attack button.
4. **Give the dodge its own room.** It is the skill most worth teaching. Start with one slow, clearly marked attack that does little damage, then repeat it with a small horde. Show the cooldown where the player is looking.
5. **Let the room rules teach themselves.** The door shuts behind him, the last enemy falls, the door opens with light and sound. If he stands still after a clear, point to the open door.
6. **Trim the first choices.** Make the first level-up three plain cards. Let support runes, chests and artifacts each arrive alone, in later rooms, with one line the first time each appears.
7. **Make the first death the second lesson.** Take the player straight to the permanent upgrades with enough to buy one. Hold that explanation until then.
8. **Hint late, and only if needed.** For example, show the dodge key again only after several hits without a dodge. Keep each hint to eight words and never pause a fight for it.
9. **Remember each hint separately.** Mark it done when the player does the thing, not when the text appears. Never show it again, and add "Show hints again" in settings.
10. **Keep the lesson rooms honest and unlockable.** Real enemies with lower numbers, and doors that open even if he ignores the lesson. Then watch someone new play it without helping them.

## Second pass, 30 December 2026

The pages below refused the fetch tool. I opened them in a browser afterwards and read them in full.

- **Josh Bycer, Game-Wisdom.** He praises Doom Eternal for introducing each new enemy type with its own tutorial at the moment it appears. A mechanic the player has from the start must be taught at the start, not an hour in. A fixed first run has two risks: the game feels held back, and the player expects every run to go the same way. Words are the enemy: be as short as possible. He also says much of the churn in roguelikes happens in the first run. [Game-Wisdom](https://game-wisdom.com/critical/onboarding)
- **Greg Kasavin, Tom's Guide.** Nothing on tutorials. Their rule was "every run counts": no moment may feel like a game over, and the events after a death were ordered with care, with funny characters first to take the sting out. [Tom's Guide](https://www.tomsguide.com/features/hades-exclusive-interview-supergiant)
- **Isaac's first room.** Giant Bomb's page shows it with the caption "The game's starting room, with all controls shown." [Giant Bomb](https://giantbomb.com/wiki/Games/The_Binding_of_Isaac)
- **Hades wiki.** Patch notes confirm the practice courtyard gives tutorial objectives per weapon. Hades also teaches late: the fifth run starts with a forced Call boon from Poseidon, which the wiki reads as the tutorial for Calls. Button prompts in the first escape are still not confirmed. [Poseidon](https://hades.fandom.com/wiki/Poseidon), [Patch 029](https://hades.fandom.com/wiki/Patch_029)
- **Isaac and Slay the Spire wikis.** Opened and searched. Neither has a page on the tutorial or the first room.

What it changes: nothing in the suggestions above. It adds support for one thing we built that the first pass argued against. Principle 3 and suggestion 8 say never to stop a fight for a hint. The cards for new enemies do stop it, once per enemy, and Bycer names Doom Eternal's version of that as a good example.

## Could not open

- Still refused after the browser pass, behind a bot check I did not try to get around: Inlander Kasavin interview, TrueAchievements and Push Square Hades guides, Destructoid (Vampire Survivors guide, Caves of Qud tutorial). The inkl copy of the Guardian piece on Vampire Survivors shows two paragraphs and then asks for a sign-up. The GameSpot user review that describes Isaac's first room now redirects to the game's main page. Steam reviews and forum search were not retried.
- Not watched, video only: George Fan's GDC talk (read through Game Developer's write-up), the Dead Cells and Slay the Spire GDC talks.
- Searched for and not found: Luca Galante, vedinad, Thomas Gervraud, Chasing Carrots or Hopoo Games on why they do or do not have a tutorial.
