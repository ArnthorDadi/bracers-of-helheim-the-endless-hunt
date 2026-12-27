class_name Landmark
extends Node2D
## The one great thing a room is known by, so he can tell where he is and where he has been. No two on a map are
## the same. It stands before the room's far corner, where it hides nothing, and nobody walks through it.

enum Kind { SKULL, PROW, SWORD, TREE, STATUE, RIBS, FURNACE, STONES }

## Drawn small and shown larger, so its edges are as coarse as the rest.
const SIZE := 2.3
const SHADOW := Color(0.0, 0.0, 0.02, 0.34)
const BONE := Color(0.8, 0.76, 0.64)
const WOOD := Color(0.44, 0.29, 0.18)
const IRON := Color(0.44, 0.47, 0.54)
const HOLLOW := Color(0.07, 0.05, 0.07)
const RUNE := Color(0.45, 0.9, 0.85)
const FIRE := Color(1.0, 0.5, 0.16)
## The one that belongs to a place always stands somewhere in it.
const OWN: Dictionary[Biome.Kind, Kind] = {Biome.Kind.BARROW: Kind.SKULL, Biome.Kind.FORGE: Kind.FURNACE, Biome.Kind.ICE: Kind.PROW}

var kind: Kind
var ground: Vector2
var _biome: Biome
## Fire, runes and eyes, at full strength in the dark.
var _shining := Node2D.new()


static func create(p_kind: Kind, at: Vector2, biome: Biome) -> Landmark:
	var mark := Landmark.new()
	mark.kind = p_kind
	mark.ground = at
	mark._biome = biome
	mark.position = Iso.to_screen(at)
	mark.scale = Vector2.ONE * SIZE
	Paper.copies(mark, mark._paint)
	var light := Glow.halo(FIRE if p_kind == Kind.FURNACE else RUNE, 60.0, 0.42 if p_kind == Kind.FURNACE else 0.2)
	light.position = Vector2(0, -22)
	mark.add_child(light)
	mark._shining.material = Iso.glow()
	mark._shining.draw.connect(mark._draw_shine)
	mark.add_child(mark._shining)
	return mark


## `count` kinds for a map's rooms, no two the same, with the place's own among them.
static func pick(count: int, place: Biome.Kind, dice: RandomNumberGenerator) -> Array[Kind]:
	var rest: Array[Kind] = []
	for one: Kind in Kind.values():
		if one != OWN[place]:
			rest.append(one)
	var picked: Array[Kind] = [OWN[place]]
	while picked.size() < mini(count, Kind.size()):
		picked.append(rest.pop_at(dice.randi() % rest.size()))
	# Its own is not always in the first room.
	var other := dice.randi() % picked.size()
	picked[0] = picked[other]
	picked[other] = OWN[place]
	return picked


func _draw() -> void:
	_paint(self)


func _paint(on: CanvasItem) -> void:
	if on == self:
		_shadow(on, 34.0)
	match kind:
		Kind.SKULL:
			_paint_skull(on)
		Kind.PROW:
			_paint_prow(on)
		Kind.SWORD:
			_paint_sword(on)
		Kind.TREE:
			_paint_tree(on)
		Kind.STATUE:
			_paint_statue(on)
		Kind.RIBS:
			_paint_ribs(on)
		Kind.FURNACE:
			_paint_furnace(on)
		Kind.STONES:
			_paint_stones(on)


func _shadow(on: CanvasItem, wide: float) -> void:
	var points: PackedVector2Array = []
	for i: int in 14:
		points.append(Vector2(cos(i * TAU / 14.0) * wide, sin(i * TAU / 14.0) * wide * 0.4 + 1.0))
	on.draw_colored_polygon(points, SHADOW)


## A giant's skull, sunk to its teeth in the floor, one horn broken.
func _paint_skull(on: CanvasItem) -> void:
	var dark := BONE.darkened(0.3)
	on.draw_colored_polygon([Vector2(-20, -34), Vector2(-34, -38), Vector2(-42, -52), Vector2(-40, -68), Vector2(-34, -54), Vector2(-26, -47), Vector2(-16, -46)], dark)
	on.draw_colored_polygon([Vector2(20, -34), Vector2(33, -38), Vector2(37, -48), Vector2(31, -50), Vector2(24, -47), Vector2(16, -46)], dark.darkened(0.15))
	on.draw_colored_polygon([Vector2(-24, -14), Vector2(-26, -34), Vector2(-17, -50), Vector2(0, -55), Vector2(17, -50), Vector2(26, -34), Vector2(24, -14), Vector2(15, -8), Vector2(13, 2), Vector2(-13, 2), Vector2(-15, -8)], BONE)
	on.draw_colored_polygon([Vector2(4, 2), Vector2(6, -20), Vector2(8, -53), Vector2(17, -50), Vector2(26, -34), Vector2(24, -14), Vector2(15, -8), Vector2(13, 2)], dark)
	for eye: float in [-1.0, 1.0]:
		on.draw_colored_polygon([Vector2(eye * 5, -22), Vector2(eye * 7, -33), Vector2(eye * 19, -31), Vector2(eye * 18, -20), Vector2(eye * 11, -16)], HOLLOW)
	on.draw_colored_polygon([Vector2(-3.5, -10), Vector2(0, -20), Vector2(3.5, -10)], HOLLOW)
	for tooth: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		on.draw_line(Vector2(tooth, -5), Vector2(tooth, 2), HOLLOW, 1.4)
	on.draw_polyline([Vector2(-8, -53), Vector2(-5, -45), Vector2(-9, -40), Vector2(-6, -35)], dark.darkened(0.3), 1.4)


