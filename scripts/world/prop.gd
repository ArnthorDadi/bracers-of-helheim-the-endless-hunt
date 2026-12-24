class_name Prop
extends Node2D
## Something that stands at the foot of a wall and is only there to be looked at: he walks past it.

enum Kind { URN, PILLAR, RUNE_STONE, ICE_SPIKES, BOULDER, ANVIL, BRAZIER, BARREL, FURS, SACKS }

## Drawn small and shown larger, so its edges are as coarse as the rest.
const SIZE := 1.6
const SHADOW := Color(0.0, 0.0, 0.02, 0.32)
const CLAY := Color(0.5, 0.32, 0.2)
const RUNE := Color(0.45, 0.85, 0.8)
const IRON := Color(0.3, 0.31, 0.36)

var kind: Kind
var _biome: Biome
var _dice := RandomNumberGenerator.new()
## Coals and the like, at full strength in the dark.
var _shining := Node2D.new()


static func create(p_kind: Kind, ground: Vector2, biome: Biome, dice_seed: int) -> Prop:
	var prop := Prop.new()
	prop.kind = p_kind
	prop._biome = biome
	prop._dice.seed = dice_seed
	prop.position = Iso.to_screen(ground)
	prop.scale = Vector2(SIZE, SIZE)
	prop._shining.material = Iso.glow()
	prop._shining.draw.connect(prop._draw_shine)
	prop.add_child(prop._shining)
	if Paper.on:
		# Cut from paper: four flat copies of it lie behind it, one to each side, and show as its pale edge.
		for way: Vector2 in Paper.AROUND:
			var copy := Prop.new()
			copy.kind = p_kind
			copy._biome = biome
			copy._dice.seed = dice_seed
			copy._shining.free()
			copy.position = way * Paper.DRAWN_EDGE / SIZE
			copy.show_behind_parent = true
			copy.material = Paper.flat()
			prop.add_child(copy)
	return prop


func _draw() -> void:
	# The same each time it is drawn.
	_dice.state = 0
	match kind:
		Kind.URN:
			_draw_urn()
		Kind.PILLAR:
			_draw_pillar()
		Kind.RUNE_STONE:
			_draw_rune_stone()
		Kind.ICE_SPIKES:
			_draw_spikes()
		Kind.BOULDER:
			_draw_boulder()
		Kind.ANVIL:
			_draw_anvil()
		Kind.BRAZIER:
			_draw_brazier()
		Kind.BARREL:
			_draw_barrel()
		Kind.FURS:
			_draw_furs()
		Kind.SACKS:
			_draw_sacks()


func _draw_shine() -> void:
	if kind != Kind.BRAZIER:
		return
	for coal: Vector3 in [Vector3(-6, -21, 3), Vector3(-1, -23, 4), Vector3(5, -21, 3), Vector3(1, -20, 2.5)]:
		_shining.draw_rect(Rect2(coal.x - coal.z, coal.y - coal.z * 0.6, coal.z * 2.0, coal.z * 1.2), _biome.fire.lerp(Color(1.0, 0.85, 0.4), 0.2 * (coal.z - 2.0)))


## A barrel of staves with two iron hoops, sometimes a smaller one beside it.
func _draw_barrel() -> void:
	_shadow(13.0)
	var wood := Color(0.46, 0.31, 0.18).darkened(_dice.randf_range(0.0, 0.2))
	for cask: Vector3 in ([Vector3(-3, 0, 1.0), Vector3(11, 3, 0.7)] if _dice.randf() < 0.4 else [Vector3(0, 0, 1.0)]):
		var at := Vector2(cask.x, cask.y)
		var wide := 9.0 * cask.z
		var tall := 24.0 * cask.z
		draw_colored_polygon([at + Vector2(-wide * 0.8, 0), at + Vector2(-wide, -tall * 0.5), at + Vector2(-wide * 0.8, -tall), at + Vector2(wide * 0.8, -tall), at + Vector2(wide, -tall * 0.5), at + Vector2(wide * 0.8, 0)], wood)
		draw_colored_polygon([at + Vector2(1, 0), at + Vector2(1, -tall), at + Vector2(wide * 0.8, -tall), at + Vector2(wide, -tall * 0.5), at + Vector2(wide * 0.8, 0)], wood.darkened(0.3))
		for stave: float in [-0.45, 0.0, 0.5]:
			draw_line(at + Vector2(wide * stave, -1), at + Vector2(wide * stave, -tall + 1), wood.darkened(0.45), 1.0)
		for hoop: float in [0.22, 0.78]:
			draw_line(at + Vector2(-wide * 0.92, -tall * hoop), at + Vector2(wide * 0.92, -tall * hoop), IRON.lightened(0.1), 2.0)
		draw_rect(Rect2(at.x - wide * 0.8, at.y - tall - 2.0, wide * 1.6, 3.0), wood.lightened(0.2))


