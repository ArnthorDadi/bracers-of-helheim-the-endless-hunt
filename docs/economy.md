# Souls: every price and reward

Counted from the code on 2027-01-01, with the shipped numbers: 9 stages, nothing changed in `balance.cfg`. Souls are the only currency.

Where the numbers live: `scripts/loot/saga.gd` (card prices, removal prices, souls for a boss and for a legendary
enemy), `scripts/loot/boons.gd` (upgrades), `scripts/loot/keeping.gd` (rarity, and worn, plain and mint),
`scripts/numbers/stage_numbers.gd` (number of stages).

## How time is counted

The game has no clock on a stage (`StageNumbers.minutes` is 0), so the code cannot say how many minutes anything takes.
Time is given in hunts instead, counting boss souls only. Three hunts to measure by:

| Hunt | Souls |
|---|---|
| Full win (all 9 bosses) | 32 |
| Falls after the boss of stage 6 | 15 |
| Falls after the boss of stage 3 | 6 |

To turn hunts into minutes, time one full win and multiply.

## 1. What pays souls

| Stage | Souls for its boss | Souls so far |
|---|---|---|
| 1 | 2 | 2 |
| 2 | 2 | 4 |
| 3 | 2 | 6 |
| 4 | 3 | 9 |
| 5 | 3 | 12 |
| 6 | 3 | 15 |
| 7 | 4 | 19 |
| 8 | 4 | 23 |
| 9 (last) | 9 (4 + 5 for the win) | 32 |

Other sources:

- **A legendary enemy that is slain: 1 soul.** An enemy rises rare 8 times in 100, epic 3, legendary 1. How many
  that is a hunt depends on how many he kills; not counted in the tables.
- Once: a first hunt that ends with fewer souls than the cheapest upgrade is topped up to it. With 2 souls from the
  first boss this now only helps one who falls before it. So a first hunt always buys Vigor, which the collection then
  leads him to (`scripts/home/card_lesson.gd`). A rune or an artifact is out of reach until the boss of stage 3.

Other kills, chests, shrines and elites pay nothing.

## 2. Every price, and how long it takes to earn

"Full wins" = price / 32. "Stage-6 hunts" = price / 15. "Stage-3 hunts" = price / 6.

### Upgrades (rank n costs first price × n)

| Upgrade | Ranks | Price of each rank | All ranks | Full wins | Stage-6 hunts | Stage-3 hunts |
|---|---|---|---|---|---|---|
| Vigor | 5 | 2, 4, 6, 8, 10 | 30 | 0.9 | 2.0 | 5.0 |
| Iron hide | 5 | 3, 6, 9, 12, 15 | 45 | 1.4 | 3.0 | 7.5 |
| Wrath | 5 | 3, 6, 9, 12, 15 | 45 | 1.4 | 3.0 | 7.5 |
| Keen eye | 5 | 3, 6, 9, 12, 15 | 45 | 1.4 | 3.0 | 7.5 |
| Reach | 3 | 3, 6, 9 | 18 | 0.6 | 1.2 | 3.0 |
| Storm | 3 | 4, 8, 12 | 24 | 0.8 | 1.6 | 4.0 |
| Second wind | 1 | 12 | 12 | 0.4 | 0.8 | 2.0 |
| Second chance | 1 | 20 | 20 | 0.6 | 1.3 | 3.3 |
| **All upgrades** | 28 | | **239** | **7.5** | **15.9** | **39.8** |

Mending and Piercing are in the code but not sold.

### Cards

| Card | How many to buy | Price each | All | Full wins each | Stage-6 hunts each | Stage-3 hunts each |
|---|---|---|---|---|---|---|
| Main rune | 4 | 12 | 48 | 0.38 | 0.8 | 2.0 |
| Support rune | 26 | 6 | 156 | 0.19 | 0.4 | 1.0 |
| Artifact that asks a price on a hunt | 13 | 12 | 156 | 0.38 | 0.8 | 2.0 |
| Other artifact | 21 | 6 | 126 | 0.19 | 0.4 | 1.0 |
| Secondary weapon | 7 | not sold | 0 | | | |
| Enemy | | not sold | 0 | | | |
| **All cards** | 64 | | **486** | **15.2 in all** | **32.4 in all** | **81 in all** |

Seven runes are his from the start and cost nothing. A bought card is the worn one.
Every artifact can also be found on a hunt for free. A rune he does not know cannot: it has to be bought first.

### Removing a worse version of a card

