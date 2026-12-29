extends "res://tools/make_hunter_pieces.gd"
## Cuts the dead and their masters out of paper, with the same scissors, ink and marker as the hunter. Each kind gets one
## picture, assets/sprites/<kind>_frames.png, laid out as Draugr reads it: a row of heads, a row of chests with their arms
## and a row of legs. The columns are Draugr.Pose from the front and then from behind; the row of legs has its own five,
## standing and then the four steps of a walk.
## Numbers are in the dead's own measure: his feet at 0, 0, a common one some 34 tall, looking right. DOTS and TALL_DOTS are
## the sides of a frame in it, and FINE how many pixels of a picture go to one.
## Every kind has an outline of its own, so that a crowd is read by shapes before colours: see docs/ui/style.md.
## Run, in a window, for a headless run draws nothing: godot --script tools/make_dead.gd [-- kind kind]

const DEAD_FOLDER := "res://assets/sprites/"
const DOTS := 50
const TALL_DOTS := 60
const FINE := 4
const TALL_FINE := 6
const EYES := "8dffd8"
const BONE := "e9e0c6"
const IRON := "9aa6b4"
const WOOD := "8a5f38"
const GOLD := "f0bd48"

## Hands for each pose: the near one and the far one, from the front.
const HANDS: Array[Array] = [
	[[-7,-11], [11,-15]],
	[[-14,-28], [10,-18]],
	[[17,-17], [16,-23]],
	[[-13,-33], [13,-34]],
	[[11,-6], [15,-9]],
]
## How far the head goes with a pose.
const NODS: Array[Vector2] = [Vector2.ZERO, Vector2(-1.5, 1.0), Vector2(3.0, 1.0), Vector2(0.0, -0.5), Vector2(3.0, 3.0)]
## Feet for each column of the legs: the near one and the far one.
const FEET: Array[Array] = [
	[[-5,0], [5,0]],
	[[8,-0.5], [-7,-1]],
	[[2,0], [0,-4]],
	[[-8,-1], [8,-0.5]],
	[[-1,-4], [2,0]],
]

