# Drawing a room

Every room of a hunt is laid from a drawing in `data/rooms/`: one JSON file a room, the boss's arena too. The dice
choose which drawing a room gets, how it is turned and mirrored, and which of its sets of the dead wait in it.
Everything else is as drawn. Why it is done so: [research/room-generation.md](research/room-generation.md).

To add a room, copy a file, change it, and run the unit tests: they read every drawing and say what is wrong with one.
Then look at it, in every way it can lie:

```
godot --fixed-fps 60 --script tools/room_shots.gd -- <folder> <name of the drawing>
```

With a seed in place of the name (`-- <folder> [seed] [round]`) it saves a picture of each room of one floor per realm.

## The file

```json
{
	"biomes": ["forge"],
	"rounds": [2, 99],
	"size": "fight",
	"weight": 1,
	"doors": "NESW",
	"things": {"A": "anvil"},
	"rows": [
		"###.....###",
		"#p.......p#",
		"#..o.~.o..#",
		"....1......",
		"...........",
		"..g..A..g..",
		"...........",
		"......2....",
		"#..o.~.o..#",
		"#.........#",
		"###.....###"
	],
	"sets": [
		{"1": "horde", "2": "ranged"},
		{"1": "shields", "2": "horde"}
	]
}
```

| Key | Says | Left out |
|---|---|---|
| `biomes` | The realms it lies in: `barrow`, `forge`, `ice`. | All three. |
| `rounds` | The first and the last round of a hunt it comes in. | Every round. |
| `size` | What kind of room it is: see below. | `fight` |
| `weight` | How often the dice choose it, beside one of 1: 3 comes three times as often, 0.3 is rare. | 1 |
| `doors` | The sides a way may come in from, as drawn: `N` is the top row, `W` the first column. | All four. |
| `things` | What each of its own marks `A` to `H` stands for. | Nothing. |
| `rows` | Eleven rows of marks. A mark is one block of the floor, two tiles by two. | |
| `sets` | Who waits there. One set is drawn each time. | |
| `teaches` | It is a room of the first hunt's lessons, so many rooms from the start: 1, 2 or 3. | Not a lesson. |

## The sizes

| Size | Is | Rows | Groups in a set |
|---|---|---|---|
| `start` | Where he comes in. Nobody waits there. | 11 of 11 | none |
| `side` | The room of a chest, a spring or a shrine, at the end of a branch. | 11 of 11 | none |
| `fight` | A room of the dead. | 11 of 11 | 2 or more |
| `great` | The one great room of a floor: more waves. | 11 of 11 | 3 or more |
| `long` | Two fights side by side laid as one room, on some floors. Two waves. | 11 of 25 | 4 or more |
| `boss` | The arena. | 11 of 11 | none |

A long room is drawn lying along, and the dice may stand it on end. It has two doors on each long side, one on
each short: `N` names both of that side, `N1` the first of them alone and `N2` the second.

## The marks

| Mark | Is |
|---|---|
| `#` | Rock around the room. A way is cut through it where one comes in. |
| `o` | Rock that stands in the room: a pillar, a low wall to fight around. |
| `.` | Floor. |
| `~` | Mud, water, ice or lava, as the realm has it. |
| `^` | A plate of spikes. Barrows only; elsewhere it is plain floor. |
| `1` to `4` | Where a group of the dead stands. |
| `g` | Where more of them rise in a later wave. Without one they rise around him. |
| `p` | Something small to look at, of the realm's own. It shows only when the room lies so that rock is behind it. |
| `A` to `H` | What `things` says: it stands there however the room lies, and he walks around it. |
| `*` | Where a side room's chest, spring or shrine lies. |

Things by name. Small: `urn`, `pillar`, `rune_stone`, `ice_spikes`, `boulder`, `anvil`, `brazier`. Great: `skull`,
`prow`, `sword`, `tree`, `statue`, `ribs`, `furnace`, `stones`. A new one is drawn in `scripts/world/prop.gd` or
`landmark.gd` and named in `RoomTemplate.THINGS` and `StageBuilder.THINGS`.

## The sets

A set names a group for each mark it uses: `horde`, `ranged`, `shields`, `wolves`, `bloated`. How many stand in a
group, and from which stage a kind comes, is in the balance numbers as before. A group whose kind does not come yet is
a horde. Shields stand toward the middle of the room, those who shoot and cast behind.

## What a drawing must keep

The unit tests check each of these.

- A way comes in along the three middle blocks of a side. On every side in `doors` it must come to floor, and the rock
  it is cut through has rock beside it.
- All floor can be reached. Rock inside the room is `o`, not `#`.
- Mud and spikes lie two blocks or more from a door, with floor all around, and only where the dead wait. None in a
  lesson.
- A thing stands two blocks or more from a door, with floor all around it.
- A group stands two blocks or more from a door, and each mark once.
- Nobody waits in a `start`, `side` or `boss` room.
- A `side` room has one `*`.
- The middle of an arena is open floor, four blocks around: its boss fights as in an open ring.

## What the floor decides

- No drawing comes twice on a floor while another fits, and one the hunt has had on an earlier floor comes only when
  no other fits.
- Every kind of group (`ranged`, `shields`, `wolves`, `bloated`) waits somewhere on a floor, if one of the drawings
  laid on it has a set with it: the sets are dealt to the rooms again until they do.
- None of the dead waits within `Level.ENTRY_FREE` of any place where he can step in, wherever their mark is, and when the
  room shuts on him they are `Level.ENTRY_BREATH` in coming to life. A drawing need not keep this itself.
- `patches` and `plates` in the balance numbers are the most mud and spikes a floor holds. A room's are laid whole or
  not at all.
- What a room is known by (a skull, a prow) stands in a back corner that has open floor before it. A room without
  such a corner, or with things of its own, gets none.
- Patches of mud, water, ice or lava that lie close enough to touch are of one kind.
- On the first floor of one who is still taught, a fight room so many rooms from the start, the great room too, is
  laid from the first drawing that `teaches` that number and is not on the floor yet, as it lies first, with its first
  set: the same for everyone.

## The ways between rooms

A way is three blocks wide and three long between two drawings. Between rooms where he fights it is laid from a
drawing in `data/ways/` too: five rows of three marks, the way running along a row.

```json
{"weight": 1, "rows": ["#p#", "...", "...", "...", "###"]}
```

The three middle rows are the way itself and stay floor. In the first and the last row `#` is rock, `.` a bay of
floor beside the way, and `p` a bay with something of the realm's standing against its wall. The dice choose one by
weight and may mirror it. The way to a side room or to the boss is always plain: a light lies across it.
