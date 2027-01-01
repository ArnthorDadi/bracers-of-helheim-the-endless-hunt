# 12. What is shared has one place where it changes, and a test guards it

Decided 2027-01-01. In force.

## Why

`Bare` held everything about the run that could change: 52 numbers, what he begins with, what each of the dead was turned to, and the file all of it is kept in. Thirty-eight scripts, tests and tools read it, any of them could change it, and the checks did so in 58 places. Whoever asked why a number was not what it ships as had the whole game to search.

## Decision

- The numbers stand in small groups in `scripts/numbers/`: `HunterNumbers`, `DeadNumbers`, `GroundNumbers`, `StageNumbers`. What he begins with is in `Build`. This folder uses nothing else in the game. What each kind of the dead has is in `FoeNumbers`.
- Everyone may read a group. Only `Balance` turns a number in one: `Balance.set_number`. The dev menu, `balance.cfg` and the checks all go through it. `Build` and `FoeNumbers` are changed by their own functions.
- `BalanceFile` reads and writes `balance.cfg`. `Bare` holds the rules of the run and keeps nothing.
- The same holds for every static variable: the script that keeps it changes it. The one exception is the settings page, which sets `Settings` (`MAY_SET` in `tests/run_tests.gd`).

## What follows

A unit test reads every script and fails when one changes what another keeps. It reads the text, so a change through a second name for the same list gets past it. The checks must leave every number as they found it, and both sets of tests say so at their end. A new number needs a line in its group and a row in `Balance.NUMBERS`; a test fails when either is missing. The numbers are still one set for the whole game: two runs with different numbers cannot be played side by side.