## A kind: "skin" and "sleeve" colour his arms, "leg" his legs, "thick" how stout they are, "shoulders" and "hips" where they
## begin (near, far). "head", "chest" and their "_back" are lists of [corners, colour, strokes]. "skirt" hides his legs.
var kinds := {
	&"draugr": {"skin": "7da08c", "sleeve": "7da08c", "leg": "5f7f70", "claws": true, "hands": [[[4,-10], [14,-16]], [[-14,-28], [10,-18]], [[16,-17], [15,-23]], [[-13,-33], [13,-34]], [[11,-6], [15,-9]]],
		"head": [[[-6,-17, -9,-20, -8,-28, -7,-34, -1,-38, 6,-36, 9,-31, 5,-30, 1,-29, 0,-22, -3,-16], "4b3a3f", [[[-5,-33,-5,-22], "6d5558", 0.8], [[-1,-35,-3,-26], "6d5558", 0.8]]],
			[[0,-31, 8,-31, 9,-26, 7,-22, 2,-21, -1,-26], "93b89f", [[[3,-24,7,-24.2], INK, 1.2]]], [[1.5,-29.5, 4.4,-28.3, 2,-27], EYES, []], [[8,-29.6, 5.8,-28.3, 7.6,-27], EYES, []]],
		"head_back": [[[-6,-17, -8,-28, -6,-34, 0,-38, 6,-35, 9,-28, 8,-18, 5,-21, 2,-16, -1,-20], "4b3a3f", [[[-3,-34,-4,-22], "6d5558", 0.8], [[2,-35,2,-21], "6d5558", 0.8], [[5,-32,6,-23], "6d5558", 0.8]]]],
		"chest": [[[-7,-24, 6,-24, 8,-19, 6,-12, 9,-5, 4,-8, 2,-4, -2,-8, -6,-3, -7,-12], "8a6a50", [[[-4,-21,-3,-12], "5d4534", 1], [[4,-14,5,-9], "5d4534", 1]]],
			[[0,-22, 6,-22, 5,-14, 1,-14], "93b89f", [[[1,-20,5,-20], INK, 0.8], [[1,-17.6,5,-17.6], INK, 0.8]]]],
		"chest_back": [[[-7,-24, 6,-24, 8,-19, 6,-12, 9,-5, 4,-8, 2,-4, -2,-8, -6,-3, -7,-12], "8a6a50", [[[0,-22,0,-11], BONE, 1.4], [[-4,-19,4,-19], BONE, 0.8], [[-3.5,-16,3.5,-16], BONE, 0.8]]]]},
	# Straight and narrow under a tall crest.
	&"spearman": {"skin": "7f9aa8", "sleeve": "56708f", "leg": "4f6070", "claws": false,
		"head": [[[-3,-34, -8,-39, -9,-32, -11,-24, -7,-26, -4,-29], "c8443c", [[[-7,-36,-8,-28], "8a2227", 1]]], [[-4,-24, -5,-33, 0,-39, 3,-42, 5,-38, 9,-33, 8,-24, 5,-26, 4,-22, 1,-22, 0,-26], IRON, [[[2,-40,3,-26], "5f6b7a", 1.2], [[-2,-34,-2,-27], "d5dde6", 1]]],
			[[4,-31, 9,-31, 8,-28, 5,-28], INK, []], [[5.4,-30.4, 7.8,-29.4, 5.8,-28.6], EYES, []]],
		"head_back": [[[-4,-23, -5,-33, 0,-39, 2,-42, 5,-38, 9,-33, 8,-23], IRON, [[[-2,-34,-2,-27], "d5dde6", 1]]], [[0,-39, 3,-43, 6,-37, 5,-22, 2,-18, 0,-23], "c8443c", [[[3,-39,3,-24], "8a2227", 1]]]],
		"chest": [[[-6,-24, 6,-24, 6,-12, 7,-3, 3,-5, 0,-2, -3,-5, -6,-3, -5,-12], "56708f", [[[0,-22,0,-5], "33455e", 1.2], [[-5,-13,6,-13], WOOD, 1.8]]]],
		"chest_back": [[[-6,-24, 6,-24, 6,-12, 7,-3, 3,-5, 0,-2, -3,-5, -6,-3, -5,-12], "56708f", [[[-2,-21,-2,-6], "33455e", 1.2], [[-5,-13,6,-13], WOOD, 1.8]]]]},
	# Folded up: a spined back higher than his head, and arms that reach the floor.
	&"leaper": {"skin": "c79a62", "sleeve": "c79a62", "leg": "a67c4b", "claws": true, "shoulders": [[-2,-19], [7,-18]], "hips": [[-5,-10], [0,-10]],
		"hands": [[[4,-6.5], [15,-7]], [[-12,-16], [10,-8]], [[17,-14], [17,-20]], [[-13,-30], [15,-31]], [[13,-8], [17,-9]]],
		"head": [[[4,-23, 9,-26, 15,-24, 18,-19, 15,-15, 9,-14, 5,-17], "dcb27a", [[[11,-16.4,16.6,-17.6], INK, 1.6]]], [[10,-22.6, 13,-21, 10.4,-19.4], "ffe07a", []], [[16.6,-21.6, 14.4,-20.6, 16,-19.2], "ffe07a", []],
			[[5,-23, 1,-28, 8,-25], "a67c4b", []]],
		"head_back": [[[4,-23, 9,-27, 15,-24, 16,-18, 11,-15, 5,-17], "c79a62", [[[8,-24,11,-18], "8a6236", 1]]], [[5,-23, 1,-28, 8,-25], "a67c4b", []]],
		"chest": [[[-9,-22, -14,-28, -5,-25, -6,-32, 0,-26, 3,-31, 5,-24], BONE, []], [[-10,-9, -12,-17, -9,-23, -3,-26, 4,-25, 9,-20, 8,-15, 2,-12, -3,-7], "b5854e", [[[-7,-19,-2,-22,4,-21], "8a6236", 1.2], [[-1,-16,3,-13], INK, 0.8], [[2,-18,6,-15], INK, 0.8]]]],
		"chest_back": [[[-9,-22, -14,-28, -5,-25, -6,-32, 0,-26, 3,-31, 5,-24], BONE, []], [[-10,-9, -12,-17, -9,-23, -3,-26, 4,-25, 9,-20, 8,-15, 2,-12, -3,-7], "b5854e", [[[-8,-13,-6,-20,3,-22], BONE, 1.4]]]]},
	# A pointed hood with a long tail, arrows over his shoulder.
	&"archer": {"skin": "8fae98", "sleeve": "c9b88c", "leg": "8b7c5e", "claws": false, "holds": &"bow",
		"hands": [[[-6,-13], [12,-17]], [[1,-22], [14,-22]], [[-6,-26], [14,-22]], [[-6,-13], [12,-17]], [[-5,-20], [15,-21]]],
		"head": [[[-5,-21, -6,-29, -13,-34, -18,-31, -13,-38, -3,-38, 5,-36, 9,-30, 8,-22, 3,-20], "d8c795", [[[-13,-36,-4,-34], "9a895e", 1], [[-4,-32,-3,-24], "9a895e", 1]]],
			[[1,-31, 8,-31, 8,-24, 3,-22, 0,-26], INK, []], [[2.4,-29, 4.8,-27.8, 2.6,-26.6], EYES, []], [[7.6,-29, 5.8,-27.8, 7.4,-26.6], EYES, []]],
		"head_back": [[[-5,-20, -6,-29, -13,-34, -18,-31, -13,-38, -3,-38, 5,-36, 9,-29, 8,-20], "d8c795", [[[-13,-36,-4,-34], "9a895e", 1], [[1,-35,2,-23], "9a895e", 1]]]],
		"chest": [[[-13,-31, -10,-33, -5,-17, -9,-15], WOOD, []], [[-14,-36, -11,-36, -11,-31, -13,-30], "d14a3f", []], [[-10,-37, -8,-35, -9,-31, -11,-31], BONE, []],
			[[-6,-24, 6,-24, 7,-13, 8,-4, 2,-6, -3,-3, -7,-6, -6,-13], "c9b88c", [[[-5,-22,6,-12], WOOD, 1.6], [[-3,-12,-3,-6], "9a895e", 1]]]],
		"chest_back": [[[-6,-24, 6,-24, 7,-13, 8,-4, 2,-6, -3,-3, -7,-6, -6,-13], "c9b88c", [[[5,-22,-6,-12], WOOD, 1.6]]], [[-9,-31, -5,-33, 2,-13, -2,-11], WOOD, []], [[-11,-37, -8,-37, -7,-32, -9,-31], "d14a3f", []], [[-7,-38, -5,-37, -4,-32, -6,-32], BONE, []]]},
	# A ball with a head on it.
	&"bloated": {"skin": "9fb457", "sleeve": "9fb457", "leg": "74863c", "claws": false, "thick": 1.15, "shoulders": [[-9,-22], [10,-21]],
		"hands": [[[-17,-11], [18,-13]], [[-17,-26], [18,-20]], [[18,-16], [19,-22]], [[-17,-32], [18,-32]], [[14,-7], [18,-10]]],
		"head": [[[-3,-26, -4,-32, 1,-36, 7,-34, 8,-28, 6,-25, 1,-24], "b9cc6e", [[[2,-27,6.4,-27.6], INK, 1.4], [[0,-35,-1,-31], "4d5a26", 1.4], [[3,-35.6,3,-33], "4d5a26", 1.4]]], [[0.6,-31.4, 3,-30.4, 1,-29.2], "f4ff9a", []], [[7,-31.6, 5,-30.4, 6.6,-29.4], "f4ff9a", []]],
		"head_back": [[[-3,-25, -4,-32, 1,-36, 7,-34, 8,-28, 6,-24], "9fb457", [[[1,-35,1,-28], "4d5a26", 1.4], [[4,-34,4,-29], "4d5a26", 1.4]]]],
		"chest": [[[-9,-24, 0,-27, 9,-24, 15,-17, 15,-9, 9,-4, 0,-2, -9,-4, -15,-9, -15,-17], "b4c860", [[[-10,-18,-4,-22], "d9ea8c", 1.6], [[1,-23,2,-6], "6f7f34", 1.4], [[-1,-19,4,-19.6], INK, 0.9], [[-0.6,-14,4.4,-14.4], INK, 0.9], [[-0.4,-9,4.4,-9.4], INK, 0.9]]],
			[[-9,-13, -6,-15, -4,-12, -7,-10], "eaff7c", []], [[8,-17, 11,-18, 12,-14, 9,-13], "eaff7c", []], [[7,-9, 9,-10, 10,-8, 8,-7], "eaff7c", []]],
		"chest_back": [[[-9,-24, 0,-27, 9,-24, 15,-17, 15,-9, 9,-4, 0,-2, -9,-4, -15,-9, -15,-17], "a3b752", [[[0,-25,0,-6], BONE, 1.4], [[-9,-18,-4,-21], "d9ea8c", 1.6]]], [[-10,-12, -7,-14, -5,-11, -8,-9], "eaff7c", []], [[6,-13, 9,-14, 10,-10, 7,-9], "eaff7c", []]]},
	# A bell of a robe under a crooked, curling hood.
	&"hexer": {"skin": "b6a1d6", "sleeve": "7b4fb0", "leg": "5c3888", "claws": true, "wide_sleeves": true, "skirt": [13.0, "6b42a0", "472873"],
		"head": [[[-5,-31, -7,-36, -12,-37, -15,-33, -12,-32, -14,-28, -19,-31, -18,-38, -12,-42, -3,-41, 5,-35, 5,-30], "7b4fb0", [[[-14,-38,-6,-38,0,-34], "a57ddb", 1]]], [[-6,-21, -6,-29, -2,-36, 4,-36, 9,-29, 8,-21, 3,-19], "8f62c7", [[[-4,-30,-4,-23], "55337f", 1]]],
			[[0,-31, 7,-31, 8,-25, 4,-21, 0,-24], INK, []], [[1.6,-29.4, 4.2,-28, 1.8,-26.6], "ff9bf0", []], [[7.4,-29.4, 5.4,-28, 7,-26.6], "ff9bf0", []]],
		"head_back": [[[-5,-31, -7,-36, -12,-37, -15,-33, -12,-32, -14,-28, -19,-31, -18,-38, -12,-42, -3,-41, 5,-35, 5,-30], "7b4fb0", [[[-14,-38,-6,-38,0,-34], "a57ddb", 1]]], [[-6,-19, -7,-29, -3,-36, 4,-36, 10,-29, 9,-19], "7b4fb0", [[[1,-34,1,-22], "55337f", 1.2], [[-4,-31,-4,-23], "a57ddb", 1]]]],
		"chest": [[[-6,-24, 6,-24, 7,-17, 9,-9, -9,-9, -7,-17], "7b4fb0", [[[0,-22,0,-10], "55337f", 1.2]]], [[-3,-22, 4,-22, 1,-17], GOLD, []]],
		"chest_back": [[[-6,-24, 6,-24, 7,-17, 9,-9, -9,-9, -7,-17], "7b4fb0", [[[-3,-22,-4,-10], "55337f", 1.2], [[3,-22,4,-10], "55337f", 1.2]]]]},
	# A tall collar like a fan behind a bare skull. He carries a lantern of souls.
	&"warlock": {"skin": "e0e6d0", "sleeve": "7fae88", "leg": "5a8262", "claws": false, "wide_sleeves": true, "skirt": [8.0, "7fae88", "4f7a5b"], "holds": &"lantern",
		"hands": [[[-6,-12], [12,-16]], [[-13,-26], [12,-18]], [[15,-17], [14,-22]], [[-13,-30], [13,-27]], [[10,-8], [13,-13]]],
		"head": [[[-3,-22, -14,-31, -13,-38, -8,-36, -6,-42, -1,-38, 3,-43, 7,-38, 12,-41, 13,-34, 17,-31, 7,-22], "a9d6a8", [[[-2,-24,-10,-34], "5a8262", 1], [[1,-26,-3,-37], "5a8262", 1], [[4,-26,8,-38], "5a8262", 1], [[6,-24,13,-33], "5a8262", 1]]],
			[[-2,-31, 1,-34, 6,-34, 8,-30, 7,-26, 5,-22, 1,-22, -1,-26], BONE, [[[2,-24,6,-24], INK, 1]]], [[0,-30.4, 3,-30.4, 2.6,-27.6, 0.6,-27.6], INK, []], [[4.6,-30.4, 7.4,-30.4, 7,-27.6, 5,-27.6], INK, []]],
		"head_back": [[[-3,-20, -14,-31, -13,-38, -8,-36, -6,-42, -1,-38, 3,-43, 7,-38, 12,-41, 13,-34, 17,-31, 7,-20], "8fc191", [[[-1,-23,-10,-34], "5a8262", 1], [[1,-24,-3,-37], "5a8262", 1], [[3,-24,8,-38], "5a8262", 1], [[5,-23,13,-33], "5a8262", 1]]]],
		"chest": [[[-5,-24, 6,-24, 6,-15, 7,-9, -7,-9, -5,-15], "7fae88", [[[0,-22,0,-10], "4f7a5b", 1.2], [[-5,-14,6,-14], BONE, 1.2]]]],
		"chest_back": [[[-5,-24, 6,-24, 6,-15, 7,-9, -7,-9, -5,-15], "7fae88", [[[0,-22,0,-10], "4f7a5b", 1.2]]]]},
	# A ram's skull with horns wider than his shoulders.
	&"chanter": {"skin": "4fb0a4", "sleeve": "2f8f8a", "leg": "276d6c", "claws": true,
		"head": [[[-2,-33, -8,-38, -15,-37, -18,-31, -16,-25, -11,-24, -9,-28, -12,-29, -13,-32, -10,-34, -6,-31, -3,-28], "d8b56a", [[[-14,-35,-12,-33], "8a6a34", 1], [[-17,-30,-14,-30], "8a6a34", 1]]], [[7,-33, 12,-38, 18,-36, 20,-30, 18,-25, 13,-24, 12,-28, 15,-29, 15,-32, 12,-34, 9,-31, 7,-28], "d8b56a", [[[17,-34,15,-32], "8a6a34", 1], [[19,-29,16,-29.6], "8a6a34", 1]]],
			[[-3,-34, 8,-34, 9,-28, 6,-24, 5,-18, 1,-18, 0,-24, -4,-28], BONE, [[[1.6,-20,4.4,-20], INK, 1]]], [[-1.4,-30.6, 1.6,-29.4, -0.4,-27.4], "2ad6c0", []], [[7,-30.6, 4.4,-29.4, 6,-27.4], "2ad6c0", []]],
		"head_back": [[[-2,-33, -8,-38, -15,-37, -18,-31, -16,-25, -11,-24, -9,-28, -12,-29, -13,-32, -10,-34, -6,-31, -3,-28], "d8b56a", []], [[7,-33, 12,-38, 18,-36, 20,-30, 18,-25, 13,-24, 12,-28, 15,-29, 15,-32, 12,-34, 9,-31, 7,-28], "d8b56a", []], [[-3,-35, 8,-35, 9,-27, 5,-22, 0,-22, -4,-27], BONE, [[[2.5,-34,2.5,-25], "a89c7c", 1]]]],
		"chest": [[[-7,-24, 7,-24, 8,-16, 10,-5, 6,-8, 3,-3, 0,-8, -4,-3, -6,-8, -9,-5, -7,-16], "2f8f8a", [[[-6,-14,8,-14], GOLD, 1.8], [[-3,-12,-4,-7], "1c5c5c", 1], [[4,-12,5,-7], "1c5c5c", 1]]], [[-2,-22, 0,-24, 3,-22, 1,-18], BONE, []]],
		"chest_back": [[[-7,-24, 7,-24, 8,-16, 10,-5, 6,-8, 3,-3, 0,-8, -4,-3, -6,-8, -9,-5, -7,-16], "2f8f8a", [[[-6,-14,8,-14], GOLD, 1.8], [[0,-22,0,-15], "1c5c5c", 1.2]]]]},
	# As wide as a door: fur on square shoulders, a low helm.
	&"shield_bearer": {"skin": "8fa38f", "sleeve": "a3422f", "leg": "5b3a34", "claws": false, "thick": 1.35, "shoulders": [[-9,-21], [10,-21]], "hips": [[-5,-11], [6,-11]],
		"head": [[[-6,-32, -11,-36, -10,-29, -5,-28], BONE, []], [[8,-32, 13,-36, 12,-29, 8,-28], BONE, []], [[-6,-22, -6,-31, -2,-35, 5,-35, 9,-31, 9,-22, 5,-23, 4,-20, 0,-20, -1,-23], IRON, [[[1.5,-34,2,-26], "5f6b7a", 1.4], [[-4,-30,-4,-25], "d5dde6", 1]]],
			[[-1,-29, 8,-29, 8,-26, -1,-26], INK, []], [[0.4,-28.4, 3,-27.6, 0.8,-26.6], EYES, []], [[7.4,-28.4, 5.2,-27.6, 7,-26.6], EYES, []]],
		"head_back": [[[-6,-32, -11,-36, -10,-29, -5,-28], BONE, []], [[8,-32, 13,-36, 12,-29, 8,-28], BONE, []], [[-6,-21, -6,-31, -2,-35, 5,-35, 9,-31, 9,-21], IRON, [[[1.5,-34,1.5,-22], "5f6b7a", 1.4], [[-4,-30,-4,-25], "d5dde6", 1]]]],
		"chest": [[[-8,-22, 9,-22, 9,-12, 10,-4, 4,-6, 1,-3, -3,-6, -8,-4, -7,-12], "a3422f", [[[-7,-12,9,-12], WOOD, 2.2], [[1,-20,1,-13], "6d261d", 1.2]]], [[-13,-19, -14,-24, -9,-27, 0,-24, 10,-27, 15,-24, 14,-19, 9,-20, 6,-17, 1,-20, -4,-17, -8,-20], "a58a68", [[[-10,-24,-9,-21], "6f583e", 1], [[-3,-22,-3,-19], "6f583e", 1], [[6,-22,6,-19], "6f583e", 1], [[11,-24,11,-21], "6f583e", 1]]]],
		"chest_back": [[[-8,-22, 9,-22, 9,-12, 10,-4, 4,-6, 1,-3, -3,-6, -8,-4, -7,-12], "a3422f", [[[-7,-12,9,-12], WOOD, 2.2]]], [[-13,-19, -14,-24, -9,-27, 0,-25, 10,-27, 15,-24, 14,-19, 9,-20, 6,-14, 1,-18, -4,-14, -8,-20], "a58a68", [[[-9,-24,-8,-21], "6f583e", 1], [[-2,-22,-2,-18], "6f583e", 1], [[4,-22,4,-18], "6f583e", 1], [[11,-24,11,-21], "6f583e", 1]]]]},
	# Burnt black, with his hair on fire.
	&"muspel": {"skin": "4a3036", "sleeve": "4a3036", "leg": "3d282e", "claws": true, "thick": 1.1, "cracks": "ff8a2a",
		"head": [[[-6,-22, -9,-30, -7,-35, -9,-41, -3,-37, -1,-43, 3,-38, 8,-42, 8,-35, 11,-31, 8,-23], "ff6a1f", []], [[-3,-28, -3,-34, 0,-38, 2,-34, 6,-37, 6,-32, 8,-28], "ffd257", []],
			[[-3,-21, -4,-28, 0,-31, 7,-31, 9,-27, 7,-21, 3,-20], "573840", [[[2,-23,7,-24], "ffd257", 1.2], [[-2,-28,0,-24], "ff8a2a", 0.9]]], [[1,-29, 4,-27.6, 1.4,-26.4], "fff0a8", []], [[8,-29, 5.6,-27.6, 7.6,-26.4], "fff0a8", []]],
		"head_back": [[[-6,-19, -9,-30, -7,-35, -9,-41, -3,-37, -1,-43, 3,-38, 8,-42, 8,-35, 11,-31, 8,-19, 4,-23, 1,-17, -2,-22], "ff6a1f", []], [[-3,-24, -3,-34, 0,-38, 2,-34, 6,-37, 6,-30, 5,-25, 1,-21], "ffd257", []]],
		"chest": [[[-7,-24, 7,-24, 9,-19, 6,-11, -6,-11, -8,-19], "573840", [[[-4,-22,-1,-18,-3,-13], "ff8a2a", 1.3], [[4,-22,3,-17,6,-14], "ff8a2a", 1.1]]], [[-7,-13, 7,-13, 8,-4, 4,-7, 1,-3, -3,-7, -7,-4], "9a3a22", [[[-6,-12,7,-12], GOLD, 1.4]]]],
		"chest_back": [[[-7,-24, 7,-24, 9,-19, 6,-11, -6,-11, -8,-19], "573840", [[[0,-22,1,-18,-1,-13], "ff8a2a", 1.3], [[-5,-20,-3,-16], "ff8a2a", 1]]], [[-7,-13, 7,-13, 8,-4, 4,-7, 1,-3, -3,-7, -7,-4], "9a3a22", [[[-6,-12,7,-12], GOLD, 1.4]]]]},
	# The Jarl: a crown, a mantle of fur, a cloak to the floor and an axe as long as he is.
	&"jarl": {"tall": true, "skin": "86a596", "sleeve": "5c6478", "leg": "474d5e", "claws": false, "thick": 1.35, "shoulders": [[-8,-26], [9,-26]], "hips": [[-4,-13], [5,-13]], "holds": &"axe",
		"hands": [[[-9,-12], [13,-17]], [[-13,-31], [11,-20]], [[13,-19], [14,-24]], [[-3,-37], [6,-39]], [[11,-9], [15,-12]]],
		"head": [[[-6,-37, -8,-46, -4,-42, -2,-48, 1,-43, 4,-49, 6,-43, 10,-47, 9,-37], GOLD, [[[-5,-39,8,-39], "a87420", 1]]], [[-6,-26, -7,-36, -4,-39, 7,-39, 10,-36, 9,-27], "5b6272", []],
			[[-2,-36, 8,-36, 9,-31, 7,-28, 0,-28, -3,-31], "a3c2ae", []], [[-3,-31, 2,-30, 9,-31, 8,-25, 5,-18, 3,-23, 1,-17, -1,-23, -4,-21], "d9d4c4", [[[1,-28,1,-22], "9b958a", 0.8], [[5,-28,4.6,-23], "9b958a", 0.8]]], [[-0.6,-34.6, 3,-33, 0,-31.6], "ffb03a", []], [[8.4,-34.6, 5.4,-33, 8,-31.6], "ffb03a", []]],
		"head_back": [[[-6,-37, -8,-46, -4,-42, -2,-48, 1,-43, 4,-49, 6,-43, 10,-47, 9,-37], GOLD, [[[-5,-39,8,-39], "a87420", 1]]], [[-6,-25, -7,-36, -4,-39, 7,-39, 10,-36, 9,-24, 5,-20, 1,-24, -3,-20], "d9d4c4", [[[0,-37,0,-26], "9b958a", 0.8], [[4,-37,5,-26], "9b958a", 0.8]]]],
		"chest": [[[-10,-28, -13,-14, -16,-2, -10,-4, -6,-1, -5,-14], "b3202f", [[[-10,-20,-12,-6], "74121f", 1.2]]], [[8,-28, 12,-14, 14,-3, 10,-5, 7,-2, 6,-14], "8f1826", []], [[-7,-28, 8,-28, 8,-14, 9,-6, 4,-8, 1,-5, -3,-8, -7,-6, -6,-14], "5c6478", [[[-6,-14,8,-14], WOOD, 2], [[-4,-24,6,-24], "8b94a8", 1], [[-4,-20,6,-20], "8b94a8", 1]]],
			[[-13,-23, -14,-28, -8,-31, 0,-28, 9,-31, 15,-28, 14,-23, 9,-25, 5,-21, 1,-25, -4,-21, -8,-25], "d6c6a4", [[[-10,-28,-9,-25], "93825f", 0.9], [[-4,-27,-4,-23], "93825f", 0.9], [[5,-27,5,-23], "93825f", 0.9], [[11,-28,11,-25], "93825f", 0.9]]]],
		"chest_back": [[[-10,-28, 11,-28, 14,-14, 17,-2, 11,-5, 7,-1, 2,-5, -3,-1, -8,-5, -15,-2, -13,-14], "b3202f", [[[-6,-22,-9,-7], "74121f", 1.2], [[0,-22,0,-7], "74121f", 1.2], [[6,-22,9,-7], "74121f", 1.2]]], [[-13,-23, -14,-28, -8,-31, 0,-29, 9,-31, 15,-28, 14,-23, 9,-25, 5,-19, 1,-24, -4,-19, -8,-25], "d6c6a4", [[[-10,-28,-9,-25], "93825f", 0.9], [[-3,-27,-3,-22], "93825f", 0.9], [[4,-27,4,-22], "93825f", 0.9], [[11,-28,11,-25], "93825f", 0.9]]]]},
	# Gullveig: antlers, a hood without a face, a robe that spreads, a staff.
	&"seer": {"tall": true, "skin": "c9b2e2", "sleeve": "6a3fa8", "leg": "4b2b80", "claws": true, "wide_sleeves": true, "skirt": [14.0, "5b3596", "3b2068"], "holds": &"staff",
		"hands": [[[-8,-15], [13,-18]], [[-13,-32], [11,-22]], [[10,-20], [15,-22]], [[-4,-38], [9,-39]], [[10,-12], [15,-15]]],
		"head": [[[-3,-37, -8,-43, -15,-45, -9,-45, -12,-51, -6,-46, -4,-52, -3,-45, 0,-39], BONE, []], [[5,-37, 10,-43, 17,-45, 11,-45, 14,-51, 8,-46, 6,-52, 5,-45, 2,-39], BONE, []], [[-7,-22, -8,-33, -4,-40, 1,-42, 6,-40, 10,-33, 9,-23, 4,-20], "7d4fc0", [[[-5,-34,-5,-25], "a67fe0", 1]]], [[-2,-35, 1,-38, 6,-37, 8,-33, 8,-27, 4,-23, -1,-26], INK, []], [[-0.4,-33, 3,-31.4, 0.2,-29.8], "ffa84a", []], [[7.6,-33, 5,-31.4, 7.2,-29.8], "ffa84a", []]],
		"head_back": [[[-3,-37, -8,-43, -15,-45, -9,-45, -12,-51, -6,-46, -4,-52, -3,-45, 0,-39], BONE, []], [[5,-37, 10,-43, 17,-45, 11,-45, 14,-51, 8,-46, 6,-52, 5,-45, 2,-39], BONE, []], [[-7,-21, -8,-33, -4,-40, 1,-42, 6,-40, 10,-33, 9,-21, 1,-17], "7d4fc0", [[[1,-40,1,-22], "4b2b80", 1.2], [[-5,-34,-5,-25], "a67fe0", 1]]]],
		"chest": [[[-7,-27, 8,-27, 9,-18, 11,-10, -10,-10, -8,-18], "6a3fa8", [[[0,-24,0,-11], "3b2068", 1.2]]], [[-5,-26, 1,-21, 7,-26, 6,-22, 1,-16, -4,-22], GOLD, []]],
		"chest_back": [[[-7,-27, 8,-27, 9,-18, 11,-10, -10,-10, -8,-18], "6a3fa8", [[[-3,-24,-4,-11], "3b2068", 1.2], [[3,-24,4,-11], "3b2068", 1.2]]]]},
	# Hel: half her face alive and half a skull, under a crown of tall spikes and hair to her waist.
	&"hel": {"tall": true, "skin": "d5e6ee", "sleeve": "356a80", "leg": "16303e", "claws": true, "wide_sleeves": true, "skirt": [17.0, "2f6278", "173340"], "holds": &"staff",
		"hands": [[[-8,-15], [13,-18]], [[-13,-32], [11,-22]], [[10,-20], [15,-22]], [[-4,-38], [9,-39]], [[10,-12], [15,-15]]],
		"head": [[[-5,-35, -11,-44, -6,-42, -6,-51, -2,-43, 1,-53, 4,-43, 8,-51, 8,-42, 13,-44, 8,-35], "8fd6ee", [[[-3,-38,6,-38], "3c7f99", 1.2]]], [[-6,-37, 1,-40, 8,-37, 11,-28, 10,-15, 7,-20, 5,-14, -2,-14, -5,-20, -9,-13, -9,-27], "27303c", [[[-6,-34,-7,-20], "54677a", 1], [[8,-33,8.6,-22], "54677a", 1]]],
			[[-3,-35, 2,-36, 2,-23, -1,-25, -3,-30], "f2f6f4", []], [[2,-36, 7,-35, 7,-30, 5,-25, 2,-23], "33434f", []], [[-1.6,-32.6, 1.2,-31.4, -1.2,-30], INK, []], [[6.4,-33, 3.4,-31.4, 6,-30], "9df2ff", []]],
		"head_back": [[[-5,-35, -11,-44, -6,-42, -6,-51, -2,-43, 1,-53, 4,-43, 8,-51, 8,-42, 13,-44, 8,-35], "8fd6ee", [[[-3,-38,6,-38], "3c7f99", 1.2]]], [[-6,-37, 1,-40, 8,-37, 11,-28, 11,-12, 7,-16, 4,-9, 0,-15, -4,-9, -6,-16, -10,-11, -9,-27], "27303c", [[[-4,-34,-5,-18], "54677a", 1], [[1,-36,1,-18], "54677a", 1], [[6,-34,7,-20], "54677a", 1]]]],
		"chest": [[[-7,-27, 8,-27, 8,-18, 12,-10, -11,-10, -7,-18], "356a80", [[[0,-24,0,-11], "12232f", 1.2]]], [[-3,-24, 4,-24, 3,-14, 0,-12, -2,-14], BONE, [[[-1.6,-21,3,-21], INK, 0.8], [[-1.4,-18,2.6,-18], INK, 0.8]]]],
		"chest_back": [[[-7,-27, 8,-27, 8,-18, 12,-10, -11,-10, -7,-18], "356a80", [[[-3,-24,-4,-11], "12232f", 1.2], [[4,-24,5,-11], "12232f", 1.2]]]]},
}


