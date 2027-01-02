# 10. Rules know nothing of screens, and a test guards it

Decided 2027-01-01. In force.

## Why

Files leaned on each other in all directions. Rules read screen folders, so a change to a screen could reach the rules.

## Decision

`combat`, `runes` and `loot` are rules and know nothing of `world`, and none of these know `ui`, `home` or `menu`. A unit test (`_test_layers`) names every link that still breaks this. The list only gets shorter.

## What follows

A new link the wrong way fails the unit tests. Scripts directly in `scripts/` are not judged, so only what the whole game shares belongs there.