## The prow of a longship that came up through the floor, a dragon's head on it and shields along its side.
func _paint_prow(on: CanvasItem) -> void:
	var dark := WOOD.darkened(0.35)
	on.draw_colored_polygon([Vector2(-40, 3), Vector2(-36, -16), Vector2(-8, -22), Vector2(12, -34), Vector2(22, -30), Vector2(20, -12), Vector2(8, 4)], WOOD)
	on.draw_colored_polygon([Vector2(8, 4), Vector2(12, -34), Vector2(22, -30), Vector2(20, -12)], dark)
	for plank: float in [0.3, 0.6]:
		on.draw_line(Vector2(-38, 3.0 - 19.0 * plank), Vector2(9, 4.0 - 32.0 * plank), dark, 1.4)
	# Neck and head.
	on.draw_colored_polygon([Vector2(10, -30), Vector2(14, -50), Vector2(10, -66), Vector2(16, -76), Vector2(26, -78), Vector2(23, -70), Vector2(38, -67), Vector2(37, -62), Vector2(24, -60), Vector2(26, -48), Vector2(22, -28)], WOOD.lightened(0.1))
	on.draw_colored_polygon([Vector2(18, -29), Vector2(20, -50), Vector2(19, -60), Vector2(24, -60), Vector2(26, -48), Vector2(22, -28)], dark)
	on.draw_colored_polygon([Vector2(10, -66), Vector2(3, -74), Vector2(13, -71)], dark)
	on.draw_circle(Vector2(20, -70), 1.8, HOLLOW)
	for i: int in 3:
		var at := Vector2(-29 + i * 13, -11 - i * 2.6)
		on.draw_circle(at, 6.6, HOLLOW)
		on.draw_circle(at, 5.6, [Color(0.62, 0.22, 0.18), Color(0.82, 0.7, 0.4), Color(0.24, 0.4, 0.5)][i])
		on.draw_circle(at, 1.8, IRON)


## A giant's sword, driven into the rock.
func _paint_sword(on: CanvasItem) -> void:
	var dark := IRON.darkened(0.35)
	var rock := _biome.wall_right.darkened(0.15)
	on.draw_colored_polygon([Vector2(-7, -4), Vector2(-7, -58), Vector2(0, -58), Vector2(0, 0)], IRON.lightened(0.18))
	on.draw_colored_polygon([Vector2(0, 0), Vector2(0, -58), Vector2(7, -58), Vector2(7, -4)], dark)
	on.draw_colored_polygon([Vector2(-22, -58), Vector2(-24, -64), Vector2(24, -64), Vector2(22, -58)], Color(0.74, 0.56, 0.26))
	on.draw_colored_polygon([Vector2(2, -58), Vector2(2, -64), Vector2(24, -64), Vector2(22, -58)], Color(0.5, 0.36, 0.18))
	on.draw_rect(Rect2(-3.5, -84, 7, 20), WOOD.darkened(0.2))
	for turn: int in 4:
		on.draw_line(Vector2(-3.5, -67 - turn * 4.5), Vector2(3.5, -69 - turn * 4.5), HOLLOW, 1.0)
	on.draw_circle(Vector2(0, -87), 5.6, Color(0.74, 0.56, 0.26))
	# What it broke when it fell.
	on.draw_colored_polygon([Vector2(-28, 3), Vector2(-24, -9), Vector2(-14, -13), Vector2(-6, -3), Vector2(4, 4)], rock.lightened(0.14))
	on.draw_colored_polygon([Vector2(-2, 5), Vector2(5, -7), Vector2(16, -14), Vector2(26, -6), Vector2(29, 3)], rock)