func _cut_all() -> void:
	var marker := Shader.new()
	marker.code = MARKER
	var wanted := OS.get_cmdline_user_args()
	for kind: StringName in kinds:
		if wanted.is_empty() or wanted.has(String(kind)):
			await _cut_dead(kind, marker)
	if wanted.is_empty() or wanted.has("arms"):
		await _cut_arms(marker)
	if wanted.is_empty() or wanted.has("beasts"):
		await _cut_beasts(marker)
	quit()


## Draws a picture `size` large with `paint`, goes over it with the marker, and keeps it.
func _keep(path: String, size: Vector2i, marker: Shader, paint: Callable, across := 1, down := 1) -> void:
	var drawn := await _picture(size, paint, null)
	var held := ImageTexture.create_from_image(drawn)
	var made := await _picture(size, func(on: Node2D) -> void: on.draw_texture(held, Vector2.ZERO), marker)
	var frame := Vector2i(size.x / across, size.y / down)
	for x: int in size.x:
		for y: int in size.y:
			if made.get_pixel(x, y).a > 0.02 and (x % frame.x in [0, frame.x - 1] or y % frame.y == 0):
				push_error("%s: frame %d, row %d runs over its edge" % [path, x / frame.x, y / frame.y])
				x = (x / frame.x + 1) * frame.x
				break
	made.save_png(DEAD_FOLDER + path)
	print("cut ", path, " ", size)


