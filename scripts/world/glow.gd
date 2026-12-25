class_name Glow
extends RefCounted
## A soft halo of light around something that burns or shines: one picture, added onto what is
## under it. The look of bloom at the price of one small sprite each, with no pass over the screen.

const SIZE := 64

static var _texture: GradientTexture2D
static var _material: CanvasItemMaterial


## A halo of `radius` pixels in `color`, to add as a child of what shines. `strength` is how much of
## its colour is added at its middle.
static func halo(color: Color, radius: float, strength := 0.5) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture()
	sprite.material = material()
	sprite.scale = Vector2.ONE * (radius * 2.0 / SIZE)
	sprite.modulate = Color(color, strength)
	return sprite


## White in the middle, fading to nothing at the rim.
static func texture() -> GradientTexture2D:
	if _texture == null:
		var fade := Gradient.new()
		fade.offsets = [0.0, 0.35, 1.0]
		fade.colors = [Color.WHITE, Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)]
		_texture = GradientTexture2D.new()
		_texture.gradient = fade
		_texture.width = SIZE
		_texture.height = SIZE
		_texture.fill = GradientTexture2D.FILL_RADIAL
		_texture.fill_from = Vector2(0.5, 0.5)
		_texture.fill_to = Vector2(1.0, 0.5)
	return _texture


## Added to what is behind it, and at full strength in the dark. One for all, so they draw in one go.
static func material() -> CanvasItemMaterial:
	if _material == null:
		_material = CanvasItemMaterial.new()
		_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _material