## A heap of hides, the top one with its pale side up.
func _draw_furs() -> void:
	_shadow(15.0)
	var fur := Color(0.36, 0.27, 0.2).darkened(_dice.randf_range(0.0, 0.2))
	for hide: int in 3:
		var rise := Vector2(_dice.randf_range(-2.0, 2.0), -hide * 4.0)
		var wide := 16.0 - hide * 2.0
		var pelt := fur.lightened(0.1 * hide) if hide < 2 else Color(0.7, 0.64, 0.54)
		draw_colored_polygon([rise + Vector2(-wide, -1), rise + Vector2(-wide * 0.5, -7), rise + Vector2(wide * 0.6, -7), rise + Vector2(wide, -2), rise + Vector2(wide * 0.5, 3), rise + Vector2(-wide * 0.6, 3)], pelt)
		draw_line(rise + Vector2(-wide * 0.6, 3), rise + Vector2(wide * 0.5, 3), pelt.darkened(0.4), 2.0)
	# A leg of the top hide hangs over the edge.
	draw_colored_polygon([Vector2(9, -9), Vector2(15, -7), Vector2(14, 0), Vector2(10, -2)], Color(0.7, 0.64, 0.54).darkened(0.15))


## Sacks of grain leaning on each other, tied at the neck.
func _draw_sacks() -> void:
	_shadow(14.0)
	var cloth := Color(0.6, 0.52, 0.38).darkened(_dice.randf_range(0.0, 0.2))
	for sack: Vector2 in [Vector2(-7, -1), Vector2(7, 1), Vector2(0, 4)]:
		draw_colored_polygon([sack + Vector2(-7, 0), sack + Vector2(-8, -10), sack + Vector2(-3, -17), sack + Vector2(3, -17), sack + Vector2(8, -10), sack + Vector2(7, 0)], cloth)
		draw_colored_polygon([sack + Vector2(1, 0), sack + Vector2(1, -17), sack + Vector2(3, -17), sack + Vector2(8, -10), sack + Vector2(7, 0)], cloth.darkened(0.25))
		draw_line(sack + Vector2(-3, -17), sack + Vector2(3, -17), Color(0.3, 0.22, 0.14), 2.0)
		draw_colored_polygon([sack + Vector2(-3, -18), sack + Vector2(0, -23), sack + Vector2(3, -18)], cloth.lightened(0.1))


## An anvil on a block of wood.
func _draw_anvil() -> void:
	_shadow(15.0)
	var wood := Color(0.33, 0.22, 0.14)
	draw_rect(Rect2(-9, -12, 9, 12), wood)
	draw_rect(Rect2(0, -12, 9, 12), wood.darkened(0.3))
	draw_line(Vector2(-9, -11), Vector2(9, -11), wood.lightened(0.2), 2.0)
	# Foot, waist, and the face with its horn to one side.
	draw_rect(Rect2(-7, -15, 14, 3), IRON.darkened(0.25))
	draw_rect(Rect2(-4, -20, 8, 5), IRON.darkened(0.1))
	draw_colored_polygon([Vector2(-17, -24), Vector2(-9, -26), Vector2(10, -26), Vector2(10, -20), Vector2(-8, -20)], IRON)
	draw_colored_polygon([Vector2(1, -26), Vector2(10, -26), Vector2(10, -20), Vector2(1, -20)], IRON.darkened(0.28))
	draw_line(Vector2(-9, -25.5), Vector2(10, -25.5), IRON.lightened(0.4), 1.5)


