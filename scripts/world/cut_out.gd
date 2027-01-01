class_name CutOut
## What everyone cut out of paper has: the hunter, the dead and the signs on the floor.

static var _paint: CanvasItemMaterial


## What every cut-out is painted with, one for all: no light of the room falls on it, so the room can be dark and he not.
## Lit by the room, the dead were grey on grey a few steps from the hunter.
static func unlit() -> CanvasItemMaterial:
	if _paint == null:
		_paint = CanvasItemMaterial.new()
		_paint.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _paint
