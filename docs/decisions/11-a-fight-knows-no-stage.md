# 11. A fight knows nothing of the stage around it, and a test holds the loop

Decided 2027-01-01. In force.

## Why

`Level` held the fight and the stage in one: who is near and awake, and also rooms, chests, clocks and the way on. Everyone who strikes or is struck had to know all of it. Fifty-eight files all needed each other, one way around or another, so none could be read, tried or changed alone.

## Decision

`Fight` is what the hunter, the dead and what they throw know. `Level` is a `Fight` in a stage. What only the stage cares about goes in `Level`, and nobody who fights names it. A unit test counts the files in the biggest loop (`LOOP_MOST`). The number only goes down.

## What follows

Nineteen files still need each other: the hunter, the dead and what they strike with. They are one thing, and taking them apart would cost more than it gives. A new kind of the dead is a scene, a record in `Foes` and a place in `StageBuilder`.