## An iron bowl of coals on three legs.
func _draw_brazier() -> void:
	_shadow(13.0)
	for leg: float in [-8.0, 0.0, 8.0]:
		draw_line(Vector2(leg * 0.5, -15), Vector2(leg, 0), IRON.darkened(0.3), 2.0)
	draw_colored_polygon([Vector2(-11, -22), Vector2(11, -22), Vector2(7, -14), Vector2(-7, -14)], IRON)
	draw_colored_polygon([Vector2(1, -22), Vector2(11, -22), Vector2(7, -14), Vector2(1, -14)], IRON.darkened(0.3))
	draw_rect(Rect2(-12, -24, 24, 3), IRON.lightened(0.18))
	draw_rect(Rect2(-9, -25, 18, 3), Color(0.1, 0.07, 0.07))


func _shadow(wide: float) -> void:
	var points: PackedVector2Array = []
	for i: int in 12:
		points.append(Vector2(cos(i * TAU / 12.0) * wide + wide * 0.25, sin(i * TAU / 12.0) * wide * 0.45 + 1.0))
	draw_colored_polygon(points, SHADOW)


## A clay pot, sometimes with its neck broken off.
func _draw_urn() -> void:
	var tall := _dice.randf_range(20.0, 28.0)
	var clay := CLAY.darkened(_dice.randf_range(0.0, 0.2))
	_shadow(11.0)
	var body: PackedVector2Array = [Vector2(-5, 0), Vector2(-10, -tall * 0.45), Vector2(-7, -tall * 0.85), Vector2(7, -tall * 0.85), Vector2(10, -tall * 0.45), Vector2(5, 0)]
	draw_colored_polygon(body, clay)
	draw_colored_polygon([Vector2(0, 0), Vector2(1, -tall * 0.85), Vector2(7, -tall * 0.85), Vector2(10, -tall * 0.45), Vector2(5, 0)], clay.darkened(0.3))
	draw_line(Vector2(-9, -tall * 0.5), Vector2(9, -tall * 0.5), clay.lightened(0.25), 2.0)
	if _dice.randf() < 0.65:
		draw_rect(Rect2(-5, -tall, 10, tall * 0.16), clay.lightened(0.1))
		draw_rect(Rect2(-7, -tall - 2.0, 14, 3), clay.lightened(0.22))
	else:
		draw_colored_polygon([Vector2(-7, -tall * 0.85), Vector2(-3, -tall * 0.98), Vector2(0, -tall * 0.85), Vector2(4, -tall * 0.94), Vector2(7, -tall * 0.85)], clay.darkened(0.45))


## What is left of a column: a few drums, the top one broken at a slant.
func _draw_pillar() -> void:
	var drums := _dice.randi_range(1, 3)
	var wide := 13.0
	var lit := _biome.wall_left.lightened(0.08)
	var shaded := _biome.wall_right
	_shadow(16.0)
	var top := 0.0
	for drum: int in drums:
		var tall := _dice.randf_range(13.0, 17.0)
		draw_rect(Rect2(-wide, top - tall, wide, tall), lit.darkened(0.1 * (drums - drum - 1)))
		draw_rect(Rect2(0, top - tall, wide, tall), shaded.darkened(0.1 * (drums - drum - 1)))
		draw_line(Vector2(-wide, top - tall + 1.0), Vector2(wide, top - tall + 1.0), lit.lightened(0.2), 2.0)
		top -= tall
	var slant := _dice.randf_range(-5.0, 5.0)
	draw_colored_polygon([Vector2(-wide, top), Vector2(-wide, top - 5.0 - slant), Vector2(0, top - 8.0), Vector2(wide, top - 4.0 + slant), Vector2(wide, top)], _biome.wall_line.darkened(0.25))
	if _dice.randf() < 0.5:
		draw_rect(Rect2(-wide, -4, wide * 2.0, 4), _biome.patch.darkened(0.1))