Only for a version worse than the best he has held. Removing worn costs what the card costs, removing plain twice
that. Putting one back is free and gives nothing back. A secondary weapon counts as a 12-soul card.

They are removed in order, worn first and then plain, and put back the other way. What a removed version would
have been comes as the worst version he has left in. Rolls are worn 25%, plain 65%, mint 10%:

| Removed | Worn | Plain | Mint |
|---|---|---|---|
| Nothing | 25% | 65% | 10% |
| Worn | | 90% | 10% |
| Worn, then plain | | | 100% |

With both removed the card also comes legendary 10 times in 100 instead of 4. The 6 come off the common ones.

| Card | Cards | Remove worn | Remove plain | Both | Full wins for both | Stage-6 hunts | Stage-3 hunts |
|---|---|---|---|---|---|---|---|
| 6-soul rune | 31 | 6 | 12 | 18 | 0.56 | 1.2 | 3.0 |
| 12-soul rune | 6 | 12 | 24 | 36 | 1.1 | 2.4 | 6.0 |
| 6-soul artifact | 21 | 6 | 12 | 18 | 0.56 | 1.2 | 3.0 |
| 12-soul artifact | 13 | 12 | 24 | 36 | 1.1 | 2.4 | 6.0 |
| Secondary weapon | 7 | 12 | 24 | 36 | 1.1 | 2.4 | 6.0 |
| Level-up card | 7 | 6 | 12 | 18 | 0.56 | 1.2 | 3.0 |
| **Both, all 85 cards** | | | | **1998** | **62** | **133** | **333** |

### Everything

| Sink | Souls | Share | Full wins |
|---|---|---|---|
| Upgrades | 239 | 9% | 7.5 |
| Cards | 486 | 18% | 15.2 |
| Removals | 1998 | 73% | 62 |
| **All** | **2723** | | **85** |

## Rarity

Every card is rare as well as kept. Rarity costs no souls and has no price; it is rolled on a hunt.

| | Common | Rare | Epic | Legendary |
|---|---|---|---|---|
| Rune, artifact, secondary weapon: chance | 60% | 25% | 11% | 4% |
| Rune, artifact, secondary weapon: worth | x1 | x1.15 | x1.3 | x1.5 |
| Level-up card: chance | 60% | 25% | 11% | 4% |
| Level-up card: worth | x1 | x1.5 | x2 | x3 |
| Enemy: chance | 88% | 8% | 3% | 1% |
| Enemy: health / damage / exp | x1 | x1.3 / x1.1 / x1.5 | x1.6 / x1.2 / x2 | x2 / x1.35 / x3 |

An enemy rises no rarer than one step above the rarest of his kind ever slain: a new save meets only common ones.

Rarity multiplies with worn (x0.75), plain (x1) and mint (x1.25). A legendary mint rune is x1.875.
Removing versions is about worn, plain and mint only; rarity cannot be bought or removed.

Level-up cards follow the same rules as the rest: a hunt offers one no better kept than one step above the best he
has chosen of it, so a new save is offered only worn ones (x0.75) on its first hunt.

## 3. The odd ones

Changed on 2026-12-31 and no longer odd: every boss pays at least the cheapest upgrade; removing a version never
costs more than a fair multiple of the card; putting back is free; Second chance costs 20.

Still standing:

1. **Both versions out makes every drop of that card mint.** 18 or 36 souls a card. Strong for a favourite main
   rune; the price is the same whether the card matters or not.
2. **Removals are seven tenths of everything.** 1998 of 2723 souls. Meant as the long tail after upgrades and cards
   are done at about 23 full wins.
3. **The last boss pays 9 of 32.** A hunt that falls at stage 8 gets 23.
4. **One price for every support rune and every plain artifact.** 6 souls, whatever it does.
5. **The last ranks cost more than any card.** Rank 5 of Wrath, Iron hide or Keen eye is 15; a main rune is 12.
6. **Storm's first rank (4) costs more than Wrath's (3)** for 5% added damage against 6% more.
7. **Secondary weapons cannot be bought,** though versions of them can be removed at a main rune's price.
8. **Legendary enemies pay 1 soul, at 1 in 100.** A hunt of a few hundred kills adds a few souls to a win of 32.
   Unmeasured.
9. **The save used for testing holds 200000 souls.** Nothing above is felt until that is put back.

## Not known

- Minutes for a stage or a hunt. Not in the code; needs a played hunt with a watch.
- How often a hunt wins. The "full wins" columns assume every hunt does.
- How many legendary enemies fall in a hunt.
- Whether these prices feel right. That is for the owner to judge.
