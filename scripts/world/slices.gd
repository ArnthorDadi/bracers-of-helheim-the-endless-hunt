class_name Slices
extends RefCounted
## A solid thing built from thin slices, each drawn a bit above the last, so it can stand
## at any angle on the floor. The front is towards +y in a slice.

## Each slice is drawn this many times, so no gaps show between them.
const COPIES := 2
## Where the light comes from, on the ground.
const LIGHT := Vector2(-0.85, 0.5)

## Width and depth in blocks, and the number of slices.
var size: Vector3i
## Pixels on the screen for one block.
var block: float
## Pixels between two slices.
var lift: float
var _picture: ImageTexture


## `color_at` gets the x, y and slice of a block, and answers with its color, or a
## see-through one where there is nothing. Sides are shaded for `angle`.
static func build(p_size: Vector3i, p_block: float, angle: float, color_at: Callable) -> Slices:
	var slices := Slices.new()
	slices.size = p_size
	slices.block = p_block
	slices.lift = p_block * 0.87
	var solid := Image.create_empty(p_size.x * p_size.z, p_size.y, false, Image.FORMAT_RGBA8)
	for z: int in p_size.z:
		for x: int in p_size.x:
			for y: int in p_size.y:
				solid.set_pixel(z * p_size.x + x, y, color_at.call(x, y, z))
	var image := solid.duplicate() as Image
	for z: int in p_size.z:
		for x: int in p_size.x:
			for y: int in p_size.y:
				var color := solid.get_pixel(z * p_size.x + x, y)
				if color.a > 0.0:
					image.set_pixel(z * p_size.x + x, y, slices._shade(solid, color, x, y, z, angle))
	slices._picture = ImageTexture.create_from_image(image)
	return slices


## Draws some of the slices, all by default, with the lowest one at `at`.
func draw_on(item: CanvasItem, at: Vector2, angle: float, first := 0, count := size.z) -> void:
	var flat := Vector2(size.x, size.y)
	var turned := Transform2D(angle, Vector2.ZERO).scaled(Iso.SQUASH * block)
	for i: int in count * COPIES:
		turned.origin = at - Vector2(0, float(i) / COPIES * lift)
		item.draw_set_transform_matrix(turned)
		item.draw_texture_rect_region(_picture, Rect2(-flat / 2.0, flat), Rect2(Vector2((first + i / COPIES) * size.x, 0), flat))
	item.draw_set_transform(Vector2.ZERO)


func _shade(solid: Image, color: Color, x: int, y: int, z: int, angle: float) -> Color:
	var outward := Vector2(x, y) - Vector2(size.x - 1, size.y - 1) / 2.0
	var side := Vector2.ZERO
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		# The inside of a hollow thing is not one of its sides.
		if outward.dot(way) > 0.0 and _is_empty(solid, x + way.x, y + way.y, z):
			side += Vector2(way)
	if side != Vector2.ZERO:
		# Brighter towards the light.
		return color.darkened(0.3 - 0.3 * side.normalized().rotated(angle).dot(LIGHT))
	return color.lightened(0.12) if _is_empty(solid, x, y, z + 1) else color


func _is_empty(solid: Image, x: int, y: int, z: int) -> bool:
	if x < 0 or y < 0 or x >= size.x or y >= size.y or z >= size.z:
		return true
	return solid.get_pixel(z * size.x + x, y).a == 0.0
