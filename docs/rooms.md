# Drawing a room

Every room of a hunt but the boss's arena is laid from a drawing in `data/rooms/`: one JSON file a room. The dice choose
which drawing a room gets, how it is turned and mirrored, and which of its sets of the dead wait in it. Everything else
is as drawn. Why it is done so: [research/room-generation.md](research/room-generation.md).

To add a room, copy a file, change it, and run the unit tests: they read every drawing and say what is wrong with one.
`godot --fixed-fps 60 --script tools/room_shots.gd -- <folder> [seed] [round]` saves a picture of each room of one floor
per realm.

## The file

```json
{
	"biomes": ["barrow"],
	"rounds": [2, 99],
	"size": "fight",
	"doors": "NESW",
	"rows": [
		"###.....###",
		"#p.......p#",
		"#..o.~.o..#",
		"....1......",
		"...........",
		"..g..^..g..",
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
| `size` | `start`, `side`, `fight`, or `great` for the one great room of a floor. | `fight` |
| `doors` | The sides a way may come in from, as drawn: `N` is the top row, `W` the first column. | All four. |
| `rows` | Eleven rows of eleven marks. A mark is one block of the floor, two tiles by two. | |
| `sets` | Who waits there. One set is drawn each time. | |

## The marks

| Mark | Is |
|---|---|
| `#` | Rock around the room. A way is cut through it where one comes in. |
| `o` | Rock that stands in the room: a pillar, a low wall to fight around. |
| `.` | Floor. |
| `~` | Mud, water, ice or lava, as the realm has it. |
| `^` | A plate of spikes. Barrows only; elsewhere it is plain floor. |
| `1` `2` `3` | Where a group of the dead stands. |
| `g` | Where more of them rise in a later wave. Without one they rise around him. |
| `p` | Something to look at. It shows only when the room lies so that rock is behind it. |
| `*` | Where a side room's chest, spring or shrine lies. |

## The sets

A set names a group for each mark it uses: `horde`, `ranged`, `shields`, `wolves`, `bloated`. How many stand in a
group, and from which stage a kind comes, is in the balance numbers as before. A group whose kind does not come yet is
a horde. Shields stand toward the middle of the room, those who shoot and cast behind.

## What a drawing must keep

The unit tests check each of these.

- A way comes in along the three middle blocks of a side. On every side in `doors` it must come to floor, and the rock
  it is cut through has rock beside it.
- All floor can be reached. Rock inside the room is `o`, not `#`.
- Mud and spikes lie two blocks or more from a door, with floor all around, and only in `fight` and `great` rooms.
- A group stands two blocks or more from a door, and each mark once.
- A `fight` set names two groups or more, a `great` set three. Nobody waits in a `start` or `side` room.
- A `side` room has one `*`.

## What the floor decides

- No drawing comes twice on a floor while another fits.
- `patches` and `plates` in the balance numbers are the most mud and spikes a floor holds. A room's are laid whole or
  not at all.
- What a room is known by (a skull, a prow) stands in a back corner that has open floor before it. A room without
  such a corner gets none.