func _picture(size: Vector2i, paint: Callable, shader: Shader) -> Image:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var on := Node2D.new()
	on.draw.connect(paint.bind(on))
	if shader != null:
		on.material = ShaderMaterial.new()
		(on.material as ShaderMaterial).shader = shader
	view.add_child(on)
	root.add_child(view)
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var image := view.get_texture().get_image()
	view.queue_free()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _cut_dead(kind: StringName, marker: Shader) -> void:
	var look: Dictionary = kinds[kind]
	var dots := TALL_DOTS if look.has("tall") else DOTS
	var fine := TALL_FINE if look.has("tall") else FINE
	var side := dots * fine
	await _keep("%s_frames.png" % kind, Vector2i(side * 10, side * 3), marker, func(on: Node2D) -> void:
		for column: int in 10:
			var pose := column % 5
			var behind := column >= 5
			for row: int in 3:
				_dice.seed = hash("%s %d" % [kind, row])
				_feet = Vector2((column + 0.5) * side, (row + 1) * side - fine)
				_fine = fine
				[_head, _chest, _legs][row].call(on, look, pose, behind), 10, 3)


## Where on the picture the figure's feet stand, and how many pixels go to one of his dots.
var _feet := Vector2.ZERO
var _fine := FINE


func _shape(on: Node2D, corners: PackedVector2Array, color: Color, strokes: Array = [], ink := 0.75) -> void:
	var cut := PackedVector2Array()
	for i: int in corners.size():
		var next := corners[(i + 1) % corners.size()]
		var snips := maxi(1, int(corners[i].distance_to(next) / 7.0))
		for snip: int in snips:
			cut.append(_feet + (corners[i].lerp(next, float(snip) / snips) + Vector2(_dice.randf_range(-0.22, 0.22), _dice.randf_range(-0.22, 0.22))) * _fine)
	if Geometry2D.triangulate_polygon(cut).is_empty():
		push_error("a shape crosses itself: %s" % corners)
		return
	on.draw_colored_polygon(cut, color)
	if ink > 0.0:
		var ring := cut.duplicate()
		ring.append(cut[0])
		ring.append(cut[1])
		on.draw_polyline(ring, Color(INK), ink * _fine, true)
	for stroke: Array in strokes:
		var line := PackedVector2Array()
		for at: Vector2 in _points(stroke[0]):
			line.append(_feet + at * _fine)
		on.draw_polyline(line, Color(stroke[1]), float(stroke[2]) * _fine, true)


