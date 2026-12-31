# Souls: every price and reward

Read from the code on 2026-12-31 (branch `feat/collection-tabs`, commit `c2590a1`), with the shipped numbers:
9 stages, nothing changed in `balance.cfg`. Souls are the only currency.

Where the numbers live: `scripts/loot/inventory.gd` (card prices, removal prices, souls for a boss),
`scripts/home/boons.gd` (upgrades), `scripts/bare.gd` (number of stages).

## How time is counted

The game has no clock on a stage (`Bare.minutes` is 0), so the code cannot say how many minutes anything takes.
Time is given in hunts instead. Three hunts to measure by:

| Hunt | Souls |
|---|---|
| Full win (all 9 bosses) | 26 |
| Falls after the boss of stage 6 | 11 |
| Falls after the boss of stage 3 | 4 |

To turn hunts into minutes, time one full win and multiply.

## 1. What pays souls

Only a stage's boss pays. Kills, chests, shrines and elites pay nothing.

| Stage | Souls for its boss | Souls so far |
|---|---|---|
| 1 | 1 | 1 |
| 2 | 1 | 2 |
| 3 | 2 | 4 |
| 4 | 2 | 6 |
| 5 | 2 | 8 |
| 6 | 3 | 11 |
| 7 | 3 | 14 |
| 8 | 3 | 17 |
| 9 (last) | 9 (4 + 5 for the win) | 26 |

One more source, once: a first hunt that ends with fewer souls than the cheapest upgrade is topped up to it (2 souls).

## 2. Every price, and how long it takes to earn

"Full wins" = price / 26. "Stage-6 hunts" = price / 11. "Stage-3 hunts" = price / 4.

### Upgrades (rank n costs first price × n)

| Upgrade | Ranks | Price of each rank | All ranks | Full wins | Stage-6 hunts | Stage-3 hunts |
|---|---|---|---|---|---|---|
| Vigor | 5 | 2, 4, 6, 8, 10 | 30 | 1.2 | 2.7 | 7.5 |
| Iron hide | 5 | 3, 6, 9, 12, 15 | 45 | 1.7 | 4.1 | 11.3 |
| Wrath | 5 | 3, 6, 9, 12, 15 | 45 | 1.7 | 4.1 | 11.3 |
| Keen eye | 5 | 3, 6, 9, 12, 15 | 45 | 1.7 | 4.1 | 11.3 |
| Reach | 3 | 3, 6, 9 | 18 | 0.7 | 1.6 | 4.5 |
| Storm | 3 | 4, 8, 12 | 24 | 0.9 | 2.2 | 6.0 |
| Second wind | 1 | 12 | 12 | 0.5 | 1.1 | 3.0 |
| Second chance | 1 | 10 | 10 | 0.4 | 0.9 | 2.5 |
| **All upgrades** | 28 | | **229** | **8.8** | **20.8** | **57.3** |

Mending and Piercing are in the code but not sold.

### Cards

| Card | How many to buy | Price each | All | Full wins each | Stage-6 hunts each | Stage-3 hunts each |
|---|---|---|---|---|---|---|
| Main rune | 4 | 12 | 48 | 0.46 | 1.1 | 3.0 |
| Support rune | 26 | 6 | 156 | 0.23 | 0.55 | 1.5 |
| Artifact that asks a price on a hunt | 13 | 12 | 156 | 0.46 | 1.1 | 3.0 |
| Other artifact | 21 | 6 | 126 | 0.23 | 0.55 | 1.5 |
| Secondary weapon | 7 | not sold | 0 | | | |
| Enemy | | not sold | 0 | | | |
| **All cards** | 64 | | **486** | **18.7 in all** | **44.2 in all** | **121.5 in all** |

Seven runes are his from the start and cost nothing. A bought card is the worn one.
Every card can also be found on a hunt for free.

### Removing a worse version of a card

Only for a version worse than the best he has held. 76 cards have versions: 37 runes, 32 artifacts, 7 secondary weapons.

| Action | Price | Full wins | Stage-6 hunts | Stage-3 hunts |
|---|---|---|---|---|
| Remove worn | 10 | 0.38 | 0.9 | 2.5 |
| Remove plain | 25 | 0.96 | 2.3 | 6.3 |
| Both, one card | 35 | 1.35 | 3.2 | 8.8 |
| Put worn back | 5 | 0.19 | 0.45 | 1.3 |
| Put plain back | 13 | 0.5 | 1.2 | 3.3 |
| **Both, all 76 cards** | **2660** | **102** | **242** | **665** |

### Everything

| Sink | Souls | Share | Full wins |
|---|---|---|---|
| Upgrades | 229 | 7% | 8.8 |
| Cards | 486 | 14% | 18.7 |
| Removals | 2660 | 79% | 102 |
| **All** | **3375** | | **130** |

## 3. The odd ones

1. **Removals are four fifths of everything.** 2660 of 3375 souls. Upgrades and cards together are done in about 28 full wins; removals ask 102 more.
2. **Removing a worn version costs more than the card.** 10 to remove worn against 6 to buy a support rune or plain artifact. Removing plain (25) is twice a main rune (12).
3. **Removing plain may be too cheap for what it does.** With worn and plain both out, every drop of that card is mint (1.25 times plain, where today 1 in 10 is). 35 souls for that on a favourite main rune is under one and a half wins. Cheap for one card, dear for all: the price is the same whether the card matters or not.
4. **The last boss pays a third of a win.** 9 of 26. A hunt that falls at stage 8 gets 17; one more boss adds half as much again.
5. **Early falls pay almost nothing.** Stages 1 and 2 pay 1 soul each. A new player who falls on stage 2 has 1 soul, and the cheapest thing costs 2. Three stages buy one rank of Vigor.
6. **One price for every support rune and every plain artifact.** 6 souls, whatever it does. Artifacts are priced by whether they ask a price on a hunt, not by strength.
7. **The last ranks cost more than any card.** Rank 5 of Wrath, Iron hide or Keen eye is 15; a main rune is 12.
8. **Second chance (10) is cheaper than Second wind (12).** One saves a hunt, the other adds a dodge.
9. **Storm's first rank (4) costs more than Wrath's (3)** for 5% added damage against 6% more.
10. **Putting back and removing again loses souls.** Remove worn 10, put back 5, remove again 10. Meant as a cost of changing his mind; noted so it is not a surprise.
11. **Secondary weapons cannot be bought,** though they have versions and can have versions removed. Nothing else in the book is like that.
12. **Bosses are the only income.** A hunt full of kills, chests and elites pays the same as one that ran past them.
13. **The save used for testing holds 200000 souls.** Nothing above is felt until that is put back.

## Not known

- Minutes for a stage or a hunt. Not in the code; needs a played hunt with a watch.
- How often a hunt wins. The "full wins" columns assume every hunt does.
- Whether these prices feel right. That is for the owner to judge.
