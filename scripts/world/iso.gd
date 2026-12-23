class_name Iso
extends RefCounted
## Game logic runs on a flat ground plane where circles are circles. Only drawing
## squashes it: a 2:1 isometric view is the ground at half height.

const SQUASH := Vector2(1.0, 0.5)

static var _glow: CanvasItemMaterial


static func to_screen(ground: Vector2) -> Vector2:
	return ground * SQUASH


static func to_ground(screen: Vector2) -> Vector2:
	return screen / SQUASH


## Material for things that shine at full strength in the dark.
static func glow() -> CanvasItemMaterial:
	if _glow == null:
		_glow = CanvasItemMaterial.new()
		_glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _glow