func _shapes(on: Node2D, parts: Array, by: Vector2) -> void:
	for part: Array in parts:
		var corners := _points(part[0])
		for i: int in corners.size():
			corners[i] += by
		var strokes := []
		for stroke: Array in part[2]:
			var moved := []
			for i: int in stroke[0].size():
				moved.append(float(stroke[0][i]) + (by.x if i % 2 == 0 else by.y))
			strokes.append([moved, stroke[1], stroke[2]])
		# Eyes glow: no ink around what is that small.
		var box := Rect2(corners[0], Vector2.ZERO)
		for at: Vector2 in corners:
			box = box.expand(at)
		_shape(on, corners, Color(part[1]), strokes, 0.0 if box.size.x < 4.0 and box.size.y < 4.0 else 0.75)


func _head(on: Node2D, look: Dictionary, pose: int, behind: bool) -> void:
	_shapes(on, look["head_back" if behind else "head"], NODS[pose])


func _chest(on: Node2D, look: Dictionary, pose: int, behind: bool) -> void:
	var places: Array = look.get("shoulders", [[-6,-22], [6,-22]])
	var hands: Array = look.get("hands", HANDS)[pose]
	var held: StringName = look.get("holds", &"")
	var lean := NODS[pose] * 0.5
	var near := [Vector2(places[0][0], places[0][1]) + lean, Vector2(hands[0][0], hands[0][1])]
	var far := [Vector2(places[1][0], places[1][1]) + lean, Vector2(hands[1][0], hands[1][1])]
	# Seen from behind, the arm that was near is the far one.
	var first := near if behind else far
	var last := far if behind else near
	_arm(on, look, first[0], first[1], true)
	_shapes(on, look["chest_back" if behind else "chest"], lean * 0.6)
	if held != &"":
		_held(on, held, pose, far[1])
	_arm(on, look, last[0], last[1], false)