## A dead ash, its roots in the floor. What was hung in it is gone, and the ropes are left.
func _paint_tree(on: CanvasItem) -> void:
	var bark := Color(0.36, 0.3, 0.26)
	var dark := bark.darkened(0.35)
	for limb: Array in [[Vector2(-2, -44), Vector2(-24, -62), 7.0], [Vector2(-22, -60), Vector2(-40, -62), 4.0], [Vector2(-22, -60), Vector2(-28, -80), 4.0], [Vector2(3, -46), Vector2(20, -68), 7.0],
			[Vector2(18, -66), Vector2(38, -72), 4.0], [Vector2(18, -66), Vector2(17, -88), 4.0], [Vector2(0, -46), Vector2(-4, -84), 5.0]]:
		on.draw_line(limb[0], limb[1], dark if (limb[1] as Vector2).x > 0.0 else bark, limb[2])
	on.draw_colored_polygon([Vector2(-30, 4), Vector2(-15, -8), Vector2(-10, -30), Vector2(-9, -50), Vector2(9, -50), Vector2(10, -28), Vector2(16, -7), Vector2(31, 3), Vector2(12, 0), Vector2(3, 6), Vector2(-8, 0)], bark)
	on.draw_colored_polygon([Vector2(3, 6), Vector2(3, -50), Vector2(9, -50), Vector2(10, -28), Vector2(16, -7), Vector2(31, 3), Vector2(12, 0)], dark)
	on.draw_colored_polygon([Vector2(-5, -18), Vector2(-3, -30), Vector2(2, -26), Vector2(1, -15)], HOLLOW)
	for rope: Vector2 in [Vector2(-35, -62), Vector2(30, -70)]:
		on.draw_line(rope, rope + Vector2(0, 22), Color(0.7, 0.62, 0.46), 1.4)
		on.draw_arc(rope + Vector2(0, 26), 4.0, 0.0, TAU, 10, Color(0.7, 0.62, 0.46), 1.4)


## A king of stone with his hands on his axe. His head lies at his feet.
func _paint_statue(on: CanvasItem) -> void:
	var stone := _biome.wall_left.lightened(0.1)
	var dark := _biome.wall_right
	on.draw_colored_polygon([Vector2(-24, 2), Vector2(-24, -8), Vector2(24, -8), Vector2(24, 2)], stone.darkened(0.12))
	on.draw_rect(Rect2(0, -8, 24, 10), dark)
	on.draw_colored_polygon([Vector2(-15, -8), Vector2(-19, -44), Vector2(-22, -58), Vector2(-12, -66), Vector2(-4, -65), Vector2(1, -69), Vector2(5, -64), Vector2(12, -66), Vector2(22, -58), Vector2(19, -44), Vector2(15, -8)], stone)
	on.draw_colored_polygon([Vector2(2, -8), Vector2(2, -66), Vector2(5, -64), Vector2(12, -66), Vector2(22, -58), Vector2(19, -44), Vector2(15, -8)], dark)
	on.draw_line(Vector2(-14, -10), Vector2(-9, -40), dark.darkened(0.2), 1.6)
	on.draw_line(Vector2(13, -10), Vector2(9, -40), dark.darkened(0.35), 1.6)
	# The axe stands on its head before him.
	on.draw_line(Vector2(0, -6), Vector2(0, -50), dark.darkened(0.4), 4.0)
	on.draw_colored_polygon([Vector2(-13, -8), Vector2(-11, -20), Vector2(0, -16), Vector2(11, -20), Vector2(13, -8), Vector2(0, -11)], stone.lightened(0.12))
	on.draw_circle(Vector2(0, -44), 5.6, stone.lightened(0.05))
	# His head.
	on.draw_circle(Vector2(30, -3), 8.0, stone.darkened(0.08))
	on.draw_colored_polygon([Vector2(22, -5), Vector2(25, -13), Vector2(35, -13), Vector2(38, -5)], dark)
	on.draw_colored_polygon([Vector2(26, 1), Vector2(34, 1), Vector2(31, 8)], dark.darkened(0.15))


## What is left of something that was too large for these halls.
func _paint_ribs(on: CanvasItem) -> void:
	for i: int in 4:
		var x := -30.0 + i * 17.0
		var tall := 58.0 + 14.0 * sin(i * PI / 3.0)
		var bone := BONE.darkened(0.06 * i)
		# The far side of the cage, then the near.
		on.draw_polyline([Vector2(x + 8, -tall + 6), Vector2(x + 19, -tall * 0.72), Vector2(x + 20, -tall * 0.3), Vector2(x + 14, -6)], bone.darkened(0.42), 3.6)
		on.draw_polyline([Vector2(x + 8, -tall + 4), Vector2(x - 6, -tall * 0.78), Vector2(x - 9, -tall * 0.36), Vector2(x - 2, 2)], bone, 4.8)
	var spine: PackedVector2Array = []
	for i: int in 9:
		var along := i / 8.0
		spine.append(Vector2(-34 + 72 * along, -52.0 - 20.0 * sin(along * PI)))
	on.draw_polyline(spine, BONE.darkened(0.12), 6.0)
	for point: Vector2 in spine:
		on.draw_circle(point, 4.6, BONE)