## A standing stone with a rune cut in it.
func _draw_rune_stone() -> void:
	var tall := _dice.randf_range(40.0, 54.0)
	var lean := _dice.randf_range(-5.0, 5.0)
	_shadow(15.0)
	var lit := _biome.wall_left
	draw_colored_polygon([Vector2(-11, 0), Vector2(-9 + lean, -tall * 0.8), Vector2(-2 + lean, -tall), Vector2(8 + lean, -tall * 0.86), Vector2(11, 0)], lit)
	draw_colored_polygon([Vector2(3, 0), Vector2(2 + lean, -tall * 0.95), Vector2(8 + lean, -tall * 0.86), Vector2(11, 0)], _biome.wall_right)
	var middle := Vector2(-3 + lean * 0.6, -tall * 0.55)
	var rune := Color(RUNE, 0.75)
	draw_line(middle + Vector2(0, -9), middle + Vector2(0, 9), rune, 2.0)
	if _dice.randf() < 0.5:
		draw_line(middle + Vector2(0, -9), middle + Vector2(5, -4), rune, 2.0)
		draw_line(middle + Vector2(0, -2), middle + Vector2(5, 3), rune, 2.0)
	else:
		draw_line(middle + Vector2(-5, -4), middle + Vector2(0, 1), rune, 2.0)
		draw_line(middle + Vector2(5, -4), middle + Vector2(0, 1), rune, 2.0)
	draw_rect(Rect2(-11, -4, 22, 4), _biome.patch.darkened(0.15))


## Spikes of ice growing out of the floor, lit down one side.
func _draw_spikes() -> void:
	_shadow(17.0)
	var ice := _biome.icicles
	var spikes: Array[Vector3] = []
	for i: int in _dice.randi_range(2, 4):
		spikes.append(Vector3(_dice.randf_range(-13.0, 13.0), _dice.randf_range(18.0, 50.0), _dice.randf_range(4.0, 7.5)))
	# The tall ones behind.
	spikes.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	for spike: Vector3 in spikes:
		var tip := Vector2(spike.x + _dice.randf_range(-4.0, 4.0), -spike.y)
		draw_colored_polygon([Vector2(spike.x - spike.z, 0), tip, Vector2(spike.x + spike.z, 0)], ice.darkened(0.38))
		draw_colored_polygon([Vector2(spike.x - spike.z, 0), tip, Vector2(spike.x - spike.z * 0.2, 0)], ice.lightened(0.25))
	draw_colored_polygon([Vector2(-18, 1), Vector2(-10, -5), Vector2(4, -6), Vector2(17, -2), Vector2(19, 2)], _biome.patch)


## A rock with snow lying on it.
func _draw_boulder() -> void:
	var wide := _dice.randf_range(15.0, 21.0)
	var tall := wide * _dice.randf_range(0.8, 1.05)
	_shadow(wide + 2.0)
	var rock := _biome.wall_right.darkened(0.25)
	draw_colored_polygon([Vector2(-wide, 0), Vector2(-wide * 0.85, -tall * 0.6), Vector2(-wide * 0.3, -tall), Vector2(wide * 0.5, -tall * 0.9), Vector2(wide, -tall * 0.35), Vector2(wide * 0.9, 0)], rock)
	draw_colored_polygon([Vector2(-wide, 0), Vector2(-wide * 0.85, -tall * 0.6), Vector2(-wide * 0.3, -tall), Vector2(-wide * 0.05, -tall * 0.45), Vector2(-wide * 0.2, 0)], rock.lightened(0.18))
	draw_colored_polygon([Vector2(-wide * 0.85, -tall * 0.6), Vector2(-wide * 0.3, -tall), Vector2(wide * 0.5, -tall * 0.9), Vector2(wide * 0.75, -tall * 0.6), Vector2(wide * 0.2, -tall * 0.7), Vector2(-wide * 0.3, -tall * 0.55)], _biome.patch.lightened(0.1))