## An arm: two tapered pieces with a bent elbow, and a hand or claws at the end.
func _arm(on: Node2D, look: Dictionary, from: Vector2, to: Vector2, is_far: bool) -> void:
	var thick: float = look.get("thick", 1.0)
	var sleeve := Color(look["sleeve"])
	var skin := Color(look["skin"])
	if is_far:
		sleeve = sleeve.darkened(0.25)
		skin = skin.darkened(0.2)
	var elbow := _joint(from, to, maxf(6.6, from.distance_to(to) / 2.0 + 0.5), 1.0 if to.x < from.x else -1.0)
	var wide: bool = look.has("wide_sleeves")
	_limb(on, from, elbow, 2.6 * thick, 2.1 * thick, sleeve)
	_limb(on, elbow, to, 2.0 * thick, (3.6 if wide else 1.6) * thick, sleeve if wide else skin)
	if look.has("cracks"):
		on.draw_line(_feet + from.lerp(elbow, 0.3) * _fine, _feet + elbow * _fine, Color(look["cracks"]), 1.1 * _fine, true)
	var way := elbow.direction_to(to)
	if look["claws"]:
		for spread: float in [-0.55, 0.0, 0.55]:
			var tip := to + way.rotated(spread) * 5.0
			var side := way.rotated(spread + PI / 2.0) * 0.85
			_shape(on, PackedVector2Array([to + side, tip, to - side]), Color(BONE), [], 0.5)
	_shape(on, _ball(to, 2.0 * thick), skin, [], 0.6)


func _legs(on: Node2D, look: Dictionary, pose: int, behind: bool) -> void:
	var hips: Array = look.get("hips", [[-3,-12], [3,-12]])
	var thick: float = look.get("thick", 1.0)
	var feet: Array = FEET[pose]
	var skin := Color(look["leg"])
	for i: int in [1, 0]:
		if behind:
			i = 1 - i
		var hip := Vector2(hips[i][0], hips[i][1])
		var foot := Vector2(feet[i][0], feet[i][1])
		var color := skin.darkened(0.22) if i == (0 if behind else 1) else skin
		var ankle := foot + Vector2(-0.5, -2.0)
		var knee := _joint(hip, ankle, 6.4 * (absf(hip.y) / 12.0), -1.0)
		_limb(on, hip, knee, 2.7 * thick, 2.2 * thick, color)
		_limb(on, knee, ankle, 2.1 * thick, 1.6 * thick, color)
		if look.has("cracks"):
			on.draw_line(_feet + knee * _fine, _feet + ankle * _fine, Color(look["cracks"]), 1.1 * _fine, true)
		_shape(on, PackedVector2Array([ankle + Vector2(-1.8, -0.6), ankle + Vector2(1.4, -0.8), foot + Vector2(4.4, -0.9), foot + Vector2(4.6, 0.6), foot + Vector2(-2.4, 0.6)]), color.darkened(0.15), [], 0.6)
	if not look.has("skirt"):
		return
	# The hem goes from side to side with his steps.
	var spread: float = look["skirt"][0]
	var sway: float = [0.0, 2.2, 0.8, -2.2, -0.8][pose]
	var hem := PackedVector2Array([Vector2(-6, -15), Vector2(7, -15)])
	for i: int in 9:
		var share := i / 8.0
		hem.append(Vector2(lerpf(spread, -spread, share) + sway * (1.0 - absf(share - 0.5)), -0.6 if i % 2 == 0 else -3.6))
	var folds := []
	for at: float in [-0.5, 0.0, 0.5]:
		folds.append([[at * 9.0, -13.0, at * spread * 1.2 + sway, -4.5], look["skirt"][2], 1.1])
	_shape(on, hem, Color(look["skirt"][1]), folds)