## A forge as tall as a house, still lit.
func _paint_furnace(on: CanvasItem) -> void:
	var stone := _biome.wall_left.lightened(0.14)
	var dark := _biome.wall_right.lightened(0.04)
	on.draw_colored_polygon([Vector2(-30, 3), Vector2(-28, -36), Vector2(-13, -52), Vector2(-11, -84), Vector2(11, -84), Vector2(13, -52), Vector2(28, -36), Vector2(30, 3)], stone)
	on.draw_colored_polygon([Vector2(18, 3), Vector2(17, -40), Vector2(5, -54), Vector2(4, -84), Vector2(11, -84), Vector2(13, -52), Vector2(28, -36), Vector2(30, 3)], dark)
	for course: float in [-10.0, -23.0, -36.0]:
		on.draw_line(Vector2(-29, course), Vector2(29, course), stone.darkened(0.35), 1.2)
	on.draw_rect(Rect2(-14, -88, 28, 5), dark.darkened(0.2))
	on.draw_colored_polygon([Vector2(-15, 1), Vector2(-15, -20), Vector2(-8, -30), Vector2(8, -30), Vector2(15, -20), Vector2(15, 1)], HOLLOW)
	on.draw_rect(Rect2(-19, -1, 38, 4), IRON.darkened(0.3))


## Three standing stones, and a fourth laid across them.
func _paint_stones(on: CanvasItem) -> void:
	var stone := _biome.wall_left.lightened(0.06)
	var dark := _biome.wall_right
	for block: Array in [[-31.0, 9.0, 52.0], [11.0, 10.0, 54.0]]:
		var x: float = block[0]
		var wide: float = block[1]
		var tall: float = block[2]
		on.draw_colored_polygon([Vector2(x, 2), Vector2(x + 2, -tall), Vector2(x + wide * 1.8, -tall), Vector2(x + wide * 2.0, 2)], stone)
		on.draw_colored_polygon([Vector2(x + wide * 1.3, 2), Vector2(x + wide * 1.25, -tall), Vector2(x + wide * 1.8, -tall), Vector2(x + wide * 2.0, 2)], dark)
	on.draw_colored_polygon([Vector2(-38, -51), Vector2(-35, -65), Vector2(33, -67), Vector2(38, -53)], stone.lightened(0.1))
	on.draw_line(Vector2(-37, -52), Vector2(37, -54), dark.darkened(0.2), 3.0)
	on.draw_colored_polygon([Vector2(-7, 4), Vector2(-8, -24), Vector2(-1, -32), Vector2(6, -25), Vector2(7, 4)], dark.lightened(0.06))


func _draw_shine() -> void:
	match kind:
		Kind.FURNACE:
			for flame: Array in [[13.0, 24.0, FIRE.darkened(0.35)], [9.5, 18.0, FIRE], [5.0, 11.0, Color(1.0, 0.86, 0.45)]]:
				var wide: float = flame[0]
				var tall: float = flame[1]
				_shining.draw_colored_polygon([Vector2(-wide, -1), Vector2(-wide * 0.7, -tall * 0.6), Vector2(-wide * 0.25, -tall * 0.7), Vector2(0, -tall), Vector2(wide * 0.35, -tall * 0.65), Vector2(wide * 0.75, -tall * 0.7), Vector2(wide, -1)], flame[2])
		Kind.SKULL:
			for eye: float in [-12.0, 12.0]:
				_shining.draw_circle(Vector2(eye, -24), 2.4, RUNE)
		Kind.SWORD:
			for i: int in 3:
				_rune(Vector2(-3, -18 - i * 13), 0.7)
		Kind.STONES:
			_rune(Vector2(-23, -34), 1.2)
			_rune(Vector2(20, -34), 1.2)
			_rune(Vector2(-1, -14), 1.0)
		Kind.STATUE:
			_rune(Vector2(-11, -3.4), 0.55)


func _rune(at: Vector2, large: float) -> void:
	_shining.draw_line(at + Vector2(0, -7) * large, at + Vector2(0, 7) * large, RUNE, 1.6 * large)
	_shining.draw_polyline([at + Vector2(0, -7) * large, at + Vector2(5, -3) * large, at + Vector2(0, 1) * large], RUNE, 1.6 * large)