func _held(on: Node2D, thing: StringName, pose: int, hand: Vector2) -> void:
	match thing:
		&"lantern":
			_limb(on, hand + Vector2(-1, 9), hand + Vector2(1, -13), 0.8, 0.8, Color(WOOD))
			var hook := hand + Vector2(4.5, -9)
			on.draw_polyline(PackedVector2Array([_feet + (hand + Vector2(1, -13)) * _fine, _feet + (hand + Vector2(4.5, -13)) * _fine, _feet + hook * _fine]), Color(INK), 1.1 * _fine, true)
			_shape(on, PackedVector2Array([hook + Vector2(-2.4, 0), hook + Vector2(2.4, 0), hook + Vector2(3, 6), hook + Vector2(0, 8), hook + Vector2(-3, 6)]), Color("d8ffce"))
		&"bow":
			# Bent as he draws, and the string at his cheek.
			var drawn := pose == Draugr.Pose.COIL
			var tip := Vector2(-3.5 if drawn else -1.5, 13.0)
			var bend := PackedVector2Array()
			for i: int in 9:
				var share := i / 4.0 - 1.0
				bend.append(_feet + (hand + Vector2(tip.x * share * share + 1.5 * (1.0 - share * share), tip.y * share)) * _fine)
			on.draw_polyline(bend, Color(INK), 3.0 * _fine, true)
			on.draw_polyline(bend, Color("d08a45"), 1.6 * _fine, true)
			var cheek := Vector2(1, -22) if drawn else hand + Vector2(tip.x, 0)
			on.draw_polyline(PackedVector2Array([bend[0], _feet + cheek * _fine, bend[8]]), Color(BONE), 0.6 * _fine, true)
			if drawn:
				on.draw_line(_feet + cheek * _fine, _feet + (hand + Vector2(6, 0)) * _fine, Color(INK), 1.8 * _fine, true)
				on.draw_line(_feet + cheek * _fine, _feet + (hand + Vector2(5.4, 0)) * _fine, Color(BONE), 0.8 * _fine, true)
		&"axe":
			# Thrown: his hands are empty.
			if pose == Draugr.Pose.CLAW:
				return
			var ends: Array = [[Vector2(14, -2), Vector2(14, -38)], [Vector2(-9, -20), Vector2(-17, -46)], [], [Vector2(12, -28), Vector2(-9, -45)], [Vector2(0, -17), Vector2(19, -12)]][pose]
			_axe(on, ends[0], ends[1], 1.0)
		&"staff":
			var ends: Array = [[Vector2(14, -1), Vector2(14, -41)], [Vector2(-9, -16), Vector2(-17, -43)], [Vector2(0, -21), Vector2(23, -23)], [Vector2(14, -26), Vector2(-6, -48)], [Vector2(3, -14), Vector2(23, -8)]][pose]
			_limb(on, ends[0], ends[1], 1.0, 1.0, Color(WOOD))
			_shape(on, _ball(ends[1], 3.4), Color("f0c8ff"), [], 0.75)
			_shape(on, _ball(ends[1] + Vector2(-0.7, -0.7), 1.5), Color("ffffff"), [], 0.0)


## A bearded axe: `foot` is the end of its handle, its head sits at `top`.
func _axe(on: Node2D, foot: Vector2, top: Vector2, size: float) -> void:
	_limb(on, foot, top, 1.1 * size, 1.1 * size, Color(WOOD))
	var up := foot.direction_to(top)
	var out := up.rotated(PI / 2.0)
	var at := top - up * 4.0 * size
	var on_axe := func(along: float, aside: float) -> Vector2: return at + (up * along + out * aside) * size
	_shape(on, PackedVector2Array([on_axe.call(2.4, -1.4), on_axe.call(2.2, 1.4), on_axe.call(5.0, 5.0), on_axe.call(4.6, 8.0), on_axe.call(0.0, 9.0), on_axe.call(-7.0, 7.2), on_axe.call(-3.0, 3.6), on_axe.call(-2.4, 1.4), on_axe.call(-2.4, -1.4)]), Color("c3ced9"))
	_shape(on, PackedVector2Array([on_axe.call(4.4, 7.0), on_axe.call(0.0, 7.8), on_axe.call(-5.6, 6.6), on_axe.call(0.0, 6.0)]), Color("f3f8fc"), [], 0.0)


func _ball(middle: Vector2, reach: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in 9:
		made.append(middle + Vector2.from_angle(TAU * i / 9.0) * reach)
	return made


func _limb(on: Node2D, from: Vector2, to: Vector2, wide: float, narrow: float, color: Color) -> void:
	var way := from.direction_to(to)
	var side := way.rotated(PI / 2.0)
	_shape(on, PackedVector2Array([from - way * wide * 0.5 + side * wide * 0.7, from - way * wide * 0.5 - side * wide * 0.7, from - side * wide, to - side * narrow, to + way * narrow * 0.5, to + side * narrow, from + side * wide]), color)


## Where the joint of a limb is whose two halves are `half` long, bent to the side `bend` says.
func _joint(from: Vector2, to: Vector2, half: float, bend: float) -> Vector2:
	var middle := (from + to) / 2.0
	var reach := from.distance_to(to) / 2.0
	return middle + from.direction_to(to).rotated(PI / 2.0) * bend * sqrt(maxf(1.0, half * half - reach * reach))


## What they carry apart from their bodies: a spear, a burning sword that flickers, the axe in flight and a shield.
func _cut_arms(marker: Shader) -> void:
	var side := DOTS * FINE
	await _keep("spear.png", Vector2i(side, side), marker, func(on: Node2D) -> void:
		_begin(Vector2(side, side) / 2.0, FINE, "spear")
		_limb(on, Vector2(-19, 0), Vector2(12, 0), 0.95, 0.95, Color(WOOD))
		_shape(on, PackedVector2Array([Vector2(8, -1.6), Vector2(11, -1.6), Vector2(11, 1.6), Vector2(8, 1.6)]), Color("c8443c"), [], 0.5)
		_shape(on, PackedVector2Array([Vector2(11, -1.2), Vector2(14, -3), Vector2(20.4, 0), Vector2(14, 3), Vector2(11, 1.2)]), Color("d5dde6"), [[[12, 0, 18, 0], "7f8c9a", 0.7]]))
	await _keep("muspel_sword.png", Vector2i(side * 2, side), marker, func(on: Node2D) -> void:
		for frame: int in 2:
			_begin(Vector2((frame + 0.5) * side, side / 2.0), FINE, "sword %d" % frame)
			var flames := PackedVector2Array([Vector2(-8, 1.8)])
			for i: int in 7:
				flames.append(Vector2(-7 + i * 3.8, -2.2 - (2.6 if (i + frame) % 2 == 0 else 0.4) * (1.0 - i / 9.0)))
			flames.append(Vector2(20, -0.6 + frame))
			for i: int in 6:
				flames.append(Vector2(15 - i * 3.8, 2.2 + (2.2 if (i + frame) % 2 == 0 else 0.4)))
			_shape(on, flames, Color("ff6a1f"))
			_shape(on, PackedVector2Array([Vector2(-8, -1.7), Vector2(12, -1.5), Vector2(17, 0), Vector2(12, 1.5), Vector2(-8, 1.7)]), Color("ffe48a"), [], 0.0)
			_shape(on, PackedVector2Array([Vector2(-10, -4), Vector2(-7.6, -4), Vector2(-7.6, 4), Vector2(-10, 4)]), Color(GOLD), [], 0.6)
			_limb(on, Vector2(-15, 0), Vector2(-10, 0), 1.1, 1.1, Color("573840")))
	await _keep("jarl_axe.png", Vector2i(TALL_DOTS * TALL_FINE, TALL_DOTS * TALL_FINE), marker, func(on: Node2D) -> void:
		_begin(Vector2.ONE * TALL_DOTS * TALL_FINE / 2.0, TALL_FINE, "axe")
		_axe(on, Vector2(0, 21), Vector2(0, -21), 1.25))
	await _keep("shield.png", Vector2i(192, 192), marker, func(on: Node2D) -> void:
		_begin(Vector2(96, 96), 5, "shield")
		var rim := PackedVector2Array()
		var wood := PackedVector2Array()
		for i: int in 14:
			rim.append(Vector2.from_angle(TAU * i / 14.0) * 17.6)
			wood.append(Vector2.from_angle(TAU * i / 14.0) * 14.6)
		_shape(on, rim, Color(IRON))
		_shape(on, wood, Color("a3422f"), [[[-7, -12, -7, 12], "6d261d", 1.0], [[7, -12, 7, 12], "6d261d", 1.0]])
		_shape(on, PackedVector2Array([Vector2(-2.6, -14), Vector2(2.6, -14), Vector2(2.6, 14), Vector2(-2.6, 14)]), Color(BONE), [], 0.5)
		_shape(on, PackedVector2Array([Vector2(-14, -2.6), Vector2(14, -2.6), Vector2(14, 2.6), Vector2(-14, 2.6)]), Color(BONE), [], 0.5)
		_shape(on, _ball(Vector2.ZERO, 5.4), Color("d5dde6"))
		_shape(on, _ball(Vector2(-1.4, -1.4), 1.8), Color("ffffff"), [], 0.0))


func _begin(middle: Vector2, fine: int, seed_words: String) -> void:
	_feet = middle
	_fine = fine
	_dice.seed = hash(seed_words)


## A barrow wolf and Garm, from the side, looking right: one row in the order of Wolf.Frame. How far the body is lowered,
## how far the head on top of that, the slope of the back, then the feet: far and near behind, far and near in front.
const BEAST := Vector2i(60, 42)
const BEAST_POSES: Array[Array] = [
	[0.0, 0.0, 0.0, [[-10,0], [-14,0], [11,0], [7,0]]],
	[-1.0, 1.0, 0.07, [[1,-1], [-3,0], [5,-2], [1,-3]]],
	[-1.0, 0.0, -0.1, [[-12,0], [-16,0], [15,-5], [11,-4]]],
	[-3.0, 0.0, 0.0, [[-19,-5], [-21,-7], [18,-6], [15,-4]]],
	[0.0, 1.0, 0.1, [[-14,-4], [-17,-5], [13,0], [9,0]]],
	[5.0, 2.0, 0.1, [[-11,0], [-15,0], [15,0], [11,0]]],
	[-3.0, -1.0, -0.14, [[-20,-3], [-22,-5], [19,-9], [16,-6]]],
]
const BEASTS := {
	&"wolf": {"fine": 4, "fur": "7f8798", "dark": "566070", "mane": "a9b2c2", "eye": "8dffd8"},
	&"garm": {"fine": 6, "fur": "3a2b3a", "dark": "281d2a", "mane": "5a3d4c", "eye": "ff7a3a"},
}


func _cut_beasts(marker: Shader) -> void:
	for kind: StringName in BEASTS:
		var look: Dictionary = BEASTS[kind]
		var fine: int = look["fine"]
		await _keep("%s_frames.png" % kind, Vector2i(BEAST.x * 7, BEAST.y) * fine, marker, func(on: Node2D) -> void:
			for frame: int in 7:
				# Wolf's sprites stand with their feet two dots over the bottom of the frame.
				_begin(Vector2((frame + 0.5) * BEAST.x - 2.0, BEAST.y - 2.0) * fine, fine, String(kind))
				_beast(on, look, BEAST_POSES[frame], frame == 6, kind == &"garm"), 7)


func _beast(on: Node2D, look: Dictionary, pose: Array, bites: bool, is_garm: bool) -> void:
	var down: float = pose[0]
	var tilt: float = pose[2]
	var fur := Color(look["fur"])
	var dark := Color(look["dark"])
	var mane := Color(look["mane"])
	var at := func(x: float, y: float) -> Vector2: return Vector2(0, -14.0 + down) + Vector2(x, y).rotated(tilt)
	var nod := Vector2(0, pose[1])
	var feet: Array = pose[3]
	var legs := func(i: int, from: Vector2, bend: float, color: Color) -> void:
		var foot := Vector2(feet[i][0], feet[i][1])
		var knee := _joint(from, foot + Vector2(-0.6, -1.4), 7.4, bend)
		_limb(on, from, knee, 3.2, 1.9, color)
		_limb(on, knee, foot + Vector2(-0.6, -1.4), 1.7, 1.2, color)
		_shape(on, PackedVector2Array([foot + Vector2(-2, -2), foot + Vector2(1, -2.2), foot + Vector2(3.4, -0.4), foot + Vector2(3.2, 0.4), foot + Vector2(-2, 0.4)]), color, [], 0.55)
	legs.call(0, at.call(-9, 1), -1.0, dark)
	legs.call(2, at.call(8, 1), 1.0, dark)
	# Tail, body with its raised hackles, ribs.
	_shape(on, PackedVector2Array([at.call(-11, -3), at.call(-18, -6), at.call(-23, -3 if bites else -9), at.call(-19, -2), at.call(-12, 2)]), dark)
	var back := PackedVector2Array([at.call(-13, 2), at.call(-13, -4)])
	for i: int in 6:
		back.append(at.call(-10.0 + i * 3.6, -5.0 - i * 0.5))
		back.append(at.call(-9.4 + i * 3.6, (-8.4 if is_garm else -7.0) - i * 0.7))
	back.append_array(PackedVector2Array([at.call(13, -6), at.call(14, 0), at.call(10, 5), at.call(2, 4.4), at.call(-6, 1.6), at.call(-10, 4)]))
	_shape(on, back, fur)
	for i: int in 3:
		on.draw_polyline(PackedVector2Array([_feet + at.call(-2.0 + i * 3.2, -2.4) * _fine, _feet + at.call(-1.2 + i * 3.2, 2.6) * _fine]), Color(BONE), 1.1 * _fine, true)
	legs.call(1, at.call(-9, 1), -1.0, fur)
	legs.call(3, at.call(8, 1), 1.0, fur)
	# The mane hides where the neck is pinned on.
	_shape(on, PackedVector2Array([at.call(5, -6), at.call(7, -11), at.call(11, -13), at.call(16, -11) + nod, at.call(16, -4) + nod, at.call(13, 1), at.call(12, 6), at.call(9, 2), at.call(7, 5), at.call(5, 0)]), mane)
	var head := func(x: float, y: float) -> Vector2: return at.call(15, -8) + nod + Vector2(x, y).rotated(tilt * 0.5)
	if bites:
		_shape(on, PackedVector2Array([head.call(1, 1), head.call(6, 4), head.call(9, 6.4), head.call(5, 6.6), head.call(0, 4)]), dark)
		for tooth: float in [4.0, 6.6]:
			_shape(on, PackedVector2Array([head.call(tooth, 1.6), head.call(tooth + 1.5, 1.4), head.call(tooth + 0.9, 4.2)]), Color(BONE), [], 0.0)
	_shape(on, PackedVector2Array([head.call(-3, -3), head.call(-3.6, -9), head.call(0, -5), head.call(1.6, -9), head.call(3, -4), head.call(6, -2), head.call(11, -0.8), head.call(11, 1.4), head.call(5, 2.2), head.call(0, 3)]), fur)
	_shape(on, PackedVector2Array([head.call(2.2, -2.8), head.call(5.4, -1.2), head.call(2.6, -0.6)]), Color(look["eye"]), [], 0.0)
	_shape(on, PackedVector2Array([head.call(9.8, -1.2), head.call(11.4, -1.0), head.call(11.2, 0.4), head.call(9.8, 0.2)]), Color(INK), [], 0.0)
	if is_garm:
		# The chain he broke, and embers along his back.
		_shape(on, PackedVector2Array([at.call(7, -10), at.call(9, -12), at.call(13, 2), at.call(10.4, 3)]), Color(IRON), [[[0, 0, 0, 0], INK, 0.1]])
		for i: int in 3:
			_shape(on, _ball(at.call(11.0 + i * 0.6, 5.0 + i * 2.6), 1.4), Color(IRON), [], 0.5)
		for i: int in 5:
			_shape(on, PackedVector2Array([at.call(-10.0 + i * 3.6, -5.0 - i * 0.5), at.call(-9.0 + i * 3.6, -8.0 - i * 0.7), at.call(-7.8 + i * 3.6, -5.2 - i * 0.5)]), Color("ff7a3a"), [], 0.0)
